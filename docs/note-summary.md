# Habit notes and summaries

DailyTick supports notes attached to habits, a summary within each habit, and a searchable global notes list.

## Open and browse notes

Settings → 功能 → 小记汇总 opens the global list. Each habit detail includes a sortable notes summary card showing the total number of notes and the counts for the current calendar month and year. Counts represent stored notes, not distinct days, and update when notes are added or deleted.

Tap a summary count or the card's entry rail to open that habit's notes. The month and year counts use the current local calendar date, independently of any history period being browsed elsewhere on the detail page.

The list supports searching note text and habit names. Global browsing also offers a habit filter and includes eligible archived habits, marked 已归档. Notes are ordered by recorded day, newest first, then by note ID. More records load in batches as needed; list previews show up to three lines.

Open a note to read its full text, edit its body, or confirm deletion. Deleting a note does not delete check-ins. A global note viewer also offers 查看习惯 to open the associated habit.

## Global visibility

Each habit's scoped notes page has a 在全局小记中显示 switch. Visibility is enabled by default and persists when the habit moves between the ordinary home list and storage.

If [storage authentication](home-storage-auth.md) is enabled, notes belonging to storage habits are excluded from the global list, search, filters, and viewers, even while storage is unlocked. Their scoped list remains available through the protected habit route. The visibility preference is retained and takes effect again when the storage authentication restriction no longer applies.

Already-open global viewers hide content that becomes ineligible. Editing and deletion recheck eligibility and authorization when saving, so a stale viewer cannot write after access is revoked.

## Protected editing

Notes opened from a protected storage habit follow the same privacy behavior as its detail page. A temporary interruption covers the page. Returning from the background requires reauthentication, while the editor's unsaved draft remains only in memory. After successful reauthentication, editing can continue. Discarding the protected route asks for confirmation before abandoning unsaved changes.

Global visibility controls presentation and access through the global notes feature. It does not encrypt notes; [database encryption](local-data-encryption.md) is a separate option.

## Backups

Local JSON, WebDAV, and recovery JSON exports include notes and each habit's optional global-visibility preference. Older backups default newly imported habits to visible. Newly inserted or copied habits inherit the source preference; merges and skips retain the local preference.

Device authentication settings and unsaved editor drafts are excluded from portable backups. Deleting a habit removes its global-visibility preference along with the habit's other data.
