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
# QtCore.Settings synchronizes independent SDDM QML engines across monitors.
if ! dpkg-query -W -f='${Status}' qml6-module-qtcore 2>/dev/null | grep -q 'install ok installed'; then
    apt-get install -y --no-install-recommends qml6-module-qtcore
fi
if ! dpkg-query -W -f='${Status}' qml6-module-qtmultimedia 2>/dev/null | grep -q 'install ok installed'; then
    apt-get install -y --no-install-recommends qml6-module-qtmultimedia
fi
BACKUP="$(mktemp -d /var/backups/magi-antes-seele.XXXXXXXX)"
cp -a "$TARGET" "$BACKUP/"
cp -R "$SOURCE/Main.qml" "$SOURCE/metadata.desktop" "$SOURCE/theme.conf" "$SOURCE/components" "$SOURCE/assets" "$TARGET/"
chown -R root:root "$TARGET"
find "$TARGET" -type d -exec chmod 755 {} +
find "$TARGET" -type f -exec chmod 644 {} +
diff -q "$SOURCE/Main.qml" "$TARGET/Main.qml"
diff -q "$SOURCE/theme.conf" "$TARGET/theme.conf"
diff -qr "$SOURCE/components" "$TARGET/components"
diff -qr "$SOURCE/assets" "$TARGET/assets"
printf 'Projeto Magi aplicado. Backup: %s\n' "$BACKUP"
printf 'A sessão atual foi preservada.\n'
