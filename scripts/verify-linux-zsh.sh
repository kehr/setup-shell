#!/usr/bin/env bash
set -uo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_DIR="$PROJECT_ROOT/config/linux-zsh"
TARGET_HOME="$HOME"
if [[ "${1:-}" == --home ]]; then
  [[ $# -ge 2 ]] || { echo "Usage: verify-linux-zsh.sh [--home DIR]" >&2; exit 2; }
  TARGET_HOME="$2"
  shift 2
fi
[[ $# -eq 0 && -d "$TARGET_HOME" ]] || { echo "Usage: verify-linux-zsh.sh [--home DIR]" >&2; exit 2; }

failures=0
pass() { echo "PASS $*"; }
fail() { echo "FAIL $*"; failures=$((failures + 1)); }

while IFS= read -r -d '' source_file; do
  relative="${source_file#"$SOURCE_DIR"/}"
  if [[ "$relative" == .zshrc || "$relative" == .bashrc ]]; then
    destination="$TARGET_HOME/$relative"
  else
    destination="$TARGET_HOME/.config/zsh/$relative"
  fi
  if [[ "$relative" == rc.d/90-local.zsh && -f "$destination" ]]; then
    pass "$destination is present (machine-local content is preserved)"
  elif [[ -f "$destination" ]] && command cmp -s "$source_file" "$destination"; then
    pass "$destination matches the managed file"
  else
    fail "$destination differs or is missing"
  fi
  if [[ "$relative" == .bashrc ]]; then
    command bash -n "$destination" || fail "$destination does not parse"
  else
    command zsh -n "$destination" || fail "$destination does not parse"
  fi
done < <(command find "$SOURCE_DIR" -type f ! -name '._*' -print0)

for directory in "$TARGET_HOME/.config/zsh/env.d" "$TARGET_HOME/.config/zsh/env.d/.enabled"; do
  if [[ -d "$directory" && "$(command stat -c %a "$directory")" == 700 ]]; then
    pass "$directory mode is 700"
  else
    fail "$directory must have mode 700"
  fi
done

for file in "$TARGET_HOME"/.config/zsh/env.d/*.env; do
  [[ -e "$file" ]] || continue
  [[ "$(command stat -c %a "$file")" == 600 ]] || fail "$file must have mode 600"
done

run_zsh() {
  command env -i HOME="$TARGET_HOME" PATH=/usr/bin:/bin TERM=xterm-256color \
    ZSH_CACHE_DIR="$TARGET_HOME/.cache/oh-my-zsh" zsh -ic "$1"
}

if stderr_output="$(run_zsh 'exit' 2>&1 >/dev/null)"; then
  if [[ -z "$stderr_output" ]]; then pass "interactive zsh starts silently"; else fail "interactive zsh stderr: ${stderr_output%%$'\n'*}"; fi
else
  fail "interactive zsh exits with an error: ${stderr_output%%$'\n'*}"
fi

if ! runtime="$(run_zsh 'whence -w cat bat envx z; print -r -- ${_comps[envx]}; envx status' 2>&1)"; then
  fail "interactive zsh runtime check exits with an error"
fi
for expected in 'cat: command' 'bat: command' 'envx: function' 'z: function' '_envx_complete'; do
  if command grep -Fq "$expected" <<< "$runtime"; then pass "$expected"; else fail "$expected missing"; fi
done

echo "$failures failure(s)"
exit "$failures"
