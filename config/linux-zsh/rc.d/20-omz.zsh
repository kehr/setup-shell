# Oh My Zsh runs compinit; completion fragments load after this file.
export ZSH="$HOME/.oh-my-zsh"
if command -v starship >/dev/null 2>&1; then
  ZSH_THEME=""
else
  ZSH_THEME="robbyrussell"
fi
plugins=(git)
zstyle ':omz:update' mode disabled
source "$ZSH/oh-my-zsh.sh"
