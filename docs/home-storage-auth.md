# Home storage and authentication

The home screen includes a collapsible 收纳区 for habits you want to keep separate from the ordinary list. Storage has its own membership and ordering; moving a habit does not change its check-in counts or history.

## Organize habits

Long-press and drag a habit into storage or back into the ordinary list. Storage accepts drops while collapsed, including when password protection is enabled. Placement is saved after a completed drop; a canceled drag leaves the saved placement unchanged.

Within storage, habits are grouped by the existing home-screen rules: open, completed today, and ended. Each group follows the saved storage order. New habits start in the ordinary list. Archiving preserves storage membership; deleting a habit removes its ordering records.

Local JSON, WebDAV, and recovery JSON backups preserve storage membership and order. Older backups start with no storage members. Imported inserts and copies inherit the source placement; merges and skips retain local placement.

## Enable protection

Storage protection is optional. It uses a separate app password, with optional enrolled system biometrics and a configurable reauthentication interval.

The password must contain at least six Unicode characters, cannot be blank, and requires confirmation when set. The app stores a salted password verifier rather than the password itself. Five incorrect passwords trigger a persisted 30-second cooldown.

Biometrics are off by default. When enabled, opening locked storage starts the system biometric prompt. Failure, cancellation, or unavailability offers the app-password fallback. The biometric flow does not use a device PIN fallback.

Changing the password, disabling protection, or changing biometric policy requires fresh verification. A cached storage-unlock session cannot approve these changes. Enabling biometrics requires the current app password; disabling them uses the currently enabled verification policy.

## Verification lifetime

Available intervals are 1, 3, 5, 10, or 30 minutes, or unlimited within the current foreground session. The default is 3 minutes.

Collapsing and reopening storage does not restart the verification timer. Increasing the configured interval does not extend an already earned session; shortening it applies from the original verification time. Expiry is checked when opening storage and does not interrupt an area that is already expanded.

A new process has no authorization. Returning from a real background transition or screen-off requires fresh verification, even with an unlimited foreground interval.

## Privacy and drafts

A temporary inactive state covers protected content and blocks input while retaining the existing session, its original deadline, and page-local drafts. A real background transition revokes authorization and collapses home storage.

Protected detail pages, dialogs, and editors remain mounted behind a locked gate after backgrounding. Reauthenticate to resume editing. Choosing to discard and return home asks for confirmation before closing those pages. Unsaved drafts exist only in memory and cannot survive process termination.

On Android, protected content requires native `FLAG_SECURE` before it is revealed. The secure-window policy remains active for locked protected routes and their exit transitions. If the native privacy requirement cannot be enabled, the app keeps the content hidden and offers recovery actions.

## Protection scope and recovery

Storage authentication controls access to protected app screens. It is separate from [database encryption](local-data-encryption.md) and does not encrypt individual habits.

[Widgets](android-appwidgets.md), exports, backups, and offline database recovery are separate access paths. [Global note summaries](note-summary.md) exclude storage habits while storage authentication is enabled, regardless of the current unlock session.

The password verifier, biometric policy, cooldown, and verification interval are device-local secure-storage data. They are excluded from the habit database and portable backups. Importing habits onto another device does not transfer that device's storage protection configuration.

There is no hidden password-reset or recovery bypass for this UI gate. Losing the password and access to enabled biometrics can make protected storage unavailable through the UI, but does not delete the habit data. Secure-storage failures do not silently open storage.
