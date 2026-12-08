#!/bin/bash
# Stops scroll-throttle, restores normal scrolling, and removes the login
# entry and ~/.local/bin link. Leaves ~/.config/scroll-throttle in place.
set -uo pipefail
pkill -f '^python3 .*scroll-throttle' 2>/dev/null
sleep 1
xinput set-button-map xrdpMouse 1 2 3 4 5 6 7 8 9 2>/dev/null
rm -f ~/.config/autostart/scroll-throttle.desktop ~/.local/bin/scroll-throttle
echo "scroll-throttle removed; normal scrolling restored"
