# Preserve the interactive Bash aliases and keep cat, grep and find native.
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'

if command -v eza >/dev/null 2>&1; then
  alias ls='eza --group-directories-first --icons'
  alias ll='eza -lh --group-directories-first --icons --git'
  alias la='eza -lah --group-directories-first --icons --git'
  alias lt='eza --tree --level=2 --icons'
else
  alias ll='ls -lh'
  alias la='ls -lah'
  alias lt='find . -maxdepth 2 -print'
fi

alias zshconfig='${EDITOR:-vi} "$ZSH_CONFIG_DIR/rc.d"'
alias zshreload='exec zsh'
