# Troubleshooting

**Boxes or question marks in the terminal.** Close every terminal window and open it again. In terminals other than Ghostty, choose the font **MesloLGS NF**.

**Extensions are missing.** Log out and back in. If one has no version for your GNOME yet, the script says so and skips it.

**A part failed.** The others still ran. Read the message, fix it, and run the same command again. For ASUS, see `~/.local/state/ubuntu-laptop-setup/asusctl-build.log`.

**ASUS keyboard light went dark.** Run `./setup.sh --only asus` again. See [hardware.md](hardware.md).

**"Signing key changed".** The company replaced its key, or something is wrong with the download. Don't work around it. Check the company's website and open an issue.

**The desktop looks wrong.** Run `./setup.sh --undo gnome`. This restores all desktop settings from before the first run, including ones you changed later.

**Hibernate does nothing.** A Windows drive is probably in use. Close files and terminals that use it.

**Windows is missing from the boot menu.** Start it once from your laptop's firmware boot menu, then run `sudo update-grub`.
