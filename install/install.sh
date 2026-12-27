#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
USER_NAME="$(id -un)"
BIN_DIR="$HOME/.local/bin"
HYPR_DIR="$HOME/.config/hypr"
mkdir -p "$BIN_DIR" "$HYPR_DIR"
install -Dm755 "$ROOT/bin/omarchy-deep-work" "$BIN_DIR/omarchy-deep-work"
sudo install -Dm755 "$ROOT/install/root-helper.py" /usr/local/libexec/omarchy-deep-work-root
sudo install -d -m755 /etc/omarchy-deep-work
if [[ ! -f /etc/omarchy-deep-work/blocked-sites.txt ]]; then
  sudo install -m644 "$ROOT/config/blocked-sites.txt" /etc/omarchy-deep-work/blocked-sites.txt
fi
printf '%s ALL=(root) NOPASSWD: /usr/local/libexec/omarchy-deep-work-root start, /usr/local/libexec/omarchy-deep-work-root status, /usr/local/libexec/omarchy-deep-work-root stop\n' "$USER_NAME" | sudo tee /etc/sudoers.d/omarchy-deep-work >/dev/null
sudo chmod 440 /etc/sudoers.d/omarchy-deep-work
sudo visudo -cf /etc/sudoers.d/omarchy-deep-work
sudo systemctl daemon-reload
sudo systemctl enable omarchy-deep-work-recover.service
sudo systemctl start omarchy-deep-work-recover.service
if ! grep -q 'deep-work.conf' "$HYPR_DIR/hyprland.conf" 2>/dev/null; then
  printf '\nsource = ~/.config/hypr/deep-work.conf\n' >> "$HYPR_DIR/hyprland.conf"
fi
install -Dm644 "$ROOT/hypr/deep-work.conf" "$HYPR_DIR/deep-work.conf"
echo "Updated helper, configuration, recovery service, and Hyprland shortcut."
echo "Restart/reload the Omarchy shell plugin to load the new control panel."
