# Hibernation

Tested once, successfully, on an ASUS TUF Gaming A16 with NVIDIA RTX 5060 graphics and Ubuntu 26.04.1. Results depend on your laptop and graphics driver, so test it several times before trusting it with real work.

You need:
- a swap **partition** of at least 60% of your memory (swap files are not supported here)
- Secure Boot switched off, because Linux blocks hibernation with it

```bash
./setup.sh --only hibernate
```

Restart, open something unimportant, and run `systemctl hibernate`. Turn the laptop on again and choose Ubuntu.

**Windows on the same laptop?** Starting Windows while Ubuntu is hibernated with a Windows drive open can damage that drive. The script therefore disconnects Windows drives first, and cancels hibernation if one is in use. Also turn off Fast Startup in Windows.

**Security:** everything in memory, possibly including passwords, is written to the swap partition. Without disk encryption, someone who takes the laptop could read it.

**Black screen after waking?** Wait a minute, then hold the power button and start normally. Reverse everything with `./setup.sh --undo hibernate`.
