# Laptop brands

The script reads your brand and model, and offers only what fits. It installs a brand tool automatically only when it comes from Ubuntu, was tested by us, or supports your exact model. Untested ones are marked and always ask first. Fan and power tools written for one model can cause problems on another, so the rest are links.

| Brand | What the script does | Optional extras, at your own risk |
|---|---|---|
| ASUS TUF / ROG | `asus` part: lights, fans, battery limit | |
| ASUS (others) | Ubuntu's drivers, battery limit | |
| Lenovo Legion | `legion` part: fan driver from Ubuntu. **Untested** | [LenovoLegionLinux](https://github.com/johnfanv2/LenovoLegionLinux), [Legion Linux Toolkit](https://github.com/bolekjar/lenovo-legion-linux-toolkit) |
| Lenovo Legion Go | Ubuntu's drivers | [Legion Go tips](https://github.com/aarron-lee/legion-go-tricks) |
| ThinkPad | Ubuntu's drivers, battery limit | `thinkfan` from Ubuntu |
| IdeaPad and other Lenovo | Ubuntu's drivers | |
| MSI | Ubuntu includes `msi-ec` | [MControlCenter](https://github.com/dmitry-s93/MControlCenter) |
| Dell / Alienware | Ubuntu's drivers, firmware updates | |
| HP / Omen | Ubuntu's drivers | [hp-omen-linux-module](https://github.com/pelrun/hp-omen-linux-module) (last updated in 2023) |
| Acer Nitro / Predator | `acer` part for listed models: fans, lights, 80% battery limit. **Untested**, see [acer.md](acer.md) | |
| Acer (others) | Ubuntu's drivers | |
| Razer | `razer` part: OpenRazer from Ubuntu. **Untested** | |
| Framework | Ubuntu's drivers, firmware updates | [framework-system](https://github.com/FrameworkComputer/framework-system) |
| System76 | Ubuntu's drivers | [system76-power](https://github.com/pop-os/system76-power) |
| Tuxedo | Ubuntu's drivers | [Tuxedo Control Center](https://github.com/tuxedocomputers/tuxedo-control-center) |
| Samsung, LG, others | Ubuntu's drivers | |

[OpenRGB](https://openrgb.org) can control lights on many other devices.

**Battery limit** appears only if your laptop offers it to Linux. If not, look for it in the BIOS.

**Fingerprint sensor?** See [fingerprint.md](fingerprint.md).

**NVIDIA graphics:** the script tells you if the driver is missing. Install it with `sudo ubuntu-drivers install`.

**ASUS keyboard stays dark after a full shutdown?** Some A16 owners report this. Starting Windows once and restarting into Ubuntu has helped them.

Did it work on your laptop, or not? Please open an issue with the output of `./setup.sh --list`.
