#!/usr/bin/env bash
#
# setup-shell v1.0.0
# 一键现代终端环境配置脚本
#
# Install: Homebrew on macOS; dnf plus a verified Starship release on AlmaLinux 9.
# 配置: eza 可用时覆盖 ls、git-delta 设为全局、zsh 设为默认 shell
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

一键配置 macOS 或 AlmaLinux 9 终端开发环境。

Options:
  --help, -h      显示本帮助信息
  --dry-run       预览将要执行的操作(不实际安装)
  --version, -v   显示版本号

安装内容:
  - macOS: Homebrew；AlmaLinux 9: dnf (已启用的系统仓库)
  - Oh My Zsh (Zsh 框架)
  - starship (提示符，Linux 仓库缺包时使用官方发布包)
  - eza (ls 替代，仓库提供时安装)
  - bat (独立的语法高亮文件查看命令)
  - fzf (模糊查找)
  - zoxide (智能目录跳转)
  - ripgrep (grep 替代)
  - fd (find 替代)
  - git-delta (git diff 美化)
  - lazygit (TUI Git 客户端，仓库提供时安装)
  - tmux (终端复用器)
  - macOS: JetBrainsMono Nerd Font (图标字体)

配置:
  - eza 可用时 ls -> eza；cat 保持系统原命令，bat 单独使用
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
  Linux)
    . /etc/os-release
    [[ "$ID" == almalinux && "$VERSION_ID" == 9.* ]] || die "Linux 当前仅支持 AlmaLinux 9"
    command -v dnf >/dev/null 2>&1 || die "未找到 dnf"
    ok "AlmaLinux $VERSION_ID 环境"
    ;;
  *)      die "不支持的系统: $OS" ;;
esac

if [[ "$DRY_RUN" -eq 1 ]]; then
  info "DRY-RUN 模式: 仅预览,不实际执行任何修改"
  echo ""
fi

# ─────────────────────────── 1. 包管理器 ───────────────────────────
if [[ "$OS" == Darwin ]]; then
  info "检查 / 安装 Homebrew"
  if ! command -v brew >/dev/null 2>&1; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      dry_info "通过官方脚本安装 Homebrew"
    else
      warn "未检测到 Homebrew,开始安装(可能需要输入密码)"
      brew_install_script="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" \
        || die "Homebrew 安装脚本下载失败"
      /bin/bash -c "$brew_install_script" || die "Homebrew 安装失败"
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
  PLUGIN_PREFIX="$BREW_PREFIX"
else
  PLUGIN_PREFIX=/usr
fi

# ─────────────────────────── 2. 安装 CLI 工具 ───────────────────────────
info "安装 CLI 工具(已安装的会自动跳过)"
if [[ "$OS" == Darwin ]]; then
  FORMULAE=(
    starship zsh-autosuggestions zsh-syntax-highlighting
    fzf zoxide eza bat ripgrep fd git-delta lazygit tmux
  )
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "brew install ${FORMULAE[*]}"
  else
    brew install "${FORMULAE[@]}" || warn "部分 formula 安装可能失败,请看上方输出"
  fi
else
  DNF=(dnf)
  if [[ "$(id -u)" -ne 0 ]]; then
    command -v sudo >/dev/null 2>&1 || die "安装系统软件包需要 sudo"
    DNF=(sudo dnf)
  fi
  CORE_PACKAGES=(git-core zsh util-linux-user)
  OPTIONAL_PACKAGES=(tmux fzf ripgrep bat fd-find zoxide git-delta zsh-autosuggestions zsh-syntax-highlighting)
  AVAILABLE_PACKAGES=()
  for package in "${OPTIONAL_PACKAGES[@]}"; do
    if rpm -q "$package" >/dev/null 2>&1 || dnf -q list --available "$package" >/dev/null 2>&1; then
      AVAILABLE_PACKAGES+=("$package")
    else
      warn "仓库未提供 $package，跳过"
    fi
  done
  for package in eza lazygit; do
    if rpm -q "$package" >/dev/null 2>&1 || dnf -q list --available "$package" >/dev/null 2>&1; then
      AVAILABLE_PACKAGES+=("$package")
    else
      warn "仓库未提供 $package，跳过对应功能"
    fi
  done
  STARSHIP_RELEASE=0
  if command -v starship >/dev/null 2>&1; then
    ok "starship 已安装"
  elif rpm -q starship >/dev/null 2>&1 || dnf -q list --available starship >/dev/null 2>&1; then
    AVAILABLE_PACKAGES+=(starship)
  else
    STARSHIP_RELEASE=1
    warn "仓库未提供 starship，将使用官方发布包"
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "${DNF[*]} install -y ${CORE_PACKAGES[*]} ${AVAILABLE_PACKAGES[*]}"
    if [[ "$STARSHIP_RELEASE" -eq 1 ]]; then
      dry_info "下载并校验 Starship 官方发布包后安装到 /usr/local/bin"
    fi
  else
    "${DNF[@]}" install -y "${CORE_PACKAGES[@]}" "${AVAILABLE_PACKAGES[@]}" || die "dnf 安装失败，请检查已启用的软件仓库"
    if [[ "$STARSHIP_RELEASE" -eq 1 ]]; then
      case "$(uname -m)" in
        x86_64|aarch64) STARSHIP_ARCH="$(uname -m)" ;;
        *) die "Starship 官方发布包不支持此架构: $(uname -m)" ;;
      esac
      STARSHIP_VERSION=1.27.0
      STARSHIP_ASSET="starship-${STARSHIP_ARCH}-unknown-linux-musl.tar.gz"
      STARSHIP_URL="https://github.com/starship/starship/releases/download/v${STARSHIP_VERSION}/${STARSHIP_ASSET}"
      STARSHIP_TMP="$(mktemp -d)" || die "无法创建 Starship 临时目录"
      trap '[[ -z "${STARSHIP_TMP:-}" ]] || command rm -rf "$STARSHIP_TMP"' EXIT
      command curl -fLsS --retry 3 -o "$STARSHIP_TMP/checksum" "$STARSHIP_URL.sha256" || die "Starship 校验文件下载失败"
      STARSHIP_SHA="$(command tr -d '\r\n' < "$STARSHIP_TMP/checksum")"
      [[ "$STARSHIP_SHA" =~ ^[0-9a-fA-F]{64}$ ]] || die "Starship 校验文件格式无效"
      command curl -fLsS --retry 3 -o "$STARSHIP_TMP/$STARSHIP_ASSET" "$STARSHIP_URL" || die "Starship 发布包下载失败"
      printf '%s  %s\n' "$STARSHIP_SHA" "$STARSHIP_TMP/$STARSHIP_ASSET" | command sha256sum -c - || die "Starship 发布包 SHA-256 校验失败"
      command tar -xzf "$STARSHIP_TMP/$STARSHIP_ASSET" -C "$STARSHIP_TMP" starship || die "Starship 发布包解压失败"
      if [[ "$(id -u)" -eq 0 ]]; then
        command install -m 755 "$STARSHIP_TMP/starship" /usr/local/bin/starship || die "Starship 安装失败"
      else
        command sudo install -m 755 "$STARSHIP_TMP/starship" /usr/local/bin/starship || die "Starship 安装失败"
      fi
      command rm -rf "$STARSHIP_TMP"
      STARSHIP_TMP=""
      trap - EXIT
      command starship --version || die "Starship 安装后无法运行"
    fi
  fi
fi

# Nerd Font(eza/starship 的图标需要;失败不阻断)
if [[ "$OS" == Darwin ]]; then
  info "安装 Nerd Font(图标显示需要;装完记得在终端里把字体设为 JetBrainsMono Nerd Font)"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "brew install --cask font-jetbrains-mono-nerd-font"
  else
    brew install --cask font-jetbrains-mono-nerd-font 2>/dev/null \
      && ok "已安装 JetBrainsMono Nerd Font" \
      || warn "Nerd Font 安装跳过/失败,可稍后手动: brew install --cask font-jetbrains-mono-nerd-font"
  fi
else
  info "VPS 无需安装字体；请在本地 SSH 终端设置 Nerd Font"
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
    omz_install_script="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
      || die "Oh My Zsh 安装脚本下载失败"
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
      sh -c "$omz_install_script" \
      || die "Oh My Zsh 安装失败"
    ok "Oh My Zsh 安装完成"
  fi
fi

# ─────────────────────────── 4. 写 ~/.zshrc ───────────────────────────
info "配置 ~/.zshrc"
ZSHRC="$HOME/.zshrc"
MARK_START="# >>> dev-shell-setup (managed) >>>"
MARK_END="# <<< dev-shell-setup (managed) <<<"

if [[ "$OS" == Linux && -f "$HOME/.config/zsh/rc.d/20-omz.zsh" ]] \
  && command grep -qF 'rc.d/*.zsh' "$ZSHRC" 2>/dev/null; then
  ok "检测到模块化 zsh 配置，跳过旧托管块"
else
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
  warn "若使用 starship，请确保已有配置里把 ZSH_THEME 留空"
fi

# 4.4 生成托管块到临时文件(用 'EOF' 防展开,再 sed 回填插件目录)
BLOCK_TMP="$(mktemp)"
{
  echo "$MARK_START"
  echo "# 本区块由 setup-shell 生成,可重复运行覆盖。手动修改请放在区块外。"
  echo ""
  if [[ "$NEED_OMZ_BOOTSTRAP" -eq 1 ]]; then
cat <<'EOF'
# --- Oh My Zsh ---
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""                       # 留空,有 starship 时由它提供提示符
plugins=(git extract sudo colored-man-pages)
source "$ZSH/oh-my-zsh.sh"

EOF
  fi
cat <<'EOF'
# --- 提示符 / 跳转 / 模糊查找 ---
if command -v starship >/dev/null 2>&1; then eval "$(starship init zsh)"; fi
if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init zsh)"; fi
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --zsh)" 2>/dev/null || true   # Ctrl-R 历史 / Ctrl-T 文件 / Alt-C 目录
fi

# --- 别名: eza 可用时覆盖 ls ---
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
export BAT_THEME="TwoDark"
# 注: cat/grep/find 未被覆盖，直接用 bat/rg/fd 命令
# 临时想用原生 ls 时,前面加反斜杠即可,如 \ls

# --- 自动建议 + 语法高亮 (语法高亮必须放最后) ---
[[ -f "__BREW_PREFIX__/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] && \
  source "__BREW_PREFIX__/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
[[ -f "__BREW_PREFIX__/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] && \
  source "__BREW_PREFIX__/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
EOF
  echo "$MARK_END"
} > "$BLOCK_TMP"

# 回填插件目录
sed -i.sedbak "s#__BREW_PREFIX__#$PLUGIN_PREFIX#g" "$BLOCK_TMP" && rm -f "$BLOCK_TMP.sedbak"

# 追加到 .zshrc(确保前面有空行)
if [[ "$DRY_RUN" -eq 1 ]]; then
  dry_info "将新的托管配置块追加到 ~/.zshrc"
  rm -f "$BLOCK_TMP"
else
  printf "\n" >> "$ZSHRC"
  cat "$BLOCK_TMP" >> "$ZSHRC"
  rm -f "$BLOCK_TMP"
  ok "已写入 ~/.zshrc 托管配置块"
fi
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
elif command -v delta >/dev/null 2>&1; then
  git config --global core.pager delta
  git config --global interactive.diffFilter 'delta --color-only'
  git config --global delta.navigate true        # n/N 在文件间跳转
  git config --global delta.line-numbers true
  git config --global delta.side-by-side false    # 想并排对比改成 true
  git config --global merge.conflictstyle zdiff3
  git config --global diff.colorMoved default
  ok "git-delta 已设为全局(配置写入 ~/.gitconfig)"
else
  warn "delta 不可用，跳过全局 Git pager 配置"
fi

# ─────────────────────────── 6. 设为默认 shell ───────────────────────────
info "把 zsh 设为默认登录 shell"
ZSH_PATH="$(command -v zsh)"
if [[ "$DRY_RUN" -eq 1 && "$OS" == Linux && -z "$ZSH_PATH" ]]; then
  ZSH_PATH=/usr/bin/zsh
fi
if [[ -z "$ZSH_PATH" ]]; then
  warn "未找到 zsh,跳过 chsh"
elif [[ "${SHELL:-}" == "$ZSH_PATH" ]]; then
  ok "当前默认 shell 已是 zsh ($ZSH_PATH)"
else
  if ! grep -qx "$ZSH_PATH" /etc/shells 2>/dev/null; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
      if [[ "$(id -u)" -eq 0 ]]; then
        dry_info "echo '$ZSH_PATH' | tee -a /etc/shells"
      else
        dry_info "echo '$ZSH_PATH' | sudo tee -a /etc/shells"
      fi
    else
      warn "把 $ZSH_PATH 加入 /etc/shells(需要 sudo)"
      if [[ "$(id -u)" -eq 0 ]]; then
        echo "$ZSH_PATH" | tee -a /etc/shells >/dev/null || die "写入 /etc/shells 失败"
      else
        echo "$ZSH_PATH" | sudo tee -a /etc/shells >/dev/null || die "写入 /etc/shells 失败"
      fi
    fi
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    dry_info "chsh -s $ZSH_PATH"
  else
    if chsh -s "$ZSH_PATH"; then
      ok "默认 shell 已切换为 $ZSH_PATH(下次登录生效)"
    else
      if [[ "$OS" == Linux ]]; then
        die "chsh 失败，请检查账户权限和 /etc/shells"
      fi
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
  echo "     ${c_bold}ll${c_reset}        - 详细文件列表"
  echo "     ${c_bold}lt${c_reset}        - 两层目录列表"
  if command -v zoxide >/dev/null 2>&1; then
    echo "     ${c_bold}z 项目目录${c_reset}  - 智能跳转"
  fi
  if command -v fzf >/dev/null 2>&1; then
    echo "     ${c_bold}Ctrl-R${c_reset}    - 模糊搜索历史命令"
    echo "     ${c_bold}Ctrl-T${c_reset}    - 模糊搜索文件"
  fi
  if command -v lazygit >/dev/null 2>&1; then
    echo "     ${c_bold}lazygit${c_reset}   - TUI Git 客户端"
  fi
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
  if command -v starship >/dev/null 2>&1; then
    echo "如需自定义 starship 提示符:"
    echo "  starship preset nerd-font-symbols -o ~/.config/starship.toml"
  fi
fi
