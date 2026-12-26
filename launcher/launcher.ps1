<#
.SYNOPSIS
    llama-server Launcher - Full parameter control
    Persistence: profiles.json (manual save/load, delta-only) + launcher_state.json (automatic session state)

.DESCRIPTION
    Portable: the launcher runs from any directory and drives a llama-server.exe that
    may live anywhere. Resolution order (first hit wins):
      1. -ServerExe <path>            this run, and saved unless <path> is 'auto'
      2. $env:LLAMA_SERVER_EXE
      3. server_exe in launcher_state.json
      4. auto-detect: next to the launcher, in a bin\ or build\bin\ subfolder, then PATH
    <path> may be the .exe itself or the folder that contains it.

.EXAMPLE
    launcher.ps1 -ServerExe "D:\llama.cpp\infra\build-fa\bin"
    launcher.ps1 -ServerExe auto
    launcher.ps1 -ShowServer
#>

param(
    [string]$ServerExe,   # path to llama-server.exe, or the folder holding it; 'auto' clears the saved value
    [switch]$ShowServer,  # print where the server resolves to, then exit
    [switch]$Help         # print usage, then exit
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$profilesFile = Join-Path $scriptDir "profiles.json"
$stateFile = Join-Path $scriptDir "launcher_state.json"
$script:ProfileMap = [System.Collections.Specialized.OrderedDictionary]::new()   # case-sensitive profile names

# =============================================================================
# ENUM DEFINITIONS
# =============================================================================

$CacheTypes = @("f32", "f16", "bf16", "f8_e4m3", "q8_0", "q4_0", "q4_1", "iq4_nl", "q5_0", "q5_1")
$SplitModes = @("none", "layer", "row", "tensor")
$FlashAttnModes = @("on", "off", "auto")
$RopeScalingTypes = @("none", "linear", "yarn")
$NumaTypes = @("distribute", "isolate", "numactl")
$PoolingTypes = @("none", "mean", "cls", "last", "rank")
$SpecTypes = @("none", "draft-simple", "draft-eagle3", "draft-mtp", "draft-dflash", "draft-dspark", "ngram-cache", "ngram-simple", "ngram-map-k", "ngram-map-k4v", "ngram-mod")
$ReasoningFormats = @("none", "deepseek", "deepseek-legacy", "auto")
$ReasoningModes = @("on", "off", "auto")
$MirostatModes = @(0, 1, 2)
$LogColors = @("on", "off", "auto")
$SamplerList = @("penalties", "dry", "top_n_sigma", "top_k", "typ_p", "top_p", "min_p", "xtc", "temperature")
$SamplerSeqMap = @{
    "e" = "penalties"; "d" = "dry"; "s" = "top_n_sigma"
    "k" = "top_k"; "y" = "typ_p"; "p" = "top_p"; "m" = "min_p"
    "x" = "xtc"; "t" = "temperature"
}

# =============================================================================
# PARAMETER REGISTRY
# =============================================================================

$Registry = [ordered]@{
    # ---- Model Loading ----
    model         = @{ Flag = "-m";     Type = "file";   Default = "";       Cat = "Model";        Adv = $false; Desc = "Model path (.gguf)"; Always = $true }
    mmproj        = @{ Flag = "--mmproj"; Type = "file"; Default = "";       Cat = "Model";        Adv = $false; Desc = "Multimodal projector path (.gguf)" }
    alias         = @{ Flag = "--alias"; Type = "string"; Default = "";       Cat = "Model";        Adv = $false; Desc = "Model name alias (comma-separated)" }
    hf_repo       = @{ Flag = "-hf";    Type = "string"; Default = "";       Cat = "Model";        Adv = $true;  Desc = "HF repo <user>/<model>[:quant]" }
    hf_file       = @{ Flag = "-hff";   Type = "string"; Default = "";       Cat = "Model";        Adv = $true;  Desc = "HF model file override" }
    hf_token      = @{ Flag = "-hft";   Type = "string"; Default = "";       Cat = "Model";        Adv = $true;  Desc = "Hugging Face access token" }
    model_url     = @{ Flag = "-mu";    Type = "string"; Default = "";       Cat = "Model";        Adv = $true;  Desc = "Model download URL" }
    docker_repo   = @{ Flag = "-dr";    Type = "string"; Default = "";       Cat = "Model";        Adv = $true;  Desc = "Docker Hub repo [repo/]<model>[:quant]" }
    tags          = @{ Flag = "--tags";  Type = "string"; Default = "";       Cat = "Model";        Adv = $true;  Desc = "Model tags (informational)" }
    mmproj_url    = @{ Flag = "-mmu";   Type = "string"; Default = "";       Cat = "Model";        Adv = $true;  Desc = "Multimodal projector URL" }
    lazy_mode = @{ Flag = "-lzm"; Type = "enum"; Default = "auto"; Cat = "Model"; Adv = $true; Desc = "On-demand tensor reading"; EnumValues = @("auto", "on", "off") }
    list_devices = @{ Flag = "--list-devices"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Print device list and exit (diagnostic)" }
    check_tensors = @{ Flag = "--check-tensors"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Check model tensor data for invalid values" }
    shard = @{ Flag = "--ple"; Type = "string"; Default = ""; Cat = "Model"; Adv = $true; Desc = "Extra GGUF shards (comma-separated paths)" }
    # ---- Model presets (one-shot shortcuts; mutually exclusive) ----
    embd_gemma_default = @{ Flag = "--embd-gemma-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Gemma embeddings" }
    fim_qwen_1_5b_default = @{ Flag = "--fim-qwen-1.5b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Qwen FIM 1.5B" }
    fim_qwen_3b_default = @{ Flag = "--fim-qwen-3b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Qwen FIM 3B" }
    fim_qwen_7b_default = @{ Flag = "--fim-qwen-7b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Qwen FIM 7B" }
    fim_qwen_7b_spec = @{ Flag = "--fim-qwen-7b-spec"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Qwen FIM 7B with speculative" }
    fim_qwen_14b_spec = @{ Flag = "--fim-qwen-14b-spec"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Qwen FIM 14B with speculative" }
    fim_qwen_30b_default = @{ Flag = "--fim-qwen-30b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Qwen FIM 30B" }
    gpt_oss_20b_default = @{ Flag = "--gpt-oss-20b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: gpt-oss 20B" }
    gpt_oss_120b_default = @{ Flag = "--gpt-oss-120b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: gpt-oss 120B" }
    vision_gemma_4b_default = @{ Flag = "--vision-gemma-4b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Gemma vision 4B" }
    vision_gemma_12b_default = @{ Flag = "--vision-gemma-12b-default"; Type = "bool"; Default = $false; Cat = "Model"; Adv = $true; Desc = "Preset: Gemma vision 12B" }

    # ---- Context & Generation ----
    ctx_size      = @{ Flag = "-c";     Type = "int";    Default = 0;        Cat = "Context";      Adv = $false; Desc = "Prompt context size (0 = from model)"; Min = 0; Max = 10485760 }
    batch_size    = @{ Flag = "-b";     Type = "int";    Default = 2048;     Cat = "Context";      Adv = $false; Desc = "Logical maximum batch size"; Min = 1; Max = 131072 }
    ubatch_size   = @{ Flag = "-ub";    Type = "int";    Default = 512;      Cat = "Context";      Adv = $false; Desc = "Physical maximum batch size"; Min = 1; Max = 131072 }
    flash_attn    = @{ Flag = "-fa";    Type = "enum";   Default = "auto";   Cat = "Context";      Adv = $false; Desc = "Flash Attention"; EnumValues = $FlashAttnModes }
    n_predict     = @{ Flag = "-n";     Type = "int";    Default = -1;       Cat = "Context";      Adv = $false; Desc = "Max tokens to predict (-1 = infinity)"; Min = -1; Max = 1048576 }
    keep          = @{ Flag = "--keep";  Type = "int";    Default = 0;        Cat = "Context";      Adv = $true;  Desc = "Tokens to keep from initial prompt (-1 = all)"; Min = -1; Max = 1048576 }
    swa_full      = @{ Flag = "--swa-full"; Type = "bool"; Default = $false; Cat = "Context";      Adv = $true;  Desc = "Use full-size SWA cache" }
    perf          = @{ Flag = "--perf";  Type = "bool";   Default = $true;   Cat = "Context";      Adv = $true;  Desc = "Enable internal libllama performance timings" }
    escape        = @{ Flag = "-e";     Type = "bool";   Default = $true;    Cat = "Context";      Adv = $true;  Desc = "Process escape sequences (\\n, \\r, \\t)" }
    warmup        = @{ Flag = "--warmup"; Type = "bool"; Default = $true;    Cat = "Context";      Adv = $true;  Desc = "Perform warmup with empty run" }
    spm_infill    = @{ Flag = "--spm-infill"; Type = "bool"; Default = $false; Cat = "Context";     Adv = $true;  Desc = "Use SPM infill pattern (Suffix/Prefix/Middle)" }
    special       = @{ Flag = "-sp";    Type = "bool";   Default = $false;   Cat = "Context";      Adv = $true;  Desc = "Output special tokens" }
    ignore_eos    = @{ Flag = "--ignore-eos"; Type = "bool"; Default = $false; Cat = "Context";     Adv = $true;  Desc = "Ignore EOS token, continue generating" }

    # ---- GPU & Multi-GPU ----
    ngl           = @{ Flag = "-ngl";   Type = "string"; Default = "auto";   Cat = "GPU";          Adv = $false; Desc = "GPU layers (number, 'auto', or 'all')" }
    split_mode    = @{ Flag = "-sm";    Type = "enum";   Default = "layer";  Cat = "GPU";          Adv = $false; Desc = "Multi-GPU split mode"; EnumValues = $SplitModes }
    main_gpu      = @{ Flag = "-mg";    Type = "int";    Default = 0;        Cat = "GPU";          Adv = $false; Desc = "Main GPU index"; Min = 0; Max = 16 }
    tensor_split  = @{ Flag = "-ts";    Type = "string"; Default = "";       Cat = "GPU";          Adv = $true;  Desc = "Per-GPU model proportions (e.g. 3,1)" }
    fit           = @{ Flag = "--fit";   Type = "enum";   Default = "on";     Cat = "GPU";          Adv = $true;  Desc = "Auto-adjust args to fit device memory"; EnumValues = @("on", "off") }
    fit_target    = @{ Flag = "-fitt";  Type = "string"; Default = "";       Cat = "GPU";          Adv = $true;  Desc = "Target margin per device for --fit (MiB)" }
    fit_ctx       = @{ Flag = "-fitc";  Type = "int";    Default = 4096;     Cat = "GPU";          Adv = $true;  Desc = "Minimum ctx size for --fit"; Min = 0; Max = 1048576 }
    device        = @{ Flag = "-dev";   Type = "string"; Default = "";       Cat = "GPU";          Adv = $true;  Desc = "Comma-separated device list for offloading" }
    rpc           = @{ Flag = "--rpc";   Type = "string"; Default = "";       Cat = "GPU";          Adv = $true;  Desc = "RPC servers list (host:port,...)" }
    op_offload    = @{ Flag = "--op-offload"; Type = "bool"; Default = $true; Cat = "GPU";          Adv = $true;  Desc = "Offload host tensor operations to device" }

    # ---- CPU & Threads ----
    threads       = @{ Flag = "-t";     Type = "int";    Default = -1;       Cat = "CPU";          Adv = $false; Desc = "CPU threads for generation (-1 = auto)"; Min = -1; Max = 512 }
    threads_batch = @{ Flag = "-tb";    Type = "int";    Default = -1;       Cat = "CPU";          Adv = $false; Desc = "CPU threads for batch/prompt processing"; Min = -1; Max = 512 }
    cpu_mask      = @{ Flag = "-C";     Type = "string"; Default = "";       Cat = "CPU";          Adv = $true;  Desc = "CPU affinity mask (hex)" }
    cpu_range     = @{ Flag = "-Cr";    Type = "string"; Default = "";       Cat = "CPU";          Adv = $true;  Desc = "CPU affinity range (lo-hi)" }
    cpu_strict    = @{ Flag = "--cpu-strict"; Type = "bool"; Default = $false; NeedsValue = $true; Cat = "CPU";         Adv = $true;  Desc = "Strict CPU placement" }
    prio          = @{ Flag = "--prio";  Type = "enum";   Default = "0";      Cat = "CPU";          Adv = $true;  Desc = "Process priority (-1=low to 3=realtime)"; EnumValues = @("-1", "0", "1", "2", "3") }
    poll          = @{ Flag = "--poll";  Type = "int";    Default = 50;       Cat = "CPU";          Adv = $true;  Desc = "Polling level (0 = no polling)"; Min = 0; Max = 100 }
    cpu_mask_batch    = @{ Flag = "-Cb"; Type = "string"; Default = "";      Cat = "CPU";          Adv = $true;  Desc = "CPU affinity mask for batch" }
    cpu_range_batch   = @{ Flag = "-Crb"; Type = "string"; Default = "";     Cat = "CPU";          Adv = $true;  Desc = "CPU affinity range for batch" }
    cpu_strict_batch  = @{ Flag = "--cpu-strict-batch"; Type = "bool"; Default = $false; NeedsValue = $true; Cat = "CPU"; Adv = $true; Desc = "Strict CPU placement batch" }
    prio_batch        = @{ Flag = "--prio-batch"; Type = "enum"; Default = "0"; Cat = "CPU";       Adv = $true;  Desc = "Batch process priority"; EnumValues = @("-1", "0", "1", "2", "3") }
    poll_batch        = @{ Flag = "--poll-batch"; Type = "int"; Default = 50; Cat = "CPU";         Adv = $true;  Desc = "Batch polling level"; Min = 0; Max = 100 }
    threads_http      = @{ Flag = "--threads-http"; Type = "int"; Default = -1; Cat = "CPU";       Adv = $true;  Desc = "HTTP request processing threads"; Min = -1; Max = 512 }

    # ---- KV Cache & Memory ----
    cache_type_k  = @{ Flag = "-ctk";   Type = "enum";   Default = "f16";    Cat = "KV Cache";     Adv = $false; Desc = "K cache data type"; EnumValues = $CacheTypes }
    cache_type_v  = @{ Flag = "-ctv";   Type = "enum";   Default = "f16";    Cat = "KV Cache";     Adv = $false; Desc = "V cache data type"; EnumValues = $CacheTypes }
    # Always: the server inherits these from -ctk/-ctv when unset, so an explicit
    # f16 (e.g. q4_1 global layers + f16 SWA layers) must be sent even at default.
    # $null (unsent) = inherit; set a value = emit it.
    cache_type_k_swa = @{ Flag = "--cache-type-k-swa"; Type = "enum"; Default = "f16"; Always = $true; Cat = "KV Cache"; Adv = $false; Desc = "K cache data type for SWA layers (default: same as -ctk)"; EnumValues = $CacheTypes }
    cache_type_v_swa = @{ Flag = "--cache-type-v-swa"; Type = "enum"; Default = "f16"; Always = $true; Cat = "KV Cache"; Adv = $false; Desc = "V cache data type for SWA layers (default: same as -ctv)"; EnumValues = $CacheTypes }
    cache_ram     = @{ Flag = "-cram";  Type = "int";    Default = 8192;     Cat = "KV Cache";     Adv = $false; Desc = "Max cache size in MiB (-1 = no limit, 0 = disable)"; Min = -1; Max = 1048576 }
    kv_offload    = @{ Flag = "-kvo";   Type = "bool";   Default = $true;    Cat = "KV Cache";     Adv = $false; Desc = "KV cache GPU offloading" }
    kv_unified    = @{ Flag = "-kvu";   Type = "bool";   Default = $false;    Cat = "KV Cache";     Adv = $true;  Desc = "Unified KV buffer across sequences" }
    kv_unified_per_slot = @{ Flag = "--kv-unified-per-slot"; Type = "int"; Default = 0; Cat = "KV Cache"; Adv = $true; Desc = "Per-slot context cap with --kv-unified (0 = unset)"; Min = 0; Max = 1048576 }
    cache_disk = @{ Flag = "-cdisk"; Type = "string"; Default = ""; Cat = "KV Cache"; Adv = $true; Desc = "Disk prompt cache directory (experimental, requires cache-ram)" }
    cache_disk_max_size = @{ Flag = "--cache-disk-max-size"; Type = "int"; Default = -1; Cat = "KV Cache"; Adv = $true; Desc = "Disk prompt cache max size (MiB, -1 = no limit)"; Min = -1; Max = 1048576 }
    cache_disk_min_tokens = @{ Flag = "--cache-disk-min-tokens"; Type = "int"; Default = 1024; Cat = "KV Cache"; Adv = $true; Desc = "Min tokens to save to disk prompt cache"; Min = 0; Max = 1048576 }
    kv_unified_preempt = @{ Flag = "--kv-unified-preempt"; Type = "bool"; Default = $true; Cat = "KV Cache"; Adv = $true; Desc = "Pause newest request when unified KV is full (requires --kv-unified)" }
    cache_idle_slots = @{ Flag = "--cache-idle-slots"; Type = "bool"; Default = $true; Cat = "KV Cache"; Adv = $true; Desc = "Save/clear idle slots on new task" }
    context_shift = @{ Flag = "--context-shift"; Type = "bool"; Default = $false; Cat = "KV Cache";  Adv = $true;  Desc = "Context shift on infinite generation" }
    cache_reuse   = @{ Flag = "--cache-reuse"; Type = "int"; Default = 0;    Cat = "KV Cache";     Adv = $true;  Desc = "Min chunk size for KV shift cache reuse"; Min = 0; Max = 1048576 }
    cache_prompt  = @{ Flag = "--cache-prompt"; Type = "bool"; Default = $true; Cat = "KV Cache";   Adv = $true;  Desc = "Prompt caching" }
    load_mode     = @{ Flag = "-lm";    Type = "enum";   Default = "auto";   Cat = "KV Cache";     Adv = $true;  Desc = "Model loading mode (auto/none/mmap/mlock/mmap+mlock/dio)"; EnumValues = @("auto", "none", "mmap", "mlock", "mmap+mlock", "dio") }
    repack        = @{ Flag = "--repack"; Type = "bool";  Default = $true;    Cat = "KV Cache";     Adv = $true;  Desc = "Weight repacking" }
    no_host       = @{ Flag = "--no-host"; Type = "bool"; Default = $false;   Cat = "KV Cache";     Adv = $true;  Desc = "Bypass host buffer" }

    # ---- Sampling - Core ----
    temp          = @{ Flag = "--temp";  Type = "float";  Default = 0.8;      Cat = "Sampling";     Adv = $false; Desc = "Temperature (0.0-10.0)"; Min = 0.0; Max = 10.0 }
    top_k         = @{ Flag = "--top-k"; Type = "int";    Default = 40;       Cat = "Sampling";     Adv = $false; Desc = "Top-K sampling (0 = disabled)"; Min = 0; Max = 10000 }
    top_p         = @{ Flag = "--top-p"; Type = "float";  Default = 0.95;     Cat = "Sampling";     Adv = $false; Desc = "Top-P nucleus sampling (1.0 = disabled)"; Min = 0.0; Max = 1.0 }
    min_p         = @{ Flag = "--min-p"; Type = "float";  Default = 0.05;     Cat = "Sampling";     Adv = $false; Desc = "Min-P sampling (0.0 = disabled)"; Min = 0.0; Max = 1.0 }
    top_n_sigma   = @{ Flag = "--top-n-sigma"; Type = "float"; Default = -1.0; Cat = "Sampling";   Adv = $false; Desc = "Top-N-Sigma sampling (-1.0 = disabled)"; Min = -1.0; Max = 100.0 }
    typical_p     = @{ Flag = "--typical-p"; Type = "float"; Default = 1.0;   Cat = "Sampling";     Adv = $true;  Desc = "Locally typical sampling (1.0 = disabled)"; Min = 0.0; Max = 1.0 }
    repeat_last_n = @{ Flag = "--repeat-last-n"; Type = "int"; Default = 64;  Cat = "Sampling";     Adv = $false; Desc = "Tokens for penalty consideration (0 = disable)"; Min = 0; Max = 65536 }
    repeat_penalty    = @{ Flag = "--repeat-penalty"; Type = "float"; Default = 1.0; Cat = "Sampling"; Adv = $false; Desc = "Repeat penalty (1.0 = disabled)"; Min = 1.0; Max = 100.0 }
    presence_penalty  = @{ Flag = "--presence-penalty"; Type = "float"; Default = 0.0; Cat = "Sampling"; Adv = $false; Desc = "Presence penalty (-2.0 to 2.0)"; Min = -2.0; Max = 2.0 }
    frequency_penalty = @{ Flag = "--frequency-penalty"; Type = "float"; Default = 0.0; Cat = "Sampling"; Adv = $false; Desc = "Frequency penalty (0.0 = disabled)"; Min = 0.0; Max = 100.0 }
    seed          = @{ Flag = "-s";     Type = "int";    Default = -1;       Cat = "Sampling";     Adv = $true;  Desc = "RNG seed (-1 = random)"; Min = -1; Max = 4294967295 }

    # ---- Sampling - Advanced ----
    xtc_probability  = @{ Flag = "--xtc-probability"; Type = "float"; Default = 0.0; Cat = "Sampling Adv"; Adv = $true; Desc = "XTC probability (0.0 = disabled)"; Min = 0.0; Max = 1.0 }
    xtc_threshold   = @{ Flag = "--xtc-threshold"; Type = "float"; Default = 0.1; Cat = "Sampling Adv"; Adv = $true; Desc = "XTC threshold (1.0 = disabled)"; Min = 0.0; Max = 1.0 }
    dry_multiplier  = @{ Flag = "--dry-multiplier"; Type = "float"; Default = 0.0; Cat = "Sampling Adv"; Adv = $true; Desc = "DRY sampling multiplier (0.0 = disabled)"; Min = 0.0; Max = 100.0 }
    dry_base        = @{ Flag = "--dry-base"; Type = "float"; Default = 1.75; Cat = "Sampling Adv"; Adv = $true; Desc = "DRY sampling base value"; Min = 0.0; Max = 100.0 }
    dry_allowed_length = @{ Flag = "--dry-allowed-length"; Type = "int"; Default = 2; Cat = "Sampling Adv"; Adv = $true; Desc = "DRY allowed length"; Min = 0; Max = 100 }
    dry_penalty_last_n = @{ Flag = "--dry-penalty-last-n"; Type = "int"; Default = 64;  Cat = "Sampling Adv"; Adv = $true; Desc = "DRY penalty last n tokens (0 = disable, 64 = default)"; Min = 0; Max = 65536 }
    dry_sequence_breaker = @{ Flag = "--dry-sequence-breaker"; Type = "string"; Default = ""; Cat = "Sampling Adv"; Adv = $true; Desc = "DRY sequence breaker chars" }
    adaptive_target = @{ Flag = "--adaptive-target"; Type = "float"; Default = -1.0; Cat = "Sampling Adv"; Adv = $true; Desc = "Adaptive-P target prob (negative = disabled)"; Min = -1.0; Max = 1.0 }
    adaptive_decay  = @{ Flag = "--adaptive-decay"; Type = "float"; Default = 0.90; Cat = "Sampling Adv"; Adv = $true; Desc = "Adaptive-P decay rate (0.0-0.99)"; Min = 0.0; Max = 0.99 }
    dynatemp_range  = @{ Flag = "--dynatemp-range"; Type = "float"; Default = 0.0; Cat = "Sampling Adv"; Adv = $true; Desc = "Dynamic temperature range (0.0 = disabled)"; Min = 0.0; Max = 100.0 }
    dynatemp_exp    = @{ Flag = "--dynatemp-exp"; Type = "float"; Default = 1.0; Cat = "Sampling Adv"; Adv = $true; Desc = "Dynamic temperature exponent"; Min = 0.0; Max = 100.0 }
    mirostat        = @{ Flag = "--mirostat"; Type = "enum"; Default = 0; Cat = "Sampling Adv"; Adv = $true; Desc = "Mirostat sampling (0=disabled, 1=v1, 2=v2)"; EnumValues = $MirostatModes }
    mirostat_lr     = @{ Flag = "--mirostat-lr"; Type = "float"; Default = 0.1; Cat = "Sampling Adv"; Adv = $true; Desc = "Mirostat learning rate (eta)"; Min = 0.0; Max = 1.0 }
    mirostat_ent    = @{ Flag = "--mirostat-ent"; Type = "float"; Default = 5.0; Cat = "Sampling Adv"; Adv = $true; Desc = "Mirostat target entropy (tau)"; Min = 0.0; Max = 100.0 }
    samplers        = @{ Flag = "--samplers"; Type = "sampler_chain"; Default = "penalties;dry;top_n_sigma;top_k;typ_p;top_p;min_p;xtc;temperature"; Cat = "Sampling Adv"; Adv = $true; Desc = "Sampler chain (; separated)" }
    sampler_seq     = @{ Flag = "--sampling-seq"; Type = "string"; Default = ""; Cat = "Sampling Adv"; Adv = $true; Desc = "Simplified sampler sequence" }
    logit_bias      = @{ Flag = "-l"; Type = "logit_bias"; Default = @(); Cat = "Sampling Adv"; Adv = $true; Desc = "Token logit biases (multiple)" }
    grammar         = @{ Flag = "--grammar"; Type = "string"; Default = ""; Cat = "Sampling Adv"; Adv = $true; Desc = "BNF grammar constraint" }
    grammar_file    = @{ Flag = "--grammar-file"; Type = "file"; Default = ""; Cat = "Sampling Adv"; Adv = $true; Desc = "File to read grammar from" }
    json_schema     = @{ Flag = "-j"; Type = "string"; Default = ""; Cat = "Sampling Adv"; Adv = $true; Desc = "JSON schema constraint" }
    json_schema_file = @{ Flag = "-jf"; Type = "file"; Default = ""; Cat = "Sampling Adv"; Adv = $true; Desc = "File to read JSON schema from" }
    backend_sampling = @{ Flag = "-bs"; Type = "bool"; Default = $false; Cat = "Sampling Adv"; Adv = $true; Desc = "Backend sampling (experimental)" }

    # ---- Server & Network ----
    host          = @{ Flag = "--host";  Type = "string"; Default = "127.0.0.1"; Cat = "Server";    Adv = $false; Desc = "Listen address (or .sock path)" }
    port          = @{ Flag = "--port";  Type = "int";    Default = 9931;     Cat = "Server";       Adv = $false; Desc = "Listen port (0 = any free port)"; Min = 0; Max = 65535; Always = $true }
    path          = @{ Flag = "--path";  Type = "string"; Default = "";       Cat = "Server";       Adv = $false; Desc = "Static files serving path" }
    api_key       = @{ Flag = "--api-key"; Type = "string"; Default = "";     Cat = "Server";       Adv = $true;  Desc = "API key for auth (comma-separated)" }
    api_key_file  = @{ Flag = "--api-key-file"; Type = "file"; Default = "";  Cat = "Server";       Adv = $true;  Desc = "File containing API keys" }
    ssl_key_file  = @{ Flag = "--ssl-key-file"; Type = "file"; Default = "";  Cat = "Server";       Adv = $true;  Desc = "SSL private key PEM file" }
    ssl_cert_file = @{ Flag = "--ssl-cert-file"; Type = "file"; Default = ""; Cat = "Server";       Adv = $true;  Desc = "SSL certificate PEM file" }
    timeout       = @{ Flag = "-to";    Type = "int";    Default = 3600;      Cat = "Server";       Adv = $true;  Desc = "Server read/write timeout (seconds)"; Min = 1; Max = 86400 }
    api_prefix    = @{ Flag = "--api-prefix"; Type = "string"; Default = "";  Cat = "Server";       Adv = $true;  Desc = "API prefix path" }
    reuse_port    = @{ Flag = "--reuse-port"; Type = "bool"; Default = $false; Cat = "Server";      Adv = $true;  Desc = "Allow multiple sockets on same port" }
    webui         = @{ Flag = "--webui";  Type = "bool";  Default = $true;    Cat = "Server";       Adv = $true;  Desc = "Enable Web UI" }
    webui_config  = @{ Flag = "--webui-config"; Type = "string"; Default = ""; Cat = "Server";      Adv = $true;  Desc = "WebUI default settings JSON" }
    webui_mcp_proxy = @{ Flag = "--webui-mcp-proxy"; Type = "bool"; Default = $false; Cat = "Server"; Adv = $true; Desc = "Enable WebUI MCP CORS proxy" }
    tools         = @{ Flag = "--tools";  Type = "string"; Default = "";       Cat = "Server";       Adv = $true;  Desc = "Built-in tools for AI agents (e.g. 'all')" }
    embedding     = @{ Flag = "--embeddings"; Type = "bool"; Default = $false; Cat = "Server";      Adv = $true;  Desc = "Enable /v1/embeddings endpoint" }
    reranking     = @{ Flag = "--reranking"; Type = "bool"; Default = $false; Cat = "Server";       Adv = $true;  Desc = "Enable /v1/rerank endpoint" }
    metrics       = @{ Flag = "--metrics"; Type = "bool"; Default = $false;   Cat = "Server";       Adv = $true;  Desc = "Enable Prometheus /metrics endpoint" }
    props         = @{ Flag = "--props";  Type = "bool";  Default = $false;   Cat = "Server";       Adv = $true;  Desc = "Enable POST /props global properties" }
    slots_endpoint = @{ Flag = "--slots";  Type = "bool";  Default = $true;   Cat = "Server";       Adv = $true;  Desc = "Expose /slots monitoring endpoint" }
    slot_save_path = @{ Flag = "--slot-save-path"; Type = "string"; Default = ""; Cat = "Server";    Adv = $true;  Desc = "Path to save slot KV cache" }
    media_path     = @{ Flag = "--media-path"; Type = "string"; Default = "";  Cat = "Server";       Adv = $true;  Desc = "Directory for local media files" }
    embd_normalize    = @{ Flag = "--embd-normalize"; Type = "int"; Default = 2; Cat = "Server";    Adv = $true;  Desc = "Embedding normalisation (-1=none, 0=max abs int16, 1=taxicab, 2=euclidean, >2=p-norm)"; Min = -1; Max = 100 }
    sse_ping_interval = @{ Flag = "--sse-ping-interval"; Type = "int"; Default = 30; Cat = "Server"; Adv = $true;  Desc = "SSE ping interval in seconds (-1 = disabled)"; Min = -1; Max = 86400 }
    webui_config_file = @{ Flag = "--ui-config-file"; Type = "string"; Default = ""; Cat = "Server"; Adv = $true;  Desc = "WebUI default settings JSON file path" }
    cors_origins      = @{ Flag = "--cors-origins"; Type = "string"; Default = "*"; Cat = "Server";  Adv = $true;  Desc = "CORS allowed origins (comma-separated, * = any)" }
    cors_methods      = @{ Flag = "--cors-methods"; Type = "string"; Default = "GET, POST, DELETE, OPTIONS"; Cat = "Server"; Adv = $true;  Desc = "CORS allowed methods" }
    cors_headers      = @{ Flag = "--cors-headers"; Type = "string"; Default = "*"; Cat = "Server";  Adv = $true;  Desc = "CORS allowed headers" }
    cors_credentials  = @{ Flag = "--cors-credentials"; Type = "bool"; Default = $true; Cat = "Server"; Adv = $true;  Desc = "Allow CORS credentials" }
    tools_runtime     = @{ Flag = "--tools-runtime"; Type = "string"; Default = "none"; Cat = "Server"; Adv = $true;  Desc = "Tools runtime (none, docker:<image>, podman:<image>, ssh:<target>, ...)" }
    mcp_servers_config = @{ Flag = "--mcp-servers-config"; Type = "string"; Default = ""; Cat = "Server"; Adv = $true;  Desc = "MCP server definitions JSON file (Cursor-compatible)" }
    mcp_servers_json  = @{ Flag = "--mcp-servers-json"; Type = "string"; Default = ""; Cat = "Server"; Adv = $true;  Desc = "MCP server definitions inline JSON (Cursor-compatible)" }
    agent             = @{ Flag = "--agent"; Type = "bool"; Default = $false; Cat = "Server";      Adv = $true;  Desc = "Enable CORS proxy + all built-in tools (not for untrusted env)" }
    models_dir        = @{ Flag = "--models-dir"; Type = "string"; Default = ""; Cat = "Server";    Adv = $true;  Desc = "Router server: models directory" }
    models_preset     = @{ Flag = "--models-preset"; Type = "string"; Default = ""; Cat = "Server"; Adv = $true;  Desc = "Router server: model presets INI file" }
    models_max        = @{ Flag = "--models-max"; Type = "int"; Default = 4; Cat = "Server";        Adv = $true;  Desc = "Router server: max models loaded (0 = unlimited)"; Min = 0; Max = 256 }
    models_autoload   = @{ Flag = "--models-autoload"; Type = "bool"; Default = $true; Cat = "Server"; Adv = $true;  Desc = "Router server: auto-load models" }
    connect = @{ Flag = "--connect"; Type = "bool"; Default = $false; Cat = "Server"; Adv = $true; Desc = "Open a peer-to-peer tunnel (experimental)" }
    connect_code = @{ Flag = "--connect-code"; Type = "string"; Default = ""; Cat = "Server"; Adv = $true; Desc = "40-character code for --connect (empty = generate)" }
    models_memory_margin = @{ Flag = "--models-memory-margin"; Type = "int"; Default = 0; Cat = "Server"; Adv = $true; Desc = "Router: MiB of device memory to keep free per device (0 = disabled)"; Min = 0; Max = 1048576 }
    service_sock = @{ Flag = "--service-sock"; Type = "string"; Default = ""; Cat = "Server"; Adv = $true; Desc = "Router: UNIX socket (.sock) of the service API" }
    ui_mcp_proxy_allow_private_urls = @{ Flag = "--ui-mcp-proxy-allow-private-urls"; Type = "bool"; Default = $false; Cat = "Server"; Adv = $true; Desc = "Allow MCP CORS proxy to reach local/private addresses" }
    allow_unauthenticated_tools = @{ Flag = "--allow-unauthenticated-tools"; Type = "bool"; Default = $false; Cat = "Server"; Adv = $true; Desc = "Allow tools/MCP without API key on non-loopback (trusted networks only)" }
    media_allow_private_urls = @{ Flag = "--media-allow-private-urls"; Type = "bool"; Default = $false; Cat = "Server"; Adv = $true; Desc = "Allow http(s) media URLs pointing to local/private addresses" }

    # ---- Parallel & Concurrency ----
    parallel      = @{ Flag = "-np";    Type = "int";    Default = -1;      Always = $true; Cat = "Parallel";     Adv = $false; Desc = "Number of server slots (-1 = auto, server uses 4)"; Min = -1; Max = 256 }
    cont_batching = @{ Flag = "-cb";    Type = "bool";   Default = $true;    Cat = "Parallel";     Adv = $false; Desc = "Continuous (dynamic) batching" }
    slot_prompt_similarity = @{ Flag = "-sps"; Type = "float"; Default = 0.10; Cat = "Parallel";   Adv = $true;  Desc = "Slot prompt similarity threshold (0.0 = disabled)"; Min = 0.0; Max = 1.0 }
    sleep_idle_seconds = @{ Flag = "--sleep-idle-seconds"; Type = "int"; Default = -1; Cat = "Parallel"; Adv = $true; Desc = "Seconds of idleness before sleep (-1 = disabled)"; Min = -1; Max = 86400 }
    ctx_checkpoints   = @{ Flag = "-ctxcp"; Type = "int"; Default = 32;      Cat = "Parallel";     Adv = $true;  Desc = "Max checkpoints per slot"; Min = 0; Max = 1024 }
    checkpoint_min_step = @{ Flag = "-cms";  Type = "int";  Default = 8192;   Cat = "Parallel";     Adv = $true;  Desc = "Min spacing between context checkpoints (0 = no minimum)"; Min = 0; Max = 1048576 }

    # ---- Chat Templates ----
    jinja         = @{ Flag = "--jinja";  Type = "bool";  Default = $true;    Cat = "Chat";         Adv = $false; Desc = "Use Jinja template engine" }
    chat_template = @{ Flag = "--chat-template"; Type = "string"; Default = ""; Cat = "Chat";        Adv = $false; Desc = "Custom Jinja chat template (50+ built-in)" }
    chat_template_file = @{ Flag = "--chat-template-file"; Type = "file"; Default = ""; Cat = "Chat"; Adv = $true; Desc = "File with custom chat template" }
    chat_template_kwargs = @{ Flag = "--chat-template-kwargs"; Type = "string"; Default = ""; Cat = "Chat"; Adv = $true; Desc = "Template parser extra args (JSON)" }
    reasoning_format = @{ Flag = "--reasoning-format"; Type = "enum"; Default = "auto"; Cat = "Chat"; Adv = $false; Desc = "Reasoning/thinking tag format"; EnumValues = $ReasoningFormats }
    reasoning      = @{ Flag = "-rea";   Type = "enum";   Default = "auto";   Cat = "Chat";         Adv = $true;  Desc = "Reasoning in chat"; EnumValues = $ReasoningModes }
    reasoning_effort = @{ Flag = "--reasoning-effort"; Type = "string"; Default = "default"; Cat = "Chat"; Adv = $false; Desc = "Reasoning effort level (default/minimal/low/medium/high/xhigh/max)" }
    reasoning_preserve = @{ Flag = "--reasoning-preserve"; Type = "bool"; Default = $true;  Cat = "Chat"; Adv = $true; Desc = "Preserve reasoning trace in full history" }
    reasoning_budget = @{ Flag = "--reasoning-budget"; Type = "int"; Default = -1; Cat = "Chat";      Adv = $true;  Desc = "Token budget for thinking (-1 = unrestricted)"; Min = -1; Max = 1048576 }
    reasoning_budget_message = @{ Flag = "--reasoning-budget-message"; Type = "string"; Default = ""; Cat = "Chat"; Adv = $true; Desc = "Message injected when budget exhausted" }
    skip_chat_parsing = @{ Flag = "--skip-chat-parsing"; Type = "bool"; Default = $false; Cat = "Chat"; Adv = $true; Desc = "Force pure content parser" }
    prefill_assistant = @{ Flag = "--prefill-assistant"; Type = "bool"; Default = $true; Cat = "Chat"; Adv = $true; Desc = "Prefill assistant response" }
    chat_input_special = @{ Flag = "--chat-input-special"; Type = "bool"; Default = $true; Cat = "Chat"; Adv = $true; Desc = "Parse special tokens from user input messages" }

    # ---- RoPE Scaling ----
    rope_scaling  = @{ Flag = "--rope-scaling"; Type = "enum"; Default = "linear"; Cat = "RoPE";     Adv = $true;  Desc = "RoPE frequency scaling method"; EnumValues = $RopeScalingTypes }
    rope_scale    = @{ Flag = "--rope-scale"; Type = "float"; Default = 0.0;   Cat = "RoPE";         Adv = $true;  Desc = "RoPE context scaling factor"; Min = 0.0; Max = 1000.0 }
    rope_freq_base = @{ Flag = "--rope-freq-base"; Type = "float"; Default = 0.0; Cat = "RoPE";       Adv = $true;  Desc = "RoPE base frequency (0 = from model)"; Min = 0.0; Max = 100000000.0 }
    rope_freq_scale = @{ Flag = "--rope-freq-scale"; Type = "float"; Default = 0.0; Cat = "RoPE";     Adv = $true;  Desc = "RoPE frequency scaling factor"; Min = 0.0; Max = 1000.0 }
    yarn_orig_ctx = @{ Flag = "--yarn-orig-ctx"; Type = "int"; Default = 0;    Cat = "RoPE";         Adv = $true;  Desc = "YaRN: original context size (0 = model default)"; Min = 0; Max = 1048576 }
    yarn_ext_factor = @{ Flag = "--yarn-ext-factor"; Type = "float"; Default = -1.0; Cat = "RoPE";    Adv = $true;  Desc = "YaRN: extrapolation mix factor"; Min = -1.0; Max = 100.0 }
    yarn_attn_factor = @{ Flag = "--yarn-attn-factor"; Type = "float"; Default = -1.0; Cat = "RoPE";  Adv = $true;  Desc = "YaRN: attention magnitude scale"; Min = -1.0; Max = 100.0 }
    yarn_beta_slow = @{ Flag = "--yarn-beta-slow"; Type = "float"; Default = -1.0; Cat = "RoPE";      Adv = $true;  Desc = "YaRN: high correction dim (alpha)"; Min = -1.0; Max = 100.0 }
    yarn_beta_fast = @{ Flag = "--yarn-beta-fast"; Type = "float"; Default = -1.0; Cat = "RoPE";      Adv = $true;  Desc = "YaRN: low correction dim (beta)"; Min = -1.0; Max = 100.0 }

    # ---- Speculative Decoding ----
    spec_draft_model     = @{ Flag = "-md"; Type = "file"; Default = "";      Cat = "Speculative";  Adv = $true; Desc = "Draft model path for speculative decoding" }
    spec_type            = @{ Flag = "--spec-type"; Type = "enum"; Default = "none"; Cat = "Speculative"; Adv = $true; Desc = "Speculative decoding type"; EnumValues = $SpecTypes }
    spec_draft_n_max     = @{ Flag = "--spec-draft-n-max"; Type = "int"; Default = 3; Always = $true; Cat = "Speculative"; Adv = $true; Desc = "Max draft tokens for speculative decoding"; Min = 1; Max = 1024 }
    spec_draft_n_min     = @{ Flag = "--spec-draft-n-min"; Type = "int"; Default = 0; Cat = "Speculative"; Adv = $true; Desc = "Min draft tokens for speculative decoding"; Min = 0; Max = 1024 }
    draft_p_split        = @{ Flag = "--draft-p-split"; Type = "float"; Default = 0.10; Cat = "Speculative"; Adv = $true; Desc = "Speculative decoding split probability"; Min = 0.0; Max = 1.0 }
    draft_p_min          = @{ Flag = "--draft-p-min"; Type = "float"; Default = 0.0; Always = $true; Cat = "Speculative"; Adv = $true; Desc = "Min speculative probability (greedy)"; Min = 0.0; Max = 1.0 }
    spec_draft_ngl       = @{ Flag = "-ngld"; Type = "string"; Default = "auto"; Cat = "Speculative"; Adv = $true; Desc = "Draft model GPU layers" }
    spec_draft_device    = @{ Flag = "-devd"; Type = "string"; Default = ""; Cat = "Speculative"; Adv = $true; Desc = "Draft model device list" }
    cpu_moe_draft        = @{ Flag = "-cmoed"; Type = "bool"; Default = $false; Cat = "Speculative"; Adv = $true; Desc = "Keep draft MoE weights on CPU" }
    spec_ngram_mod_n_min  = @{ Flag = "--spec-ngram-mod-n-min"; Type = "int"; Default = 48; Cat = "Speculative"; Adv = $true; Desc = "Ngram-mod min tokens"; Min = 1; Max = 1024 }
    spec_ngram_mod_n_max  = @{ Flag = "--spec-ngram-mod-n-max"; Type = "int"; Default = 64; Cat = "Speculative"; Adv = $true; Desc = "Ngram-mod max tokens"; Min = 1; Max = 1024 }
    spec_ngram_mod_n_match = @{ Flag = "--spec-ngram-mod-n-match"; Type = "int"; Default = 24; Cat = "Speculative"; Adv = $true; Desc = "Ngram-mod lookup length"; Min = 1; Max = 1024 }
    spec_draft_type_k     = @{ Flag = "-ctkd";  Type = "enum";   Default = "f16";   Cat = "Speculative";  Adv = $true; Desc = "Draft model K cache data type"; EnumValues = $CacheTypes }
    spec_draft_type_v     = @{ Flag = "-ctvd";  Type = "enum";   Default = "f16";   Cat = "Speculative";  Adv = $true; Desc = "Draft model V cache data type"; EnumValues = $CacheTypes }
    spec_draft_hf         = @{ Flag = "-hfd";   Type = "string"; Default = "";      Cat = "Speculative";  Adv = $true; Desc = "HF draft model repo <user>/<model>[:quant]" }
    spec_draft_threads    = @{ Flag = "-td";    Type = "int";    Default = -1;      Cat = "Speculative";  Adv = $true; Desc = "Draft model CPU threads (-1 = auto)"; Min = -1; Max = 512 }
    spec_draft_threads_batch = @{ Flag = "-tbd"; Type = "int";   Default = -1;      Cat = "Speculative";  Adv = $true; Desc = "Draft model batch threads (-1 = same as -td)"; Min = -1; Max = 512 }
    spec_draft_cpu_mask      = @{ Flag = "--spec-draft-cpu-mask"; Type = "string"; Default = ""; Cat = "Speculative"; Adv = $true; Desc = "Draft CPU affinity mask (hex)" }
    spec_draft_cpu_range     = @{ Flag = "--spec-draft-cpu-range"; Type = "string"; Default = ""; Cat = "Speculative"; Adv = $true; Desc = "Draft CPU affinity range (lo-hi)" }
    spec_draft_cpu_strict    = @{ Flag = "--spec-draft-cpu-strict"; Type = "bool"; Default = $false; NeedsValue = $true; Cat = "Speculative"; Adv = $true; Desc = "Draft strict CPU placement" }
    spec_draft_prio          = @{ Flag = "--spec-draft-prio"; Type = "int"; Default = 0; Cat = "Speculative"; Adv = $true; Desc = "Draft thread priority (0=normal, 1=medium, 2=high, 3=realtime)"; Min = 0; Max = 3 }
    spec_draft_poll          = @{ Flag = "--spec-draft-poll"; Type = "int"; Default = 50; Cat = "Speculative"; Adv = $true; Desc = "Draft polling level (0 = no polling)"; Min = 0; Max = 100 }
    spec_draft_cpu_mask_batch    = @{ Flag = "--spec-draft-cpu-mask-batch"; Type = "string"; Default = ""; Cat = "Speculative"; Adv = $true; Desc = "Draft CPU affinity mask (batch)" }
    spec_draft_cpu_strict_batch  = @{ Flag = "--spec-draft-cpu-strict-batch"; Type = "bool"; Default = $false; NeedsValue = $true; Cat = "Speculative"; Adv = $true; Desc = "Draft strict CPU placement (batch)" }
    spec_draft_prio_batch      = @{ Flag = "--spec-draft-prio-batch"; Type = "int"; Default = 0; Cat = "Speculative"; Adv = $true; Desc = "Draft batch thread priority (0=normal..3=realtime)"; Min = 0; Max = 3 }
    spec_draft_poll_batch      = @{ Flag = "--spec-draft-poll-batch"; Type = "int"; Default = 50; Cat = "Speculative"; Adv = $true; Desc = "Draft batch polling level (0 = no polling)"; Min = 0; Max = 100 }
    spec_draft_n_cpu_moe  = @{ Flag = "-ncmoed"; Type = "int";   Default = 0;       Cat = "Speculative";  Adv = $true; Desc = "Draft model: first N MoE layers on CPU"; Min = 0; Max = 1024 }
    spec_draft_n_ubatch = @{ Flag = "--spec-draft-n-ubatch"; Type = "int"; Default = 0; Cat = "Speculative"; Adv = $true; Desc = "Draft context physical batch size (0 = same as ubatch_size)"; Min = 0; Max = 8192 }
    spec_synth_len = @{ Flag = "--spec-synth-len"; Type = "int"; Default = 0; Cat = "Speculative"; Adv = $true; Desc = "Target mean synthetic acceptance length (benchmarking only)"; Min = 0; Max = 256 }
    spec_synth_rates = @{ Flag = "--spec-synth-rates"; Type = "string"; Default = ""; Cat = "Speculative"; Adv = $true; Desc = "Per-position synthetic acceptance rates, comma-separated (benchmarking only)" }
    spec_draft_sampling = @{ Flag = "--spec-draft-sampling"; Type = "enum"; Default = "greedy"; Cat = "Speculative"; Adv = $true; Desc = "Draft sampling mode"; EnumValues = @("greedy", "probabilistic") }
    spec_draft_override_tensor = @{ Flag = "-otd"; Type = "string"; Default = "";   Cat = "Speculative";  Adv = $true; Desc = "Draft model tensor buffer override (PATTERN=TYPE, e.g. 'blk.*.ffn=CPU')" }
    spec_draft_backend_sampling = @{ Flag = "--spec-draft-backend-sampling"; Type = "bool"; Default = $true; Cat = "Speculative"; Adv = $true; Desc = "Offload draft sampling to backend" }
    spec_default          = @{ Flag = "--spec-default"; Type = "bool"; Default = $false; Cat = "Speculative"; Adv = $true; Desc = "Use default speculative config (ngram-mod)" }
    spec_ngram_simple_size_n  = @{ Flag = "--spec-ngram-simple-size-n"; Type = "int"; Default = 12; Cat = "Speculative"; Adv = $true; Desc = "Ngram-simple lookup n-gram size"; Min = 1; Max = 256 }
    spec_ngram_simple_size_m  = @{ Flag = "--spec-ngram-simple-size-m"; Type = "int"; Default = 48; Cat = "Speculative"; Adv = $true; Desc = "Ngram-simple draft m-gram size"; Min = 1; Max = 1024 }
    spec_ngram_simple_min_hits = @{ Flag = "--spec-ngram-simple-min-hits"; Type = "int"; Default = 1; Cat = "Speculative"; Adv = $true; Desc = "Ngram-simple minimum hits"; Min = 1; Max = 100 }
    spec_ngram_map_k_size_n   = @{ Flag = "--spec-ngram-map-k-size-n"; Type = "int"; Default = 12; Cat = "Speculative"; Adv = $true; Desc = "Ngram-map-k lookup n-gram size"; Min = 1; Max = 256 }
    spec_ngram_map_k_size_m   = @{ Flag = "--spec-ngram-map-k-size-m"; Type = "int"; Default = 48; Cat = "Speculative"; Adv = $true; Desc = "Ngram-map-k draft m-gram size"; Min = 1; Max = 1024 }
    spec_ngram_map_k_min_hits = @{ Flag = "--spec-ngram-map-k-min-hits"; Type = "int"; Default = 1; Cat = "Speculative"; Adv = $true; Desc = "Ngram-map-k minimum hits"; Min = 1; Max = 100 }
    spec_ngram_map_k4v_size_n = @{ Flag = "--spec-ngram-map-k4v-size-n"; Type = "int"; Default = 12; Cat = "Speculative"; Adv = $true; Desc = "Ngram-map-k4v lookup n-gram size"; Min = 1; Max = 256 }
    spec_ngram_map_k4v_size_m = @{ Flag = "--spec-ngram-map-k4v-size-m"; Type = "int"; Default = 48; Cat = "Speculative"; Adv = $true; Desc = "Ngram-map-k4v draft m-gram size"; Min = 1; Max = 1024 }
    spec_ngram_map_k4v_min_hits = @{ Flag = "--spec-ngram-map-k4v-min-hits"; Type = "int"; Default = 1; Cat = "Speculative"; Adv = $true; Desc = "Ngram-map-k4v minimum hits"; Min = 1; Max = 100 }

    # ---- LoRA & Control Vectors ----
    lora          = @{ Flag = "--lora";  Type = "filelist"; Default = @();   Cat = "LoRA";         Adv = $true;  Desc = "LoRA adapter file(s) with per-adapter scale" }
    lora_init_without_apply = @{ Flag = "--lora-init-without-apply"; Type = "bool"; Default = $false; Cat = "LoRA"; Adv = $true; Desc = "Load LoRA without applying" }
    control_vector = @{ Flag = "--control-vector"; Type = "string"; Default = ""; Cat = "LoRA";      Adv = $true;  Desc = "Control vector path(s)" }
    control_vector_scaled = @{ Flag = "--control-vector-scaled"; Type = "string"; Default = ""; Cat = "LoRA"; Adv = $true; Desc = "Control vectors with scale (FNAME:SCALE,...)" }
    control_vector_layer_range = @{ Flag = "--control-vector-layer-range"; Type = "string"; Default = ""; Cat = "LoRA"; Adv = $true; Desc = "Control vector layer range (START END)" }

    # ---- Multimodal ----
    mmproj_auto   = @{ Flag = "--mmproj-auto"; Type = "bool"; Default = $true; Cat = "Multimodal";  Adv = $true;  Desc = "Auto-use mmproj if available" }
    mmproj_offload = @{ Flag = "--mmproj-offload"; Type = "bool"; Default = $true; Cat = "Multimodal"; Adv = $true; Desc = "GPU offload for mmproj" }
    image_min_tokens = @{ Flag = "--image-min-tokens"; Type = "int"; Default = 0; Cat = "Multimodal"; Adv = $true; Desc = "Min image tokens for vision models (0 = auto)"; Min = 0; Max = 65536 }
    image_max_tokens = @{ Flag = "--image-max-tokens"; Type = "int"; Default = 0; Cat = "Multimodal"; Adv = $true; Desc = "Max image tokens for vision models (0 = auto)"; Min = 0; Max = 65536 }
    mmproj_device        = @{ Flag = "-mmdev"; Type = "string"; Default = "auto"; Cat = "Multimodal"; Adv = $true; Desc = "mmproj device (auto = follow --device, none = no offload, or device id)" }
    mtmd_batch_max_tokens = @{ Flag = "--mtmd-batch-max-tokens"; Type = "int"; Default = 1024; Cat = "Multimodal"; Adv = $true; Desc = "Max image tokens per batch when encoding images"; Min = 1; Max = 1048576 }
    video_ffmpeg_dir = @{ Flag = "--video-ffmpeg-dir"; Type = "string"; Default = ""; Cat = "Multimodal"; Adv = $false; Desc = "Directory containing ffmpeg and ffprobe (needed to decode WebP/video)" }
    video_fps = @{ Flag = "--video-fps"; Type = "float"; Default = 4.0; Cat = "Multimodal"; Adv = $true; Desc = "Target video frame rate"; Min = 0.1; Max = 60.0 }
    video_timestamp_interval = @{ Flag = "--video-timestamp-interval"; Type = "int"; Default = 5000; Cat = "Multimodal"; Adv = $true; Desc = "Interval between text timestamps (ms)"; Min = 0; Max = 3600000 }
    tts_lang = @{ Flag = "--tts-lang"; Type = "string"; Default = ""; Cat = "Multimodal"; Adv = $true; Desc = "TTS language (ISO 639-1)" }
    tts_voice = @{ Flag = "--tts-voice"; Type = "string"; Default = ""; Cat = "Multimodal"; Adv = $true; Desc = "TTS voice (model-dependent)" }

    # ---- Logging & Debug ----
    log_disable   = @{ Flag = "--log-disable"; Type = "bool"; Default = $false; Cat = "Logging";     Adv = $true;  Desc = "Disable all logging" }
    log_file      = @{ Flag = "--log-file"; Type = "string"; Default = "";     Cat = "Logging";      Adv = $true;  Desc = "Log file path" }
    log_prompts_dir = @{ Flag = "--log-prompts-dir"; Type = "string"; Default = ""; Cat = "Logging";  Adv = $true;  Desc = "Log prompts to directory (debug)" }
    log_colors    = @{ Flag = "--log-colors"; Type = "enum"; Default = "auto"; Cat = "Logging";      Adv = $true;  Desc = "Colored log output"; EnumValues = $LogColors }
    verbosity     = @{ Flag = "-lv";    Type = "int";    Default = 3;        Cat = "Logging";      Adv = $true;  Desc = "Log verbosity (0=generic, 1=error, 2=warn, 3=info, 4=trace, 5=debug)"; Min = 0; Max = 5 }
    verbose       = @{ Flag = "--verbose"; Type = "bool"; Default = $false;   Cat = "Logging";      Adv = $true;  Desc = "Max log verbosity (log all messages)" }
    log_prefix    = @{ Flag = "--log-prefix"; Type = "bool"; Default = $true; Cat = "Logging";      Adv = $true;  Desc = "Enable log message prefixes" }
    log_timestamps = @{ Flag = "--log-timestamps"; Type = "bool"; Default = $true; Cat = "Logging";  Adv = $true;  Desc = "Enable timestamps in log messages" }
    offline       = @{ Flag = "--offline"; Type = "bool"; Default = $false;   Cat = "Logging";      Adv = $true;  Desc = "Offline mode (no network)" }
    log_jsonl = @{ Flag = "--log-jsonl"; Type = "bool"; Default = $false; Cat = "Logging"; Adv = $true; Desc = "Log as JSONL (one JSON object per line)" }

    # ---- MoE & Tensor ----
    n_cpu_moe     = @{ Flag = "-ncmoe"; Type = "int";    Default = 0;        Cat = "MoE";          Adv = $true;  Desc = "First N layers MoE on CPU"; Min = 0; Max = 1024 }
    cpu_moe = @{ Flag = "-cmoe"; Type = "bool"; Default = $false; Cat = "MoE"; Adv = $true; Desc = "Keep all MoE expert weights on CPU" }
    moe_cache_mib = @{ Flag = "--moe-cache-mib"; Type = "int"; Default = 0; Cat = "MoE"; Adv = $true; Desc = "GPU MoE expert cache size (MiB, 0 = disabled)"; Min = 0; Max = 1048576 }
    moe_cache_cpu_share = @{ Flag = "--moe-cache-cpu-share"; Type = "float"; Default = 0.0; Cat = "MoE"; Adv = $true; Desc = "Share of MoE cache misses computed on CPU"; Min = 0.0; Max = 1.0 }
    moe_cache_fit = @{ Flag = "--moe-cache-fit"; Type = "bool"; Default = $false; Cat = "MoE"; Adv = $true; Desc = "Auto-pick MoE cache args from free memory" }
    n_cpu_ffn = @{ Flag = "-ncffn"; Type = "int"; Default = 0; Cat = "MoE"; Adv = $true; Desc = "First N layers dense FFN on CPU"; Min = 0; Max = 1024 }
    override_tensor = @{ Flag = "-ot";  Type = "string"; Default = "";       Cat = "MoE";          Adv = $true; Desc = "Override tensor buffer type (PATTERN=TYPE, e.g. 'blk.*.ffn=CPU'; TYPE: CPU, CUDA0, ...)" }
    override_kv     = @{ Flag = "--override-kv"; Type = "string"; Default = ""; Cat = "MoE";        Adv = $true;  Desc = "Override model metadata" }
    numa            = @{ Flag = "--numa"; Type = "enum"; Default = "";        Cat = "MoE";          Adv = $true;  Desc = "NUMA optimization type"; EnumValues = @("", "distribute", "isolate", "numactl") }
    pooling         = @{ Flag = "--pooling"; Type = "enum"; Default = "";     Cat = "MoE";          Adv = $true;  Desc = "Embedding pooling type"; EnumValues = @("", "none", "mean", "cls", "last", "rank") }
    lookup_cache_static = @{ Flag = "-lcs"; Type = "file"; Default = "";     Cat = "MoE";          Adv = $true;  Desc = "Static lookup cache path" }
    lookup_cache_dynamic = @{ Flag = "-lcd"; Type = "file"; Default = "";    Cat = "MoE";          Adv = $true;  Desc = "Dynamic lookup cache path" }
    reverse_prompt = @{ Flag = "-r";    Type = "string"; Default = "";       Cat = "MoE";          Adv = $true;  Desc = "Halt generation at PROMPT (interactive)" }
}

# =============================================================================
# BOOL FLAG OFF MAPPING
# =============================================================================

# Generate FlagOff for all bool params
$BoolOffMap = @{
    "-kvo"    = "-nkvo"
    "-kvu"    = "-no-kvu"

    "-cb"     = "-nocb"
    "-bs"     = "-no-bs"
    "-sp"     = "--no-special"
    "-e"      = "--no-escape"
}
foreach ($key in $Registry.Keys) {
    if ($Registry[$key].Type -eq "bool") {
        $f = $Registry[$key].Flag
        if ($BoolOffMap.ContainsKey($f)) {
            $Registry[$key].FlagOff = $BoolOffMap[$f]
        } elseif ($f -match '^--(.+)$' -and $f -notmatch '^--no-') {
            $Registry[$key].FlagOff = "--no-$($Matches[1])"
        }
    }
}

# =============================================================================
# TRANSLATIONS (key: en/zh)
# =============================================================================

$script:Lang = 'en'

$script:Tr = @{
    # --- Main Menu ---
    main_title      = @{ en = "llama-server Launcher";                zh = "llama-server 启动器" }
    main_model      = @{ en = "Model";                                  zh = "模型" }
    main_config     = @{ en = "Config";                                 zh = "配置目录" }
    main_modified   = @{ en = "Params modified";                        zh = "已修改参数" }
    main_nondef     = @{ en = "non-default";                            zh = "非默认值" }
    cat_modified    = @{ en = "[{0} modified]";                         zh = "[{0} 个已修改]" }
    main_mmproj_label = @{ en = "mmproj";                              zh = "mmproj" }
    main_draft_label  = @{ en = "draft";                               zh = "草稿" }
    main_lora_label   = @{ en = "lora";                                zh = "LoRA" }
    main_lora_loaded  = @{ en = "loaded";                              zh = "已加载" }
    main_extra_label  = @{ en = "extra";                               zh = "额外参数" }
    main_cats       = @{ en = "Categories";                             zh = "参数分类" }
    main_actions    = @{ en = "Actions";                                zh = "操作" }
    main_grp_run    = @{ en = "Run";                                    zh = "运行" }
    main_grp_profile = @{ en = "Profiles";                              zh = "配置" }
    main_grp_misc   = @{ en = "Other";                                  zh = "其他" }
    main_start      = @{ en = "Start Server";                           zh = "启动服务器" }
    main_copy       = @{ en = "View Full Command and Copy to Clipboard"; zh = "查看完整命令并复制到剪贴板" }
    main_chdir      = @{ en = "Change Model Directory";                 zh = "更改模型目录" }
    main_chserver   = @{ en = "Change Server Binary";                   zh = "更改服务端程序" }
    main_chmmprojdir = @{ en = "Change mmproj Directory";                zh = "更改 mmproj 目录" }
    main_chdraftdir  = @{ en = "Change Draft Model Directory";           zh = "更改草稿模型目录" }
    main_chloradir   = @{ en = "Change LoRA Directory";                  zh = "更改 LoRA 目录" }
    lora_title       = @{ en = "LoRA adapters";                          zh = "LoRA 适配器" }
    lora_add         = @{ en = "Add adapter(s)";                         zh = "添加适配器" }
    lora_del         = @{ en = "Remove adapter";                         zh = "删除适配器" }
    lora_clear       = @{ en = "Clear all adapters";                     zh = "清空所有适配器" }
    lora_multi       = @{ en = "Enter numbers separated by spaces (e.g. 1 3 5), Enter = cancel"; zh = "输入序号，空格分隔（如 1 3 5），回车取消" }
    lora_none        = @{ en = "(none)";                                 zh = "(无)" }
    lora_dup         = @{ en = "already in the list";                    zh = "已在列表中" }
    lora_scale       = @{ en = "Change scale";                           zh = "修改比例" }
    lora_scale_prompt = @{ en = "Scale for the added adapter(s) (Enter = 1.0)"; zh = "新适配器的比例（回车 = 1.0）" }
    lora_scale_warn  = @{ en = "scaled adapters need a path relative to the server directory; this file is on another drive and may fail to load"; zh = "带比例的适配器需要相对服务端目录的路径；这个文件在另一个盘上，可能加载失败" }
    lora_scale_invalid = @{ en = "not a number, using 1.0";              zh = "不是数字，按 1.0 处理" }
    main_paths       = @{ en = "Paths & Directories";                     zh = "路径与目录" }
    main_extraargs   = @{ en = "Extra Args";                             zh = "额外参数" }
    extra_title      = @{ en = "Extra Args";                             zh = "额外参数" }
    extra_none       = @{ en = "(none)";                                 zh = "(无)" }
    extra_hint       = @{ en = "Appended last; a flag repeated here wins over registry params."; zh = "追加在最后；与注册表参数重复时以此为准。" }
    extra_add        = @{ en = "Add an extra parameter";                 zh = "添加额外参数" }
    extra_edit       = @{ en = "Edit an extra parameter";                zh = "修改额外参数" }
    extra_delete     = @{ en = "Delete an extra parameter";              zh = "删除额外参数" }
    extra_clear      = @{ en = "Clear all extra parameters";             zh = "清除所有额外参数" }
    extra_prompt_add = @{ en = "Enter one parameter (flag + optional value, e.g. --fit-print on)"; zh = "输入一个参数（标志 + 可选值，如 --fit-print on）" }
    extra_prompt_edit_num = @{ en = "Enter number to edit";              zh = "输入要修改的序号" }
    extra_prompt_edit = @{ en = "Enter new value (Enter to keep current)"; zh = "输入新值（回车保持不变）" }
    extra_prompt_delete = @{ en = "Enter number to delete";              zh = "输入要删除的序号" }
    extra_confirm    = @{ en = "Confirm";                                zh = "确认" }
    extra_warn_dash  = @{ en = "Does not start with '-' - accepted as-is."; zh = "未以 '-' 开头，已按原样接受。" }
    extra_dup_warn   = @{ en = "Warning: this overrides the registry parameter {0}."; zh = "警告：这会覆盖注册表参数 {0}。" }
    main_devices    = @{ en = "Detect Devices";                         zh = "检测设备" }
    dev_title       = @{ en = "Device detection (llama-server --list-devices)"; zh = "设备检测（llama-server --list-devices）" }
    main_lang       = @{ en = "Switch Language (中/EN)";                zh = "切换语言 (中/EN)" }
    main_quit       = @{ en = "Quit";                                   zh = "退出" }
    help_title      = @{ en = "Help";                                   zh = "帮助" }
    help_before     = @{ en = "Before you start, you need two things: (1) a llama.cpp build - if you don't need special features, download the latest Windows prebuilt from https://github.com/ggml-org/llama.cpp/releases; (2) a .gguf model file of your choice."; zh = "开始之前，你需要先准备两样东西：(1) 一个 llama.cpp——如果你不需要特殊功能，就去 https://github.com/ggml-org/llama.cpp/releases 下载最新的 Windows 预编译包；(2) 一个你想要的 .gguf 模型文件。" }
    help_first      = @{ en = "First run: double-click Start.bat. It first asks for the model directory (the only required setting), then where llama-server.exe is (the .exe itself or its folder) and remembers both. Then: [1] pick a model, [S] start."; zh = "第一次运行：双击 Start.bat。它先问模型目录（唯一必填项），再问 llama-server.exe 在哪（填 .exe 本身或它所在的文件夹），之后都记住。然后：[1] 选一个模型，[S] 启动。" }
    help_startstop  = @{ en = "While the server runs, press Esc to stop it - confirm with Y. Ctrl+C does nothing. Server output goes to server-log-*.txt in the log folder and is shown live."; zh = "服务器运行时：按 Esc 停止（输入 Y 确认）。Ctrl+C 没有任何反应。服务器输出写入 log 文件夹里的 server-log-*.txt 并实时显示。" }
    help_cats       = @{ en = "1-9, 0, -, =, ., /, \, Z: open a parameter category. Every parameter shows a description while you edit it. Most parameters stay '-' (not sent) - the server uses its own defaults; change only what you understand."; zh = "1-9、0、-、=、.、/、\、Z：打开参数分类。每个参数在编辑时都会显示说明。大多数参数保持 '-'（不下发）即可，服务端用自己的默认值；只改你懂的那些。" }
    help_actions    = @{ en = "S start the server with current settings. C shows the full command (secrets masked) and copies it to the clipboard. P paths & directories (model / mmproj / draft / lora folders + server binary)."; zh = "S 按当前设置启动服务器。C 显示完整命令（密钥打码）并复制到剪贴板。P 路径与目录（模型 / mmproj / 草稿 / LoRA 文件夹 + 服务端程序）。" }
    help_actions2   = @{ en = "N/O/X save / load / delete a named preset (profiles.json). E extra args: flags the registry does not cover - session only, not saved in presets."; zh = "N/O/X 保存 / 加载 / 删除具名配置（profiles.json）。E 额外参数：注册表之外的参数——仅本次会话，不存入配置。" }
    help_actions3   = @{ en = "U detect devices (llama-server --list-devices). L switch language. ? this help. Q quit."; zh = "U 检测设备（llama-server --list-devices）。L 切换语言。? 本帮助。Q 退出。" }
    help_marks      = @{ en = "Symbols: '-' = not sent (server default applies). 'value +' = explicitly set, sent even when equal to the default. '[N modified]' badge = non-default parameters in that category. '[*]' = current selection."; zh = "符号：'-' = 不下发（用服务端默认值）。'值 +' = 已显式设置，即使等于默认值也会下发。'[N 个已修改]' 徽章 = 该分类里非默认参数的数量。'[*]' = 当前选中项。" }
    help_edit       = @{ en = "Editing: Enter with no input clears the parameter (unsent). [B] goes back, [R] resets a whole category. File pickers list .gguf files from the configured directory; [M] enters a path by hand."; zh = "编辑：不输入按回车 = 清除参数（不下发）。[B] 返回，[R] 重置整个分类。文件选择器列出配置目录里的 .gguf 文件；[M] 手动输入路径。" }
    help_persist    = @{ en = "Persistence: model, directories and non-default parameters are saved automatically in launcher_state.json. Named presets live in profiles.json (see N/O/X)."; zh = "持久化：模型、目录和非默认参数自动保存到 launcher_state.json。具名配置存在 profiles.json 里（见 N/O/X）。" }
    main_notsel     = @{ en = "(not selected)";                         zh = "(未选择)" }
    main_port       = @{ en = "Port";                                   zh = "端口" }
    main_port_default = @{ en = "unset -> server default 9931";         zh = "未设置 -> 服务器默认 9931" }
    main_first_hint = @{ en = "First run: press [1] to pick a model, then [S] to start."; zh = "首次使用：先按 [1] 选模型，再按 [S] 启动。" }

    # --- Sub Menu ---
    sub_model       = @{ en = "Model";                                  zh = "模型" }
    sub_legend      = @{ en = "'-' = not sent (server default). 'value +' = explicitly set. 'value *' = differs from default."; zh = "'-' = 不下发（用服务端默认）。'值 +' = 已显式设置。'值 *' = 与默认值不同。" }
    sub_advanced    = @{ en = "Advanced";                               zh = "高级参数" }
    sub_title_Model       = @{ en = "Model Loading";                    zh = "模型与加载" }
    sub_title_Context     = @{ en = "Context & Generation";             zh = "上下文与生成" }
    sub_title_GPU         = @{ en = "GPU & Multi-GPU";                  zh = "GPU 与多显卡" }
    sub_title_CPU         = @{ en = "CPU & Threads";                    zh = "CPU 与线程" }
    sub_title_KV_Cache    = @{ en = "KV Cache & Memory";                zh = "KV 缓存与内存" }
    sub_title_Sampling    = @{ en = "Sampling - Core";                  zh = "采样 - 基础" }
    sub_title_Sampling_Adv = @{ en = "Sampling - Advanced";             zh = "采样 - 高级" }
    sub_title_Server      = @{ en = "Server & Network";                 zh = "服务器与网络" }
    sub_title_Parallel    = @{ en = "Parallel & Concurrency";           zh = "并发与槽位" }
    sub_title_Chat        = @{ en = "Chat Templates & Reasoning";       zh = "聊天与模板" }
    sub_title_RoPE        = @{ en = "RoPE Scaling";                     zh = "RoPE 缩放" }
    sub_title_Speculative = @{ en = "Speculative Decoding";             zh = "推测解码" }
    sub_title_LoRA        = @{ en = "LoRA & Control Vectors";           zh = "LoRA 与控制向量" }
    sub_title_Multimodal  = @{ en = "Multimodal";                       zh = "多模态" }
    sub_title_Logging     = @{ en = "Logging & Debug";                  zh = "日志与调试" }
    sub_title_MoE         = @{ en = "MoE & Misc";                       zh = "MoE 与杂项" }
    sub_hidden      = @{ en = "advanced params hidden";                 zh = "个高级参数已隐藏" }
    sub_modified2   = @{ en = "modified";                               zh = "个已修改" }
    sub_toggle      = @{ en = "Show Advanced";                          zh = "显示高级" }
    sub_hide        = @{ en = "Hide Advanced";                          zh = "隐藏高级" }
    sub_reset       = @{ en = "Reset ALL params in this category to defaults"; zh = "重置此分类所有参数为默认值" }
    sub_reset_confirm = @{ en = "Reset this category to defaults? [Y/N]";      zh = "重置本分类为默认值？[Y/N]" }
    sub_back        = @{ en = "Back to Main Menu";                      zh = "返回主菜单" }
    sub_choice      = @{ en = "Choice";                                 zh = "请选择" }

    # --- Edit Param ---
    edit_desc       = @{ en = "Description";                            zh = "说明" }
    edit_current    = @{ en = "current";                                zh = "当前" }
    edit_enter      = @{ en = "Enter value";                            zh = "输入值" }
    edit_enter_dir  = @{ en = "Enter directory (required, no skip)";    zh = "输入目录（必填，不能跳过）" }
    edit_ok_set     = @{ en = "set to";                                 zh = "已设置为" }
    edit_notset     = @{ en = "(not set)";                              zh = "(未设置)" }
    edit_manual     = @{ en = "Manual path input";                      zh = "手动输入路径" }
    edit_choose     = @{ en = "Choose";                                 zh = "选择" }

    edit_choose_num = @{ en = "Choose number"; zh = "输入序号" }
    edit_none       = @{ en = "(none)";                                 zh = "(无)" }
    edit_no_gguf    = @{ en = "No .gguf files found in";                zh = "未找到 .gguf 文件:" }
    edit_file_prompt= @{ en = "Enter file path (Enter = clear)"; zh = "输入文件路径（按回车清除）" }
    edit_samplers   = @{ en = "Available samplers (use ';' sep in order)"; zh = "可用采样器 (用 ';' 分隔并按顺序排列)" }
    edit_shortcuts  = @{ en = "Shortcuts";                              zh = "快捷键" }
    edit_samp_cur   = @{ en = "Enter sampler chain";                    zh = "输入采样器链" }
    edit_empty_reset= @{ en = "(leave empty to not send)";            zh = "(留空则不传参)" }
    edit_invalid_choice = @{ en = "Invalid choice - value unchanged"; zh = "无效选择 - 值未更改" }
    edit_unsent        = @{ en = "unsent (not sent to server)";      zh = "未发送（不下发）" }
    edit_enum_default  = @{ en = "(default)";                          zh = "(默认)" }
    edit_bias_bad      = @{ en = "Invalid bias format (e.g. 15043+1)"; zh = "偏置格式无效（例：15043+1）" }
    edit_out_of_range = @{ en = "Value out of range!";                 zh = "超出范围！" }
    edit_must_int    = @{ en = "Must be an integer!";                  zh = "必须是整数！" }
    edit_must_number = @{ en = "Must be a number!";                    zh = "必须是数字！" }
    edit_reset_default = @{ en = "reset to default";                   zh = "重置为默认值" }
    edit_action      = @{ en = "Action";                               zh = "操作" }
    edit_file_actions = @{ en = "[Enter] clear, [B] browse files, [K] keep"; zh = "[Enter] 清除，[B] 浏览文件，[K] 保持" }
    help_serverexe   = @{ en = "llama-server.exe itself, or the folder holding it (either form works)."; zh = "llama-server.exe 或它所在的文件夹（两种写法都行）。" }
    help_serverexe2  = @{ en = "Remembered after one use; 'auto' clears the memory and restores auto-detect."; zh = "写一次就记住；写 auto 清除记忆、恢复自动探测。" }
    help_showserver  = @{ en = "Print where the server resolves to, then exit."; zh = "只打印服务端解析到哪，然后退出。" }
    help_order       = @{ en = "Resolution order (first hit wins):";   zh = "解析顺序（先命中先用）：" }
    help_order1      = @{ en = "1. -ServerExe   2. LLAMA_SERVER_EXE   3. Saved setting"; zh = "1. -ServerExe 参数   2. 环境变量 LLAMA_SERVER_EXE   3. 已保存的设置" }
    help_order2      = @{ en = "4. Auto-detect: next to the launcher / inside it / bin\ / build\bin\ / PATH"; zh = "4. 自动探测：launcher 同级 / launcher 内 / bin\ / build\bin\ / PATH" }
    edit_biases     = @{ en = "Current biases";                         zh = "当前偏置" }
    edit_bias_none  = @{ en = "(none)";                                 zh = "(无)" }
    edit_bias_add   = @{ en = "Add";                                    zh = "添加" }
    edit_bias_rem   = @{ en = "Remove by index";                        zh = "按序号移除" }
    edit_bias_clr   = @{ en = "Clear all";                              zh = "全部清除" }
    edit_bias_done  = @{ en = "Done";                                   zh = "完成" }
    edit_bias_prompt= @{ en = "Enter TOKEN_ID(+/-)BIAS (e.g. 15043+1)"; zh = "输入 TOKEN_ID(+/-)偏置 (例: 15043+1)" }
    edit_bias_idx   = @{ en = "Enter index to remove";                  zh = "输入要移除的序号" }
    edit_sampler_bad_letter = @{ en = "Unknown sampler shortcut letter(s)"; zh = "未知的采样器快捷键" }
    edit_sampler_bad_name   = @{ en = "Unknown sampler name(s)";        zh = "未知的采样器名称" }
    edit_sampler_not_name   = @{ en = "Not a sampler name or shortcut sequence"; zh = "既不是采样器名称，也不是快捷键序列" }

    # --- Profiles / State ---
    main_profile      = @{ en = "Profile";                              zh = "配置" }
    main_saveprofile  = @{ en = "Save Profile";                         zh = "保存配置" }
    main_loadprofile  = @{ en = "Load Profile";                         zh = "加载配置" }
    main_delprofile   = @{ en = "Delete Profile";                       zh = "删除配置" }
    prof_none         = @{ en = "(none)";                               zh = "(无)" }
    prof_save_title   = @{ en = "Save Profile";                         zh = "保存配置" }
    prof_load_title   = @{ en = "Load Profile";                         zh = "加载配置" }
    prof_delete_title = @{ en = "Delete Profile";                       zh = "删除配置" }
    prof_empty        = @{ en = "No profiles saved";                    zh = "尚无已保存的配置" }
    prof_new_name     = @{ en = "Save as new name";                     zh = "另存为新名称" }
    prof_name_prompt  = @{ en = "Enter profile name";                   zh = "输入配置名称" }
    prof_name_invalid = @{ en = "Invalid name (no \/:*?""<>|, no edge spaces, max 64 chars)"; zh = "名称无效（不能含 \/:*?""<>|，首尾不能有空格，最长 64 字符）" }
    prof_overwrite    = @{ en = "Profile already exists. Overwrite? [Y/N]"; zh = "配置已存在，覆盖？[Y/N]" }
    prof_saved        = @{ en = "Profile saved";                        zh = "配置已保存" }
    prof_loaded       = @{ en = "Profile loaded";                       zh = "配置已加载" }
    prof_load_confirm = @{ en = "Load will replace current settings (extra args are kept). Continue? [Y/N]"; zh = "加载将替换当前设置（额外参数保留）。继续？[Y/N]" }
    prof_deleted      = @{ en = "Profile deleted";                      zh = "配置已删除" }
    prof_delete_confirm = @{ en = "Delete profile [Y/N]";                zh = "删除配置 [Y/N]" }
    prof_pick_save    = @{ en = "Number to overwrite (N = new name)";   zh = "输入序号覆盖 (N=新名称)" }
    prof_pick_load    = @{ en = "Number to load";                       zh = "输入序号加载" }
    prof_pick_delete  = @{ en = "Number to delete";                     zh = "输入序号删除" }
    prof_save_failed  = @{ en = "Failed to save profile (read-only disk?)"; zh = "保存配置失败（磁盘只读？）" }
    state_save_failed = @{ en = "Failed to save session state (read-only disk?)"; zh = "保存会话状态失败（磁盘只读？）" }
    state_corrupt     = @{ en = "Session state file corrupted - starting with defaults"; zh = "会话状态文件损坏 - 以默认值启动" }
    state_invalid     = @{ en = "Ignoring invalid saved value";                           zh = "已忽略无效的保存值" }
    prof_corrupt      = @{ en = "Profiles file corrupted - starting with empty list"; zh = "配置文件损坏 - 以空列表启动" }
    prof_dup          = @{ en = "Duplicate profile name, keeping first";             zh = "配置名重复，保留第一个" }
    prof_use_model    = @{ en = "Use [1] (Model) to select a model.";  zh = "请到 [1] 模型与加载里选择模型。" }
    msg_model_not_found = @{ en = "Model not found";                    zh = "未找到模型" }

    # --- Messages ---
    msg_ok          = @{ en = "OK";                                     zh = "成功" }
    msg_error       = @{ en = "Error";                                  zh = "错误" }
    msg_warning     = @{ en = "Warning";                                zh = "警告" }
    msg_info        = @{ en = "Info";                                   zh = "信息" }
    msg_model_dir   = @{ en = "Model Directory";                        zh = "模型目录" }
    msg_mmproj_dir  = @{ en = "mmproj Directory";                       zh = "mmproj 目录" }
    msg_draft_dir   = @{ en = "Draft Model Directory";                  zh = "草稿模型目录" }
    msg_lora_dir    = @{ en = "LoRA Directory";                         zh = "LoRA 目录" }
    msg_cmd_title   = @{ en = "Command";                                zh = "命令" }
    msg_starting    = @{ en = "Starting server...";                     zh = "正在启动服务器..." }
    srv_running     = @{ en = "Server is running.  Press  Esc  to stop it."; zh = "服务端运行中。按 Esc 停止。" }
    srv_stop_confirm = @{ en = "Stop the server? [Y/N]";                     zh = "停止服务端？[Y/N]" }
    srv_stopping    = @{ en = "stopping server...";                     zh = "正在停止服务端..." }
    srv_stop_fail   = @{ en = "could not stop the server process";      zh = "无法停止服务端进程" }
    srv_stopped_by  = @{ en = "server stopped by user";                 zh = "服务端已由用户停止" }
    srv_start_failed = @{ en = "failed to start the server";            zh = "启动服务端失败" }
    srv_log_hint    = @{ en = "Server log";                             zh = "服务器日志" }
    srv_ask         = @{ en = "Where is llama-server.exe ?";            zh = "llama-server.exe 在哪?" }
    srv_ask_first   = @{ en = "No llama-server found. The launcher needs to know where it is (asked again on the next start attempt)."; zh = "没找到 llama-server。启动器需要知道它在哪（下次启动时会再问）。" }
    srv_ask_hint    = @{ en = "Give the .exe itself or the folder holding it.  Enter nothing to skip."; zh = "填 .exe 的路径,或它所在的文件夹。直接回车跳过。" }
    srv_bad_path    = @{ en = "path not found";                         zh = "路径不存在" }
    srv_bad_folder  = @{ en = "that folder has no llama-server.exe";    zh = "该文件夹里没有 llama-server.exe" }
    msg_stopped     = @{ en = "Server stopped";                         zh = "服务器已停止" }
    msg_exit_code   = @{ en = "Server exited with code";                zh = "服务器退出代码" }
    msg_press_enter = @{ en = "Press Enter to return to menu";          zh = "按回车返回菜单" }
    msg_copied      = @{ en = "Copied to clipboard";                    zh = "已复制到剪贴板" }
    msg_copy_secrets = @{ en = "Command contains api_key / hf_token values. Copy anyway? [Y/N]"; zh = "命令包含 api_key / hf_token 值。仍要复制？[Y/N]" }
    msg_no_clip     = @{ en = "Could not copy to clipboard";            zh = "无法复制到剪贴板" }
    msg_no_model    = @{ en = "Please select a valid model first";      zh = "请先选择一个有效的模型" }
    msg_dir_updated = @{ en = "Model directory updated";                zh = "模型目录已更新" }
    msg_dir_cleared = @{ en = "Directory cleared";                      zh = "目录已清除" }
    msg_mmproj_dir_updated = @{ en = "mmproj directory updated";        zh = "mmproj 目录已更新" }
    msg_draft_dir_updated = @{ en = "Draft model directory updated";    zh = "草稿模型目录已更新" }
    msg_lora_dir_updated  = @{ en = "LoRA directory updated";           zh = "LoRA 目录已更新" }
    msg_dir_noexist = @{ en = "Directory does not exist";               zh = "目录不存在" }
    msg_cat_reset   = @{ en = "Category reset to defaults";             zh = "分类已重置为默认值" }
    msg_samplers_ok = @{ en = "Samplers updated";                       zh = "采样器已更新" }
    msg_biases_ok   = @{ en = "Logit biases updated";                   zh = "Logit 偏置已更新" }
    msg_model_must_gguf = @{ en = "Model must be a .gguf file";         zh = "模型必须是 .gguf 文件" }
    msg_file_not_exist  = @{ en = "File does not exist";                zh = "文件不存在" }

    # --- Category Names ---
    cat_Model       = @{ en = "Model & Loading";                        zh = "模型与加载" }
    cat_Context     = @{ en = "Context & Generation";                   zh = "上下文与生成" }
    cat_GPU         = @{ en = "GPU & Multi-GPU";                        zh = "GPU 与多显卡" }
    cat_CPU         = @{ en = "CPU & Threads";                          zh = "CPU 与线程" }
    cat_KV_Cache    = @{ en = "KV Cache & Memory";                      zh = "KV 缓存与内存" }
    cat_Sampling    = @{ en = "Sampling - Core";                        zh = "采样 - 基础" }
    cat_Sampling_Adv= @{ en = "Sampling - Advanced";                    zh = "采样 - 高级" }
    cat_Server      = @{ en = "Server & Network";                       zh = "服务器与网络" }
    sub_always_hint = @{ en = "+ = sent to the binary even at its default value"; zh = "+ = 即使保持默认值也会下发给程序" }
    cat_Parallel    = @{ en = "Parallel & Slots";                       zh = "并发与槽位" }
    cat_Chat        = @{ en = "Chat & Templates";                       zh = "聊天与模板" }
    cat_RoPE        = @{ en = "RoPE Scaling";                           zh = "RoPE 缩放" }
    cat_Speculative = @{ en = "Speculative Decoding";                   zh = "推测解码" }
    cat_LoRA        = @{ en = "LoRA & Control Vectors";                 zh = "LoRA 与控制向量" }
    cat_Multimodal  = @{ en = "Multimodal";                             zh = "多模态" }
    cat_Logging     = @{ en = "Logging & Debug";                        zh = "日志与调试" }
    cat_MoE         = @{ en = "MoE & Misc";                             zh = "MoE 与杂项" }

    srv_label       = @{ en = "Server";                                 zh = "服务端" }
    srv_not_found   = @{ en = "llama-server.exe not found";             zh = "未找到 llama-server.exe" }
    srv_hint        = @{ en = "Set it once:  launcher.ps1 -ServerExe `"D:\path\to\llama-server.exe`"    ('auto' = re-detect)"
                         zh = "设置一次即可:launcher.ps1 -ServerExe `"D:\path\to\llama-server.exe`"(写 auto 恢复自动探测)" }
    srv_saved       = @{ en = "server path saved";                      zh = "服务端路径已保存" }
    srv_cleared     = @{ en = "server path cleared - back to auto-detect"; zh = "已清除服务端路径,恢复自动探测" }
    srv_src         = @{ en = "source";                                 zh = "来源" }
}

function __($key) {
    $entry = $script:Tr[$key]
    if (-not $entry) { return $key }
    return $(if ($entry[$script:Lang]) { $entry[$script:Lang] } else { $entry['en'] })
}

# =============================================================================
# i18n: load external detailed description files (i18n\en.ps1, i18n\zh.ps1)
# Missing or corrupt files fall back to the built-in short descriptions
# =============================================================================
$script:DescDetail = @{}
$script:DescDetailZh = @{}
$i18nEnFile = Join-Path $scriptDir 'i18n\en.ps1'
$i18nZhFile = Join-Path $scriptDir 'i18n\zh.ps1'
if (Test-Path $i18nEnFile) {
    try { . $i18nEnFile } catch { $script:DescDetail = @{}; Write-Host "[$(__('msg_error'))] i18n\en.ps1: $($_.Exception.Message)" -ForegroundColor Red }
} else { Write-Host "[$(__('msg_info'))] i18n\en.ps1 not found - using built-in descriptions." -ForegroundColor Yellow }
if ($script:DescDetail -isnot [hashtable]) { $script:DescDetail = @{}; Write-Host "[$(__('msg_error'))] i18n\en.ps1: invalid content" -ForegroundColor Red }
if (Test-Path $i18nZhFile) {
    try { . $i18nZhFile } catch { $script:DescDetailZh = @{}; Write-Host "[$(__('msg_error'))] i18n\zh.ps1: $($_.Exception.Message)" -ForegroundColor Red }
} else { Write-Host "[$(__('msg_info'))] i18n\zh.ps1 not found - using built-in descriptions." -ForegroundColor Yellow }
if ($script:DescDetailZh -isnot [hashtable]) { $script:DescDetailZh = @{}; Write-Host "[$(__('msg_error'))] i18n\zh.ps1: invalid content" -ForegroundColor Red }

# Snapshot built-in short descriptions (fallback on language switch / missing keys)
$script:DescShort = @{}
foreach ($k in $Registry.Keys) { $script:DescShort[$k] = $Registry[$k].Desc }

# Apply detailed descriptions based on language
function Update-Descs {
    $dict = $(if ($script:Lang -eq 'zh') { $script:DescDetailZh } else { $script:DescDetail })
    foreach ($k in $Registry.Keys) {
        if ($dict.Contains($k)) { $Registry[$k].Desc = $dict[$k] }
        else { $Registry[$k].Desc = $script:DescShort[$k] }
    }
}
Update-Descs

function Get-DefaultConfig {
    $defaultModelDir = Join-Path (Split-Path $scriptDir -Parent) "models"
    if (-not (Test-Path $defaultModelDir)) { $defaultModelDir = "" }
    $defaultMmprojDir = $defaultModelDir
    # Draft (speculative) models live in their own folder when one exists, so
    # they are not mixed into the main model directory.
    $defaultDraftDir = Join-Path (Split-Path $scriptDir -Parent) "drafts"
    if (-not (Test-Path $defaultDraftDir)) { $defaultDraftDir = $defaultModelDir }
    $defaultLoraDir = Join-Path (Split-Path $scriptDir -Parent) "loras"
    if (-not (Test-Path $defaultLoraDir)) { $defaultLoraDir = $defaultModelDir }
    $cfg = @{ model_dir = $defaultModelDir; mmproj_dir = $defaultMmprojDir; draft_dir = $defaultDraftDir; lora_dir = $defaultLoraDir; extra_args = @(); server_exe = ""; last_profile = "" }
    foreach ($key in $Registry.Keys) {
        # Always parameters start unsent ($null): they are only emitted once the
        # user explicitly sets them. Resetting one back to empty cancels it.
        if ($Registry[$key].Always) {
            $cfg[$key] = $null
        } elseif ($Registry[$key].Default -is [array]) {
            $cfg[$key] = @($Registry[$key].Default)
        } else {
            $cfg[$key] = $Registry[$key].Default
        }
    }
    return $cfg
}

function Get-DisplayValueText($config, $key) {
    $val = $config[$key]
    $meta = $Registry[$key]
    if ($null -eq $val) {
        # Unsent. Bools still show their default ON/OFF (unsent == default for
        # them); everything else shows "-" (not sent), files show "(not set)".
        if ($meta.Type -eq "bool") { $val = $meta.Default }
        elseif ($meta.Type -eq "file") { return __('edit_notset') }
        else { return "-" }
    }
    $isDef = Is-DefaultValue $config $key
    $isBool = ($meta.Type -eq "bool")
    # An Always parameter that was explicitly set (even to its default value) is
    # sent to the command line, so "-" (which elsewhere means "not sent") would
    # be a lie. Show the value; the wrapper Get-DisplayValue appends "+" to mark
    # the unconditional ones.
    if ($isDef -and -not $isBool -and -not $meta.Always) { return "-" }
    switch ($meta.Type) {
        "bool" { return $(if ($val) { "ON" } else { "OFF" }) }
        "file" { return $(if ($val) { Split-Path $val -Leaf } else { __('edit_notset') }) }
        "filelist" { return $(if ((Normalize-LoraEntries $val).Count -gt 0) { "$((Normalize-LoraEntries $val).Count) adapter(s)" } else { "-" }) }
        "logit_bias" { return $(if ($val.Count -gt 0) { "$($val.Count) bias(es)" } else { __('edit_none') }) }
        "sampler_chain" { return $(if ($val.Length -gt 40) { $val.Substring(0, 37) + "..." } else { $val }) }
        default {
            # InvariantCulture: locale-independent display (de-DE/fr-FR etc. use ',' decimals)
            if ($val -is [int] -or $val -is [long] -or $val -is [double] -or $val -is [decimal]) {
                return $val.ToString([System.Globalization.CultureInfo]::InvariantCulture)
            }
            return [string]$val
        }
    }
}

# "+" marks a parameter that is sent to the binary even though it still holds its
# default value (see the Always flag in the registry).
function Get-DisplayValue($config, $key) {
    $s = Get-DisplayValueText $config $key
    if ($s -ne "-" -and $Registry[$key].Always -and $null -ne $config[$key] -and [string]$config[$key] -ne '' -and (Is-DefaultValue $config $key)) { return "$s +" }
    return $s
}

function Is-DefaultValue($config, $key) {
    $meta = $Registry[$key]
    $current = $config[$key]
    $default = $meta.Default
    # $null = "unsent": the flag is not emitted at all, so it behaves exactly
    # like the default (the server applies its own default). This is what makes
    # an Always parameter cancellable: clearing it removes it from the command.
    if ($null -eq $current) { return $true }
    if ($meta.Type -eq "bool") { return $current -eq $default }
    if ($meta.Type -eq "float") { return [math]::Abs([double]$current - [double]$default) -lt 0.0001 }
    return [string]$current -eq [string]$default
}

function Get-NonDefaultCount($config, $category) {
    $count = 0
    foreach ($key in $Registry.Keys) {
        if ($Registry[$key].Cat -eq $category -and -not (Is-DefaultValue $config $key)) { $count++ }
    }
    return $count
}

# =============================================================================
# PERSISTENCE: PROFILES (manual save, delta-only) + STATE (automatic session)
# profiles.json        : { schema_version, profiles: [ { name, <param>: val } ] }
#                        (legacy object form { <Name>: { <param>: val } } is
#                        still read on load, then rewritten as an array)
# launcher_state.json  : { schema_version, model, mmproj, spec_draft_model,
#                          model_dir, mmproj_dir, last_profile, lang,
#                          <non-default params ...> }
# Rules (see Debug\配置持久化):
#  - profiles NEVER contain model files (model/mmproj/spec_draft_model)
#  - profile load = full replace of params+host/port; model files untouched
#  - names: multilingual, case-sensitive, no \/:*?"<>|, no edge spaces, <=64
#  - arrays encoded as JSON under an @@JSON@@ marker (PS 5.1 single-element array quirk)
#  - atomic writes: .tmp + Move-Item (multi-instance: last write wins)
# =============================================================================

function Encode-ConfigValue {
    param($v)
    if ($v -is [array]) { return '@@JSON@@' + (ConvertTo-Json -InputObject $v -Compress) }
    return $v
}

function Decode-ConfigValue {
    param($v)
    if ($v -is [string] -and $v.StartsWith('@@JSON@@')) {
        $json = $v.Substring(8)
        if ($json -eq '[]') { return @() }  # plain @(): inline @(...) sees an empty collection
        # Comma operator: keeps the array intact (PS unwraps single-element
        # arrays on function return - the classic PS 5.1 trap). No @() wrapper:
        # ConvertFrom-Json already emits the whole array as one Object[], and
        # @() would nest it inside a one-element outer array. A corrupt value
        # must not kill startup: fall back to the raw string.
        try { return ,(ConvertFrom-Json $json) } catch { return $v }
    }
    if ($v -is [string] -and $v.StartsWith("@@ARRAY@@")) {
        # Legacy encoding from older launcher versions; still read, never written.
        return ,@( $v.Substring(9) -split "`0" | Where-Object { $_ -ne '' } )
    }
    return $v
}

function Test-ProfileName {
    param($name)
    if ([string]::IsNullOrEmpty($name)) { return $false }
    if ($name -match '[\\/:*?"<>|]') { return $false }
    if ($name.Trim() -ne $name) { return $false }
    if ($name.Length -gt 64) { return $false }
    return $true
}

function Write-JsonAtomic {
    param([string]$path, $obj)
    $json = $obj | ConvertTo-Json -Depth 10
    $tmp = "$path.$PID.tmp"
    Set-Content $tmp -Value $json -Encoding UTF8
    Move-Item $tmp $path -Force
}

function Load-ProfileMap {
    param($Path = $profilesFile)
    $map = [System.Collections.Specialized.OrderedDictionary]::new()
    if (-not (Test-Path -LiteralPath $Path)) { return $map }
    try {
        $doc = Get-Content $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($doc.profiles -is [array]) {
            # Array form: case-variant names coexist (ConvertFrom-Json on an
            # object with case-variant keys throws on PS 5.1)
            foreach ($item in @($doc.profiles)) {
                $name = $item.name
                if (-not (Test-ProfileName $name)) { continue }
                $entry = @{}
                foreach ($p in $item.PSObject.Properties) {
                    if ($p.Name -eq 'name') { continue }
                    $entry[$p.Name] = Decode-ConfigValue $p.Value
                }
                if (-not $map.Contains($name)) { $map[$name] = $entry }
                else { Write-Host "[$(__('msg_warning'))] $(__('prof_dup')): $name" -ForegroundColor Yellow }
            }
        } elseif ($doc.profiles) {
            # Legacy object form: profiles: { <Name>: { <param>: <value>, ... } }
            # Accepted for backward compatibility; next save rewrites as array.
            foreach ($prop in $doc.profiles.PSObject.Properties) {
                if (-not (Test-ProfileName $prop.Name)) { continue }
                $entry = @{}
                foreach ($p in $prop.Value.PSObject.Properties) {
                    $entry[$p.Name] = Decode-ConfigValue $p.Value
                }
                if (-not $map.Contains($prop.Name)) { $map[$prop.Name] = $entry }
                else { Write-Host "[$(__('msg_warning'))] $(__('prof_dup')): $($prop.Name)" -ForegroundColor Yellow }
            }
        }
    } catch {
        Write-Host "[$(__('msg_warning'))] $(__('prof_corrupt'))." -ForegroundColor Red
        return [System.Collections.Specialized.OrderedDictionary]::new()
    }
    return $map
}

function Save-ProfileMap {
    param($map, $Path = $profilesFile)
    $arr = @()
    foreach ($name in $map.Keys) {
        $obj = [PSCustomObject]@{ name = $name }
        foreach ($key in $map[$name].Keys) {
            $obj | Add-Member -NotePropertyName $key -NotePropertyValue (Encode-ConfigValue $map[$name][$key])
        }
        $arr += $obj
    }
    Write-JsonAtomic $Path @{ schema_version = 1; profiles = $arr }
}

function Get-ProfileDelta {
    param($config)
    $delta = @{}
    foreach ($key in $Registry.Keys) {
        if ($key -eq 'model' -or $key -eq 'mmproj' -or $key -eq 'spec_draft_model') { continue }
        # Always params: $null means "unsent" and stays out of the delta, but an
        # explicitly set value (even one equal to the Default) must persist so it
        # is still emitted after a restart.
        if ($Registry[$key].Always) {
            if ($null -ne $config[$key]) { $delta[$key] = $config[$key] }
            continue
        }
        if (Is-DefaultValue $config $key) { continue }
        $delta[$key] = $config[$key]
    }
    return $delta
}

function Validate-ParamValue {
    param($key, $val)
    $meta = $Registry[$key]
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    switch ($meta.Type) {
        'int' {
            $n = [long]0
            # InvariantCulture + Integer styles only: a bare TryParse reads 0.8
            # as 8 under de-DE and 0,8 as 8 under en-US (thousands separator).
            # [long] so seed can use the full unsigned 32-bit range.
            if ([long]::TryParse([string]$val, [System.Globalization.NumberStyles]::Integer, $inv, [ref]$n) -and (($null -eq $meta.Min) -or ($n -ge $meta.Min -and $n -le $meta.Max))) {
                return @($true, $n)
            }
        }
        'float' {
            $d = 0.0
            if ([double]::TryParse([string]$val, [System.Globalization.NumberStyles]::Float, $inv, [ref]$d) -and (($null -eq $meta.Min) -or ($d -ge [double]$meta.Min -and $d -le [double]$meta.Max))) {
                return @($true, $d)
            }
        }
        'bool' {
            if ($val -is [bool]) { return @($true, $val) }
            $b = $false
            if ([bool]::TryParse([string]$val, [ref]$b)) { return @($true, $b) }
        }
        'enum' {
            # Case-sensitive membership: upstream enum values are exact tokens.
            foreach ($opt in $meta.EnumValues) {
                if ([string]$opt -ceq [string]$val) { return @($true, $val) }
            }
        }
        'sampler_chain' {
            if (-not $val -or [string]::IsNullOrWhiteSpace([string]$val)) { break }
            # Accept both separators (the editor accepts ',' and ';')
            $names = @(([string]$val -split '[;,]') | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
            if ($names.Count -eq 0) { break }
            $ok = $true
            foreach ($tok in $names) { if ($tok -notin $SamplerList) { $ok = $false; break } }
            if ($ok) { return @($true, ($names -join ';')) }
        }
        'logit_bias' {
            if ($val -isnot [array]) { break }
            $ok = $true
            foreach ($bias in $val) {
                # token id + sign + numeric bias (e.g. 123+1.5, 456-0.25)
                if ([string]$bias -notmatch '^(\d+)([+-])(\d+\.?\d*|\.\d+)$') { $ok = $false; break }
            }
            if ($ok) { return @($true, $val) }
        }
        'filelist' {
            # lora entries: normalize legacy string arrays / JSON objects
            # into @{ path; scale } hashtables
            return @($true, (Normalize-LoraEntries $val))
        }
        default {
            return @($true, $val)
        }
    }
    return @($false, $meta.Default)
}

function Save-Profile {
    param($config, $name)
    $map = $script:ProfileMap
    $had = $false; $old = $null
    if ($map.Contains($name)) { $had = $true; $old = $map[$name] }
    $map[$name] = Get-ProfileDelta $config
    try {
        Save-ProfileMap $map
        return $true
    } catch {
        if ($had) { $map[$name] = $old } else { $map.Remove($name) }
        Write-Host "[$(__('msg_error'))] $(__('prof_save_failed'))." -ForegroundColor Red
        return $false
    }
}

function Apply-Profile {
    param($config, $name)
    $fresh = Get-DefaultConfig
    $entry = $script:ProfileMap[$name]
    if ($null -eq $entry) { return $fresh }
    foreach ($key in $entry.Keys) {
        if (-not $Registry.Contains($key)) { continue }
        $r = Validate-ParamValue $key $entry[$key]
        if (-not $r[0]) {
            Write-Host "[$(__('msg_warning'))] Profile '$name': '$key' invalid; $(if ($Registry[$key].Always) { 'left unsent' } else { 'using default' })." -ForegroundColor Yellow
            continue
        }
        $fresh[$key] = $r[1]
    }
    # Invariant: profile load never touches model files, directories, or the server binary
    $fresh.model = $config.model
    $fresh.mmproj = $config.mmproj
    $fresh.spec_draft_model = $config.spec_draft_model
    $fresh.model_dir = $config.model_dir
    $fresh.mmproj_dir = $config.mmproj_dir
    $fresh.draft_dir = $config.draft_dir
    $fresh.lora_dir = $config.lora_dir
    $fresh.server_exe = $config.server_exe
    # extra_args live outside profiles (session-only escape hatch): loading a
    # profile must not wipe them, or a stray load destroys tuned session state.
    $fresh.extra_args = if ($null -eq $config.extra_args) { @() } else { @($config.extra_args) }
    $fresh.last_profile = $name
    return $fresh
}

function Get-ProfileDirty {
    param($config, $name)
    if (-not $name) { return $false }
    $entry = $script:ProfileMap[$name]
    if ($null -eq $entry) { return $false }
    $cur = Get-ProfileDelta $config
    if ($cur.Keys.Count -ne $entry.Keys.Count) { return $true }
    foreach ($key in $cur.Keys) {
        if (-not $entry.Contains($key)) { return $true }
        $a = $entry[$key]; $b = $cur[$key]
        if ($a -is [array] -or $b -is [array]) {
            $aa = @($a); $bb = @($b)
            if ($aa.Count -ne $bb.Count) { return $true }
            for ($i = 0; $i -lt $aa.Count; $i++) {
                # hashtable / PSCustomObject elements stringify identically
                # ("System.Collections.Hashtable"), so compare via JSON
                if ($aa[$i] -is [hashtable] -or $aa[$i] -is [PSCustomObject] -or $bb[$i] -is [hashtable] -or $bb[$i] -is [PSCustomObject]) {
                    if ((ConvertTo-Json $aa[$i] -Compress) -ne (ConvertTo-Json $bb[$i] -Compress)) { return $true }
                } elseif ([string]$aa[$i] -ne [string]$bb[$i]) { return $true }
            }
        } elseif ($a -is [double] -or $a -is [float] -or $b -is [double] -or $b -is [float] -or $a -is [int] -or $b -is [int] -or $a -is [long] -or $b -is [long]) {
            # Parse strings invariantly: a hand-edited "0.8" must not become 8
            # under de-DE. Non-numeric strings fall back to string comparison.
            $inv = [System.Globalization.CultureInfo]::InvariantCulture
            $da = 0.0; $db = 0.0; $okA = $true; $okB = $true
            if ($a -is [string]) { $okA = [double]::TryParse($a, [System.Globalization.NumberStyles]::Float, $inv, [ref]$da) } else { $da = [double]$a }
            if ($b -is [string]) { $okB = [double]::TryParse($b, [System.Globalization.NumberStyles]::Float, $inv, [ref]$db) } else { $db = [double]$b }
            if ($okA -and $okB) { if ([math]::Abs($da - $db) -ge 0.0001) { return $true } }
            elseif ([string]$a -ne [string]$b) { return $true }
        } elseif ([string]$a -ne [string]$b) { return $true }
    }
    return $false
}

function Save-State {
    param($config, $Path = $stateFile)
    $state = [ordered]@{ schema_version = 1 }
    $delta = Get-ProfileDelta $config
    foreach ($key in $delta.Keys) { $state[$key] = Encode-ConfigValue $delta[$key] }
    $state['model'] = $config.model
    $state['mmproj'] = $config.mmproj
    $state['spec_draft_model'] = $config.spec_draft_model
    $state['model_dir'] = $config.model_dir
    $state['mmproj_dir'] = $config.mmproj_dir
    $state['draft_dir'] = $config.draft_dir
    $state['lora_dir'] = $config.lora_dir
    $state['extra_args'] = if ($null -eq $config.extra_args) { @() } else { @($config.extra_args) }   # array of entries, one parameter each
    $state['server_exe'] = $config.server_exe
    $state['last_profile'] = $config.last_profile
    $state['lang'] = $script:Lang
    try {
        Write-JsonAtomic $Path $state
    } catch {
        Write-Host "[$(__('msg_warning'))] $(__('state_save_failed'))." -ForegroundColor Red
    }
}

function Load-State {
    param($Path = $stateFile)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    try {
        return (Get-Content $Path -Raw -Encoding UTF8 | ConvertFrom-Json)
    } catch {
        Write-Host "[$(__('msg_warning'))] $(__('state_corrupt'))." -ForegroundColor Red
        return $null
    }
}

function Apply-State {
    param($config, $state)
    # Legacy lora_scaled entries are merged only after the loop, so the
    # result does not depend on JSON property order (a `lora` key later in
    # the file must not overwrite them).
    $pendingLoraScaled = @()
    foreach ($prop in $state.PSObject.Properties) {
        $key = $prop.Name
        if ($key -eq 'schema_version') { continue }
        $val = Decode-ConfigValue $prop.Value
        switch ($key) {
            'model'            { if ($null -ne $val) { $config.model = $val } }
            'mmproj'           { if ($null -ne $val) { $config.mmproj = $val } }
            'spec_draft_model' { if ($null -ne $val) { $config.spec_draft_model = $val } }
            'model_dir'        { if ($null -ne $val) { $config.model_dir = $val } }
            'mmproj_dir'       { if ($null -ne $val) { $config.mmproj_dir = $val } }
            'draft_dir'        { if ($null -ne $val) { $config.draft_dir = $val } }
            'lora_dir'         { if ($null -ne $val) { $config.lora_dir = $val } }
            'extra_args'       {
                # New format: JSON array of entries. Old format: one free-form
                # string - regroup its tokens into entries on load.
                if ($val -is [array]) { $config.extra_args = @($val) }
                elseif ($val -is [string] -and $val) { $config.extra_args = Convert-ExtraArgsStringToEntries $val }
                elseif ($null -ne $val) { $config.extra_args = @() }
            }
            'server_exe'       { if ($null -ne $val) { $config.server_exe = $val } }
            'last_profile'     { if ($null -ne $val) { $config.last_profile = $val } }
            'lora_scaled' {
                # Legacy free-form "FNAME:SCALE,..." string, folded into the
                # unified lora entry list. Split on the LAST colon so Windows
                # drive letters survive (upstream splits on every colon).
                if ($val -is [string] -and $val) {
                    foreach ($part in ($val -split ',')) {
                        $part = $part.Trim()
                        $idx = $part.LastIndexOf(':')
                        if ($idx -le 0) { continue }
                        $s = 1.0
                        if (-not [double]::TryParse($part.Substring($idx + 1), [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$s)) { continue }
                        $pendingLoraScaled += @{ path = $part.Substring(0, $idx); scale = $s }
                    }
                }
            }
            'lang'             { if ($val -eq 'en' -or $val -eq 'zh') { $script:Lang = $val } }
            default {
                if ($Registry.Contains($key)) {
                    $r = Validate-ParamValue $key $val
                    if ($r[0]) { $config[$key] = $r[1] }
                    else { Write-Host "[$(__('msg_warning'))] $(__('state_invalid')): $key" -ForegroundColor Yellow }
                }
            }
        }
    }
    if ($pendingLoraScaled.Count -gt 0) {
        $entries = Normalize-LoraEntries $config.lora
        foreach ($e in $pendingLoraScaled) {
            if ($entries | Where-Object { $_.path -ieq $e.path }) { continue }
            $entries += $e
        }
        $config.lora = $entries
    }
    return $config
}

# =============================================================================
# SERVER BINARY RESOLUTION
#
# The launcher is portable: it may sit in any folder, and the llama-server.exe it
# drives may sit in any other folder. Any value may point at the .exe itself or
# at the folder that contains it. The folder of the winning .exe also becomes the
# working directory, because that is where the CUDA/ggml DLLs are loaded from.
# =============================================================================

function Test-ServerCandidate {
    param([string]$Value, [string]$From)
    if (-not $Value) { return $null }
    # Normalise here so every caller (-ServerExe, env var, saved setting,
    # interactive prompt) accepts pasted Explorer paths with quotes.
    $p = $Value.Trim()
    if ($p.Length -ge 2 -and $p.StartsWith('"') -and $p.EndsWith('"')) { $p = $p.Substring(1, $p.Length - 2) }
    if (Test-Path -LiteralPath $p -PathType Container) { $p = Join-Path $p 'llama-server.exe' }
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { return $null }
    if ((Split-Path $p -Leaf) -ine 'llama-server.exe') { return $null }
    $full = (Resolve-Path -LiteralPath $p).Path
    return [pscustomobject]@{
        Exe  = $full
        Dir  = (Split-Path $full -Parent)
        From = $From
    }
}

function Get-AutoServerCandidates {
    $parent = Split-Path $scriptDir -Parent
    return @(
        @{ Value = (Join-Path $parent    'llama-server.exe');           From = 'next to the launcher folder' },
        @{ Value = (Join-Path $scriptDir 'llama-server.exe');           From = 'inside the launcher folder' },
        @{ Value = (Join-Path $parent    'bin\llama-server.exe');       From = 'bin\ next to the launcher folder' },
        @{ Value = (Join-Path $scriptDir 'bin\llama-server.exe');       From = 'bin\ inside the launcher folder' },
        @{ Value = (Join-Path $parent    'build\bin\llama-server.exe'); From = 'build\bin\ next to the launcher folder' },
        @{ Value = (Join-Path $scriptDir 'build\bin\llama-server.exe'); From = 'build\bin\ inside the launcher folder' }
    )
}

function Resolve-Server {
    param($config)
    $plan = @()
    if ($script:ServerOverride) { $plan += @{ Value = $script:ServerOverride; From = 'command line' } }
    if ($env:LLAMA_SERVER_EXE)  { $plan += @{ Value = $env:LLAMA_SERVER_EXE;  From = 'LLAMA_SERVER_EXE' } }
    if ($config.server_exe)     { $plan += @{ Value = $config.server_exe;     From = 'saved setting' } }
    foreach ($c in $plan) {
        $hit = Test-ServerCandidate -Value $c.Value -From $c.From
        if ($hit) { return $hit }
    }
    foreach ($c in (Get-AutoServerCandidates)) {
        $hit = Test-ServerCandidate -Value $c.Value -From $c.From
        if ($hit) { return $hit }
    }
    $g = Get-Command 'llama-server.exe' -ErrorAction SilentlyContinue
    if ($g) {
        return [pscustomobject]@{ Exe = $g.Source; Dir = (Split-Path $g.Source -Parent); From = 'PATH' }
    }
    return $null
}

# Ask the user where the server is, the same way the model path is asked for.
# Loops until a usable path is given; an empty answer means "skip".
function Read-ServerPath {
    param($config, [string]$Why)
    while ($true) {
        Write-Host ""
        if ($Why) { Write-Host "$Why" -ForegroundColor Yellow }
        Write-Host "$(__('srv_ask'))" -ForegroundColor Cyan
        Write-Host "  $(__('srv_ask_hint'))" -ForegroundColor DarkGray
        $val = Read-Host "$(__('srv_label'))"
        if (-not $val) { return $false }
        $val = $val.Trim().Trim('"')          # Explorer's "Copy as path" adds quotes

        $hit = Test-ServerCandidate -Value $val -From 'user'
        if ($hit) {
            $config.server_exe = $hit.Exe
            Save-State $config
            $script:ServerOverride = $hit.Exe
            $script:Server = $hit
            Write-Host "[$(__('msg_ok'))] $(__('srv_saved')): $($hit.Exe)" -ForegroundColor Green
            Start-Sleep -Milliseconds 600
            return $true
        }

        if (Test-Path -LiteralPath $val -PathType Container) {
            Write-Host "[$(__('msg_error'))] $(__('srv_bad_folder')): $val" -ForegroundColor Red
        } else {
            Write-Host "[$(__('msg_error'))] $(__('srv_bad_path')): $val" -ForegroundColor Red
        }
        Start-Sleep -Milliseconds 900
    }
}

function Show-ServerUsage {
    Write-Host ""
    Write-Host "llama-server Launcher" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  launcher.ps1 [-ServerExe <path>] [-ShowServer] [-Help]" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  -ServerExe <path>  $(__('help_serverexe'))" -ForegroundColor Gray
    Write-Host "                     $(__('help_serverexe2'))" -ForegroundColor Gray
    Write-Host "  -ShowServer        $(__('help_showserver'))" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  $(__('help_order'))" -ForegroundColor Gray
    Write-Host "    $(__('help_order1'))" -ForegroundColor DarkGray
    Write-Host "    $(__('help_order2'))" -ForegroundColor DarkGray
    Write-Host ""
}

function Show-ProfileMenu {
    param($config, $mode)
    $map = $script:ProfileMap
    while ($true) {
        Clear-Host
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host "           $(__('main_title'))" -ForegroundColor Cyan
        Write-Host "============================================================"
        Write-Host ""
        $titleKey = $(if ($mode -eq 'save') { 'prof_save_title' } elseif ($mode -eq 'delete') { 'prof_delete_title' } else { 'prof_load_title' })
        Write-Host "=== $(__($titleKey)) ===" -ForegroundColor Cyan
        Write-Host ""
        $i = 1
        $keyMap = @{}
        foreach ($name in $map.Keys) {
            $keyMap["$i"] = $name
            Write-Host ("  [{0}] {1}" -f $i, $name) -ForegroundColor Yellow
            $i++
        }
        if ($map.Count -eq 0) { Write-Host "  $(__('prof_empty'))" -ForegroundColor DarkGray }
        Write-Host ""
        if ($mode -eq 'save') {
            Write-Host "  [N] $(__('prof_new_name'))" -ForegroundColor Cyan
        }
        Write-Host "  [B] $(__('sub_back'))" -ForegroundColor Green
        Write-Host ""
        $promptKey = $(if ($mode -eq 'save') { 'prof_pick_save' } elseif ($mode -eq 'delete') { 'prof_pick_delete' } else { 'prof_pick_load' })
        $choice = Read-Host $(__($promptKey))
        if ($choice -eq 'B' -or $choice -eq 'b' -or $choice -eq '') { return $config }
        if ($mode -eq 'save' -and ($choice -eq 'N' -or $choice -eq 'n')) {
            $name = Read-Host $(__('prof_name_prompt'))
            if (-not (Test-ProfileName $name)) {
                Write-Host "[$(__('msg_error'))] $(__('prof_name_invalid'))." -ForegroundColor Red
                Start-Sleep -Milliseconds 1000
                continue
            }
            if ($map.Contains($name)) {
                $ans = Read-Host "$(__('prof_overwrite')) '$name'"
                if ($ans -ne 'Y' -and $ans -ne 'y') { continue }
            }
            if (Save-Profile $config $name) {
                Write-Host "[$(__('msg_ok'))] $(__('prof_saved')): $name" -ForegroundColor Green
                $config.last_profile = $name
                Save-State $config
                return $config
            }
            continue
        }
        if ($keyMap.Contains($choice)) {
            $name = $keyMap[$choice]
            if ($mode -eq 'save') {
                $ans = Read-Host "$(__('prof_overwrite')) '$name'"
                if ($ans -eq 'Y' -or $ans -eq 'y') {
                    if (Save-Profile $config $name) {
                        Write-Host "[$(__('msg_ok'))] $(__('prof_saved')): $name" -ForegroundColor Green
                        $config.last_profile = $name
                        Save-State $config
                        return $config
                    }
                }
                continue
            }
            if ($mode -eq 'load') {
                # Loading replaces every registry param. Confirm whenever the
                # current settings differ from the target profile (not only
                # when a previous profile was active); a no-op reload of the
                # already-active profile skips the prompt.
                if (Get-ProfileDirty $config $name) {
                    $ans = Read-Host "$(__('prof_load_confirm'))"
                    if ($ans -ne 'Y' -and $ans -ne 'y') { continue }
                }
                $config = Apply-Profile $config $name
                Write-Host "[$(__('msg_ok'))] $(__('prof_loaded')): $name" -ForegroundColor Green
                Save-State $config
                return $config
            }
            # delete
            $ans = Read-Host "$(__('prof_delete_confirm')) '$name'"
            if ($ans -eq 'Y' -or $ans -eq 'y') {
                $oldEntry = $map[$name]
                $map.Remove($name)
                try {
                    Save-ProfileMap $map
                } catch {
                    $map[$name] = $oldEntry
                    Write-Host "[$(__('msg_error'))] $(__('prof_save_failed'))." -ForegroundColor Red
                    Start-Sleep -Milliseconds 1000
                    continue
                }
                if ($config.last_profile -eq $name) { $config.last_profile = '' }
                Write-Host "[$(__('msg_ok'))] $(__('prof_deleted')): $name" -ForegroundColor Green
                Save-State $config
                return $config
            }
            continue
        }
        Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
        Start-Sleep -Milliseconds 500
    }
}

# =============================================================================
# FILE/ENUM PICKERS
# =============================================================================

# Parse a user-typed index safely: $null on non-numeric or overflowing input
# (a bare [int] cast on a long digit string throws and kills the script).
function Parse-Index($s) {
    $n = 0
    if ([int]::TryParse([string]$s, [ref]$n)) { return $n }
    return $null
}

# Honest success line when a parameter is cleared: Always params become
# unsent (flag not emitted at all), others fall back to the default.
function Show-Cleared($key, $meta) {
    if ($meta.Always) {
        Write-Host "[$(__('msg_ok'))] $key $(__('edit_unsent'))" -ForegroundColor Green
    } elseif ($meta.Type -eq 'bool') {
        Write-Host "[$(__('msg_ok'))] $key $(__('edit_unsent')) ($(if ($meta.Default) { 'ON' } else { 'OFF' }))" -ForegroundColor Green
    } else {
        Write-Host "[$(__('msg_ok'))] $key $(__('edit_unsent')) ($($meta.Default))" -ForegroundColor Green
    }
}

function Pick-File($config, $key, $dir) {
    Write-Host ""
    if (-not $dir) { $dir = $config.model_dir }
    $models = @()
    if ($dir -and (Test-Path $dir)) {
        # @(...) forces an array: with exactly one .gguf, Get-ChildItem|ExpandProperty
        # returns a scalar string, and $models[0] would be its first character
        $models = @(Get-ChildItem $dir -Filter "*.gguf" | Select-Object -ExpandProperty FullName)
    }
    if ($models.Count -eq 0) {
        Write-Host "$(__('edit_no_gguf')) $dir" -ForegroundColor Yellow
        $path = Read-Host $(__('edit_file_prompt'))
        # Enter = clear (launcher-wide convention); a typed path must exist.
        if (-not $path) { return "" }
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Write-Host "[$(__('msg_error'))] $(__('msg_file_not_exist'))!" -ForegroundColor Red
            Start-Sleep -Milliseconds 800
            return $config[$key]
        }
        return $path
    }
    Write-Host "[0] <None/Empty>" -ForegroundColor Yellow
    for ($i = 0; $i -lt $models.Count; $i++) {
        $name = Split-Path $models[$i] -Leaf
        $size = ""
        try { $size = [math]::Round((Get-Item $models[$i]).Length / 1MB, 1); $size = " ($size MB)" } catch {}
        $marker = if ($models[$i] -eq $config[$key]) { " [*]" } else { "" }
        Write-Host ("[{0}] {1}{2}{3}" -f ($i + 1), $name, $size, $marker)
    }
    Write-Host "[M] $(__('edit_manual'))"
    Write-Host ""
    $choice = Read-Host "$(__('edit_choose')) $(__('edit_empty_reset'))"
    if ([string]::IsNullOrWhiteSpace($choice)) { return "" }  # Enter = clear
    if ($choice -eq '0') { return "" }
    if ($choice -eq 'M' -or $choice -eq 'm') {
        $mp = Read-Host $(__('edit_file_prompt'))
        if (-not $mp) { return "" }
        if (-not (Test-Path -LiteralPath $mp -PathType Leaf)) {
            Write-Host "[$(__('msg_error'))] $(__('msg_file_not_exist'))!" -ForegroundColor Red
            Start-Sleep -Milliseconds 800
            return $config[$key]
        }
        return $mp
    }
    $n = Parse-Index $choice
    if ($null -ne $n -and $n -ge 1 -and $n -le $models.Count) {
        return $models[$n - 1]
    }
    Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
    Start-Sleep -Milliseconds 800
    return $config[$key]
}

# Sentinel returned by Pick-Enum on invalid input. Must never be a real
# option value; Edit-OneParam leaves the config untouched when it sees it.
$script:PickEnumInvalid = '__INVALID_CHOICE__'

function Pick-Enum($current, $options) {
    Write-Host ""
    for ($i = 0; $i -lt $options.Count; $i++) {
        $marker = if ([string]$options[$i] -eq [string]$current) { " [*]" } else { "" }
        $disp = if ([string]::IsNullOrEmpty([string]$options[$i])) { "  $(__('edit_enum_default'))" } else { "  $($options[$i])" }
        Write-Host ("  [{0}]{1}{2}" -f ($i + 1), $disp, $marker)
    }
    Write-Host ""
    $choice = Read-Host "$(__('edit_choose_num')) $(__('edit_empty_reset'))"
    if ([string]::IsNullOrWhiteSpace($choice)) { return $null }  # signal reset to default
    $n = Parse-Index $choice
    if ($null -ne $n -and $n -ge 1 -and $n -le $options.Count) {
        return $options[$n - 1]
    }
    return $script:PickEnumInvalid
}

# =============================================================================
# PARAMETER EDITOR DISPATCHER
# =============================================================================

function Edit-OneParam($config, $key) {
    $meta = $Registry[$key]
    $current = $config[$key]
    # Display honestly: unsent shows as not-set, never as the Default.
    # (parallel's old Default of 1 lied: unsent means server auto = 4 slots.)
    $curDisp = $(if ($null -eq $current) { __('edit_notset') } else { $current })
    if ($null -eq $current) { $current = $meta.Default }
    Write-Host ""
    Write-Host "=== $key ===" -ForegroundColor Cyan
    Write-Host "$(__('edit_desc')): $($meta.Desc)"
    switch ($meta.Type) {
        "bool" {
            Write-Host ""
            $labels = @("ON", "OFF")
            for ($i = 0; $i -lt $labels.Count; $i++) {
                $val = ($i -eq 0)
                $marker = if ($val -eq $current) { " [*]" } else { "" }
                Write-Host ("  [{0}] {1}{2}" -f ($i + 1), $labels[$i], $marker)
            }
            Write-Host ""
            $choice = Read-Host "$(__('edit_choose_num')) $(__('edit_empty_reset'))"
            if ([string]::IsNullOrWhiteSpace($choice)) {
                # Empty = unsent (flag not emitted). For non-Always params this is
                # equivalent to the default; for Always params it cancels them.
                $config[$key] = $null
                Show-Cleared $key $meta
            } elseif ($choice -eq '1') {
                $config[$key] = $true
                Write-Host "[$(__('msg_ok'))] $key $(__('edit_ok_set')) ON" -ForegroundColor Green
            } elseif ($choice -eq '2') {
                $config[$key] = $false
                Write-Host "[$(__('msg_ok'))] $key $(__('edit_ok_set')) OFF" -ForegroundColor Green
            } elseif ($choice) {
                Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                Start-Sleep -Milliseconds 800
            }
        }
        "enum" {
            $newVal = Pick-Enum $current $meta.EnumValues
            if ($newVal -eq $script:PickEnumInvalid) {
                # Typo: leave the value untouched. (Returning $current used to
                # materialise the Default when the param was unsent/$null.)
                Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                Start-Sleep -Milliseconds 800
            } elseif ($null -eq $newVal) {
                $config[$key] = $null   # unsent, not just default-valued
                Show-Cleared $key $meta
            } else {
                $config[$key] = $newVal
                Write-Host "[$(__('msg_ok'))] $key $(__('edit_ok_set')) $($config[$key])" -ForegroundColor Green
            }
        }
        "int" {
            $minStr = $(if ($null -ne $meta.Min) { " ($($meta.Min)-$($meta.Max))" } else { "" })
            $val = Read-Host "$(__('edit_enter')) ($(__('edit_current')): $curDisp) $(__('edit_empty_reset'))$minStr"
            if ($val -match '^-?\d+$') {
                $iv = [long]0
                # [long] TryParse: seed accepts the full unsigned 32-bit range,
                # and an overflowing digit string reports "out of range"
                # instead of throwing or claiming the input is not an integer.
                if ([long]::TryParse($val, [ref]$iv)) {
                    if (($null -eq $meta.Min) -or ($iv -ge $meta.Min -and $iv -le $meta.Max)) {
                        $config[$key] = $iv
                        Write-Host "[$(__('msg_ok'))] $key $(__('edit_ok_set')) $iv" -ForegroundColor Green
                    } else { Write-Host "[$(__('msg_error'))] $(__('edit_out_of_range'))" -ForegroundColor Red }
                } else { Write-Host "[$(__('msg_error'))] $(__('edit_out_of_range'))" -ForegroundColor Red }
            } elseif ($val) { Write-Host "[$(__('msg_error'))] $(__('edit_must_int'))" -ForegroundColor Red }
            else { $config[$key] = $null; Show-Cleared $key $meta }
        }
        "float" {
            $minStr = $(if ($null -ne $meta.Min) { " ($($meta.Min)-$($meta.Max))" } else { "" })
            $val = Read-Host "$(__('edit_enter')) ($(__('edit_current')): $curDisp) $(__('edit_empty_reset'))$minStr"
            if ($val -match '^-?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$') {
                # InvariantCulture: regex guarantees ASCII decimal format ('.' separator).
                # TryParse, not Parse: an overflowing exponent (1e999) must not
                # throw and kill the script.
                $fv = 0.0
                if (-not [double]::TryParse($val, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$fv)) {
                    Write-Host "[$(__('msg_error'))] $(__('edit_must_number'))" -ForegroundColor Red
                } elseif (($null -eq $meta.Min) -or ($fv -ge $meta.Min -and $fv -le $meta.Max)) {
                    $config[$key] = $fv
                    Write-Host "[$(__('msg_ok'))] $key $(__('edit_ok_set')) $($fv.ToString([System.Globalization.CultureInfo]::InvariantCulture))" -ForegroundColor Green
                } else { Write-Host "[$(__('msg_error'))] $(__('edit_out_of_range'))" -ForegroundColor Red }
            } elseif ($val) { Write-Host "[$(__('msg_error'))] $(__('edit_must_number'))" -ForegroundColor Red }
            else { $config[$key] = $null; Show-Cleared $key $meta }
        }
        "file" {
            $browseDir = if ($key -eq "mmproj") { $config.mmproj_dir }
                         elseif ($key -eq "spec_draft_model") { $config.draft_dir }
                         else { $config.model_dir }
            if ([string]::IsNullOrWhiteSpace($config[$key])) {
                $config[$key] = Pick-File $config $key $browseDir
            } else {
                $choice = Read-Host "$key = $($config[$key]) - $(__('edit_file_actions'))"
                if ($choice -eq 'B' -or $choice -eq 'b') { $config[$key] = Pick-File $config $key $browseDir }
                elseif (-not $choice) { $config[$key] = $null; Show-Cleared $key $meta }
                elseif ($choice -eq 'K' -or $choice -eq 'k') { }
                elseif (Test-Path -LiteralPath $choice -PathType Leaf) {
                    $config[$key] = $choice
                    Write-Host "[$(__('msg_ok'))] $key $(__('edit_ok_set')) $choice" -ForegroundColor Green
                }
                else {
                    Write-Host "[$(__('msg_error'))] $(__('msg_file_not_exist'))!" -ForegroundColor Red
                    Start-Sleep -Milliseconds 800
                }
            }
        }
        "filelist" {
            Show-LoraMenu $config
        }
        "string" {
            $val = Read-Host "$(__('edit_enter')) ($(__('edit_current')): $curDisp) $(__('edit_empty_reset'))"
            if ($val) {
                $config[$key] = $val
                Write-Host "[$(__('msg_ok'))] $key $(__('edit_ok_set')) $val" -ForegroundColor Green
            } else {
                $config[$key] = $null
                Show-Cleared $key $meta
            }
        }
        "sampler_chain" {
            Write-Host ""
            Write-Host "$(__('edit_samplers')):" -ForegroundColor Cyan
            Write-Host " penalties, dry, top_n_sigma, top_k, typ_p, top_p, min_p, xtc, temperature"
            Write-Host ""
            Write-Host "$(__('edit_shortcuts')):" -ForegroundColor Magenta
            Write-Host "  d  = dry"
            Write-Host "  e  = penalties"
            Write-Host "  k  = top_k"
            Write-Host "  p  = top_p"
            Write-Host "  t  = temperature"
            Write-Host "  x  = xtc"
            Write-Host "  m  = min_p"
            Write-Host "  y  = typ_p"
            Write-Host "  s  = top_n_sigma"
            Write-Host "  (letters can be combined, e.g. ekp = penalties,top_k,top_p)"
            Write-Host ""
            $val = Read-Host "$(__('edit_samp_cur')) ($(__('edit_current')): $curDisp) $(__('edit_empty_reset'))"
            if (-not $val) {
                $config[$key] = $null
                Show-Cleared $key $meta
            } elseif ($val -match '^[a-zA-Z_]+$' -and ($val.ToLower() -in $SamplerList)) {
                # Single full name, e.g. dry or temperature (case-insensitive).
                $config[$key] = $val.ToLower()
                Write-Host "[$(__('msg_ok'))] $(__('msg_samplers_ok'))" -ForegroundColor Green
            } elseif ($val -match '^[a-zA-Z]+$') {
                # Shortcut-letter sequence, case-insensitive: expand each letter
                # via $SamplerSeqMap. (The old table advertised "d = default
                # chain" but the map was never consulted.)
                $expanded = @()
                $bad = $false
                foreach ($ch in $val.ToCharArray()) {
                    $lk = [string]$ch.ToString().ToLower()
                    if ($SamplerSeqMap.ContainsKey($lk)) { $expanded += $SamplerSeqMap[$lk] }
                    else { $bad = $true; break }
                }
                if ($bad) {
                    Write-Host "[$(__('msg_error'))] $(__('edit_sampler_bad_letter')): $val" -ForegroundColor Red
                    Start-Sleep -Milliseconds 800
                } else {
                    $config[$key] = ($expanded -join ';')
                    Write-Host "[$(__('msg_ok'))] $(__('msg_samplers_ok'))" -ForegroundColor Green
                }
            } elseif ($val -match '[;,]') {
                # Full names separated by ';' or ',': normalise (trim, lowercase) and validate.
                $names = @($val -split '[;,]' | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
                $bad = @($names | Where-Object { $_ -notin $SamplerList })
                if ($bad.Count -gt 0) {
                    Write-Host "[$(__('msg_error'))] $(__('edit_sampler_bad_name')): $($bad -join ', ')" -ForegroundColor Red
                    Start-Sleep -Milliseconds 800
                } else {
                    $config[$key] = ($names -join ';')
                    Write-Host "[$(__('msg_ok'))] $(__('msg_samplers_ok'))" -ForegroundColor Green
                }
            } else {
                Write-Host "[$(__('msg_error'))] $(__('edit_sampler_not_name')): $val" -ForegroundColor Red
                Start-Sleep -Milliseconds 800
            }
        }
        "logit_bias" {
            Write-Host ""
            Write-Host "$(__('edit_biases')):" -ForegroundColor Yellow
            $biasList = @($current)
            if ($biasList.Count -eq 0) { Write-Host "  $(__('edit_bias_none'))" }
            else { for ($i = 0; $i -lt $biasList.Count; $i++) { Write-Host "  [$i] $($biasList[$i])" } }
            Write-Host ""
            Write-Host "[A] $(__('edit_bias_add'))  [R] $(__('edit_bias_rem'))  [C] $(__('edit_bias_clr'))  [Enter] $(__('edit_bias_done'))" -ForegroundColor Cyan
            $act = Read-Host "$(__('edit_action'))"
            $actUpper = $act.ToUpper()
            $changed = $false
            if ($actUpper -eq 'A') {
                $tb = Read-Host $(__('edit_bias_prompt'))
                if ($tb -match '^\d+[+-][^\s]+$') {
                    $config[$key] = @($current) + $tb.Trim()
                    $changed = $true
                } elseif ($tb) {
                    Write-Host "[$(__('msg_error'))] $(__('edit_bias_bad'))" -ForegroundColor Red
                    Start-Sleep -Milliseconds 800
                }
            } elseif ($actUpper -eq 'R') {
                $idx = Parse-Index (Read-Host $(__('edit_bias_idx')))
                if ($null -ne $idx -and $idx -ge 0 -and $idx -lt $biasList.Count) {
                    $new = [System.Collections.ArrayList]@($current)
                    $new.RemoveAt($idx)
                    $config[$key] = @($new)
                    $changed = $true
                } else {
                    Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                    Start-Sleep -Milliseconds 500
                }
            } elseif ($actUpper -eq 'C') { $config[$key] = @(); $changed = $true }
            if ($changed) { Write-Host "[$(__('msg_ok'))] $(__('msg_biases_ok'))" -ForegroundColor Green }
        }

    }
    Start-Sleep -Milliseconds 500
    # Persist immediately: closing the window mid-edit must not lose this change.
    Save-State $config
    return $config
}

# =============================================================================
# SUB-MENUS
# =============================================================================

function Show-SubMenu($config, $category, $title) {
    # Auto-show advanced if there are no primary params
    $primCount = 0
    foreach ($k in $Registry.Keys) { if ($Registry[$k].Cat -eq $category -and -not $Registry[$k].Adv) { $primCount++ } }
    $showAdvanced = ($primCount -eq 0)
    while ($true) {
        Clear-Host
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host "           $title" -ForegroundColor Cyan
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "$(__('sub_model')): $(if ($config.model) { Split-Path $config.model -Leaf } else { __('main_notsel') })" -ForegroundColor Yellow
        Write-Host "  $(__('sub_legend'))" -ForegroundColor DarkGray
        Write-Host ""

        $keyMap = @{}
        $idx = 1
        $maxW = 22
        foreach ($k in $Registry.Keys) {
            if ($Registry[$k].Cat -eq $category -and ((-not $Registry[$k].Adv) -or $showAdvanced)) {
                if ($k.Length -gt $maxW) { $maxW = $k.Length }
            }
        }

        # Primary params (numbered 1, 2, 3...)
        foreach ($k in $Registry.Keys) {
            if ($Registry[$k].Cat -eq $category -and -not $Registry[$k].Adv) {
                $label = "$idx"
                $keyMap[$label] = $k
                $valStr = Get-DisplayValue $config $k
                $modified = $(if (-not (Is-DefaultValue $config $k)) { " *" } else { "" })
                Write-Host ("  [{0}] {1}: {2}{3}" -f $label, $k.PadRight($maxW), $valStr, $modified)
                $idx++
            }
        }

        if ($showAdvanced) {
            Write-Host ""
            Write-Host "--- $(__('sub_advanced')) ---" -ForegroundColor Magenta
            foreach ($k in $Registry.Keys) {
                if ($Registry[$k].Cat -eq $category -and $Registry[$k].Adv) {
                    $label = "$idx"
                    $keyMap[$label] = $k
                    $valStr = Get-DisplayValue $config $k
                    $modified = $(if (-not (Is-DefaultValue $config $k)) { " *" } else { "" })
                    Write-Host ("  [{0}] {1}: {2}{3}" -f $label, $k.PadRight($maxW), $valStr, $modified)
                    $idx++
                }
            }
        } else {
            $advCount = 0
            foreach ($k in $Registry.Keys) { if ($Registry[$k].Cat -eq $category -and $Registry[$k].Adv) { $advCount++ } }
            $advModified = 0
            foreach ($k in $Registry.Keys) { if ($Registry[$k].Cat -eq $category -and $Registry[$k].Adv -and -not (Is-DefaultValue $config $k)) { $advModified++ } }
            Write-Host ""
            Write-Host "--- $advCount $(__('sub_hidden')) ($advModified $(__('sub_modified2'))) ---" -ForegroundColor DarkGray
        }

        # Show the "+" legend whenever this category has Always params at all,
        # not only when one is already explicitly set (that is exactly when
        # the user does not yet need the explanation).
        $hasAlways = $false
        foreach ($k in $Registry.Keys) { if ($Registry[$k].Cat -eq $category -and $Registry[$k].Always) { $hasAlways = $true; break } }
        if ($hasAlways) {
            Write-Host ""
            Write-Host "  $(__('sub_always_hint'))" -ForegroundColor DarkGray
        }

        Write-Host ""
        Write-Host "$(__('main_actions')):" -ForegroundColor Yellow
        Write-Host "  [T] $(if ($showAdvanced) { __('sub_hide') } else { __('sub_toggle') })" -ForegroundColor Cyan
        Write-Host "  [R] $(__('sub_reset'))" -ForegroundColor Magenta
        Write-Host "  [B] $(__('sub_back'))" -ForegroundColor Green
        Write-Host "  [Q] $(__('main_quit'))" -ForegroundColor Green
        Write-Host ""
        $choice = Read-Host $(__('sub_choice'))
        $choiceUpper = $choice.ToUpper()
        if ($choiceUpper -eq 'B') { return $config }
        if ($choiceUpper -eq 'Q') { Save-State $config; exit }
        if ($choiceUpper -eq 'T') { $showAdvanced = -not $showAdvanced; continue }
        if ($choiceUpper -eq 'R') {
            # Reset wipes the whole category; persist immediately (the loop
            # re-renders without returning to the main loop).
            $ans = Read-Host "$(__('sub_reset_confirm'))"
            if ($ans -ne 'Y' -and $ans -ne 'y') { continue }
            foreach ($k in $Registry.Keys) {
                if ($Registry[$k].Cat -eq $category) {
                    # Always params reset to unsent ($null), not to Default, so a
                    # reset category stops emitting them just like clearing one by one.
                    # Copy array defaults: assigning the registry's @() by reference
                    # would alias every reset to the same array object.
                    if ($Registry[$k].Always) { $config[$k] = $null }
                    elseif ($Registry[$k].Default -is [array]) { $config[$k] = @($Registry[$k].Default) }
                    else { $config[$k] = $Registry[$k].Default }
                }
            }
            Write-Host "[$(__('msg_ok'))] $(__('msg_cat_reset'))!" -ForegroundColor Green
            Save-State $config
            Start-Sleep -Milliseconds 800
            continue
        }
        if ($keyMap.ContainsKey($choice)) {
            $config = Edit-OneParam $config $keyMap[$choice]
        } elseif ($choiceUpper -ne '') {
            Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
            Start-Sleep -Milliseconds 500
        }
    }
}

# =============================================================================
# COMMAND BUILDER
# =============================================================================

# Split a free-form extra-args string on whitespace, honouring double quotes
# so values with spaces (e.g. --webui-config "{...}") stay in one token.
# Inside quotes, \" and \\ are escapes for a literal quote / backslash; the
# quotes themselves are kept in the token so Quote-Arg can re-escape them.
function Split-ExtraArgs([string]$text) {
    $tokens = [System.Collections.Generic.List[string]]::new()
    $cur = ''
    $inQuote = $false
    $chars = $text.ToCharArray()
    for ($i = 0; $i -lt $chars.Length; $i++) {
        $ch = $chars[$i]
        if ($inQuote -and $ch -eq '\' -and $i + 1 -lt $chars.Length -and ($chars[$i + 1] -eq '"' -or $chars[$i + 1] -eq '\')) {
            $cur += $ch; $cur += $chars[$i + 1]; $i++
        } elseif ($ch -eq '"') {
            $inQuote = -not $inQuote
            $cur += $ch
        } elseif (-not $inQuote -and [char]::IsWhiteSpace($ch)) {
            if ($cur.Length -gt 0) { $tokens.Add($cur); $cur = '' }
        } else {
            $cur += $ch
        }
    }
    if ($cur.Length -gt 0) { $tokens.Add($cur) }
    return ,$tokens.ToArray()
}

# Group a free-form extra-args string into one entry per parameter: a token
# starting with '-' starts a new entry, any other token is its value. Used to
# migrate old single-string state files into the per-entry list.
function Convert-ExtraArgsStringToEntries([string]$text) {
    $entries = [System.Collections.Generic.List[string]]::new()
    foreach ($tok in (Split-ExtraArgs $text)) {
        # A new entry starts with a flag (-c / --port); a bare negative number
        # (-1, -0.5) is a value belonging to the previous entry.
        if ($entries.Count -eq 0 -or $tok -match '^-[A-Za-z-]') {
            $entries.Add($tok)
        } else {
            $entries[$entries.Count - 1] = "$($entries[$entries.Count - 1]) $tok"
        }
    }
    return ,$entries.ToArray()
}

# =============================================================================
# EXTRA ARGS: per-entry editor (add / edit / delete one parameter at a time)
# =============================================================================

# Returns the registry key whose flag an extra-args entry would silently
# override (extra_args are appended last, so they win), or $null.
function Test-ExtraArgDuplicate($entry) {
    $toks = Split-ExtraArgs $entry
    if ($toks.Count -eq 0) { return $null }
    $flag = $toks[0]
    foreach ($k in $Registry.Keys) {
        if ($Registry[$k].Flag -ceq $flag) { return $k }
        if ($Registry[$k].FlagOff -and $Registry[$k].FlagOff -ceq $flag) { return $k }
    }
    return $null
}

# Normalize a lora value (legacy plain-string array, JSON-decoded objects,
# or in-memory entry hashtables) into @{ path; scale } entries. Dedupes by
# path (first wins) and drops empty paths. A missing or invalid scale falls
# back to 1.0 - TryParse zeroes its out parameter on failure, so the return
# value must be checked, not just the initial value.
function Normalize-LoraEntries($val) {
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $out = @()
    if ($null -eq $val) { return $out }
    foreach ($item in @($val)) {
        $p = $null; $d = 1.0
        if ($item -is [string]) {
            $p = $item
        } elseif ($null -ne $item.path) {
            $p = [string]$item.path
            # Use a numeric scale as-is: stringifying it first would render
            # "1,5" under de-DE and fail the invariant parse below.
            if ($item.scale -is [int] -or $item.scale -is [long] -or $item.scale -is [double] -or $item.scale -is [float] -or $item.scale -is [decimal]) {
                $d = [double]$item.scale
                if ([double]::IsNaN($d) -or [double]::IsInfinity($d)) { $d = 1.0 }
            } elseif (-not [double]::TryParse([string]$item.scale, [System.Globalization.NumberStyles]::Float, $inv, [ref]$d) -or [double]::IsNaN($d) -or [double]::IsInfinity($d)) { $d = 1.0 }
        }
        if (-not $p) { continue }
        # Encoding markers are never real paths: a corrupt @@JSON@@ value falls
        # back to its raw string in Decode-ConfigValue, and must not become
        # a phantom adapter entry here.
        if ($p -match '^@@(JSON|ARRAY)@@') { continue }
        if ($out | Where-Object { $_.path -ieq $p }) { continue }
        $out += @{ path = $p; scale = $d }
    }
    return ,$out
}

# --lora-scaled splits on every ':', so absolute Windows paths break upstream.
# Make the path relative to the server's working directory when both live on
# the same drive; otherwise return it unchanged.
function Get-RelativeToServer($path) {
    if (-not $script:Server -or -not $script:Server.Dir -or -not $path) { return $path }
    try {
        $base = [System.IO.Path]::GetFullPath($script:Server.Dir)
        $full = [System.IO.Path]::GetFullPath($path)
        if ($base.Length -lt 2 -or $full.Length -lt 2 -or $base.Substring(0, 2) -ine $full.Substring(0, 2)) { return $path }
        $bSeg = $base.TrimEnd('\') -split '\\'
        $fSeg = $full.TrimEnd('\') -split '\\'
        $i = 0
        while ($i -lt $bSeg.Count -and $i -lt $fSeg.Count -and $bSeg[$i] -ieq $fSeg[$i]) { $i++ }
        if ($i -ge $fSeg.Count) { return $path }
        $up = @()
        for ($j = $i; $j -lt $bSeg.Count; $j++) { $up += '..' }
        return (($up + $fSeg[$i..($fSeg.Count - 1)]) -join '\')
    } catch { return $path }
}

# Ask for an adapter scale: Enter = 1.0, non-numeric input falls back to 1.0.
function Read-LoraScale {
    $d = 1.0
    $raw = Read-Host "$(__('lora_scale_prompt'))"
    if ([string]::IsNullOrWhiteSpace($raw)) { return 1.0 }
    if (-not [double]::TryParse($raw, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$d) -or [double]::IsNaN($d) -or [double]::IsInfinity($d)) {
        Write-Host "[$(__('msg_info'))] $(__('lora_scale_invalid'))" -ForegroundColor Yellow
        return 1.0
    }
    return $d
}

# Scaled adapters cannot be addressed by absolute path upstream; warn when
# the file cannot be made relative to the server directory.
function Warn-LoraScaledDrive($path) {
    if (-not $script:Server -or -not $script:Server.Dir -or -not $path) { return }
    try {
        if ([System.IO.Path]::GetFullPath($script:Server.Dir).Substring(0, 2) -ine [System.IO.Path]::GetFullPath($path).Substring(0, 2)) {
            Write-Host "[$(__('msg_warning'))] $(__('lora_scale_warn'))" -ForegroundColor Yellow
        }
    } catch {}
}

# Pick several .gguf files from $dir by number (space-separated, e.g. "1 3 5").
# Returns an array of full paths (possibly empty). [M] asks for a typed path.
function Pick-Files-Multi($dir) {
    Write-Host ""
    $files = @()
    if ($dir -and (Test-Path $dir)) {
        $files = @(Get-ChildItem $dir -Filter "*.gguf" | Select-Object -ExpandProperty FullName)
    }
    if ($files.Count -eq 0) {
        Write-Host "$(__('edit_no_gguf')) $dir" -ForegroundColor Yellow
        $path = Read-Host $(__('edit_file_prompt'))
        if (-not $path) { return @() }
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            Write-Host "[$(__('msg_error'))] $(__('msg_file_not_exist'))!" -ForegroundColor Red
            Start-Sleep -Milliseconds 800
            return @()
        }
        return ,@($path)
    }
    for ($i = 0; $i -lt $files.Count; $i++) {
        $name = Split-Path $files[$i] -Leaf
        $size = ""
        try { $size = [math]::Round((Get-Item $files[$i]).Length / 1MB, 1); $size = " ($size MB)" } catch {}
        Write-Host ("[{0}] {1}{2}" -f ($i + 1), $name, $size)
    }
    Write-Host "[M] $(__('edit_manual'))"
    Write-Host ""
    $choice = Read-Host "$(__('lora_multi'))"
    if ([string]::IsNullOrWhiteSpace($choice)) { return @() }
    if ($choice -eq 'M' -or $choice -eq 'm') {
        $mp = Read-Host $(__('edit_file_prompt'))
        if (-not $mp) { return @() }
        if (-not (Test-Path -LiteralPath $mp -PathType Leaf)) {
            Write-Host "[$(__('msg_error'))] $(__('msg_file_not_exist'))!" -ForegroundColor Red
            Start-Sleep -Milliseconds 800
            return @()
        }
        return ,@($mp)
    }
    $picked = @()
    foreach ($tok in ($choice -split '\s+')) {
        if (-not $tok) { continue }
        $n = Parse-Index $tok
        if ($null -ne $n -and $n -ge 1 -and $n -le $files.Count -and $files[$n - 1] -notin $picked) {
            $picked += $files[$n - 1]
        }
    }
    if ($picked.Count -eq 0) {
        Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
        Start-Sleep -Milliseconds 800
    }
    return ,$picked
}

# LoRA adapter list editor: one unified list of @{ path; scale } entries.
# Scale 1.0 entries emit via --lora, others via --lora-scaled (see
# Build-ArgList). A file can only appear once, so the two flags can never
# load the same adapter twice.
function Show-LoraMenu($config) {
    while ($true) {
        Clear-Host
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host "           $(__('lora_title'))" -ForegroundColor Cyan
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host ""
        $entries = Normalize-LoraEntries $config.lora
        if ($entries.Count -eq 0) {
            Write-Host "  $(__('lora_none'))" -ForegroundColor DarkGray
        } else {
            for ($i = 0; $i -lt $entries.Count; $i++) {
                $sc = if ([math]::Abs([double]$entries[$i].scale - 1.0) -lt 0.0001) { "" } else { " (x$($entries[$i].scale))" }
                Write-Host ("  [{0}] {1}{2}" -f ($i + 1), (Split-Path $entries[$i].path -Leaf), $sc)
            }
        }
        Write-Host ""
        Write-Host "  [A] $(__('lora_add'))" -ForegroundColor Yellow
        Write-Host "  [D] $(__('lora_del'))" -ForegroundColor Yellow
        Write-Host "  [S] $(__('lora_scale'))" -ForegroundColor Yellow
        Write-Host "  [C] $(__('lora_clear'))" -ForegroundColor Yellow
        Write-Host "  [B] $(__('sub_back'))" -ForegroundColor Green
        Write-Host ""
        $choice = Read-Host $(__('sub_choice'))
        switch ($choice.ToUpper()) {
            "B" { return }
            "A" {
                $picked = Pick-Files-Multi $config.lora_dir
                if ($picked.Count -gt 0) {
                    $scale = Read-LoraScale
                    foreach ($p in $picked) {
                        if ($entries | Where-Object { $_.path -ieq $p }) {
                            Write-Host "[$(__('msg_info'))] $(Split-Path $p -Leaf) $(__('lora_dup'))" -ForegroundColor DarkGray
                        } else {
                            $entries += @{ path = $p; scale = $scale }
                            if ([math]::Abs($scale - 1.0) -ge 0.0001) { Warn-LoraScaledDrive $p }
                        }
                    }
                    $config.lora = $entries
                    Save-State $config
                }
            }
            "D" {
                if ($entries.Count -eq 0) { continue }
                $n = Parse-Index (Read-Host "$(__('lora_del')) [1-$($entries.Count)]")
                if ($null -ne $n -and $n -ge 1 -and $n -le $entries.Count) {
                    $n -= 1
                    $kept = @()
                    for ($i = 0; $i -lt $entries.Count; $i++) { if ($i -ne $n) { $kept += $entries[$i] } }
                    $entries = $kept
                    $config.lora = $entries
                    Save-State $config
                } else {
                    Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                    Start-Sleep -Milliseconds 800
                }
            }
            "S" {
                if ($entries.Count -eq 0) { continue }
                $n = Parse-Index (Read-Host "$(__('lora_scale')) [1-$($entries.Count)]")
                if ($null -ne $n -and $n -ge 1 -and $n -le $entries.Count) {
                    $n -= 1
                    $entries[$n].scale = Read-LoraScale
                    if ([math]::Abs([double]$entries[$n].scale - 1.0) -ge 0.0001) { Warn-LoraScaledDrive $entries[$n].path }
                    $config.lora = $entries
                    Save-State $config
                } else {
                    Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                    Start-Sleep -Milliseconds 800
                }
            }
            "C" {
                $config.lora = @()
                Save-State $config
            }
        }
    }
}

function Show-ExtraArgsMenu($config) {
    if ($null -eq $config.extra_args) { $config.extra_args = @() }
    if ($config.extra_args -is [string]) { $config.extra_args = Convert-ExtraArgsStringToEntries $config.extra_args }
    while ($true) {
        Clear-Host
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host "           $(__('extra_title'))" -ForegroundColor Cyan
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "  $(__('extra_hint'))" -ForegroundColor DarkGray
        Write-Host ""
        $i = 1
        foreach ($entry in @($config.extra_args)) {
            Write-Host ("  [{0}] {1}" -f $i, $entry)
            $i++
        }
        if (@($config.extra_args).Count -eq 0) { Write-Host "  $(__('extra_none'))" -ForegroundColor DarkGray }
        Write-Host ""
        Write-Host "$(__('main_actions')):" -ForegroundColor Yellow
        Write-Host "  [A] $(__('extra_add'))" -ForegroundColor Cyan
        Write-Host "  [N] $(__('extra_edit'))" -ForegroundColor Yellow
        Write-Host "  [D] $(__('extra_delete'))" -ForegroundColor Magenta
        Write-Host "  [C] $(__('extra_clear'))" -ForegroundColor Magenta
        Write-Host "  [B] $(__('sub_back'))" -ForegroundColor Green
        Write-Host "  [Q] $(__('main_quit'))" -ForegroundColor Green
        Write-Host ""
        $choice = Read-Host $(__('sub_choice'))
        switch ($choice.ToUpper()) {
            "B" { return $config }
            "Q" { Save-State $config; exit }
            "A" {
                $val = Read-Host $(__('extra_prompt_add'))
                if ($val -and $val.Trim()) {
                    if (-not $val.TrimStart().StartsWith('-')) {
                        Write-Host "[$(__('msg_warning'))] $(__('extra_warn_dash'))" -ForegroundColor Yellow
                    }
                    $dup = Test-ExtraArgDuplicate $val.Trim()
                    if ($dup) { $dupTmpl = __('extra_dup_warn'); Write-Host "[$(__('msg_warning'))] $($dupTmpl -f $dup)" -ForegroundColor Yellow }
                    $config.extra_args = @($config.extra_args) + $val.Trim()
                    Save-State $config
                }
            }
            "N" {
                $idx = Parse-Index (Read-Host $(__('extra_prompt_edit_num')))
                if ($null -ne $idx -and $idx -ge 1 -and $idx -le @($config.extra_args).Count) {
                    $list = [System.Collections.ArrayList]@($config.extra_args)
                    $cur = $list[$idx - 1]
                    $new = Read-Host "$(__('extra_prompt_edit')) ($(__('edit_current')): $cur)"
                    if ($new -and $new.Trim()) {
                        $dup = Test-ExtraArgDuplicate $new.Trim()
                        if ($dup) { $dupTmpl = __('extra_dup_warn'); Write-Host "[$(__('msg_warning'))] $($dupTmpl -f $dup)" -ForegroundColor Yellow }
                        $list[$idx - 1] = $new.Trim(); $config.extra_args = @($list)
                        Save-State $config
                    }
                } else {
                    Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                    Start-Sleep -Milliseconds 500
                }
            }
            "D" {
                $idx = Parse-Index (Read-Host $(__('extra_prompt_delete')))
                if ($null -ne $idx -and $idx -ge 1 -and $idx -le @($config.extra_args).Count) {
                    $target = @($config.extra_args)[$idx - 1]
                    $ans = Read-Host "$(__('extra_confirm')): $target? [Y/N]"
                    if ($ans -eq 'Y' -or $ans -eq 'y') {
                        $list = [System.Collections.ArrayList]@($config.extra_args)
                        $list.RemoveAt($idx - 1)
                        $config.extra_args = @($list)
                        Save-State $config
                    }
                } else {
                    Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                    Start-Sleep -Milliseconds 500
                }
            }
            "C" {
                $ans = Read-Host "$(__('extra_confirm')): $(__('extra_clear'))? [Y/N]"
                if ($ans -eq 'Y' -or $ans -eq 'y') { $config.extra_args = @(); Save-State $config }
            }
        }
    }
}

function Build-ArgList($config) {
    $list = [System.Collections.Generic.List[string]]::new()

    # Model (always first)
    if ($config.model) {
        $list.Add("-m")
        $list.Add($config.model)
    }

    # Iterate registry, emit explicitly set values. $null = unsent, so an
    # Always parameter is emitted only after the user sets it (even to its
    # default value); clearing it back to empty removes it from the command.
    foreach ($key in $Registry.Keys) {
        if ($key -eq "model") { continue }
        $meta = $Registry[$key]
        $val = $config[$key]
        if ($null -eq $val) { continue }

        # Safety: skip empty arrays, marker strings, and truly empty values
        if ([string]$val -match '^@@(ARRAY|JSON)@@') { continue }
        if ($val -is [array] -and $val.Count -eq 0) { continue }

        # Skip if default value
        if ($meta.Always) { }  # always emit
        elseif ($meta.Type -eq "bool" -and $val -eq $meta.Default) { continue }
        elseif ($meta.Type -eq "float" -and [math]::Abs([double]$val - [double]$meta.Default) -lt 0.0001) { continue }
        elseif ($meta.Type -ne "bool" -and $meta.Type -ne "float" -and $meta.Type -ne "filelist" -and [string]$val -eq [string]$meta.Default) { continue }

        $flag = $meta.Flag

        switch ($meta.Type) {
            "bool" {
                if ($meta.NeedsValue) {
                    # Value-type bool (binary expects <0|1>, not a bare flag)
                    $list.Add($flag)
                    if ($val) { $list.Add("1") } else { $list.Add("0") }
                }
                elseif ($val) { $list.Add($flag) }
                elseif ($meta.FlagOff -and $val -ne $meta.Default) { $list.Add($meta.FlagOff) }
            }
            "int" {
                if ([long]$val -ne [long]$meta.Default -or $meta.Always) {
                    $list.Add($flag)
                    $list.Add([string]$val)
                }
            }
            "float" {
                $list.Add($flag)
                $list.Add(([double]$val).ToString([System.Globalization.CultureInfo]::InvariantCulture))
            }
            "logit_bias" {
                foreach ($bias in $val) {
                    $list.Add($flag)
                    $list.Add($bias)
                }
            }
            "sampler_chain" {
                # Empty string is treated like $null (unsent), not as a bare
                # --samplers "" - reachable only via a hand-edited state file.
                if ($val -and $val -ne $meta.Default) {
                    $list.Add($flag)
                    $list.Add($val)
                }
            }
            "file" {
                if ($val) {
                    $list.Add($flag)
                    $list.Add($val)
                }
            }
            "filelist" {
                # Unified adapter list: scale 1.0 goes through --lora
                # (comma-joined absolute paths); other scales go through
                # --lora-scaled with paths made relative to the server dir
                # (upstream splits on every ':', so absolute Windows paths
                # would break there).
                if ($val -and $val.Count -gt 0) {
                    $plain = @(); $scaled = @()
                    foreach ($e in (Normalize-LoraEntries $val)) {
                        if ([math]::Abs([double]$e.scale - 1.0) -lt 0.0001) { $plain += $e.path }
                        else {
                            $rel = Get-RelativeToServer $e.path
                            # An absolute Windows path cannot be expressed in
                            # --lora-scaled (upstream splits on every ':'), so
                            # fall back to --lora at scale 1.0 rather than emit
                            # a flag that fails parsing and kills the startup.
                            if ($rel -eq $e.path -and $e.path -match '^[A-Za-z]:\\') {
                                Write-Host "[$(__('msg_warning'))] $(__('lora_scale_warn')): $($e.path)" -ForegroundColor Yellow
                                $plain += $e.path
                            } else {
                                $scaled += "${rel}:$(([double]$e.scale).ToString('0.######', [System.Globalization.CultureInfo]::InvariantCulture))"
                            }
                        }
                    }
                    if ($plain.Count -gt 0) { $list.Add($flag); $list.Add(($plain -join ",")) }
                    if ($scaled.Count -gt 0) { $list.Add("--lora-scaled"); $list.Add(($scaled -join ",")) }
                }
            }
            default {
                if ($val) {
                    $list.Add($flag)
                    $list.Add($val)
                }
            }
        }
    }

    # Free-form passthrough, appended last. If a flag appears here and also
    # came from the registry, the later (extra-args) occurrence wins in the
    # binary's parser.
    if ($config.extra_args) {
        foreach ($entry in @($config.extra_args)) {
            foreach ($tok in (Split-ExtraArgs $entry)) { $list.Add($tok) }
        }
    }

    return $list.ToArray()
}

# Quote one argument for a Windows command line (CommandLineToArgvW rules).
# Used by both Build-Command (display/copy) and the Start-Process launch path,
# so the preview and the real launch are quoted identically. Bare args pass
# through unchanged; anything with whitespace, a quote, or a backslash gets
# wrapped, with backslashes doubled only where they precede a quote or the
# closing quote.
function Quote-Arg([string]$arg) {
    if ($arg -notmatch '[\s"]') { return $arg }
    $sb = [System.Text.StringBuilder]::new()
    $null = $sb.Append('"')
    $bs = 0
    foreach ($ch in $arg.ToCharArray()) {
        if ($ch -eq '\') { $bs++ }
        elseif ($ch -eq '"') {
            $null = $sb.Append('\', ($bs * 2 + 1))
            $null = $sb.Append('"')
            $bs = 0
        } else {
            if ($bs -gt 0) { $null = $sb.Append('\', ($bs * 2)); $bs = 0 }
            $null = $sb.Append($ch)
        }
    }
    if ($bs -gt 0) { $null = $sb.Append('\', ($bs * 2)) }
    $null = $sb.Append('"')
    return $sb.ToString()
}

function Build-Command($config) {
    # Absolute path on purpose: this string is displayed and copied to the clipboard,
    # so it has to stay runnable from any working directory.
    $exe = ".\llama-server.exe"
    if ($script:Server) { $exe = $script:Server.Exe }
    $cmd = Quote-Arg $exe
    foreach ($arg in (Build-ArgList $config)) {
        $cmd += " $(Quote-Arg $arg)"
    }
    return $cmd
}

# Mask secret flag values for display (previews and screenshots must not leak
# hf_token / api_key). The real command is still built and launched as-is.
function Mask-Secrets([string]$cmd) {
    return [System.Text.RegularExpressions.Regex]::Replace(
        $cmd, '(?i)(--api-key|-hft|--hf-token)(\s+|=)("(\\.|[^"])*"|\S+)', '$1$2***')
}

function Test-HasSecrets($config) {
    if ($config.hf_token -or $config.api_key) { return $true }
    foreach ($entry in @($config.extra_args)) {
        $toks = Split-ExtraArgs $entry
        if ($toks.Count -gt 0 -and ($toks[0] -in @('--api-key', '-hft', '--hf-token') -or $toks[0] -match '^--(api-key|hf-token)=' -or $toks[0] -match '^-hft=')) { return $true }
    }
    return $false
}

# Prompt for a directory value. Enter clears it (launcher-wide convention);
# a non-existent typed path is rejected with feedback.
function Set-DirPrompt($config, $key, $promptKey, $okKey) {
    Write-Host ""
    $val = Read-Host "$(__($promptKey)) ($(__('edit_current')): $($config[$key])) $(__('edit_empty_reset'))"
    if ($val -and (Test-Path -LiteralPath $val -PathType Container)) {
        $config[$key] = $val
        Write-Host "[$(__('msg_ok'))] $(__($okKey))!" -ForegroundColor Green
        Start-Sleep -Milliseconds 500
    } elseif (-not $val) {
        $config[$key] = ""
        Write-Host "[$(__('msg_ok'))] $(__('msg_dir_cleared'))" -ForegroundColor Yellow
        Start-Sleep -Milliseconds 500
    } else {
        Write-Host "[$(__('msg_error'))] $(__('msg_dir_noexist'))!" -ForegroundColor Red
        Start-Sleep -Milliseconds 1000
    }
    Save-State $config
    return $config
}

function Show-PathsMenu($config) {
    # All directory/server path settings in one place (kept off the main menu).
    while ($true) {
        Clear-Host
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host "           $(__('main_paths'))" -ForegroundColor Cyan
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "  $(__('main_config')): $($config.model_dir)" -ForegroundColor DarkGray
        Write-Host "  $(__('main_mmproj_label')): $($config.mmproj_dir)" -ForegroundColor DarkGray
        Write-Host "  $(__('main_draft_label')): $($config.draft_dir)" -ForegroundColor DarkGray
        Write-Host "  $(__('main_lora_label')): $($config.lora_dir)" -ForegroundColor DarkGray
        $srvDisp = $(if ($script:Server) { $script:Server.Dir } else { $(__('srv_not_found')) })
        Write-Host "  $(__('srv_label')): $srvDisp" -ForegroundColor $(if ($script:Server) { 'DarkGray' } else { 'Red' })
        Write-Host ""
        Write-Host "$(__('main_actions')):" -ForegroundColor Yellow
        Write-Host "  [D] $(__('main_chdir'))" -ForegroundColor Yellow
        Write-Host "  [P] $(__('main_chmmprojdir'))" -ForegroundColor Yellow
        Write-Host "  [Y] $(__('main_chdraftdir'))" -ForegroundColor Yellow
        Write-Host "  [L] $(__('main_chloradir'))" -ForegroundColor Yellow
        Write-Host "  [S] $(__('main_chserver'))" -ForegroundColor Yellow
        Write-Host "  [B] $(__('sub_back'))" -ForegroundColor Green
        Write-Host ""
        $choice = Read-Host $(__('sub_choice'))
        switch ($choice.ToUpper()) {
            "B" { return $config }
            "D" { $config = Set-DirPrompt $config 'model_dir' 'msg_model_dir' 'msg_dir_updated' }
            "P" { $config = Set-DirPrompt $config 'mmproj_dir' 'msg_mmproj_dir' 'msg_mmproj_dir_updated' }
            "Y" { $config = Set-DirPrompt $config 'draft_dir' 'msg_draft_dir' 'msg_draft_dir_updated' }
            "L" { $config = Set-DirPrompt $config 'lora_dir' 'msg_lora_dir' 'msg_lora_dir_updated' }
            "S" { [void](Read-ServerPath -config $config) }
        }
    }
}

# =============================================================================
# MAIN MENU
# =============================================================================

function Show-Help($config) {
    Clear-Host
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "           $(__('help_title'))" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  $(__('help_before'))" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  $(__('help_first'))" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  $(__('help_startstop'))" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  $(__('help_cats'))" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  $(__('help_actions'))" -ForegroundColor Yellow
    Write-Host "  $(__('help_actions2'))" -ForegroundColor Yellow
    Write-Host "  $(__('help_actions3'))" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  $(__('help_marks'))" -ForegroundColor DarkGray
    Write-Host "  $(__('help_edit'))" -ForegroundColor DarkGray
    Write-Host "  $(__('help_persist'))" -ForegroundColor DarkGray
    Write-Host ""
    Read-Host $(__('msg_press_enter'))
}

# Read complete new lines appended to a log file since the last call.
# $State is a hashtable { Pos = <byte offset>, Partial = <unterminated tail> }.
# Reads with FileShare.ReadWrite so a process still writing the file does not
# block us; any read failure returns no lines (the log file still exists).
function Read-NewLogLines($Path, $State) {
    $lines = @()
    $buf = $null
    try {
        if (-not (Test-Path -LiteralPath $Path)) { return $lines }
        $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
        try {
            if ($fs.Length -lt $State.Pos) { $State.Pos = 0; $State.Partial = '' }
            $fs.Seek($State.Pos, [System.IO.SeekOrigin]::Begin) | Out-Null
            $len = $fs.Length - $fs.Position
            if ($len -gt 0) {
                $buf = New-Object byte[] $len
                $null = $fs.Read($buf, 0, $len)
                $State.Pos = $fs.Position
            }
        } finally { $fs.Dispose() }
    } catch { return $lines }
    if ($null -ne $buf -and $buf.Length -gt 0) {
        $parts = ($State.Partial + [System.Text.Encoding]::UTF8.GetString($buf)) -split "`n"
        $State.Partial = $parts[-1]
        for ($i = 0; $i -lt $parts.Length - 1; $i++) { $lines += $parts[$i].TrimEnd("`r") }
    }
    return $lines
}

# Display width of a string: CJK (non-ASCII) chars occupy two console cells.
function Get-DisplayWidth([string]$s) {
    $w = 0
    foreach ($ch in $s.ToCharArray()) { $w += $(if ([int]$ch -gt 127) { 2 } else { 1 }) }
    return $w
}

# One category row: name in the default colour, only the "[n modified]" badge
# is Yellow - so a heavily-tuned config does not turn the whole menu yellow.
# The name is padded to $targetW display cells (the widest category name in
# the current language + gap), so every badge starts at the same column
# regardless of language.
function Write-CatRow($config, $label, $nameKey, $cat, $targetW) {
    $name = __($nameKey)
    $pad = [Math]::Max(1, $targetW - (Get-DisplayWidth $name))
    Write-Host -NoNewline ("  [$label] $name$(' ' * $pad)")
    $info = Format-CatInfo $config $cat
    if ($info) { Write-Host $info -ForegroundColor Yellow } else { Write-Host "" }
}

function Show-MainMenu($config) {
    Clear-Host
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "           $(__('main_title'))" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan

    $modelName = __("main_notsel")
    if ($config.model) { $modelName = Split-Path $config.model -Leaf }

    $modCount = 0
    foreach ($key in $Registry.Keys) { if (-not (Is-DefaultValue $config $key)) { $modCount++ } }

    Write-Host ""
    Write-Host -NoNewline "$(__('main_model')): " -ForegroundColor DarkGray
    Write-Host $modelName
    if (-not $config.model) {
        Write-Host "  $(__('main_first_hint'))" -ForegroundColor Yellow
    }
    Write-Host "$(__('main_config')): $($config.model_dir)" -ForegroundColor DarkGray
    Write-Host "  $(__('main_mmproj_label')): $($config.mmproj_dir)" -ForegroundColor DarkGray
    Write-Host "  $(__('main_draft_label')): $($config.draft_dir)" -ForegroundColor DarkGray
    $loraCount = (Normalize-LoraEntries $config.lora).Count
    Write-Host "  $(__('main_lora_label')): $($config.lora_dir)  ($loraCount $(__('main_lora_loaded')))" -ForegroundColor DarkGray
    Write-Host "  $(__('main_extra_label')): $(@($config.extra_args).Count)" -ForegroundColor DarkGray
    $srvDisp = $(if ($script:Server) { $script:Server.Dir } else { $(__('srv_not_found')) })
    $srvColor = $(if ($script:Server) { 'White' } else { 'Red' })
    Write-Host -NoNewline "  $(__('srv_label')): " -ForegroundColor DarkGray
    Write-Host $srvDisp -ForegroundColor $srvColor
    $portDisp = $(if ($null -ne $config.port) { $config.port } else { $(__('main_port_default')) })
    Write-Host -NoNewline "  $(__('main_port')): " -ForegroundColor DarkGray
    Write-Host $portDisp
    $profName = $config.last_profile
    $star = ''
    if ($profName -and (Get-ProfileDirty $config $profName)) { $star = '*' }
    Write-Host -NoNewline "$(__('main_profile')): " -ForegroundColor DarkGray
    if ($profName) {
        Write-Host -NoNewline $profName
        if ($star) { Write-Host $star -ForegroundColor Yellow } else { Write-Host "" }
    } else { Write-Host $(__('prof_none')) }
    Write-Host -NoNewline "$(__('main_modified')): " -ForegroundColor DarkGray
    Write-Host -NoNewline "$modCount" -ForegroundColor Yellow
    Write-Host " ($(__('main_nondef')))" -ForegroundColor DarkGray
    Write-Host ""

    Write-Host "$(__('main_lang')): $($script:Lang.ToUpper())" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "=== $(__('main_cats')) ===" -ForegroundColor Cyan
    $maxNameW = 0
    foreach ($nk in @('cat_Model', 'cat_Context', 'cat_GPU', 'cat_CPU', 'cat_KV_Cache', 'cat_Sampling', 'cat_Sampling_Adv', 'cat_Server', 'cat_Parallel', 'cat_Chat', 'cat_RoPE', 'cat_Speculative', 'cat_LoRA', 'cat_Multimodal', 'cat_Logging', 'cat_MoE')) {
        $w = Get-DisplayWidth (__($nk))
        if ($w -gt $maxNameW) { $maxNameW = $w }
    }
    $catTargetW = $maxNameW + 2
    Write-CatRow $config "1" 'cat_Model' "Model" $catTargetW
    Write-CatRow $config "2" 'cat_Context' "Context" $catTargetW
    Write-CatRow $config "3" 'cat_GPU' "GPU" $catTargetW
    Write-CatRow $config "4" 'cat_CPU' "CPU" $catTargetW
    Write-CatRow $config "5" 'cat_KV_Cache' "KV Cache" $catTargetW
    Write-CatRow $config "6" 'cat_Sampling' "Sampling" $catTargetW
    Write-CatRow $config "7" 'cat_Sampling_Adv' "Sampling Adv" $catTargetW
    Write-CatRow $config "8" 'cat_Server' "Server" $catTargetW
    Write-CatRow $config "9" 'cat_Parallel' "Parallel" $catTargetW
    Write-CatRow $config "0" 'cat_Chat' "Chat" $catTargetW
    Write-CatRow $config "-" 'cat_RoPE' "RoPE" $catTargetW
    Write-CatRow $config "=" 'cat_Speculative' "Speculative" $catTargetW
    Write-CatRow $config "." 'cat_LoRA' "LoRA" $catTargetW
    Write-CatRow $config "/" 'cat_Multimodal' "Multimodal" $catTargetW
    Write-CatRow $config '\' 'cat_Logging' "Logging" $catTargetW
    Write-CatRow $config "Z" 'cat_MoE' "MoE" $catTargetW

    Write-Host ""
    Write-Host "=== $(__('main_actions')) ===" -ForegroundColor Cyan
    Write-Host "  --- $(__('main_grp_run')) ---" -ForegroundColor DarkGray
    Write-Host "  [S] $(__('main_start'))" -ForegroundColor Green
    Write-Host "  [P] $(__('main_paths'))"
    Write-Host "  [C] $(__('main_copy'))"
    Write-Host ""
    Write-Host "  --- $(__('main_grp_profile')) ---" -ForegroundColor DarkGray
    Write-Host "  [N] $(__('main_saveprofile'))"
    Write-Host "  [O] $(__('main_loadprofile'))"
    Write-Host "  [X] $(__('main_delprofile'))" -ForegroundColor Red
    Write-Host "  [E] $(__('main_extraargs'))"
    Write-Host ""
    Write-Host "  --- $(__('main_grp_misc')) ---" -ForegroundColor DarkGray
    Write-Host "  [U] $(__('main_devices'))"
    Write-Host "  [L] $(__('main_lang'))"
    Write-Host "  [?] $(__('help_title'))"
    Write-Host "  [Q] $(__('main_quit'))"
    Write-Host ""

    return Read-Host $(__('sub_choice'))
}

function Format-CatInfo($config, $category) {
    $mod = Get-NonDefaultCount $config $category
    if ($mod -gt 0) {
        # Parenthesise the lookup first: in '__(...) -f $mod' PowerShell would
        # fold the -f into the argument list and return the raw template.
        $tmpl = __('cat_modified')
        return ($tmpl -f $mod)
    }
    return ""
}

# =============================================================================
# MAIN LOOP
# =============================================================================

if ($MyInvocation.InvocationName -ne '.') {

$config = Get-DefaultConfig

# ---- Persistence: load profile map + restore session state ----
$script:ProfileMap = Load-ProfileMap
$config.last_profile = ''
$stateDoc = Load-State
if ($stateDoc) {
    # Apply-State returns the config; the caller does not need it, and an unassigned
    # return value dumps the whole config table to stdout on every start.
    $null = Apply-State $config $stateDoc
    Update-Descs
}
# Help only needs the restored language (state load is fast; the slow model
# validation happens later, after -ShowServer).
if ($Help) {
    Show-ServerUsage
    exit 0
}
# ---- Server binary: -ServerExe > env > saved setting > auto-detect ----
$script:ServerOverride = $null

if ($ServerExe) {
    if ($ServerExe.Trim().ToLower() -eq 'auto') {
        $config.server_exe = ''
        Save-State $config
        Write-Host "[$(__('msg_ok'))] $(__('srv_cleared'))" -ForegroundColor Green
    } else {
        $probe = Test-ServerCandidate -Value $ServerExe -From 'command line'
        if (-not $probe) {
            Write-Host "[$(__('msg_error'))] $(__('srv_not_found')): $ServerExe" -ForegroundColor Red
            exit 1
        }
        $script:ServerOverride = $probe.Exe   # this run
        $config.server_exe = $probe.Exe       # and every run after it
        Save-State $config
        Write-Host "[$(__('msg_ok'))] $(__('srv_saved')): $($probe.Exe)" -ForegroundColor Green
    }
}

# First-run gate: the model directory is the only mandatory setting
# (mmproj / draft / lora are all optional). Nothing else is shown until it
# points at a real folder.
while (-not $config.model_dir -or -not (Test-Path -LiteralPath $config.model_dir -PathType Container)) {
    Write-Host ""
    $val = Read-Host "$(__('msg_model_dir')) ($(__('edit_current')): $($config.model_dir)) $(__('edit_enter_dir'))"
    if ($val -and (Test-Path -LiteralPath $val -PathType Container)) {
        $config.model_dir = $val
        Save-State $config
        Write-Host "[$(__('msg_ok'))] $(__('msg_dir_updated'))!" -ForegroundColor Green
    } else {
        Write-Host "[$(__('msg_error'))] $(__('msg_dir_noexist'))!" -ForegroundColor Red
    }
}

$script:Server = Resolve-Server $config

# First run, or the binary was moved/deleted: ask for it, the same way the model
# path is asked for. Empty answer skips and leaves the menu usable.
if (-not $script:Server -and -not $ShowServer) {
    [void](Read-ServerPath -config $config -Why "$(__('srv_ask_first'))")
}

if ($ShowServer) {
    if ($script:Server) {
        Write-Host "$(__('srv_label')): $($script:Server.Exe)" -ForegroundColor Green
        Write-Host "  $(__('srv_src')): $($script:Server.From)" -ForegroundColor Gray
        exit 0
    }
    Write-Host "[$(__('msg_error'))] $(__('srv_not_found'))" -ForegroundColor Red
    Write-Host "  $(__('srv_hint'))" -ForegroundColor Yellow
    exit 1
}

# Interactive only from here on: warn about a stale model (with the pause so
# the user can read it before the first menu renders).
if ($config.model) {
    if ($config.model -notmatch '\.gguf$') {
        Write-Host "[$(__('msg_warning'))] $(__('msg_model_must_gguf'))." -ForegroundColor Yellow
        $config.model = ''
    } elseif (-not (Test-Path $config.model)) {
        Write-Host "[$(__('msg_warning'))] $(__('msg_model_not_found')): $(Split-Path $config.model -Leaf)" -ForegroundColor Yellow
        Write-Host "  $(__('prof_use_model'))" -ForegroundColor Yellow
        Start-Sleep -Milliseconds 1500
    }
}

$catMap = @{
    "1" = @{ Cat = "Model";        TitleKey = 'sub_title_Model' }
    "2" = @{ Cat = "Context";      TitleKey = 'sub_title_Context' }
    "3" = @{ Cat = "GPU";          TitleKey = 'sub_title_GPU' }
    "4" = @{ Cat = "CPU";          TitleKey = 'sub_title_CPU' }
    "5" = @{ Cat = "KV Cache";     TitleKey = 'sub_title_KV_Cache' }
    "6" = @{ Cat = "Sampling";     TitleKey = 'sub_title_Sampling' }
    "7" = @{ Cat = "Sampling Adv"; TitleKey = 'sub_title_Sampling_Adv' }
    "8" = @{ Cat = "Server";       TitleKey = 'sub_title_Server' }
    "9" = @{ Cat = "Parallel";     TitleKey = 'sub_title_Parallel' }
    "0" = @{ Cat = "Chat";         TitleKey = 'sub_title_Chat' }
    "-" = @{ Cat = "RoPE";         TitleKey = 'sub_title_RoPE' }
    "=" = @{ Cat = "Speculative";  TitleKey = 'sub_title_Speculative' }
    "." = @{ Cat = "LoRA";         TitleKey = 'sub_title_LoRA' }
    "/" = @{ Cat = "Multimodal";   TitleKey = 'sub_title_Multimodal' }
    "\" = @{ Cat = "Logging";      TitleKey = 'sub_title_Logging' }
    "Z" = @{ Cat = "MoE";          TitleKey = 'sub_title_MoE' }
}

while ($true) {
    $choice = Show-MainMenu $config

    switch ($choice.ToUpper()) {
        "S" {
            if (-not $config.model -or -not (Test-Path $config.model)) {
                Write-Host "[$(__('msg_error'))] $(__('msg_no_model'))!" -ForegroundColor Red
                Read-Host $(__('msg_press_enter'))
                continue
            }
            # Resolve the server FIRST: the command printed below must show the
            # real exe, not the '.\llama-server.exe' placeholder.
            if (-not $script:Server -and -not (Read-ServerPath -config $config -Why "$(__('srv_ask_first'))")) {
                Read-Host $(__('msg_press_enter'))
                continue
            }
            $cmd = Build-Command $config
            Write-Host ""
            Write-Host "$(__('msg_cmd_title')):" -ForegroundColor Cyan
            Write-Host (Mask-Secrets $cmd) -ForegroundColor Yellow
            Write-Host ""
            Write-Host "$(__('msg_starting'))" -ForegroundColor Green
            Write-Host ""
            $exePath = $script:Server.Exe
            $workDir = $script:Server.Dir
            $prevLoc = (Get-Location).Path
            Set-Location $workDir
            $argList = Build-ArgList $config
            # Quote with the same rules Build-Command uses for display, and pass the
            # joined string verbatim so Start-Process cannot re-quote it.
            $argLine = ($argList | ForEach-Object { Quote-Arg $_ }) -join ' '
            # Server stderr (all its logs) goes to a timestamped file in the
            # log\ subfolder so a crash leaves evidence after the menu redraws;
            # the wait loop tails the file so the console still shows live
            # output.
            $logDir = Join-Path $scriptDir 'log'
            if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }
            $logFile = Join-Path $logDir ("server-log-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")
            try {
                $process = Start-Process -FilePath $exePath `
                    -ArgumentList $argLine `
                    -NoNewWindow `
                    -PassThru `
                    -WorkingDirectory $workDir `
                    -RedirectStandardError $logFile
            } catch {
                Set-Location $prevLoc
                Write-Host "[$(__('msg_error'))] $(__('srv_start_failed')): $($_.Exception.Message)" -ForegroundColor Red
                Read-Host $(__('msg_press_enter'))
                continue
            }

            # Esc is the only way to ask to stop. Ctrl+C must do nothing at all:
            # the server shares this console, and a stray Ctrl+C used to kill
            # the launcher itself (the polling loop was interrupted and the
            # script unwound). Swallow the console event via CancelKeyPress
            # (registered through reflection: PS 5.1's type adapter hides
            # '[Console]::CancelKeyPress +=') and drop it - the flag is never
            # read, so Ctrl+C stays a no-op and only Esc reaches Read-Host.
            # The child also gets the event but does not reliably stop on it
            # (measured), so the launcher still owns the kill path via Esc.
            $ctrlCHandler = $null
            try {
                $ctrlCHandler = [System.ConsoleCancelEventHandler] {
                    param($sender, $e)
                    $e.Cancel = $true
                }
                [Console].GetMethod('add_CancelKeyPress').Invoke($null, @($ctrlCHandler))
            } catch { $ctrlCHandler = $null }

            $stopWanted = $false
            $interactive = $true
            try { $null = [Console]::KeyAvailable } catch { $interactive = $false }

            Write-Host ""
            Write-Host "$(__('srv_running'))" -ForegroundColor Cyan
            $srvPort = if ($config.port) { $config.port } else { 9931 }
            Write-Host "  http://127.0.0.1:$srvPort" -ForegroundColor Yellow
            Write-Host ""

            $logState = @{ Pos = 0; Partial = '' }
            while (-not $process.WaitForExit(200)) {
                try {
                    foreach ($l in (Read-NewLogLines $logFile $logState)) { Write-Host $l }
                    $stopAsked = $false
                    if ($interactive -and [Console]::KeyAvailable) {
                        $k = [Console]::ReadKey($true)
                        if ($k.Key -eq [ConsoleKey]::Escape) { $stopAsked = $true }
                    }
                    if ($stopAsked) {
                        # Only Esc asks to stop, and only a Y confirms:
                        # an accidental keypress must not kill a healthy server.
                        $ans = Read-Host "$(__('srv_stop_confirm'))"
                        if ($ans -eq 'Y' -or $ans -eq 'y') { $stopWanted = $true; break }
                    }
                } catch [System.Management.Automation.PipelineStoppedException] {
                    # Ctrl+C slipped past the handler: still a no-op. Keep the
                    # server running and keep polling instead of unwinding.
                }
            }
            # Flush any unterminated last line before killing/reading the exit code.
            if ($logState.Partial) { Write-Host $logState.Partial }
            if ($null -ne $ctrlCHandler) {
                try { [Console].GetMethod('remove_CancelKeyPress').Invoke($null, @($ctrlCHandler)) } catch {}
            }
            if (-not $process.HasExited) {
                Write-Host "$(__('srv_stopping'))" -ForegroundColor Yellow
                try {
                    Stop-Process -Id $process.Id -Force -ErrorAction Stop
                    $process.WaitForExit(10000) | Out-Null
                } catch {
                    Write-Host "[$(__('msg_warning'))] $(__('srv_stop_fail'))" -ForegroundColor Red
                }
            }
            # Restore the directory we came from: relative paths typed after
            # the server stops must resolve against the launcher, not here.
            Set-Location $prevLoc

            Write-Host ""
            # Flush the process handle: after a timed WaitForExit(200) PS 5.1 may
            # still report ExitCode as $null even though HasExited is true.
            $process.WaitForExit() | Out-Null
            if ($stopWanted) {
                Write-Host "[$(__('srv_stopped_by'))]" -ForegroundColor Yellow
            } elseif ($process.HasExited -and $process.ExitCode -ne 0) {
                Write-Host "[$(__('msg_exit_code')): $($process.ExitCode)]" -ForegroundColor Red
            } else {
                Write-Host "[$(__('msg_stopped'))]" -ForegroundColor Yellow
            }
            Write-Host "  $(__('srv_log_hint')): $logFile" -ForegroundColor DarkGray
            Read-Host $(__('msg_press_enter'))
        }
        "C" {
            if (-not $config.model -or -not (Test-Path $config.model)) {
                Write-Host "[$(__('msg_error'))] $(__('msg_no_model'))!" -ForegroundColor Red
                Read-Host $(__('msg_press_enter'))
                continue
            }
            if (-not $script:Server -and -not (Read-ServerPath -config $config -Why "$(__('srv_ask_first'))")) {
                Read-Host $(__('msg_press_enter'))
                continue
            }
            $cmd = Build-Command $config
            Write-Host ""
            Write-Host "$(__('msg_cmd_title')):" -ForegroundColor Cyan
            Write-Host (Mask-Secrets $cmd) -ForegroundColor Yellow
            Write-Host ""
            if (Test-HasSecrets $config) {
                $ans = Read-Host "$(__('msg_copy_secrets'))"
                if ($ans -ne 'Y' -and $ans -ne 'y') { continue }
            }
            try {
                # Set-Clipboard first: works in all desktop PS sessions (WinForms type is not loaded by default)
                $cmd | Set-Clipboard
                Write-Host "[$(__('msg_ok'))] $(__('msg_copied'))!" -ForegroundColor Green
            } catch {
                Write-Host "[$(__('msg_info'))] $(__('msg_no_clip'))." -ForegroundColor Yellow
            }
            Read-Host $(__('msg_press_enter'))
        }
        "P" {
            $config = Show-PathsMenu $config
        }
        "E" {
            $config = Show-ExtraArgsMenu $config
        }
        "U" {
            # One-shot device detection: no config/state is touched
            if (-not $script:Server -and -not (Read-ServerPath -config $config -Why "$(__('srv_ask_first'))")) {
                Read-Host $(__('msg_press_enter'))
                continue
            }
            Write-Host ""
            Write-Host "=== $(__('dev_title')) ===" -ForegroundColor Cyan
            try {
                Start-Process -FilePath $script:Server.Exe -ArgumentList '--list-devices' -NoNewWindow -WorkingDirectory $script:Server.Dir -Wait
            } catch {
                Write-Host "[$(__('msg_error'))] $(__('srv_start_failed')): $($_.Exception.Message)" -ForegroundColor Red
            }
            Write-Host ""
            Read-Host $(__('msg_press_enter'))
        }
        "N" { $config = Show-ProfileMenu $config 'save' }
        "O" { $config = Show-ProfileMenu $config 'load' }
        "X" { $config = Show-ProfileMenu $config 'delete' }
        "Q" {
            Save-State $config
            exit
        }
        "L" {
            $script:Lang = $(if ($script:Lang -eq 'en') { 'zh' } else { 'en' })
            Update-Descs
        }
        "?" { Show-Help $config }
        default {
            $upper = $choice.ToUpper()
            if ($catMap.ContainsKey($upper)) {
                $config = Show-SubMenu $config $catMap[$upper].Cat (__($catMap[$upper].TitleKey))
            } elseif ($choice -ne '') {
                Write-Host "[$(__('msg_error'))] $(__('edit_invalid_choice'))" -ForegroundColor Red
                Start-Sleep -Milliseconds 500
            }
        }
    }
    Save-State $config
}
}
