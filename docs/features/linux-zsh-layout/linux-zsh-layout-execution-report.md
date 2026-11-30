# Linux zsh 模块化配置执行报告

## 结果

AlmaLinux 9 VPS 的 root 登录 shell 为 `/usr/bin/zsh`。原 `.zshrc` 与 `.bashrc` 已分别备份为同目录的 `.bak.20261130T094537Z` 文件；新 `.zshrc` 只加载编号片段。原 `.bashrc` 的交互别名和 PATH 逻辑已迁入 Zsh，证书环境与日志辅助命令只保存在 VPS 本地的 `90-local.zsh`，公开仓库仅提供空模板。新 `.bashrc` 保留系统配置入口并提示迁移位置。

## 验证

- 安装前在隔离 HOME 中运行安装器和验证器，测试 `envx` 启用与停用的往返行为；重复安装保留 `90-local.zsh`。实际 root 安装后再次运行安装器，无新增备份或覆盖本地片段。
- 实际 VPS 运行验证脚本，所有托管文件匹配，`env.d` 与 `.enabled` 均为 `700`，Zsh 交互启动无标准错误，`cat` 与 `bat` 均解析为独立命令，`envx` 补全和 `z` 可用，失败数为 0。
- 新 SSH TTY 登录核对默认 shell、证书命令与全部原 Bash 日志辅助命令均可用；`rm`、`cp`、`mv` 保持确认别名，`cd` 为内建命令。Oh My Zsh 自带的 `grep` 着色别名仍在，`find` 为系统命令。
- 真实 VPS 各运行 10 次非 TTY 启动，交互 Zsh 中位数约 146 ms，登录交互 Zsh 中位数约 160 ms；迁移前对应中位数约 156 ms 与 242 ms。数据仅用于本机本次对比，不代表 TTY 端到端 SSH 耗时。
- Shell 文件通过 `bash -n` 与 `zsh -n`。仓库没有 lint 配置，未运行独立 lint 工具。

## 复盘与观察

原安装器按托管块修改 `.zshrc`，若再次运行会污染新的模块化入口。现已识别 Linux 模块加载器并跳过旧托管块；迁移逐项清点、备份、保留本地片段与真实会话验证的要求已补充到 `docs/standards/platform-install-validation.md`，并通过 VPS 重复安装及新会话核对。

本机缺少 Starship、eza 与 lazygit，配置按现有系统能力回退；未启用任何环境 profile。Zsh 配置所用的自动建议和语法高亮插件由系统包提供，技能原有 macOS 探测结果中的 Homebrew 路径缺失不代表此 VPS 缺少插件。尚未在其他 Linux 发行版验证该布局。
