<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Revenge runs after the fixes (2026-12-02)

A repeat of [the 2026-12-01 runs](2026-12-01-revenge-runs.md) after fixing their blockers. The rules were the same: the story bot, worlds 1, 2 and 3, one run after another, each stopped after ten minutes of wall-clock time. The goal is Azhdar falling in the duel. Logs: [2026-12-02-revenge-logs/](2026-12-02-revenge-logs/).

**No run reached the goal. Two of three finished the prologue** (none did before) and set off on Act II.

| Run | World | Before the fixes | After the fixes | Game time reached |
|---|---|---|---|---|
| 1 | 1 | stuck at "flying" (rug out of reach) | **prologue done**, flying to the trail of ash (462 km) | day 2, 19:16 |
| 2 | 2 | stuck at "survival" (no water, no fire) | **prologue done**, flying to the trail of ash (426 km) | day 2, 21:00 |
| 3 | 3 | stuck at "village" (Farrokh out of reach) | still at "village" when time ran out (Farrokh at prayer in the shrine) | day 1, 15:50 |

## What was fixed

In the game (OpenSpec change `fix-revenge-playtest-blockers`):

- **The rug unrolls out of doors.** Climbing out of the cellar, the heir stood in the house, and the rug unrolled there, under the roof, out of reach.
- **Reach to the carpet along the ground.** An unmanned carpet waits 2.5 m up. Reach was a straight line, so a heir 1.7 m from it could not step on. It is now 3 m along the ground, with the carpet at most 3.5 m above the feet.
- **Water at wells, cisterns and qanat outlets.** Foraging asks for boiled water. Around Anarvan in world 1 there is only the sea within 3.5 km, and gathering at the village's qanat gave nothing. It now draws four cups, and the HUD names the qanat outlet while foraging.

In the bot (`tests/bots/play_bot.lua`):

- It follows people who walk about, and enters whatever building they are in by its front door.
- It forages: water at the qanat, firewood beyond the ashes, a fire laid away from the carpet and lit with Kindle (after channelling fire mana), then water boiled.
- It mends a carpet burnt to the weft (gathers thread, channels life mana, patches).
- It flies long distances at boost (150 m/s), not 60 m/s.
- It gives up on a landing it cannot reach.

## Why ten minutes cannot reach revenge

- **The simulation speed.** The release build runs about 120–145 ticks a second headless. Ten minutes is about 80 000 ticks, roughly a day and a half of game time. Day 1 alone runs to 18:30, when Azhdar arrives at a fixed hour.
- **The distances.** Act II's first goal, the trail of ash, was 426–462 km from Anarvan. At full boost that is about 3 000 s of flight, some 25 minutes of wall-clock time. Then come the Circle's remnants (about 60 km each), divination, mastering ritual to tier 3, an ash ward, a summoned ally and the citadel.
- **The bot's reach.** Beyond the trail and the remnants, the bot does not yet perform rituals, enchant, summon, divine or fight the duel.

## Still to look at

- The trail of ash lies at Azhdar's first strike, near *his* home, hundreds of kilometres away. "Follow the scorched earth" may be meant to lead nearer.
- Run 3: Farrokh praying in the shrine is still hard for the bot to reach.
- The place line names Anarvan even 80 km away.
