# Add a part

Create `modules/NAME.sh` and add `NAME` to `ORDER` in `setup.sh`.

```bash
# shellcheck shell=bash disable=SC2034
MOD_DESC="One line for the menu"
MOD_CONFIRM="Optional. A risk to confirm; --yes then skips this part."

supported()      { true; }                 # does it fit this computer?
check()          { pkg_installed hello; }  # already done?
module_install() { apt_install hello; }
module_undo()    { root apt-get remove -y hello; }
```

Rules:
- Change things only through the helpers in `lib/common.sh`: `run`, `root`, `apt_install`, `put_user`, `put_root`. They handle dry runs and backups.
- It must be safe to run twice.
- Pin downloads to a commit, checksum or key fingerprint.
- Offer hardware tools only if you tested them, or mark them UNTESTED.

Before opening a pull request:

```bash
tests/lint.sh && tests/detect.sh && tests/privacy.sh && tests/smoke.sh
```
