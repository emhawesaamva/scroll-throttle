# Scroll-Throttle

Slows down mouse/trackpad scrolling in an **xrdp** remote desktop session
(XFCE on Linux), for every app at once: Chrome, the terminal, everything.

Built for the setup of a Mac trackpad → Windows App (Microsoft's RDP
client) → xrdp on Linux, where scrolling is far too fast and nothing on the
Linux side has a setting to slow it down.

## Why scrolling is so fast

xrdp creates a virtual pointer device, `xrdpMouse`. Every scroll event the
RDP client sends becomes one full wheel click on that device (X buttons
4/5 for vertical, 6/7 for horizontal). A mouse wheel sends one event per
notch, which is fine, but a Mac trackpad sends a stream of tiny events per
swipe. xrdp turns each of them into a full wheel click, so one swipe
scrolls a whole page or more.

`xrdpMouse` has no scroll-speed properties (`xinput list-props` shows only
basic acceleration settings), and Chrome and xfce4-terminal have no
scroll-speed setting, so the fix has to filter the events themselves.

## How it works

`scroll-throttle` is a small Python script that uses the X libraries
directly through `ctypes` (no packages to install, no root needed):

1. **Mutes the wheel buttons** on `xrdpMouse` by remapping buttons 4–7 to 0
   (`xinput set-button-map xrdpMouse 1 2 3 0 0 0 0 8 9`). Apps stop seeing
   the raw flood of scroll clicks.
2. **Listens to XInput2 raw events** (`XI_RawButtonPress` on the root
   window). The X server still reports raw button presses with the
   original button number even when the button is mapped to 0. It only
   counts events whose *source* device is `xrdpMouse`, so its own injected
   clicks don't feed back into it.
3. **Replays 1 of every N** scroll clicks through XTEST (the same
   mechanism `xdotool` uses), separately for each direction.
4. **Resets the count after 0.4 s idle**, so the first event of every new
   gesture always goes through and small adjustments still respond.

On exit (SIGTERM/SIGINT/SIGHUP) it restores the normal button map. It waits
for X events with a 0.5 s `select()` timeout, so a stop signal is handled
promptly. A lock file in `$XDG_RUNTIME_DIR` ensures only one copy runs.

## Speed setting

The number in `~/.config/scroll-throttle` is **N**, meaning 1 of every N
scroll events is kept. Higher means slower.

| N | Effect |
|---|---|
| 1 | No slowdown (passes everything) |
| 3 | Noticeably slower |
| 4 | Slower |
| **8** | Much slower (current setting) |

The setting is read only at startup. After changing it, restart:

```sh
echo 6 > ~/.config/scroll-throttle
pkill -f '^python3 .*scroll-throttle'; setsid ~/.local/bin/scroll-throttle &
```

(Or just re-run `./install.sh`, which restarts it.) You can also pass N as
an argument for a one-off: `scroll-throttle 5`.

## Installing

```sh
cd Scroll-Throttle   # wherever you cloned it
./install.sh
```

This:

- symlinks `~/.local/bin/scroll-throttle` → `scroll-throttle` in this
  folder (so edits here take effect on the next restart)
- creates `~/.config/scroll-throttle` with `8` if it doesn't exist
- adds `~/.config/autostart/scroll-throttle.desktop` so it **starts
  automatically at login** (XFCE Session and Startup autostart; it also
  shows up under Settings → Session and Startup → Application Autostart,
  where it can be toggled off)
- restarts it in the current session

Requirements: `python3`, `xinput`, and the X runtime libraries
`libX11`, `libXi`, `libXtst` (all present on a standard Ubuntu/XFCE
install). No dev headers or pip packages needed.

## Checking it's running

```sh
pgrep -af '^python3 .*scroll-throttle'   # should show exactly one process
xinput get-button-map xrdpMouse          # 1 2 3 0 0 0 0 8 9 while active
```

A second copy refuses to start (`already running`).

## Stopping / uninstalling

- **Stop for now:** `pkill -f scroll-throttle`. Normal scrolling comes
  back right away. It starts again at next login.
- **Uninstall:** `./uninstall.sh` stops it, restores scrolling, and
  removes the autostart entry and the `~/.local/bin` link. It leaves
  `~/.config/scroll-throttle` in place.
- **If scrolling is ever dead** (e.g. the process was `kill -9`'d and
  couldn't restore the map):

  ```sh
  xinput set-button-map xrdpMouse 1 2 3 4 5 6 7 8 9
  ```

  Logging out and back in also resets it.

## Limitations

- Only works in an xrdp session (it looks for the `xrdpMouse` device and
  exits if it isn't there). On a local session it does nothing.
- It's a coarse filter: it drops whole wheel clicks, so it can't make a
  single click scroll less than an app's normal step. With a real mouse
  wheel (one event per notch) a high N would make the wheel feel
  unresponsive; it's tuned for a trackpad.
- The Mac's own **System Settings → Accessibility → Pointer Control →
  Trackpad Options → Scrolling speed** also reduces the event stream, and
  stacks with this.

## Files

```
scroll-throttle   the daemon (Python 3, ctypes against libX11/libXi/libXtst)
install.sh        symlink + config + login autostart + (re)start
uninstall.sh      stop, restore scrolling, remove autostart and symlink
README.md         this file
```

Installed state outside this folder:

```
~/.local/bin/scroll-throttle               symlink to this folder's script
~/.config/scroll-throttle                  N (speed setting)
~/.config/autostart/scroll-throttle.desktop  login autostart entry
```
