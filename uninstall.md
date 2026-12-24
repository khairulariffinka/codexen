# Uninstall CodeXen

> **When user loads this file:** User wants to uninstall CodeXen from their system.

---

## Context

When this file is loaded, AI must know:
- User wants to uninstall/remove CodeXen
- NOT just reading the file
- AI must execute the uninstall steps below, using the tested script (`uninstall.sh`) — do **not** run `rm -rf` on OpenCode folders yourself

## What gets removed

`uninstall.sh` removes **only what CodeXen installed**. Your own agents, skills, commands and plugins in `~/.config/opencode` stay.

| Item | What happens |
|------|--------------|
| CodeXen agents, skills, commands, plugin, scripts (unmodified) | Removed |
| CodeXen files you customised | Kept — unless you choose to remove them |
| Your own agents / skills / commands / plugins | **Always kept** |
| `opencode.json` | CodeXen agent entries and CodeXen default settings removed; your settings (model, provider, theme, your agents…) kept. Deleted only if nothing of yours is left |
| `package.json` (plugin dependencies) | Removed only if it is CodeXen's unmodified file and no other plugin needs it |
| Global memory (profile, work diary, lessons) | Kept — unless you choose to delete it |

A full backup of `~/.config/opencode` is made first (`~/.config/opencode.backup-<date>`).

## AI Execution

1. **Preview** (writes nothing) and show the user the result:

   ```bash
   cd /path/to/codexen      # the cloned repo — if it is gone: git clone https://github.com/khairulariffinka/codexen.git
   bash uninstall.sh --dry-run
   ```

2. **Ask the user** (one message):
   - Proceed with uninstall? (`confirm` / `cancel`)
   - If the preview listed customised CodeXen files: remove those too? (default: keep)
   - Delete global memory (profile, work diary, lessons)? (default: keep)

3. **Run** with the answers as flags (the script never asks again when run this way):

   ```bash
   bash uninstall.sh --yes [--remove-custom] [--remove-memory]
   ```

4. Tell the user to restart OpenCode and give them the backup folder path from the output.

## Options

| Option | Meaning |
|--------|---------|
| `--dry-run` | Show what would be removed, change nothing |
| `--yes` | Skip the "Proceed?" question (after confirming in chat) |
| `--remove-custom` | Also remove CodeXen files you customised |
| `--remove-memory` | Also delete `global-memory/` |

Run in a terminal without flags, the script asks each question itself (Enter or no input = the safe answer: keep).

## Verify Uninstallation

Restart OpenCode and type:

```
codexen
```

If you get "Agent not found", uninstall was successful. If you kept a customised `codexen.md`, the agent is still there by design.

---

## Notes

- Nothing is lost for good: everything is in the backup folder.
- **After uninstall, run the setup again (`load install.md`) to use CodeXen.**
- Tested by `tests/test-install.sh` (your files kept, customised files, older releases, JSONC config, dry-run).
