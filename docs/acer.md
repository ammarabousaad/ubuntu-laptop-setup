# Acer Nitro and Predator

**Not tested on a real Acer yet.** We checked that the driver builds on Ubuntu 26.04, and nothing more. Please report how it goes.

Ubuntu's own driver already handles the basic keys, and on some models power modes and fan speeds. The `acer` part replaces it with [Linuwu-Sense](https://github.com/0x7375646F/Linuwu-Sense), an unofficial driver that adds:
- fan speed and power modes
- keyboard lights on four-zone keyboards
- a battery limit of 80%
- the **Penguin Sense** app to control them

## Is your model listed?

```bash
cat /sys/class/dmi/id/product_name
./setup.sh --list
```

If `acer` says "not for this computer", your model is not in the driver. The script then leaves Ubuntu's driver alone.

- **Nitro:** AN16-41, AN16-42, AN16-43, AN17-51, AN515-44, AN515-45, AN515-54, AN515-55, AN515-57, AN515-58, AN517-41, AN517-54, ANV15-41, ANV15-51, ANV15-52, ANV16-41, ANV16-71, ANV16S-41
- **Predator:** PH16-72, PH18-71, PH18-73, PH315-52, PH315-53, PH315-54, PHN14-51, PHN16-71, PHN16-72, PHN16-73, PHN16S-71, PTX17-71

Being listed does not mean everything works. Open reports mention power modes failing on some AN515-55 laptops, and keyboard lights not working on some AN515-57.

## Install

Secure Boot must be off.

```bash
./setup.sh --only acer
```

The script builds the driver first. If that fails, nothing changes. If the new driver does not start, Ubuntu's own driver is put back.

Log out and back in, then open **Penguin Sense**. Check temperatures the first time you play a game, and leave the fans on automatic unless you are watching them.

## After a kernel update

The driver is rebuilt automatically. If the lights or fan controls stop working, the rebuild may have failed. Go back to Ubuntu's driver:

```bash
./setup.sh --undo acer
```
