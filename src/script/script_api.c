/* SPDX-License-Identifier: MIT */
/* Lua bindings: engine, vfs, input, render, audio, save (world: script_world.c). */
#include "script/script_internal.h"

#include "core/event.h"
#include "core/keys.h"
#include "core/log.h"
#include "core/luon.h"
#include "core/version.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define SAVE_FILE "save.lua"
#define REG_SAVE "zb.save"

static zb_script *S(lua_State *L) { return zb_script_from(L); }

/* ---- API types (documentation, see tools/gen_api_docs.py) ---------------------
 *
 * @luaclass EngineInfo
 * @field version string Engine version, e.g. "1.0.0-rc.1"
 * @field api string Scripting API version, e.g. "1.0"
 * @field platform string "windows", "linux", "macos", "web" or "web-node"
 * @field build string "development" or "release"
 * @field input_mode string "desktop" or "touch"
 * @field drawable_size integer[] Drawable width and height in pixels
 * @field seed integer The run's random seed
 * @field language string The player's preferred language ("en", "de"): the system's, or ZB_LANGUAGE
 * @field play boolean A player's game (not a test, a scenario or a replay)
 *
 * @luaclass PackageInfo
 * @field id string Package id
 * @field name string Display name
 * @field version string Package version
 * @field license string License of the package's code
 * @field license_assets string License of the package's assets
 * @field enabled boolean Whether the package is loaded
 * @field turned_off boolean Whether the player turned it off (from the next start)
 * @field load_order integer? Position in the load order (enabled packages)
 * @field error string? Why the package is disabled
 *
 * @luaclass Credit
 * @field package string Package id, or "engine" for third-party code
 * @field kind string "asset" or "code"
 * @field file string? Asset path inside the package
 * @field name string? Name of the third-party component
 * @field author string? Author of the asset
 * @field source string? Where the asset or code comes from
 * @field license string SPDX license identifier
 *
 * @luaclass DirEntry
 * @field name string File or directory name
 * @field dir boolean Whether it is a directory
 *
 * @luaclass ActionState
 * @field pressed boolean Went down this tick
 * @field released boolean Went up this tick
 * @field held boolean Is down
 * @field x number Axis value (axis1, axis2)
 * @field y number Second axis value (axis2)
 *
 * @luaclass Camera
 * @field eye number[]? Eye position {x, y, z} (default {0, 1.5, 4})
 * @field target number[]? Point looked at (default the origin)
 * @field up number[]? Up direction (default {0, 1, 0})
 * @field fov number? Vertical field of view in degrees (default 60)
 * @field near number? Near plane (default 0.1)
 * @field far number? Far plane (default 500)
 *
 * @luaclass Atmosphere
 * @field enabled boolean? Draw the sky and apply fog (default true)
 * @field zenith number[]? Sky colour overhead {r, g, b}
 * @field horizon number[]? Sky colour at the horizon, also the fog colour
 * @field sun number[]? Direction towards the sun (render coordinates)
 * @field sun_color number[]? Colour of the sun disc and glow
 * @field fog_distance number? Distance at which fog hides 98 % of the scene (0 = no fog)
 *
 * @luaclass Palette
 * @field lut string? 32x32x32 lookup table image (default "palettes/base_lut.png")
 * @field bayer string? 8x8 ordered-dither matrix image (default "palettes/bayer8.png")
 * @field dither number? Dither amplitude in colour units (default 0.08)
 *
 * @luaclass Light
 * @field direction number[]? Direction the light travels
 * @field color number[]? Light colour
 * @field ambient number[]|number? Ambient colour
 *
 * @luaclass Transform
 * @field position number[]? Translation {x, y, z}
 * @field rotation number[]? Euler angles in degrees (applied Y, X, Z)
 * @field scale number[]|number? Scale per axis or uniform
 *
 * @luaclass RenderStats
 * @field internal_width integer Internal framebuffer width
 * @field internal_height integer Internal framebuffer height
 * @field scale integer Integer upscale factor, 0 when scaled fractionally
 * @field out_x integer Destination rectangle in the window
 * @field out_y integer Destination rectangle in the window
 * @field out_width integer Destination rectangle in the window
 * @field out_height integer Destination rectangle in the window
 * @field drawable_width integer Window drawable width in pixels
 * @field drawable_height integer Window drawable height in pixels
 * @field views integer Rendered views (2 in stereo)
 * @field model_draws integer Model draw items
 * @field sprite_draws integer Sprite draw items
 * @field terrain_items integer Terrain chunk draw items (after culling)
 * @field terrain_triangles integer Terrain triangles drawn
 * @field water_items integer Water surface draw items (after culling)
 * @field foliage_items integer Plant buffers drawn (after culling)
 * @field foliage_instances integer Plant billboards drawn (after culling)
 * @field glyphs integer Text glyphs
 * @field culled integer Items culled by the view frustum
 * @field frames integer Frames rendered so far
 * @field backend string "gl" or "null"
 *
 * @luaclass PlayOptions
 * @field volume number? Volume (default 1)
 * @field pitch number? Playback rate (default 1)
 * @field loop boolean? Repeat until stopped
 * @field group string? "music" or "effects" (default)
 *
 * @luavar engine.version: string
 * The engine version.
 *
 * @luavar engine.api_version: string
 * The scripting API version packages declare in package.lua ("api").
 *
 * @luavar package_id: string
 * Id of the package whose script is running (package environments only).
 */

/* ---- Canonical value hashing ------------------------------------------------- */

typedef struct key_ref {
  int type;
  bool is_int;
  lua_Integer i;
  lua_Number n;
  const char *s;
  size_t len;
} key_ref;

static int cmp_keys(const void *pa, const void *pb) {
  const key_ref *a = pa, *b = pb;
  if (a->type != b->type) {
    return a->type < b->type ? -1 : 1;
  }
  if (a->type == LUA_TSTRING) {
    size_t n = a->len < b->len ? a->len : b->len;
    int c = memcmp(a->s, b->s, n);
    return c ? c : (a->len < b->len ? -1 : (a->len > b->len ? 1 : 0));
  }
  if (a->type == LUA_TNUMBER) {
    double x = a->is_int ? (double)a->i : a->n, y = b->is_int ? (double)b->i : b->n;
    return x < y ? -1 : (x > y ? 1 : 0);
  }
  return (int)a->i - (int)b->i; /* booleans */
}

static void push_key(lua_State *L, const key_ref *k) {
  if (k->type == LUA_TSTRING) {
    lua_pushlstring(L, k->s, k->len);
  } else if (k->type == LUA_TNUMBER) {
    if (k->is_int) {
      lua_pushinteger(L, k->i);
    } else {
      lua_pushnumber(L, k->n);
    }
  } else {
    lua_pushboolean(L, (int)k->i);
  }
}

void zb_script_hash_value(lua_State *L, int idx, zb_hasher *h, int depth) {
  idx = lua_absindex(L, idx);
  int t = lua_type(L, idx);
  zb_hasher_u64(h, (uint64_t)t);
  switch (t) {
    case LUA_TBOOLEAN: zb_hasher_u64(h, (uint64_t)lua_toboolean(L, idx)); break;
    case LUA_TNUMBER:
      if (lua_isinteger(L, idx)) {
        zb_hasher_u64(h, 1);
        zb_hasher_u64(h, (uint64_t)lua_tointeger(L, idx));
      } else {
        zb_hasher_u64(h, 2);
        zb_hasher_f64(h, (double)lua_tonumber(L, idx));
      }
      break;
    case LUA_TSTRING: {
      size_t len;
      const char *s = lua_tolstring(L, idx, &len);
      zb_hasher_u64(h, (uint64_t)len);
      zb_hasher_bytes(h, s, len);
      break;
    }
    case LUA_TTABLE: {
      if (depth > 16) {
        break;
      }
      zb_script *s = S(L);
      size_t n = 0, cap = 16;
      key_ref *keys = zb_alloc(s->cfg.a, cap * sizeof(key_ref));
      lua_pushnil(L);
      while (keys && lua_next(L, idx)) {
        lua_pop(L, 1);
        int kt = lua_type(L, -1);
        if (kt != LUA_TSTRING && kt != LUA_TNUMBER && kt != LUA_TBOOLEAN) {
          continue;
        }
        if (n == cap) {
          key_ref *grown = zb_realloc(s->cfg.a, keys, cap * 2 * sizeof(key_ref));
          if (!grown) {
            break;
          }
          keys = grown;
          cap *= 2;
        }
        key_ref *k = &keys[n++];
        memset(k, 0, sizeof(*k));
        k->type = kt;
        if (kt == LUA_TSTRING) {
          k->s = lua_tolstring(L, -1, &k->len);
        } else if (kt == LUA_TNUMBER) {
          k->is_int = lua_isinteger(L, -1);
          k->i = lua_tointeger(L, -1);
          k->n = lua_tonumber(L, -1);
        } else {
          k->i = lua_toboolean(L, -1);
        }
      }
      if (keys) {
        qsort(keys, n, sizeof(key_ref), cmp_keys);
        zb_hasher_u64(h, (uint64_t)n);
        for (size_t i = 0; i < n; ++i) {
          push_key(L, &keys[i]);
          zb_script_hash_value(L, -1, h, depth + 1);
          lua_gettable(L, idx);
          zb_script_hash_value(L, -1, h, depth + 1);
          lua_pop(L, 1);
        }
        zb_free(s->cfg.a, keys);
      }
      break;
    }
    default: break;
  }
}

/* @lua engine.info(): EngineInfo
 * Engine version, scripting API, platform, build, input mode, drawable size and seed.
 */
static int e_info(lua_State *L) {
  zb_script *s = S(L);
  zb_script_info info;
  memset(&info, 0, sizeof info);
  if (s->cfg.host.get_info) {
    s->cfg.host.get_info(s->cfg.host.ctx, &info);
  }
  lua_newtable(L);
  lua_pushstring(L, ZB_VERSION);
  lua_setfield(L, -2, "version");
  lua_pushstring(L, ZB_API_VERSION);
  lua_setfield(L, -2, "api");
  lua_pushstring(L, info.platform ? info.platform : "unknown");
  lua_setfield(L, -2, "platform");
  lua_pushstring(L, info.build ? info.build : "release");
  lua_setfield(L, -2, "build");
  lua_pushstring(L, info.input_mode ? info.input_mode : "desktop");
  lua_setfield(L, -2, "input_mode");
  lua_newtable(L);
  lua_pushinteger(L, info.drawable_w);
  lua_rawseti(L, -2, 1);
  lua_pushinteger(L, info.drawable_h);
  lua_rawseti(L, -2, 2);
  lua_setfield(L, -2, "drawable_size");
  lua_pushinteger(L, (lua_Integer)info.seed);
  lua_setfield(L, -2, "seed");
  lua_pushstring(L, info.language && *info.language ? info.language : "en");
  lua_setfield(L, -2, "language");
  lua_pushboolean(L, info.play);
  lua_setfield(L, -2, "play");
  return 1;
}

/* @lua engine.quit(code?: integer)
 * Ends the game after this tick; shutdown hooks run in reverse load order. The process exits with code
 * (default 0).
 */
static int e_quit(lua_State *L) {
  zb_script *s = S(L);
  int code = (int)luaL_optinteger(L, 1, 0);
  if (s->cfg.host.quit) {
    s->cfg.host.quit(s->cfg.host.ctx, code);
  }
  return 0;
}

static void push_save_table(lua_State *L);
static int s_flush(lua_State *L);

/* @lua engine.reset(keep?: string[]): boolean, string?
 * Starts the game over as at its first start, after this tick: every saved game
 * is deleted, the save data keeps only the keys named in keep (the player's
 * settings, say), and the scripts, the world and the simulation are made anew.
 * The configuration (bindings, packages) is kept. False with a reason when it
 * cannot be: in a co-op session, in tests and scenarios.
 */
static int e_reset(lua_State *L) {
  zb_script *s = S(L);
  if (!lua_isnoneornil(L, 1)) {
    luaL_checktype(L, 1, LUA_TTABLE);
  }
  char err[160] = "not available here";
  if (!s->cfg.host.reset || !s->cfg.host.reset(s->cfg.host.ctx, err, sizeof err)) {
    lua_pushboolean(L, false);
    lua_pushstring(L, err);
    return 2;
  }
  /* The save data cut down to the kept keys, written now. */
  push_save_table(L);
  int old = lua_gettop(L);
  lua_newtable(L);
  int kept = lua_gettop(L);
  if (lua_istable(L, 1)) {
    lua_Integer n = luaL_len(L, 1);
    for (lua_Integer i = 1; i <= n; ++i) {
      if (lua_rawgeti(L, 1, i) == LUA_TSTRING) {
        lua_pushvalue(L, -1);
        lua_gettable(L, old);
        lua_settable(L, kept);
      } else {
        lua_pop(L, 1);
      }
    }
  }
  lua_setfield(L, LUA_REGISTRYINDEX, REG_SAVE);
  lua_pop(L, 1);
  lua_pushcfunction(L, s_flush);
  lua_call(L, 0, 1);
  lua_pop(L, 1);
  lua_pushboolean(L, true);
  return 1;
}

/* @lua engine.time(): number
 * Simulation time in seconds (ticks / 60). Use it instead of wall-clock time.
 */
static int e_time(lua_State *L) {
  zb_script *s = S(L);
  lua_pushnumber(L, s->cfg.host.sim_time ? s->cfg.host.sim_time(s->cfg.host.ctx) : 0.0);
  return 1;
}

/* @lua engine.tick(): integer
 * Number of simulation ticks run so far.
 */
static int e_tick(lua_State *L) {
  zb_script *s = S(L);
  lua_pushinteger(L, s->cfg.host.tick_count ? (lua_Integer)s->cfg.host.tick_count(s->cfg.host.ctx) : 0);
  return 1;
}

/* @lua engine.pause(paused: boolean)
 * Pauses or resumes the simulation; frames and frame hooks continue while paused.
 */
static int e_pause(lua_State *L) {
  zb_script *s = S(L);
  if (s->cfg.host.set_paused) {
    s->cfg.host.set_paused(s->cfg.host.ctx, lua_toboolean(L, 1));
  }
  return 0;
}

/* @lua engine.hold_world(held: boolean)
 * Holds the world still (game time, fire, water, air, creatures) or lets it
 * go on; input, scripts and frames go on while it is held.
 */
static int e_hold_world(lua_State *L) {
  zb_script *s = S(L);
  if (s->cfg.host.hold_world) {
    s->cfg.host.hold_world(s->cfg.host.ctx, lua_toboolean(L, 1));
  }
  return 0;
}

/* @lua engine.set_time_scale(scale: number)
 * Development and test builds only: simulation speed factor (0.1 to 10).
 */
static int e_time_scale(lua_State *L) {
  zb_script *s = S(L);
  double scale = luaL_checknumber(L, 1);
  if (!s->cfg.dev && !s->cfg.test_api) {
    return luaL_error(L, "engine.set_time_scale is only available in development builds");
  }
  if (s->cfg.host.set_time_scale) {
    s->cfg.host.set_time_scale(s->cfg.host.ctx, scale);
  }
  return 0;
}

/* @lua engine.set_fullscreen(on: boolean)
 * Switches the window to fullscreen or back; scripts receive a resize event.
 */
static int e_fullscreen(lua_State *L) {
  zb_script *s = S(L);
  if (s->cfg.host.set_fullscreen) {
    s->cfg.host.set_fullscreen(s->cfg.host.ctx, lua_toboolean(L, 1));
  }
  return 0;
}

/* @lua engine.set_vsync(on: boolean)
 * Waits for the display's refresh before showing a frame, or not (desktop; the browser paces its own).
 */
static int e_vsync(lua_State *L) {
  zb_script *s = S(L);
  if (s->cfg.host.set_vsync) {
    s->cfg.host.set_vsync(s->cfg.host.ctx, lua_toboolean(L, 1));
  }
  return 0;
}

/* @lua engine.set_frame_cap(fps: integer)
 * The most frames a second (30 .. 240), or 0 for no cap (desktop; the browser paces its own).
 */
static int e_frame_cap(lua_State *L) {
  zb_script *s = S(L);
  lua_Integer fps = luaL_checkinteger(L, 1);
  luaL_argcheck(L, fps == 0 || (fps >= 30 && fps <= 240), 1, "fps must be 0 or 30 .. 240");
  if (s->cfg.host.set_frame_cap) {
    s->cfg.host.set_frame_cap(s->cfg.host.ctx, (int)fps);
  }
  return 0;
}

/* @lua engine.log(level: "debug"|"info"|"warn"|"error", message: string)
 * Writes a message to the engine log.
 */
static int e_log(lua_State *L) {
  const char *level = luaL_checkstring(L, 1);
  const char *msg = luaL_checkstring(L, 2);
  zb_log_level lv = strcmp(level, "error") == 0   ? ZB_LOG_ERROR
                    : strcmp(level, "warn") == 0  ? ZB_LOG_WARN
                    : strcmp(level, "debug") == 0 ? ZB_LOG_DEBUG
                                                  : ZB_LOG_INFO;
  zb_log(lv, "[lua] %s", msg);
  return 0;
}

/* @lua engine.hash_state(value?: any): string
 * Canonical 64-bit state hash as 16 hex digits. Without an argument: tick, input, random-number counter and
 * every package's "hash" hook; with a value: the same base extended by that value (sorted keys, exact
 * numbers).
 */
static int e_hash_state(lua_State *L) {
  zb_script *s = S(L);
  uint64_t value;
  if (lua_isnoneornil(L, 1)) {
    value = zb_script_state_hash(s);
  } else {
    zb_hasher h;
    zb_script_hash_base(s, &h);
    zb_script_hash_value(L, 1, &h, 0);
    value = zb_hasher_final(&h);
  }
  char hex[17];
  zb_hash_hex(value, hex);
  lua_pushstring(L, hex);
  return 1;
}

/* @lua engine.resize_window(width: integer, height: integer)
 * Test API (scenarios and Lua tests only): resizes the window.
 */
static int e_resize_window(lua_State *L) {
  zb_script *s = S(L);
  int w = (int)luaL_checkinteger(L, 1), h = (int)luaL_checkinteger(L, 2);
  luaL_argcheck(L, w > 0 && h > 0, 1, "size must be positive");
  if (s->cfg.host.set_window_size) {
    s->cfg.host.set_window_size(s->cfg.host.ctx, w, h);
  }
  return 0;
}

static void set_str(lua_State *L, const char *k, const char *v) {
  lua_pushstring(L, v ? v : "");
  lua_setfield(L, -2, k);
}

/* @lua engine.packages(): PackageInfo[]
 * Enabled packages in load order, then disabled ones with the reason.
 */
static int e_packages(lua_State *L) {
  zb_script *s = S(L);
  lua_newtable(L);
  lua_Integer n = 0;
  /* enabled packages in load order, then disabled ones */
  for (int pass = 0; pass < 2; ++pass) {
    for (size_t i = 0; i < zb_vfs_package_count(s->cfg.vfs); ++i) {
      const zb_package *p = zb_vfs_package(s->cfg.vfs, i);
      if ((pass == 0) != p->enabled) {
        continue;
      }
      lua_newtable(L);
      set_str(L, "id", p->id ? p->id : "?");
      set_str(L, "name", p->name);
      set_str(L, "version", p->version);
      set_str(L, "license", p->license_code);
      set_str(L, "license_assets", p->license_assets);
      lua_pushboolean(L, p->enabled);
      lua_setfield(L, -2, "enabled");
      lua_pushboolean(L, p->id && zb_vfs_is_turned_off(s->cfg.vfs, p->id));
      lua_setfield(L, -2, "turned_off");
      if (!p->enabled) {
        set_str(L, "error", p->error);
      }
      if (p->enabled) {
        size_t order = 0;
        for (size_t k = 0; k < zb_vfs_load_count(s->cfg.vfs); ++k) {
          if (zb_vfs_load_order(s->cfg.vfs, k) == p) {
            order = k + 1;
          }
        }
        lua_pushinteger(L, (lua_Integer)order);
        lua_setfield(L, -2, "load_order");
      }
      lua_rawseti(L, -2, ++n);
    }
  }
  return 1;
}

/* @lua engine.set_package_enabled(id: string, on: boolean): boolean, string?
 * Turns a package (a mod) on or off from the next start; the choice is kept with the player's settings. The base
 * game cannot be turned off. Returns false and the reason when the change cannot be made.
 */
static int e_set_package_enabled(lua_State *L) {
  zb_script *s = S(L);
  const char *id = luaL_checkstring(L, 1);
  luaL_checktype(L, 2, LUA_TBOOLEAN);
  char err[160] = "packages cannot be changed here";
  if (s->cfg.host.set_package && s->cfg.host.set_package(s->cfg.host.ctx, id, lua_toboolean(L, 2), err, sizeof err)) {
    lua_pushboolean(L, 1);
    return 1;
  }
  lua_pushboolean(L, 0);
  lua_pushstring(L, err);
  return 2;
}

/* @lua engine.set_flash_strength(strength: number)
 * How bright flashes of light such as lightning are drawn, 0 .. 1 (default 1; reduced flashing turns it down).
 */
static int e_set_flash_strength(lua_State *L) {
  zb_script *s = S(L);
  float k = (float)luaL_checknumber(L, 1);
  if (s->cfg.host.set_flash) {
    s->cfg.host.set_flash(s->cfg.host.ctx, k);
  }
  return 0;
}

void zb_script_push_luon(lua_State *L, const zb_value *v) {
  switch (v ? v->type : ZB_VAL_NIL) {
    case ZB_VAL_BOOL: lua_pushboolean(L, v->as.b); break;
    case ZB_VAL_NUMBER:
      if (v->as.num == floor(v->as.num) && fabs(v->as.num) < 9e15) {
        lua_pushinteger(L, (lua_Integer)v->as.num);
      } else {
        lua_pushnumber(L, v->as.num);
      }
      break;
    case ZB_VAL_STRING: lua_pushlstring(L, v->as.str.ptr, v->as.str.len); break;
    case ZB_VAL_TABLE:
      lua_newtable(L);
      for (size_t i = 0; i < zb_table_count(v); ++i) {
        const zb_table_entry *e = zb_table_entry_at(v, i);
        zb_script_push_luon(L, &e->key);
        zb_script_push_luon(L, &e->value);
        lua_settable(L, -3);
      }
      break;
    default: lua_pushnil(L); break;
  }
}

/* @lua engine.credits(): Credit[]
 * Asset credits of every loaded package (credits.lua) and the third-party code notices.
 */
static int e_credits(lua_State *L) {
  zb_script *s = S(L);
  lua_newtable(L);
  lua_Integer n = 0;
  for (size_t i = 0; i < zb_vfs_load_count(s->cfg.vfs); ++i) {
    const zb_package *p = zb_vfs_load_order(s->cfg.vfs, i);
    char *text = NULL;
    size_t len = 0;
    if (zb_vfs_read_package(s->cfg.vfs, p, "credits.lua", s->cfg.a, &text, &len) != ZB_OK) {
      continue;
    }
    zb_luon_doc doc;
    zb_luon_error err;
    if (zb_luon_parse(&doc, s->cfg.a, text, len, &err) == ZB_OK) {
      for (size_t k = 1; k <= zb_table_len(&doc.root); ++k) {
        zb_script_push_luon(L, zb_table_index(&doc.root, k));
        if (!lua_istable(L, -1)) {
          lua_pop(L, 1);
          continue;
        }
        set_str(L, "package", p->id);
        set_str(L, "kind", "asset");
        lua_rawseti(L, -2, ++n);
      }
      zb_luon_free(&doc);
    } else {
      zb_warn("[%s] credits.lua:%d: %s", p->id, err.line, err.message);
    }
    zb_free(s->cfg.a, text);
  }
  char *text = NULL;
  size_t len = 0;
  if (zb_vfs_read(s->cfg.vfs, "data/third_party.lua", s->cfg.a, &text, &len) == ZB_OK) {
    zb_luon_doc doc;
    zb_luon_error err;
    if (zb_luon_parse(&doc, s->cfg.a, text, len, &err) == ZB_OK) {
      for (size_t k = 1; k <= zb_table_len(&doc.root); ++k) {
        zb_script_push_luon(L, zb_table_index(&doc.root, k));
        if (lua_istable(L, -1)) {
          set_str(L, "package", "engine");
          set_str(L, "kind", "code");
          lua_rawseti(L, -2, ++n);
        } else {
          lua_pop(L, 1);
        }
      }
      zb_luon_free(&doc);
    }
    zb_free(s->cfg.a, text);
  }
  return 1;
}

/* @lua vfs.exists(path: string): boolean
 * Whether a file exists in the merged package view.
 */
static int v_exists(lua_State *L) {
  lua_pushboolean(L, zb_vfs_exists(S(L)->cfg.vfs, luaL_checkstring(L, 1)));
  return 1;
}

/* @lua vfs.read(path: string): string?, string?
 * Reads a file synchronously through the overlay; returns nil and an error message on failure. Prefer vfs.load
 * for large files.
 */
static int v_read(lua_State *L) {
  zb_script *s = S(L);
  const char *path = luaL_checkstring(L, 1);
  char *data = NULL;
  size_t len = 0;
  zb_result r = zb_vfs_read(s->cfg.vfs, path, s->cfg.a, &data, &len);
  if (r != ZB_OK) {
    lua_pushnil(L);
    lua_pushfstring(L, "%s: %s", path, zb_result_str(r));
    return 2;
  }
  lua_pushlstring(L, data, len);
  zb_free(s->cfg.a, data);
  return 1;
}

typedef struct list_ctx {
  lua_State *L;
  lua_Integer n;
} list_ctx;

static bool list_cb(const char *name, bool is_dir, void *user) {
  list_ctx *lc = user;
  lua_newtable(lc->L);
  lua_pushstring(lc->L, name);
  lua_setfield(lc->L, -2, "name");
  lua_pushboolean(lc->L, is_dir);
  lua_setfield(lc->L, -2, "dir");
  lua_rawseti(lc->L, -2, ++lc->n);
  return true;
}

/* @lua vfs.list(dir?: string): DirEntry[]?, string?
 * Merged listing of a directory across packages.
 */
static int v_list(lua_State *L) {
  zb_script *s = S(L);
  const char *dir = luaL_optstring(L, 1, "");
  lua_newtable(L);
  list_ctx lc = {L, 0};
  zb_result r = zb_vfs_list(s->cfg.vfs, dir, list_cb, &lc);
  if (r != ZB_OK) {
    lua_pop(L, 1);
    lua_pushnil(L);
    lua_pushfstring(L, "%s: %s", dir, zb_result_str(r));
    return 2;
  }
  return 1;
}

typedef struct load_box {
  zb_script *s;
  int ref;
} load_box;

static void v_loaded(zb_vfs_req *req, void *user) {
  load_box *box = user;
  zb_script *s = box->s;
  lua_State *L = s->L;
  lua_rawgeti(L, LUA_REGISTRYINDEX, box->ref);
  luaL_unref(L, LUA_REGISTRYINDEX, box->ref);
  size_t len = 0;
  const char *data = zb_vfs_req_data(req, &len);
  if (data) {
    lua_pushlstring(L, data, len);
    lua_pushnil(L);
  } else {
    lua_pushnil(L);
    lua_pushfstring(L, "%s: %s", zb_vfs_req_path(req), zb_result_str(zb_vfs_req_error(req)));
  }
  zb_free(s->cfg.a, box);
  zb_vfs_req_release(s->cfg.vfs, req);
  zb_script_pcall(s, 2, 0, "vfs.load", true);
}

/* @lua vfs.load(path: string, callback: fun(data: string?, err: string?)): "pending"
 * Loads a file asynchronously; callback runs in a later frame.
 */
static int v_load(lua_State *L) {
  zb_script *s = S(L);
  const char *path = luaL_checkstring(L, 1);
  luaL_checktype(L, 2, LUA_TFUNCTION);
  load_box *box = zb_alloc(s->cfg.a, sizeof(*box));
  if (!box) {
    return luaL_error(L, "out of memory");
  }
  lua_pushvalue(L, 2);
  box->ref = luaL_ref(L, LUA_REGISTRYINDEX);
  box->s = s;
  if (!zb_vfs_request(s->cfg.vfs, path, v_loaded, box)) {
    luaL_unref(L, LUA_REGISTRYINDEX, box->ref);
    zb_free(s->cfg.a, box);
    return luaL_error(L, "out of memory");
  }
  lua_pushstring(L, "pending");
  return 1;
}

/* ---- input ------------------------------------------------------------------------ */

static int action_arg(lua_State *L, int idx) {
  zb_script *s = S(L);
  const char *name = luaL_checkstring(L, idx);
  int id = zb_input_find(s->cfg.input, name);
  if (id < 0) {
    luaL_error(L, "unknown action '%s'", name);
  }
  return id;
}

/* @lua input.define(name: string, kind?: "button"|"axis1"|"axis2"): integer
 * Defines an action (or returns the existing one of the same kind).
 */
static int i_define(lua_State *L) {
  zb_script *s = S(L);
  const char *name = luaL_checkstring(L, 1);
  const char *type = luaL_optstring(L, 2, "button");
  zb_action_type t = strcmp(type, "axis1") == 0   ? ZB_ACTION_AXIS1
                     : strcmp(type, "axis2") == 0 ? ZB_ACTION_AXIS2
                                                  : ZB_ACTION_BUTTON;
  luaL_argcheck(L, strcmp(type, "button") == 0 || t != ZB_ACTION_BUTTON, 2, "button, axis1 or axis2 expected");
  int id = zb_input_define(s->cfg.input, name, t);
  if (id < 0) {
    return luaL_error(L, "cannot define action '%s' (type conflict or too many actions)", name);
  }
  lua_pushinteger(L, id);
  return 1;
}

/* @lua input.bind(action: string, binding: string)
 * Adds a binding such as "key:space", "keys:w,s,a,d", "mouse:left", "gamepad:left_stick", "touch:button:spin",
 * "xr:select" or "xr:right_squeeze" (WebXR controllers; "xr:select" and "xr:squeeze" accept either hand).
 */
static int i_bind(lua_State *L) {
  zb_script *s = S(L);
  int id = action_arg(L, 1);
  const char *binding = luaL_checkstring(L, 2);
  if (zb_input_bind(s->cfg.input, id, binding) != ZB_OK) {
    return luaL_error(L, "invalid binding '%s' for action '%s'", binding, lua_tostring(L, 1));
  }
  return 0;
}

/* @lua input.clear(action: string)
 * Removes all bindings of an action.
 */
static int i_clear(lua_State *L) {
  zb_input_clear_bindings(S(L)->cfg.input, action_arg(L, 1));
  return 0;
}

/* @lua input.bindings(action: string): string[]
 * Current bindings of an action.
 */
static int i_bindings(lua_State *L) {
  zb_script *s = S(L);
  int id = action_arg(L, 1);
  lua_newtable(L);
  for (size_t i = 0; i < zb_input_binding_count(s->cfg.input, id); ++i) {
    lua_pushstring(L, zb_input_binding(s->cfg.input, id, i));
    lua_rawseti(L, -2, (lua_Integer)i + 1);
  }
  return 1;
}

/* @lua input.state(action: string): ActionState
 * The action's snapshot for this tick.
 */
static int i_state(lua_State *L) {
  zb_script *s = S(L);
  const zb_action_state *st = zb_input_state(s->cfg.input, action_arg(L, 1));
  lua_newtable(L);
  lua_pushboolean(L, st->pressed);
  lua_setfield(L, -2, "pressed");
  lua_pushboolean(L, st->released);
  lua_setfield(L, -2, "released");
  lua_pushboolean(L, st->held);
  lua_setfield(L, -2, "held");
  lua_pushnumber(L, st->x);
  lua_setfield(L, -2, "x");
  lua_pushnumber(L, st->y);
  lua_setfield(L, -2, "y");
  return 1;
}

/* @lua input.mode(): "desktop"|"touch"
 * The current input mode.
 */
static int i_mode(lua_State *L) {
  lua_pushstring(L, zb_input_get_mode(S(L)->cfg.input) == ZB_INPUT_TOUCH ? "touch" : "desktop");
  return 1;
}

/* @lua input.rumble(strength: number, seconds: number): integer
 * Rumbles the connected gamepads at strength (0 .. 1) for seconds (up to 2); returns how many rumbled.
 */
static int i_rumble(lua_State *L) {
  zb_script *s = S(L);
  double strength = luaL_checknumber(L, 1), seconds = luaL_checknumber(L, 2);
  luaL_argcheck(L, strength >= 0.0 && strength <= 1.0, 1, "strength must be 0..1");
  luaL_argcheck(L, seconds >= 0.0 && seconds <= 2.0, 2, "seconds must be 0..2");
  lua_pushinteger(
      L, s->cfg.host.rumble ? s->cfg.host.rumble(s->cfg.host.ctx, (float)strength, (unsigned)(seconds * 1000.0)) : 0);
  return 1;
}

/* @lua input.device(): "desktop"|"gamepad"|"touch"
 * The device used last (keyboard and mouse, a gamepad or touch), for prompts that name its controls.
 */
static int i_device(lua_State *L) {
  lua_pushstring(L, zb_input_last_device(S(L)->cfg.input));
  return 1;
}

/* @lua input.capture(): string?
 * The binding ("key:x", "mouse:left", "gamepad:a") of the last key or button pressed since the previous call, for
 * remapping controls (pass it to input.set_user_binding); nil when nothing was pressed.
 */
static int i_capture(lua_State *L) {
  char got[48];
  if (zb_input_take_capture(S(L)->cfg.input, got, sizeof got)) {
    lua_pushstring(L, got);
  } else {
    lua_pushnil(L);
  }
  return 1;
}

/* @lua input.add_stick(name: string, x: number, y: number, radius: number)
 * Adds an on-screen stick (normalised screen coordinates) for "touch:stick:<name>" bindings.
 */
static int i_add_stick(lua_State *L) {
  zb_script *s = S(L);
  int id = zb_input_add_stick(s->cfg.input, luaL_checkstring(L, 1), (float)luaL_checknumber(L, 2),
                              (float)luaL_checknumber(L, 3), (float)luaL_checknumber(L, 4));
  if (id < 0) {
    return luaL_error(L, "cannot add stick '%s'", lua_tostring(L, 1));
  }
  return 0;
}

/* @lua input.add_button(name: string, x: number, y: number, w: number, h: number)
 * Adds an on-screen button for "touch:button:<name>" bindings.
 */
static int i_add_button(lua_State *L) {
  zb_script *s = S(L);
  int id =
      zb_input_add_button(s->cfg.input, luaL_checkstring(L, 1), (float)luaL_checknumber(L, 2),
                          (float)luaL_checknumber(L, 3), (float)luaL_checknumber(L, 4), (float)luaL_checknumber(L, 5));
  if (id < 0) {
    return luaL_error(L, "cannot add button '%s'", lua_tostring(L, 1));
  }
  return 0;
}

/* @lua input.set_user_binding(action: string, bindings: string[]): boolean
 * Replaces the player's bindings of an action and saves the configuration; returns whether saving succeeded.
 */
static int i_set_user_binding(lua_State *L) {
  zb_script *s = S(L);
  int id = action_arg(L, 1);
  luaL_checktype(L, 2, LUA_TTABLE);
  const char *list[ZB_INPUT_MAX_BINDINGS];
  size_t n = (size_t)luaL_len(L, 2);
  luaL_argcheck(L, n <= ZB_INPUT_MAX_BINDINGS, 2, "too many bindings");
  for (size_t i = 0; i < n; ++i) {
    lua_rawgeti(L, 2, (lua_Integer)i + 1);
    list[i] = luaL_checkstring(L, -1);
    lua_pop(L, 1); /* strings stay alive in the table */
  }
  if (zb_input_set_user_binding(s->cfg.input, id, list, n) != ZB_OK) {
    return luaL_error(L, "invalid binding for action '%s'", lua_tostring(L, 1));
  }
  zb_result r = s->cfg.host.save_bindings ? s->cfg.host.save_bindings(s->cfg.host.ctx) : ZB_OK;
  lua_pushboolean(L, r == ZB_OK);
  return 1;
}

/* @lua input.inject(action: string, x?: number, y?: number, ticks?: integer)
 * Test API: overrides an action's value for the next ticks (default 1, 0, 1).
 */
static int i_inject(lua_State *L) {
  zb_script *s = S(L);
  int id = action_arg(L, 1);
  zb_input_inject(s->cfg.input, id, (float)luaL_optnumber(L, 2, 1.0), (float)luaL_optnumber(L, 3, 0.0),
                  (unsigned)luaL_optinteger(L, 4, 1));
  return 0;
}

/* @lua input.pointer(): Pointer
 * The pointer (the mouse, or the touch that points): x and y normalized 0..1 of the window
 * (origin top-left), held, pressed and released (since the last tick), the wheel's steps, and
 * whether it was a touch.
 */
static int i_pointer(lua_State *L) {
  zb_pointer p;
  zb_input_pointer(S(L)->cfg.input, &p);
  lua_createtable(L, 0, 8);
  lua_pushnumber(L, p.x);
  lua_setfield(L, -2, "x");
  lua_pushnumber(L, p.y);
  lua_setfield(L, -2, "y");
  lua_pushboolean(L, p.held);
  lua_setfield(L, -2, "held");
  lua_pushboolean(L, p.pressed);
  lua_setfield(L, -2, "pressed");
  lua_pushboolean(L, p.released);
  lua_setfield(L, -2, "released");
  lua_pushnumber(L, p.wheel);
  lua_setfield(L, -2, "wheel");
  lua_pushboolean(L, p.touch);
  lua_setfield(L, -2, "touch");
  lua_pushboolean(L, p.seen);
  lua_setfield(L, -2, "seen");
  return 1;
}

/* @lua input.claim(rects: number[][])
 * The rectangles ({ x, y, w, h } normalized) the UI holds: a touch beginning inside one is not
 * given to the on-screen sticks and buttons. Replaces the claims before.
 */
static int i_claim(lua_State *L) {
  luaL_checktype(L, 1, LUA_TTABLE);
  float rects[ZB_INPUT_MAX_CLAIMS * 4];
  size_t n = 0;
  lua_Integer len = luaL_len(L, 1);
  for (lua_Integer i = 1; i <= len && n < ZB_INPUT_MAX_CLAIMS; ++i) {
    lua_rawgeti(L, 1, i);
    if (lua_istable(L, -1)) {
      for (int k = 0; k < 4; ++k) {
        lua_rawgeti(L, -1, k + 1);
        rects[n * 4 + (size_t)k] = (float)luaL_optnumber(L, -1, 0.0);
        lua_pop(L, 1);
      }
      n++;
    }
    lua_pop(L, 1);
  }
  zb_input_set_claims(S(L)->cfg.input, rects, n);
  return 0;
}

/* @lua input.inject_pointer(x: number, y: number, down?: boolean, touch?: boolean)
 * Feeds the pointer as if the mouse moved to (x, y) (normalized) and its left button went down or
 * up, or, with touch, as if a finger touched, moved or let go there (for tests).
 */
static int i_inject_pointer(lua_State *L) {
  zb_input *in = S(L)->cfg.input;
  float x = (float)luaL_checknumber(L, 1), y = (float)luaL_checknumber(L, 2);
  bool has_down = !lua_isnoneornil(L, 3);
  bool down = lua_toboolean(L, 3);
  bool touch = lua_toboolean(L, 4);
  zb_event ev;
  memset(&ev, 0, sizeof ev);
  if (touch) {
    zb_pointer p;
    zb_input_pointer(in, &p);
    ev.type = has_down ? (down ? ZB_EV_TOUCH_DOWN : ZB_EV_TOUCH_UP) : ZB_EV_TOUCH_MOTION;
    if (has_down && down && p.held && p.touch) {
      ev.type = ZB_EV_TOUCH_MOTION;
    }
    ev.u.touch.finger = 77;
    ev.u.touch.x = x;
    ev.u.touch.y = y;
    zb_input_handle_event(in, &ev);
    return 0;
  }
  ev.type = ZB_EV_MOUSE_MOTION;
  ev.u.mouse_motion.nx = x;
  ev.u.mouse_motion.ny = y;
  zb_input_handle_event(in, &ev);
  if (has_down) {
    memset(&ev, 0, sizeof ev);
    ev.type = ZB_EV_MOUSE_BUTTON;
    ev.u.mouse_button.button = ZB_MOUSE_LEFT;
    ev.u.mouse_button.down = down;
    ev.u.mouse_button.nx = x;
    ev.u.mouse_button.ny = y;
    zb_input_handle_event(in, &ev);
  }
  return 0;
}

/* ---- render ----------------------------------------------------------------------- */

static int r_load(lua_State *L, uint32_t (*fn)(zb_render *, const char *)) {
  lua_pushinteger(L, (lua_Integer)fn(S(L)->cfg.render, luaL_checkstring(L, 1)));
  return 1;
}

/* @lua render.model(path: string): integer
 * Starts loading a glTF model (.glb/.gltf); returns its handle.
 */
static int r_model(lua_State *L) { return r_load(L, zb_render_load_model); }
/* @lua render.texture(path: string): integer
 * Starts loading a PNG texture; returns its handle.
 */
static int r_texture(lua_State *L) { return r_load(L, zb_render_load_texture); }
/* @lua render.sprite(path: string): integer
 * Starts loading a sprite descriptor (texture, frame size, frames, fps, pivot, size).
 */
static int r_sprite(lua_State *L) { return r_load(L, zb_render_load_sprite); }
/* @lua render.font(path: string): integer
 * Starts loading a bitmap-font descriptor.
 */
static int r_font(lua_State *L) { return r_load(L, zb_render_load_font); }

/* @lua render.state(handle: integer): "pending"|"ready"|"failed"
 * Loading state of an asset; failed assets draw placeholders.
 */
static int r_state(lua_State *L) {
  zb_asset_state st = zb_render_asset_state(S(L)->cfg.render, (uint32_t)luaL_checkinteger(L, 1));
  lua_pushstring(L, st == ZB_ASSET_READY ? "ready" : (st == ZB_ASSET_PENDING ? "pending" : "failed"));
  return 1;
}

/* Reads {x, y, z} at idx (missing components keep their defaults). */
static zb_vec3 vec_at(lua_State *L, int idx, zb_vec3 def) {
  idx = lua_absindex(L, idx);
  lua_rawgeti(L, idx, 1);
  lua_rawgeti(L, idx, 2);
  lua_rawgeti(L, idx, 3);
  zb_vec3 v = zb_v3((float)luaL_optnumber(L, -3, def.x), (float)luaL_optnumber(L, -2, def.y),
                    (float)luaL_optnumber(L, -1, def.z));
  lua_pop(L, 3);
  return v;
}

static zb_vec3 vec_field(lua_State *L, int t, const char *key, zb_vec3 def) {
  zb_vec3 v = def;
  if (lua_getfield(L, t, key) == LUA_TTABLE) {
    v = vec_at(L, -1, def);
  } else if (lua_isnumber(L, -1)) {
    float f = (float)lua_tonumber(L, -1);
    v = zb_v3(f, f, f);
  }
  lua_pop(L, 1);
  return v;
}

static float num_field(lua_State *L, int t, const char *key, float def) {
  lua_getfield(L, t, key);
  float v = (float)luaL_optnumber(L, -1, def);
  lua_pop(L, 1);
  return v;
}

/* @lua render.camera(camera: Camera)
 * Sets the camera for the following frames.
 */
static int r_camera(lua_State *L) {
  luaL_checktype(L, 1, LUA_TTABLE);
  zb_render_set_camera(S(L)->cfg.render, vec_field(L, 1, "eye", zb_v3(0, 1.5f, 4)),
                       vec_field(L, 1, "target", zb_v3(0, 0, 0)), vec_field(L, 1, "up", zb_v3(0, 1, 0)),
                       num_field(L, 1, "fov", 60.0f), num_field(L, 1, "near", 0.1f), num_field(L, 1, "far", 500.0f));
  return 0;
}

/* @lua render.light(light: Light)
 * Sets the directional light and ambient term.
 */
static int r_light(lua_State *L) {
  luaL_checktype(L, 1, LUA_TTABLE);
  zb_render_set_light(S(L)->cfg.render, vec_field(L, 1, "direction", zb_v3(-0.4f, -1, -0.3f)),
                      vec_field(L, 1, "color", zb_v3(1, 1, 1)), vec_field(L, 1, "ambient", zb_v3(0.3f, 0.3f, 0.3f)));
  return 0;
}

/* @lua render.atmosphere(atmosphere: Atmosphere|false)
 * Sky and fog. The engine keeps the horizon's up direction and dip in step with the camera
 * over the planet. false switches both off.
 */
static int r_atmosphere(lua_State *L) {
  zb_render *r = S(L)->cfg.render;
  zb_atmosphere a = *zb_render_atmosphere(r);
  if (lua_isboolean(L, 1) && !lua_toboolean(L, 1)) {
    a.enabled = false;
    zb_render_set_atmosphere(r, &a);
    return 0;
  }
  luaL_checktype(L, 1, LUA_TTABLE);
  lua_getfield(L, 1, "enabled");
  a.enabled = lua_isnil(L, -1) ? true : lua_toboolean(L, -1);
  lua_pop(L, 1);
  a.zenith = vec_field(L, 1, "zenith", zb_v3(0.25f, 0.45f, 0.8f));
  a.horizon = vec_field(L, 1, "horizon", zb_v3(0.7f, 0.8f, 0.9f));
  a.sun_dir = zb_v3_normalize(vec_field(L, 1, "sun", zb_v3(0.3f, 0.6f, -0.7f)));
  a.sun_color = vec_field(L, 1, "sun_color", zb_v3(1.0f, 0.95f, 0.8f));
  if (zb_v3_dot(a.up, a.up) < 0.5f) {
    a.up = zb_v3(0.0f, 1.0f, 0.0f);
  }
  a.fog_density = zb_fog_density_for(num_field(L, 1, "fog_distance", 0.0f), 0.98f);
  zb_render_set_atmosphere(r, &a);
  return 0;
}

/* @lua render.palette(palette: Palette|false)
 * Quantises the scene to the palette with ordered dithering (text stays as drawn); false
 * switches it off.
 */
static int r_palette(lua_State *L) {
  zb_render *r = S(L)->cfg.render;
  if (lua_isboolean(L, 1) && !lua_toboolean(L, 1)) {
    zb_render_set_palette(r, 0, 0, 0.0f);
    return 0;
  }
  const char *lut = "palettes/base_lut.png", *bayer = "palettes/bayer8.png";
  float dither = 0.08f;
  if (lua_istable(L, 1)) {
    lua_getfield(L, 1, "lut");
    lut = luaL_optstring(L, -1, lut);
    lua_getfield(L, 1, "bayer");
    bayer = luaL_optstring(L, -1, bayer);
    dither = num_field(L, 1, "dither", dither);
  }
  zb_render_set_palette(r, zb_render_load_texture(r, lut), zb_render_load_texture(r, bayer), dither);
  if (lua_istable(L, 1)) {
    lua_pop(L, 2);
  }
  return 0;
}

/* @lua render.clear_color(r: number, g: number, b: number)
 * Background colour.
 */
static int r_clear_color(lua_State *L) {
  zb_render_set_clear_color(S(L)->cfg.render, (float)luaL_checknumber(L, 1), (float)luaL_checknumber(L, 2),
                            (float)luaL_checknumber(L, 3));
  return 0;
}

/* @lua render.daylight(on: boolean)
 * Lights the scene from the world's sky (the sun, the moon and the stars, day
 * and night, the seasons of plants and snow) instead of render.light and the
 * colours of render.atmosphere; its fog distance still applies.
 */
static int r_daylight(lua_State *L) {
  luaL_checktype(L, 1, LUA_TBOOLEAN);
  zb_render_set_daylight(S(L)->cfg.render, lua_toboolean(L, 1));
  return 0;
}

/* @lua render.pin_time(seconds?: number)
 * Holds the time that animates water and swaying plants (for photos and
 * golden images); nil lets it run with the game again.
 */
static int r_pin_time(lua_State *L) {
  double t = luaL_optnumber(L, 1, -1.0);
  luaL_argcheck(L, lua_isnoneornil(L, 1) || t >= 0.0, 1, "time must not be negative");
  zb_render_pin_time(S(L)->cfg.render, t);
  return 0;
}

/* A strength or distance argument: a number, or false for 0. */
static float number_or_false(lua_State *L, int arg) {
  if (lua_isboolean(L, arg) && !lua_toboolean(L, arg)) {
    return 0.0f;
  }
  lua_Number v = luaL_checknumber(L, arg);
  luaL_argcheck(L, v >= 0.0 && isfinite(v), arg, "must be a finite number >= 0");
  return (float)v;
}

/* @lua render.vignette(strength: number|false): number
 * Comfort vignette: darkens the edges of every view (around each eye's optical centre in VR) by up to
 * strength (0 .. 1; 0 or false switches it off), e.g. while the carpet turns or speeds up. Returns the
 * strength in effect.
 */
static int r_vignette(lua_State *L) {
  zb_render *r = S(L)->cfg.render;
  zb_render_set_vignette(r, number_or_false(L, 1));
  lua_pushnumber(L, zb_render_vignette(r));
  return 1;
}

/* @lua render.brightness(brightness?: number): number
 * The player's brightness: the image is multiplied by it (0.5 .. 2, default 1) before the palette.
 * Returns the brightness in effect.
 */
static int r_brightness(lua_State *L) {
  zb_render *r = S(L)->cfg.render;
  if (!lua_isnoneornil(L, 1)) {
    zb_render_set_brightness(r, (float)luaL_checknumber(L, 1));
  }
  lua_pushnumber(L, zb_render_brightness(r));
  return 1;
}

/* @lua render.xr_hud(distance: number|false, pixel?: number): number
 * Screen text in VR is drawn at the headset's resolution. false or 0 (the default) shows the canvas
 * (one view's width, render.stats().internal_width / views, by the internal height) filling every eye's
 * view; a distance (metres, up to 1000) puts it on a plane that far in front of the head instead, the
 * canvas centre straight ahead, so both eyes see it in the same direction. pixel is the size of a canvas
 * pixel on that plane in metres (default: as wide as a pixel in the middle of the view). Returns the
 * distance in effect.
 */
static int r_xr_hud(lua_State *L) {
  zb_render *r = S(L)->cfg.render;
  float pixel = lua_isnoneornil(L, 2) ? 0.0f : number_or_false(L, 2);
  zb_render_set_xr_hud(r, number_or_false(L, 1), pixel);
  lua_pushnumber(L, zb_render_xr_hud(r, NULL));
  return 1;
}

/* @lua render.internal_height(height?: integer): integer
 * Gets or sets the internal rendering height (default 360).
 */
static int r_internal_height(lua_State *L) {
  zb_script *s = S(L);
  if (!lua_isnoneornil(L, 1)) {
    zb_render_set_internal_height(s->cfg.render, (int)luaL_checkinteger(L, 1));
  }
  lua_pushinteger(L, zb_render_internal_height(s->cfg.render));
  return 1;
}

/* @lua render.draw_model(model: integer, transform?: Transform)
 * Draws a model this frame (call from a frame hook).
 */
static int r_draw_model(lua_State *L) {
  uint32_t h = (uint32_t)luaL_checkinteger(L, 1);
  zb_mat4 m = zb_m4_identity();
  if (lua_istable(L, 2)) {
    zb_vec3 pos = vec_field(L, 2, "position", zb_v3(0, 0, 0));
    zb_vec3 rot = vec_field(L, 2, "rotation", zb_v3(0, 0, 0)); /* Euler degrees, Y-X-Z */
    zb_vec3 scale = vec_field(L, 2, "scale", zb_v3(1, 1, 1));
    float d = ZB_PI / 180.0f;
    zb_quat q = zb_quat_mul(
        zb_quat_axis_angle(zb_v3(0, 1, 0), rot.y * d),
        zb_quat_mul(zb_quat_axis_angle(zb_v3(1, 0, 0), rot.x * d), zb_quat_axis_angle(zb_v3(0, 0, 1), rot.z * d)));
    m = zb_m4_trs(pos, q, scale);
  }
  zb_render_draw_model(S(L)->cfg.render, h, m);
  return 0;
}

/* @lua render.set_lights(lights: table[]): integer
 * Sets the local point lights (fires, lamps, spells) for the next frames, each
 * { position = {x, y, z} (render coordinates), radius = metres, color = {r, g, b} }; lit
 * models, terrain, plants and sprites take them per vertex. At most four are kept, the
 * rest dropped; returns how many were kept. An empty list turns them off.
 */
static int r_set_lights(lua_State *L) {
  zb_script *s = S(L);
  luaL_checktype(L, 1, LUA_TTABLE);
  zb_point_light lights[ZB_RENDER_MAX_LIGHTS];
  int n = 0;
  lua_Integer count = luaL_len(L, 1);
  for (lua_Integer i = 1; i <= count && n < ZB_RENDER_MAX_LIGHTS; ++i) {
    lua_rawgeti(L, 1, i);
    if (lua_istable(L, -1)) {
      int t = lua_gettop(L);
      zb_vec3 pos = vec_field(L, t, "position", zb_v3(0, 0, 0));
      zb_vec3 col = vec_field(L, t, "color", zb_v3(1, 1, 1));
      float radius = num_field(L, t, "radius", 0.0f);
      if (radius > 0.0f && radius < 10000.0f) {
        lights[n++] = (zb_point_light){pos, radius, col};
      }
    }
    lua_pop(L, 1);
  }
  lua_pushinteger(L, s->cfg.render ? zb_render_set_lights(s->cfg.render, lights, n) : n);
  return 1;
}

/* @lua render.draw_sprite(sprite: integer, position: number[], scale?: number, time?: number)
 * Draws a camera-facing sprite; the animation frame follows time (default: the pinned render
 * time if pinned, else simulation time).
 */
static int r_draw_sprite(lua_State *L) {
  zb_script *s = S(L);
  uint32_t h = (uint32_t)luaL_checkinteger(L, 1);
  luaL_checktype(L, 2, LUA_TTABLE);
  zb_vec3 pos = vec_at(L, 2, zb_v3(0, 0, 0));
  float scale = (float)luaL_optnumber(L, 3, 1.0);
  double pinned = zb_render_pinned_time(s->cfg.render);
  double t = luaL_optnumber(
      L, 4, pinned >= 0.0 ? pinned : (s->cfg.host.sim_time ? s->cfg.host.sim_time(s->cfg.host.ctx) : 0.0));
  zb_render_draw_sprite(s->cfg.render, h, pos, scale, t);
  return 0;
}

/* Reads rgba from the table at idx (missing: def). */
static void rgba_at(lua_State *L, int idx, float out[4], float def) {
  for (int i = 0; i < 4; ++i) {
    out[i] = def;
  }
  if (lua_istable(L, idx)) {
    for (int i = 0; i < 4; ++i) {
      lua_rawgeti(L, idx, i + 1);
      out[i] = (float)luaL_optnumber(L, -1, def);
      lua_pop(L, 1);
    }
  }
}

/* Reads up to n numbers of field name of the table at idx into out; true when present. */
static bool numbers_field(lua_State *L, int idx, const char *name, float *out, int n) {
  if (!lua_istable(L, idx)) {
    return false;
  }
  lua_getfield(L, idx, name);
  bool ok = lua_istable(L, -1);
  for (int i = 0; ok && i < n; ++i) {
    lua_rawgeti(L, -1, i + 1);
    out[i] = (float)luaL_optnumber(L, -1, out[i]);
    lua_pop(L, 1);
  }
  lua_pop(L, 1);
  return ok;
}

static float number_field(lua_State *L, int idx, const char *name, float def) {
  if (!lua_istable(L, idx)) {
    return def;
  }
  lua_getfield(L, idx, name);
  float v = (float)luaL_optnumber(L, -1, def);
  lua_pop(L, 1);
  return v;
}

/* @lua render.draw_text(font: integer, text: string, x: number, y: number, scale?: number, color?: number[], shadow?: number[])
 * Draws UTF-8 text in internal pixels (origin top-left) with an optional one-pixel shadow
 * colour; missing characters use the replacement glyph.
 */
static int r_draw_text(lua_State *L) {
  zb_script *s = S(L);
  uint32_t font = (uint32_t)luaL_checkinteger(L, 1);
  const char *text = luaL_checkstring(L, 2);
  float x = (float)luaL_checknumber(L, 3), y = (float)luaL_checknumber(L, 4);
  float scale = (float)luaL_optnumber(L, 5, 1.0);
  float rgba[4];
  rgba_at(L, 6, rgba, 1.0f);
  if (lua_istable(L, 7)) {
    float shadow[4];
    rgba_at(L, 7, shadow, 0.0f);
    zb_render_draw_text(s->cfg.render, font, text, x + scale, y + scale, scale, shadow);
  }
  zb_render_draw_text(s->cfg.render, font, text, x, y, scale, rgba);
  return 0;
}

/* @lua render.ui_grid(): UiGrid
 * The UI grid (the internal framebuffer) of the last frame: its width and height in pixels and
 * where it lies in the window (x, y, w, h normalised, origin top-left).
 */
static int r_ui_grid(lua_State *L) {
  zb_layout l = zb_render_last_layout(S(L)->cfg.render);
  int iw = l.internal_w > 0 ? l.internal_w : 640, ih = l.internal_h > 0 ? l.internal_h : 360;
  lua_createtable(L, 0, 6);
  lua_pushinteger(L, iw);
  lua_setfield(L, -2, "width");
  lua_pushinteger(L, ih);
  lua_setfield(L, -2, "height");
  double dw = l.drawable_w > 0 ? l.drawable_w : 1, dh = l.drawable_h > 0 ? l.drawable_h : 1;
  bool window = l.drawable_w > 0 && l.out_w > 0;
  lua_pushnumber(L, window ? l.out_x / dw : 0.0);
  lua_setfield(L, -2, "x");
  lua_pushnumber(L, window ? 1.0 - (l.out_y + l.out_h) / dh : 0.0);
  lua_setfield(L, -2, "y");
  lua_pushnumber(L, window ? l.out_w / dw : 1.0);
  lua_setfield(L, -2, "w");
  lua_pushnumber(L, window ? l.out_h / dh : 1.0);
  lua_setfield(L, -2, "h");
  return 1;
}

/* @lua render.ui_rect(x: number, y: number, w: number, h: number, color?: number[])
 * A filled rectangle on the UI grid.
 */
static int r_ui_rect(lua_State *L) {
  float rgba[4];
  rgba_at(L, 5, rgba, 1.0f);
  zb_render_draw_quad(S(L)->cfg.render, 0, (float)luaL_checknumber(L, 1), (float)luaL_checknumber(L, 2),
                      (float)luaL_checknumber(L, 3), (float)luaL_checknumber(L, 4), 0, 0, 1, 1, rgba);
  return 0;
}

/* @lua render.ui_image(texture: integer, x: number, y: number, opts?: UiImageOptions)
 * A texture, or its region opts.src = { x, y, w, h } in texels, on the UI grid at opts.w by
 * opts.h (default: the region's size times opts.scale), tinted by opts.color.
 */
static int r_ui_image(lua_State *L) {
  uint32_t tex = (uint32_t)luaL_checkinteger(L, 1);
  float x = (float)luaL_checknumber(L, 2), y = (float)luaL_checknumber(L, 3);
  float src[4] = {0, 0, 0, 0};
  numbers_field(L, 4, "src", src, 4);
  float rgba[4] = {1, 1, 1, 1};
  if (lua_istable(L, 4)) {
    lua_getfield(L, 4, "color");
    rgba_at(L, -1, rgba, 1.0f);
    lua_pop(L, 1);
  }
  float scale = number_field(L, 4, "scale", 1.0f);
  float w = number_field(L, 4, "w", 0), h = number_field(L, 4, "h", 0);
  if (w <= 0 || h <= 0) {
    float sw = src[2], sh = src[3];
    if (sw <= 0 || sh <= 0) {
      int tw = 0, th = 0;
      zb_render_texture_size(S(L)->cfg.render, tex, &tw, &th);
      sw = (float)tw;
      sh = (float)th;
    }
    w = sw * scale;
    h = sh * scale;
  }
  if (w > 0 && h > 0) {
    zb_render_draw_image(S(L)->cfg.render, tex, src[0], src[1], src[2], src[3], x, y, w, h, rgba);
  }
  return 0;
}

/* @lua render.ui_nine(texture: integer, x: number, y: number, w: number, h: number, opts: UiNineOptions)
 * A nine-slice frame on the UI grid from the texture's region opts.src (default: all of it) with
 * border widths opts.border = { left, top, right, bottom }: corners whole, edges and middle tiled.
 */
static int r_ui_nine(lua_State *L) {
  uint32_t tex = (uint32_t)luaL_checkinteger(L, 1);
  float x = (float)luaL_checknumber(L, 2), y = (float)luaL_checknumber(L, 3);
  float w = (float)luaL_checknumber(L, 4), h = (float)luaL_checknumber(L, 5);
  luaL_checktype(L, 6, LUA_TTABLE);
  float src[4] = {0, 0, 0, 0}, border[4] = {0, 0, 0, 0};
  numbers_field(L, 6, "src", src, 4);
  if (!numbers_field(L, 6, "border", border, 4)) {
    return luaL_argerror(L, 6, "border = { left, top, right, bottom } expected");
  }
  float rgba[4] = {1, 1, 1, 1};
  lua_getfield(L, 6, "color");
  rgba_at(L, -1, rgba, 1.0f);
  lua_pop(L, 1);
  zb_render_draw_nine(S(L)->cfg.render, tex, src[0], src[1], src[2], src[3], (int)border[0], (int)border[1],
                      (int)border[2], (int)border[3], x, y, w, h, rgba);
  return 0;
}

/* @lua render.ui_clip(x: number, y: number, w: number, h: number): boolean
 * Clips later UI drawing to the rectangle, within the clip before it; false when nested too deep.
 */
static int r_ui_clip(lua_State *L) {
  lua_pushboolean(L, zb_render_push_clip(S(L)->cfg.render, (float)luaL_checknumber(L, 1), (float)luaL_checknumber(L, 2),
                                         (float)luaL_checknumber(L, 3), (float)luaL_checknumber(L, 4)));
  return 1;
}

/* @lua render.ui_unclip()
 * Releases the last clip.
 */
static int r_ui_unclip(lua_State *L) {
  zb_render_pop_clip(S(L)->cfg.render);
  return 0;
}

/* @lua render.texture_from_pixels(w: integer, h: integer, rgba: string): integer
 * A texture made from w * h RGBA8 pixels (rows top to bottom), at most 1024 x 1024.
 */
static int r_texture_from_pixels(lua_State *L) {
  lua_Integer w = luaL_checkinteger(L, 1), h = luaL_checkinteger(L, 2);
  size_t len = 0;
  const char *bytes = luaL_checklstring(L, 3, &len);
  luaL_argcheck(L, w > 0 && h > 0 && w <= ZB_RENDER_MAX_SCRIPT_TEXTURE && h <= ZB_RENDER_MAX_SCRIPT_TEXTURE, 1,
                "size must be 1 to 1024 pixels each way");
  luaL_argcheck(L, len == (size_t)(w * h * 4), 3, "w * h * 4 bytes expected");
  uint32_t t = zb_render_texture_from_pixels(S(L)->cfg.render, (int)w, (int)h, (const unsigned char *)bytes);
  if (!t) {
    return luaL_error(L, "texture could not be made");
  }
  lua_pushinteger(L, t);
  return 1;
}

/* @lua render.update_texture(texture: integer, x: integer, y: integer, w: integer, h: integer, rgba: string)
 * Replaces a region of a texture made from pixels.
 */
static int r_update_texture(lua_State *L) {
  uint32_t t = (uint32_t)luaL_checkinteger(L, 1);
  lua_Integer x = luaL_checkinteger(L, 2), y = luaL_checkinteger(L, 3);
  lua_Integer w = luaL_checkinteger(L, 4), h = luaL_checkinteger(L, 5);
  size_t len = 0;
  const char *bytes = luaL_checklstring(L, 6, &len);
  luaL_argcheck(L, w > 0 && h > 0 && len == (size_t)(w * h * 4), 6, "w * h * 4 bytes expected");
  if (zb_render_update_texture(S(L)->cfg.render, t, (int)x, (int)y, (int)w, (int)h, (const unsigned char *)bytes) !=
      ZB_OK) {
    return luaL_error(L, "not a texture made from pixels, or the region is outside it");
  }
  return 0;
}

/* @lua render.texture_size(texture: integer): integer, integer
 * The size of a loaded texture in texels (0, 0 while it loads or when it failed).
 */
static int r_texture_size(lua_State *L) {
  int w = 0, h = 0;
  zb_render_texture_size(S(L)->cfg.render, (uint32_t)luaL_checkinteger(L, 1), &w, &h);
  lua_pushinteger(L, w);
  lua_pushinteger(L, h);
  return 2;
}

/* @lua render.free_texture(texture: integer)
 * Frees a texture made from pixels.
 */
static int r_free_texture(lua_State *L) {
  zb_render_free_texture(S(L)->cfg.render, (uint32_t)luaL_checkinteger(L, 1));
  return 0;
}

/* @lua render.stats(): RenderStats
 * Layout and draw statistics of the last frame.
 */
static int r_stats(lua_State *L) {
  const zb_render_stats *st = zb_render_get_stats(S(L)->cfg.render);
  lua_newtable(L);
  lua_pushinteger(L, st->layout.internal_w);
  lua_setfield(L, -2, "internal_width");
  lua_pushinteger(L, st->layout.internal_h);
  lua_setfield(L, -2, "internal_height");
  lua_pushinteger(L, st->layout.scale);
  lua_setfield(L, -2, "scale");
  lua_pushinteger(L, st->layout.out_x);
  lua_setfield(L, -2, "out_x");
  lua_pushinteger(L, st->layout.out_y);
  lua_setfield(L, -2, "out_y");
  lua_pushinteger(L, st->layout.out_w);
  lua_setfield(L, -2, "out_width");
  lua_pushinteger(L, st->layout.out_h);
  lua_setfield(L, -2, "out_height");
  lua_pushinteger(L, st->layout.drawable_w);
  lua_setfield(L, -2, "drawable_width");
  lua_pushinteger(L, st->layout.drawable_h);
  lua_setfield(L, -2, "drawable_height");
  lua_pushinteger(L, st->views);
  lua_setfield(L, -2, "views");
  lua_pushinteger(L, (lua_Integer)st->model_items);
  lua_setfield(L, -2, "model_draws");
  lua_pushinteger(L, (lua_Integer)st->sprite_items);
  lua_setfield(L, -2, "sprite_draws");
  lua_pushinteger(L, (lua_Integer)st->terrain_items);
  lua_setfield(L, -2, "terrain_items");
  lua_pushinteger(L, (lua_Integer)st->terrain_triangles);
  lua_setfield(L, -2, "terrain_triangles");
  lua_pushinteger(L, (lua_Integer)st->water_items);
  lua_setfield(L, -2, "water_items");
  lua_pushinteger(L, (lua_Integer)st->foliage_items);
  lua_setfield(L, -2, "foliage_items");
  lua_pushinteger(L, (lua_Integer)st->foliage_instances);
  lua_setfield(L, -2, "foliage_instances");
  lua_pushinteger(L, (lua_Integer)st->text_glyphs);
  lua_setfield(L, -2, "glyphs");
  lua_pushinteger(L, (lua_Integer)st->ui_quads);
  lua_setfield(L, -2, "ui_quads");
  lua_pushinteger(L, (lua_Integer)st->ui_batches);
  lua_setfield(L, -2, "ui_batches");
  lua_pushinteger(L, (lua_Integer)st->culled);
  lua_setfield(L, -2, "culled");
  lua_pushinteger(L, (lua_Integer)st->frames);
  lua_setfield(L, -2, "frames");
  lua_pushstring(L, zb_render_backend_of(S(L)->cfg.render)->name);
  lua_setfield(L, -2, "backend");
  return 1;
}

/* @lua render.sprite_frame(sprite: integer, time: number): integer
 * Number of animation frames the sprite has advanced at time.
 */
static int r_sprite_frame(lua_State *L) {
  lua_pushinteger(L, (lua_Integer)zb_render_sprite_frame_number(S(L)->cfg.render, (uint32_t)luaL_checkinteger(L, 1),
                                                                luaL_checknumber(L, 2)));
  return 1;
}

/* @lua render.text_glyphs(font: integer, text: string): integer[]
 * Glyph indices the font uses for text.
 */
static int r_text_glyphs(lua_State *L) {
  uint32_t glyphs[256];
  size_t n = zb_render_text_glyphs(S(L)->cfg.render, (uint32_t)luaL_checkinteger(L, 1), luaL_checkstring(L, 2), glyphs,
                                   ZB_ARRAY_LEN(glyphs));
  lua_newtable(L);
  for (size_t i = 0; i < n; ++i) {
    lua_pushinteger(L, glyphs[i]);
    lua_rawseti(L, -2, (lua_Integer)i + 1);
  }
  return 1;
}

/* @lua audio.play(path: string, options?: PlayOptions): integer
 * Plays a WAV or OGG file; returns a voice handle (0 when all voices are busy).
 */
static int a_play(lua_State *L) {
  zb_script *s = S(L);
  const char *path = luaL_checkstring(L, 1);
  zb_play_desc d = zb_play_defaults();
  if (lua_istable(L, 2)) {
    d.volume = num_field(L, 2, "volume", 1.0f);
    d.pitch = num_field(L, 2, "pitch", 1.0f);
    lua_getfield(L, 2, "loop");
    d.loop = lua_toboolean(L, -1);
    lua_pop(L, 1);
    lua_getfield(L, 2, "group");
    d.group = (lua_isstring(L, -1) && strcmp(lua_tostring(L, -1), "music") == 0) ? ZB_AUDIO_MUSIC : ZB_AUDIO_EFFECTS;
    lua_pop(L, 1);
  }
  lua_pushinteger(L, (lua_Integer)zb_audio_play(s->cfg.audio, path, &d));
  return 1;
}

/* @lua audio.stop(voice: integer)
 * Stops a voice.
 */
static int a_stop(lua_State *L) {
  zb_audio_stop(S(L)->cfg.audio, (uint32_t)luaL_checkinteger(L, 1));
  return 0;
}

/* @lua audio.state(voice: integer): "playing"|"stopped"
 * Whether a voice still plays.
 */
static int a_state(lua_State *L) {
  zb_voice_state st = zb_audio_voice_state(S(L)->cfg.audio, (uint32_t)luaL_checkinteger(L, 1));
  lua_pushstring(L, st == ZB_VOICE_PLAYING ? "playing" : "stopped");
  return 1;
}

/* @lua audio.set_volume(voice: integer, volume: number)
 * Changes a voice's volume.
 */
static int a_set_volume(lua_State *L) {
  zb_audio_set_voice_volume(S(L)->cfg.audio, (uint32_t)luaL_checkinteger(L, 1), (float)luaL_checknumber(L, 2));
  return 0;
}

/* @lua audio.group_volume(group: "master"|"music"|"effects", volume?: number): number
 * Gets or sets a volume group (and returns it).
 */
static int a_group_volume(lua_State *L) {
  zb_script *s = S(L);
  const char *g = luaL_checkstring(L, 1);
  zb_audio_group group = strcmp(g, "music") == 0 ? ZB_AUDIO_MUSIC : ZB_AUDIO_EFFECTS;
  if (strcmp(g, "master") == 0) {
    if (!lua_isnoneornil(L, 2)) {
      zb_audio_set_master_volume(s->cfg.audio, (float)luaL_checknumber(L, 2));
    }
    lua_pushnumber(L, zb_audio_master_volume(s->cfg.audio));
    return 1;
  }
  if (!lua_isnoneornil(L, 2)) {
    zb_audio_set_group_volume(s->cfg.audio, group, (float)luaL_checknumber(L, 2));
  }
  lua_pushnumber(L, zb_audio_group_volume(s->cfg.audio, group));
  return 1;
}

/* @lua audio.voices(): integer
 * Number of active voices.
 */
static int a_voices(lua_State *L) {
  lua_pushinteger(L, (lua_Integer)zb_audio_active_voices(S(L)->cfg.audio));
  return 1;
}

/* @lua audio.decoder_bytes(voice: integer): integer
 * Decoder memory of a streaming voice.
 */
static int a_decoder_bytes(lua_State *L) {
  lua_pushinteger(L, (lua_Integer)zb_audio_voice_decoder_bytes(S(L)->cfg.audio, (uint32_t)luaL_checkinteger(L, 1)));
  return 1;
}

/* @lua audio.locked(): boolean
 * Web: true until the first user gesture allows audio.
 */
static int a_locked(lua_State *L) {
  lua_pushboolean(L, zb_audio_is_locked(S(L)->cfg.audio));
  return 1;
}

/* ---- save ---------------------------------------------------------------------------- */

static void push_save_table(lua_State *L) {
  if (lua_getfield(L, LUA_REGISTRYINDEX, REG_SAVE) == LUA_TTABLE) {
    return;
  }
  lua_pop(L, 1);
  zb_script *s = S(L);
  lua_newtable(L);
  char path[1100];
  snprintf(path, sizeof path, "%s%s", s->cfg.user_dir ? s->cfg.user_dir : "", SAVE_FILE);
  char *text = NULL;
  size_t len = 0;
  if (s->cfg.fs && s->cfg.fs->read(s->cfg.fs->ctx, path, s->cfg.a, &text, &len) == ZB_OK) {
    zb_luon_doc doc;
    zb_luon_error err;
    if (zb_luon_parse(&doc, s->cfg.a, text, len, &err) == ZB_OK && zb_value_is(&doc.root, ZB_VAL_TABLE)) {
      lua_pop(L, 1);
      zb_script_push_luon(L, &doc.root);
      zb_luon_free(&doc);
    } else {
      zb_warn("save data %s is corrupt (%d: %s); starting empty", path, err.line, err.message);
    }
    zb_free(s->cfg.a, text);
  }
  lua_pushvalue(L, -1);
  lua_setfield(L, LUA_REGISTRYINDEX, REG_SAVE);
}

/* @lua save.get(key: string): any
 * Reads a value from the player's save data.
 */
static int s_get(lua_State *L) {
  const char *key = luaL_checkstring(L, 1);
  push_save_table(L);
  lua_getfield(L, -1, key);
  return 1;
}

/* @lua save.set(key: string, value: nil|boolean|number|string|table)
 * Stores a value (nested tables of plain values) in the save data.
 */
static int s_set(lua_State *L) {
  const char *key = luaL_checkstring(L, 1);
  int t = lua_type(L, 2);
  luaL_argcheck(L, t == LUA_TNIL || t == LUA_TBOOLEAN || t == LUA_TNUMBER || t == LUA_TSTRING || t == LUA_TTABLE, 2,
                "nil, boolean, number, string or table expected");
  push_save_table(L);
  lua_pushvalue(L, 2);
  lua_setfield(L, -2, key);
  return 0;
}

static void put(zb_array *out, const char *text, size_t len) {
  for (size_t k = 0; k < len; ++k) {
    zb_array_push(out, &text[k]);
  }
}

static void puts_(zb_array *out, const char *text) { put(out, text, strlen(text)); }

/* A string as a Lua literal that reads back exactly. */
static void put_quoted(zb_array *out, const char *s, size_t len) {
  puts_(out, "\"");
  for (size_t k = 0; k < len; ++k) {
    unsigned char c = (unsigned char)s[k];
    char tmp[8];
    if (c == '"' || c == '\\') {
      tmp[0] = '\\';
      tmp[1] = (char)c;
      put(out, tmp, 2);
    } else if (c == '\n') {
      puts_(out, "\\n");
    } else if (c < 32 || c == 127) {
      snprintf(tmp, sizeof tmp, "\\%03u", c);
      puts_(out, tmp);
    } else {
      put(out, (const char *)&c, 1);
    }
  }
  puts_(out, "\"");
}

/* Writes the value at idx as LUON into out. Only the C buffer grows while the
 * table walk pushes keys and values, so the Lua stack stays the walk's own. */
static void write_luon(lua_State *L, int idx, zb_array *out, int depth) {
  idx = lua_absindex(L, idx);
  switch (lua_type(L, idx)) {
    case LUA_TBOOLEAN: puts_(out, lua_toboolean(L, idx) ? "true" : "false"); break;
    case LUA_TNUMBER: {
      char tmp[64];
      if (lua_isinteger(L, idx)) {
        snprintf(tmp, sizeof tmp, "%lld", (long long)lua_tointeger(L, idx));
      } else {
        snprintf(tmp, sizeof tmp, "%.17g", (double)lua_tonumber(L, idx));
      }
      puts_(out, tmp);
      break;
    }
    case LUA_TSTRING: {
      size_t len;
      const char *str = lua_tolstring(L, idx, &len);
      put_quoted(out, str, len);
      break;
    }
    case LUA_TTABLE:
      if (depth > 8) {
        puts_(out, "nil");
        break;
      }
      puts_(out, "{");
      lua_pushnil(L);
      while (lua_next(L, idx)) {
        int kt = lua_type(L, -2), vt = lua_type(L, -1);
        if ((kt == LUA_TSTRING || kt == LUA_TNUMBER) &&
            (vt == LUA_TBOOLEAN || vt == LUA_TNUMBER || vt == LUA_TSTRING || vt == LUA_TTABLE)) {
          puts_(out, "[");
          write_luon(L, -2, out, depth + 1);
          puts_(out, "]=");
          write_luon(L, -1, out, depth + 1);
          puts_(out, ",");
        }
        lua_pop(L, 1);
      }
      puts_(out, "}");
      break;
    default: puts_(out, "nil"); break;
  }
}

void zb_script_write_luon(lua_State *L, int idx, luaL_Buffer *b, int depth) {
  zb_array out;
  zb_array_init(&out, zb_script_from(L)->cfg.a, 1);
  write_luon(L, idx, &out, depth);
  luaL_addlstring(b, out.data ? (const char *)out.data : "", out.len);
  zb_array_free(&out);
}

/* @lua save.flush(): boolean
 * Writes the save data to the user data directory.
 */
static int s_flush(lua_State *L) {
  zb_script *s = S(L);
  push_save_table(L);
  int t = lua_gettop(L);
  luaL_Buffer b;
  luaL_buffinit(L, &b);
  luaL_addstring(&b, "return ");
  zb_script_write_luon(L, t, &b, 0);
  luaL_addstring(&b, "\n");
  luaL_pushresult(&b);
  size_t len;
  const char *text = lua_tolstring(L, -1, &len);
  char path[1100];
  snprintf(path, sizeof path, "%s%s", s->cfg.user_dir ? s->cfg.user_dir : "", SAVE_FILE);
  zb_result r = s->cfg.fs ? s->cfg.fs->write(s->cfg.fs->ctx, path, text, len) : ZB_ERR_UNSUPPORTED;
  if (r != ZB_OK) {
    zb_warn("could not write save data to %s (%s)", path, zb_result_str(r));
  } else if (s->cfg.host.user_data_changed) {
    s->cfg.host.user_data_changed(s->cfg.host.ctx);
  }
  lua_pushboolean(L, r == ZB_OK);
  return 1;
}

/* ---- registration -------------------------------------------------------------------- */

static void reg(lua_State *L, const char *name, const luaL_Reg *fns) {
  lua_newtable(L);
  luaL_setfuncs(L, fns, 0);
  lua_setglobal(L, name);
}

void zb_script_open_api(zb_script *s) {
  lua_State *L = s->L;
  static const luaL_Reg engine_fns[] = {{"info", e_info},
                                        {"quit", e_quit},
                                        {"time", e_time},
                                        {"tick", e_tick},
                                        {"pause", e_pause},
                                        {"hold_world", e_hold_world},
                                        {"set_vsync", e_vsync},
                                        {"set_frame_cap", e_frame_cap},
                                        {"set_time_scale", e_time_scale},
                                        {"set_fullscreen", e_fullscreen},
                                        {"log", e_log},
                                        {"hash_state", e_hash_state},
                                        {"packages", e_packages},
                                        {"set_package_enabled", e_set_package_enabled},
                                        {"set_flash_strength", e_set_flash_strength},
                                        {"credits", e_credits},
                                        {"reset", e_reset},
                                        {NULL, NULL}};
  luaL_newlib(L, engine_fns);
  lua_pushstring(L, ZB_VERSION);
  lua_setfield(L, -2, "version");
  lua_pushstring(L, ZB_API_VERSION);
  lua_setfield(L, -2, "api_version");
  lua_pushvalue(L, -1);
  lua_setfield(L, LUA_REGISTRYINDEX, ZB_SCRIPT_REGISTRY_ENGINE);
  lua_setglobal(L, "engine");
  static const luaL_Reg vfs_fns[] = {
      {"exists", v_exists}, {"read", v_read}, {"list", v_list}, {"load", v_load}, {NULL, NULL}};
  reg(L, "vfs", vfs_fns);
  static const luaL_Reg input_fns[] = {{"define", i_define},
                                       {"bind", i_bind},
                                       {"clear", i_clear},
                                       {"bindings", i_bindings},
                                       {"state", i_state},
                                       {"mode", i_mode},
                                       {"device", i_device},
                                       {"rumble", i_rumble},
                                       {"capture", i_capture},
                                       {"pointer", i_pointer},
                                       {"claim", i_claim},
                                       {"inject_pointer", i_inject_pointer},
                                       {"add_stick", i_add_stick},
                                       {"add_button", i_add_button},
                                       {"set_user_binding", i_set_user_binding},
                                       {NULL, NULL}};
  reg(L, "input", input_fns);
  if (s->cfg.test_api) {
    lua_getglobal(L, "engine");
    lua_pushcfunction(L, e_resize_window);
    lua_setfield(L, -2, "resize_window");
    lua_pop(L, 1);
    lua_getglobal(L, "input");
    lua_pushcfunction(L, i_inject);
    lua_setfield(L, -2, "inject");
    lua_pop(L, 1);
  }
  static const luaL_Reg render_fns[] = {{"model", r_model},
                                        {"texture", r_texture},
                                        {"sprite", r_sprite},
                                        {"font", r_font},
                                        {"state", r_state},
                                        {"camera", r_camera},
                                        {"light", r_light},
                                        {"clear_color", r_clear_color},
                                        {"pin_time", r_pin_time},
                                        {"daylight", r_daylight},
                                        {"atmosphere", r_atmosphere},
                                        {"palette", r_palette},
                                        {"internal_height", r_internal_height},
                                        {"vignette", r_vignette},
                                        {"brightness", r_brightness},
                                        {"xr_hud", r_xr_hud},
                                        {"draw_model", r_draw_model},
                                        {"draw_sprite", r_draw_sprite},
                                        {"set_lights", r_set_lights},
                                        {"draw_text", r_draw_text},
                                        {"ui_grid", r_ui_grid},
                                        {"ui_rect", r_ui_rect},
                                        {"ui_image", r_ui_image},
                                        {"ui_nine", r_ui_nine},
                                        {"ui_clip", r_ui_clip},
                                        {"ui_unclip", r_ui_unclip},
                                        {"texture_from_pixels", r_texture_from_pixels},
                                        {"update_texture", r_update_texture},
                                        {"free_texture", r_free_texture},
                                        {"texture_size", r_texture_size},
                                        {"stats", r_stats},
                                        {"sprite_frame", r_sprite_frame},
                                        {"text_glyphs", r_text_glyphs},
                                        {NULL, NULL}};
  reg(L, "render", render_fns);
  static const luaL_Reg audio_fns[] = {{"play", a_play},
                                       {"stop", a_stop},
                                       {"state", a_state},
                                       {"set_volume", a_set_volume},
                                       {"group_volume", a_group_volume},
                                       {"voices", a_voices},
                                       {"decoder_bytes", a_decoder_bytes},
                                       {"locked", a_locked},
                                       {NULL, NULL}};
  reg(L, "audio", audio_fns);
  static const luaL_Reg save_fns[] = {{"get", s_get}, {"set", s_set}, {"flush", s_flush}, {NULL, NULL}};
  reg(L, "save", save_fns);
  zb_script_open_world(s);
  zb_script_open_create(s);
  zb_script_open_save(s);
  zb_script_open_sim(s);
  zb_script_open_bodies(s);
  zb_script_open_creatures(s);
  zb_script_open_mana(s);
  zb_script_open_gesture(s);
  zb_script_open_net(s);
  zb_script_open_xr(s);
}
