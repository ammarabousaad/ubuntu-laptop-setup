# Face login

Uses [Howdy](https://github.com/boltgolt/howdy) and needs an **infrared camera**. Normal webcams are refused, because a photo would fool them easily.

**Know the risk first.** Howdy's developers say it is not as secure as a password, and a good printed photo might fool it. Your face will also work for `sudo`, which gives full admin access. Your password always keeps working.

1. Install it. It stays switched off:
   ```bash
   ./setup.sh --only face-login
   ```
2. Save and test your face:
   ```bash
   sudo howdy add
   sudo howdy test
   ```
3. Open a second terminal, run `sudo -s` in it, and leave it open. This is your way back.
4. Switch it on:
   ```bash
   ./setup.sh --enable-face
   ```
5. In a new terminal, run `sudo -k; sudo whoami`. Then cover the camera, run it again, and check that your password works.

**If login breaks**, run `pam-auth-update --disable howdy` in the terminal from step 3.

The script also asks about system password windows, such as unlocking 1Password. Ubuntu blocks the camera there. Allowing it applies to **every** such window, including app installs.

After a restart, apps like Chrome may still ask for your password once if you logged in by face.
