#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_DIR="$PROJECT_ROOT/config/linux-zsh"
TARGET_HOME="$HOME"
EXECUTE=0
BACKUP=0

usage() {
  cat <<'EOF'
Usage: install-linux-zsh.sh [--home DIR] [--dry-run] [--yes] [--backup]

Without --yes, print the migration plan and exit 3.
--backup saves differing existing files as <name>.bak.<UTC>.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --home) [[ $# -ge 2 ]] || { usage >&2; exit 2; }; TARGET_HOME="$2"; shift 2 ;;
    --dry-run) EXECUTE=0; shift ;;
    --yes) EXECUTE=1; shift ;;
    --backup) BACKUP=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

[[ "$TARGET_HOME" == /* && -d "$TARGET_HOME" ]] || { echo "Target home must be an existing absolute directory" >&2; exit 2; }
[[ "$(uname -s)" == Linux ]] || { echo "This installer supports Linux only" >&2; exit 2; }
[[ -r "$TARGET_HOME/.oh-my-zsh/oh-my-zsh.sh" ]] || { echo "Oh My Zsh is required" >&2; exit 2; }
for required in zsh fzf zoxide git; do
  command -v "$required" >/dev/null 2>&1 || { echo "Missing command: $required" >&2; exit 2; }
done
for plugin in /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
  [[ -r "$plugin" ]] || { echo "Missing plugin: $plugin" >&2; exit 2; }
done

echo "Target: $TARGET_HOME"
while IFS= read -r -d '' source_file; do
  relative="${source_file#"$SOURCE_DIR"/}"
  if [[ "$relative" == .zshrc || "$relative" == .bashrc ]]; then
    continue
  fi
  if [[ "$relative" == rc.d/90-local.zsh && -e "$TARGET_HOME/.config/zsh/$relative" ]]; then
    echo "Preserve: $TARGET_HOME/.config/zsh/$relative"
  else
    echo "Install: $TARGET_HOME/.config/zsh/$relative"
  fi
done < <(command find "$SOURCE_DIR" -type f ! -name '._*' ! -name .zshrc ! -name .bashrc -print0)
echo "Install: $TARGET_HOME/.bashrc (Bash fallback notice)"
echo "Install: $TARGET_HOME/.zshrc (last, after fragments)"
echo "Create: $TARGET_HOME/.config/zsh/env.d and .enabled with mode 700"
if [[ "$BACKUP" -eq 1 ]]; then
  echo "Backup differing existing files with a UTC suffix"
fi
[[ "$EXECUTE" -eq 1 ]] || exit 3

for file in "$SOURCE_DIR/.bashrc" "$SOURCE_DIR/.zshrc" "$SOURCE_DIR/env-manager.zsh" "$SOURCE_DIR"/rc.d/*.zsh; do
  if [[ "$file" == *.bashrc ]]; then
    command bash -n "$file"
  else
    command zsh -n "$file"
  fi
done

created_files=()
backup_targets=()
backup_files=()
created_dirs=()
stamp="$(command date -u +%Y%m%dT%H%M%SZ)"

rollback() {
  status=$?
  if [[ "$status" -ne 0 ]]; then
    for (( i=${#backup_targets[@]}-1; i>=0; i-- )); do
      command cp -p "${backup_files[i]}" "${backup_targets[i]}"
    done
    for file in "${created_files[@]}"; do command rm -f "$file"; done
    for (( i=${#created_dirs[@]}-1; i>=0; i-- )); do command rmdir "${created_dirs[i]}" 2>/dev/null || true; done
    echo "Installation failed; previous files restored" >&2
  fi
}
trap rollback EXIT

ensure_dir() {
  if [[ ! -d "$1" ]]; then
    command mkdir "$1"
    created_dirs+=("$1")
  fi
}

install_file() {
  source_file="$1"
  destination="$2"
  if [[ "$source_file" == "$SOURCE_DIR/rc.d/90-local.zsh" && -e "$destination" ]]; then
    echo "Preserved: $destination"
    return 0
  fi
  if [[ -L "$destination" ]]; then
    echo "Refusing to replace symlink: $destination" >&2
    return 1
  fi
  if [[ -e "$destination" ]]; then
    if command cmp -s "$source_file" "$destination"; then
      return 0
    fi
    if [[ "$BACKUP" -ne 1 ]]; then
      echo "Conflicting file (rerun with --backup): $destination" >&2
      return 1
    fi
    backup="$destination.bak.$stamp"
    [[ ! -e "$backup" ]] || { echo "Backup already exists: $backup" >&2; return 1; }
    command cp -p "$destination" "$backup"
    backup_targets+=("$destination")
    backup_files+=("$backup")
    echo "Backed up: $backup"
  else
    created_files+=("$destination")
  fi
  command install -m 644 "$source_file" "$destination"
}

ensure_dir "$TARGET_HOME/.config"
ensure_dir "$TARGET_HOME/.config/zsh"
ensure_dir "$TARGET_HOME/.config/zsh/rc.d"
ensure_dir "$TARGET_HOME/.config/zsh/env.d"
ensure_dir "$TARGET_HOME/.config/zsh/env.d/.enabled"
command chmod 700 "$TARGET_HOME/.config/zsh/env.d" "$TARGET_HOME/.config/zsh/env.d/.enabled"

while IFS= read -r -d '' source_file; do
  relative="${source_file#"$SOURCE_DIR"/}"
  if [[ "$relative" == .zshrc || "$relative" == .bashrc ]]; then
    continue
  fi
  install_file "$source_file" "$TARGET_HOME/.config/zsh/$relative"
done < <(command find "$SOURCE_DIR" -type f ! -name '._*' ! -name .zshrc ! -name .bashrc -print0)
install_file "$SOURCE_DIR/.bashrc" "$TARGET_HOME/.bashrc"
install_file "$SOURCE_DIR/.zshrc" "$TARGET_HOME/.zshrc"

command bash "$PROJECT_ROOT/scripts/verify-linux-zsh.sh" --home "$TARGET_HOME"
echo "Linux zsh layout installed"
