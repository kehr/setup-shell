# shellcheck shell=bash
# shellcheck disable=SC1090,SC1091,SC2154
# Environment profile manager.
#
# A profile is a plain shell fragment at $ZSH_ENV_DIR/<name>.env.
# New shells auto-load only the profiles marked enabled in $ZSH_ENV_STATE_DIR.
# `envx on|off` changes the current shell and the persisted mark;
# `envx load|unload` changes only the current shell.

: "${ZSH_ENV_DIR:=$HOME/.config/zsh/env.d}"
: "${ZSH_ENV_STATE_DIR:=$ZSH_ENV_DIR/.enabled}"

# Space-delimited list of profiles loaded into this shell.
: "${_ENVX_LOADED:= }"

_envx_path() {
  printf '%s\n' "$ZSH_ENV_DIR/$1.env"
}

_envx_names() {
  # nullglob for the length of this function only. zsh aborts on a glob that
  # matches nothing, where bash -- which this file is linted as -- passes the
  # pattern through to the [ -e ] guard below. Without this, an empty env.d
  # turns `envx status` into an error instead of an empty list.
  setopt localoptions nullglob
  local _envx_f
  for _envx_f in "$ZSH_ENV_DIR"/*.env; do
    [ -e "$_envx_f" ] || continue
    _envx_f="${_envx_f##*/}"
    printf '%s\n' "${_envx_f%.env}"
  done
}

# Variable names a profile assigns, ignoring comments.
_envx_keys() {
  [ -r "$1" ] || return 0
  sed -n -E 's/^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=.*/\2/p' "$1"
}

_envx_is_loaded() {
  case "$_ENVX_LOADED" in
    *" $1 "*) return 0 ;;
    *) return 1 ;;
  esac
}

_envx_load() {
  local _envx_name="$1" _envx_file
  _envx_file="$(_envx_path "$_envx_name")"
  if [ ! -r "$_envx_file" ]; then
    printf 'envx: no such profile: %s\n' "$_envx_name" >&2
    return 1
  fi
  . "$_envx_file"
  _envx_is_loaded "$_envx_name" || _ENVX_LOADED="$_ENVX_LOADED$_envx_name "
}

_envx_unload() {
  local _envx_name="$1" _envx_file _envx_key
  _envx_file="$(_envx_path "$_envx_name")"
  if [ ! -r "$_envx_file" ]; then
    printf 'envx: no such profile: %s\n' "$_envx_name" >&2
    return 1
  fi
  while IFS= read -r _envx_key; do
    [ -n "$_envx_key" ] && unset "$_envx_key"
  done < <(_envx_keys "$_envx_file")
  _ENVX_LOADED="${_ENVX_LOADED// $_envx_name / }"
}

_envx_usage() {
  cat <<'USAGE'
usage: envx <command> [profile...]

  status            show every profile, its persisted mark and this shell's state
  on <profile>      load now and mark it for new shells
  off <profile>     unload now and unmark it
  load <profile>    load in this shell only
  unload <profile>  unload from this shell only
  list <profile>    print the variable names a profile sets
  edit <profile>    open it in $EDITOR
  path [profile]    print the profile file, or the profile directory
USAGE
  printf '\nprofiles live in %s\n' "$ZSH_ENV_DIR"
}

_envx_status() {
  local _envx_name _envx_mark _envx_here _envx_count
  printf '%-16s %-12s %-12s %s\n' profile "new shells" "this shell" vars
  for _envx_name in $(_envx_names); do
    if [ -e "$ZSH_ENV_STATE_DIR/$_envx_name" ]; then _envx_mark=enabled; else _envx_mark=disabled; fi
    if _envx_is_loaded "$_envx_name"; then _envx_here=loaded; else _envx_here=-; fi
    _envx_count="$(_envx_keys "$(_envx_path "$_envx_name")" | command grep -c . )"
    printf '%-16s %-12s %-12s %s\n' "$_envx_name" "$_envx_mark" "$_envx_here" "$_envx_count"
  done
}

envx() {
  local _envx_cmd="${1:-status}" _envx_name
  [ "$#" -gt 0 ] && shift

  case "$_envx_cmd" in
    status)
      _envx_status
      ;;
    on)
      [ "$#" -gt 0 ] || { _envx_usage; return 2; }
      for _envx_name in "$@"; do
        _envx_load "$_envx_name" || return 1
        mkdir -p "$ZSH_ENV_STATE_DIR" && : > "$ZSH_ENV_STATE_DIR/$_envx_name"
        printf 'envx: %s on (this shell and new shells)\n' "$_envx_name"
      done
      ;;
    off)
      [ "$#" -gt 0 ] || { _envx_usage; return 2; }
      for _envx_name in "$@"; do
        _envx_unload "$_envx_name" || return 1
        rm -f "$ZSH_ENV_STATE_DIR/$_envx_name"
        printf 'envx: %s off (this shell and new shells)\n' "$_envx_name"
      done
      ;;
    load)
      [ "$#" -gt 0 ] || { _envx_usage; return 2; }
      for _envx_name in "$@"; do
        _envx_load "$_envx_name" || return 1
        printf 'envx: %s loaded in this shell only\n' "$_envx_name"
      done
      ;;
    unload)
      [ "$#" -gt 0 ] || { _envx_usage; return 2; }
      for _envx_name in "$@"; do
        _envx_unload "$_envx_name" || return 1
        printf 'envx: %s unloaded from this shell only\n' "$_envx_name"
      done
      ;;
    list)
      [ "$#" -gt 0 ] || { _envx_usage; return 2; }
      for _envx_name in "$@"; do
        _envx_keys "$(_envx_path "$_envx_name")"
      done
      ;;
    edit)
      [ "$#" -gt 0 ] || { _envx_usage; return 2; }
      "${EDITOR:-vi}" "$(_envx_path "$1")"
      ;;
    path)
      if [ "$#" -gt 0 ]; then
        _envx_path "$1"
      else
        printf '%s\n' "$ZSH_ENV_DIR"
      fi
      ;;
    help|-h|--help)
      _envx_usage
      ;;
    *)
      printf 'envx: unknown command: %s\n' "$_envx_cmd" >&2
      _envx_usage
      return 2
      ;;
  esac
}

_envx_autoload() {
  # Same guard as _envx_names, and it matters more here: this runs on every
  # shell start, and a machine where nothing is enabled yet has an empty state
  # directory, so without it every new shell prints a glob error before the
  # first prompt.
  setopt localoptions nullglob
  local _envx_marker _envx_name
  for _envx_marker in "$ZSH_ENV_STATE_DIR"/*; do
    [ -e "$_envx_marker" ] || continue
    _envx_name="${_envx_marker##*/}"
    [ -r "$(_envx_path "$_envx_name")" ] && _envx_load "$_envx_name"
  done
}

_envx_complete() {
  local -a _envx_cmds
  _envx_cmds=(status on off load unload list edit path help)
  if [ "$CURRENT" -eq 2 ]; then
    compadd -- "${_envx_cmds[@]}"
  else
    # shellcheck disable=SC2046  # splitting is wanted: one candidate per line
    compadd -- $(_envx_names)
  fi
}

# This file is sourced from 05-env.zsh, which runs before 20-omz.zsh, and compdef
# only exists once compinit has run. Registering here would silently do nothing,
# so the compdef call lives in 30-completion.zsh instead.

_envx_autoload
