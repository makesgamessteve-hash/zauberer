<!-- SPDX-License-Identifier: CC-BY-4.0 -->
# Three bot runs for revenge (2026-12-01)

The gameplay bot (`tests/bots/play_bot.lua`, style "story", no tick budget) tried to reach
the story's goal of revenge: Azhdar falls in the duel. There were at most three runs,
each stopped after ten minutes of wall-clock time on the release build (worlds 1, 2 and 3).
Logs: [2026-12-01-revenge-logs/](2026-12-01-revenge-logs/).

**No run reached the goal.** None of them left the prologue.

| Run | World | Game time reached | Furthest beat | Where it stopped |
|---|---|---|---|---|
| 1 | 1 | day 2, 17:30 | flying | The carpet chose the heir. The heir unrolled it inside Farrokh's house, could not walk out (7 m short, against a wall), and the rug hovered 2.6 m above. "The carpet would not take the heir" for the rest of the run. |
| 2 | 2 | day 2, 23:30 | survival | The heir flew all the rings, then landed in the burnt valley: "nothing to gather here", "no firewood", "nothing to drink". The bot does not go looking for living plants, so it never lit a fire or boiled water. |
| 3 | 3 | day 1, 17:20 | village | The chores were done, but Farrokh moved about inside his house, and the bot stayed 2–16 m short of him (about 30 times, against walls and plinths) until the ten minutes ran out. |

All three blockers are ones the 2026-11-21 report already named: walking inside houses,
and finishing "survival". The bot plays faster than about one game day in five minutes,
so ten minutes reaches day 2 at best. The full saga (trail of ash, the Circle's remnants,
the storm, the citadel) needs many game days. It cannot be reached in ten minutes even
without getting stuck.
