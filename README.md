# setup-shell

[![Shell](https://img.shields.io/badge/shell-bash-blue)](https://www.gnu.org/software/bash/)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

一键配置终端开发环境。macOS 使用 Homebrew；AlmaLinux 9 使用 `dnf` 和当前已启用的软件仓库。

## 快速开始

```bash
curl -fsSL https://raw.githubusercontent.com/kehr/setup-shell/main/setup-shell.sh | bash
```

运行后执行 `exec zsh` 或重开终端即可生效。

### SSH VPS（AlmaLinux 9）

先在 VPS 上确认系统版本：

```bash
cat /etc/os-release
```

脚本会用 `dnf` 安装 `git-core`（提供 `git` 命令）、`zsh`、`util-linux-user` 和当前仓库提供的可选工具，随后安装 Oh My Zsh、写入当前用户的 `~/.zshrc`，并执行 `chsh` 修改该用户的默认登录 shell。以 root 运行时会修改 root 的默认 shell；新的 SSH 登录才会使用 zsh。安装前可用 `--dry-run` 查看本机将安装的包和改动。

脚本不会自动启用额外仓库。AlmaLinux 的基础仓库提供核心包，EPEL 可提供更多工具；若需要较多可选工具，请先按 [AlmaLinux 官方说明](https://wiki.almalinux.org/repos/Extras)启用 EPEL。Starship 缺包时从官方发布页下载 Linux 预编译包，核对发布的 SHA-256 后安装到 `/usr/local/bin`；其他可选工具缺包时会跳过并提示。其他 Linux 发行版目前不在已验证范围，脚本会明确退出。

VPS 不需要安装字体；图标字体应设置在本地 SSH 终端。

### 已安装 VPS 的模块化 Zsh 配置

已有 Oh My Zsh、fzf、zoxide 和系统提供的 Zsh 插件时，可将现有 `.zshrc` 与 `.bashrc` 迁移到编号片段。此操作会替换两个入口文件，先查看计划并检查会迁移的个人设置：

```bash
git clone https://github.com/kehr/setup-shell.git
cd setup-shell
bash scripts/install-linux-zsh.sh --dry-run
bash scripts/install-linux-zsh.sh --yes --backup
bash scripts/verify-linux-zsh.sh
```

安装器将不同的旧文件保存为同目录下带 UTC 时间戳的 `.bak.*` 文件。`.zshrc` 按编号加载 `~/.config/zsh/rc.d/*.zsh`，`90-local.zsh` 留给机器专属设置，重复运行时保留该文件。原 `.bashrc` 留有迁移说明和系统 Bash 配置入口；如果其中有个人命令或私有环境，先将其移入 `90-local.zsh` 并在新 SSH 会话核对。`cat` 保持系统命令，`bat` 单独使用；`cd`、`grep` 和 `find` 不被此配置替换。

环境变量可写入权限为 `600` 的 `~/.config/zsh/env.d/<name>.env`，然后用 `envx on <name>` 启用、`envx off <name>` 停用。目录与启用标记目录权限为 `700`；安装时不启用任何 profile。此布局目前只验证了 AlmaLinux 9 上的系统插件路径。

## 安装了什么

| 工具 | 用途 | 你用的命令 |
|------|------|-----------|
| [Homebrew](https://brew.sh/) / `dnf` | macOS / AlmaLinux 9 包管理器 | `brew install ...` / `dnf install ...` |
| [Oh My Zsh](https://ohmyz.sh/) | Zsh 框架 | 自动加载 |
| [starship](https://starship.rs/) | 提示符，Linux 仓库缺包时安装已校验的官方发布包 | 自动显示 |
| [eza](https://eza.rocks/) | `ls` 替代，仓库提供时安装 | `ls`, `ll`, `la`, `lt` |
| [bat](https://github.com/sharkdp/bat) | 带语法高亮的文件查看器 | `bat`（`cat` 保持原样） |
| [fzf](https://github.com/junegunn/fzf) | 模糊查找 | `Ctrl-R`(历史), `Ctrl-T`(文件) |
| [zoxide](https://github.com/ajeetdsouza/zoxide) | 智能目录跳转 | `z 目录名` |
| [ripgrep](https://github.com/BurntSushi/ripgrep) | 极速搜索 | `rg` |
| [fd](https://github.com/sharkdp/fd) | 人性化 find | `fd` |
| [git-delta](https://github.com/dandavison/delta) | 美化 git diff | `git diff` |
| [lazygit](https://github.com/jesseduffield/lazygit) | TUI Git 客户端，仓库提供时安装 | `lazygit` |
| [tmux](https://github.com/tmux/tmux) | 终端复用器 | `tmux` |
| JetBrainsMono Nerd Font | 图标字体，macOS 安装；VPS 在本地终端设置 | 需在终端设置中启用 |

AlmaLinux 9 的包名可能与命令名不同，例如 `fd-find` 提供 `fd`，`git-delta` 提供 `delta`。若仓库没有 `eza`，`ll`、`la`、`lt` 会使用系统 `ls` 和 `find`。Starship 安装失败时脚本会停止；已安装的 Starship 会被保留。

## 特性

- **幂等**: 可重复运行,不会重复写入配置
- **安全**: 修改 `~/.zshrc` 前自动备份
- **干净**: 用标记块管理配置,不污染你已有的自定义内容
- **按系统安装**: macOS 使用 Homebrew，AlmaLinux 9 使用已启用的软件仓库

## 预览模式

想先看看会做什么,再决定是否安装?

```bash
curl -fsSL https://raw.githubusercontent.com/kehr/setup-shell/main/setup-shell.sh | bash -s -- --dry-run
```

## 命令行选项

```bash
bash setup-shell.sh --help     # 显示帮助
bash setup-shell.sh --dry-run  # 预览操作(不实际执行)
bash setup-shell.sh --version  # 显示版本号
```

## 卸载

脚本在 `~/.zshrc` 中使用了标记块管理配置。如需移除:

1. 打开 `~/.zshrc`,删除 `# >>> dev-shell-setup (managed) >>>` 到 `# <<< dev-shell-setup (managed) <<<` 之间的所有内容
2. 恢复 git pager 设置:
   ```bash
   git config --global --unset core.pager
   git config --global --unset interactive.diffFilter
   git config --global --unset delta.navigate
   git config --global --unset delta.line-numbers
   git config --global --unset delta.side-by-side
   git config --global --unset merge.conflictstyle
   git config --global --unset diff.colorMoved
   ```
3. 可选：仅卸载确认由本脚本新安装的 Homebrew 或 `dnf` 软件包

## 常见问题

**Q: 运行脚本安全吗?**

脚本开源,你可以先阅读源码再运行。它只安装公开可用的开源工具,不收集任何数据。

**Q: 会覆盖我现有的 `~/.zshrc` 配置吗?**

不会。脚本使用标记块管理自己的配置段,你的自定义内容完全保留。首次运行还会自动备份原文件。

**Q: 图标显示成方块怎么办?**

在本地终端偏好设置中把字体改为 **JetBrainsMono Nerd Font**。

**Q: 支持 Linux 吗?**

目前支持已验证的 AlmaLinux 9。Linux 不安装 Homebrew；其他发行版会退出。安装会对当前用户执行 `chsh`，请在新的 SSH 会话中确认默认 shell。

**Q: 如何更新已安装的工具?**

```bash
macOS 使用 `brew update && brew upgrade`；AlmaLinux 9 使用系统的 `dnf upgrade`。
```

## 贡献

欢迎 Issue 和 PR。请保持代码风格一致。

## License

[MIT](LICENSE)
