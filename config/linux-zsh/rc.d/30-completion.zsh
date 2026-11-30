# Register line editing helpers after compinit and before highlighting.
if [[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
fi
if [[ -t 0 ]] && command -v fzf >/dev/null 2>&1; then
  source <(fzf --zsh)
fi
if (( $+functions[compdef] && $+functions[_envx_complete] )); then
  compdef _envx_complete envx
fi
