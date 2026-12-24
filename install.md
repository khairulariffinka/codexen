# Install CodeXen

> **When user loads this file:** User wants to install/copy CodeXen files to their system.

```
"load install.md"
```

That's it!

---

## Options

| Option | Description |
|--------|-------------|
| (default) | Install with backup |
| `--dry-run` | Preview only, no changes |

---

## Changelog

### v0.11.0 (Current)
- FIX: uninstall no longer deletes your own agents/skills/commands — new `uninstall.sh` removes only CodeXen files (unmodified ones; customised ones kept unless `--remove-custom`), cleans CodeXen settings out of `opencode.json`, keeps global-memory unless `--remove-memory`, backs up first
- ADD: `/doctor` command + `scripts/doctor.sh` health check (OpenCode version, files, config, plugin, backups)
- ADD: install/update record the installed version + file list (`.codexen-version`, `.codexen-manifest`); update shows `old → new` version
- ADD: `validate.sh --installed` also checks agent permissions vs your `opencode.json`

### v0.10.1
- FIX: opencode.json merge now updates old CodeXen defaults you never changed (e.g. planner/security permissions) and removes retired keys (`instructions`); your own values still win

### v0.10.0
- ADD: OpenCode v2 support (v1 >= 1.18.29 and v2); context monitor works on both
- ADD: `/goal` slash command (13 commands)
- FIX: subagents hand off via `## Handoff` (OpenCode subagents cannot call subagents)
- FIX: agent permissions consistent between `.md` and `opencode.json`
- CHANGE: plugin dir `plugin/` → `plugins/`; old CodeXen copies removed on install/update
- CHANGE: `instructions` removed from `opencode.json` (AGENTS.md is the entry point)

### v0.9.1
- FIX: Context Monitor plugin now actually counts tokens (read wrong event field; always showed 0)
- FIX: Context % uses latest message size + real model limit (was cumulative sum vs fixed 128K)
- FIX: `/context` command frontmatter
- FIX: install/update now copy the 11 slash commands (`core/commands/`)
- FIX: Enter on opencode.json/package.json conflict = Merge; no input = keep yours (script no longer aborts)
- FIX: Merge works without jq (falls back to node or python3); invalid JSON/JSONC is never overwritten
- FIX: `--dry-run` writes nothing; update never overwrites global-memory; update makes a backup
- ADD: `tests/test-install.sh` and `tests/test-context-monitor.mts` (run in CI)

### v0.9.0
- ADD: Context Monitor Plugin (`core/.opencode/plugin/context-monitor.ts`)
- ADD: `/context` slash command (`core/.opencode/command/context.md`)
- ADD: Checkpoint Writer agent (`core/agents/checkpoint-writer.md`)
- ADD: `@memory read-budgeted` for token-budgeted file reading
- ADD: `@memory auto-dream-check` and `@memory auto-distill-check`
- ADD: Plugin install/update with conflict resolution
- CHANGE: 25 agents (added checkpoint-writer)
- CHANGE: Generic opencode.json for all users

### v0.8.0
- ADD: Token optimization (compress mode with user preferences, compress-file, terse subagent output)
- ADD: Model-picker (task-based model selection)
- CHANGE: Removed default model setting

### v0.7.0
- ADD: 11 custom slash commands (`/audit`, `/test`, `/lint`, `/review`, `/plan`, `/brs`, `/srs`, `/sds`, `/commit`, `/refactor`, `/docker`)
- ADD: Model optimization (`model` + `small_model` for cost savings)
- ADD: LSP integration (`lsp: true` for code intelligence)
- ADD: Auto-formatters (`formatter: true` for Prettier, Ruff, etc.)
- ADD: Auto-compaction (`compaction: auto + prune` to prevent context overflow)
- ADD: Instructions config (multi-file instruction loading)
- ADD: Fine-grained permissions per agent role (coders=edit, auditors=read-only, etc.)
- ADD: `copy_core_commands` in install config
- CHANGE: All 24 agents have explicit permission configs in opencode.json

### v0.6.0
- REFACTOR: All 17 SKILL.md files standardized with OpenCode-compatible frontmatter (license, compatibility, metadata)
- REFACTOR: Memory, init-project, greeting skills converted from bash scripts to instructional prompts
- REFACTOR: All 24 agent .md files standardized with consistent permission format
- REFACTOR: Removed `name:` field from agent frontmatter (OpenCode uses filename as agent name)
- ADD: All skills now have `license`, `compatibility`, and `metadata` frontmatter fields
- ADD: opencode.json now registers all 24 subagents with mode and hidden flags
- ADD: opencode.json now has `permission:task` for codexen primary agent
- ADD: validate.sh enhanced with SKILL.md name validation, description length check, closing frontmatter check
- ADD: validate.sh removed `name:` requirement for agents (OpenCode uses filename)
- FIX: codexen.md session auto-save replaced bash script with instructional steps
- FIX: diary-YYYY-MM.md template placeholder format
- FIX: Removed `trigger:` non-standard field from init-project SKILL.md

### v0.5.0
- ADD: First-time setup prompts for agent name
- ADD: User can choose custom name (default: codexen)
- ADD: Agent set as mode: primary automatically
- ADD: `--dry-run` option for preview
- ADD: Automatic backup before install
- ADD: Conflict resolution for agents/skills
- ADD: Merge option for opencode.json
- ADD: Subagent routing table mapping task types to all 24 agents
- ADD: Cross-agent handoffs (@test-coder, @auditor, @decision-log, @doc-scout) to coder agents
- ADD: Mandatory audit gate in git-manager.md before commit
- ADD: Search/query and supersession logic to decision-log
- ADD: FR/NFR templates, ERD/API contract templates to srs/sds skills
- ADD: Parallel grouping and estimation criteria to planner skill
- FIX: Expanded incomplete agents (research, refactor-expert, backend-coder, auditor, brs-manager)
- FIX: Overclaim terminology in memory agent (semantic search → keyword search, etc.)
- FIX: planner.md edit:deny → edit:allow (content producer consistency)
- FIX: Restricted unnecessary bash:allow → bash:deny (api-designer, brs-manager, docs-manager)
- FIX: .gitignore scope (/memory/, /docs/ instead of memory/, docs/)
- FIX: Memory skill paths, sed pattern, RAM population flow
- ADD: Self-healing orchestration (8 error recovery scenarios)
- ADD: Feedback loop with lessons learned system (lessons.md)
- ADD: CI/CD validation script (scripts/validate.sh, 12 checks)
- ADD: Formal changelog workflow for BRS/SRS/SDS spec chain
- ADD: Parallel execution validation (dependency, file conflict, circular dep)
- ADD: Token budgeting system with auto-triggers and sliding window
- ADD: Guardrails (ask before modify, circuit breaker, rate limit, scope)
- ADD: Git guardrails (secret scan, large file warning, message validation)
- ADD: `--installed` flag for validate.sh
- ADD: Open source files (CONTRIBUTING.md, SECURITY.md, CODE_OF_CONDUCT.md)
- ADD: GitHub issue/PR templates
- ADD: Agent generator script (scripts/generate-agent.sh)
- ADD: Production test suite (tests/test-self-healing.sh, 18 scenarios)
- ADD: GitHub Actions CI pipeline (.github/workflows/validate.yml)
- ADD: SemVer policy (VERSIONING.md)

### v0.4.4
- ADD: `--dry-run` option for preview
- ADD: Automatic backup before install
- ADD: Changelog display
- ADD: Conflict resolution for agents/skills
- ADD: Merge option for opencode.json

### v0.4.0
- Initial release

---

## Context

When this file is loaded, AI must know:
- User wants to install/copy files to ~/.config/opencode/
- NOT just reading the file
- AI must execute install steps
- IMPORTANT: Skip copying opencode.json if already exists and user has custom settings
- IMPORTANT: Copy only missing global-memory files (never overwrite user data)

## AI Execution

When executing install, follow these steps:

### Step 1: Check for dry-run mode

If the user said `--dry-run`, only preview what will change without making any changes.

### Step 2: Create backup

If not dry-run, create a backup:
- Backup `~/.config/opencode/` to `~/.config/opencode.backup-YYYY-MM-DD-HHMM/`
- Only if `~/.config/opencode/` already exists

### Step 3: Create directories

Ensure these directories exist:
- `~/.config/opencode/agents/`
- `~/.config/opencode/skills/`
- `~/.config/opencode/commands/`
- `~/.config/opencode/global-memory/`
- `~/.config/opencode/global-memory/work-diary/`
- `~/.config/opencode/global-memory/work-diary/archive/`
- `~/.config/opencode/scripts/`

### Step 4: Install agents

Copy `core/agents/*.md` to `~/.config/opencode/agents/`.

For each agent file:
- If the file does not exist at destination: copy it (new install)
- If the file exists and differs: ask user whether to keep theirs, overwrite with CodeXen version, or show diff
- If the file exists and is identical: skip (unchanged)

Note: OpenCode uses the filename as the agent name. The `codexen.md` file becomes the `codexen` agent. No `sed` modifications are needed since the filename determines the agent name.

### Step 5: Install skills

Copy `core/skills/*/SKILL.md` to `~/.config/opencode/skills/*/SKILL.md` (preserving directory structure).

For each skill:
- Create the skill directory if it does not exist
- If the file does not exist at destination: copy it (new install)
- If the file exists and differs: ask user whether to keep theirs, overwrite, or show diff
- If the file exists and is identical: skip (unchanged)

### Step 5b: Install commands

Copy `core/commands/*.md` to `~/.config/opencode/commands/`.

For each command file:
- If the file does not exist at destination: copy it (new install)
- If the file exists and differs: ask user whether to keep theirs, overwrite, or show diff
- If the file exists and is identical: skip (unchanged)

### Step 5c: Install plugins (.opencode)

Copy plugins from `core/.opencode/` to `~/.config/opencode/`. The plugin is one file that works on OpenCode v1 (>= 1.18.29) and v2.

**Files to copy:**
- `core/.opencode/plugins/*.ts` → `~/.config/opencode/plugins/` (plural — the official dir name)
- `core/.opencode/package.json` → `~/.config/opencode/package.json` (v1 only needs it; v2 plugin has no runtime deps)

**Legacy cleanup (upgrades from v0.9.x):** OpenCode loads both `plugin/` and `plugins/`, so the old copies would load twice. Remove these **only if they contain `check_context`** (i.e. they are CodeXen files):
- `~/.config/opencode/plugin/context-monitor.ts`
- `~/.config/opencode/command/context.md` (`/context` now lives in `commands/`)

**Conflict resolution (same as agents/skills):**
- If the file does not exist at destination: copy it (new install)
- If the file exists and differs: ask user whether to keep theirs, overwrite, or show diff
- If the file exists and is identical: skip (unchanged)

**Special handling for package.json:**
- If user has custom `~/.config/opencode/package.json`, ask before overwriting
- Option to merge: `jq -s '.[0] * .[1]' codexen_pkg user_pkg` (user wins on conflict)

### Step 6: Install opencode.json

Handle the opencode.json config carefully:
- If the file does not exist: copy `core/opencode.json` to `~/.config/opencode/opencode.json`
- If the file exists and is different:
  - Ask user: Merge (RECOMMENDED), Keep theirs, or Overwrite
  - **Merge** = keep user's existing keys + add new keys from CodeXen
  - If merging:
    - **With jq:** `jq -s '.[0] * .[1]' codexen_config user_config > merged.json && mv merged.json user_config` (user wins on conflict)
    - **Without jq (manual merge):** Read both files, keep user's custom keys (model, provider, small_model), add missing keys from CodeXen config (new agents, updated descriptions)
  - Manual merge steps:
    1. Read `~/.config/opencode/opencode.json` (user config)
    2. Read `core/opencode.json` (CodeXen config)
    3. Keep all user keys unchanged (model, provider, small_model, permission, etc.)
    4. Add any missing top-level keys from CodeXen config
    5. For `agent` section: add new agents from CodeXen, keep existing user agents unchanged
    6. Write merged result back to `~/.config/opencode/opencode.json`

### Step 7: Install global-memory templates

Copy missing files from `templates/global-memory/` to `~/.config/opencode/global-memory/`. For each file, check if it already exists at the destination — only copy if missing.

Files to check:
- `templates/global-memory/user-profile.md` → `~/.config/opencode/global-memory/user-profile.md`
- `templates/global-memory/current-session.md` → `~/.config/opencode/global-memory/current-session.md`
- `templates/global-memory/user-preferences.md` → `~/.config/opencode/global-memory/user-preferences.md`
- `templates/global-memory/work-diary/diary-YYYY-MM.md` → `~/.config/opencode/global-memory/work-diary/diary-YYYY-MM.md`

Never overwrite existing user data.

### Step 8: Install validation script

Copy `scripts/validate.sh` to `~/.config/opencode/scripts/validate.sh`.

### Step 9: Confirm

After completing all steps, show a summary:

```
Install complete!

Agents: 25 files → ~/.config/opencode/agents/
Skills: 19 directories → ~/.config/opencode/skills/
Commands: 11 files → ~/.config/opencode/commands/
Config: opencode.json → ~/.config/opencode/opencode.json
Memory: templates → ~/.config/opencode/global-memory/
Script: validate.sh → ~/.config/opencode/scripts/validate.sh

Next steps:
1. Restart OpenCode
2. Press TAB until you see codexen
3. Say: hello!
4. Try: /audit or /test
```

---

## What It Does

| Action | Location |
|--------|---------|
| Copies 25 agents (with conflict resolution) | `~/.config/opencode/agents/` |
| Copies 19 skills (with conflict resolution) | `~/.config/opencode/skills/` |
| Copies 14 commands (with conflict resolution) | `~/.config/opencode/commands/` |
| Copies opencode.json (with merge option) | `~/.config/opencode/opencode.json` |
| Creates memory templates (missing files only) | `~/.config/opencode/global-memory/` |
| Copies validation + doctor scripts | `~/.config/opencode/scripts/` |
| Records installed version + file list | `~/.config/opencode/.codexen-version`, `.codexen-manifest` |
| **Preserves user's custom agents/skills** | Unchanged |

---

## Quick Start

```bash
git clone https://github.com/khairulariffinka/codexen.git
cd codexen
opencode
```

Then in OpenCode:

```
"load install.md"
```

---

## After Install

1. Restart OpenCode
2. Press `TAB` until you see `codexen`
3. Say: `hello!`

---

## Troubleshooting

If something goes wrong, manually run:

```bash
mkdir -p ~/.config/opencode/agents ~/.config/opencode/skills ~/.config/opencode/commands ~/.config/opencode/global-memory ~/.config/opencode/scripts

# Copy agents
for f in core/agents/*.md; do
  cp "$f" ~/.config/opencode/agents/
done

# Copy skills
for f in core/skills/*/SKILL.md; do
  skill_dir=$(basename "$(dirname "$f")")
  mkdir -p ~/.config/opencode/skills/"$skill_dir"
  cp "$f" ~/.config/opencode/skills/"$skill_dir"/
done

# Copy commands
for f in core/commands/*.md; do
  cp "$f" ~/.config/opencode/commands/
done

# Copy config (overwrite with caution)
cp core/opencode.json ~/.config/opencode/opencode.json

# Copy missing global-memory templates
for f in templates/global-memory/*; do
  fname=$(basename "$f")
  dest=~/.config/opencode/global-memory/"$fname"
  if [ -f "$f" ] && [ ! -f "$dest" ]; then
    cp "$f" "$dest" && echo "Added: $fname"
  fi
done
[ ! -f ~/.config/opencode/global-memory/work-diary/diary-YYYY-MM.md ] && mkdir -p ~/.config/opencode/global-memory/work-diary && cp templates/global-memory/work-diary/diary-YYYY-MM.md ~/.config/opencode/global-memory/work-diary/ && echo "Added: work-diary/diary-YYYY-MM.md"

# Copy validation script
cp scripts/validate.sh ~/.config/opencode/scripts/
```

## Development

To push changes, use a separate branch and create a PR. ALWAYS ask before pushing to main:

```bash
git checkout -b feature/your-feature
git add -A
git commit -m "your message"
git push -u origin feature/your-feature
```

Then create a Pull Request on GitHub.