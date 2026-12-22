# Fingerprint login

Ubuntu supports many fingerprint sensors, but not all. Check yours without changing anything:

```bash
lib/fingerprint.py
```

| Answer | Meaning |
|---|---|
| `supported` | On Ubuntu's list, so it should work |
| `unsupported` | Ubuntu knows it, but has no driver |
| `unknown` | Not on the list, probably won't work |
| no output | No USB fingerprint sensor found. Check that it is switched on in the BIOS |

## Set it up

1. Install what it needs:
   ```bash
   ./setup.sh --only fingerprint
   ```
2. Open **Settings > System > Users > Fingerprint Login** and save a finger. It now works on the login and lock screens.
3. Optional: use it for `sudo` and admin windows too.
   ```bash
   ./setup.sh --enable-fingerprint
   ```

Your password always keeps working. After step 3, Ubuntu may wait up to 10 seconds for a finger before it asks for the password.

After a restart, apps like Chrome may ask for your password once if you logged in by fingerprint.

## Problems

**The Fingerprint option is missing in Settings.** Ubuntu did not find a sensor it supports.

**It worked in Windows but not here.** Some sensors keep Windows' fingerprints and refuse new ones. Deleting the saved fingerprints in Windows, or resetting the fingerprint data in the BIOS, can help. Windows Hello must then be set up again.

**Your sensor is unsupported.** Community drivers exist for some, for example in [linux-fingerprint-drivers](https://github.com/jedbillyb/linux-fingerprint-drivers). They handle your login, so this project does not install them. Use one only if you trust its author.

**Go back:** `./setup.sh --undo fingerprint`

## Lenovo Legion

Legion models use different sensors, so check yours with the command at the top. One reported sensor, `04f3:0c4b` in the Legion S7 15ACH6, is on Ubuntu's list, but some owners needed a different driver.
