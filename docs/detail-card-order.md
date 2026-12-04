# Detail card ordering

Habit detail cards can share one order across the app or use an independent order for each habit.

## Choose an ordering mode

Open Settings → 偏好设置 → 详情卡片统一排序. Unified ordering is enabled by default.

- With unified ordering enabled, a completed card reorder changes the global order used by all habits.
- With unified ordering disabled, a habit initially inherits the global order. Its first effective reorder saves an independent order for that habit.
- Turning unified ordering back on preserves the independent orders. Turning it off again restores them.

Long-press a card's drag handle to reorder it. The notes summary card also supports a long press on its body. A short tap on its count controls or entry rail opens the habit's [note summary](note-summary.md).

An order is saved after a completed drop that changes the arrangement. Canceling a drag leaves the saved order unchanged. Deleting a habit removes its independent order.

## Compatibility and backups

Older arrangements retain their existing relative order. Missing supported cards are appended; unknown and duplicate card identifiers are ignored. The notes summary card appears last in the default order.

Local JSON, WebDAV, and recovery JSON exports preserve the global order, ordering mode, and optional independent habit orders. Older backups without independent orders use unified ordering by default.

When importing into an empty habit database, the backup initializes the global order and mode. When importing into a database that already has habits, local global settings remain authoritative. Newly inserted or copied habits receive their imported independent order; merged or skipped habits retain their local order.

## Storage format

The existing `Preferences.cardOrder` field stores either a legacy comma-separated global order or a JSON object containing `global`, `unified`, and `byHabit`. Independent records use stable habit UUIDs. `lib/domain/detail_card_orders.dart` owns normalization and effective-order selection.

Ordering changes do not modify check-ins, notes, or database encryption settings.
