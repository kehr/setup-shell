# Linux Starship 安装修复执行报告

## 结果

AlmaLinux 9.8 VPS 的已启用仓库包含 EPEL，但没有 Starship 包。原脚本把 Starship 列在可选 `dnf` 包中，因此直接跳过。修复后继续优先使用已有命令或仓库包；缺包时下载 Starship 官方发布的 1.27.0 Linux 包及 SHA-256 校验文件，校验通过才安装到 `/usr/local/bin/starship`。

此前写入 VPS `90-local.zsh` 的红底 `PROMPT` 已从备份恢复。VPS 本地 `~/.config/starship.toml` 使用单行、无背景色和图标的 `root@主机名 路径 >` 样式；此机器专属配置不进入公开仓库。

## 验证

- 修复前在 VPS 的预览显示「仓库未提供 starship，跳过」；修复后的预览显示官方包下载、校验和安装目标。
- 实际运行时官方校验文件匹配下载包，Starship 1.27.0 安装成功，二进制位于 `/usr/local/bin/starship`；重复运行显示「starship 已安装」并跳过下载。
- 新交互式 SSH 会话实际显示 `root@主机名 ~ >`；Zsh 的 Starship `precmd` 已注册，Oh My Zsh 主题留空，原有 `cat`、`envx` 和本机辅助命令保持可用。
- 修改后的 Bash 脚本通过 `bash -n`，仓库无独立 lint 配置。

## 复盘

根因是把用户需要的提示符工具当作可静默跳过的可选系统包，且未为仓库缺包情形设计来源与校验。已在 `docs/standards/platform-install-validation.md` 补充要求：用户明确要求的工具缺包时不能直接跳过；采用官方包须固定版本、校验摘要并验证真实安装及重复执行。
