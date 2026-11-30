# Linux 原生软件包安装计划

## 目标

在 AlmaLinux 9 VPS 上通过 `dnf` 安装系统仓库提供的工具，不安装 Homebrew；安装后新 SSH 会话能使用 zsh 和已安装工具。macOS 保持现有 Homebrew 路径。

## 步骤与验证

1. 根据目标机的 BaseOS、AppStream 和 EPEL 仓库确定包名、可用性与 zsh 插件路径；核对 `dnf list --available` 输出。
2. 增加 AlmaLinux 9 分支：安装核心包，按仓库可用性安装可选包，缺失工具不写入无效配置；运行 `bash -n` 和隔离环境测试。
3. 更新 README 的平台范围、VPS 安装和差异说明；检查文档命令与脚本一致。
4. 在目标 VPS 上做只读预检与预览，确认不会调用 Homebrew；不在 VPS 上执行实际安装。

## 边界

- Linux 默认自动执行 `chsh`，按用户已确认的选择。
- 未验证的发行版明确拒绝，不自动启用额外软件仓库。
- 目标 VPS 当前已启用 EPEL；无法在仓库找到的工具给出跳过提示。
- `cat` 保持系统原命令；`bat` 只通过自身命令使用。
