# Linux 原生软件包安装执行报告

## 根因

原脚本仅按 `uname` 识别 Linux，后续仍统一使用 Homebrew；工具清单缺少 `zsh`，却立即安装依赖 zsh 的 Oh My Zsh。README 因此把未经目标系统验证的路径写成 Linux 支持。

## 处理

- AlmaLinux 9 使用 `dnf` 从已启用仓库安装原生包，核心包失败即停止；macOS 保留 Homebrew 路径。
- 仓库缺少的可选工具会提示跳过，zsh 配置只启用已安装的工具；Linux 的 zsh 插件使用 `/usr/share` 路径。
- Linux 不安装字体，说明字体应配置在本地 SSH 终端；按用户选择自动执行 `chsh`。
- Linux 发行版范围与包名写入 README；其他 Linux 发行版明确退出。
- 按用户要求移除 `cat` 到 `bat` 的别名，保留 `bat` 独立命令。

## 验证

- `bash -n setup-shell.sh`：退出码 0。
- 在目标 AlmaLinux 9.8 VPS 上通过 SSH 运行新版脚本 `--dry-run`：退出码 0，安装计划只调用 `dnf`，计划包含 `git-core`、`zsh`、`util-linux-user`，计划把默认 shell 改为 `/usr/bin/zsh`。
- 目标机 `dnf repoquery`：核心包及九个可选包可用；`starship`、`eza`、`lazygit` 未查到。
- 目标机 `dnf install --assumeno`：依赖求解成功，计划安装 16 个包、升级 7 个包；命令因明确拒绝事务返回 1，未安装。
- macOS 隔离 HOME 的 `--dry-run`：退出码 0，仍走 Homebrew，临时文件已清理。
- 目标 VPS 执行与本地哈希一致的 `setup-shell.sh`：退出码 0；DNF 事务 21 返回 `Success`，安装 16 个包、升级 7 个包。
- 新 SSH 会话的登录 shell 为 `/usr/bin/zsh`；`zsh -n /root/.zshrc` 退出码 0，托管块仅一份，zsh 插件文件存在，`ll`、`lt`、`z` 与 fzf 快捷键可用。
- `cat` 解析为原生命令，`bat` 为独立命令；Git 全局 pager 为 `delta`。

## 观察项

- 目标机的仓库事务升级了 7 个系统包，主要来自安装 `util-linux-user` 所需的依赖。
- 目标仓库未提供 `starship`、`eza`、`lazygit`；使用 Oh My Zsh 默认主题和 `ls`、`find` 回退命令。
- 其他 Linux 发行版未实现原生包适配。

## 沉淀

平台支持声明和系统命令别名的验证要求写入 `docs/standards/platform-install-validation.md`，并加入规范索引。
