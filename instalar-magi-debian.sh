#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
THEME_SOURCE="$BASE_DIR/theme"

if (( EUID != 0 )); then
    exec sudo bash "$0" "$@"
fi

. /etc/os-release
if [[ "$ID" != debian || "${VERSION_ID:-}" != 13 ]]; then
    echo 'Este instalador foi preparado para Debian 13 (trixie).' >&2
    exit 1
fi
for item in Main.qml metadata.desktop theme.conf components assets; do
    [[ -e "$THEME_SOURCE/$item" ]] || { echo "Arquivo ausente: $item" >&2; exit 1; }
done

BACKUP_DIR="$(mktemp -d /var/backups/magi.XXXXXXXX)"
for item in /etc/X11/default-display-manager /etc/systemd/system/display-manager.service /etc/sddm.conf /etc/sddm.conf.d /usr/share/sddm/themes/magi; do
    if [[ -e "$item" || -L "$item" ]]; then
        cp -a --parents -- "$item" "$BACKUP_DIR/"
    fi
done
printf 'Backup da configuração anterior: %s\n' "$BACKUP_DIR"

# Usa apenas fontes oficiais nesta operação: repositórios de navegadores
# com erros não devem impedir a instalação do SDDM.
APT_SOURCES="$(mktemp -d /tmp/magi-apt.XXXXXXXX)"
trap 'rm -rf -- "$APT_SOURCES"' EXIT
chmod 755 "$APT_SOURCES"
cat > "$APT_SOURCES/debian.sources" <<'SOURCES'
Types: deb
URIs: https://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: deb
URIs: https://security.debian.org/debian-security
Suites: trixie-security
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
SOURCES
chmod 644 "$APT_SOURCES/debian.sources"
APT_OPTIONS=(-o "Dir::Etc::sourcelist=$APT_SOURCES/debian.sources" -o 'Dir::Etc::sourceparts=-')

# Mantém o GDM em execução durante a instalação dos pacotes.
apt-get "${APT_OPTIONS[@]}" update --error-on=any
DEBIAN_FRONTEND=noninteractive apt-get "${APT_OPTIONS[@]}" install -y --no-install-recommends sddm python3 fonts-dejavu-core fonts-noto-cjk qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtqml-workerscript qml6-module-qtcore qml6-module-qtmultimedia

install -d -m 755 /usr/share/sddm/themes/magi /etc/sddm.conf.d
cp -R -- "$THEME_SOURCE/Main.qml" "$THEME_SOURCE/metadata.desktop" "$THEME_SOURCE/theme.conf" "$THEME_SOURCE/components" "$THEME_SOURCE/assets" /usr/share/sddm/themes/magi/
chown -R root:root /usr/share/sddm/themes/magi
find /usr/share/sddm/themes/magi -type d -exec chmod 755 {} +
find /usr/share/sddm/themes/magi -type f -exec chmod 644 {} +
printf '[Theme]\nCurrent=magi\n' > /etc/sddm.conf.d/99-magi.conf

# /etc/sddm.conf tem prioridade sobre os arquivos em sddm.conf.d.
if [[ -f /etc/sddm.conf ]]; then
    python3 - <<'PY'
import configparser
from pathlib import Path
p = Path('/etc/sddm.conf')
c = configparser.ConfigParser(interpolation=None, strict=False)
c.optionxform = str
c.read(p)
if not c.has_section('Theme'):
    c.add_section('Theme')
c.set('Theme', 'Current', 'magi')
with p.open('w') as f:
    c.write(f)
PY
fi

printf 'shared shared/default-x-display-manager select sddm\n' | debconf-set-selections
printf '/usr/bin/sddm\n' > /etc/X11/default-display-manager
systemctl enable --force sddm.service

test "$(readlink -f /etc/systemd/system/display-manager.service)" = "$(readlink -f /usr/lib/systemd/system/sddm.service)"
test -r /usr/share/sddm/themes/magi/Main.qml
printf '\nMAGI instalado. O SDDM será usado na próxima inicialização.\n'
printf 'A sessão atual não foi reiniciada. Backup: %s\n' "$BACKUP_DIR"
