# Keep PATH unique and add user directories only when they exist.
typeset -U path PATH
_path_candidates=()
for _path_dir in "$HOME/.local/bin" "$HOME/bin"; do
  [[ -d "$_path_dir" ]] && _path_candidates+=("$_path_dir")
done
path=("${_path_candidates[@]}" "${path[@]}")
_path_kept=()
for _path_dir in "${path[@]}"; do
  [[ -d "$_path_dir" ]] && _path_kept+=("$_path_dir")
done
path=("${_path_kept[@]}")
unset _path_candidates _path_kept _path_dir
