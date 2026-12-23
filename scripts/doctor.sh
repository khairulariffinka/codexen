#!/bin/bash
set -uo pipefail

# CodeXen Doctor — health check of an installed CodeXen
# Run: bash ~/.config/opencode/scripts/doctor.sh   (or /doctor inside OpenCode)
# Read-only: changes nothing. Exit 1 if any ❌ problem was found.

OC_DIR="${OC_DIR:-$HOME/.config/opencode}"
MIN_OPENCODE="1.18.29"

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
  sed -n '3,5p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
fi

OK=0 WARN=0 BAD=0
ok() { echo "  ✅ $1"; OK=$((OK + 1)); }
warn() { echo "  ⚠️  $1"; [ -n "${2:-}" ] && echo "     → $2"; WARN=$((WARN + 1)); }
bad() { echo "  ❌ $1"; [ -n "${2:-}" ] && echo "     → $2"; BAD=$((BAD + 1)); }

# ver_ge A B : true if version A >= B (numeric, dot-separated)
ver_ge() {
  local IFS=. i a=($1) b=($2)
  for i in 0 1 2; do
    [ "${a[i]:-0}" -gt "${b[i]:-0}" ] 2>/dev/null && return 0
    [ "${a[i]:-0}" -lt "${b[i]:-0}" ] 2>/dev/null && return 1
  done
  return 0
}

# json_ok <file> : valid plain JSON? (node → python3 → jq). 2 = no tool to check
json_ok() {
  if command -v node >/dev/null 2>&1; then node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"))' "$1" 2>/dev/null
  elif command -v python3 >/dev/null 2>&1; then python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$1" 2>/dev/null
  elif command -v jq >/dev/null 2>&1; then jq empty "$1" 2>/dev/null
  else return 2; fi
}

echo "🩺 CodeXen Doctor — $OC_DIR"
echo ""

echo "── Tools ──"
if command -v opencode >/dev/null 2>&1; then
  v=$(opencode --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
  if [ -z "$v" ]; then warn "OpenCode found, but its version could not be read"
  elif ver_ge "$v" "$MIN_OPENCODE"; then ok "OpenCode $v (needs >= $MIN_OPENCODE)"
  else bad "OpenCode $v is too old (needs >= $MIN_OPENCODE)" "update OpenCode: opencode upgrade"; fi
else
  warn "opencode command not found on PATH" "install OpenCode, or ignore if you start it another way"
fi
if command -v node >/dev/null 2>&1; then ok "node $(node --version 2>/dev/null)"
else warn "node not found" "update/uninstall need it to merge or clean opencode.json; validate skips some checks"; fi
command -v git >/dev/null 2>&1 && ok "git $(git --version | awk '{print $3}')" \
  || warn "git not found" "update cannot tell your edits from older CodeXen files and will ask about each one"

echo ""
echo "── Install ──"
if [ ! -d "$OC_DIR" ]; then
  bad "$OC_DIR does not exist" "CodeXen is not installed: run install.sh from the repo"
  echo ""; echo "Result: $OK ok, $WARN warning(s), $BAD problem(s)"; exit 1
fi
if [ -f "$OC_DIR/.codexen-version" ]; then ok "CodeXen $(head -1 "$OC_DIR/.codexen-version") installed"
else warn "installed version not recorded (installed before v0.11)" "run update_script.sh once to record it"; fi

if [ -f "$OC_DIR/.codexen-manifest" ]; then
  total=0 missing=()
  while read -r rel; do
    [ -n "$rel" ] || continue
    total=$((total + 1))
    [ -f "$OC_DIR/$rel" ] || missing+=("$rel")
  done <"$OC_DIR/.codexen-manifest"
  if [ ${#missing[@]} -eq 0 ]; then ok "all $total CodeXen files present"
  else
    bad "${#missing[@]} of $total CodeXen files missing" "run update_script.sh to restore them"
    printf '       - %s\n' "${missing[@]:0:10}"
    [ ${#missing[@]} -gt 10 ] && echo "       … and $(( ${#missing[@]} - 10 )) more"
  fi
else
  warn "no file manifest (installed before v0.11)" "run update_script.sh once to create it"
fi
[ -f "$OC_DIR/agents/codexen.md" ] && ok "primary agent codexen present" \
  || bad "agents/codexen.md missing — the codexen agent will not appear" "run update_script.sh"
[ -f "$OC_DIR/skills/orchestration/SKILL.md" ] && ok "orchestration skill present" \
  || bad "skills/orchestration/SKILL.md missing" "run update_script.sh"

echo ""
echo "── Config ──"
cfg="$OC_DIR/opencode.json"
if [ ! -f "$cfg" ]; then
  bad "opencode.json missing" "run update_script.sh (it adds CodeXen's config)"
else
  json_ok "$cfg"; rc=$?
  if [ $rc -eq 0 ]; then
    ok "opencode.json is valid JSON"
    if command -v node >/dev/null 2>&1; then
      unreg=$(node -e '
        const fs = require("fs"), cfg = JSON.parse(fs.readFileSync(process.argv[1], "utf8"))
        const want = fs.readFileSync(process.argv[2], "utf8").split("\n").filter((l) => /^agents\/.+\.md$/.test(l)).map((l) => l.slice(7, -3))
        console.log(want.filter((n) => !(cfg.agent && cfg.agent[n])).join(" "))
      ' "$cfg" "$OC_DIR/.codexen-manifest" 2>/dev/null)
      if [ -f "$OC_DIR/.codexen-manifest" ]; then
        [ -z "$unreg" ] && ok "every CodeXen agent is registered in opencode.json" \
          || warn "CodeXen agents missing from opencode.json: $unreg" "run update_script.sh and choose Merge (they run without their mode/permission settings)"
      fi
      if grep -q '"instructions"' "$cfg"; then
        warn "opencode.json still has \"instructions\" (retired in v0.10)" "run update_script.sh and choose Merge to remove it"
      fi
    fi
  elif [ $rc -eq 2 ]; then
    warn "cannot check opencode.json (no node, python3 or jq)"
  else
    warn "opencode.json is not plain JSON (comments or a typo?)" "OpenCode accepts JSONC, but update cannot merge it — fix it or merge by hand"
  fi
fi

echo ""
echo "── Plugin ──"
if [ -f "$OC_DIR/plugins/context-monitor.ts" ]; then ok "context monitor installed (plugins/)"
else warn "context monitor plugin not installed" "run update_script.sh — /context and auto-checkpoint need it"; fi
if [ -f "$OC_DIR/plugin/context-monitor.ts" ] && grep -q check_context "$OC_DIR/plugin/context-monitor.ts" 2>/dev/null; then
  bad "an old copy in plugin/ (singular) also loads — the monitor runs twice" "run update_script.sh (removes the old copy)"
else ok "plugin loads once (no old plugin/ copy)"; fi

echo ""
echo "── Memory ──"
if [ -d "$OC_DIR/global-memory" ]; then
  ok "global-memory present"
  [ -f "$OC_DIR/global-memory/user-profile.md" ] || warn "global-memory/user-profile.md missing" "run update_script.sh (adds missing templates, never overwrites yours)"
else
  warn "global-memory missing" "run update_script.sh to add the templates"
fi

echo ""
echo "── Backups ──"
n=$(find "$(dirname "$OC_DIR")" -maxdepth 1 -type d -name "$(basename "$OC_DIR").backup-*" 2>/dev/null | wc -l | tr -d ' ')
if [ "$n" -gt 5 ]; then
  size=$(du -sch "$OC_DIR".backup-* 2>/dev/null | tail -1 | cut -f1)
  warn "$n old backups (${size:-?}) from install/update" "delete old ones: ls -d $OC_DIR.backup-*"
else ok "$n backup folder(s)"; fi

if [ -f "$OC_DIR/scripts/validate.sh" ]; then
  echo ""
  echo "── Structure (validate.sh --installed) ──"
  vout=$(OC_DIR="$OC_DIR" bash "$OC_DIR/scripts/validate.sh" --installed 2>&1)
  vfail=$(echo "$vout" | grep -c '❌' || true)
  if [ "$vfail" -eq 0 ]; then ok "validate.sh: $(echo "$vout" | grep -oE '[0-9]+ passed' | head -1)"
  else
    bad "validate.sh: $vfail check(s) failed" "details: bash $OC_DIR/scripts/validate.sh --installed"
    echo "$vout" | grep '❌' | sed 's/\x1b\[[0-9;]*m//g; s/^ */       /' | head -5
  fi
fi

echo ""
echo "Result: $OK ok, $WARN warning(s), $BAD problem(s)"
[ "$BAD" -eq 0 ]
