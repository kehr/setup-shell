# setup-shell

[![Shell](https://img.shields.io/badge/shell-bash-blue)](https://www.gnu.org/software/bash/)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

一键配置现代终端开发环境。支持 macOS 和 Linux,5 分钟让你的终端从"出厂设置"变成"全副武装"。

## 快速开始

```bash
curl -fsSL https://raw.githubusercontent.com/kehr/setup-shell/main/setup-shell.sh | bash
```

运行后执行 `exec zsh` 或重开终端即可生效。

## 安装了什么

| 工具 | 用途 | 你用的命令 |
|------|------|-----------|
| [Homebrew](https://brew.sh/) | 包管理器 | `brew install ...` |
| [Oh My Zsh](https://ohmyz.sh/) | Zsh 框架 | 自动加载 |
| [starship](https://starship.rs/) | 提示符 | 自动显示 |
| [eza](https://eza.rocks/) | `ls` 替代(带图标) | `ls`, `ll`, `la`, `lt` |
| [bat](https://github.com/sharkdp/bat) | `cat` 替代(语法高亮) | `cat` |
| [fzf](https://github.com/junegunn/fzf) | 模糊查找 | `Ctrl-R`(历史), `Ctrl-T`(文件) |
| [zoxide](https://github.com/ajeetdsouza/zoxide) | 智能目录跳转 | `z 目录名` |
| [ripgrep](https://github.com/BurntSushi/ripgrep) | 极速搜索 | `rg` |
| [fd](https://github.com/sharkdp/fd) | 人性化 find | `fd` |
| [git-delta](https://github.com/dandavison/delta) | 美化 git diff | `git diff` |
| [lazygit](https://github.com/jesseduffield/lazygit) | TUI Git 客户端 | `lazygit` |
| [tmux](https://github.com/tmux/tmux) | 终端复用器 | `tmux` |
| JetBrainsMono Nerd Font | 图标字体 | 需在终端设置中启用 |

## 特性

- **幂等**: 可重复运行,不会重复写入配置
- **安全**: 修改 `~/.zshrc` 前自动备份
- **干净**: 用标记块管理配置,不污染你已有的自定义内容
- **轻量**: 只安装工具,不替换系统组件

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
3. 可选: 卸载通过 Homebrew 安装的工具

## 常见问题

**Q: 运行脚本安全吗?**

脚本开源,你可以先阅读源码再运行。它只安装公开可用的开源工具,不收集任何数据。

**Q: 会覆盖我现有的 `~/.zshrc` 配置吗?**

不会。脚本使用标记块管理自己的配置段,你的自定义内容完全保留。首次运行还会自动备份原文件。

**Q: 图标显示成方块怎么办?**

在终端偏好设置中把字体改为 **JetBrainsMono Nerd Font**。

**Q: 支持 Linux 吗?**

支持,但脚本主要面向 macOS 优化。Linux 上 Homebrew 和 `chsh` 的行为可能略有差异。

**Q: 如何更新已安装的工具?**

```bash
brew update && brew upgrade
```

## 贡献

欢迎 Issue 和 PR。请保持代码风格一致。

## License

[MIT](LICENSE)
