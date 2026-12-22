# Parts

Every part can be installed with `./setup.sh --only NAME` and reversed with `./setup.sh --undo NAME`. Undo never deletes your own files, and leaves ordinary apps installed.

## shell
Press **→** to accept a grey suggestion, **Tab** for the searchable menu and **Ctrl+R** for history. `z name` jumps to a folder you visited before.

- Change the look with `p10k configure`.
- Put your own additions in `~/.zshrc.local`. The script never touches that file.
- `ls` and `cat` use modern versions. Type `\ls` or `\cat` for the originals.

## gnome
| Shortcut | Action |
|---|---|
| Super+V | Clipboard history |
| Super+Ctrl+Shift+V | Pause clipboard history, for example before copying a password |
| Super+Shift+V or Super+M | Notifications |
| Super+Shift+S | Screenshot and draw (needs Gradia) |

Log out and back in after installing. The public IP lookup in Vitals and link previews in the clipboard are switched off for privacy.

## apps
Sign in to each app yourself. Docker needs `sudo`; adding yourself to the `docker` group is convenient but gives your account full admin access. Gradia's upload button sends images to an online service, so copy and paste work screenshots instead.

## node
The newest installed version is the default. Use another with `nvm use 24`.

## asus
Builds [asusctl](https://github.com/OpenGamingCollective/asusctl) from source, which takes several minutes. Open **ROG Control Center** for lights and fans. Ubuntu's own menu stays in charge of power modes. On models that need it, the keyboard light is also woken after sleep.

## laptop
Set `BATTERY_LIMIT="80"` in your profile to stop charging at 80%. Some models accept only certain values.

## backup
The firewall blocks incoming connections, but allows GSConnect if you use it and SSH if it is running. Ports published by Docker bypass it.

## no-crash-dump
Ubuntu can save data for investigating system crashes. This turns that off, which saves memory and can shorten startup. Leave it on if you are chasing system crashes.

## boot-menu
Shows Ubuntu and Windows for 4 seconds. If another theme is already set, nothing is changed.
