# mite

A small macOS menu-bar timer for [mite](https://mite.de). It replaces the part of mite.nano that does not fit this workflow: a short list of customer-or-project plus service pairs, then a ticket or note, then the timer starts.

Version 0.7.

## Quick start

### Set up once

1. [Install the app](#install-the-app). In Settings (⌘,), under **General**, turn on **Open mite menu at login**.
2. Click the timer icon in the menu bar and choose **Connect…**. Enter your mite subdomain and API key, then choose **Connect**.
3. In the **Pairs** tab, click **+**, choose a project and a service, and choose **Add Pair**. Do this for each one you book often, such as **Customer — Consulting**.
4. In the **Working Time** tab, enter your daily hours, such as `8`, and choose the pair that receives the difference between working time and booked time. Settings save as you change them. Open Settings again any time with **Settings…** in the menu.

### Every day

1. **Log on.** On a weekday, mite menu asks whether to start working time. Choose **Start**. You can also choose **Start Working Time** from the menu.
2. **Start an entry.** Click the timer icon and pick a pair. Type a ticket id or a short note and press Return. The project timer runs in mite.
3. **Switch entries.** Pick another pair. The running entry pauses on its own.
4. **Take a break.** Choose **Pause Working Time**. The project timer pauses with it. Choose **Resume Working Time** to continue both. For lunch, you can turn on **Deduct a 30-minute lunch break after 6 hours** in Settings once and let the clock run.
5. **Continue an entry.** Choose it under **Today**. It keeps its note.
6. **Finish an entry.** Choose **Finish**. The whole entry is rounded up to the next 15 minutes.
7. **End the day.** Choose **Stop Working Time**. If the clock is ahead of the booked time, choose **Stop and Add N min** to book the difference.

## What's new in 0.7

**Settings, rebuilt.** Settings has four tabs: General, Connection, Pairs, and Working Time. Changes save as you make them. In **Pairs**, rename, drag to reorder, remove, and add pairs, each with Edit > Undo. No more editing the config file by hand.

**A calmer menu bar.** The time shows hours and minutes, such as `7:05`, so it no longer ticks every second or changes width. Past your daily hours it shows how far, such as `8:12 +0:12`, as well as turning red. While a change goes to mite, the time dims instead of disappearing.

**A clearer menu.** The menu has sections: Working Time, Project Timer, Pairs, and Today. Details such as the note and the lunch break sit under each line. While the menu is open, **1** to **9** start the first nine pairs. Locked entries show a lock.

**Faster to reach.** **⌃⌥M** opens the menu from any app. **Open mite menu at login** is a switch in Settings. Copy and paste work in the note prompt and in Settings.

**An app icon**, and macOS 14 or later on Apple silicon.

## What's new in 0.6

**Lunch break.** Turn on **Deduct 30 min lunch break** once, and 30 minutes are left out of working time each day that passes 6 hours. The clock can run through lunch. Entries in mite are not changed.

## What's new in 0.5

**One pause for both timers.** Pausing, resuming, or stopping working time does the same to the project timer. A morning reminder offers to start working time, and rounding is a menu switch.

## What's new in 0.4

**Working time.** Start it in the morning, pause it for a break, and stop it when the day is done. Stop asks before it ends the day. That day cannot be resumed. When the clock is longer than the minutes already booked, the warning also offers to add that difference and clear the clock. The clock keeps running while the Mac is idle, asleep, or closed, and while the app is quit. It stops on its own after 10 hours and 45 minutes. This clock is the whole day, separate from the project timer, and it does not round. Set daily hours, such as 8, and the menu-bar time turns red after that.

## What's new in 0.3

**Pause, finish, and resume.** Pause stops the clock and keeps the minutes already tracked. Finish is what rounds the time up, and it rounds the whole entry, including earlier runs of the same task. **Today** lists those entries. Choose one to continue it, with the same note. Starting another pair, or resuming a different entry, also leaves the previous minutes unrounded.

## What's new in 0.2

**Round up to 15 minutes.** Stop saved the next full block instead of the exact elapsed time. One second through 15:00 became 15 minutes, and 15:01 became 30. The menu bar still showed the real elapsed time. In 0.2, stopping or starting another pair wrote that rounded block. Version 0.3 keeps the rounding for Finish only.

## What you can do

Click the timer icon in the menu bar and pick a saved pair, such as **Customer — Service**. Type a ticket id or a short note. Return starts the timer in your mite account. The icon shows how long this run has lasted.

**Pause** stops the run and leaves the minutes mite has counted. The entry stays under **Today**. Choose it to continue the same note and the same project. A coffee break does not add a full block. Starting another pair, or another entry from today, pauses the running one the same way.

**Round the whole entry up to 15 minutes** is a switch in the **Pairs** tab of Settings. When it is on, **Finish · 30 min** is the block written when the entry is done. One second through 15:00 becomes 15 minutes, and 15:01 becomes 30. That total includes time already saved on the entry. The menu bar still shows only the current run. When the switch is off, the menu offers only **Pause**, which saves the exact minutes.

Pairs are not chosen in two steps. Each menu row is one project and one service. The same project can be saved again with a different service.

## Requirements

- macOS 14 or later on Apple silicon
- Swift, from the Xcode Command Line Tools
- A mite user with API access turned on

## Run

```bash
swift run
```

Leave that terminal open. Quit from the menu.

## Download

Get **Mite-Menu-<version>.zip** from the [latest release](https://github.com/fre-fyayc/mite/releases/latest), double-click it, and move **Mite Menu** to Applications. The app is not notarized by Apple, so the first start is blocked: open **System Settings → Privacy & Security** and choose **Open Anyway** next to the message about Mite Menu. Needs macOS 14 or later on Apple silicon.

To build it yourself instead, follow the next section.

To publish a release: raise the number in `VERSION`, add a "What's new in" section to this README, commit and push, then run `tools/release.sh`.

## Install the app

Do this once, and again after you download a newer version. Afterward the timer starts like any other Mac app, and the Terminal window can be closed.

Open **Terminal**. Press Command-Space, type `Terminal`, and press Return. Paste this line and press Return. Change the path so it points at the folder where you downloaded this project.

```bash
~/path/to/mite-menu/install.sh
```

The script builds the app, replaces **Mite Menu**, and opens it. If the timer is already running, the script quits it first so the new version starts. The two lines about a missing search path can be ignored. Wait until the timer icon appears in the menu bar.

The app is saved as **Mite Menu** inside the Applications folder in your home folder. In Finder, choose **Go → Home**, then open **Applications**. Double-click **Mite Menu** to start it later. The timer stays in the menu bar at the top of the screen.

To start it every time you log in, open Settings (⌘, or **Settings…** in the menu), choose **General**, and turn on **Open mite menu at login**. If macOS asks for approval, choose **Open Login Items Settings** and turn on Mite Menu there.

**⌃⌥M** opens the menu from any app. Turn it off in the same tab if another app uses that shortcut.

## Connect once

1. In mite, open your user menu, allow API access, save, and copy the API key.
2. In the menu-bar app, choose **Connect…**.
3. Enter the account subdomain (`your-account` from `https://your-account.mite.de`) and the API key.
4. Choose **Connect**. The app loads your active projects and services.

The API key is stored in the macOS Keychain. It is not written into this repository or into the config file.

## Pairs

The **Pairs** tab of Settings lists the pairs in menu order.

- **Add:** click **+**, choose a project and a service, and choose **Add Pair**. The suggested name is `Customer — Service` when the project has a customer, and `Project — Service` when it does not. You can change it before adding.
- **Rename:** double-click a name, or select it and press Return. An empty name keeps the old one.
- **Reorder:** drag a row, or press Option-Command-Up Arrow or Down Arrow.
- **Remove:** select pairs and click **−** or press Delete. Entries in mite stay.

Edit > Undo (Command-Z) reverses each change. Each change is saved at once, and the menu shows it the next time it opens. A pair whose project or service is no longer active in mite says **Not active in mite**.

The list lives in `~/.config/mite-menu/config.json`, outside this repository. **Show Config File in Finder** in the **Pairs** tab reveals that file. When the file cannot be read, the menu offers the same item. You can still edit the file by hand. Settings reloads it when its window comes to the front.

Use **Add Pair** so the app writes each project and service id from your account. `your-account` is the subdomain from `your-account.mite.de`. The numbers below only show the shape of the file. They are not real mite ids.

```json
{
  "account": "your-account",
  "roundUpMinutes": 15,
  "standardMinutes": 480,
  "differenceProjectId": 1002,
  "differenceServiceId": 12,
  "pairs": [
    { "label": "Customer — Consulting", "projectId": 1001, "serviceId": 10 },
    { "label": "Internal — Meetings", "projectId": 1002, "serviceId": 11 },
    { "label": "Internal — Administration", "projectId": 1002, "serviceId": 12 }
  ]
}
```

Each pair has a `label`, a `projectId`, and a `serviceId`. The same project can appear twice when it uses two services.

Leave out `roundUpMinutes`, or set it to `0`, to store the exact tracked minutes. Any positive number is the block size. The rounding switch turns rounding off with `"roundUpOff": true` and keeps your block size, so turning it on again restores it. If no block size is set, it writes `15`.

**Ask to start working time on weekdays**, in the **Working Time** tab of Settings, is on by default. On a weekday, the first time you log on, unlock the screen, or wake the Mac, mite menu asks whether to start working time if today's clock has not started. **Start** counts from that first log-on, even if you answer later. **Later** asks again at the next unlock or wake. **Not today** stays quiet until tomorrow. Starting working time from the menu also counts as an answer. Turning the switch off writes `"startReminder": false`. By default the first log-on is the moment you open the lid or wake the Mac. In the **Working Time** tab, set **Count from** to **Unlocking the screen** to count from the unlock instead. That writes `"reminderFromUnlock": true`.

`standardMinutes` and the difference ids belong to working time, described below. Leave them out to skip both.

A pair whose project or service is no longer active is shown as unavailable.

## Working time

The project timer tracks one mite entry. Working time is the whole day. It does not round.

**Start Working Time** begins the day. **Pause Working Time** is a break. A running project timer pauses with it, without rounding. **Resume Working Time** continues a pause and starts that project timer again, unless another timer was started during the break or the entry was locked or deleted. **Stop Working Time** asks first. Stop ends the day. It also ends project work: a running project timer is finished like **Finish**, and an entry paused with working time is rounded the same way. Without rounding, the timer just stops. The time already counted stays on the clock, and that day cannot be resumed. When the clock is at least one minute ahead of the minutes already booked, and a pair is chosen for the difference, the warning also offers **Stop and Add N min**. That writes the exact gap to the pair and clears the clock. If booked time is already at least the clock, the warning is only Stop. If the write fails, the clock stays so the difference can be added from the menu. The clock is the time of day. It keeps running while the Mac is idle, asleep, or shut down, and while this app is not open. Closing the notebook sleeps the Mac. The closed time is counted when it wakes. Quit does not end the day, so choose Stop when the day is done. After 10 hours and 45 minutes the clock stops at that time, and later time is left out, including time the Mac spent asleep. The menu then says stopped at 10:45. Resume on the same day continues past that limit, until you choose Stop. The time already counted is kept.

**Deduct a 30-minute lunch break after 6 hours**, in the **Working Time** tab of Settings, is off by default. When it is on, 30 minutes are left out of working time each day that passes 6 hours, so the clock can run through lunch. The time waits at 6:00 for half an hour and then continues: 8:30 on the clock counts as 8:00. Pauses you take yourself are not credited, so they come off in addition. The daily target, overtime, and the difference use the shorter time. Entries in mite are not changed, so a project timer that runs through lunch keeps those minutes. The 10:45 limit still applies to the full clock, which then shows 10:15. The switch applies to the clock on screen right away, including a stopped day. It writes `"lunchBreak": true`.

The menu bar shows this time in hours and minutes, in front of the project timer. Seconds show in the open menu. In the **Working Time** tab of Settings, enter **Daily hours**, for example `8` or `7:30`. After that long, the time turns red and shows how far past it you are, such as `8:12 +0:12`.

Booked project time can be shorter than the day. Choose the pair that should receive the difference, then choose **Add 18 min to Customer — Service**. The minutes are exact. mite stores them on that pair with the note `Working time`. Choosing it again the same day adds any new difference to that entry.

When Stop leaves the clock, that day stays in the menu until you start the next one, including after you open the Mac the next morning. The difference is written on that day. **Start Working Time** then begins the new day. **Stop and Add** clears the clock once the entry is saved, so the next start can begin the same calendar day.

```json
"standardMinutes": 480,
"differenceProjectId": 1002,
"differenceServiceId": 12
```

`standardMinutes` is the daily target. 480 is 8 hours. Leave it out to keep the clock one color. The two ids pick a pair from the list. Leave them out until you want the difference written to mite. The settings window writes all three.

## License

MIT. See [LICENSE](LICENSE).
