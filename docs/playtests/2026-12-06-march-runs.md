<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Bot runs in the Ashen March (2026-12-06)

These runs check milestone M1 of [the story redesign plan](../design/story/02-implementation-plan.md): the story after the prologue is laid out in the Ashen March near Anarvan.

The rules were the same as for [the runs of 2026-12-02](2026-12-02-revenge-runs-after-fixes.md): the story bot on worlds 1, 2 and 3, each run stopped after ten minutes of wall-clock time. This time the three ran side by side.

The question was whether any flight after the prologue is longer than 7 km. Logs of the final round: [2026-12-06-march-logs/](2026-12-06-march-logs/).

**No flight after the prologue was longer than 7 km (the longest was 6.9 km).** Two of three runs finished the prologue, followed the trail of ash and found the Circle's remnants. Before the March, no run got past the first flight (426–462 km).

| Run | World | 2026-12-02 (before the March) | 2026-12-06 (in the March) | Flights after the prologue, km |
|---|---|---|---|---|
| 1 | 1 | prologue done; flying to the trail of ash (462 km) | trail, all five remnants, the Circle's legacy and the revelations by day 2, 19:32 | 4.9, 6.6, 5.5, 5.8, 5.4, 5.2 |
| 2 | 2 | prologue done; flying to the trail of ash (426 km) | trail and three remnants by day 2, 22:22; then night (time ran out) | 6.4, 4.7, 6.9, 5.9 |
| 3 | 3 | still in the village (Farrokh at prayer in the shrine) | the same: still in the village | – |

## Three rounds, two fixes

The runs were made three times. Each of the first two found a leg over 7 km, and the game was changed.

| Round | Run 1 flights, km | Run 2 flights, km | What was wrong |
|---|---|---|---|
| 1 | 4.6, 6.2, 5.5, 4.2, 6.0, 6.2 | **7.5**, 4.5, 4.9, 4.5, 4.2, 5.2 | The prologue ends 3 km out of the valley, in any direction. The trail of ash lay 4–6 km from Anarvan, on the other side. |
| 2 | 3.3, 6.7, 5.5, **7.7**, 5.5, 4.6 | 6.4, 4.7, 6.9, 5.9 | Between two hubs only the route through the hub places was kept short. The story today asks only for the Circle's sites, and a site to the next could be 7.7 km. |
| 3 | 4.9, 6.6, 5.5, 5.8, 5.4, 5.2 | 6.4, 4.7, 6.9, 5.9 | – |

The fixes:

1. **The trail of ash lies within 3.5 km of Anarvan.** The first hub is 5–5.5 km out. From anywhere the prologue ends, the trail is at most about 7 km away.
2. **The key goals form a chain of their own:** the trail, each Circle member's site and the Storm's Edge. Each is at most 7 km from the one before.

Both rules are checked on twenty homes in `tests/lua/test_march.lua`.

## What the runs show

- **The rumours lead the way.** After the trail of ash the bot hears "They say the old herbalist lives near the Reed Hollow, an hour's walk to the north." It flies there and is taught alchemy. Each remnant names the next.
- **A remnant takes about an hour of game time.** That includes the flight, the landing and the walk in. Run 1 went from the end of the prologue (day 2, 13:48) to the last remnant (19:32) in under six game hours.
- **After the remnants the bot has nothing it can do.** Divination needs a ritual, and the bot does not perform rituals, enchant or summon yet (milestone M9). So it flies about the wild.
- **Run 3** is the old problem from 2026-12-02. Farrokh prays in the shrine, and the bot does not reach him. That is the bot, not the March.

## Still to look at

- The hub places without content yet (safe places, dungeons, lore stones, outposts) are passed by. Chapters give them meaning from M5.
- After the remnants the HUD says what is missing, but nothing in the March points to a ritual teacher. That is M2 (guidance) and M8 (readiness).
- Run 3's Farrokh, for the bot.
