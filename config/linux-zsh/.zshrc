# Interactive zsh configuration. Put settings in numbered rc.d fragments.
ZSH_CONFIG_DIR="${ZSH_CONFIG_DIR:-$HOME/.config/zsh}"

for _rc in "$ZSH_CONFIG_DIR"/rc.d/*.zsh(N); do
  source "$_rc"
done
unset _rc
