#!/usr/bin/env bash
set -euo pipefail
BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
if (( EUID != 0 )); then
    exec sudo bash "$0" "$@"
fi
SOURCE="$BASE_DIR/theme"
TARGET=/usr/share/sddm/themes/magi
for item in Main.qml metadata.desktop theme.conf components assets; do
    test -e "$SOURCE/$item"
done
test -d "$TARGET" || { echo "Instale o tema antes de executar a atualização." >&2; exit 1; }
BACKUP="$(mktemp -d /var/backups/magi-antes-seele.XXXXXXXX)"
cp -a "$TARGET" "$BACKUP/"
cp -R "$SOURCE/Main.qml" "$SOURCE/metadata.desktop" "$SOURCE/components" "$SOURCE/assets" "$TARGET/"
chown -R root:root "$TARGET"
find "$TARGET" -type d -exec chmod 755 {} +
find "$TARGET" -type f -exec chmod 644 {} +
diff -q "$SOURCE/Main.qml" "$TARGET/Main.qml"
diff -qr "$SOURCE/components" "$TARGET/components"
diff -qr "$SOURCE/assets" "$TARGET/assets"
printf 'Projeto Magi aplicado. Backup: %s\n' "$BACKUP"
printf 'A sessão atual foi preservada.\n'
