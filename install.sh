#!/bin/bash
# Installs scroll-throttle: links it into ~/.local/bin, creates the speed
# config if missing, registers it to start at login (XFCE autostart), and
# (re)starts it now.
set -euo pipefail
cd "$(dirname "$0")"
SRC="$PWD/scroll-throttle"

mkdir -p ~/.local/bin ~/.config/autostart
chmod +x "$SRC"
ln -sfn "$SRC" ~/.local/bin/scroll-throttle

[ -f ~/.config/scroll-throttle ] || echo 8 > ~/.config/scroll-throttle

cat > ~/.config/autostart/scroll-throttle.desktop <<DESKTOP
[Desktop Entry]
Type=Application
Name=Scroll Throttle
Comment=Slow down trackpad scrolling over xrdp
Exec=$HOME/.local/bin/scroll-throttle
X-GNOME-Autostart-enabled=true
Hidden=false
DESKTOP

# Restart so the current session picks up any changes.
pkill -f '^python3 .*scroll-throttle' 2>/dev/null || true
sleep 1
setsid nohup ~/.local/bin/scroll-throttle >/dev/null 2>&1 </dev/null &
echo "scroll-throttle installed (keeping 1 in $(cat ~/.config/scroll-throttle) scroll events)"
