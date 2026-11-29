/* SPDX-License-Identifier: MIT */
#include "app/engine.h"

#include "app/daylight.h"
#include "world/bundle.h"

#include "app/body_view.h"
#include "app/creature_view.h"
#include "app/water_view.h"
#include "core/crash.h"
#include "core/fs.h"
#include "core/hash.h"
#include "core/log.h"
#include "core/luon.h"
#include "core/version.h"
#include "sim/air.h"
#include "sim/fire.h"
#include "sim/tier.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define HEADLESS_BATCH 600u
#define CONFIG_FILE "config.lua"

/* ---- Script host callbacks ---------------------------------------------------- */

static void host_quit(void *ctx, int code) {
  zb_engine *e = ctx;
  e->quit = true;
  e->exit_code = code;
}

static void host_info(void *ctx, zb_script_info *out) {
  zb_engine *e = ctx;
  out->platform = zb_platform_name();
#ifdef ZB_DEV
  out->build = "development";
#else
  out->build = "release";
#endif
  out->input_mode = zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? "touch" : "desktop";
  out->drawable_w = e->drawable_w;
  out->drawable_h = e->drawable_h;
  out->seed = e->seed;
  out->language = e->language;
  out->play = e->mode == ZB_MODE_GAME && e->replay == NULL;
}

static double host_time(void *ctx) {
  zb_engine *e = ctx;
  return (double)e->ticks * zb_loop_tick_seconds();
}

static uint64_t host_ticks(void *ctx) { return ((zb_engine *)ctx)->ticks; }

static void host_pause(void *ctx, bool paused) { zb_loop_set_paused(&((zb_engine *)ctx)->loop, paused); }
static void host_hold_world(void *ctx, bool held) { ((zb_engine *)ctx)->world_held = held; }

static void host_time_scale(void *ctx, double scale) { zb_loop_set_time_scale(&((zb_engine *)ctx)->loop, scale); }

static void host_fullscreen(void *ctx, bool on) { zb_platform_set_fullscreen(((zb_engine *)ctx)->platform, on); }
static void host_vsync(void *ctx, bool on) { zb_platform_set_vsync(((zb_engine *)ctx)->platform, on); }
static int host_rumble(void *ctx, float strength, unsigned ms) {
  return zb_platform_rumble(((zb_engine *)ctx)->platform, strength, ms);
}
static void host_frame_cap(void *ctx, int fps) { ((zb_engine *)ctx)->frame_cap = fps > 0 ? (unsigned)fps : 0u; }

static zb_result write_config(zb_engine *e) {
  char bindings[8192];
  zb_input_write_user(e->input, bindings, sizeof bindings);
  char off[ZB_VFS_MAX_OFF * (ZB_VFS_ID_LEN + 4) + 8] = "";
  size_t used = 0;
  for (size_t i = 0; i < zb_vfs_package_count(e->vfs); ++i) {
    const zb_package *p = zb_vfs_package(e->vfs, i);
    if (p->id && zb_vfs_is_turned_off(e->vfs, p->id)) {
      used += (size_t)snprintf(off + used, sizeof off - used, "\"%s\", ", p->id);
    }
  }
  char text[8400 + sizeof off];
  int n = snprintf(text, sizeof text, "return {\n  bindings = %s,\n  packages = { off = { %s} },\n}\n", bindings, off);
  char path[1100];
  snprintf(path, sizeof path, "%s%s", e->user_dir, CONFIG_FILE);
  const zb_fs_api *fs = zb_platform_fs(e->platform);
  zb_result r = fs->write(fs->ctx, path, text, (size_t)n);
  zb_platform_user_data_sync(e->platform);
  return r;
}

static zb_result host_save_bindings(void *ctx) { return write_config(ctx); }

static void host_set_flash(void *ctx, float strength) {
  ((zb_engine *)ctx)->flash_strength = strength < 0.0f ? 0.0f : strength > 1.0f ? 1.0f : strength;
}

/* Turns a package on or off from the next start (the choice is kept in config.lua). */
static bool host_set_package(void *ctx, const char *id, bool on, char *err, size_t err_len) {
  zb_engine *e = ctx;
  const zb_package *p = zb_vfs_find_package(e->vfs, id);
  if (!p) {
    snprintf(err, err_len, "no package '%s'", id);
    return false;
  }
  if (strcmp(id, "base") == 0) {
    snprintf(err, err_len, "the base game cannot be turned off");
    return false;
  }
  zb_vfs_set_turned_off(e->vfs, id, !on);
  return write_config(e) == ZB_OK;
}

/* The packages the player turned off (config.lua), before the packages are mounted. */
static void load_package_choices(zb_engine *e) {
  char path[1100];
  snprintf(path, sizeof path, "%s%s", e->user_dir, CONFIG_FILE);
  const zb_fs_api *fs = zb_platform_fs(e->platform);
  char *text = NULL;
  size_t len = 0;
  if (fs->read(fs->ctx, path, e->a, &text, &len) != ZB_OK) {
    return;
  }
  zb_luon_doc doc;
  zb_luon_error err;
  if (zb_luon_parse(&doc, e->a, text, len, &err) == ZB_OK) {
    const zb_value *off = zb_table_get(zb_table_get(&doc.root, "packages"), "off");
    for (size_t i = 1; i <= zb_table_len(off); ++i) {
      zb_vfs_turn_off(e->vfs, zb_value_str(zb_table_index(off, i), ""));
    }
    zb_luon_free(&doc);
  }
  zb_free(e->a, text);
}

static void host_user_data_changed(void *ctx) { zb_platform_user_data_sync(((zb_engine *)ctx)->platform); }

static uint64_t world_clock(void *ctx) { return zb_platform_now_ns(ctx); }

static zb_world *make_world(zb_engine *e, const zb_world_bundle *bundle, char *err, size_t err_len) {
  zb_world_desc wd;
  memset(&wd, 0, sizeof wd);
  wd.a = e->a;
  wd.jobs = e->jobs;
  wd.seed = e->seed;
  wd.bundle = bundle;
  wd.flora = e->flora.count ? &e->flora : NULL;
#ifdef __EMSCRIPTEN__
  wd.profile = zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? ZB_STREAM_MOBILE : ZB_STREAM_WEB;
#else
  wd.profile = zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? ZB_STREAM_MOBILE : ZB_STREAM_DESKTOP;
#endif
  wd.clock_ns = world_clock;
  wd.clock_ctx = e->platform;
  return zb_world_create(&wd, err, err_len);
}

/* Plays in a created world: a new world and terrain view on its bundle (NULL:
 * the noise world of the engine's seed). */
static bool host_use_bundle(void *ctx, zb_world_bundle *bundle, char *err, size_t err_len) {
  zb_engine *e = ctx;
  zb_world *w = make_world(e, bundle, err, err_len);
  zb_terrain_view *tv = w ? zb_terrain_view_create(e->a, e->render, e->vfs, "textures/terrain/atlas.lua", NULL) : NULL;
  if (!tv) {
    zb_world_destroy(w);
    if (w) {
      snprintf(err, err_len, "out of memory");
    }
    return false;
  }
  zb_terrain_view_destroy(e->terrain_view);
  zb_world_destroy(e->world);
  if (e->bundle) {
    zb_world_bundle_free(e->bundle);
    zb_free(e->a, e->bundle);
  }
  e->world = w;
  e->terrain_view = tv;
  e->bundle = bundle;
  zb_script_set_world(e->script, w);
  zb_tier_set_world(e->tier, w);
  if (bundle) {
    zb_info("playing a created world (seed %llu, %s quality)", (unsigned long long)bundle->options.seed,
            zb_world_quality_name(bundle->options.quality));
  } else {
    zb_info("playing the noise world (seed %llu)", (unsigned long long)e->seed);
  }
  return true;
}

static void host_window_size(void *ctx, int w, int h) {
  zb_platform_set_window_size(((zb_engine *)ctx)->platform, w, h);
}

/* ---- Setup helpers ------------------------------------------------------------- */

static void ensure_slash(char *path, size_t len) {
  size_t n = strlen(path);
  if (n > 0 && path[n - 1] != '/' && path[n - 1] != '\\' && n + 1 < len) {
    path[n] = '/';
    path[n + 1] = '\0';
  }
}

/* Materials: data/materials.lua of every package, merged in load order. The
 * simulations need them; without usable data they stay off (NULL). */
static void load_materials(zb_engine *e) {
  zb_registry r;
  zb_registry_init(&r, e->a, "materials");
  zb_result res = ZB_OK;
  for (size_t i = 0; i < zb_vfs_load_count(e->vfs) && res == ZB_OK; ++i) {
    const zb_package *pkg = zb_vfs_load_order(e->vfs, i);
    char *text = NULL;
    size_t len = 0;
    if (zb_vfs_read_package(e->vfs, pkg, "data/materials.lua", e->a, &text, &len) != ZB_OK) {
      continue;
    }
    zb_luon_doc doc;
    zb_luon_error le;
    if (zb_luon_parse(&doc, e->a, text, len, &le) != ZB_OK) {
      zb_warn("materials of %s: data/materials.lua:%d: %s", pkg->id, le.line, le.message);
    } else {
      res = zb_registry_merge(&r, pkg->id, &doc.root);
      zb_luon_free(&doc);
    }
    zb_free(e->a, text);
  }
  char err[160] = "out of memory";
  e->materials = res == ZB_OK ? zb_alloc(e->a, sizeof *e->materials) : NULL;
  if (!e->materials) {
    zb_registry_free(&r);
  } else if (zb_materials_build(e->materials, &r, err, sizeof err) != ZB_OK) {
    zb_materials_free(e->materials);
    zb_free(e->a, e->materials);
    e->materials = NULL;
  }
  if (!e->materials) {
    zb_warn("no materials: %s", err);
  }
}

static void load_input_defaults(zb_engine *e) {
  for (size_t i = 0; i < zb_vfs_load_count(e->vfs); ++i) {
    const zb_package *p = zb_vfs_load_order(e->vfs, i);
    char *text = NULL;
    size_t len = 0;
    if (zb_vfs_read_package(e->vfs, p, "data/input.lua", e->a, &text, &len) != ZB_OK) {
      continue;
    }
    zb_luon_doc doc;
    zb_luon_error err;
    if (zb_luon_parse(&doc, e->a, text, len, &err) == ZB_OK) {
      char msg[256];
      if (zb_input_apply_defaults(e->input, &doc.root, msg, sizeof msg) != ZB_OK) {
        zb_error("[%s] data/input.lua: %s", p->id, msg);
      }
      zb_luon_free(&doc);
    } else {
      zb_error("[%s] data/input.lua:%d: %s", p->id, err.line, err.message);
    }
    zb_free(e->a, text);
  }
}

static void load_user_config(zb_engine *e) {
  char path[1100];
  snprintf(path, sizeof path, "%s%s", e->user_dir, CONFIG_FILE);
  const zb_fs_api *fs = zb_platform_fs(e->platform);
  char *text = NULL;
  size_t len = 0;
  if (fs->read(fs->ctx, path, e->a, &text, &len) != ZB_OK) {
    return;
  }
  zb_luon_doc doc;
  zb_luon_error err;
  if (zb_luon_parse(&doc, e->a, text, len, &err) == ZB_OK) {
    zb_input_apply_user(e->input, zb_table_get(&doc.root, "bindings"));
    const zb_value *vol = zb_table_get(&doc.root, "volume");
    if (vol) {
      zb_audio_set_master_volume(e->audio, (float)zb_value_num(zb_table_get(vol, "master"), 1.0));
      zb_audio_set_group_volume(e->audio, ZB_AUDIO_MUSIC, (float)zb_value_num(zb_table_get(vol, "music"), 1.0));
      zb_audio_set_group_volume(e->audio, ZB_AUDIO_EFFECTS, (float)zb_value_num(zb_table_get(vol, "effects"), 1.0));
    }
    zb_luon_free(&doc);
  } else {
    zb_warn("%s:%d: %s (configuration ignored)", path, err.line, err.message);
  }
  zb_free(e->a, text);
}

static void audio_fill(void *user, float *out, int frames) { zb_audio_mix(user, out, frames); }

static void host_sleep(void *ctx, unsigned ms) {
  zb_engine *e = ctx;
  zb_platform_sleep_ms(e->platform, ms);
}

static zb_gl_fn gl_loader(void *ctx, const char *name) { return (zb_gl_fn)zb_platform_gl_proc(ctx, name); }

/* Reads "<tick> <16 hex digits>" lines of <replay>.hashes, if present. */
static void load_expected_hashes(zb_engine *e) {
  char path[1100];
  snprintf(path, sizeof path, "%s.hashes", e->opt.replay_path);
  const zb_fs_api *fs = zb_platform_fs(e->platform);
  char *text = NULL;
  size_t len = 0;
  if (fs->read(fs->ctx, path, e->a, &text, &len) != ZB_OK) {
    return;
  }
  const char *p = text;
  while (*p) {
    char *end;
    unsigned long long tick = strtoull(p, &end, 10);
    if (end == p) {
      break;
    }
    p = end;
    unsigned long long hash = strtoull(p, &end, 16);
    if (end == p) {
      break;
    }
    p = end;
    zb_tick_hash th = {tick, hash};
    zb_array_push(&e->expected_hashes, &th);
    while (*p == '\n' || *p == '\r' || *p == ' ') {
      p++;
    }
  }
  zb_free(e->a, text);
  zb_info("replay: checking %zu state hash(es) from %s", e->expected_hashes.len, path);
}

static void write_recorded_hashes(zb_engine *e) {
  char path[1100];
  snprintf(path, sizeof path, "%s.hashes", e->opt.record_path);
  size_t cap = e->recorded_hashes.len * 40 + 1;
  char *text = zb_alloc(e->a, cap);
  if (!text) {
    return;
  }
  size_t n = 0;
  for (size_t i = 0; i < e->recorded_hashes.len; ++i) {
    const zb_tick_hash *th = zb_array_at(&e->recorded_hashes, i);
    char hex[17];
    zb_hash_hex(th->hash, hex);
    n += (size_t)snprintf(text + n, cap - n, "%llu %s\n", (unsigned long long)th->tick, hex);
  }
  const zb_fs_api *fs = zb_platform_fs(e->platform);
  if (fs->write(fs->ctx, path, text, n) != ZB_OK) {
    zb_error("could not write the state hashes to %s", path);
  }
  zb_free(e->a, text);
}

/* After every tick: record or check the state hash. */
static void check_state_hash(zb_engine *e) {
  if (e->recorder && e->ticks % ZB_HASH_INTERVAL == 0) {
    zb_tick_hash th = {e->ticks, zb_script_state_hash(e->script)};
    zb_array_push(&e->recorded_hashes, &th);
  }
  if (e->next_expected < e->expected_hashes.len) {
    const zb_tick_hash *want = zb_array_at(&e->expected_hashes, e->next_expected);
    if (want->tick == e->ticks) {
      e->next_expected++;
      uint64_t got = zb_script_state_hash(e->script);
      if (got != want->hash) {
        char a[17], b[17];
        zb_hash_hex(want->hash, a);
        zb_hash_hex(got, b);
        zb_error("replay diverged at tick %llu: expected state hash %s, got %s", (unsigned long long)e->ticks, a, b);
        e->replay_diverged = true;
        e->quit = true;
      }
    }
  }
}

static bool setup_replay(zb_engine *e) {
  if (e->opt.replay_path) {
    load_expected_hashes(e);
    const zb_fs_api *fs = zb_platform_fs(e->platform);
    size_t len = 0;
    if (fs->read(fs->ctx, e->opt.replay_path, e->a, &e->replay_data, &len) != ZB_OK) {
      zb_platform_show_error(e->platform, "Zauberer", "The replay file could not be read.");
      return false;
    }
    char err[200];
    e->replay = zb_input_replay_open(e->a, e->input, (const unsigned char *)e->replay_data, len, err, sizeof err);
    if (!e->replay) {
      zb_error("replay %s: %s", e->opt.replay_path, err);
      return false;
    }
    if (!e->opt.seed_set) {
      e->seed = zb_input_replay_seed(e->replay);
    }
  }
  if (e->opt.record_path) {
    e->recorder = zb_input_recorder_create(e->a, e->input, e->seed, zb_vfs_package_set_hash(e->vfs));
  }
  return true;
}

#ifdef __EMSCRIPTEN__
/* ---- Web: asset fetching and state for test drivers ----------------------------- */

typedef struct web_fetch {
  zb_engine *e;
  zb_vfs_req *req;
  char path[ZB_VFS_MAX_PATH * 2];
} web_fetch;

static void web_fetch_done(void *user, zb_result result) {
  web_fetch *wf = user;
  char *data = NULL;
  size_t len = 0;
  if (result == ZB_OK) {
    const zb_fs_api *fs = zb_platform_fs(wf->e->platform);
    result = fs->read(fs->ctx, wf->path, zb_vfs_allocator(wf->e->vfs), &data, &len);
  }
  zb_vfs_req_complete(wf->req, result, data, len);
  zb_free(wf->e->a, wf);
}

static void web_fetch_start(void *ctx, zb_vfs_req *req, const char *real) {
  zb_engine *e = ctx;
  web_fetch *wf = zb_alloc(e->a, sizeof(*wf));
  if (!wf) {
    zb_vfs_req_complete(req, ZB_ERR_NOMEM, NULL, 0);
    return;
  }
  wf->e = e;
  wf->req = req;
  snprintf(wf->path, sizeof wf->path, "%s", real);
  zb_result r = zb_platform_fetch(e->platform, real, web_fetch_done, wf);
  if (r != ZB_OK) {
    zb_free(e->a, wf);
    zb_vfs_req_complete(req, r, NULL, 0);
  }
}

static void web_state(void *user, char *out, size_t len) {
  zb_engine *e = user;
  bool ready = e->script != NULL && e->scripts_ready;
  snprintf(out, len,
           "{\"ticks\":%llu,\"frames\":%llu,\"input_mode\":\"%s\",\"audio_locked\":%s,"
           "\"audio_device\":%s,\"voices\":%zu,\"script_errors\":%zu,\"drawable\":[%d,%d],\"quit\":%s,"
           "\"xr\":{\"available\":%s,\"active\":%s,\"frames\":%llu}}",
           (unsigned long long)e->ticks, (unsigned long long)(e->render ? zb_render_get_stats(e->render)->frames : 0),
           e->input && zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? "touch" : "desktop",
           e->audio && zb_audio_is_locked(e->audio) ? "true" : "false",
           e->audio && zb_audio_has_device(e->audio) ? "true" : "false",
           e->audio ? zb_audio_active_voices(e->audio) : (size_t)0,
           ready ? zb_script_error_count(e->script) : (size_t)0, e->drawable_w, e->drawable_h,
           e->quit ? "true" : "false", e->xr.state.available ? "true" : "false", e->xr.state.active ? "true" : "false",
           (unsigned long long)e->xr.state.frames);
}
#endif

static void fail(zb_engine *e, const char *message) { zb_platform_show_error(e->platform, "Zauberer", message); }

/* ---- Creation --------------------------------------------------------------------- */

/* The world (the engine's noise world), its terrain view and the active tier:
 * heat and fire, surface water, wind and gases (concept 5.15: 384 m desktop,
 * 256 m web, 160 m touch). Made at the start and again when the game is reset. */
static bool start_sim(zb_engine *e, char *err, size_t err_len) {
  e->world = make_world(e, NULL, err, err_len);
  if (!e->world) {
    return false;
  }
  e->terrain_view = zb_terrain_view_create(e->a, e->render, e->vfs, "textures/terrain/atlas.lua", NULL);
#ifdef __EMSCRIPTEN__
  double active = zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? 160.0 : 256.0;
#else
  double active = zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? 160.0 : 384.0;
#endif
  zb_tier_config tc = {e->a, e->world, e->materials, active, e->seed, world_clock, e->platform};
  e->tier = e->terrain_view ? zb_tier_create(&tc) : NULL;
  if (!e->tier) {
    snprintf(err, err_len, "out of memory");
    return false;
  }
  e->fire = zb_tier_fire(e->tier);
  e->water = zb_tier_water(e->tier);
  e->air = zb_tier_air(e->tier);
  return true;
}

static void stop_sim(zb_engine *e) {
  zb_tier_destroy(e->tier);
  e->tier = NULL;
  e->fire = NULL;
  e->water = NULL;
  e->air = NULL;
  zb_terrain_view_destroy(e->terrain_view);
  e->terrain_view = NULL;
  zb_world_destroy(e->world);
  e->world = NULL;
  if (e->bundle) {
    zb_world_bundle_free(e->bundle);
    zb_free(e->a, e->bundle);
    e->bundle = NULL;
  }
}

/* Asks for the game to start over after this tick (engine.reset): only in
 * play (not in tests or scenarios) and not in a co-op session. */
static bool host_reset(void *ctx, char *err, size_t err_len) {
  zb_engine *e = ctx;
  if (e->mode != ZB_MODE_GAME) {
    snprintf(err, err_len, "only in play");
    return false;
  }
  if (zb_net_role_of(e->net) != ZB_NET_NONE) {
    snprintf(err, err_len, "not in a co-op session");
    return false;
  }
  e->reset_pending = true;
  return true;
}

/* The packages' scripts with the engine's services: made at the start and
 * again when the game is reset. */
static bool start_scripts(zb_engine *e, char *err, size_t err_len) {
  zb_script_config sc;
  memset(&sc, 0, sizeof sc);
  sc.a = e->a;
  sc.vfs = e->vfs;
  sc.input = e->input;
  sc.render = e->render;
  sc.audio = e->audio;
  sc.fs = zb_platform_fs(e->platform);
  sc.user_dir = e->user_dir;
  sc.host.ctx = e;
  sc.host.quit = host_quit;
  sc.host.get_info = host_info;
  sc.host.sim_time = host_time;
  sc.host.tick_count = host_ticks;
  sc.host.set_paused = host_pause;
  sc.host.hold_world = host_hold_world;
  sc.host.set_time_scale = host_time_scale;
  sc.host.set_fullscreen = host_fullscreen;
  sc.host.set_vsync = host_vsync;
  sc.host.rumble = host_rumble;
  sc.host.set_frame_cap = host_frame_cap;
  sc.host.save_bindings = host_save_bindings;
  sc.host.set_package = host_set_package;
  sc.host.set_flash = host_set_flash;
  sc.host.set_window_size = host_window_size;
  sc.host.sleep_ms = host_sleep;
  sc.host.user_data_changed = host_user_data_changed;
  sc.host.use_bundle = host_use_bundle;
  sc.host.reset = host_reset;
  zb_engine_xr_attach(e, &sc.host);
  sc.seed = e->seed;
  sc.world = e->world;
  sc.materials = e->materials;
  sc.fire = e->fire;
  sc.water = e->water;
  sc.air = e->air;
  sc.weather = zb_tier_weather(e->tier);
  sc.tier = e->tier;
  sc.net = e->net;
  sc.jobs = e->jobs;
  sc.test_api = e->mode != ZB_MODE_GAME;
#if defined(ZB_DEV)
  sc.dev = true;
#endif
#if defined(ZB_DEV) || !defined(NDEBUG)
  sc.instruction_budget = ZB_SCRIPT_DEFAULT_BUDGET;
#endif
  sc.coverage_path = e->opt.lua_coverage_path;
  e->script = zb_script_create(&sc, err, err_len);
  if (!e->script) {
    return false;
  }
  zb_script_run_packages(e->script);
  e->scripts_ready = true;
  if (e->mode == ZB_MODE_GAME && getenv("ZB_CRASH_TEST")) { /* (tests: a fatal error on purpose) */
    zb_assert_fail("a crash test", __FILE__, __LINE__);
  }
  zb_script_init_hooks(e->script);
  if (zb_input_take_mode_change(e->input)) {
    zb_script_event(e->script, "input_mode", 0, 0, zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? "touch" : "desktop");
  }
  return true;
}

/* The game starts over as at its first start: the scripts end (without their
 * shutdown hooks: nothing is saved), sounds stop, saved games are deleted (the
 * scripts already cut their save data down to what is kept), and the world,
 * the simulation and the scripts are made anew. */
static void reset_game(zb_engine *e) {
  e->reset_pending = false;
  e->world_held = false;
  zb_info("resetting the game to its first start");
  zb_script_destroy(e->script);
  e->script = NULL;
  e->scripts_ready = false;
  zb_audio_stop_all(e->audio);
  const zb_fs_api *fs = zb_platform_fs(e->platform);
  static const char *const folders[] = {"saves", "worlds"};
  for (size_t i = 0; i < sizeof folders / sizeof folders[0]; ++i) {
    char path[1100];
    snprintf(path, sizeof path, "%s%s", e->user_dir, folders[i]);
    zb_result r = zb_fs_remove_tree(fs, e->a, path);
    if (r != ZB_OK) {
      zb_warn("could not delete %s (%s)", path, zb_result_str(r));
    }
  }
  zb_platform_user_data_sync(e->platform);
  stop_sim(e);
  zb_loop_set_paused(&e->loop, false);
  zb_loop_set_time_scale(&e->loop, 1.0);
  e->flash = 0;
  e->strikes_seen = 0;
  char err[1600];
  if (!start_sim(e, err, sizeof err) || !start_scripts(e, err, sizeof err)) {
    fail(e, err);
    e->quit = true;
    e->exit_code = 1;
    return;
  }
  zb_info("the game was reset");
}

zb_host_status zb_engine_create(int argc, char **argv, zb_engine **out) {
  *out = NULL;
  zb_options opt;
  char err[1600];
  if (zb_options_parse(&opt, argc, argv, err, sizeof err) != ZB_OK) {
    fprintf(stderr, "zauberer: %s\n", err);
    return ZB_HOST_FAILURE;
  }
  if (opt.help || opt.version) {
    fputs(opt.help ? zb_options_usage() : "zauberer " ZB_VERSION " (scripting API " ZB_API_VERSION ")\n", stdout);
    return ZB_HOST_SUCCESS;
  }
  const zb_allocator *a = zb_heap_allocator();
  zb_engine *e = zb_calloc(a, sizeof(*e));
  if (!e) {
    return ZB_HOST_FAILURE;
  }
  *out = e;
  e->a = a;
  zb_array_init(&e->expected_hashes, a, sizeof(zb_tick_hash));
  zb_array_init(&e->recorded_hashes, a, sizeof(zb_tick_hash));
  e->opt = opt;
  e->mode = opt.test_path ? ZB_MODE_TEST : (opt.scenario_path ? ZB_MODE_SCENARIO : ZB_MODE_GAME);
  e->headless = opt.headless || e->mode == ZB_MODE_TEST;
  e->seed = opt.seed_set ? opt.seed : 0x5a617562u;
  e->flash_strength = 1.0f;
  zb_platform_language(e->language, sizeof e->language);
  zb_loop_init(&e->loop);
  e->platform = zb_platform_create(a);
  if (!e->platform) {
    return ZB_HOST_FAILURE;
  }
  const zb_fs_api *fs = zb_platform_fs(e->platform);

  /* Content folder next to the binary (or --assets). */
  if (opt.assets_dir) {
    snprintf(e->assets_dir, sizeof e->assets_dir, "%s", opt.assets_dir);
  } else {
    snprintf(e->assets_dir, sizeof e->assets_dir, "%sassets", zb_platform_base_path(e->platform));
  }
  zb_fs_stat st;
  if (fs->stat(fs->ctx, e->assets_dir, &st) != ZB_OK || !st.is_dir) {
    snprintf(err, sizeof err,
             "The game content was not found.\n\nExpected the 'assets' folder at:\n%s\n\n"
             "Reinstall the game or start it with --assets <folder>.",
             e->assets_dir);
    fail(e, err);
    return ZB_HOST_FAILURE;
  }

  /* User data directory. */
  if (opt.user_dir) {
    snprintf(e->user_dir, sizeof e->user_dir, "%s", opt.user_dir);
    fs->mkdirs(fs->ctx, e->user_dir);
  } else if (zb_platform_user_dir(e->platform, e->user_dir, sizeof e->user_dir) != ZB_OK) {
    snprintf(e->user_dir, sizeof e->user_dir, "./user/");
  }
  ensure_slash(e->user_dir, sizeof e->user_dir);
  /* A player's game keeps the last lines logged for a crash log in the user folder. */
  if (e->mode == ZB_MODE_GAME) {
    zb_crash_install(e->user_dir, !e->headless || getenv("ZB_CRASH_TEST") != NULL);
  }

  /* Jobs, packages. */
  unsigned cpus = zb_platform_cpu_count(e->platform);
  unsigned workers = cpus > 1 ? cpus - 1 : 1;
#ifdef __EMSCRIPTEN__
  workers = workers > 3 ? 3 : workers; /* the page's pthread pool holds 4 workers */
#endif
  e->jobs = zb_jobs_create(a, zb_platform_threads(e->platform), workers);
  if (!e->jobs) {
    zb_warn("worker threads could not be started; loading runs on the main thread");
    e->jobs = zb_jobs_create(a, NULL, 0);
  }
  e->vfs = zb_vfs_create(a, fs, e->jobs);
  if (!e->jobs || !e->vfs) {
    return ZB_HOST_FAILURE;
  }
#ifdef __EMSCRIPTEN__
  if (zb_platform_has_fetch(e->platform)) {
    zb_vfs_fetcher fetcher = {e, web_fetch_start};
    zb_vfs_set_fetcher(e->vfs, &fetcher);
  }
  zb_platform_set_state_provider(e->platform, web_state, e);
#endif
  char root[1100];
  zb_vfs_add_root(e->vfs, e->assets_dir);
  snprintf(root, sizeof root, "%smods", zb_platform_base_path(e->platform));
  zb_vfs_add_root(e->vfs, root);
  snprintf(root, sizeof root, "%smods", e->user_dir);
  zb_vfs_add_root(e->vfs, root);
  load_package_choices(e);
  if (zb_vfs_mount(e->vfs, ZB_API_VERSION_MAJOR, ZB_API_VERSION_MINOR) != ZB_OK || zb_vfs_load_count(e->vfs) == 0) {
    snprintf(err, sizeof err, "No usable content package was found in:\n%s", e->assets_dir);
    fail(e, err);
    return ZB_HOST_FAILURE;
  }

  /* Window and renderer. */
  zb_render_backend *backend = NULL;
  if (!e->headless) {
    zb_window_desc desc = {"Zauberer", 1280, 720, false};
    const char *size = getenv("ZB_WINDOW_SIZE");
    if (size) {
      sscanf(size, "%dx%d", &desc.width, &desc.height);
    }
    if (zb_platform_open_window(e->platform, &desc, err, sizeof err) != ZB_OK) {
      fail(e, err);
      return ZB_HOST_FAILURE;
    }
    zb_platform_drawable_size(e->platform, &e->drawable_w, &e->drawable_h);
    backend =
        zb_render_gl_backend(a, gl_loader, e->platform, zb_platform_is_gles(e->platform), e->vfs, err, sizeof err);
    if (!backend) {
      fail(e, err);
      return ZB_HOST_FAILURE;
    }
  } else {
    backend = zb_render_null_backend(a);
    e->drawable_w = 1280;
    e->drawable_h = 720;
  }
  e->render = zb_render_create(a, e->vfs, backend);
  if (!e->render) {
    return ZB_HOST_FAILURE;
  }
  zb_render_set_view_count(e->render, opt.debug_views);

  /* Audio. */
  e->audio = zb_audio_create(a, e->vfs, zb_platform_threads(e->platform));
#ifdef __EMSCRIPTEN__
  zb_audio_set_locked(e->audio, !e->headless);
#else
  if (!e->headless) {
    int rate = 0;
    zb_audio_set_device(e->audio, zb_platform_audio_open(e->platform, audio_fill, e->audio, &rate) == ZB_OK);
  }
#endif

  /* Input. */
  e->input = zb_input_create(a);
  if (!e->audio || !e->input) {
    return ZB_HOST_FAILURE;
  }
  if (zb_platform_touch_primary(e->platform)) {
    zb_input_set_mode(e->input, ZB_INPUT_TOUCH);
  }
  load_input_defaults(e);
  load_user_config(e);
  if (!setup_replay(e)) {
    return ZB_HOST_FAILURE;
  }

  /* Plants: the species registry against the sprite atlas (none if missing). */
  char *species = NULL, *atlas = NULL;
  size_t species_len = 0, atlas_len = 0;
  if (zb_vfs_read(e->vfs, "data/flora.lua", a, &species, &species_len) == ZB_OK &&
      zb_vfs_read(e->vfs, "sprites/flora.lua", a, &atlas, &atlas_len) == ZB_OK &&
      zb_flora_parse(&e->flora, a, species, species_len, atlas, atlas_len, err, sizeof err) != ZB_OK) {
    zb_warn("no plants: %s", err);
  }
  zb_free(a, species);
  zb_free(a, atlas);

  load_materials(e);

  /* World: planet, terrain and chunk streaming around the scripts' focus points. */
  if (!start_sim(e, err, sizeof err)) {
    fail(e, err);
    return ZB_HOST_FAILURE;
  }
  e->water_view = zb_water_view_create(a, e->render);
  e->body_view = e->materials ? zb_body_view_create(a, e->render, e->materials) : NULL;
  e->creature_view = zb_creature_view_create(a, e->render);
  if (!e->water_view || (e->materials && !e->body_view) || !e->creature_view) {
    return ZB_HOST_FAILURE;
  }
  e->smoke_sprite = zb_render_load_sprite(e->render, "sprites/smoke.lua");
  e->rain_sprite = zb_render_load_sprite(e->render, "sprites/rain.lua");
  e->snow_sprite = zb_render_load_sprite(e->render, "sprites/snow.lua");
  e->flame_sprite = zb_render_load_sprite(e->render, "sprites/flame.lua");
  zb_creature_view_set_shadow(e->creature_view, zb_render_load_model(e->render, "models/shadow.glb"));

  /* Co-op session: the same world (seed) and package set on every peer. */
  zb_net_config nc;
  memset(&nc, 0, sizeof nc);
  nc.a = a;
  nc.world_seed = e->seed;
  nc.package_hash = zb_vfs_package_set_hash(e->vfs);
  nc.clock_ns = world_clock;
  nc.clock_ctx = e->platform;
  e->net = zb_net_create(&nc);
  if (!e->net) {
    return ZB_HOST_FAILURE;
  }
  if (opt.host_port >= 0 || opt.join_url) {
    uint16_t bound = 0;
    zb_transport *t = opt.join_url ? zb_ws_client_create(a, opt.join_url, err, sizeof err)
                                   : zb_ws_server_create(a, (uint16_t)opt.host_port, &bound, err, sizeof err);
    if (!t) {
      fail(e, err);
      return ZB_HOST_FAILURE;
    }
    if (opt.join_url) {
      zb_net_join(e->net, t);
      zb_info("joining %s", opt.join_url);
    } else {
      zb_net_host(e->net, t);
      zb_info("hosting a co-op session on port %u", (unsigned)bound);
    }
  }

  /* Scripts. */
  if (!start_scripts(e, err, sizeof err)) {
    fail(e, err);
    return ZB_HOST_FAILURE;
  }
  e->overlay_font = zb_render_load_font(e->render, "fonts/pixel.lua");

  if (e->mode == ZB_MODE_TEST) {
    int failures = zb_script_run_tests(e->script, opt.test_path, opt.junit_path);
    e->quit = true;
    e->exit_code = failures == 0 ? 0 : 1;
  } else if (e->mode == ZB_MODE_SCENARIO) {
    char golden[1100];
    snprintf(golden, sizeof golden, "%s", opt.scenario_path);
    char *slash = strrchr(golden, '/');
    if (slash) {
      snprintf(slash, sizeof golden - (size_t)(slash - golden), "/../golden");
    } else {
      snprintf(golden, sizeof golden, "../golden");
    }
    const char *outdir = getenv("ZB_GOLDEN_OUT");
    zb_script_set_golden_dirs(e->script, golden, outdir ? outdir : "golden-out");
    if (zb_script_scenario_start(e->script, opt.scenario_path) != ZB_OK) {
      return ZB_HOST_FAILURE;
    }
  }
  return ZB_HOST_CONTINUE;
}

/* ---- Running ------------------------------------------------------------------------ */

/* Rain or snow falling around the camera. */
#define DROPS 400

static void draw_precipitation(zb_engine *e, zb_vec3 eye) {
  const zb_weather *w = &zb_tier_weather(e->tier)->now;
  bool snow = w->snow > w->rain;
  double rate = snow ? w->snow : w->rain;
  int n = (int)(rate * 80.0);
  n = n > DROPS ? DROPS : n;
  double t = (double)e->ticks / (double)ZB_TICK_HZ, fall = snow ? 1.2 : 9.0, wind = snow ? 0.6 : 0.15;
  for (int i = 0; i < n; ++i) {
    uint64_t h = zb_hash_combine(0x7261696eull, (uint64_t)i);
    float dx = (float)((double)(h & 0xffff) / 65536.0 * 60.0 - 30.0);
    float dz = (float)((double)((h >> 16) & 0xffff) / 65536.0 * 60.0 - 30.0);
    double phase = (double)((h >> 32) & 0xffff) / 65536.0 * 30.0, y = fmod(t * fall + phase, 30.0);
    zb_vec3 p = zb_v3(eye.x + dx + (float)(w->wind_east * wind * y / fall), eye.y + 15.0f - (float)y,
                      eye.z + dz - (float)(w->wind_north * wind * y / fall));
    zb_render_draw_sprite(e->render, snow ? e->snow_sprite : e->rain_sprite, p, 1.0f, t + i * 0.1);
  }
}

static void tick(zb_engine *e) {
  zb_vfs_poll(e->vfs);
  if (e->replay) {
    if (!zb_input_replay_next(e->replay, e->input)) {
      zb_info("replay finished after %llu ticks", (unsigned long long)e->ticks);
      e->quit = true;
      return;
    }
  } else {
    zb_input_sample(e->input, zb_platform_now_ns(e->platform));
  }
  if (e->recorder) {
    zb_input_recorder_add(e->recorder, e->input);
  }
  zb_audio_tick(e->audio, zb_loop_tick_seconds());
  e->ticks++;
  if (!e->world_held) { /* (held: input and scripts go on, the world stands still) */
    zb_world_advance_time(e->world, zb_loop_tick_seconds());
    zb_tier_update(e->tier, zb_loop_tick_seconds());
  }
  zb_net_update(e->net);
  zb_script_tick(e->script, zb_loop_tick_seconds());
  check_state_hash(e);
}

static void frame(zb_engine *e, double alpha);

/* One step of the headless and scenario modes: a tick unless paused, then a frame. */
static void step(zb_engine *e) {
  e->steps++;
  if (!e->loop.paused) {
    tick(e);
  } else {
    zb_vfs_poll(e->vfs);
  }
  frame(e, 0.0);
}

/* Day and night from the world's sky over the camera, when the scripts ask for it. */
static void apply_daylight(zb_engine *e, zb_vec3 eye) {
  zb_daylight d;
  zb_daylight_compute(zb_world_calendar(e->world), zb_world_time(e->world), zb_world_origin(e->world), eye, &d);
  const zb_weather_control *wc = zb_tier_weather(e->tier);
  zb_daylight_overcast(&d, wc->now.cloud);
  if (wc->strikes != e->strikes_seen) { /* lightning: a few frames of white light */
    e->strikes_seen = wc->strikes;
    e->flash = 4;
  }
  if (e->flash > 0) {
    e->flash--;
    float k = e->flash_strength;
    d.ambient = zb_v3_add(d.ambient, zb_v3(1.2f * k, 1.2f * k, 1.3f * k));
  }
  zb_atmosphere a = d.atmosphere;
  const zb_atmosphere *cur = zb_render_atmosphere(e->render);
  a.fog_density = cur->fog_density; /* the scripts' visibility stays */
  zb_render_set_atmosphere(e->render, &a);
  zb_render_set_light(e->render, d.light_dir, d.light_color, d.ambient);
  zb_terrain_view_set_season(e->terrain_view, (float)d.sky.season);
}

#define FLAME_RANGE 400.0f      /* metres: flames and smoke drawn around the camera */
#define FIRE_LIGHT_RANGE 150.0f /* metres: fires this near the camera light their surroundings */
#define BODY_RANGE 600.0f       /* metres: rigid bodies drawn around the camera */
#define CREATURE_RANGE 500.0f   /* metres: creatures drawn around the camera */

/* Smoke puffs over the smokiest cells near the camera. */
#define PUFFS 256
#define PUFF_CANDIDATES 4096
#define PUFF_MIN 2e-5 /* kg/m^3 */

typedef struct puff {
  zb_planet_pos pos;
  float amount, dist;
} puff;

typedef struct puff_pick {
  const zb_origin *origin;
  const zb_planet *planet;
  zb_vec3 eye;
  puff *list;
  int n;
} puff_pick;

static void pick_puff(void *ctx, const zb_planet_pos *pos, double kg_m3) {
  puff_pick *pp = ctx;
  zb_vec3 p = zb_origin_to_local(pp->origin, pp->planet, pos);
  zb_vec3 d = zb_v3_sub(p, pp->eye);
  d.y = 0.0f;
  float dist = zb_v3_length(d);
  if (dist <= FLAME_RANGE && pp->n < PUFF_CANDIDATES) {
    pp->list[pp->n++] = (puff){*pos, (float)kg_m3, dist};
  }
}

static int smokier(const void *a, const void *b) {
  float x = ((const puff *)a)->amount, y = ((const puff *)b)->amount;
  return x > y ? -1 : (x < y);
}

static void draw_smoke(zb_engine *e, zb_vec3 eye) {
  zb_air_stats st;
  zb_air_get_stats(e->air, &st);
  if (st.awake == 0) {
    return;
  }
  puff *list = zb_alloc(e->a, sizeof(puff) * PUFF_CANDIDATES);
  if (!list) {
    return;
  }
  puff_pick pp = {zb_world_origin(e->world), zb_world_planet(e->world), eye, list, 0};
  zb_air_each(e->air, ZB_GAS_SMOKE, PUFF_MIN, pick_puff, &pp);
  qsort(list, (size_t)pp.n, sizeof *list, smokier);
  double t = (double)e->ticks / (double)ZB_TICK_HZ;
  for (int i = 0; i < pp.n && i < PUFFS; ++i) {
    float k = list[i].amount / 1e-3f;
    k = k > 1.0f ? 1.0f : k;
    zb_planet_pos p = list[i].pos;
    p.alt = (float)zb_world_ground_height(e->world, &p) + 6.0f + 18.0f * k; /* thick smoke towers */
    zb_vec3 at = zb_origin_to_local(pp.origin, pp.planet, &p);
    zb_render_draw_sprite(e->render, e->smoke_sprite, at, 0.6f + 1.4f * k, t + (double)(i % 7) * 0.31);
  }
  zb_free(e->a, list);
}

/* Flames on the burning cells nearest the camera. */
#define FLAMES 512
#define FLAME_CANDIDATES 8192

typedef struct flame {
  zb_vec3 pos;
  float dist, scale;
  uint32_t seed;
} flame;

typedef struct flame_pick {
  const zb_origin *origin;
  const zb_planet *planet;
  zb_vec3 eye;
  flame *list;
  int n;
} flame_pick;

static void pick_flame(void *ctx, const zb_planet_pos *pos, double intensity, double fuel) {
  (void)intensity;
  flame_pick *fp = ctx;
  zb_vec3 p = zb_origin_to_local(fp->origin, fp->planet, pos);
  float d = zb_v3_length(zb_v3_sub(p, fp->eye));
  if (d <= FLAME_RANGE && fp->n < FLAME_CANDIDATES) {
    float s = 0.7f + 0.25f * (float)fuel;
    fp->list[fp->n++] = (flame){p, d, s > 3.0f ? 3.0f : s, (uint32_t)(pos->lx * 131.0f + pos->ly * 17.0f)};
  }
}

static int nearer(const void *a, const void *b) {
  float x = ((const flame *)a)->dist, y = ((const flame *)b)->dist;
  return x < y ? -1 : (x > y);
}

static void draw_flames(zb_engine *e, zb_vec3 eye) {
  zb_fire_stats st;
  zb_fire_get_stats(e->fire, &st);
  if (st.burning == 0) {
    return;
  }
  flame *list = zb_alloc(e->a, sizeof(flame) * FLAME_CANDIDATES);
  if (!list) {
    return;
  }
  flame_pick fp = {zb_world_origin(e->world), zb_world_planet(e->world), eye, list, 0};
  zb_fire_each_burning(e->fire, pick_flame, &fp);
  qsort(list, (size_t)fp.n, sizeof *list, nearer);
  double t = (double)e->ticks / (double)ZB_TICK_HZ;
  for (int i = 0; i < fp.n && i < FLAMES; ++i) {
    zb_render_draw_sprite(e->render, e->flame_sprite, list[i].pos, list[i].scale, t + (list[i].seed % 97) * 0.013);
  }
  /* The nearest fires light the ground around them: up to two lights, at least 8 m apart. */
  int lit = 0;
  zb_vec3 first = zb_v3(0, 0, 0);
  for (int i = 0; i < fp.n && lit < 2; ++i) {
    if (list[i].dist > FIRE_LIGHT_RANGE) {
      break;
    }
    if (lit == 1 && zb_v3_length(zb_v3_sub(list[i].pos, first)) < 8.0f) {
      continue;
    }
    zb_point_light l = {zb_v3_add(list[i].pos, zb_v3(0, 1.0f, 0)), 12.0f, zb_v3(1.3f, 0.75f, 0.3f)};
    if (!zb_render_add_frame_light(e->render, l)) {
      break;
    }
    first = list[i].pos;
    lit++;
  }
  zb_free(e->a, list);
}

/* Terrain and the sky's horizon, for the camera the scripts set. */
static void draw_world(zb_engine *e) {
  zb_vec3 eye = zb_render_camera_eye(e->render);
  if (zb_render_daylight(e->render)) {
    apply_daylight(e, eye);
  }
  if (!e->headless) { /* headless runs draw nothing: no meshes to build */
    zb_terrain_view_draw(e->terrain_view, e->world, eye);
    if (e->fire) {
      draw_flames(e, eye);
    }
    zb_body_view_draw(e->body_view, zb_tier_bodies(e->tier), e->world, eye, BODY_RANGE);
    zb_creature_view_draw(e->creature_view, zb_tier_creatures(e->tier), e->world, eye, CREATURE_RANGE,
                          (double)e->ticks / (double)ZB_TICK_HZ);
    zb_water_view_draw(e->water_view, e->water, e->world, (double)e->ticks / (double)ZB_TICK_HZ);
    draw_smoke(e, eye);
    draw_precipitation(e, eye);
  }
  const zb_atmosphere *cur = zb_render_atmosphere(e->render);
  if (!cur->enabled) {
    return;
  }
  zb_atmosphere a = *cur;
  const zb_origin *o = zb_world_origin(e->world);
  zb_dvec3 c = zb_origin_to_cart(o, eye);
  double len = sqrt(c.x * c.x + c.y * c.y + c.z * c.z);
  zb_dvec3 d = {c.x / len, c.y / len, c.z / len};
  a.up = zb_v3((float)(d.x * o->east.x + d.y * o->east.y + d.z * o->east.z),
               (float)(d.x * o->up.x + d.y * o->up.y + d.z * o->up.z),
               (float)-(d.x * o->north.x + d.y * o->north.y + d.z * o->north.z));
  a.horizon_dip = zb_horizon_dip(zb_world_planet(e->world)->radius, len - zb_world_planet(e->world)->radius);
  zb_render_set_atmosphere(e->render, &a);
}

static void frame(zb_engine *e, double alpha) {
  zb_world_update(e->world);
  zb_render_begin(e->render, e->drawable_w, e->drawable_h);
  /* Game time animates the water, so captures of a tick are reproducible. */
  zb_render_set_time(e->render, ((double)e->ticks + alpha) / (double)ZB_TICK_HZ);
  zb_script_frame(e->script, alpha);
  draw_world(e);
#ifdef ZB_DEV
  /* On-screen script errors in development builds. */
  size_t n = zb_script_error_count(e->script);
  static const float red[4] = {1.0f, 0.3f, 0.3f, 1.0f};
  for (size_t i = 0; i < n && i < 4; ++i) {
    zb_render_draw_text(e->render, e->overlay_font, zb_script_error(e->script, n - 1 - i), 4.0f,
                        4.0f + (float)i * 10.0f, 1.0f, red);
  }
#endif
  zb_render_end(e->render);
}

static zb_host_status finish(zb_engine *e) {
  if (e->script) {
    char hex[17];
    zb_hash_hex(zb_script_state_hash(e->script), hex);
    zb_info("state hash at tick %llu: %s", (unsigned long long)e->ticks, hex);
  }
  if (e->replay_diverged) {
    return ZB_HOST_FAILURE;
  }
  if (e->mode == ZB_MODE_SCENARIO) {
    int failures = zb_script_scenario_failures(e->script);
    if (failures) {
      zb_error("scenario '%s': %d failure(s)", zb_script_scenario_name(e->script), failures);
      return ZB_HOST_FAILURE;
    }
    zb_info("scenario '%s': passed after %llu ticks", zb_script_scenario_name(e->script), (unsigned long long)e->ticks);
  }
  return e->exit_code == 0 ? ZB_HOST_SUCCESS : ZB_HOST_FAILURE;
}

static void run_scenario(zb_engine *e) {
  /* Windowed scenarios run one step per iteration so window events arrive in between. */
  unsigned budget = e->headless ? HEADLESS_BATCH : 1u;
  while (budget-- > 0 && !e->quit) {
    if (e->scenario_pending == 0) {
      uint64_t ticks = 0;
      if (!zb_script_scenario_resume(e->script, &ticks)) {
        e->quit = true;
        return;
      }
      e->scenario_pending = ticks;
      if (ticks == 0) {
        zb_vfs_poll(e->vfs);
        frame(e, 0.0);
        continue;
      }
    }
    step(e);
    e->scenario_pending--;
  }
}

zb_host_status zb_engine_iterate(zb_engine *e) {
  if (e->reset_pending && !e->xr.in_frame) {
    reset_game(e);
  }
  if (e->quit) {
    return finish(e);
  }
  if (zb_engine_xr_takes_over(e)) {
    return e->quit ? finish(e) : ZB_HOST_CONTINUE; /* a running XR session's frames drive the step */
  }
  uint64_t now = zb_platform_now_ns(e->platform);
  zb_script_poll_reload(e->script, now);
  if (e->mode == ZB_MODE_SCENARIO) {
    run_scenario(e);
  } else if (e->headless) {
    for (unsigned i = 0; i < HEADLESS_BATCH && !e->quit && !e->reset_pending; ++i) {
      if (e->opt.ticks >= 0 && e->steps >= (uint64_t)e->opt.ticks) {
        e->quit = true;
        break;
      }
      step(e);
    }
  } else {
    unsigned n = zb_loop_advance(&e->loop, now);
    for (unsigned i = 0; i < n && !e->quit && !e->reset_pending; ++i) {
      if (e->opt.ticks >= 0 && e->ticks >= (uint64_t)e->opt.ticks) {
        e->quit = true;
        break;
      }
      tick(e);
    }
    zb_vfs_poll(e->vfs);
    frame(e, zb_loop_alpha(&e->loop));
  }
  if (!e->headless && !e->xr.in_frame) {
    zb_platform_swap(e->platform);
#ifndef __EMSCRIPTEN__
    if (e->frame_cap > 0) { /* (the browser paces its own frames) */
      uint64_t period = 1000000000ull / e->frame_cap;
      uint64_t spent = zb_platform_now_ns(e->platform) - e->frame_ns;
      if (e->frame_ns != 0 && spent < period) {
        zb_platform_sleep_ms(e->platform, (unsigned)((period - spent) / 1000000ull));
      }
    }
    e->frame_ns = zb_platform_now_ns(e->platform);
#endif
    if (!e->first_frame_shown) {
      e->first_frame_shown = true;
      zb_info("first frame presented (%dx%d)", e->drawable_w, e->drawable_h);
    }
  }
  /* Inside an XR frame the session ends first; the window loop finishes. */
  return e->quit && !e->xr.in_frame ? finish(e) : ZB_HOST_CONTINUE;
}

zb_host_status zb_engine_event(zb_engine *e, const zb_event *ev) {
  switch (ev->type) {
    case ZB_EV_QUIT: e->quit = true; return finish(e);
    case ZB_EV_RESIZE:
      e->drawable_w = ev->u.resize.width;
      e->drawable_h = ev->u.resize.height;
      zb_script_event(e->script, "resize", e->drawable_w, e->drawable_h, NULL);
      break;
    case ZB_EV_FOCUS: zb_script_event(e->script, "focus", ev->u.focus.on ? 1 : 0, 0, NULL); break;
    case ZB_EV_AUDIO_UNLOCKED:
      if (zb_audio_is_locked(e->audio)) {
        int rate = 0;
        zb_audio_set_device(e->audio, zb_platform_audio_open(e->platform, audio_fill, e->audio, &rate) == ZB_OK);
        zb_audio_set_locked(e->audio, false);
        zb_script_event(e->script, "audio_unlocked", 0, 0, NULL);
      }
      break;
    default:
      if (!e->replay) {
        zb_input_handle_event(e->input, ev);
      }
      break;
  }
  if (zb_input_take_mode_change(e->input)) {
    zb_script_event(e->script, "input_mode", 0, 0, zb_input_get_mode(e->input) == ZB_INPUT_TOUCH ? "touch" : "desktop");
  }
  return ZB_HOST_CONTINUE;
}

void zb_engine_destroy(zb_engine *e) {
  if (!e) {
    return;
  }
  zb_crash_uninstall();
  if (e->script && e->scripts_ready) {
    zb_script_shutdown(e->script);
  }
  if (e->recorder && e->platform) {
    if (e->script && e->ticks % ZB_HASH_INTERVAL != 0) {
      zb_tick_hash th = {e->ticks, zb_script_state_hash(e->script)};
      zb_array_push(&e->recorded_hashes, &th);
    }
    write_recorded_hashes(e);
    size_t len = 0;
    const unsigned char *bytes = zb_input_recorder_bytes(e->recorder, &len);
    const zb_fs_api *fs = zb_platform_fs(e->platform);
    if (!bytes || fs->write(fs->ctx, e->opt.record_path, bytes, len) != ZB_OK) {
      zb_error("could not write the input recording to %s", e->opt.record_path);
    }
  }
  zb_script_destroy(e->script);
  zb_terrain_view_destroy(e->terrain_view);
  zb_net_destroy(e->net);
  zb_water_view_destroy(e->water_view);
  zb_body_view_destroy(e->body_view);
  zb_creature_view_destroy(e->creature_view);
  zb_tier_destroy(e->tier);
  zb_world_destroy(e->world);
  if (e->materials) {
    zb_materials_free(e->materials);
    zb_free(e->a, e->materials);
  }
  if (e->bundle) {
    zb_world_bundle_free(e->bundle);
    zb_free(e->a, e->bundle);
  }
  zb_input_recorder_destroy(e->recorder);
  zb_input_replay_close(e->replay);
  zb_free(e->a, e->replay_data);
  zb_array_free(&e->expected_hashes);
  zb_array_free(&e->recorded_hashes);
  if (e->platform) {
    zb_platform_audio_close(e->platform);
  }
  zb_audio_destroy(e->audio);
  zb_render_destroy(e->render);
  zb_input_destroy(e->input);
  zb_vfs_destroy(e->vfs);
  zb_jobs_destroy(e->jobs);
  if (e->platform) {
    zb_platform_user_data_sync(e->platform);
  }
  zb_platform_destroy(e->platform);
  zb_free(e->a, e);
}
