#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

[ "$(id -u)" -ne 0 ] || { echo "Jalankan sebagai user biasa, tanpa sudo."; exit 1; }

for c in pactl amixer alsactl stdbuf systemctl; do
    command -v "$c" >/dev/null || { echo "Perintah '$c' belum terpasang."; exit 1; }
done

grep -qiE 'es[sx]*83[0-9]{2}' /proc/asound/cards ||
    { echo "Kartu ES8336 tidak ditemukan. Instalasi dibatalkan."; exit 1; }

bin="$HOME/.local/bin/es8336-speakers.sh"
unit="$HOME/.config/systemd/user/es8336-speakers.service"

for f in "$bin" "$unit"; do
    if [ -e "$f" ]; then
        b="$f.bak-$(date +%Y%m%d-%H%M%S)"
        cp "$f" "$b"
        echo "Cadangan: $b"
    fi
done

install -Dm755 es8336-speakers.sh "$bin"
install -Dm644 es8336-speakers.service "$unit"
systemctl --user daemon-reload
systemctl --user enable es8336-speakers.service
systemctl --user restart es8336-speakers.service
echo "Selesai. Cek: journalctl --user -u es8336-speakers.service -b"
