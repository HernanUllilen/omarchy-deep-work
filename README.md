# Omarchy Deep Work

A Quickshell bar widget and system-wide timed website blocker for Omarchy 4.6+.

## Features

- Countdown in the Omarchy bar.
- Start with `SUPER + SHIFT + H` or click the bar widget.
- 90-minute focus session; no cancel action is exposed during a session.
- Automatic website unblock after 90 minutes.
- Hosts-file blocking for browsers using the system resolver.
- Boot recovery removes a stale block after an unexpected reboot.

## Requirements

- Omarchy 4.6+ with the Quickshell plugin system
- Hyprland, Python 3, systemd, sudo
- `~/.local/bin` in PATH

## Install the bar widget

```sh
omarchy plugin add https://github.com/HernanUllilen/omarchy-deep-work.git --enable
```

The plugin runs inside the Omarchy shell as your user. Review the QML before installing; shell plugins are not sandboxed.

## Install the system helper and shortcut

Clone this repository, inspect the scripts, then run:

```sh
./install/install.sh
```

This step asks for administrator authentication. It installs a root-owned helper, a narrowly scoped sudoers rule, a boot-recovery service, the domain list, and the Hyprland shortcut. The root helper accepts only fixed commands; it does not accept arbitrary shell input.

Reload Hyprland after installation. Start with `SUPER + SHIFT + H`; click the bar widget to start as well.

## Website blocking limitations

The helper edits only the marked section in `/etc/hosts`. Blocking is system-wide for browsers using the system resolver. DNS-over-HTTPS / Secure DNS can bypass hosts-file blocking; disable it in Brave and LibreWolf if you want this block to apply there. Hosts-file blocking is not tamper-proof against an administrator.

Edit `config/blocked-sites.txt` before installing to customize domains. Re-run the installer to deploy changes.

## Uninstall

```sh
./install/uninstall.sh
omarchy plugin remove io.github.hernanullilen.deep-work
```

After uninstalling, remove the source line for `deep-work.conf` from `~/.config/hypr/hyprland.conf` if it remains.

## License

MIT