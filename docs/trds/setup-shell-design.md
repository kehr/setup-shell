# setup-shell 设计文档

日期: 2026-07-20

## 背景

项目仓库 `git@github.com:kehr/setup-shell.git` 目前只有一个脚本 `setup-shell.sh`,无任何提交、无 README、无 LICENSE。脚本本身功能完整(安装 Homebrew + Oh My Zsh + 12+ CLI 工具,配置 zshrc),但缺少对外展示和分发的入口。

## 目标

让陌生人能在 30 秒内理解项目价值,并通过一行 curl 命令完成安装。

## 方案选择

采用"标准开源项目"方案(方案 B):

- README: 徽章 + 特性列表 + 安装演示 + 工具说明表格 + 常见问题 + 卸载说明
- 脚本优化: 增加 `--dry-run` 预览模式、`--help` 帮助、版本检测
- 加 LICENSE(MIT) + .gitignore
- 初始化 git 仓库并提交

## 文件结构

```
setup-shell/
├── setup-shell.sh      (原脚本,优化后保留)
├── README.md
├── LICENSE
└── .gitignore
```

## README 结构

| 区块 | 内容 |
|------|------|
| 标题 + 徽章 | `setup-shell` + 语言(shield)、license |
| 一句话描述 | 一键配置现代终端开发环境 |
| 安装命令 | `curl -fsSL ... \| bash` |
| 效果预览 | 终端截图/文字描述 |
| 安装工具清单 | 表格: 工具名、用途、对应命令 |
| 特性说明 | 幂等、安全备份、标记块管理 |
| 卸载 | 手动删除标记块 + 恢复 git pager |
| 常见问题 | 3-5 个高频问题 |
| 贡献 | 欢迎 PR |

## 脚本增强

- `--help`: 显示用法说明
- `--dry-run`: 预览将要做的所有操作(不实际执行)
- `--version`: 显示版本号
- 安装完成后打印"下一步"总结(更醒目)

## 分发

- curl 安装 URL: `https://raw.githubusercontent.com/kehr/setup-shell/main/setup-shell.sh`
- 脚本支持 `curl ... \| bash` 安全执行
