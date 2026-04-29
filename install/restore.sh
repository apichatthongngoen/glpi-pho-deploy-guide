#!/usr/bin/env bash
# GLPI restore
# ใช้: ./restore.sh YYYY-MM-DD
# ดึงไฟล์ backup จาก $HOME/glpi_backups (หรือ $GLPI_BACKUP_DIR)

set -euo pipefail

if [ $# -ne 1 ]; then
  echo "usage: $0 YYYY-MM-DD" >&2
  exit 1
fi

DATE="$1"
cd "$(dirname "$0")"

BACKUP_DIR="${GLPI_BACKUP_DIR:-$HOME/glpi_backups}"
DB_FILE="$BACKUP_DIR/glpi-db-$DATE.sql.gz"
FILES_FILE="$BACKUP_DIR/glpi-files-$DATE.tar.gz"

[ -f "$DB_FILE" ]    || { echo "missing: $DB_FILE" >&2; exit 1; }
[ -f "$FILES_FILE" ] || { echo "missing: $FILES_FILE" >&2; exit 1; }

set -a; . ./.env; set +a

read -r -p "ยืนยัน restore $DATE ทับข้อมูลปัจจุบัน? (yes/N) " ans
[ "$ans" = "yes" ] || { echo "ยกเลิก"; exit 0; }

echo "[1/4] stop glpi"
docker compose stop glpi

echo "[2/4] restore database"
gunzip -c "$DB_FILE" \
  | docker compose exec -T db mariadb -uroot -p"$DB_ROOT_PASSWORD" "$GLPI_DB_NAME"

echo "[3/4] restore files"
tar xzf "$FILES_FILE"

echo "[4/4] start glpi"
docker compose start glpi

echo "restore done: $DATE"
