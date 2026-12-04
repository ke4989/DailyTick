# Android home-screen widgets

Widgets are experimental. DailyTick provides five layouts for viewing a habit and checking in from the Android launcher.

## Layouts and configuration

The target grid sizes are 1×1, 2×1, 1×2, 2×2, and 4×2. Actual dimensions depend on the launcher. Each widget keeps its layout proportions and fits within the space available; extra space can remain transparent.

Add a DailyTick widget using your launcher's widget picker, then choose a habit and the available display options. Each instance has its own habit binding and options, so multiple widgets can show different habits or different views of the same habit.

To change an existing widget, open Preferences → 桌面小部件. Launchers that support widget reconfiguration may also offer an edit action. Canceling configuration leaves the saved choices unchanged. Resizing preserves the habit binding and display options.

Archived habits cannot be selected for a new binding. A widget whose habit is subsequently archived becomes read-only.

## Display and check-in

- Tap the progress ring to check in. The ring shows a check mark when the daily target is complete.
- The 1×1 layout places the habit emoji inside the ring.
- Larger layouts offer habit information and statistics according to the available space. The 2×2 layout can include a description; the 4×2 layout can show a recent-history heatmap.
- Counts, rings, and heatmaps use the habit's color. Text uses the bundled Outfit and Noto Sans SC fonts where supported; emoji uses the system's emoji rendering.

A widget action follows the same habit eligibility and daily-count rules as an in-app check-in. Widgets do not undo check-ins, backfill a prior day, or change habit date ranges.

Queued actions show their state rather than immediately reporting success. A tap can show 已接收 while queued, 正在记录 while executing, or 待确认 if its outcome still needs confirmation. An action that was saved but whose display refresh failed can show 已记录，等待刷新.

## Refresh and background behavior

Widgets and the app use the same database and check-in logic. A durable operation receipt prevents the same queued action from being applied twice after an interrupted delivery. App changes, including check-ins, edits, archiving, and deletion, request a widget refresh.

Android system jobs handle background updates. A periodic refresh and date/time-related events provide additional refresh opportunities. Doze, force-stop, battery restrictions, system quotas, and launcher behavior can delay updates. A midnight refresh is not guaranteed to occur at exactly 00:00. Opening the app can help it recover when background execution has been restricted.

Background widget work does not initiate WebDAV backup. Automatic backup retains its separate foreground behavior.

## Data and privacy

Widget bindings, cached display data, and queued actions are device-local and are excluded from portable JSON backups. After a device migration or loss of local configuration, reconfigure widgets explicitly. A restored habit is not automatically matched to an old widget by name.

Cached habit display snapshots are encrypted separately from the main database. Launcher-rendered text and images can remain visible outside the app's control. [Storage authentication](home-storage-auth.md) does not protect information already displayed on the launcher, and [database encryption](local-data-encryption.md) does not hide launcher caches.

Widget sizing, font rendering, refresh timing, accessibility, and reconfiguration support vary by Android version and launcher. On Android 7.0–7.1, Chinese text uses a system font because the bundled variable font is not supported.
