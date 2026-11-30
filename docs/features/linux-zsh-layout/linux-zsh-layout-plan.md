# Linux zsh 模块化配置计划

## 目标

将已安装的 AlmaLinux 9 VPS 从 Oh My Zsh 模板加托管块迁移为单一 `.zshrc` 加载器、编号片段与 `envx` 环境 profile 管理器，并迁移 `.bashrc` 中的个人设置。保留现有行为：不覆盖 `cat`、`grep`、`find`，不接管 `cd`；缺少 Starship、eza 和 lazygit 时继续可用。

## 步骤与验证

1. 读取 `zsh-config` 技能的探测、布局和约定，并核对 VPS 当前 `.zshrc`、`.bashrc`、插件路径与可用工具。
2. 在仓库加入 Linux 专用配置载荷、安装与验证脚本；逐文件运行 `zsh -n`，安装脚本运行 `bash -n`。
3. 在 VPS 的隔离 HOME 中演练配置、空 profile 与交互式启动；核对命令解析、补全、高亮和启动耗时。
4. 备份原 `.zshrc` 与 `.bashrc` 后迁移 root 配置；将 Bash 中的 PATH 和交互别名移到通用片段，机器专属的证书环境与日志辅助命令只移到 VPS 的 `90-local.zsh`，在 `.bashrc` 留说明；新 SSH 会话验证，失败则从备份恢复。
5. 更新用户文档、执行报告和版本控制状态。

## 边界

- 技能的安装和验证脚本仅支持 macOS，不能直接用于 AlmaLinux；Linux 载荷遵循其加载顺序和权限约定。
- 不自动启用任何 envx profile，也不读取现有凭据内容。
- 公开仓库不保存 VPS 专用的日志路径、辅助函数或凭据值；`90-local.zsh` 首次创建后由机器本地维护。
- `setup-shell.sh` 再次运行时应识别模块化加载器，避免重新追加旧托管块。
