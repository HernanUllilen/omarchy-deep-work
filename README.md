# Omarchy Deep Work

A Quickshell bar widget and system-wide timed website blocker for Omarchy 4.6+.

## Features

- Bar countdown visible in the Omarchy shell.
- Start with `SUPER + SHIFT + H`.
- 90-minute focus session.
- Automatic website unblock when the timer expires.
- Hosts-file blocking shared by Brave, LibreWolf, and other browsers using the system resolver.
- The shortcut does not cancel an active focus session.

## Requirements

- Omarchy 4.6+ / Quickshell shell plugins
- Hyprland
- Python 3
- systemd
- sudo and a working systemd user session
- `~/.local/bin` in PATH

## Install the bar widget

```sh
omarchy plugin add https://github.com/HernanUllilen/omarchy-deep-work.git --enable
```

## Install the system helper and shortcut

Clone the repository, then run:

```sh
./install/install.sh
```

The installer asks for administrator authentication to install a narrowly scoped root helper and sudoers rule. Review the scripts before running them.

Reload Hyprland after installation. Start a session with `SUPER + SHIFT + H`, or click the bar widget.

## Website blocking limitations

The helper adds entries to `/etc/hosts`, so blocking applies across browsers using the system resolver. Browsers configured to use DNS-over-HTTPS / Secure DNS may bypass hosts-file blocking; disable that feature in each browser for reliable blocking. This is not a tamper-proof kiosk mode: an administrator can always remove the block.

Edit `config/blocked-sites.txt` before running the installer to customize the domains. Re-run the installer to deploy changes.

## Uninstall

```sh
./install/uninstall.sh
omarchy plugin remove io.github.hernanullilen.deep-work
```

## Security

The shell plugin runs with your user permissions. The installer separately installs a root-owned helper with only fixed `start`, `status`, and timer-invoked `unblock` operations. Do not install software you have not reviewed.

## License

MIT