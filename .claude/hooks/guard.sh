#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Claude Code PreToolUse hook for Bash. Exit 2 (stderr is shown to the agent) blocks a command;
# exit 0 allows everything else. A seatbelt for the mechanical cases of AGENTS.md "Ways to hurt
# yourself", not a security boundary. Blocks:
#   * pkill / killall / pgrep|kill (kill by pattern)
#   * dconf write|reset|load, gsettings set|reset, `themes apply|reset` unless the command is
#     visibly isolated (tools/headless/run.sh, GSETTINGS_BACKEND=memory, or DCONF_PROFILE /
#     XDG_CONFIG_HOME pointing into a temp dir); `themes apply --dry-run` is fine
#   * git push, except `git push [-u] origin <work-branch>...`; OWNER_PUSH (the maintainer's
#     override of .githooks/pre-push)
#   * gh release changes, gh api writes to refs, gh pr merge --admin|--auto|--delete-branch
#   * `themes apply <experimental theme>` without --yes (ADR 0006)
# Needs jq or python3 to read the hook JSON; without either it warns and allows.
set -u

input=$(cat)
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
elif command -v python3 >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | python3 -I -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))' 2>/dev/null)
else
  echo "guard.sh: neither jq nor python3 found; command not checked" >&2
  exit 0
fi
[ -n "$cmd" ] || exit 0

block() { printf 'BLOCKED by .claude/hooks/guard.sh: %s\n' "$1" >&2; exit 2; }

# A command word: after start, a new line, a separator, an opening quote or $(; then optional shell
# keywords, sudo/env/VAR=x and a directory path. Text that looks like a command at such a place (a
# heredoc line, a quoted string) is blocked too: pass such text with a file (`git commit -F`).
q="'"
nl=$'\n'
kw='((then|do|else|elif|if|while|nohup|xargs|[{]|!|timeout([[:space:]]+-[a-zA-Z]+[[:space:]]+[^[:space:]]+)*[[:space:]]+[^[:space:]]+)[[:space:]]+)*'
val="(\"[^\"]*\"|${q}[^${q}]*${q}|[^[:space:]\"${q}])*"
sep="(^|[${nl};&|(\`\"${q}]|[\$][(])[[:space:]]*"
pre="${kw}((sudo|env|command|exec|time)([[:space:]]+-u[[:space:]]+[^[:space:]]+|[[:space:]]+-[a-zA-Z]+)*[[:space:]]+|[A-Za-z_][A-Za-z0-9_]*=${val}[[:space:]]+)*${kw}([^[:space:];&|\"${q}]*/)?"
cp="$sep$pre"
# join continued lines
joined=${cmd//\\$'\n'/ }

# 1. kill by pattern
re_kill="${cp}(pkill|killall)([[:space:];&|)\"${q}]|\$)"
re_pgrep_pipe='pgrep[^|]*[|][^|]*kill'
re_kill_subst='kill[[:space:]][^|;]*[$][(][[:space:]]*pgrep'
kill_msg="never kill by pattern (pkill, killall, pgrep|kill). Kill only a PID you spawned and recorded."
if [[ $joined =~ $re_pgrep_pipe ]] || [[ $joined =~ $re_kill_subst ]]; then
  block "$kill_msg"
fi
# a search for the words is not a command (one line, nothing substituted)
re_search="^[[:space:]]*${kw}(grep|rg|git([[:space:]]+-C[[:space:]]+[^[:space:]]+)?[[:space:]]+grep|command[[:space:]]+-[vV])[[:space:]]"

# One command per record: split at new lines, ; & | that are outside quotes and ( ).
split() {
  printf '%s\n' "$1" | sed -E 's/[0-9]*>&[0-9]+//g; s/&>/>/g' | awk -v q="$q" '
    { text = text $0 "\n" }
    END {
      quote = ""; depth = 0
      for (i = 1; i <= length(text); i++) {
        c = substr(text, i, 1)
        if (c == "\\" && quote != q) { out = out c substr(text, ++i, 1); continue }
        if (quote != "") { if (c == quote) quote = "" }
        else if (c == q || c == "\"") quote = c
        else if (c == "#" && (i == 1 || index(" \t\n;&|(", substr(text, i - 1, 1)))) {
          printf "%s%c", out, 1; out = c
          while (i < length(text) && substr(text, i + 1, 1) != "\n") out = out substr(text, ++i, 1)
          printf "%s%c", out, 1; out = ""
          continue
        }
        else if (c == "(" && (depth > 0 || substr(text, i - 1, 1) == "$")) depth++
        else if (c == ")" && depth > 0) depth--
        else if (depth == 0 && index("\n;&|()", c)) {
          printf "%s%c", out, 1; out = ""
          if (c == ")") printf ")%c", 1
          continue
        }
        out = out c
      }
      printf "%s%c", out, 1
    }'
}

# 2. live session writes and experimental themes (ADR 0006), checked for each command. An isolation
# marker covers its own command; only `export` carries it to the commands after it. In the
# isolated harness, give several commands as `run.sh bash -c '...'`, not as a heredoc.
tmpdirs='(/tmp/|/var/tmp/|[$]TMPDIR|[$][{]TMPDIR|[$][(]mktemp|headless)'
re_dir="(DCONF_PROFILE|XDG_CONFIG_HOME)=[^[:space:]]*$tmpdirs"
re_mem="GSETTINGS_BACKEND=memory" # isolates GSettings only, not dconf or themes
re_export="^[[:space:]]*${kw}export[[:space:]]"
re_dconf="${cp}dconf[[:space:]]+(write|reset|load)"
re_gset="${cp}gsettings[[:space:]]+(set|reset|reset-recursively)"
re_themes="${cp}(themes|theme)[[:space:]]+(apply|reset)([[:space:];&|)\"${q}]|\$)"
# not tied to command position: also catches `tools/headless/run.sh themes apply ...`
re_apply="(^|[[:space:]/])(themes|theme)[[:space:]]+apply[[:space:]]+([^;&|)${nl}]*)"
dir_on=0 mem_on=0
while IFS= read -r -d $'\001' seg; do
  # `export` ends with its subshell
  [[ $seg == ")" ]] && { dir_on=0 mem_on=0; continue; }
  if [[ $seg =~ $re_search ]] && [[ $seg != *$nl* && $seg != *'$('* && $seg != *'`'* ]]; then
    continue
  fi
  [[ $seg =~ $re_kill ]] && block "$kill_msg"
  dir=$dir_on mem=$mem_on
  [[ $seg =~ $re_dir || $seg == *tools/headless/run.sh* ]] && dir=1
  [[ $seg =~ $re_mem ]] && mem=1
  if [ $dir = 0 ]; then
    if [[ $seg =~ $re_dconf ]]; then
      block "dconf writes touch the live session. Prefix with an isolated DCONF_PROFILE/XDG_CONFIG_HOME in a temp dir, or use tools/headless/run.sh."
    fi
    if [ $mem = 0 ] && [[ $seg =~ $re_gset ]]; then
      block "gsettings writes touch the live session. Use GSETTINGS_BACKEND=memory, an isolated environment, or tools/headless/run.sh."
    fi
    if [[ $seg =~ $re_themes ]] && [[ $seg != *--dry-run* ]]; then
      block "themes apply/reset changes the live desktop. Run it only inside the isolated harness (tools/headless/run.sh) or with --dry-run."
    fi
  fi
  if [[ $seg =~ $re_export ]]; then
    [[ $seg =~ $re_dir ]] && dir_on=1
    [[ $seg =~ $re_mem ]] && mem_on=1
  fi
  rest=$seg
  while [[ $rest =~ $re_apply ]]; do
    match=${BASH_REMATCH[0]} args=${BASH_REMATCH[3]}
    rest=${rest#*"$match"}
    yes=0 id=""
    for w in $args; do
      w=${w//[\"\']/}
      case "$w" in --yes|-y) yes=1 ;; -*) ;; *) [ -z "$id" ] && id=$w ;; esac
    done
    conf="${CLAUDE_PROJECT_DIR:-$PWD}/themes/$id/theme.conf"
    if [ -n "$id" ] && [ "$yes" = 0 ] && [ -f "$conf" ] && grep -qiE "^[[:space:]]*EXPERIMENTAL=[[:space:]]*[\"']?(true|yes|1)|ЕКСПЕРИМЕНТАЛЬН|експериментальн" "$conf"; then
      block "theme '$id' is EXPERIMENTAL (ADR 0006). Ask the user first, and only then add --yes."
    fi
  done
done < <(split "$joined")

# 3. git push and owner-only gh actions. Every line and every command of a list is checked alone,
# also behind a shell keyword or a prefix command.
lead="^[[:space:]]*${kw}((sudo|env|command|exec|time)([[:space:]]+-u[[:space:]]+[^[:space:]]+|[[:space:]]+-[a-zA-Z]+)*[[:space:]]+|[A-Za-z_][A-Za-z0-9_]*=${val}[[:space:]]+)*${kw}([^[:space:]]*/)?"
gopt="([[:space:]]+(-[Cc][[:space:]]+([^[:space:]]*\"[^\"]*\"|[^[:space:]]+)|--(git-dir|work-tree|namespace)[[:space:]]+[^[:space:]]+|--[a-z-]+(=[^[:space:]]+)?|-[A-Za-z]))*"
re_push="${lead}git${gopt}[[:space:]]+push([[:space:]]|\$)"
# a push handed to another shell as a string
re_wrap="${lead}((bash|sh|zsh)([[:space:]]+-[a-zA-Z]+)*[[:space:]]+-[a-zA-Z]*c|eval|ssh)[[:space:]].*git[[:space:]].*push"
re_wrapgh="${lead}((bash|sh|zsh)([[:space:]]+-[a-zA-Z]+)*[[:space:]]+-[a-zA-Z]*c|eval|ssh)[[:space:]].*gh[[:space:]]+(release[[:space:]]+(create|delete|edit|upload)|pr[[:space:]]+merge[[:space:]].*(--admin|--delete-branch|--auto|[[:space:]]-d))"
opt='([[:space:]]+(-u|--set-upstream|-q|--quiet|--dry-run))*'
ref='(feat|fix|chore|docs|build|ci|daily|task)/[A-Za-z0-9._/-]+'
re_ok="^[[:space:]]*(GIT_TERMINAL_PROMPT=0[[:space:]]+)?git[[:space:]]+push${opt}[[:space:]]+origin${opt}([[:space:]]+(${ref}|\"${ref}\"|${q}${ref}${q}))+[[:space:]]*\$"
gh="${lead}gh([[:space:]]+(-R|--repo)[[:space:]]+[^[:space:]]+)?"
repo='([[:space:]]+(-R|--repo)[[:space:]]+[^[:space:]]+)?'
re_release="${gh}[[:space:]]+release${repo}[[:space:]]+(create|delete|delete-asset|edit|upload)"
re_merge="${gh}[[:space:]]+pr${repo}[[:space:]]+merge([[:space:]].*)?[[:space:]](--admin|--delete-branch|--auto|-[a-z]*d[a-z]*)([[:space:]=\"${q}]|\$)"
re_api="${gh}[[:space:]]+api[[:space:]].*(git/refs|/releases)"
re_write='[[:space:]](-X|--method|-f|-F|--field|--raw-field|--input)'
# drop redirections, then one command per line
plain=$(printf '%s\n' "$joined" | sed -E 's/[0-9]*>&[0-9]+//g; s/(&|[0-9]*)>>?[[:space:]]*[^[:space:];&|()]+//g' | tr ';&|()' '\n\n\n\n\n')
pushes=0
while IFS= read -r seg; do
  if [[ $seg =~ $re_wrap ]] || [[ $seg =~ $re_wrapgh ]]; then
    block "do not hand git push or owner-only gh actions to another shell; run them directly."
  fi
  if [[ $seg =~ $re_push ]]; then
    pushes=1
    if ! [[ $seg =~ $re_ok ]]; then
      block "agents push only work branches: git push [-u] origin feat|fix|chore|docs|build|ci|daily|task/<name>. No main, force, delete, tags, --mirror, --all, -C or other options."
    fi
  fi
  if [[ $seg =~ $re_release ]] || [[ $seg =~ $re_merge ]] || { [[ $seg =~ $re_api ]] && [[ $seg =~ $re_write ]]; }; then
    block "releases, ref changes, --admin, --auto and branch deletion on GitHub are for the maintainer."
  fi
done <<<"$plain"
if [ $pushes = 1 ] && [[ $cmd == *OWNER_PUSH=* ]]; then
  block "OWNER_PUSH is for the maintainer only."
fi

exit 0
