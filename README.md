# Omarchy Deep Work

A Quickshell bar widget and system-wide timed website blocker for Omarchy 4.6+.

## Features

- Click the bar widget to open a control panel.
- Start and stop focus sessions from the panel or with `SUPER + SHIFT + H`.
- Configure focus (1-240 minutes) and rest (1-60 minutes) durations.
- Automatically alternate focus and rest; automatic cycles can be disabled.
- Manage the blocked-domain list with individual switches, add, and remove actions.
- Countdown and current phase in the Omarchy bar.
- Automatic website unblock during breaks and when a session ends.
- Boot recovery removes stale blocks after an unexpected reboot.
- Hosts-file blocking for browsers that use the system resolver.

## Requirements

- Omarchy 4.6+ with the Quickshell plugin system
- Hyprland, Python 3, systemd, sudo
- `~/.local/bin` in PATH

## Install the bar widget

```sh
omarchy plugin add https://github.com/HernanUllilen/omarchy-deep-work.git --enable
```

The plugin runs inside the Omarchy shell as your user. Review the QML before installing; shell plugins are not sandboxed.

## Install/update the system helper and shortcut

Clone this repository, inspect the scripts, then run:

```sh
./install/install.sh
```

This installs a root-owned helper, a narrowly scoped sudoers rule, a boot-recovery service, and the Hyprland shortcut. The root helper accepts only fixed commands; it does not accept arbitrary shell input.

Reload Hyprland after installation. The shortcut `SUPER + SHIFT + H` starts a session. Click the bar widget to open the full control panel.

## Website blocking limitations

The helper edits only the marked section in `/etc/hosts`. Blocking is system-wide for browsers using the system resolver. DNS-over-HTTPS / Secure DNS can bypass hosts-file blocking; disable it in Brave and LibreWolf if you want this block to apply there. Hosts-file blocking is not tamper-proof against an administrator.

The panel stores personal settings in `~/.config/omarchy-deep-work/config.json`. Domains enabled in the panel are blocked during focus and automatically unblocked during rest. Changes are saved for future sessions.

## Uninstall

```sh
./install/uninstall.sh
omarchy plugin remove io.github.hernanullilen.deep-work
```

After uninstalling, remove the source line for `deep-work.conf` from `~/.config/hypr/hyprland.conf` if it remains.

## License

MIT
