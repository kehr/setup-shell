# Starship is optional; Oh My Zsh supplies the prompt when it is absent.
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi
