#!/usr/bin/env bash
set -u
systemctl --user disable --now es8336-speakers.service 2>/dev/null
rm -f "$HOME/.local/bin/es8336-speakers.sh" \
      "$HOME/.config/systemd/user/es8336-speakers.service"
systemctl --user daemon-reload
echo "Sudah dihapus. File cadangan (.bak-*) tidak disentuh."
