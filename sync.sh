#!/usr/bin/env bash

set -euo pipefail

# Check required environment variables
: "${SOURCE_DATABASE_URL:?Missing SOURCE_DATABASE_URL}"
: "${TARGET_DATABASE_URL:?Missing TARGET_DATABASE_URL}"

if [[ "$SOURCE_DATABASE_URL" == "$TARGET_DATABASE_URL" ]]; then
    echo "ERROR: Source and target databases are identical"
    exit 1
fi

# Install PostgreSQL 18 client
echo "Installing PostgreSQL client..."
dbclient-fetcher pgsql 18

# Create a temporary backup file
BACKUP_FILE=$(mktemp /tmp/mattermost-XXXXXX.dump)

# Remove the backup file when the script exits
trap 'rm -f "$BACKUP_FILE"' EXIT

# Backup the source database
echo "[$(date -u)] Starting database backup..."

pg_dump \
    --dbname="$SOURCE_DATABASE_URL" \
    --format=custom \
    --no-owner \
    --no-acl \
    --file="$BACKUP_FILE"

echo "[$(date -u)] Backup completed"
echo "Backup size: $(du -h "$BACKUP_FILE" | cut -f1)"

# Restore the backup to the target database
echo "[$(date -u)] Starting database restoration..."

pg_restore \
    --dbname="$TARGET_DATABASE_URL" \
    --clean \
    --if-exists \
    --no-owner \
    --no-acl \
    --single-transaction \
    --exit-on-error \
    "$BACKUP_FILE"

echo "[$(date -u)] Synchronization completed successfully"
