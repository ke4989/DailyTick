# Local database encryption and recovery

Database encryption is optional and off by default. It protects the local SQLite database at rest using SQLite3MultipleCiphers with ChaCha20-Poly1305. It is separate from [storage authentication](home-storage-auth.md) and backup encryption.

## Enable, disable, and change the recovery password

The encryption settings show whether the database is unencrypted, opening, migrating, encrypted, or requires recovery. Enabling encryption creates a random database encryption key and two independent ways to unlock it:

- A device-protected key wrap for normal app and widget access.
- A password-protected recovery wrap for recovery when the device wrap is unavailable.

Keep the recovery password separately from the device. It is not stored in portable JSON backups or included in a recovery package.

Enabling or disabling encryption verifies a converted database copy before replacing the active file. The app pauses competing database operations during conversion and uses a journal to reconcile an interrupted operation on the next start. Keep enough free space for the original database, a conversion copy, and SQLite work files.

Changing the recovery password replaces the password wrap without rewriting the database. It does not change passwords on older exported backups or recovery packages. Disabling encryption requires confirmation because the resulting database is plaintext.

## Normal use and failure behavior

Normal opening and widget check-ins use the device wrap without requesting the recovery password. The app and widgets share the same database runtime. Missing cipher support or failed key access is reported as an error rather than falling back to plaintext.

If the database cannot be opened, the existing recovery page offers an explicit retry of device unlock or recovery using the recovery password. Failed opening or interrupted conversion does not automatically create an empty replacement database. Available database copies and recovery information are retained when their state cannot be verified.

Neither a recovered key nor a correct password can repair missing or corrupt database bytes. If both key wraps or the database itself are lost, a separately preserved portable backup is needed. Avoid uninstalling or clearing app storage before preserving available backups and recovery files.

## Export an emergency recovery package

A `dailytick-recovery` ZIP is different from a portable DailyTick JSON backup. It contains a manifest, database bytes, and available password-recovery metadata. It never contains the recovery password, raw database key, or device Keystore key.

When the database opens, the app exports a checkpointed copy and marks the package consistent. When opening fails, the package preserves available on-disk files, including recovery or journal files where present, and is marked inconsistent. A package containing plaintext files must not be treated as fully encrypted.

Exporting a recovery package does not replace or delete the original database. Preserve the package and its password independently.

## Recover a portable JSON backup

From the project root, with the Dart dependencies available, run:

```sh
dart run tool/recover_database.dart <bundle.zip> <new.json>
```

Replace the placeholders with the recovery package and a new output filename. The tool prompts for the recovery password with terminal echo disabled; do not pass it as a command argument.

The tool verifies the package, unlocks the database using the password wrap, and writes a new portable JSON backup for the normal import flow. It does not overwrite the ZIP or an existing output file. An incorrect password or a canceled prompt leaves the inputs unchanged. The output JSON contains readable habit data and must be stored accordingly.

## Scope of protection

- Plain JSON exports remain readable. Backup encryption has its own password and is configured independently.
- Storage authentication is a screen-access control, not database encryption.
- Widget display snapshots use a separate Android Keystore encryption key. Bindings and queued-operation metadata remain outside database encryption; launcher-rendered text and images are outside app control.
- An unlocked process's memory and historical storage blocks are not protected by encrypting the current database. Deleting files is not secure erasure on flash storage.
- Interrupted conversion can temporarily leave an old plaintext copy. It is removed only after the replacement can be verified safely.

Android backup rules exclude the database directory and device secure-storage preferences from system backup. Explicit JSON and WebDAV backups remain separate mechanisms. Portable backups do not include device key wraps, device authentication settings, or widget operation receipts.
