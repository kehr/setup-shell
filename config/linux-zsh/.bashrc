# Bash is retained as a fallback shell for this account.
# Interactive aliases, PATH additions and machine-local helpers now live in
# ~/.config/zsh/rc.d/. Start a new SSH session or run `exec zsh` to use them.

if [ -f /etc/bashrc ]; then
  . /etc/bashrc
fi
