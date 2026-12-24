# Conky Gadgets (Rainmeter "Gadgets" port for Linux)

Six desktop panels for [Conky](https://github.com/brndnmtthws/conky) that copy the look of SilverAzide's excellent
[Gadgets](https://github.com/SilverAzide/Gadgets) suite for Windows Rainmeter: **CPU, GPU, Network, Drives, Weather and Chronometer**.

Everything is drawn by one Lua/Cairo renderer (`render.lua`); Conky only provides the transparent window and a 1 s tick.
Coordinates, fonts, palettes, bar/graph behaviour and number formatting were ported by hand from the original `.ini`/`.inc` files
(solid black background style, generic icons, IBM Plex Sans).

## Credits

- All the design belongs to **[SilverAzide](https://github.com/SilverAzide/Gadgets)** (Gadgets for Rainmeter).
- The CPU meter goes back to **james31231**'s *All CPU Meter*, a Windows Desktop Gadget, which SilverAzide's Rainmeter version is based on.
- Icons in `gadgets/img/` are taken from the original skin. See [NOTICE.md](NOTICE.md).

This is an unofficial, independent port. It is not affiliated with or endorsed by either author.

## Disclaimer (please read)

- **Made with [Claude Code](https://claude.com/claude-code)** (AI assistant) for my own desktop.
- **I have not reviewed this code for security issues.** It runs shell commands (`nvidia-smi`, `df`, `ping`, `ps`, `curl`, `ip`, `lsblk`), reads `/sys` and `/proc`, makes network requests (open-meteo.com for weather, api.ipify.org for your public IP, a ping to 1.1.1.1) and writes small state files under `~/.cache/conky-gadgets/`.
  **Reviewing it and deciding whether it is safe to run is your responsibility.** Use at your own risk, no warranty.
- The Network panel shows your internal and external IP address. Keep that in mind before sharing screenshots.

## Requirements

- Conky **1.25** with Lua + Cairo + Xlib support (Arch `extra/conky`; `conky-cairo`-style builds elsewhere), an X11 session or XWayland, and a compositor (the panels have transparent rounded corners).
- Font: IBM Plex Sans and IBM Plex Sans Condensed.
- Optional: `nvidia-smi` (GPU panel, NVIDIA only), `coretemp` hwmon (Intel core temperatures), a motherboard fan sensor in hwmon (CPU fan row), `curl`, `lsblk`.

## Install

```sh
git clone https://github.com/wrapperNo1/conky-rainmeter-gadgets ~/.config/conky/gadgets-port && cd ~/.config/conky/gadgets-port/gadgets
$EDITOR config.lua                    # location for the weather, optional overrides
python3 make-gadgets.py --origin 0,0  # writes the six *.conf files (position = monitor origin + layout)
# or: python3 make-gadgets.py --origin 0,0 --fill 1920   # stretch the columns across a 1920 px wide monitor
./start.sh
```

Re-run `make-gadgets.py` and `start.sh` after changing the layout. For autostart, call `start.sh` from your session (systemd user unit, KDE autostart, ...).
Don't start Conky from a terminal session that you may close if the terminal kills its child processes; use a service or autostart entry.

## Double-click actions

As in the Windows gadgets (where double-clicking the CPU logo opens Task Manager or Resource Monitor), double-clicking the logo at the top left of a panel opens an app:

| Panel | Default | |
|---|---|---|
| CPU | `plasma-systemmonitor --page-name Processes` | KDE System Monitor, Processes page |
| GPU | `nvidia-settings` | NVIDIA control panel |
| Network | `systemsettings kcm_networkmanagement` | KDE network connections |
| Drives | `dolphin` | file manager |

The defaults are KDE apps; change them under `actions` in `config.lua` (any shell command, `''` disables one). Apps are started with
`systemd-run --user` (fallback `setsid`) so restarting the gadgets does not close them. Clicks need `own_window_input_from_alpha`
(set by the generator, X11/XWayland with a compositor): drawn pixels receive clicks, the transparent corners stay click-through.

Where the apps open: on Wayland the compositor decides, and by default they appear on the monitor you clicked (the gadget one).
On KDE Plasma, `make-gadgets.py --kwin --main X,Y` (X,Y = top-left of your main monitor) adds KWin "Remember position" rules
for the four default apps: they first open on the main monitor, then wherever you last closed them (drag one to another
monitor and it reopens there). Notes: the rules apply to every window of those apps, not only ones opened from a gadget;
existing rules are not overwritten on re-runs; if you change `actions`, adjust the rules in System Settings > Window Rules.
(KWin's "Screen" rule property was not honoured in testing on Plasma 6.8, hence position rules.)

## Limitations: this was tuned for ONE screen

The layout was built for a **1366x768 secondary monitor** showing four columns of 312 px, each 748 px tall. For other screens you will have to adjust things:

- **Geometry**: `COLW`, `COLH`, `X0`, `TOP` and the per-panel `Scale` values at the top of `make-gadgets.py` (window size in pixels = skin units x Scale). The skin width/height in units follow from the window size, so panels adapt, but the vertical row spacing and graph heights are stretched to the window height, so extreme sizes can look off.
- **Position**: `--origin X,Y` is the monitor's top-left corner in your global desktop layout.
- **Full width**: `--fill [WIDTH]` spreads the four columns across a monitor of WIDTH px (default 1366) with a 10 px margin on every side; panel contents widen, fonts and heights stay the same. Without it you get four centred 312 px columns.
- **KDE Plasma on Wayland**: KWin ignores Conky's own window positions. Run `make-gadgets.py --kwin` to write position/size window rules into `~/.config/kwinrulesrc` and reload KWin (needs `kwriteconfig6` and `qdbus6`). Other desktops use Conky's `gap_x`/`gap_y` and were not tested.
- **Fonts and scale** match the author's Windows setup (IBM Plex Sans, Scale 1.72 to 1.95). HiDPI screens need different scales.
- **CPU panel**: core count is auto-detected, but the 16-colour per-core palette repeats and the list was designed for about 20 threads. The icon is a generic Intel logo (no AMD variant).
- **CPU fan**: no max-RPM sensor exists, so (HWiNFO style) the highest RPM ever seen is stored in `~/.cache/conky-gadgets/fanmax` and counts as 100 %. It reads 100 % until the fan has spun faster. The sensor is the first hwmon chip with `fan1_input` (override with `fan_input`).
- **GPU panel**: NVIDIA via `nvidia-smi` only. Linux exposes no fan RPM or core voltage, so the fan rows show percent and the "Power" row replaces core voltage. No AMD/Intel GPU support.
- **Network panel**: first/default-route interface (override with `net_iface`); totals persist in `~/.cache/conky-gadgets/nettotal`. The adapter-name line is clipped like in the original. The "Ping" is to 1.1.1.1 and the external IP comes from api.ipify.org.
- **Drives panel**: shows up to 6 auto-detected disk filesystems (override with `drives`); unmounted disks are not listed; busy % and throughput come from `/proc/diskstats`.
- **Weather panel**: Open-Meteo data only, fixed icon mapping, no forecast view; set `latitude`/`longitude`/`place` in `config.lua` (the defaults are London).
- **Chronometer**: digital clock only; "Logon" uses the age of the `plasmashell` process (change `session_process` for other desktops).
- Not ported: the other Rainmeter gadgets (calendar, battery, analog clocks, ...), the skin's settings menus and mouse interaction.

## Layout of the repo

| File | Purpose |
|---|---|
| `gadgets/render.lua` | All panel drawing (Cairo) and per-panel data collection |
| `gadgets/gadgets.lua` | Data helpers (GPU, temperatures, weather, uptime, ...) |
| `gadgets/config.lua` | Your settings |
| `gadgets/make-gadgets.py` | Generates the Conky `.conf` files (and optional KWin rules) |
| `gadgets/start.sh` | Starts the six panels |
| `gadgets/img/` | Icons from the original skin |

Test render without a screen: run a panel under Xvfb with `RM_PNG=<dir>` set and it also writes `<panel>.png`.

## License

[CC BY-NC-SA 4.0](LICENSE), the same as the original Gadgets suite (it is a derivative work): attribution, **non-commercial** use only, share-alike.
