---
description: Health check of the installed CodeXen (version, files, config, plugin)
---

Run `bash ~/.config/opencode/scripts/doctor.sh` and report the result:
- One line per ❌ problem and ⚠️ warning, each with its suggested fix (the `→` line)
- If everything is ✅, say so in one line with the installed version
- Do not fix anything yourself: doctor is read-only. If a fix is needed, tell the user which command to run (usually `bash update_script.sh` from the CodeXen repo)

If the script is missing, CodeXen was installed before v0.11: tell the user to run `bash update_script.sh` from the repo once.

$ARGUMENTS
