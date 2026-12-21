# i18n Description Files — Style Guide

Parameter detail descriptions for the llama-server Super Launcher.
`en.ps1` (English) and `zh.ps1` (Chinese) are loaded by `launcher.ps1`
at startup (dot-sourced). If a file is missing or corrupt, the built-in
short descriptions in the registry are used.

## File rules

- UTF-8 **with BOM** + CRLF (PS 5.1 requirement; zh contains Chinese)
- One hashtable per file: `$script:DescDetail` (en) / `$script:DescDetailZh` (zh)
- Key = registry parameter name (lowercase, e.g. `ctx_size`)
- Unknown keys are ignored (version-drift safe); missing keys fall back
  to the built-in short description

## Description format — 4 elements, fixed order, no element may be omitted

1. **What** — what the parameter controls, in plain language.
   Obscure parameters: include the mechanism and the problem it solves.
2. **Value** — value format (range / options / type) + **default value**.
   Every parameter must show its default (or "none" / "off").
3. **Effect** — what each setting does. Rules by type:
   - Boolean: state the effect of **both** on and off
   - Enum: state the effect of each main option
   - Numeric: low-value vs high-value behavior (direction) + typical values
   - Special values (`0`, `-1`, `auto`): their meaning
4. **Context** — when it applies (e.g. "only for FIM"), when to leave the
   default ("leave the default unless you know why"), related parameters
   ("see X")

## Notation conventions

| What | Notation | Example |
|---|---|---|
| Range | `min-max` | `0.0-10.0` |
| Default | `(default: X)` | `(default: 0.8)` |
| Special values | `V = meaning` | `0 = off`, `-1 = auto` |
| Enum options | comma list + default | `none, linear, yarn (default: linear)` |
| Boolean | `on \| off` + default | `on \| off (default: on)` |
| Path | "Path to ..." | `Path to a .gguf file (default: none)` |
| List | "Comma-separated ..." | `Comma-separated device list (default: none)` |

## Length budget

- 3-6 lines, roughly 80-320 characters
- One information point per line; each line <= ~75 characters
  (console wraps at 80 columns)
- No markdown, at most 1 link (the description must stand alone)

## Hard rules

1. **EN/ZH information parity**: zh expresses the same 4 elements as en.
   Chinese must NOT compress away defaults, ranges, or interaction warnings.
2. **Zero missing defaults**: every entry shows the default value.
3. Technical terms (token, VRAM, KV cache, speculative decoding, RoPE)
   may stay in English in zh, with a short gloss on first use where needed.

## Adding a language

Create a new file (e.g. `ja.ps1`) defining `$script:DescDetailJa`, add a
load line in `launcher.ps1` (see the i18n loader block), and register the
language in the `L` (language) menu. Unknown keys in any file are ignored.
