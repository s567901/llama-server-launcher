# llama-server Launcher — Changelog

## v1.1

### Highlights

- **LoRA with per-adapter scale**: one unified adapter list — each adapter has its
  own scale factor. Scale 1.0 adapters emit via `--lora`; others via
  `--lora-scaled` (paths are made relative to the server directory, because
  upstream splits `--lora-scaled` on every `:` and absolute Windows paths fail
  parsing). Adapters on another drive fall back to scale 1.0 with a warning.
  Old `lora_scaled` settings migrate automatically.
- **First run**: if no model directory is set, the launcher asks for one before
  showing any menu. Only the model directory is mandatory; mmproj, draft and
  LoRA directories are optional.
- **Unified KV pool + per-slot cap**: new `kv_unified_per_slot` parameter —
  e.g. `-c 800000 --kv-unified --kv-unified-per-slot 524288` gives an 800k
  shared KV pool with a 524288 per-session cap. `ctx_size` cap raised to
  10,485,760.
- **Help rewritten as a quick start**: prerequisites, first-run steps,
  Esc/Ctrl+C, symbol legend, persistence.
- **Server logs in `log\`**: `server-log-*.txt` now go to a `log` subfolder
  instead of the launcher root.
- **Menu cleanup**: `[M]` and `[V]` removed — model picking lives in `[1]`,
  and `[C]` now shows and copies the full command. All pickers use 1-based
  numbering.

### Fixes

- Corrupt `@@JSON@@` state values no longer crash startup.
- Directory prompts no longer shift arguments (draft/LoRA directories are
  actually saved now).
- Lowercase `z` opens the MoE category; float input overflow no longer kills
  the script; `Get-ProfileDirty` is culture-invariant.
- LoRA scale parsing is culture-invariant (a `1.5` scale stays `1.5` under
  de-DE and similar locales).

---

## v1.1（中文）

### 主要更新

- **LoRA 每项独立比例**：统一的适配器列表，每个适配器有自己的缩放系数。
  1.0 走 `--lora`，其他走 `--lora-scaled`（路径自动转成相对服务端目录——
  上游按所有 `:` 切分，Windows 绝对路径会解析失败）。跨盘适配器回退为
  1.0 并警告。旧 `lora_scaled` 设置自动迁移。
- **首次运行**：没设模型目录时，先要求设定再显示任何菜单。唯一必填的是
  模型目录；mmproj、草稿、LoRA 目录都是可选的。
- **统一 KV 池 + 单槽上限**：新增 `kv_unified_per_slot` 参数——例如
  `-c 800000 --kv-unified --kv-unified-per-slot 524288` 是 800k 共享池 +
  每会话封顶 524288。`ctx_size` 上限放宽到 10,485,760。
- **帮助重写为快速开始**：准备物、首次运行三步、Esc/Ctrl+C、符号图例、
  持久化去向。
- **服务器日志进 `log\`**：`server-log-*.txt` 改写到 `log` 子文件夹，
  不再堆在启动器根目录。
- **菜单清理**：删除 `[M]` 和 `[V]`——选模型在 `[1]` 里，`[C]` 现在
  显示并复制完整命令。所有选择器统一 1 起编号。

### 修复

- 损坏的 `@@JSON@@` 状态值不再导致启动崩溃。
- 目录提示的参数错位已修复（草稿 / LoRA 目录现在能真正保存）。
- 小写 `z` 能打开 MoE 分类；float 输入溢出不再杀死脚本；
  `Get-ProfileDirty` 不再受区域文化影响。
- LoRA 比例解析与区域文化无关（de-DE 等小数逗号文化下 `1.5` 仍是 `1.5`）。
