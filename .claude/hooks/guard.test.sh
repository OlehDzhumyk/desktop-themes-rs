#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# shellcheck disable=SC2016  # the commands under test are literal strings
# Table test for guard.sh: `.claude/hooks/guard.test.sh`. Prints failures, exits 1 on any.
set -u
here=$(cd "$(dirname "$0")" && pwd)
export CLAUDE_PROJECT_DIR=${CLAUDE_PROJECT_DIR:-$(cd "$here/../.." && pwd)}
fail=0
t() { # expected-exit command
  local want=$1 cmd=$2 got
  got=$(jq -n --arg c "$cmd" '{tool_input:{command:$c}}' | "$here/guard.sh" >/dev/null 2>&1; echo $?)
  [ "$got" = "$want" ] || { echo "FAIL (want $want, got $got): $cmd"; fail=1; }
}
t 2 'pkill -f gnome-shell'
t 2 'cd x && killall deskd'
t 2 'ssh host '"'"'pkill foo'"'"
t 2 'pgrep -f deskd | xargs kill'
t 2 'dconf write /org/gnome/desktop/interface/font-name "x"'
t 2 'gsettings set org.gnome.desktop.interface gtk-theme Adwaita'
t 2 'themes apply macos'
t 2 'git push origin main'
t 2 'git -C ~/Developer/x push'
t 2 'cd a; git push --force'
t 2 'git push'
t 2 'git push origin HEAD'
t 2 'git push origin chore/x main'
t 2 'git push --force origin chore/x'
t 2 'git push -f origin chore/x'
t 2 'git push origin +chore/x'
t 2 'git push origin chore/x:main'
t 2 'git push origin :chore/x'
t 2 'git push --delete origin chore/x'
t 2 'git push --mirror origin'
t 2 'git push --all origin'
t 2 'git push --tags origin'
t 2 'git push origin v1.0.0'
t 2 'git push origin refs/tags/v1'
t 2 'git push --no-verify origin chore/x'
t 2 'OWNER_PUSH=1 git push origin chore/x'
t 2 'git -c remote.origin.mirror=true push origin chore/x'
t 2 'git push laptop chore/x'
t 2 'git push origin chore/x && git push origin main'
t 0 'git push origin chore/x'
t 0 'git push -u origin feat/a-b daily/2026-12-23'
t 0 'DCONF_PROFILE=/tmp/x/profile dconf write /a/b 1'
t 0 'XDG_CONFIG_HOME=$(mktemp -d) gsettings set a b c'
t 0 'GSETTINGS_BACKEND=memory gsettings set a b c'
t 0 'tools/headless/run.sh dconf write /a/b 1'
t 0 'themes apply macos --dry-run'
t 0 'git commit -m "explain why pkill is banned"'
t 0 'git status && git log --oneline'
t 0 'grep -rn pkill scripts'
t 0 'cargo test --workspace'
t 0 'echo push'
t 2 'git -C /tmp/r push origin fix/y'
t 2 $'cd /x\ngit push origin main'
t 2 $'git status\ngit push --no-verify origin main'
t 2 $'export OWNER_PUSH=1\ngit push origin chore/x'
t 2 'timeout 60 git push origin main'
t 2 'for b in main; do git push origin $b; done'
t 2 'if true; then git push origin main; fi'
t 2 '{ git push origin main; }'
t 2 '! git push origin main'
t 2 'nohup git push origin main'
t 2 'echo main | xargs git push origin'
t 2 '/usr/bin/git push origin main'
t 2 'env -u X git push origin main'
t 2 'git --git-dir /x/.git push origin main'
t 2 'gh release create v1.0.0 --generate-notes'
t 2 'gh pr merge 5 --squash --delete-branch'
t 2 'gh pr merge 5 --admin --squash'
t 2 'gh api -X DELETE repos/o/r/git/refs/heads/chore/x'
t 0 'git push origin chore/x 2>/dev/null'
t 0 'git push origin chore/x > /tmp/log 2>&1'
t 0 'git push -q origin "chore/x"'
t 0 'git push origin -u chore/x'
t 0 $'git push \\\n -u origin chore/x'
t 0 'git push origin fix/y 2>&1 | tail -3'
t 0 'gh pr merge 5 --squash --match-head-commit abc123'
t 0 'gh api repos/o/r/git/refs'
t 2 'bash -lc "git push --no-verify origin main"'
t 2 "bash -c 'git push origin main'"
t 2 'eval "git push origin main"'
t 2 'GIT_SSH_COMMAND="ssh -i k" git push --no-verify origin main'
t 2 'timeout -k 5 60 git push origin main'
t 2 'sudo -E git push origin main'
t 2 'git -c user.name="A B" push origin main'
t 2 $'cd /x\ngh release create v1'
t 2 $'git fetch\ngh pr merge 5 --squash --delete-branch'
t 2 $'git fetch\ngh pr merge 5 --admin --merge'
t 2 $'cd /x\ngh api -X DELETE repos/o/r/git/refs/heads/chore/x'
t 2 'gh -R o/r release create v1'
t 2 'gh pr -R o/r merge 5 -d'
t 2 'gh pr merge 5 -sd'
t 2 'gh api repos/o/r/releases -f tag_name=v1'
t 0 $'gh pr merge 5 --squash\ngit branch -d chore/x'
t 0 'gh pr create --title t --body '"'"'Allow `git push` for work branches'"'"
t 0 'git --no-pager stash push -m wip'
t 0 "git push origin 'chore/x'"
t 0 'GIT_TERMINAL_PROMPT=0 git push origin chore/x'
t 0 'gh api repos/o/r/git/refs | cut -d/ -f3'
t 0 'ssh host "git status"'
t 2 'bash -lc "gh release create v1.0.0 --generate-notes"'
t 2 "bash -c 'gh release create v1'"
t 2 'bash -lc "gh pr merge 5 --squash --delete-branch"'
t 2 "bash -lc 'gh pr merge 5 --admin'"
t 2 'bash -lc "cd /x && gh pr merge 5 --squash --delete-branch"'
t 0 'bash -lc "gh pr view 5"'
# every command is checked, not only the first line
t 2 $'true\npkill foo'
t 2 'true; killall deskd'
t 2 'true && pkill foo'
t 2 'echo $(pkill foo)'
t 2 $'for p in a; do\n  pkill "$p"\ndone'
t 2 'if true; then killall deskd; fi'
t 2 '/usr/bin/pkill foo'
t 2 $'true\ngsettings set a b c'
t 2 'true; gsettings reset a b'
t 2 'true && dconf write /a/b 1'
t 2 'echo $(dconf reset -f /)'
t 2 'true || themes apply macos'
t 2 $'cd x\ntarget/debug/themes reset'
t 2 $'bash -c \'\ncd x\ngsettings set a b c\''
t 2 $'gsettings \\\n set a b c'
# isolation covers its own command; export carries it on
t 2 $'tools/headless/run.sh true\ngsettings set a b c'
t 2 'XDG_CONFIG_HOME=/tmp/x true; gsettings set a b c'
t 2 'GSETTINGS_BACKEND=memory true && dconf write /a/b 1'
t 0 $'export XDG_CONFIG_HOME=/tmp/x\ngsettings set a b c'
t 0 'export GSETTINGS_BACKEND=memory; gsettings set a b c'
t 0 'tools/headless/run.sh sh -c "gsettings set a b c; gsettings set d e f"'
t 0 $'cd x\nDCONF_PROFILE=/tmp/x/profile dconf write /a/b 1'
t 0 $'true\nthemes apply macos --dry-run'
t 0 $'git status\ngrep -rn pkill scripts'
t 0 $'cargo build\ngsettings get a b\ndconf read /a/b'
t 0 'echo themes; cargo test -p themes'
# from review: quoted parts in an assignment, subshells, comments, searches, dconf
t 2 'PATH="$PWD/bin":$PATH pkill foo'
t 2 'PATH="$PWD/bin":$PATH dconf write /a/b 1'
t 2 'PATH="$PWD/bin":$PATH themes apply macos'
t 2 '(XDG_CONFIG_HOME=/tmp/x true; gsettings set a b c)'
t 2 $'tools/headless/run.sh true # don\'t worry\ngsettings set a b c'
t 2 'GSETTINGS_BACKEND=memory dconf write /a/b 1'
t 2 'grep x f; pkill foo'
t 2 'grep x "$(pkill foo)"'
t 2 $'grep x <<EOF\nit\'s\nEOF\npkill foo'
t 0 "grep -rn 'pkill' ."
t 0 'grep -rnE "pkill|killall" scripts'
t 0 "rg -n 'themes reset' docs"
t 0 'command -v pkill'
t 0 'git grep -n "gsettings set" -- tools'
t 0 '{ export XDG_CONFIG_HOME=/tmp/x; gsettings set a b c; }'
t 0 $'true # pkill foo\necho ok'
t 0 'XDG_CONFIG_HOME=$(mktemp -d) gsettings set a b c && echo $((1 + 2))'
t 2 $'cat <<EOF\nit\'s\nEOF\ngit commit -m \'fix #12\'; pkill foo'
t 2 $'echo $\'it\\\'s # x\'; gsettings set a b c'
t 2 $'(export XDG_CONFIG_HOME=/tmp/x; true)\ngsettings set a b c'
t 2 '(cd x && export XDG_CONFIG_HOME=/tmp/x && make test); themes apply macos'
t 2 'GSETTINGS_BACKEND=memory themes apply macos'
t 0 '(export XDG_CONFIG_HOME=/tmp/x; gsettings set a b c)'
t 0 "if grep -q 'pkill' f; then echo y; fi"
t 0 "! grep -rn 'pkill' ."
t 0 "git -C x grep 'pkill'"
# experimental themes need --yes (fixture: no bundled theme is experimental)
fx=$(mktemp -d)
mkdir -p "$fx/themes/glass" "$fx/themes/plain"
echo 'EXPERIMENTAL="yes"' >"$fx/themes/glass/theme.conf"
echo 'EXPERIMENTAL=false' >"$fx/themes/plain/theme.conf"
project=$CLAUDE_PROJECT_DIR
export CLAUDE_PROJECT_DIR=$fx
t 2 'tools/headless/run.sh themes apply glass'
t 2 $'tools/headless/run.sh themes apply glass\necho --yes'
t 2 $'tools/headless/run.sh themes apply plain\ntools/headless/run.sh themes apply glass'
t 2 '(tools/headless/run.sh themes apply plain; tools/headless/run.sh themes apply glass)'
t 2 'x=$(tools/headless/run.sh themes apply plain; tools/headless/run.sh themes apply glass)'
t 0 'tools/headless/run.sh themes apply glass --yes'
t 0 'tools/headless/run.sh themes apply plain'
export CLAUDE_PROJECT_DIR=$project
rm "$fx/themes/glass/theme.conf" "$fx/themes/plain/theme.conf"
rmdir "$fx/themes/glass" "$fx/themes/plain" "$fx/themes" "$fx"
[ $fail = 0 ] && echo "guard tests: ok"
exit $fail
