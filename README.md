<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="mite menu app icon: a stopwatch with a slice of the day filled in">
</p>

<h1 align="center">mite menu</h1>

<p align="center">
  Track your time in <a href="https://mite.de">mite</a> from the Mac menu bar.<br>
  Pick a project, type a ticket, and the timer runs.
</p>

<p align="center">
  <a href="https://github.com/fre-fyayc/mite/releases/latest"><b>Download for Mac</b></a>
  ·
  macOS 14 or later, Apple silicon
  ·
  <a href="CHANGELOG.md">What's new</a>
</p>

---

## Why mite menu

mite's own timer asks for a customer, a project, and a service every time you start. mite menu saves those as
**pairs** you book often, such as **Acme — Development**. Starting work is two steps: pick the pair, type a note.

It also keeps a second clock for **working time**, your whole day. At the end of the day it can book the time you
worked but did not put on a project, so your hours in mite match your day.

| | |
| --- | --- |
| ⏱ **Project timer** | One click starts a mite entry. Switching pairs pauses the last one. Finish rounds it up to 15 minutes. |
| 🕘 **Working time** | Start, pause, and stop your day. The menu bar shows it, such as `7:05`, and turns red past your daily hours. |
| ➕ **The difference** | Day longer than your bookings? Add the gap to a pair you choose, in exact minutes. |
| 📝 **Start and end times** | Saves the start, breaks, and end of each day in mite, ready to copy into another system. |
| ⌨️ **Keyboard** | **⌃⌥M** opens the menu from any app. **1** to **9** start your first nine pairs. |

Your API key stays in the macOS Keychain. mite menu talks only to your own mite account.

## Install

1. [Download the latest **Mite-Menu** zip](https://github.com/fre-fyayc/mite/releases/latest) and double-click it.
2. Drag **Mite Menu** into your **Applications** folder and open it.
3. macOS blocks the first start, because the app is not notarized by Apple. Open
   **System Settings → Privacy & Security**, scroll down, and choose **Open Anyway** next to Mite Menu.

A timer icon appears in the menu bar. mite menu has no Dock icon and no window of its own: everything starts from
that icon.

Prefer to build it yourself? See [Development](docs/DEVELOPMENT.md).

## Set up in three minutes

Click the menu-bar icon and choose **Settings…** (or press ⌘, while the menu is open).

**1. Connect.** In mite, open your user menu, turn on **API access**, and copy the API key. In the **Connection**
tab, enter your account name (`your-account` from `your-account.mite.de`) and the key, then choose **Connect**.

**2. Add your pairs.** In the **Pairs** tab, click **+**, choose a project and a service, and choose **Add Pair**.
Add one for each thing you book often. Drag to reorder: the first nine get the keys 1 to 9.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-pairs-dark.png">
  <img src="docs/images/settings-pairs-light.png" width="520" alt="The Pairs tab of Settings, listing four pairs such as Acme — Development, with + and − buttons and the switch Round the whole entry up to 15 minutes">
</picture>

**3. Set your day.** In the **Working Time** tab, enter your **Daily hours**, such as `8`, and choose which pair
receives the difference. If you also need your start and end times, choose a pair under **Save the times to**.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-working-time-dark.png">
  <img src="docs/images/settings-working-time-light.png" width="520" alt="The Working Time tab of Settings: Daily hours 8, Add the difference to and Save the times to Internal — Meetings, the lunch break switch, and the morning reminder">
</picture>

**4. Optional:** in the **General** tab, turn on **Open mite menu at login**.

Everything saves as you change it, and Edit → Undo works in Settings.

## A day with mite menu

| When | You do | mite menu does |
| --- | --- | --- |
| **Morning** | Log on | Asks *Start working time?* and counts from when you first logged on. |
| **Start a task** | Pick a pair, type a ticket or note, press Return | Creates the entry in mite and starts its timer. |
| **Switch task** | Pick another pair | Pauses the running entry with its exact minutes and starts the new one. |
| **Back to a task** | Choose it under **Today** | Continues the same entry, with the same note. |
| **Task done** | Choose **Finish · 30 min** | Stops the timer and rounds the whole entry up to the next 15 minutes. |
| **Break** | Choose **Pause Working Time** | Pauses your day and the project timer together. **Resume Working Time** continues both. |
| **Evening** | Choose **Stop Working Time** | Ends the day. If your day was longer than your bookings, **Stop and Add 18 min** books the gap. |

The menu bar always shows your working time, and next to it the time of the running task.

## Keyboard shortcuts

| Keys | Where | Does |
| --- | --- | --- |
| **⌃⌥M** | Anywhere | Opens the mite menu. Turn it off in Settings → General. |
| **1** – **9** | Open menu | Starts the first nine pairs. |
| **⌘,** | Open menu | Opens Settings. |
| **Return** · **Delete** | Pairs tab | Renames · removes the selected pair. |
| **⌥⌘↑** · **⌥⌘↓** | Pairs tab | Moves the selected pair up · down. |
| **⌘Z** | Settings | Undoes the last change. |

## Details

<details>
<summary><b>Rounding: Pause or Finish</b></summary>

- **Pause** stops the timer and keeps the exact minutes. The entry stays under **Today**, ready to continue.
- **Finish** rounds the **whole entry** up to the next 15 minutes, including earlier runs. One second to 15:00
  becomes 15 minutes, 15:01 becomes 30.
- Turn rounding off in **Settings → Pairs**. The menu then offers only **Pause**.
- Starting another pair or continuing another entry pauses the running one. It never rounds.

</details>

<details>
<summary><b>Working time and the menu-bar clock</b></summary>

- Working time is the time of day since you started, minus your pauses. It never rounds and is separate from the
  project timer.
- It keeps counting while the Mac sleeps, while the lid is closed, and while mite menu is quit. Quitting does not end
  the day; **Stop Working Time** does.
- Past your daily hours the time turns red and shows how far over you are, such as `8:12 +0:12`.
- The clock stops on its own after **10 hours 45 minutes** and says *stopped at 10:45*. Resuming the same day
  continues past that.
- A stopped day stays in the menu until you start the next one, so you can still add its difference the next
  morning.

</details>

<details>
<summary><b>Adding the difference</b></summary>

The difference is your working time minus what is booked in mite for that day. With a pair chosen in
**Settings → Working Time**, the menu offers **Add 18 min to Internal — Meetings**, and Stop offers
**Stop and Add 18 min**.

The minutes are exact and carry the note `Working time`. Adding again on the same day adds to that entry.

</details>

<details>
<summary><b>Saving start, breaks, and end</b></summary>

Need the times of your day for another system? Choose a pair under **Save the times to** in
**Settings → Working Time**. Each day then gets one entry with 0 minutes, and its note holds the times:
`08:12–17:03, Pause 12:05–12:40`.

- The entry appears when you start working time and changes when you pause, resume, or stop.
- Without a network the times are kept and sent later. The menu says *not saved in mite yet*.
- Only breaks you take with **Pause Working Time** are listed. The automatic lunch break has no clock time.
- To correct a day, edit the note in mite after you stop. A day you have stopped is not written again.
- Another pair applies from the next new entry. An existing one stays where it is.

</details>

<details>
<summary><b>Lunch break</b></summary>

Turn on **Deduct a 30-minute lunch break after 6 hours** in **Settings → Working Time**. Each day past 6 hours then
leaves out 30 minutes: the clock waits at 6:00 for half an hour, so 8:30 counts as 8:00. You can let the clock run
through lunch. Entries in mite are not changed.

</details>

<details>
<summary><b>Morning reminder</b></summary>

On weekdays, the first time you log on, unlock, or wake the Mac, mite menu asks whether to start working time.

- **Start from 8:12** counts from that first log-on, even if you answer later.
- **Later** asks again at the next unlock or wake.
- **Not Today** stays quiet until tomorrow.

Under **Count from** you choose whether the day starts when you open the lid or when you unlock the screen. Turn
the reminder off in **Settings → Working Time**.

</details>

<details>
<summary><b>Where your data lives</b></summary>

- **API key:** the macOS Keychain.
- **Pairs and settings:** `~/.config/mite-menu/config.json`. **Show Config File in Finder** in the Pairs tab opens
  it. You can edit it by hand; the format is in [Development](docs/DEVELOPMENT.md#the-config-file).
- **Start, breaks, and end:** the last 14 days in `times.json` next to it, if you save the times to mite.
- **Time entries:** only in mite. Removing a pair never touches its entries.

</details>

## Troubleshooting

**"Mite Menu can't be opened" or "Apple could not verify…"**
The app is not notarized. Use **Open Anyway** in **System Settings → Privacy & Security**, or run once in Terminal:
`xattr -dr com.apple.quarantine "/Applications/Mite Menu.app"`.

**⌃⌥M does nothing.** Another app may use that shortcut. Settings → General says so when you turn it on.

**A pair says *Not active in mite*.** Its project or service was archived in mite. Remove the pair or reactivate
it in mite.

**Open at Login needs approval.** Choose **Open Login Items Settings** in Settings → General and turn on Mite Menu.

## License

MIT. See [LICENSE](LICENSE).
