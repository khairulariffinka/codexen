#!/bin/bash
set -euo pipefail

# Uninstall script for CodeXen v0.11.0
# Usage: bash uninstall.sh [--dry-run] [--yes] [--remove-custom] [--remove-memory]
#
# Removes ONLY what CodeXen installed. Your own agents, skills, commands and
# plugins in ~/.config/opencode stay where they are.
#
#   unmodified CodeXen file (current or any earlier release) : removed
#   CodeXen file you customised                               : kept, unless --remove-custom
#                                                               (or you answer y when asked)
#   opencode.json : CodeXen agent entries removed (only for agents whose .md is gone);
#                   settings still equal to a CodeXen default removed; your settings kept;
#                   file deleted if nothing of yours is left
#   package.json  : removed only if it is CodeXen's unmodified file and no plugins remain
#   global-memory : kept, unless --remove-memory (or you answer y when asked)
#
#   --yes      : skip the "Proceed?" question (for running it after confirming in chat)
#   --dry-run  : show what would be removed, change nothing
#
# A full backup of ~/.config/opencode is made first.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

DRY_RUN=false YES=false REMOVE_CUSTOM=ask REMOVE_MEMORY=ask
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=true ;;
    --yes | -y) YES=true ;;
    --remove-custom) REMOVE_CUSTOM=yes ;;
    --keep-custom) REMOVE_CUSTOM=no ;;
    --remove-memory) REMOVE_MEMORY=yes ;;
    --keep-memory) REMOVE_MEMORY=no ;;
    -h | --help) sed -n '4,23p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $arg (see --help)" >&2; exit 2 ;;
  esac
done

# shellcheck source=scripts/common.sh
source "$SCRIPT_DIR/scripts/common.sh"

[ "$DRY_RUN" = true ] && echo "DRY-RUN MODE: No changes will be made" && echo ""

if [ ! -d "$OC_DIR" ]; then
  echo "Nothing to uninstall: $OC_DIR does not exist."
  exit 0
fi

echo "=== Uninstalling CodeXen ($(installed_version || true)) from $OC_DIR ==="
if [ "$YES" != true ] && [ "$DRY_RUN" != true ]; then
  case "$(ask "Remove CodeXen? Your own agents/skills/commands are kept. [y/N]: " n n)" in
    y | Y | yes | YES) ;;
    *) echo "Cancelled — nothing changed."; exit 0 ;;
  esac
fi

backup_config

removed=0
custom=()

rm_file() { # rm_file <rel> <label>
  if [ "$DRY_RUN" = true ]; then echo "[DRY-RUN] Would remove: $2"; else rm -f "$OC_DIR/$1" && echo "Removed: $2"; fi
  removed=$((removed + 1))
}

# Every path CodeXen installs now, plus anything an earlier install recorded
# (plain arrays + a newline list, no associative arrays: macOS ships bash 3.2)
seen=$'\n'
files=()
while IFS=$'\t' read -r src rel; do seen+="$rel"$'\n'; files+=("$src"$'\t'"$rel"); done < <(codexen_files)
if [ -f "$OC_DIR/.codexen-manifest" ]; then
  while read -r rel; do
    [ -n "$rel" ] || continue
    [[ "$seen" == *$'\n'"$rel"$'\n'* ]] && continue
    case "$rel" in /* | *..*) continue ;; esac # never step outside $OC_DIR
    seen+="$rel"$'\n'
    # repo path for a file CodeXen no longer ships: map dest dir back to core/
    case "$rel" in
      agents/* | skills/* | commands/*) src="core/$rel" ;;
      plugins/*) src="core/.opencode/$rel" ;;
      *) src="$rel" ;;
    esac
    files+=("$src"$'\t'"$rel")
  done <"$OC_DIR/.codexen-manifest"
fi

echo ""
echo "=== CodeXen files ==="
for entry in "${files[@]}"; do
  src="${entry%%$'\t'*}" rel="${entry#*$'\t'}"
  [ -f "$OC_DIR/$rel" ] || continue
  if { [ -f "$src" ] && diff -q "$src" "$OC_DIR/$rel" >/dev/null 2>&1; } || is_pristine "$SCRIPT_DIR/$src" "$OC_DIR/$rel"; then
    rm_file "$rel" "$rel"
  else
    custom+=("$rel")
  fi
done

if [ ${#custom[@]} -gt 0 ]; then
  echo ""
  echo "You customised ${#custom[@]} CodeXen file(s):"
  printf '  - %s\n' "${custom[@]}"
  if [ "$REMOVE_CUSTOM" = ask ] && [ "$DRY_RUN" != true ]; then
    case "$(ask "Remove these too? [y/N]: " n n)" in y | Y | yes | YES) REMOVE_CUSTOM=yes ;; *) REMOVE_CUSTOM=no ;; esac
  fi
  if [ "$REMOVE_CUSTOM" = yes ]; then
    for rel in "${custom[@]}"; do rm_file "$rel" "$rel (customised)"; done
    custom=()
  else
    echo "Kept (customised): ${#custom[@]} file(s)"
  fi
fi

# Old CodeXen layouts (singular dirs) — only files carrying the CodeXen marker
remove_legacy "$OC_DIR/plugin/context-monitor.ts" "check_context" "plugin/context-monitor.ts"
remove_legacy "$OC_DIR/command/context.md" "check_context" "command/context.md"

# Empty folders left behind (never removes a folder that still has your files)
if [ "$DRY_RUN" != true ]; then
  for d in "$OC_DIR"/skills/*/; do [ -d "$d" ] && rmdir "$d" 2>/dev/null || true; done
  for d in agents skills commands plugins scripts; do rmdir "$OC_DIR/$d" 2>/dev/null || true; done
fi

echo ""
echo "=== Config (opencode.json) ==="
if [ -f "$OC_DIR/opencode.json" ]; then
  gone=()
  for f in core/agents/*.md; do
    n=$(basename "$f" .md)
    if [ "$DRY_RUN" = true ]; then
      # in a dry run nothing was deleted: predict from the customised list
      [[ " ${custom[*]:-} " == *" agents/$n.md "* ]] || gone+=("$n")
    else
      [ -f "$OC_DIR/agents/$n.md" ] || gone+=("$n")
    fi
  done
  if command -v node >/dev/null 2>&1; then
    hist=$(mktemp -d)
    if command -v git >/dev/null 2>&1 && git -C "$SCRIPT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
      git_file_history "$SCRIPT_DIR" core/opencode.json "$hist"
    fi
    cp core/opencode.json "$hist/current.json"
    result=$(DRY="$DRY_RUN" GONE="${gone[*]:-}" node - "$OC_DIR/opencode.json" "$hist" <<'NODE' || echo "error"
const fs = require("fs"), path = require("path")
const [dest, dir] = process.argv.slice(2)
const isObj = (v) => v && typeof v === "object" && !Array.isArray(v)
const canon = (v) => isObj(v) ? Object.fromEntries(Object.keys(v).sort().map((k) => [k, canon(v[k])])) : Array.isArray(v) ? v.map(canon) : v
const eq = (a, b) => JSON.stringify(canon(a)) === JSON.stringify(canon(b))
let user
try { user = JSON.parse(fs.readFileSync(dest, "utf8")) } catch { console.log("invalid"); process.exit(0) }
if (!isObj(user)) { console.log("invalid"); process.exit(0) }
const shipped = []
for (const f of fs.readdirSync(dir)) { try { const o = JSON.parse(fs.readFileSync(path.join(dir, f), "utf8")); if (isObj(o)) shipped.push(o) } catch {} }
const removed = []
// 1. agent entries of CodeXen agents whose prompt file is gone
const gone = (process.env.GONE || "").split(/\s+/).filter(Boolean)
if (isObj(user.agent)) {
  for (const n of gone) if (n in user.agent) { delete user.agent[n]; removed.push(`agent.${n}`) }
  if (!Object.keys(user.agent).length) delete user.agent
}
// 2. any other value still equal to what a CodeXen release shipped at that path.
//    Model/provider/theme choices are never removed, even if they match an old default.
const KEEP = new Set(["$schema", "agent", "model", "small_model", "provider", "theme"])
function prune(u, olds, at) {
  for (const k of Object.keys(u)) {
    if (at === "" && KEEP.has(k)) continue
    const prev = olds.filter(isObj).map((o) => o[k]).filter((v) => v !== undefined)
    if (!prev.length) continue
    const p = at ? `${at}.${k}` : k
    if (prev.some((o) => eq(o, u[k]))) { delete u[k]; removed.push(p); continue }
    if (isObj(u[k])) { prune(u[k], prev, p); if (!Object.keys(u[k]).length) delete u[k] }
  }
}
prune(user, shipped, "")
const left = Object.keys(user).filter((k) => k !== "$schema")
const dry = process.env.DRY === "true"
if (!left.length) { if (!dry) fs.unlinkSync(dest); console.log("deleted" + (removed.length ? "\t" + removed.join(", ") : "")) }
else if (removed.length) { if (!dry) fs.writeFileSync(dest, JSON.stringify(user, null, 2) + "\n"); console.log("cleaned\t" + removed.join(", ") + "\t" + left.join(", ")) }
else console.log("kept")
NODE
)
    rm -rf "$hist"
    pre=""; [ "$DRY_RUN" = true ] && pre="[DRY-RUN] Would: "
    case "$result" in
      deleted*) echo "${pre}Removed: opencode.json (only CodeXen settings were in it)" ;;
      cleaned*) IFS=$'\t' read -r _ what left <<<"$result"
                echo "${pre}Cleaned opencode.json — removed CodeXen settings: $what"
                echo "  Kept your settings: $left" ;;
      kept) echo "No CodeXen settings found in opencode.json — left as-is" ;;
      invalid) echo "opencode.json is not plain JSON (comments?) — left as-is. Remove the CodeXen agent entries by hand: ${gone[*]:-none}" ;;
      *) echo "Could not clean opencode.json — left as-is (backup above)" ;;
    esac
  else
    echo "node not found — opencode.json left as-is. Remove these agent entries by hand: ${gone[*]:-none}"
  fi
else
  echo "No opencode.json"
fi

echo ""
echo "=== Plugin dependencies (package.json) ==="
pj="$OC_DIR/package.json"
if [ -f "$pj" ]; then
  others=$(find "$OC_DIR/plugins" "$OC_DIR/plugin" -maxdepth 1 -type f \( -name '*.ts' -o -name '*.js' \) 2>/dev/null | wc -l | tr -d ' ' || true)
  if [ "$DRY_RUN" = true ]; then
    others=$(find "$OC_DIR/plugins" "$OC_DIR/plugin" -maxdepth 1 -type f \( -name '*.ts' -o -name '*.js' \) ! -name context-monitor.ts 2>/dev/null | wc -l | tr -d ' ' || true)
  fi
  if [ "$others" != 0 ]; then
    echo "Kept: package.json (other plugins still use it)"
  elif diff -q core/.opencode/package.json "$pj" >/dev/null 2>&1 || is_pristine "$SCRIPT_DIR/core/.opencode/package.json" "$pj"; then
    rm_file package.json "package.json (CodeXen plugin dependencies)"
    [ -d "$OC_DIR/node_modules" ] && echo "  Note: $OC_DIR/node_modules was left in place — delete it if nothing else uses it"
  else
    echo "Kept: package.json (it has your changes)"
  fi
else
  echo "No package.json"
fi

echo ""
echo "=== Global memory ==="
if [ -d "$OC_DIR/global-memory" ]; then
  if [ "$REMOVE_MEMORY" = ask ] && [ "$DRY_RUN" != true ]; then
    echo "global-memory holds your profile, work diary and lessons."
    case "$(ask "Delete global-memory too? [y/N]: " n n)" in y | Y | yes | YES) REMOVE_MEMORY=yes ;; *) REMOVE_MEMORY=no ;; esac
  fi
  if [ "$REMOVE_MEMORY" = yes ]; then
    if [ "$DRY_RUN" = true ]; then echo "[DRY-RUN] Would remove: global-memory/"; else rm -rf "$OC_DIR/global-memory" && echo "Removed: global-memory/"; fi
  else
    echo "Kept: global-memory/ (run again with --remove-memory to delete it)"
  fi
else
  echo "No global-memory"
fi

# Install record goes last: if anything was kept, the manifest still describes it
if [ "$DRY_RUN" != true ]; then
  if [ ${#custom[@]} -eq 0 ]; then
    rm -f "$OC_DIR/.codexen-version" "$OC_DIR/.codexen-manifest"
  else
    printf '%s\n' "${custom[@]}" >"$OC_DIR/.codexen-manifest"
  fi
fi

mine=$(find "$OC_DIR/agents" "$OC_DIR/skills" "$OC_DIR/commands" -type f -name '*.md' 2>/dev/null | wc -l | tr -d ' ' || true)
echo ""
echo "=== Summary ==="
echo "  CodeXen files removed: $removed"
echo "  CodeXen files kept (customised): ${#custom[@]}"
echo "  Files left in agents/skills/commands: $mine"
echo ""
if [ "$DRY_RUN" = true ]; then
  echo "DRY-RUN complete. Run without --dry-run to apply."
else
  echo "Uninstall complete. Restart OpenCode."
fi
