# llama-server 启动器

一个面向 `llama-server` 的菜单式 PowerShell 启动器：选模型、按分类调
266 个参数、启动服务器，不用手写命令行。

[English version](README.md)

## 功能

- **266 个参数**，分 16 个分类，每个参数在编辑时显示详细说明
  （英文 / 中文）。
- **中英双语界面**，按 `L` 切换。
- **配置管理**：保存 / 加载 / 删除具名参数集（只存差异）。
- **会话状态**：模型、目录、服务端路径和非默认值自动记入
  `launcher_state.json`。
- **额外参数**：逐条编辑注册表之外的参数（如 `--video-ffmpeg-dir`）。
- **服务端自动探测**：`-ServerExe`、环境变量 `LLAMA_SERVER_EXE`、已保存设置，
  然后在启动器同级 / `bin\` / `build\bin\` / PATH 中探测。
- **安全停止**：服务器运行时只有 `Esc` 会询问是否停止，输入 `Y` 确认后才真正
  停掉。`Ctrl+C` 被吞掉，没有任何反应。
- **服务器日志**：stderr 写入 `log` 子文件夹里的带时间戳 `server-log-*.txt`，
  并在控制台实时尾随显示。
- **测试**：`launcher\tests\Verify-Launcher.ps1`，89 项检查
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

首次运行先问模型目录（唯一必填项），再问 `llama-server.exe` 在哪
（填 `.exe` 本身或它所在的文件夹），之后都会记住；用
`-ServerExe <路径>` 或 `-ServerExe auto` 修改或重置服务端路径。
`-ShowServer` 只打印服务端解析结果，`-Help` 显示用法。

## 目录结构

```
Start.bat                       双击入口
LICENSE                         MITNC-1.0
launcher\launcher.ps1
launcher\i18n\en.ps1
launcher\i18n\zh.ps1
launcher\i18n\README.md
launcher\tests\Verify-Launcher.ps1
launcher\launcher_state.json
launcher\profiles.json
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
