#!/usr/bin/env bash
#
# setup-shell v1.0.0
# 一键现代终端环境配置脚本
#
# 安装: Homebrew + Oh My Zsh + starship/eza/bat/fzf/zoxide/ripgrep/fd/git-delta/lazygit/tmux
# 配置: 覆盖 ls->eza / cat->bat、git-delta 设为全局、zsh 设为默认 shell
#
# 特性:
#   - 幂等: 可重复运行,不会重复写入
#   - 安全: 修改 ~/.zshrc 前自动备份
#   - 干净: ~/.zshrc 用标记块管理,不污染你已有的自定义内容
#
# 用法:
#   bash setup-shell.sh           # 正常安装
#   bash setup-shell.sh --help    # 显示帮助
#   bash setup-shell.sh --dry-run # 预览将要执行的操作
#
set -uo pipefail

VERSION="1.0.0"

# 模式标记
DRY_RUN=0

# ─────────────────────────── 参数解析 ───────────────────────────
for arg in "$@"; do
  case "$arg" in
    --help|-h)
      cat <<'EOF'
Usage: bash setup-shell.sh [OPTIONS]

一键配置现代 macOS/Linux 终端开发环境。

Options:
  --help, -h      显示本帮助信息
  --dry-run       预览将要执行的操作(不实际安装)
  --version, -v   显示版本号

安装内容:
  - Homebrew (包管理器)
  - Oh My Zsh (Zsh 框架)
  - starship (提示符)
  - eza (ls 替代,带图标)
  - bat (cat 替代,带语法高亮)
  - fzf (模糊查找)
  - zoxide (智能目录跳转)
  - ripgrep (grep 替代)
  - fd (find 替代)
  - git-delta (git diff 美化)
  - lazygit (TUI Git 客户端)
  - tmux (终端复用器)
  - JetBrainsMono Nerd Font (图标字体)

配置:
  - ls -> eza, cat -> bat
  - git-delta 设为全局 pager
  - zsh 设为默认 shell

运行后请执行:
  exec zsh

项目主页: https://github.com/kehr/setup-shell
EOF
      exit 0
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    --version|-v)
      echo "setup-shell v${VERSION}"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Run 'bash setup-shell.sh --help' for usage." >&2
      exit 1
      ;;
  esac
done

# ─────────────────────────── 输出辅助 ───────────────────────────
c_reset=$'\033[0m'; c_blue=$'\033[34m'; c_green=$'\033[32m'
c_yellow=$'\033[33m'; c_red=$'\033[31m'; c_bold=$'\033[1m'
info() { printf "%s\n" "${c_blue}${c_bold}==>${c_reset} $*"; }
ok()   { printf "%s\n" "${c_green}  ✓${c_reset} $*"; }
warn() { printf "%s\n" "${c_yellow}  ⚠${c_reset} $*"; }
err()  { printf "%s\n" "${c_red}${c_bold}  ✗ $*${c_reset}" >&2; }
die()  { err "$*"; exit 1; }

# dry-run 模式下的提示
dry_info() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf "%s\n" "${c_yellow}  [DRY-RUN] 将执行: $*${c_reset}"
  fi
}

# ─────────────────────────── 0. 环境检查 ───────────────────────────
info "检查运行环境"
OS="$(uname -s)"
case "$OS" in
  Darwin) ok "macOS 环境" ;;
  Linux)  warn "Linux 环境(脚本主要面向 macOS,Linux 上 brew/chsh 行为可能略有差异,继续)" ;;
  *)      die "不支持的系统: $OS" ;;
esac

if [[ "$DRY_RUN" -eq 1 ]]; then
  info "DRY-RUN 模式: 仅预览,不实际执行任何修改"
  echo ""
fi

# ─────────────────────────── 1. Homebrew ───────────────────────────
info "检查 / 安装 Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "通过官方脚本安装 Homebrew"
  else
    warn "未检测到 Homebrew,开始安装(可能需要输入密码)"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" \
      || die "Homebrew 安装失败"
    # 安装后把 brew 加入当前会话 PATH
    for p in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
      [[ -x "$p" ]] && eval "$("$p" shellenv)" && break
    done
  fi
else
  ok "Homebrew 已安装"
fi

if [[ "$DRY_RUN" -eq 0 ]]; then
  command -v brew >/dev/null 2>&1 || die "brew 仍不可用,请重开终端后重跑脚本"
fi
BREW_PREFIX="$(brew --prefix 2>/dev/null || echo '/opt/homebrew')"
ok "Homebrew 就绪 ($BREW_PREFIX)"

# 把 brew shellenv 持久化进 ~/.zprofile(幂等)
ZPROFILE="$HOME/.zprofile"
BREW_LINE="eval \"\$($BREW_PREFIX/bin/brew shellenv)\""
if [[ ! -f "$ZPROFILE" ]] || ! grep -qF "brew shellenv" "$ZPROFILE" 2>/dev/null; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "将 brew shellenv 写入 ~/.zprofile"
  else
    printf "\n# Homebrew\n%s\n" "$BREW_LINE" >> "$ZPROFILE"
    ok "已将 brew shellenv 写入 ~/.zprofile"
  fi
else
  ok "~/.zprofile 已包含 brew shellenv"
fi

# ─────────────────────────── 2. 安装 CLI 工具 ───────────────────────────
info "安装 CLI 工具(已安装的会自动跳过)"
FORMULAE=(
  starship zsh-autosuggestions zsh-syntax-highlighting
  fzf zoxide eza bat ripgrep fd git-delta lazygit tmux
)
if [[ "$DRY_RUN" -eq 1 ]]; then
  dry_info "brew install ${FORMULAE[*]}"
else
  brew install "${FORMULAE[@]}" || warn "部分 formula 安装可能失败,请看上方输出"
  ok "CLI 工具安装完成"
fi

# Nerd Font(eza/starship 的图标需要;失败不阻断)
info "安装 Nerd Font(图标显示需要;装完记得在终端里把字体设为 JetBrainsMono Nerd Font)"
if [[ "$DRY_RUN" -eq 1 ]]; then
  dry_info "brew install --cask font-jetbrains-mono-nerd-font"
else
  brew install --cask font-jetbrains-mono-nerd-font 2>/dev/null \
    && ok "已安装 JetBrainsMono Nerd Font" \
    || warn "Nerd Font 安装跳过/失败,可稍后手动: brew install --cask font-jetbrains-mono-nerd-font"
fi

# ─────────────────────────── 3. Oh My Zsh ───────────────────────────
info "检查 / 安装 Oh My Zsh"
if [[ -d "$HOME/.oh-my-zsh" ]]; then
  ok "Oh My Zsh 已存在"
else
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "安装 Oh My Zsh (RUNZSH=no CHSH=no KEEP_ZSHRC=yes)"
  else
    # KEEP_ZSHRC=yes: 不让它改写我们的 .zshrc;RUNZSH/CHSH=no: 不自动进 zsh、不自动改 shell
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
      sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
      || die "Oh My Zsh 安装失败"
    ok "Oh My Zsh 安装完成"
  fi
fi

# ─────────────────────────── 4. 写 ~/.zshrc ───────────────────────────
info "配置 ~/.zshrc"
ZSHRC="$HOME/.zshrc"
MARK_START="# >>> dev-shell-setup (managed) >>>"
MARK_END="# <<< dev-shell-setup (managed) <<<"

# 4.1 备份
if [[ -f "$ZSHRC" ]]; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "备份 ~/.zshrc -> ~/.zshrc.bak.<timestamp>"
  else
    BAK="$ZSHRC.bak.$(date +%Y%m%d%H%M%S)"
    cp "$ZSHRC" "$BAK"
    ok "已备份原 ~/.zshrc -> $BAK"
  fi
fi

# 4.2 删除旧的托管块(实现幂等)
if [[ -f "$ZSHRC" ]] && grep -qF "$MARK_START" "$ZSHRC" 2>/dev/null; then
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "删除 ~/.zshrc 中旧的托管配置块"
  else
    awk -v s="$MARK_START" -v e="$MARK_END" '
      $0==s {skip=1} skip==0 {print} $0==e {skip=0}
    ' "$ZSHRC" > "$ZSHRC.tmp" && mv "$ZSHRC.tmp" "$ZSHRC"
  fi
fi

# 4.3 是否已有 OMZ 引导(决定写完整块还是精简块)
NEED_OMZ_BOOTSTRAP=1
if [[ -f "$ZSHRC" ]] && grep -q "oh-my-zsh.sh" "$ZSHRC" 2>/dev/null; then
  NEED_OMZ_BOOTSTRAP=0
  warn "检测到 ~/.zshrc 已有 Oh My Zsh 引导;将只追加工具配置(精简块)"
  warn "请确保已有配置里把 ZSH_THEME 留空,否则会与 starship 提示符冲突"
fi

# 4.4 生成托管块到临时文件(用 'EOF' 防展开,再 sed 回填 brew 前缀)
BLOCK_TMP="$(mktemp)"
{
  echo "$MARK_START"
  echo "# 本区块由 setup-shell 生成,可重复运行覆盖。手动修改请放在区块外。"
  echo ""
  if [[ "$NEED_OMZ_BOOTSTRAP" -eq 1 ]]; then
cat <<'EOF'
# --- Oh My Zsh ---
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""                       # 留空,改用 starship 作为提示符
plugins=(git extract sudo colored-man-pages)
source "$ZSH/oh-my-zsh.sh"

EOF
  fi
cat <<'EOF'
# --- 提示符 / 跳转 / 模糊查找 ---
eval "$(starship init zsh)"        # starship 提示符
eval "$(zoxide init zsh)"          # zoxide: 用 z 智能跳转目录, zi 交互选择
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --zsh)" 2>/dev/null || true   # Ctrl-R 历史 / Ctrl-T 文件 / Alt-C 目录
fi

# --- 别名: eza / bat 覆盖核心命令 ---
alias ls='eza --group-directories-first --icons'
alias ll='eza -lh  --group-directories-first --icons --git'
alias la='eza -lah --group-directories-first --icons --git'
alias lt='eza --tree --level=2 --icons'
alias cat='bat --paging=never'
export BAT_THEME="TwoDark"
# 注: grep/find 未被覆盖(rg/fd 参数不兼容),直接用 rg、fd 命令
# 临时想用原生命令时,前面加反斜杠即可,如 \ls、\cat

# --- 自动建议 + 语法高亮 (语法高亮必须放最后) ---
[[ -f "__BREW_PREFIX__/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \
  source "__BREW_PREFIX__/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -f "__BREW_PREFIX__/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && \
  source "__BREW_PREFIX__/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
EOF
  echo "$MARK_END"
} > "$BLOCK_TMP"

# 回填 brew 绝对路径(避免每次启动 shell 都调用 brew --prefix)
sed -i.sedbak "s#__BREW_PREFIX__#$BREW_PREFIX#g" "$BLOCK_TMP" && rm -f "$BLOCK_TMP.sedbak"

# 追加到 .zshrc(确保前面有空行)
if [[ "$DRY_RUN" -eq 1 ]]; then
  dry_info "将新的托管配置块追加到 ~/.zshrc"
else
  printf "\n" >> "$ZSHRC"
  cat "$BLOCK_TMP" >> "$ZSHRC"
  rm -f "$BLOCK_TMP"
  ok "已写入 ~/.zshrc 托管配置块"
fi

# ─────────────────────────── 5. git-delta 全局配置 ───────────────────────────
info "把 git-delta 设为全局 git diff / pager"
if [[ "$DRY_RUN" -eq 1 ]]; then
  dry_info "git config --global core.pager delta"
  dry_info "git config --global interactive.diffFilter 'delta --color-only'"
  dry_info "git config --global delta.navigate true"
  dry_info "git config --global delta.line-numbers true"
  dry_info "git config --global delta.side-by-side false"
  dry_info "git config --global merge.conflictstyle zdiff3"
  dry_info "git config --global diff.colorMoved default"
else
  git config --global core.pager delta
  git config --global interactive.diffFilter 'delta --color-only'
  git config --global delta.navigate true        # n/N 在文件间跳转
  git config --global delta.line-numbers true
  git config --global delta.side-by-side false    # 想并排对比改成 true
  git config --global merge.conflictstyle zdiff3
  git config --global diff.colorMoved default
  ok "git-delta 已设为全局(配置写入 ~/.gitconfig)"
fi

# ─────────────────────────── 6. 设为默认 shell ───────────────────────────
info "把 zsh 设为默认登录 shell"
ZSH_PATH="$(command -v zsh)"
if [[ -z "$ZSH_PATH" ]]; then
  warn "未找到 zsh,跳过 chsh"
elif [[ "${SHELL:-}" == "$ZSH_PATH" ]]; then
  ok "当前默认 shell 已是 zsh ($ZSH_PATH)"
else
  if ! grep -qx "$ZSH_PATH" /etc/shells 2>/dev/null; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      dry_info "echo '$ZSH_PATH' | sudo tee -a /etc/shells"
    else
      warn "把 $ZSH_PATH 加入 /etc/shells(需要 sudo)"
      echo "$ZSH_PATH" | sudo tee -a /etc/shells >/dev/null
    fi
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "chsh -s $ZSH_PATH"
  else
    if chsh -s "$ZSH_PATH"; then
      ok "默认 shell 已切换为 $ZSH_PATH(下次登录生效)"
    else
      warn "chsh 失败,可稍后手动执行: chsh -s $ZSH_PATH"
    fi
  fi
fi

# ─────────────────────────── 完成 ───────────────────────────
echo ""
if [[ "$DRY_RUN" -eq 1 ]]; then
  info "${c_bold}DRY-RUN 预览完成!${c_reset}"
  echo "上述为将要执行的操作,实际运行请去掉 --dry-run 参数"
else
  info "${c_bold}全部完成!${c_reset}"
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  后续 3 步:"
  echo ""
  echo "  1) 在终端偏好设置里把字体改为"
  echo "     ${c_bold}JetBrainsMono Nerd Font${c_reset}"
  echo "     (否则图标显示成方块)"
  echo ""
  echo "  2) 让配置生效:"
  echo "     ${c_bold}exec zsh${c_reset}"
  echo "     或直接重开终端窗口"
  echo ""
  echo "  3) 试试这些命令:"
  echo "     ${c_bold}ll${c_reset}        - 彩色列表,带 git 状态"
  echo "     ${c_bold}lt${c_reset}        - 树形目录"
  echo "     ${c_bold}z 项目目录${c_reset}  - 智能跳转"
  echo "     ${c_bold}Ctrl-R${c_reset}    - 模糊搜索历史命令"
  echo "     ${c_bold}Ctrl-T${c_reset}    - 模糊搜索文件"
  echo "     ${c_bold}lazygit${c_reset}   - TUI Git 客户端"
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
  echo "如需自定义 starship 提示符:"
  echo "  starship preset nerd-font-symbols -o ~/.config/starship.toml"
fi
