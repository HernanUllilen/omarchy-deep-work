#!/usr/bin/env bash
set -euo pipefail
sudo /usr/local/libexec/omarchy-deep-work-root unblock 2>/dev/null || true
sudo systemctl disable --now omarchy-deep-work-recover.service 2>/dev/null || true
sudo rm -f /etc/systemd/system/omarchy-deep-work-recover.service
sudo rm -f /usr/local/libexec/omarchy-deep-work-root /etc/sudoers.d/omarchy-deep-work
sudo rm -rf /etc/omarchy-deep-work
sudo systemctl daemon-reload
rm -f "$HOME/.local/bin/omarchy-deep-work" "$HOME/.config/hypr/deep-work.conf"
echo "Deep Work helper removed. Remove the source line for deep-work.conf from ~/.config/hypr/hyprland.conf if present."
echo "Remove the shell widget with: omarchy plugin remove io.github.hernanullilen.deep-work"