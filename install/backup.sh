#!/usr/bin/env bash
# GLPI daily backup
# วาง: ~/glpi_server/backup.sh  (ที่เดียวกับ docker-compose.yml)
# ใช้: ./backup.sh   หรือเรียกผ่าน cron

set -euo pipefail

cd "$(dirname "$0")"

DATE=$(date +%F)
BACKUP_DIR="${GLPI_BACKUP_DIR:-$HOME/glpi_backups}"
RETENTION_DAYS="${GLPI_BACKUP_RETENTION:-30}"

mkdir -p "$BACKUP_DIR"

set -a; . ./.env; set +a

echo "[$(date '+%F %T')] backup start  -> $BACKUP_DIR"

docker compose exec -T db mariadb-dump \
  -uroot -p"$DB_ROOT_PASSWORD" \
  --single-transaction --quick "$GLPI_DB_NAME" \
  | gzip > "$BACKUP_DIR/glpi-db-$DATE.sql.gz"

tar czf "$BACKUP_DIR/glpi-files-$DATE.tar.gz" storage/glpi

find "$BACKUP_DIR" -name 'glpi-*' -mtime +"$RETENTION_DAYS" -delete

echo "[$(date '+%F %T')] backup done"
ls -lh "$BACKUP_DIR/glpi-db-$DATE.sql.gz" "$BACKUP_DIR/glpi-files-$DATE.tar.gz"
