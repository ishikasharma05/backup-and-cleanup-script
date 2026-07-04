#!/usr/bin/env bash
#
# simple_backup_and_cleanup.sh
#
# A simple version: backs up a folder, deletes old backups, logs everything.
# Edit the CONFIG section below to change paths — no command-line flags here.

set -euo pipefail

# ---------- CONFIG: edit these three lines ----------
# These paths do NOT exist yet on your machine. You must either:
#   (a) point them at real folders you already have, e.g. SOURCE_DIR="$HOME/Documents"
#   (b) or create them yourself first, e.g.:
#       mkdir -p ~/backup-test/source ~/backup-test/backups
#       echo "sample file" > ~/backup-test/source/file1.txt
# Then set the two paths below to match. The script will NOT create SOURCE_DIR
# for you — if it doesn't exist, the script deliberately stops instead of
# guessing what you meant. BACKUP_DIR IS created automatically if missing.
SOURCE_DIR="$HOME/backup-test/source"       # folder you want to back up — must already exist
BACKUP_DIR="$HOME/backup-test/backups"      # folder where backups are stored — auto-created if missing
RETENTION_DAYS=7                             # delete backups older than this
# -----------------------------------------------------

LOG_FILE="${BACKUP_DIR}/backup.log"

# Make sure the backup folder exists before we try to write to it
mkdir -p "${BACKUP_DIR}"

# Small function so we don't repeat "echo + write to file" everywhere
log() {
    local message="$1"
    local line="[$(date +"%Y-%m-%d %H:%M:%S")] ${message}"
    echo "${line}"
    echo "${line}" >> "${LOG_FILE}"
}

log "Starting backup and cleanup run"

# ---------- STEP 1: check the source folder actually exists ----------
if [ ! -d "${SOURCE_DIR}" ]; then
    log "ERROR: Source folder does not exist: ${SOURCE_DIR}"
    exit 1
fi

# ---------- STEP 2: create the timestamped backup ----------
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
FOLDER_NAME=$(basename "${SOURCE_DIR}")
ARCHIVE_NAME="${FOLDER_NAME}_${TIMESTAMP}.tar.gz"
ARCHIVE_PATH="${BACKUP_DIR}/${ARCHIVE_NAME}"

log "Backing up ${SOURCE_DIR} to ${ARCHIVE_PATH}"

tar -czf "${ARCHIVE_PATH}" -C "$(dirname "${SOURCE_DIR}")" "${FOLDER_NAME}"

log "Backup created: ${ARCHIVE_PATH}"

# ---------- STEP 3: delete backups older than RETENTION_DAYS ----------
# We only ever delete .tar.gz files INSIDE the backup folder — never the
# source folder. This is the safe default: we clean up old backups, not
# random files somewhere else.
log "Checking for backups older than ${RETENTION_DAYS} days"

find "${BACKUP_DIR}" -maxdepth 1 -name "*.tar.gz" -mtime +${RETENTION_DAYS} -print0 |
while IFS= read -r -d '' old_file; do
    log "Deleting old backup: ${old_file}"
    rm -f "${old_file}"
done

log "Backup and cleanup run finished"
