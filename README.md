# Ubuntu laptop setup

One script that turns a fresh **Ubuntu 26.04** laptop into a finished one: a good-looking terminal, a polished GNOME desktop, your apps, and extras for your laptop brand. Menus let you choose every part.

![CI](../../actions/workflows/ci.yml/badge.svg)

## Quick start

```bash
sudo apt install -y git
git clone https://github.com/ammarabousaad/ubuntu-laptop-setup.git
cd ubuntu-laptop-setup
./setup.sh
```

Use the arrow keys and Space to choose, then Enter. Nothing is installed until you confirm the summary. Want to look first?

```bash
./setup.sh --dry-run --profile default
```

## What you can choose

| Part | What you get |
|---|---|
| `shell` | zsh, Oh My Zsh, Powerlevel10k, suggestions, command colors, smart `cd`, searchable history, modern tools |
| `gnome` | Glass look, system monitor, clipboard history, phone link, window layouts and more |
| `apps` | Ghostty, Gradia, 1Password, Chrome, VS Code, Claude, Docker, Slack, Telegram, NordVPN |
| `node` | Node.js through nvm, with pnpm and Bun |
| `asus` | Keyboard lights, fans and battery limit for ASUS TUF and ROG |
| `acer` | Fans, power modes, lights and 80% battery limit for listed Acer Nitro and Predator models (untested) |
| `legion`, `razer` | Drivers from Ubuntu for these brands (untested) |
| `laptop` | Any brand: firmware updates, battery limit, advice for your model |
| `backup` | Timeshift, Déjà Dup, firewall |
| `media` | VLC, OBS Studio, GIMP, Flameshot |
| `no-crash-dump` | Turns off a service that can slow down startup |
| `hibernate` | Hibernation that protects your Windows drives |
| `face-login` | Log in with an infrared camera, like Windows Hello |
| `fingerprint` | Log in with your fingerprint, if Ubuntu supports the sensor |
| `boot-menu` | Clean dark boot menu that lists Windows too |

`./setup.sh --list` shows which parts fit your computer. Details: [docs/modules.md](docs/modules.md).

## Which laptops work?

The general parts work on any brand. ASUS TUF/ROG has full support. Acer Nitro/Predator has [its own guide](docs/acer.md). Other brands mostly rely on drivers Ubuntu already includes: see [docs/hardware.md](docs/hardware.md).

## Useful commands

```bash
./setup.sh --profile ammar            # start from a saved profile
./setup.sh --only shell,gnome         # just these parts
./setup.sh --check                    # what is already installed?
./setup.sh --undo boot-menu           # reverse one part
```

Running it again is safe: finished steps are skipped, and files it replaces are saved in `~/.local/state/ubuntu-laptop-setup/backup`.

## Your own profile

```bash
cp profiles/default.conf profiles/me.conf
cp profiles/default.ini  profiles/me.ini
./setup.sh --profile me
```

`me.conf` lists parts and apps. `me.ini` holds desktop settings. After a reinstall, one command brings it all back, except logins, keys and Bluetooth pairing. The script lists those at the end.

## Is it safe?

- It runs as your normal user and asks for your password only when needed.
- App sources are added only if their signing key matches the fingerprint written in the script. Terminal plugins, nvm, asusctl and the Acer driver are fixed to exact versions, and fonts are verified.
- Three things follow their publisher's latest version: GNOME extensions, Snap apps, and the Claude Code installer.
- Face login and hibernation always ask first, even with `--yes`.
- Read [docs/face-login.md](docs/face-login.md) and [docs/hibernation.md](docs/hibernation.md) before using those.

## What has been tested

These parts were built on one laptop: an ASUS TUF Gaming A16 (FA608UM) with Ubuntu 26.04.1 and GNOME 50. Automated tests install the terminal and Node parts on a clean Ubuntu 26.04, check that the Acer driver builds, and check the lists of brands, keys and extensions.

**Not tested yet:** the complete script on a freshly installed laptop, other brands' hardware, and fingerprint login. Hibernation has worked on the laptop above, but was only tested once. Reports are welcome.

## More help

[Parts](docs/modules.md) · [Laptop brands](docs/hardware.md) · [Acer](docs/acer.md) · [Face login](docs/face-login.md) · [Fingerprint](docs/fingerprint.md) · [Hibernation](docs/hibernation.md) · [Troubleshooting](docs/troubleshooting.md) · [Add a part](docs/adding-a-module.md)

MIT license. Other projects used here are listed in [THIRD_PARTY.md](THIRD_PARTY.md).
