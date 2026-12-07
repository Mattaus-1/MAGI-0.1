#!/usr/bin/env bash
set -euo pipefail
PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
for GREETER in sddm-greeter-qt6 sddm-greeter; do
    if command -v "$GREETER" >/dev/null 2>&1; then
        exec "$GREETER" --test-mode --theme "$PROJECT_DIR/theme"
    fi
done
echo 'Instale o SDDM com suporte a Qt 6 para abrir a prévia.' >&2
exit 1
