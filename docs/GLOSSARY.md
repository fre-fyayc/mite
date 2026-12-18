# Glossary

One name per thing, used the same way in the menu, Settings, alerts, tooltips, and the README.
Code names (`FavoritePair`, `label`, `TrackerSnapshot`) stay in code and never reach the screen.

## Voice

Calm, direct, brief. Talk to "you". Say "click", "choose". Errors say what happened and what to do.

## Things

| Term | Means | Not |
| --- | --- | --- |
| Pair | One mite project plus one service, shown as one item in the menu. Choosing it starts a project timer | favorite, shortcut, row, preset |
| Name (of a pair) | What the menu shows for a pair, such as "Customer — Consulting" | label, title |
| Project | A mite project, with its customer when it has one | job |
| Service | A mite service, such as Consulting | activity, task type |
| Entry | One mite time entry. Today's entries are listed under **Today** | task, record, booking |
| Note | The ticket id or text saved on an entry | comment, description |
| Project timer | The mite timer that counts time on one entry | tracker, stopwatch |
| Working time | The whole day's clock, separate from the project timer | workday, attendance, clock (in UI text) |
| Daily hours | The working-time target for one day, such as 8 or 7:30 | standard hours, target minutes |
| Difference | Working time that is not booked on any entry yet | gap, unbooked time |
| Lunch break | 30 minutes left out of working time after 6 hours | lunch deduction |
| Morning reminder | The question on the first log-on of a weekday: start working time? | start reminder |
| Settings | The Settings window, with the tabs Connection, Pairs, and Working Time | Preferences, config |
| Config file | `~/.config/mite-menu/config.json`. Mentioned only next to **Show Config File in Finder** | config, JSON |

## Actions

| Term | Means | Not |
| --- | --- | --- |
| Start | Start a project timer on a pair, or start working time | begin, track |
| Pause | Stop the project timer and keep the exact minutes | stop (for the project timer) |
| Finish | Stop the project timer and round the whole entry up | complete, close, end |
| Resume | Continue an entry from Today, or continue paused working time | continue, restart |
| Stop | End working time for the day. It cannot be resumed | end day, finish (for working time) |
| Add (a pair) | Put a project and service into the menu as a new pair | create, new, save |
| Rename | Change a pair's name | edit, relabel |
| Move Up, Move Down | Change a pair's place in the menu | reorder, sort |
| Remove (a pair) | Take a pair out of the menu. Entries in mite stay. It can be undone | delete, trash |
| Connect | Check the account and API key against mite and load projects and services | log in, sign in, save connection |
| Add the difference | Book the difference on the chosen pair | book gap, fill up |

## Naming problems found in the app today

1. **The project timer's Stop.** With rounding off, the menu calls the project timer's pause **Stop**
   (`main.swift`, `rebuildMenu`). **Stop** also means ending working time for the day, which cannot be resumed.
   Fix: always say **Pause** for the project timer.
2. **Task.** The README says "Start a task", "Finish a task". The app says **entry** and **pair**. Fix: change the
   README to entry.
3. **Clock.** The Working Time tab says "The menu-bar clock turns red". Fix: "Working time in the menu bar turns red
   after this time."
