# backup-and-cleanup-script

A Bash script that creates a timestamped, compressed backup of a folder and
automatically deletes old backup archives based on a retention period. Every
action is logged with a timestamp. Built as a practical exercise in shell
scripting, safe automation defaults, and Git-based version control.

## What it does

1. Compresses `SOURCE_DIR` into a timestamped `.tar.gz` file inside
   `BACKUP_DIR`.
2. Deletes any `.tar.gz` files in `BACKUP_DIR` older than `RETENTION_DAYS`.
3. Logs every step — with a timestamp — to both the screen and a log file
   (`BACKUP_DIR/backup.log`).

## Why cleanup only touches backup archives, never your source files

This is the one decision in this script that actually matters, so read it
before you run anything.

A script that deletes "old files" out of whatever folder you point it at is
one typo away from deleting real data that was never backed up. So this
script is built with one hard rule: **it only ever deletes `.tar.gz` files
that live inside `BACKUP_DIR` — files it created itself.** `SOURCE_DIR` is
never written to or deleted from. There is no flag or setting that can change
this. That's intentional — the safest version of "cleanup" is one where the
dangerous option doesn't exist to be misused in the first place.

## Requirements

- Bash
- `tar`, `find`, `date`, `basename`, `dirname` — all standard on Linux/macOS

## Setup

There is no installation step beyond making the script runnable:

```bash
git clone https://github.com/<your-username>/backup-and-cleanup-script.git
cd backup-and-cleanup-script
chmod +x simple_backup_and_cleanup.sh
```

### You must create the source folder yourself before running this

This script does **not** create `SOURCE_DIR` for you. If it doesn't exist,
the script stops immediately with a clear error instead of guessing what you
meant. `BACKUP_DIR` **is** created automatically if it's missing.

If you just want to test this out with throwaway data:

```bash
mkdir -p ~/backup-test/source ~/backup-test/backups
echo "sample file" > ~/backup-test/source/file1.txt
```

Then open `simple_backup_and_cleanup.sh` and confirm the config section at
the top matches:

```bash
SOURCE_DIR="$HOME/backup-test/source"
BACKUP_DIR="$HOME/backup-test/backups"
RETENTION_DAYS=7
```

Once you're ready to use it for real, change `SOURCE_DIR` to whatever folder
you actually want backed up, and `BACKUP_DIR` to wherever you want the
backups stored.

## Usage

```bash
./simple_backup_and_cleanup.sh
```

That's it — no flags. All configuration is done by editing the three
variables at the top of the script (`SOURCE_DIR`, `BACKUP_DIR`,
`RETENTION_DAYS`). This is deliberately simple and deliberately less
flexible than a flag-based version: you trade reusability across multiple
folders for a script that's easier to read top to bottom.

## Automating with cron

Run daily at 2 AM:

```bash
crontab -e
```

Add this line, using the **absolute path** to the script:

```
0 2 * * * /full/path/to/simple_backup_and_cleanup.sh >> /full/path/to/cron_output.log 2>&1
```

Cron does not use your interactive shell's working directory, so relative
paths that work when you run the script by hand will silently fail under
cron. Always use full absolute paths in the crontab line, and redirect
output somewhere you'll actually check it — cron does not surface errors to
you on its own.

## Log format

Every run appends lines like this to `BACKUP_DIR/backup.log`:

```
[2026-07-04 05:52:36] Starting backup and cleanup run
[2026-07-04 05:52:36] Backing up /home/user/backup-test/source to /home/user/backup-test/backups/source_20260704_055236.tar.gz
[2026-07-04 05:52:36] Backup created: /home/user/backup-test/backups/source_20260704_055236.tar.gz
[2026-07-04 05:52:36] Checking for backups older than 7 days
[2026-07-04 05:52:36] Backup and cleanup run finished
```

## Restoring from a backup

Restoring is manual and deliberate — this script does not automate it, on
purpose. To extract a backup:

```bash
tar -xzf /path/to/backups/source_20260704_055236.tar.gz -C /path/to/restore/location
```

## Why `.gitignore` exists in this repo

This script *generates* files every time it runs: the log file and the
`.tar.gz` archives. Those are runtime output, not source code, and they
don't belong in version control:

- **They bloat the repo.** Every archive committed sits in Git history
  forever, even after you delete it — Git doesn't forget.
- **They're meaningless to diff or merge.** Two people's `backup.log` files
  have nothing useful to compare; committing them just creates noise and
  potential merge conflicts over garbage.
- **They're machine-specific.** A log file full of paths and timestamps from
  your machine is not something anyone else's clone of this repo needs.

`.gitignore` tells Git to never track `*.log`, `*.tar.gz`, or the local test
folders (`backup-test/`, `test_source/`, `test_backups/`), so `git status`
and `git add .` stay clean and only real source files ever get committed.

## Known limitations

- No dry-run mode — there is no way to preview what would be deleted before
  it happens. Test with throwaway data first, always.
- No command-line flags — reusing this for a different folder means editing
  the script itself.
- No input validation on `RETENTION_DAYS` — an invalid value will fail with
  a `find` error rather than a clear message.
- No encryption, no offsite/remote backup support, no locking against
  concurrent runs. This is a learning-focused script, not a production
  backup system.

## Testing this yourself before trusting it

1. Run it against throwaway test data first (see Setup above), never real
   data on the first run.
2. Confirm the archive is valid: `tar -tzf archive.tar.gz` should list the
   files you expect.
3. Backdate a test archive and confirm retention deletion actually fires:
   ```bash
   touch -d "10 days ago" ~/backup-test/backups/some_archive.tar.gz
   ./simple_backup_and_cleanup.sh
   ```
   Check the log — it should say it deleted that specific file and nothing
   else.
4. Only after all three checks pass, point `SOURCE_DIR` at real data.
