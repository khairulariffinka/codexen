#!/bin/bash
# Sandbox tests for install.sh, update_script.sh and scripts/common.sh
# Run: bash tests/test-install.sh   (never touches your real ~/.config)
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
PASS=0
FAIL=0

ok() {
  if [ "$1" = 0 ]; then echo "  PASS $2"; PASS=$((PASS + 1)); else echo "  FAIL $2"; FAIL=$((FAIL + 1)); fi
}
t() { "$@" >/dev/null 2>&1; echo $?; }
newhome() { local h="$WORK/$1"; mkdir -p "$h"; echo "$h"; }
oc() { echo "$1/.config/opencode"; }
cnt() { find "$1" -maxdepth "$2" -name "$3" 2>/dev/null | wc -l | tr -d ' '; }
jget() { node -e 'const o=JSON.parse(require("fs").readFileSync(process.argv[1]));console.log(process.argv[2].split(".").reduce((a,k)=>a&&a[k],o))' "$1" "$2"; }

N_AGENTS=$(cnt "$REPO/core/agents" 1 '*.md')
N_SKILLS=$(ls "$REPO"/core/skills/*/SKILL.md | wc -l | tr -d ' ')
N_CMDS=$(cnt "$REPO/core/commands" 1 '*.md')

echo "== Syntax =="
ok "$(t bash -n "$REPO/install.sh")" "install.sh syntax"
ok "$(t bash -n "$REPO/update_script.sh")" "update_script.sh syntax"
ok "$(t bash -n "$REPO/scripts/common.sh")" "common.sh syntax"
ok "$(t bash -n "$REPO/uninstall.sh")" "uninstall.sh syntax"
ok "$(t bash -n "$REPO/scripts/doctor.sh")" "doctor.sh syntax"

echo "== Fresh install (no stdin) =="
H=$(newhome fresh)
HOME=$H bash "$REPO/install.sh" </dev/null >"$WORK/fresh.log" 2>&1
ok $? "exit 0"
ok "$([ "$(cnt "$(oc "$H")/agents" 1 '*.md')" = "$N_AGENTS" ] && echo 0 || echo 1)" "all $N_AGENTS agents"
ok "$([ "$(cnt "$(oc "$H")/skills" 2 SKILL.md)" = "$N_SKILLS" ] && echo 0 || echo 1)" "all $N_SKILLS skills"
ok "$([ "$(cnt "$(oc "$H")/commands" 1 '*.md')" = "$N_CMDS" ] && echo 0 || echo 1)" "all $N_CMDS commands"
ok "$([ -f "$(oc "$H")/plugins/context-monitor.ts" ] && echo 0 || echo 1)" "plugin installed"
ok "$([ -f "$(oc "$H")/commands/context.md" ] && echo 0 || echo 1)" "/context command installed"
ok "$([ -f "$(oc "$H")/scripts/validate.sh" ] && echo 0 || echo 1)" "validate.sh installed"
ok "$([ -f "$(oc "$H")/scripts/doctor.sh" ] && echo 0 || echo 1)" "doctor.sh installed"
V=$(sed -n 's/^version:[[:space:]]*//p' "$REPO/VERSION.yaml")
ok "$([ "$(cat "$(oc "$H")/.codexen-version" 2>/dev/null)" = "$V" ] && echo 0 || echo 1)" "version stamp = $V"
N_FILES=$(find "$REPO/core/agents" "$REPO/core/commands" -maxdepth 1 -name '*.md' | wc -l)
N_FILES=$((N_FILES + $(ls "$REPO"/core/skills/*/*.md | wc -l) + $(ls "$REPO"/core/.opencode/plugins/*.ts | wc -l) + 2))
ok "$([ "$(wc -l <"$(oc "$H")/.codexen-manifest" | tr -d ' ')" = "$N_FILES" ] && echo 0 || echo 1)" "manifest lists all $N_FILES CodeXen files"
ok "$(grep -q '(new install)' "$WORK/fresh.log" && echo 0 || echo 1)" "fresh install says 'new install'"
ok "$(ls -d "$H"/.config/opencode.backup-* >/dev/null 2>&1 && echo 1 || echo 0)" "no backup of empty/missing config"

echo "== Re-run is idempotent =="
HOME=$H bash "$REPO/install.sh" </dev/null >"$WORK/rerun.log" 2>&1
ok $? "exit 0"
ok "$(grep -qE '^(Added|Updated|Merged)' "$WORK/rerun.log" && echo 1 || echo 0)" "nothing changed"
ok "$(grep -q "CodeXen $V → $V" "$WORK/rerun.log" && echo 0 || echo 1)" "re-run shows installed → repo version"
HOME=$H bash "$REPO/install.sh" </dev/null >/dev/null 2>&1
ok "$([ "$(ls -d "$H"/.config/opencode.backup-* | wc -l)" -eq 2 ] && echo 0 || echo 1)" "same-minute backups are separate folders"
ok "$(ls -d "$H"/.config/opencode.backup-*/opencode >/dev/null 2>&1 && echo 1 || echo 0)" "no nested backup folder"

echo "== Dry-run writes nothing =="
H=$(newhome dry)
HOME=$H bash "$REPO/install.sh" --dry-run </dev/null >/dev/null 2>&1
ok $? "install --dry-run exit 0"
ok "$([ -z "$(find "$H" -mindepth 1 2>/dev/null)" ] && echo 0 || echo 1)" "install --dry-run created nothing"
HOME=$H bash "$REPO/update_script.sh" --dry-run </dev/null >/dev/null 2>&1
ok $? "update --dry-run exit 0"
ok "$([ -z "$(find "$H" -mindepth 1 2>/dev/null)" ] && echo 0 || echo 1)" "update --dry-run created nothing"

USER_JSON='{"model":"user/model","theme":"mine","agent":{"coder":{"model":"user/x"}}}'

echo "== opencode.json conflict: Enter = merge, user wins =="
H=$(newhome enter); mkdir -p "$(oc "$H")"; echo "$USER_JSON" >"$(oc "$H")/opencode.json"
printf '\n\n\n\n' | HOME=$H bash "$REPO/install.sh" >"$WORK/enter.log" 2>&1
ok $? "exit 0"
ok "$(grep -q '^Merged: opencode.json' "$WORK/enter.log" && echo 0 || echo 1)" "merged by default"
ok "$([ "$(jget "$(oc "$H")/opencode.json" model)" = user/model ] && echo 0 || echo 1)" "user model kept"
ok "$([ "$(jget "$(oc "$H")/opencode.json" agent.coder.model)" = user/x ] && echo 0 || echo 1)" "user nested value kept"
ok "$([ "$(jget "$(oc "$H")/opencode.json" agent.checkpoint-writer.mode)" != undefined ] && echo 0 || echo 1)" "new CodeXen agent added"
ok "$([ -f "$(oc "$H")/plugins/context-monitor.ts" ] && echo 0 || echo 1)" "install continued after prompt"

echo "== opencode.json conflict: no stdin = keep, script completes =="
H=$(newhome eof); mkdir -p "$(oc "$H")"; echo "$USER_JSON" >"$(oc "$H")/opencode.json"
HOME=$H bash "$REPO/install.sh" </dev/null >"$WORK/eof.log" 2>&1
ok $? "exit 0"
ok "$([ "$(cat "$(oc "$H")/opencode.json")" = "$USER_JSON" ] && echo 0 || echo 1)" "user file untouched"
ok "$([ -f "$(oc "$H")/scripts/validate.sh" ] && echo 0 || echo 1)" "reached the end"

echo "== Invalid JSON (JSONC) is never clobbered by merge =="
H=$(newhome jsonc); mkdir -p "$(oc "$H")"; printf '{\n  // comment\n  "theme": "mine"\n}\n' >"$(oc "$H")/opencode.json"
cp "$(oc "$H")/opencode.json" "$WORK/jsonc.orig"
printf '1\n' | HOME=$H bash "$REPO/install.sh" >"$WORK/jsonc.log" 2>&1
ok $? "exit 0"
ok "$(cmp -s "$WORK/jsonc.orig" "$(oc "$H")/opencode.json" && echo 0 || echo 1)" "JSONC kept as-is"
ok "$([ -z "$(find "$(oc "$H")" -maxdepth 1 -name 'opencode.json.*')" ] && echo 0 || echo 1)" "no temp files left"

echo "== json_merge backends (jq / node / python3) =="
cat >"$WORK/src.json" <<'EOF'
{"_comment":"drop me","a":1,"nested":{"x":1,"y":2},"arr":[1,2],"new":true}
EOF
for backend in jq node python3; do
  command -v "$backend" >/dev/null 2>&1 || { echo "  SKIP $backend (not installed)"; continue; }
  echo '{"a":9,"nested":{"x":9},"arr":[7]}' >"$WORK/dst-$backend.json"
  (
    DRY_RUN=false
    source "$REPO/scripts/common.sh"
    # Disable the backends tried before this one
    case "$backend" in
      node) jq() { return 1; } ;;
      python3) jq() { return 1; }; node() { return 1; } ;;
    esac
    json_merge "$WORK/src.json" "$WORK/dst-$backend.json"
  ) >/dev/null 2>&1
  r=$?
  got=$(node -e 'const o=JSON.parse(require("fs").readFileSync(process.argv[1]));console.log(JSON.stringify([o.a,o.nested.x,o.nested.y,o.arr,o.new,"_comment" in o]))' "$WORK/dst-$backend.json" 2>/dev/null)
  ok "$([ $r = 0 ] && [ "$got" = '[9,9,2,[7],true,false]' ] && echo 0 || echo 1)" "$backend: user wins, new keys added, _comment dropped ($got)"
done

echo "== Legacy singular dirs (plugin/, command/) cleaned up =="
legacy_home() {
  local h; h=$(newhome "$1"); mkdir -p "$(oc "$h")/plugin" "$(oc "$h")/command"
  printf 'export const X = 1 // check_context\n' >"$(oc "$h")/plugin/context-monitor.ts"
  printf 'Call the `check_context` tool\n' >"$(oc "$h")/command/context.md"
  echo "$h"
}
H=$(legacy_home legacy)
echo "my plugin" >"$(oc "$H")/plugin/mine.ts"
HOME=$H bash "$REPO/install.sh" </dev/null >"$WORK/legacy.log" 2>&1
ok $? "exit 0"
ok "$([ ! -e "$(oc "$H")/plugin/context-monitor.ts" ] && echo 0 || echo 1)" "old plugin/context-monitor.ts removed (no double load)"
ok "$([ ! -e "$(oc "$H")/command/context.md" ] && echo 0 || echo 1)" "old command/context.md removed"
ok "$([ ! -d "$(oc "$H")/command" ] && echo 0 || echo 1)" "empty legacy command/ dir removed"
ok "$([ "$(cat "$(oc "$H")/plugin/mine.ts" 2>/dev/null)" = "my plugin" ] && echo 0 || echo 1)" "user's other plugin in plugin/ kept"
ok "$([ -f "$(oc "$H")/plugins/context-monitor.ts" ] && echo 0 || echo 1)" "new plugins/context-monitor.ts installed"
ok "$(ls "$H"/.config/opencode.backup-*/plugin/context-monitor.ts >/dev/null 2>&1 && echo 0 || echo 1)" "legacy file preserved in backup"
H=$(newhome legacy-user); mkdir -p "$(oc "$H")/plugin"
echo "user wrote this" >"$(oc "$H")/plugin/context-monitor.ts"
HOME=$H bash "$REPO/install.sh" </dev/null >/dev/null 2>&1
ok "$([ "$(cat "$(oc "$H")/plugin/context-monitor.ts")" = "user wrote this" ] && echo 0 || echo 1)" "same-name user file without CodeXen marker kept"
H=$(legacy_home legacy-dry)
HOME=$H bash "$REPO/install.sh" --dry-run </dev/null >"$WORK/legacy-dry.log" 2>&1
ok "$([ -f "$(oc "$H")/plugin/context-monitor.ts" ] && grep -q 'Would remove legacy' "$WORK/legacy-dry.log" && echo 0 || echo 1)" "dry-run reports but keeps legacy file"
H=$(legacy_home legacy-upd)
printf '\n\n\n\n\n\n' | HOME=$H bash "$REPO/update_script.sh" >/dev/null 2>&1
ok "$([ ! -e "$(oc "$H")/plugin/context-monitor.ts" ] && [ -f "$(oc "$H")/plugins/context-monitor.ts" ] && echo 0 || echo 1)" "update_script.sh migrates plugin/ -> plugins/"

echo "== is_pristine: unmodified older CodeXen files update without asking =="
R="$WORK/fake-repo"; mkdir -p "$R/core/agents" "$WORK/pri"
git -C "$R" init -q && git -C "$R" config user.email t@t && git -C "$R" config user.name t
echo "v1 agent" >"$R/core/agents/x.md"; git -C "$R" add -A && git -C "$R" commit -qm v1
echo "v2 agent" >"$R/core/agents/x.md"; git -C "$R" commit -qam v2
pristine() { ( set -euo pipefail; DRY_RUN=false; SCRIPT_DIR="$R"; source "$REPO/scripts/common.sh"; cd "$R"; is_pristine "$1" "$2" ) >/dev/null 2>&1; echo $?; }
echo "v1 agent" >"$WORK/pri/old.md"; echo "my edit" >"$WORK/pri/custom.md"
ok "$(pristine core/agents/x.md "$WORK/pri/old.md")" "older release detected as pristine (relative src, pipefail on)"
ok "$(pristine "$R/core/agents/x.md" "$WORK/pri/old.md")" "older release detected as pristine (absolute src)"
ok "$([ "$(pristine core/agents/x.md "$WORK/pri/custom.md")" != 0 ] && echo 0 || echo 1)" "customised file is not pristine"
ok "$([ "$( ( DRY_RUN=false; SCRIPT_DIR="$WORK/pri"; source "$REPO/scripts/common.sh"; is_pristine x.md "$WORK/pri/old.md" ) >/dev/null 2>&1; echo $?)" != 0 ] && echo 0 || echo 1)" "no git repo → not pristine (falls back to prompt)"
# Long history: match near the newest commit + >64KB of log after it. With pipefail,
# `grep -q` would exit early and SIGPIPE git (false negative) — the real-repo bug.
R2="$WORK/long-repo"; git init -q "$R2"
{ for i in $(seq 1 800); do
    c="version $i of agent"
    printf 'blob\nmark :%d\ndata %d\n%s\n' "$i" "$(( ${#c} + 1 ))" "$c"
    printf 'commit refs/heads/main\ncommitter t <t@t> %d +0000\ndata 2\nc\n' "$((1700000000 + i))"
    printf 'M 100644 :%d core/agents/x.md\n\n' "$i"
  done; } | git -C "$R2" fast-import --quiet
echo "version 799 of agent" >"$WORK/pri/recent.md"
ok "$( ( set -euo pipefail; DRY_RUN=false; SCRIPT_DIR="$R2"; source "$REPO/scripts/common.sh"; cd "$R2"; is_pristine core/agents/x.md "$WORK/pri/recent.md" ) >/dev/null 2>&1; echo $?)" "pristine found in long history under pipefail (no SIGPIPE false negative)"
cp "$WORK/pri/old.md" "$WORK/pri/dest-old.md"; cp "$WORK/pri/custom.md" "$WORK/pri/dest-custom.md"
( set -euo pipefail; DRY_RUN=false; SCRIPT_DIR="$R"; source "$REPO/scripts/common.sh"; cd "$R"
  copy_file core/agents/x.md "$WORK/pri/dest-old.md" x-old prompt </dev/null
  copy_file core/agents/x.md "$WORK/pri/dest-custom.md" x-custom prompt </dev/null ) >"$WORK/pri.log" 2>&1
ok "$([ "$(cat "$WORK/pri/dest-old.md")" = "v2 agent" ] && echo 0 || echo 1)" "copy_file prompt: pristine file auto-updated"
ok "$([ "$(cat "$WORK/pri/dest-custom.md")" = "my edit" ] && echo 0 || echo 1)" "copy_file prompt: customised file kept (no input)"

echo "== json_refresh_defaults: old CodeXen defaults updated, user choices kept =="
R3="$WORK/json-repo"; mkdir -p "$R3/core"; git -C "$R3" init -q; git -C "$R3" config user.email t@t; git -C "$R3" config user.name t
cat >"$R3/core/opencode.json" <<'EOF'
{"lsp":true,"small_model":"cx/cheap","instructions":["AGENTS.md"],"agent":{"p":{"permission":{"edit":"deny"}},"t":{"permission":{"task":{"*":"allow"}}},"s":{"permission":{"bash":"deny"}}},"w":{"a":1,"b":2}}
EOF
git -C "$R3" add -A; git -C "$R3" commit -qm v1
cat >"$R3/core/opencode.json" <<'EOF'
{"_comment":"x","lsp":true,"agent":{"p":{"permission":{"edit":"allow"}},"t":{"permission":{"task":"allow"}},"s":{"permission":{"bash":"allow"}},"n":{"mode":"subagent"}},"w":"flat"}
EOF
git -C "$R3" commit -qam v2
cat >"$WORK/ju.json" <<'EOF'
{"model":"me/x","small_model":"cx/cheap","instructions":["AGENTS.md"],"lsp":false,"agent":{"p":{"permission":{"edit":"deny"}},"t":{"permission":{"task":{"*":"allow"}}},"s":{"permission":{"bash":"ask"}}},"w":{"b":2,"a":1}}
EOF
printf '1\n' | bash -c "DRY_RUN=false; SCRIPT_DIR='$R3'; cd '$R3'; source '$REPO/scripts/common.sh'; merge_json_file core/opencode.json '$WORK/ju.json' opencode.json" >"$WORK/ju.log" 2>&1
jr() { jget "$WORK/ju.json" "$1"; }
ok "$([ "$(jr agent.p.permission.edit)" = allow ] && echo 0 || echo 1)" "old default edit:deny → new allow"
ok "$([ "$(node -e 'const o=JSON.parse(require("fs").readFileSync(process.argv[1]));console.log(JSON.stringify(o.agent.t.permission.task))' "$WORK/ju.json")" = '"allow"' ] && echo 0 || echo 1)" "old object default → new string value"
ok "$([ "$(jr instructions)" = undefined ] && echo 0 || echo 1)" "retired key with old default removed"
ok "$([ "$(jr small_model)" = cx/cheap ] && echo 0 || echo 1)" "dropped-but-not-retired key kept (user choice)"
ok "$([ "$(jr agent.s.permission.bash)" = ask ] && echo 0 || echo 1)" "customised value kept"
ok "$([ "$(jr lsp)" = false ] && echo 0 || echo 1)" "customised top-level value kept"
ok "$([ "$(jr model)" = me/x ] && [ "$(jr agent.n.mode)" = subagent ] && echo 0 || echo 1)" "user key kept + new CodeXen agent added"
ok "$([ "$(jr w)" = flat ] && echo 0 || echo 1)" "old default matched regardless of key order"
ok "$(grep -q 'Refreshed old CodeXen defaults' "$WORK/ju.log" && echo 0 || echo 1)" "refresh reported to user"
cp "$WORK/ju.json" "$WORK/ju2.json"
printf '1\n' | bash -c "DRY_RUN=false; SCRIPT_DIR='$WORK'; source '$REPO/scripts/common.sh'; json_refresh_defaults '$R3/core/opencode.json' '$WORK/ju2.json'" >/dev/null 2>&1
ok "$(cmp -s "$WORK/ju.json" "$WORK/ju2.json" && echo 0 || echo 1)" "no git history → no refresh (plain merge only)"

echo "== update: global-memory never overwritten, conflicts default keep =="
H=$(newhome upd)
HOME=$H bash "$REPO/install.sh" </dev/null >/dev/null 2>&1
gm=$(ls "$(oc "$H")/global-memory/"*.md | head -1)
echo "MY PRIVATE NOTES" >"$gm"
echo "custom agent" >"$(oc "$H")/agents/coder.md"
rm "$(oc "$H")/commands/audit.md"
printf '\n\n\n\n\n\n' | HOME=$H bash "$REPO/update_script.sh" >"$WORK/upd.log" 2>&1
ok $? "exit 0"
ok "$([ "$(cat "$gm")" = "MY PRIVATE NOTES" ] && echo 0 || echo 1)" "global-memory file kept"
ok "$([ "$(cat "$(oc "$H")/agents/coder.md")" = "custom agent" ] && echo 0 || echo 1)" "custom agent kept on Enter"
ok "$([ -f "$(oc "$H")/commands/audit.md" ] && echo 0 || echo 1)" "missing command re-added"
printf '2\n' | HOME=$H bash "$REPO/update_script.sh" >/dev/null 2>&1
ok "$(cmp -s "$REPO/core/agents/coder.md" "$(oc "$H")/agents/coder.md" && echo 0 || echo 1)" "choice 2 overwrites agent"

echo "== doctor.sh: healthy install passes, problems fail =="
H=$(newhome doc)
HOME=$H bash "$REPO/install.sh" </dev/null >/dev/null 2>&1
HOME=$H bash "$(oc "$H")/scripts/doctor.sh" >"$WORK/doc.log" 2>&1
ok $? "healthy install: exit 0"
ok "$(grep -q '0 problem(s)' "$WORK/doc.log" && echo 0 || echo 1)" "healthy install: 0 problems"
ok "$(grep -q "CodeXen $V installed" "$WORK/doc.log" && echo 0 || echo 1)" "reports installed version"
cp -r "$(oc "$H")" "$WORK/doc-before"
rm "$(oc "$H")/agents/coder.md"; mkdir -p "$(oc "$H")/plugin"
printf '// check_context\n' >"$(oc "$H")/plugin/context-monitor.ts"
HOME=$H bash "$(oc "$H")/scripts/doctor.sh" >"$WORK/doc2.log" 2>&1
ok "$([ $? = 1 ] && echo 0 || echo 1)" "broken install: exit 1"
ok "$(grep -q 'agents/coder.md' "$WORK/doc2.log" && echo 0 || echo 1)" "names the missing file"
ok "$(grep -q 'monitor runs twice' "$WORK/doc2.log" && echo 0 || echo 1)" "detects double plugin load"
rm -rf "$(oc "$H")/plugin"; cp "$REPO/core/agents/coder.md" "$(oc "$H")/agents/"
ok "$(diff -r "$WORK/doc-before" "$(oc "$H")" >/dev/null && echo 0 || echo 1)" "doctor is read-only (changed nothing)"
H=$(newhome doc-old); HOME=$H bash "$REPO/install.sh" </dev/null >/dev/null 2>&1
rm "$(oc "$H")/.codexen-version" "$(oc "$H")/.codexen-manifest"
HOME=$H bash "$(oc "$H")/scripts/doctor.sh" >"$WORK/doc3.log" 2>&1
ok "$([ $? = 0 ] && grep -q 'before v0.11' "$WORK/doc3.log" && echo 0 || echo 1)" "pre-0.11 install: warning, not failure"

echo "== uninstall: only CodeXen files removed, yours kept =="
mine_home() {
  local h; h=$(newhome "$1"); HOME=$h bash "$REPO/install.sh" </dev/null >/dev/null 2>&1
  local o; o=$(oc "$h")
  printf -- '---\ndescription: mine\n---\nhi\n' >"$o/agents/my-agent.md"
  mkdir -p "$o/skills/my-skill"; echo "my skill" >"$o/skills/my-skill/SKILL.md"
  echo "my cmd" >"$o/commands/my-cmd.md"; echo "// my plugin" >"$o/plugins/mine.ts"
  node -e 'const f=process.argv[1],fs=require("fs"),o=JSON.parse(fs.readFileSync(f));o.model="me/m";o.agent["my-agent"]={mode:"subagent"};fs.writeFileSync(f,JSON.stringify(o,null,2))' "$o/opencode.json"
  echo "$h"
}
H=$(mine_home un); O=$(oc "$H")
cp -r "$O" "$WORK/un-before"
HOME=$H bash "$REPO/uninstall.sh" --dry-run </dev/null >"$WORK/un-dry.log" 2>&1
ok $? "dry-run exit 0"
ok "$(diff -r "$WORK/un-before" "$O" >/dev/null && echo 0 || echo 1)" "dry-run changed nothing"
ok "$(grep -q 'Would remove: agents/codexen.md' "$WORK/un-dry.log" && echo 0 || echo 1)" "dry-run lists CodeXen files"
HOME=$H bash "$REPO/uninstall.sh" </dev/null >"$WORK/un-eof.log" 2>&1
ok "$([ -f "$O/agents/codexen.md" ] && grep -q Cancelled "$WORK/un-eof.log" && echo 0 || echo 1)" "no --yes and no input = cancelled, nothing removed"
HOME=$H bash "$REPO/uninstall.sh" --yes </dev/null >"$WORK/un.log" 2>&1
ok $? "exit 0"
ok "$(grep -q '^Uninstall complete' "$WORK/un.log" && echo 0 || echo 1)" "ran to the end"
ok "$(ls -d "$H"/.config/opencode.backup-* >/dev/null 2>&1 && echo 0 || echo 1)" "backup made first"
left=$(cd "$O" && find agents skills commands plugins scripts -type f 2>/dev/null | sort | tr '\n' ' ')
ok "$([ "$left" = "agents/my-agent.md commands/my-cmd.md plugins/mine.ts skills/my-skill/SKILL.md " ] && echo 0 || echo 1)" "only your agent/skill/command/plugin left ($left)"
ok "$([ "$(jget "$O/opencode.json" model)" = me/m ] && [ "$(jget "$O/opencode.json" agent.my-agent.mode)" = subagent ] && echo 0 || echo 1)" "your opencode.json settings kept"
ok "$([ "$(jget "$O/opencode.json" agent.codexen)" = undefined ] && [ "$(jget "$O/opencode.json" permission)" = undefined ] && echo 0 || echo 1)" "CodeXen agents + default settings removed from opencode.json"
ok "$([ -f "$O/package.json" ] && echo 0 || echo 1)" "package.json kept (your plugin still there)"
ok "$([ -d "$O/global-memory" ] && echo 0 || echo 1)" "global-memory kept by default"
ok "$([ ! -e "$O/.codexen-version" ] && [ ! -e "$O/.codexen-manifest" ] && echo 0 || echo 1)" "install record removed"

echo "== uninstall: customised CodeXen file kept unless --remove-custom =="
H=$(mine_home un-custom); O=$(oc "$H")
echo "# my tweak" >>"$O/agents/coder.md"
HOME=$H bash "$REPO/uninstall.sh" --yes </dev/null >"$WORK/unc.log" 2>&1
ok "$([ -f "$O/agents/coder.md" ] && [ ! -f "$O/agents/codexen.md" ] && echo 0 || echo 1)" "customised agent kept, others removed"
ok "$([ "$(jget "$O/opencode.json" agent.coder.mode)" = subagent ] && echo 0 || echo 1)" "kept agent keeps its opencode.json entry"
ok "$([ "$(cat "$O/.codexen-manifest")" = "agents/coder.md" ] && echo 0 || echo 1)" "manifest now lists only the kept file"
HOME=$H bash "$REPO/uninstall.sh" --yes --remove-custom </dev/null >/dev/null 2>&1
ok "$([ ! -f "$O/agents/coder.md" ] && [ "$(jget "$O/opencode.json" agent.coder)" = undefined ] && echo 0 || echo 1)" "--remove-custom removes it + its config"

echo "== uninstall: clean install fully removed with --remove-memory =="
H=$(newhome un-all); HOME=$H bash "$REPO/install.sh" </dev/null >/dev/null 2>&1
mkdir -p "$(oc "$H")/plugin"; printf '// check_context\n' >"$(oc "$H")/plugin/context-monitor.ts"
HOME=$H bash "$REPO/uninstall.sh" --yes --remove-memory </dev/null >"$WORK/una.log" 2>&1
ok $? "exit 0"
ok "$([ -z "$(ls -A "$(oc "$H")")" ] && echo 0 || echo 1)" "nothing left ($(ls -A "$(oc "$H")" | tr '\n' ' '))"

echo "== uninstall: pre-0.11 install, older CodeXen file, JSONC config =="
H=$(newhome un-old); HOME=$H bash "$REPO/install.sh" </dev/null >/dev/null 2>&1; O=$(oc "$H")
rm "$O/.codexen-version" "$O/.codexen-manifest"
git -C "$REPO" show "$(git -C "$REPO" log --format=%H -- core/agents/coder.md | tail -1):core/agents/coder.md" >"$O/agents/coder.md" 2>/dev/null
printf '{\n  // mine\n  "theme": "x"\n}\n' >"$O/opencode.json"; cp "$O/opencode.json" "$WORK/un-jsonc"
HOME=$H bash "$REPO/uninstall.sh" --yes </dev/null >"$WORK/uno.log" 2>&1
ok $? "exit 0"
ok "$([ ! -f "$O/agents/coder.md" ] && echo 0 || echo 1)" "older unmodified CodeXen release removed (git history)"
ok "$(cmp -s "$WORK/un-jsonc" "$O/opencode.json" && grep -q 'not plain JSON' "$WORK/uno.log" && echo 0 || echo 1)" "JSONC opencode.json left as-is with a hint"

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
