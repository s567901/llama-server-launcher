# llama-server 启动器

一个面向 `llama-server` 的菜单式 PowerShell 启动器：选模型、按分类调
225 个参数、启动服务器，不用手写命令行。

[English version](README.md)

## 功能

- **225 个参数**，分 16 个分类，每个参数在编辑时显示详细说明
  （英文 / 中文）。
- **中英双语界面**，按 `L` 切换。
- **配置管理**：保存 / 加载 / 删除具名参数集（只存差异）。
- **会话状态**：模型、目录、服务端路径和非默认值自动记入
  `launcher_state.json`。
- **额外参数**：逐条编辑注册表之外的参数（如 `--video-ffmpeg-dir`）。
- **服务端自动探测**：`-ServerExe`、环境变量 `LLAMA_SERVER_EXE`、已保存设置，
  然后在启动器同级 / `bin\` / `build\bin\` / PATH 中探测。
- **安全停止**：服务器运行时只有 `Esc`（或 `Ctrl+C`）会询问是否停止，
  输入 `Y` 确认后才真正停掉。
- **服务器日志**：stderr 写入启动器旁边的带时间戳 `server-log-*.txt`，
  并在控制台实时尾随显示。
- **测试**：`launcher\tests\Verify-Launcher.ps1`，58 项检查
  （引号、校验、持久化往返、显示逻辑）。

## 环境要求

- Windows，PowerShell 5.1（Windows 10/11 自带）
- 一个 `llama-server.exe` 构建（官方预编译包或自编译均可，只要包含你
  要用的参数；启动器只负责组装命令行）

## 快速开始

双击 `Start.bat`，或在 PowerShell 里运行：

```powershell
powershell -ExecutionPolicy Bypass -File launcher\launcher.ps1
```

首次运行会问你 `llama-server.exe` 在哪（填 `.exe` 本身或它所在的文件夹），
之后会记住；用 `-ServerExe <路径>` 或 `-ServerExe auto` 修改或重置。
`-ShowServer` 只打印服务端解析结果，`-Help` 显示用法。

## 目录结构

```
Start.bat                       双击入口
LICENSE                         MITNC-1.0
launcher\launcher.ps1           主程序（单文件）
launcher\i18n\en.ps1            英文参数描述
launcher\i18n\zh.ps1            中文参数描述
launcher\i18n\README.md         描述风格指南
launcher\tests\Verify-Launcher.ps1   自包含检查
launcher\launcher_state.json    本地会话状态（已 gitignore，首次运行生成）
launcher\profiles.json          本地配置（已 gitignore，首次运行生成）
```

`launcher\launcher_state.json` 和 `launcher\profiles.json` 是每台机器的
本地数据，已排除在版本控制之外。最小状态文件的样子见
`launcher\launcher_state.example.json`。

## 说明

- 启动器只组装命令行，不捆绑也不下载 `llama-server.exe`。
- 参数留空即不下发（由服务端用自己的默认值）；`Always` 参数只有显式
  设置后才会下发。
- 主菜单按 `?` 查看帮助。

## 许可证

MIT + NO CLAUDE License (MITNC-1.0) —— 见 [LICENSE](LICENSE)。
