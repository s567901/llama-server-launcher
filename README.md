# llama-server Launcher

A menu-driven PowerShell launcher for [llama-server](https://github.com/ggml-org/llama.cpp).
Pick a model, tune 225 parameters through categorized menus, and start the
server — no hand-written command lines.

[中文版](README.zh-CN.md)

## Features

- **225 parameters** in 16 categories, each with a detailed description
  (English / Chinese) shown while editing.
- **Bilingual UI** (English / Chinese), switchable with `L`.
- **Profiles**: save / load / delete named parameter sets (delta-only storage).
- **Session state**: model, directories, server path and non-default
  parameters are remembered automatically in `launcher_state.json`.
- **Extra args**: per-entry editor for flags the registry does not cover
  (e.g. `--video-ffmpeg-dir`).
- **Server auto-detection**: `-ServerExe`, `LLAMA_SERVER_EXE`, saved setting,
  then auto-detect next to the launcher / in `bin\` / `build\bin\` / PATH.
- **Safe stop**: while the server runs, only `Esc` (or `Ctrl+C`) asks to stop,
  and only a `Y` confirmation actually stops it.
- **Server logs**: stderr is written to a timestamped `server-log-*.txt`
  next to the launcher and tailed live in the console.
- **Tests**: `launcher\tests\Verify-Launcher.ps1` — 58 checks for quoting,
  validation, persistence round-trips and display logic.

## Requirements

- Windows, PowerShell 5.1 (the default on Windows 10/11)
- A `llama-server.exe` build (official prebuilt or self-built — any version
  with the flags you use; the launcher only assembles command lines)

## Quick start

Double-click `Start.bat`, or from a PowerShell prompt:

```powershell
powershell -ExecutionPolicy Bypass -File launcher\launcher.ps1
```

On first run the launcher asks where `llama-server.exe` is (the `.exe` itself
or its folder). It is remembered afterwards; pass `-ServerExe <path>` or
`-ServerExe auto` to change or reset it. `-ShowServer` prints where the
server resolves to, `-Help` prints usage.

## Layout

```
Start.bat                       double-click entry point
LICENSE                         MITNC-1.0
launcher\launcher.ps1           the launcher (single file)
launcher\i18n\en.ps1            English parameter descriptions
launcher\i18n\zh.ps1            Chinese parameter descriptions
launcher\i18n\README.md         description style guide
launcher\tests\Verify-Launcher.ps1   self-contained checks
launcher\launcher_state.json    local session state (gitignored, created on first run)
launcher\profiles.json          local profiles (gitignored, created on first run)
```

`launcher\launcher_state.json` and `launcher\profiles.json` are per-machine
data and are excluded from version control. See
`launcher\launcher_state.example.json` for the shape of a minimal state file.

## Notes

- The launcher only builds command lines; it does not bundle or download
  `llama-server.exe`.
- Parameters left empty are not sent (the server applies its own default).
  `Always` parameters are only emitted after you set them explicitly.
- Press `?` in the main menu for a help screen.

## License

MIT + NO CLAUDE License (MITNC-1.0) — see [LICENSE](LICENSE).
