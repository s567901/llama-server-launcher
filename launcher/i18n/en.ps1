# i18n\en.ps1 - English detailed parameter descriptions
# Loaded by launcher.ps1 (dot-sourced). If this file is missing or corrupt,
# the built-in short descriptions are used instead.

$script:DescDetail = @{
    # ---- Model Loading ----
    model = @"
Model file to load. Must be a .gguf quantized model file.
Path to a .gguf file (default: none).
The only parameter that MUST be set - the server cannot start
without a model.
Use [1] (Model) or the model directory browser to select it.
"@
    mmproj = @"
Multimodal projector for vision/audio models (image, audio input).
Path to an .gguf projector file (default: none).
Set = the model accepts image/audio input; empty = text-only inference.
Required for vision/audio models; text-only models must leave it empty.
"@
    alias = @"
Name(s) the model is known by in the REST API.
Comma-separated alias list (default: none - the file name is used).
Aliases appear in model listings and API responses, so clients can
address the model by a friendly name instead of the file name.
"@
    hf_repo = @"
Download a model from Hugging Face at startup.
Repo in format <user>/<model>[:quant] (default: none).
Set = model (and matching mmproj) downloaded from Hugging Face and
cached locally. The :quant suffix selects the GGUF variant, e.g.
ggml-org/gemma-3-1b-it-GGUF:Q4_K_M.
Requires internet access; use offline mode to force cached files.
"@
    hf_file = @"
Override which GGUF file to take from a Hugging Face repo.
File path within the repo (default: none).
Set = that specific file is used when a repo holds multiple
quantized variants; overrides the :quant suffix of hf_repo.
"@
    hf_token = @"
Hugging Face access token for private/gated model repos.
Token string (default: value of the HF_TOKEN environment variable).
Set = private/gated repos can be downloaded; empty = public repos
only.
Can also be set via the HF_TOKEN environment variable instead.
"@
    model_url = @"
Download a model file directly from a URL.
Full http(s):// URL to a .gguf file (default: none).
Set = model downloaded from that URL and cached locally
(resumable download).
Use for self-hosted or non-HuggingFace model sources.
"@
    docker_repo = @"
Download a model from Docker Hub.
Repo in format [repo/]<model>[:quant] (default: none).
Set = model pulled from Docker Hub as an alternative to
Hugging Face; the repo defaults to 'ai/', e.g. gemma3 =
ai/gemma3.
"@
    tags = @"
Informational tags describing the model.
Comma-separated tag list (default: none).
Tags let frontends categorize or filter models; they are not
used for routing and do not affect inference.
"@
    mmproj_url = @"
Download a multimodal projector file from a URL.
Full http(s):// URL to the projector file (default: none).
Set = projector downloaded from that URL and cached locally.
Alternative to specifying a local mmproj path.
"@

    # ---- Context & Generation ----
    ctx_size = @"
Prompt context size in tokens (model input + conversation memory).
Token count, or 0 = use the model's trained context (default: 0).
Larger = longer conversations, more VRAM/RAM. Common values:
4096-32768; 131072+ needs a lot of memory.
Beyond the model's trained length may require RoPE scaling
(see rope_scaling).
"@
    batch_size = @"
Logical maximum batch size for prompt processing.
Token count (default: 2048).
Larger = higher prompt-processing throughput but more memory.
Together with ubatch_size controls how tokens are grouped;
typical range 512-20000 depending on VRAM.
"@
    ubatch_size = @"
Physical maximum micro-batch size - the actual processing unit.
Token count (default: 512), must be <= batch_size.
Smaller = lower memory spikes during prompt processing.
The default 512 is safe for most configurations.
"@
    flash_attn = @"
Flash Attention: optimized attention that cuts VRAM and speeds up
attention computation.
'on' | 'off' | 'auto' (default: auto).
on = enabled; off = legacy attention; auto = enabled when the
backend supports it. Disable only if you encounter issues.
"@
    n_predict = @"
Maximum number of tokens to generate per response.
Token count, or -1 = unlimited (default: -1).
Unlimited = generation stops at the EOS token or context limit.
A positive value is a hard cap; use it as a safety limit against
runaway output.
"@
    keep = @"
Number of initial prompt tokens to keep when the context shifts.
Token count, or -1 = keep all tokens (default: 0).
Keeps the start of the prompt (e.g. system prompt) in place during
context shifting in long conversations.
Only relevant when context_shift is enabled.
"@
    swa_full = @"
Use a full-size sliding-window attention cache instead of a rolling
buffer.
on | off (default: off).
on = full SWA cache, can improve quality for some models but uses
more memory; off = rolling buffer, less memory.
"@
    perf = @"
Enable internal libllama performance timing measurements.
on | off (default: on).
on = timing data printed, useful for debugging performance
issues; off = no measurements.
Adds minor overhead; the default on is fine for most use.
"@
    escape = @"
Process escape sequences (\n, \r, \t, \') in model output.
on | off (default: on).
on = escape sequences converted to the actual characters; off =
raw token output passed through unchanged.
"@
    warmup = @"
Perform a warmup run with an empty prompt before accepting requests.
on | off (default: on).
on = GPU memory pre-allocated and CUDA kernels initialized, so the
first request is faster; off = faster startup, the first request
pays the warmup cost.
"@
    spm_infill = @"
Use the SPM pattern (Suffix/Prefix/Middle) for code infill instead
of the default PSM pattern.
on | off (default: off).
on = Suffix/Prefix/Middle order; off = Prefix/Suffix/Middle order.
Only relevant for Fill-in-the-Middle (FIM) code completion; some
code models (e.g. Qwen Coder) expect SPM.
"@
    special = @"
Include special tokens (e.g. <|eot_id|>) in the generated text.
on | off (default: off).
on = special tokens passed through in the output; off = they are
filtered out, which is what you want for normal chat.
Use on only for debugging tokenizer behavior.
"@
    ignore_eos = @"
Ignore the End-of-Sequence token and keep generating.
on | off (default: off).
on = generation never stops at EOS, runs to the context limit;
off = the model stops at its natural end-of-sequence.
Use with caution - output can degrade; useful for testing.
"@

    # ---- GPU & Multi-GPU ----
    ngl = @"
Number of model layers to offload to GPU VRAM.
'auto' | 'all' | N (any integer, default: auto).
More layers on GPU = faster inference. 'all' = everything on GPU;
lower values if VRAM is insufficient; 0 = CPU-only inference.
The most important performance setting.
"@
    split_mode = @"
How to split the model across multiple GPUs.
none, layer, row, tensor (default: layer).
layer = pipeline by layers; row = weight tensors split by rows for
parallel processing; tensor = experimental tensor-level
parallelism; none = single GPU only.
"@
    main_gpu = @"
Primary GPU index (0-based) for model execution.
GPU number (default: 0).
With split_mode=none this is the only GPU used; with
split_mode=row, intermediate results and the KV cache stay on
this GPU.
"@
    tensor_split = @"
Fraction of the model to offload to each GPU.
Comma-separated proportions, e.g. '3,1' (default: none).
'3,1' = 75% of the model on GPU0, 25% on GPU1. Must match the
number of available GPUs.
"@
    fit = @"
Auto-adjust unset parameters to fit available device memory.
'on' | 'off' (default: on).
on = automatically reduces ctx_size and other parameters to fit
VRAM; off = no auto-adjustment, you control every parameter
exactly.
"@
    fit_target = @"
Target memory margin per device for the fit auto-adjustment.
Size in MiB (default: 1024).
The fit algorithm keeps this much VRAM free per device; increase
it if other processes need GPU memory.
"@
    fit_ctx = @"
Minimum context size the fit auto-adjustment may set.
Token count (default: 4096).
Prevents fit from reducing the context below this limit.
Increase if your application requires a minimum context window.
"@
    device = @"
Device IDs to use for offloading.
Comma-separated device list (default: unset = all detected devices).
Use [U] (Detect devices) in the main menu to see available
indices; 'none' = no offloading (CPU-only).
"@
    rpc = @"
RPC server addresses for distributed inference.
Comma-separated host:port list (default: none).
Set = model shards run across multiple machines via RPC; empty =
single machine only. Each remote node runs an rpc-server
instance.
"@
    op_offload = @"
Offload host tensor operations to the GPU.
on | off (default: on).
on = more operations run on GPU (faster); off = they stay on CPU,
use if you encounter CUDA errors.
Only relevant when using GPU offloading.
"@

    # ---- CPU & Threads ----
    threads = @"
Number of CPU threads for token generation.
Thread count, or -1 = auto-detect (default: -1).
More threads = faster CPU inference, up to the physical core
count.
With GPU offloading this mainly affects CPU-side operations.
"@
    threads_batch = @"
CPU threads for batch/prompt processing.
Thread count (default: -1 = same as threads).
Prompt processing parallelizes better than generation; set higher
than threads for faster prompt ingestion on multi-core systems.
"@
    cpu_mask = @"
Pin threads to specific CPU cores (hex bitmask).
Hex mask, e.g. 'FF' = cores 0-7 (default: none).
Set = threads only run on the masked cores (reproducible,
NUMA-aware pinning); empty = the OS schedules freely.
cpu_range is the simpler alternative form.
"@
    cpu_range = @"
Pin threads to a CPU core range.
Range in format lo-hi, e.g. '0-7' (default: none).
Set = threads only run on cores lo..hi; empty = free OS
scheduling.
Simpler alternative to the hex cpu_mask.
"@
    cpu_strict = @"
Enforce strict CPU placement per the affinity mask/range.
on | off (default: off).
on = threads never migrate across the allowed cores (reproducible
benchmarking); off = the OS may migrate threads within the
range.
"@
    prio = @"
Thread priority for generation threads.
-1=low, 0=normal, 1=medium, 2=high, 3=realtime (default: 0).
Higher priority = lower latency but can starve other processes.
Realtime (3) typically requires administrator privileges.
"@
    poll = @"
CPU polling level - the busy-wait tradeoff.
0-100 (default: 50).
Higher = less latency, more CPU consumption; 0 = no polling at
all.
"@
    cpu_mask_batch = @"
Pin batch/prompt threads to specific CPU cores (hex bitmask).
Hex mask (default: same as cpu_mask).
Batch threads use the masked cores independently of generation
threads.
"@
    cpu_range_batch = @"
Pin batch/prompt threads to a CPU core range.
Range in format lo-hi (default: same as cpu_range).
Batch threads use the range independently of generation threads.
"@
    cpu_strict_batch = @"
Enforce strict CPU placement for batch threads.
on | off (default: off, same as cpu_strict).
on = batch threads never migrate across the allowed cores.
"@
    prio_batch = @"
Thread priority for batch/prompt threads.
0=normal, 1=medium, 2=high, 3=realtime (default: 0).
Higher = batch work preempts other processes.
"@
    poll_batch = @"
CPU polling level for batch/prompt threads.
0-100 (default: same as poll).
Higher = less latency for batch processing, more CPU
consumption.
"@
    threads_http = @"
Threads for HTTP request handling.
Thread count, or -1 = auto (default: -1).
Increase if you handle many concurrent API clients; separate
from inference threads.
"@

    # ---- KV Cache & Memory ----
    cache_type_k = @"
Data type for the K cache (key tensors) in the KV cache.
f32, f16, bf16, f8_e4m3, q8_0, q4_0, q4_1, iq4_nl, q5_0, q5_1
(default: f16).
q8_0 = popular quality/size tradeoff; q4_0 = saves the most VRAM
with more quality loss; f16/f32 = maximum quality.
Note: this quantizes the KV cache, not the model weights.
"@
    cache_type_v = @"
Data type for the V cache (value tensors) in the KV cache.
Same options as cache_type_k (default: f16).
The V cache is more sensitive to quantization than the K cache -
keep f16 for best quality.
"@
    cache_type_k_swa = @"
K cache data type for the sliding-window attention (SWA) layers only.
Same options as cache_type_k (default: inherits -ctk when unsent).
Use it to quantize only the global layers while keeping SWA layers
in f16 - e.g. -ctk q4_1 with this set to f16. Leaving it empty
unsends it and the server inherits -ctk.
"@
    cache_type_v_swa = @"
V cache data type for the sliding-window attention (SWA) layers only.
Same options as cache_type_v (default: inherits -ctv when unsent).
Use it to quantize only the global layers while keeping SWA layers
in f16 - e.g. -ctv q4_1 with this set to f16. Leaving it empty
unsends it and the server inherits -ctv.
"@
    cache_ram = @"
Maximum total KV cache size across all server slots.
Size in MiB, or -1 = no limit, 0 = disable cache (default: 8192).
Higher = more prompts can be cached simultaneously; lower = less
RAM used.
"@
    kv_offload = @"
Offload the KV cache to GPU VRAM.
on | off (default: on).
on = faster generation, uses VRAM; off = KV stays on CPU, saves
VRAM, slower but allows larger context.
"@
    kv_unified = @"
Unified KV buffer shared across all server slots.
on | off (default: off).
on = one shared KV buffer, less total memory, slots share
capacity; off = each slot has its own buffer.
Pairs with cache_idle_slots: idle slots are only cleared when
unified KV is on.
"@
    kv_unified_per_slot = @"
Per-slot context cap when --kv-unified is on.
With a shared KV pool, each slot may use at most N tokens,
no matter how much pool space is free. The pool itself is
still sized by -c (or n_parallel * N when -c is unset).
0 = unset (default), no cap.
"@
    cache_idle_slots = @"
Save and clear idle slots to free memory.
on | off (default: on).
on = idle slot state saved to disk and RAM freed, reloaded on
return; off = slot state stays in RAM for instant reuse.
Requires cache_ram; idle-slot clearing only applies with
unified KV.
"@
    context_shift = @"
Sliding context window for effectively infinite conversations.
on | off (default: off).
on = when the context fills, older tokens shift out (with keep)
instead of stopping; off = generation stops at the context limit.
"@
    cache_reuse = @"
Minimum chunk size for KV cache reuse via KV shifting.
Size in tokens, or 0 = disabled (default: 0).
Higher = more reuse opportunities (faster repeated prefixes).
Requires cache_prompt enabled.
"@
    cache_prompt = @"
Server-side prompt caching for faster repeated prompts.
on | off (default: on).
on = processed prompt KV state is saved and reused instantly on
matching prompts; off = every prompt is fully reprocessed.
"@
    load_mode = @"
Model loading mode.
auto, none, mmap, mlock, mmap+mlock, dio (default: auto).
auto = mmap unless a device doesn't support it; mmap =
memory-map; mlock = keep fully in RAM (no swapping); dio = Direct
I/O.
Supersedes the separate mmap / mlock / direct_io flags.
"@
    repack = @"
Repack weights for a better memory layout on load.
on | off (default: on).
on = optimized layout (faster access); off = raw layout, use if
repacking causes issues with unusual model formats.
"@
    no_host = @"
Bypass the host CPU buffer, using extra GPU buffers.
on | off (default: off).
on = allows larger models on GPU; experimental, may cause
instability.
"@

    # ---- Sampling - Core ----
    temp = @"
Sampling temperature: controls output randomness.
0.0-10.0 (default: 0.8).
Low (0.1-0.5) = deterministic, good for facts; high (1.0-2.0) =
creative; 0 = greedy (always the most likely token).
Combine with top_k/top_p/min_p for finer control.
"@
    top_k = @"
Only sample from the K most likely tokens.
Integer count, or 0 = disabled (default: 40).
Lower = more focused output; higher = more diverse.
Works together with top_p/min_p/typical_p.
"@
    top_p = @"
Nucleus sampling: consider tokens until the cumulative
probability reaches P.
0.0-1.0 (default: 0.95). 1.0 = disabled.
Lower = tighter, more consistent; higher = more diverse.
Popular: 0.7-0.9 with temp 0.7-0.8.
"@
    min_p = @"
Remove tokens whose probability is below P times the top
token's.
0.0-1.0 (default: 0.05). 0.0 = disabled.
Removes obviously wrong tokens; higher = more aggressive
filtering.
Pairs well with temp=1.0.
"@
    top_n_sigma = @"
Keep only tokens within N standard deviations of the mean logit.
Value, or -1 = disabled (default: -1).
Low N = tight distribution; high N = permissive.
An adaptive alternative to top_k/top_p.
"@
    typical_p = @"
Locally typical sampling: prefer tokens with "typical"
information content.
0.0-1.0 (default: 1.0 = disabled).
Lower = more typical, less surprising output; ~0.2 is a common
starting value.
Use as an alternative to top_p for smoother token filtering.
"@
    repeat_last_n = @"
Number of recent tokens considered for repetition penalties.
Token count, or 0 = disabled (default: 64).
Larger = penalties remember more of the recent text.
Negative values are rejected by the binary.
"@
    repeat_penalty = @"
Penalize tokens that appeared recently.
Multiplier, 1.0 = disabled (default: 1.0). Range: 1.0-100.0.
1.05-1.15 = common; higher = stronger suppression of repeated
words.
Use to prevent repetitive loops in long generations.
"@
    presence_penalty = @"
Penalize tokens that appeared at all, regardless of frequency.
-2.0 to 2.0 (default: 0).
Positive = any repeated token is discouraged; negative =
repetition encouraged.
Weaker and broader than frequency_penalty.
"@
    frequency_penalty = @"
Penalize tokens proportionally to how often they appeared.
0.0-100.0 (default: 0).
Higher = stronger penalty for frequent tokens; the stronger
deterrent compared to presence_penalty alone.
Use for chatty models that loop on common phrases.
"@
    seed = @"
RNG seed for reproducible sampling.
Integer, or -1 = random (default: -1).
Fixed seed = same output for the same prompt; -1 = different
output every run.
Does NOT guarantee identical results across different
hardware/backends.
"@

    # ---- Sampling - Advanced ----
    xtc_probability = @"
XTC (eXclude Top Choices): with probability P the top tokens are
removed from the pool to break repetitive output.
0.0-1.0 (default: 0 = off).
0.1-0.3 = mild effect; higher = more creative but less coherent.
Only useful when repeat_penalty alone doesn't stop looping.
"@
    xtc_threshold = @"
XTC: probability cutoff defining which tokens count as "top
choices".
0.0-1.0 (default: 0.10). 1.0 = off.
Tokens above this probability are eligible for XTC removal.
Used together with xtc_probability.
"@
    dry_multiplier = @"
DRY (Don't Repeat Yourself): penalize token sequences that match
previous output.
Multiplier (default: 0.0 = off).
Higher = stronger sequence-level suppression; more aggressive
than repeat_penalty (which works per token).
Use for models that repeat whole phrases.
"@
    dry_base = @"
DRY: base penalty value before the multiplier is applied.
Value (default: 1.75).
Higher = stronger base penalty for repeated sequences.
Used together with dry_multiplier.
"@
    dry_allowed_length = @"
DRY: sequences shorter than this are not penalized.
Integer (default: 2).
Larger = shorter sequences ignored, only longer repeats
penalized.
Part of the DRY family (see dry_multiplier).
"@
    dry_penalty_last_n = @"
DRY: how many recent tokens to check for sequence matches.
Token count, or 0 = disabled (default: 64).
Larger = remembers more of the recent output.
Part of the DRY family (see dry_multiplier).
"@
    dry_sequence_breaker = @"
DRY: characters that break a sequence (no penalty across them).
Custom character list (default: newline, ':', '"', '*').
Setting custom characters replaces the built-in defaults.
Part of the DRY family (see dry_multiplier).
"@
    adaptive_target = @"
Adaptive-P: dynamically adjusts sampling tightness to a target
probability based on model confidence.
Probability, negative = disabled (default: -1).
The sampler loosens or tightens so output stays near the target
confidence.
See github.com/ggml-org/llama.cpp/pull/17927 for details.
"@
    adaptive_decay = @"
Adaptive-P: adaptation decay rate.
0.0-0.99 (default: 0.90).
Lower = faster adaptation (more reactive); higher = slower,
smoother.
Used with adaptive_target.
"@
    dynatemp_range = @"
Dynamic temperature: temperature varies by +-range with entropy.
0.0-10.0 (default: 0 = off).
Higher = wider temperature swing as output uncertainty changes.
Use with dynatemp_exp to shape the curve.
"@
    dynatemp_exp = @"
Dynamic temperature: exponent shaping the temperature curve.
Value (default: 1.0).
Higher = steeper response to entropy changes.
Used with dynatemp_range.
"@
    mirostat = @"
Mirostat adaptive sampling: maintains consistent perplexity
across prompts.
0 = off, 1 = v1, 2 = v2 (default: 0).
v2 = the modern version (v1 is legacy). Overrides top_k/top_p/
typical_p when enabled.
"@
    mirostat_lr = @"
Mirostat: learning rate (eta) for entropy adaptation.
0.0-1.0 (default: 0.10).
Higher = faster adaptation to the target entropy.
Used with mirostat=2.
"@
    mirostat_ent = @"
Mirostat: target entropy (tau).
Value (default: 5.0).
Higher = more diverse output; lower = more consistent.
Used with mirostat=2.
"@
    samplers = @"
Sampler chain order (semicolon-separated sampler names).
List of sampler names (default: the full built-in chain).
Samplers run in this order; removing one from the list disables
it entirely.
"@
    sampler_seq = @"
Shorthand sampler sequence.
Single-letter sequence (default: edskypmxt).
Letters: e=penalties, d=dry, s=top_n_sigma, k=top_k, y=typ_p,
p=top_p, m=min_p, x=xtc, t=temp. Order = application order.
"@
    logit_bias = @"
Bias the likelihood of specific tokens by ID.
Format TOKEN_ID(+|-)BIAS, multiple allowed (default: none).
Positive bias = token more likely; negative = less likely.
Find token IDs with a tokenizer viewer.
"@
    grammar = @"
BNF grammar string constraining output to a structured format
(JSON, code, custom formats).
Grammar string (default: none).
Set = output is forced to match the grammar; empty = free-form
text.
Use json_schema for JSON output; see the grammars/ directory for
examples.
"@
    grammar_file = @"
BNF grammar from a file instead of inline.
Path to a grammar file (default: none).
Same effect as grammar but reads from a file - for large
grammars.
"@
    json_schema = @"
JSON Schema constraining output to valid JSON.
Schema string, '{}' = any JSON object (default: none).
Set = output guaranteed to match the schema; empty = free-form
text.
For schemas with `$refs, use grammar + json_schema_to_grammar.py.
"@
    json_schema_file = @"
JSON Schema from a file instead of inline.
Path to a JSON schema file (default: none).
Same effect as json_schema but reads from a file.
"@
    backend_sampling = @"
Run sampling on the GPU backend instead of the CPU.
on | off (default: off).
on = faster sampling when supported; off = CPU sampling.
Experimental - may not work with all samplers.
"@

    # ---- Server & Network ----
    host = @"
Address the HTTP server listens on.
IP address (default: 127.0.0.1).
127.0.0.1 = localhost only (safe); 0.0.0.0 = all interfaces
(exposes the server to your network - add api_key).
"@
    port = @"
TCP port for the HTTP server.
Port number (default: 9931).
Always param: only sent when set explicitly (empty = use the
server default). Change if the port is in use.
"@
    path = @"
Directory to serve static files from.
Directory path (default: none).
Set = serves that directory and enables the Web UI from it;
empty = uses the embedded default Web UI.
"@
    api_key = @"
API key for Bearer token authentication.
Key string, comma-separated for multiple keys (default: none).
Set = clients must send 'Authorization: Bearer <key>' with every
request; empty = the server accepts unauthenticated requests.
"@
    api_key_file = @"
API keys read from a file (one key per line).
Path to a key file (default: none).
Same effect as api_key but keeps keys out of the command line.
"@
    ssl_key_file = @"
PEM-encoded SSL private key for HTTPS.
Path to the key file (default: none).
Enables HTTPS when set together with ssl_cert_file.
"@
    ssl_cert_file = @"
PEM-encoded SSL certificate for HTTPS.
Path to the certificate file (default: none).
Enables HTTPS when set together with ssl_key_file.
"@
    timeout = @"
HTTP read/write timeout.
Seconds (default: 3600).
Higher = long generations are not cut off mid-stream; lower =
abandoned connections are reclaimed faster.
"@
    api_prefix = @"
URL prefix prepended to all API endpoints.
Path without trailing slash, e.g. '/v1' (default: none).
'/v1' = endpoints served under /v1/... (useful behind a reverse
proxy).
"@
    reuse_port = @"
Allow multiple sockets on the same port (SO_REUSEPORT).
on | off (default: off).
on = several server processes can share one port; off = one
process per port.
"@
    webui = @"
Enable the built-in Web UI.
on | off (default: on).
on = browser interface at http://host:port; off = API-only
headless server.
"@
    webui_config = @"
Default WebUI settings as a JSON string.
JSON string (default: none).
Overrides the WebUI built-in defaults for this server.
"@
    webui_mcp_proxy = @"
Enable the MCP CORS proxy in the WebUI.
on | off (default: off).
Experimental - do NOT expose to untrusted networks.
"@
    tools = @"
Built-in AI agent tools (read_file, write_file,
exec_shell_command, ...).
'all' = all tools (default: none = no tools).
Set = the model can call the listed tools on your machine;
empty = no tool calling.
Do NOT use in production.
"@
    embedding = @"
Enable the /v1/embeddings endpoint.
on | off (default: off).
on = the server can return vector embeddings; off = endpoint
unavailable.
Use only with dedicated embedding models.
"@
    reranking = @"
Enable the /v1/rerank endpoint for document reranking.
on | off (default: off).
on = the server can rerank document lists; off = endpoint
unavailable.
"@
    metrics = @"
Enable the Prometheus-compatible /metrics endpoint.
on | off (default: off).
on = scrape-able metrics for monitoring; off = endpoint
unavailable.
"@
    props = @"
Allow changing global properties via POST /props.
on | off (default: off).
on = clients can alter server properties at runtime; off =
read-only.
"@
    slots_endpoint = @"
Expose the /slots monitoring endpoint showing slot state.
on | off (default: on).
on = slot states visible via the API; off = hidden.
"@
    slot_save_path = @"
Directory to save slot KV caches for persistence across
restarts.
Directory path (default: none).
Set = slot states survive a server restart; empty = cleared on
exit.
"@
    media_path = @"
Directory for loading local media files.
Directory path (default: none).
Set = media accessible via file:// URLs with relative paths;
empty = local media unavailable.
"@
    embd_normalize = @"
Normalisation applied to /v1/embeddings output.
-1=none, 0=max abs int16, 1=L1, 2=L2 (default: 2), >2 = p-norm.
Controls the vector scale; some clients expect L2-normalized
embeddings.
"@
    sse_ping_interval = @"
Server-Sent Events ping interval.
Seconds, or -1 = disabled (default: 30).
Keeps long-lived connections alive through proxies.
"@
    webui_config_file = @"
Default WebUI settings from a JSON file.
Path to a JSON file (default: none).
Same format as the inline webui_config JSON; overrides UI
defaults.
"@
    cors_origins = @"
Allowed origins for CORS.
Comma-separated origins, '*' = any (default: *).
Special value 'localhost' reflects the Origin header only for
localhost.
"@
    cors_methods = @"
Allowed HTTP methods for CORS.
Comma-separated methods (default: GET, POST, DELETE, OPTIONS).
Requests with other methods are rejected by browsers.
"@
    cors_headers = @"
Allowed request headers for CORS.
Comma-separated headers, '*' = any (default: *).
Set = only the listed headers are allowed in cross-origin
requests; '*' = any header passes.
"@
    cors_credentials = @"
Allow credentials in CORS requests.
on | off (default: on).
With cors_origins * (default), the Origin header is echoed and
credentials are always allowed.
"@
    tools_runtime = @"
Runtime environment for built-in tools.
'none', 'docker:<image>', 'podman:<image>',
'docker-container:<id>', 'podman-container:<id>', 'ssh:<target>'
(default: none).
none = tools run in your host environment; docker/podman =
isolated container (reused for all invocations); ssh = remote
POSIX host (key-based auth). Experimental.
"@
    mcp_servers_config = @"
MCP server definitions from a JSON file (Cursor-compatible).
Path to a JSON file (default: none).
Enables MCP tool integration. For security, limits
cors_origins to localhost by default.
Do not enable in untrusted environments. Experimental.
"@
    mcp_servers_json = @"
MCP server definitions as inline JSON (Cursor-compatible).
JSON string (default: none).
Same as mcp_servers_config but inline. For security, limits
cors_origins to localhost by default.
Do not enable in untrusted environments. Experimental.
"@
    agent = @"
Enable the CORS proxy and ALL built-in tools at once.
on | off (default: off).
Shorthand for MCP + tools. For security, limits cors_origins to
localhost by default.
Do not enable in untrusted environments.
"@
    models_dir = @"
Router server mode: directory containing models to route
requests to.
Directory path (default: none = disabled).
Enables multi-model routing: requests are routed to models in
that directory.
"@
    models_preset = @"
Router server mode: path to an INI file with model presets.
Path to an INI file (default: none).
Presets define which models the router loads and how.
"@
    models_max = @"
Router server mode: maximum number of models loaded
simultaneously.
Count, or 0 = unlimited (default: 4).
Higher = more concurrent models, more VRAM.
"@
    models_autoload = @"
Router server mode: automatically load models at startup.
on | off (default: on).
on = models ready immediately; off = loaded on first request
(slower first response, lower startup cost).
"@

    # ---- Parallel & Concurrency ----
    parallel = @"
Number of server slots for concurrent requests.
Slot count, or -1 = auto (default: unset = auto, server
uses 4 slots). Set 1 for a single stream.
More slots = more concurrent users, but proportionally more
VRAM/RAM. Each slot runs an independent conversation.
"@
    cont_batching = @"
Continuous (dynamic) batching of concurrent requests.
on | off (default: on).
on = multiple requests processed in parallel (higher
throughput); off = requests handled one at a time, in order.
"@
    slot_prompt_similarity = @"
Similarity threshold for slot prompt caching.
0.0-1.0 (default: 0.10). 0 = disabled.
Higher = only very similar prompts reuse a slot (closer match
required); lower = more slots reused.
"@
    sleep_idle_seconds = @"
Seconds of idleness before the server enters sleep mode.
Seconds, or -1 = never sleep (default: -1).
Sleep = model unloaded from memory until the next request (frees
RAM while idle).
"@
    ctx_checkpoints = @"
Maximum context checkpoints per slot (enables context rollback).
Count (default: 32).
Checkpoints allow rolling back the conversation context; 0 = no
checkpoints.
See github.com/ggml-org/llama.cpp/pull/15293 for details.
"@
    checkpoint_min_step = @"
Minimum spacing between context checkpoints, in tokens.
Token count (default: 8192). 0 = no minimum.
Controls checkpoint granularity (successor of the removed
--checkpoint-every-n flag).
"@

    # ---- Chat Templates ----
    jinja = @"
Use the Jinja template engine for chat formatting.
on | off (default: on).
on = proper system/user/assistant role processing; off = legacy
formatting without role handling.
"@
    chat_template = @"
Chat template name (overrides the template in the model's GGUF
metadata).
Template name, 50+ built-in: llama3, chatml, gemma, deepseek3,
... (default: model metadata).
Different templates format the same messages differently - use
the one matching your model.
"@
    chat_template_file = @"
Chat template from a file instead of a built-in name.
Path to a Jinja template file (default: none).
Same effect as chat_template but file-based - for custom
templates.
"@
    chat_template_kwargs = @"
Extra JSON parameters for the template parser.
JSON string, e.g. '{"key1":"value1"}' (default: none).
Passed to the template as variables (model-specific behavior).
"@
    reasoning_format = @"
How to handle thought tags in reasoning models.
none, deepseek, deepseek-legacy, auto (default: auto).
deepseek = thinking extracted to reasoning_content;
deepseek-legacy = tags kept inline; none = unparsed; auto =
detected from template.
"@
    reasoning = @"
Enable/disable reasoning (thinking) in chat.
on | off | auto (default: auto, from the template).
on = thinking always enabled; off = never; auto = template
default.
"@
    reasoning_effort = @"
Reasoning effort level passed to the chat template.
'default', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max'
(default: default).
Higher = the model thinks harder (longer reasoning). Only
affects templates that support effort levels.
"@
    reasoning_preserve = @"
Preserve the reasoning trace in the full conversation history.
on | off (default: on).
on = thinking kept for all past messages (more context tokens);
off = only the last assistant message keeps it.
"@
    reasoning_budget = @"
Token budget for the thinking phase.
Token count: -1 = unlimited, 0 = no thinking, N > 0 = limit
(default: -1).
Higher = longer thinking; 0 = immediate answer.
"@
    reasoning_budget_message = @"
Message injected before the end-of-thinking tag when the budget
is exhausted.
Text string (default: none).
Lets you tell the model why thinking was cut short.
"@
    skip_chat_parsing = @"
Force the pure content parser, skipping Jinja parsing.
on | off (default: off).
on = everything (reasoning, tools) ends up in the content
field; off = structured parsing.
Use when a custom template breaks standard parsing.
"@
    prefill_assistant = @"
Prefill the assistant response if the last message is from the
assistant.
on | off (default: on).
on = continues a partial assistant message; off = treats it as a
complete message.
"@

    # ---- RoPE Scaling ----
    rope_scaling = @"
RoPE frequency scaling to extend context beyond the trained
length.
none, linear, yarn (default: linear).
none = no extension; linear = safe, may degrade at large
extensions; yarn = recommended for large context extensions.
"@
    rope_scale = @"
RoPE context scaling factor N.
Factor (default: 0 = none).
Expands the context by a factor of N: e.g. rope_scale=4 with a
4K training context = 16K effective context.
"@
    rope_freq_base = @"
RoPE base frequency for NTK-aware scaling.
Frequency (default: 0 = use the model default).
Higher values extend the context (common: 1000000 for
large-context models).
"@
    rope_freq_scale = @"
RoPE frequency scaling factor.
Factor (default: 0 = none).
Expands the context by 1/N - the inverse of rope_scale.
"@
    yarn_orig_ctx = @"
YaRN: original training context size.
Token count, or 0 = auto-detect from model metadata
(default: 0).
Set manually only if auto-detection fails.
"@
    yarn_ext_factor = @"
YaRN: extrapolation mix factor.
-1.0 = auto, 0.0 = full interpolation, >0 = mix
(default: -1.0).
Controls the blend between safe interpolation and aggressive
extrapolation.
"@
    yarn_attn_factor = @"
YaRN: attention magnitude scaling.
-1.0 = auto (default: -1.0).
Adjusts the sqrt(t) factor in attention scores.
"@
    yarn_beta_slow = @"
YaRN: high-dimension correction factor (alpha).
-1.0 = auto (default: -1.0).
Controls the high-frequency RoPE dimensions.
"@
    yarn_beta_fast = @"
YaRN: low-dimension correction factor (beta).
-1.0 = auto (default: -1.0).
Controls the low-frequency RoPE dimensions.
"@

    # ---- Speculative Decoding ----
    spec_draft_model = @"
Draft model path for speculative decoding
(draft-simple, draft-eagle3, draft-dflash, draft-dspark).
Path to a GGUF draft model (default: none).
NOT needed for draft-mtp: MTP heads are either built into the
main GGUF (e.g. Qwen3.8) or come with an MTP-converted GGUF
(e.g. Qwen3.6) - just set spec_type to draft-mtp.
"@
    spec_type = @"
Speculative decoding type.
draft-simple, draft-eagle3, draft-mtp, draft-dflash,
draft-dspark, ngram-cache, ngram-simple, ngram-map-k,
ngram-map-k4v, ngram-mod (default: none = off).
draft-* = a separate draft model proposes tokens; ngram-* = no
draft model, patterns from the prompt are reused. MTP works
when the GGUF has built-in MTP heads (e.g. Qwen3.8) - no
separate draft model needed.
"@
    spec_draft_n_max = @"
Maximum draft tokens per speculation round.
Token count (default: 3; unsent by default).
Higher = more tokens drafted per round (bigger potential
speedup).
For draft-mtp use 1-2: each MTP module drafts 1 token per step
(Qwen3.8 has 1 MTP layer -> use 1).
"@
    spec_draft_n_min = @"
Minimum draft tokens to accept per round.
Token count (default: 0).
Rounds drafting fewer tokens are skipped.
"@
    draft_p_split = @"
Speculative split probability.
0.0-1.0 (default: 0.10).
Controls the greedy-vs-sampling split in draft acceptance.
"@
    draft_p_min = @"
Minimum speculative probability (greedy acceptance threshold).
0.0-1.0 (default: 0.0).
Higher = only very confident drafts accepted (safer, less
speedup); lower = more accepted.
"@
    spec_draft_ngl = @"
Number of draft model layers on the GPU.
'auto' | 'all' | number (default: auto).
More layers = faster draft generation; lower if VRAM is tight.
"@
    spec_draft_device = @"
Device list for draft model offloading.
Comma-separated device list (default: none).
Separate from the main model's devices - e.g. keep the draft on
a different GPU.
"@
    cpu_moe_draft = @"
Keep the draft model's MoE weights on the CPU.
on | off (default: off).
on = saves GPU VRAM for the draft model; off = MoE weights on
GPU.
"@
    spec_ngram_mod_n_min = @"
ngram-mod: minimum n-gram length to use for drafting.
Token count (default: 48).
Lower = more (shorter) patterns eligible for drafting.
Part of the ngram-mod speculative type.
"@
    spec_ngram_mod_n_max = @"
ngram-mod: maximum n-gram length to use for drafting.
Token count (default: 64).
Higher = longer patterns considered.
Part of the ngram-mod speculative type.
"@
    spec_ngram_mod_n_match = @"
ngram-mod: n-gram lookup/match length.
Token count (default: 24).
How many tokens must match before a pattern is reused.
Part of the ngram-mod speculative type.
"@
    spec_draft_type_k = @"
KV cache data type for the K tensors of the draft/MTP model.
Same options as cache_type_k (default: f16).
Lower precision = less VRAM for the draft model's cache.
"@
    spec_draft_type_v = @"
KV cache data type for the V tensors of the draft/MTP model.
Same options as cache_type_v (default: f16).
Lower precision = less VRAM for the draft model's cache.
"@
    spec_draft_hf = @"
Download a separate draft model from Hugging Face.
Repo in format <user>/<model>[:quant] (default: none).
For draft-simple/draft-eagle3/dflash/dspark. Not used by MTP -
MTP heads come with the main GGUF.
"@
    spec_draft_threads = @"
CPU threads for draft model generation.
Thread count, or -1 = auto (default: -1).
Separate from the main model's threads.
"@
    spec_draft_threads_batch = @"
CPU threads for draft model batch/prompt processing.
Thread count, or -1 = same as spec_draft_threads
(default: -1).
"@
    spec_draft_cpu_mask = @"
Pin draft model generation threads to CPU cores (hex bitmask).
Hex mask (default: same as cpu_mask).
Separate from the main model's cpu_mask.
"@
    spec_draft_cpu_range = @"
Pin draft model generation threads to a CPU core range.
Range in format lo-hi (default: same as cpu_range).
Separate from the main model's cpu_range.
"@
    spec_draft_cpu_strict = @"
Enforce strict CPU placement for draft model generation
threads.
on | off (default: same as cpu_strict).
Separate from the main model's cpu_strict.
"@
    spec_draft_prio = @"
Thread priority for draft model generation.
0=normal, 1=medium, 2=high, 3=realtime (default: 0).
Separate from the main model's prio.
"@
    spec_draft_poll = @"
CPU polling level for draft model generation.
0-100 (default: same as poll).
Higher = less latency, more CPU consumption.
"@
    spec_draft_cpu_mask_batch = @"
Pin draft model batch threads to CPU cores (hex bitmask).
Hex mask (default: same as cpu_mask_batch).
Separate from the main model's cpu_mask_batch.
"@
    spec_draft_cpu_strict_batch = @"
Enforce strict CPU placement for draft model batch threads.
on | off (default: same as cpu_strict_batch).
Separate from the main model's cpu_strict_batch.
"@
    spec_draft_prio_batch = @"
Thread priority for draft model batch threads.
0=normal, 1=medium, 2=high, 3=realtime (default: 0).
Separate from the main model's prio_batch.
"@
    spec_draft_poll_batch = @"
CPU polling level for draft model batch threads.
0-100 (default: same as poll_batch).
Higher = less latency for batch processing, more CPU
consumption.
"@
    spec_draft_n_cpu_moe = @"
Keep the first N layers of the draft model's MoE weights on
CPU.
Layer count, or 0 = none (default: 0).
More layers on CPU = less VRAM for the draft model.
"@
    spec_draft_override_tensor = @"
Override the tensor buffer type for the draft model.
Format <pattern>=<type>, e.g. 'blk.*.ffn=CPU' (default: none).
Types: CPU, CUDA0, CUDA1, ... - places matching tensors on the
chosen device.
"@
    spec_draft_backend_sampling = @"
Run draft model sampling on the GPU backend.
on | off (default: on).
on = faster draft sampling; off = CPU sampling.
"@
    spec_default = @"
Enable the built-in default speculative decoding config
(ngram-mod).
on | off (default: off).
on = ngram-mod with sensible built-in values; off = manual
setup.
"@
    spec_ngram_simple_size_n = @"
ngram-simple: length N of the lookup n-gram.
Token count (default: 12).
How many tokens of recent context are looked up for a pattern.
Part of the ngram-simple speculative type.
"@
    spec_ngram_simple_size_m = @"
ngram-simple: length M of the drafted m-gram.
Token count (default: 48).
How many tokens are drafted from a matching pattern.
Part of the ngram-simple speculative type.
"@
    spec_ngram_simple_min_hits = @"
ngram-simple: minimum hits before a pattern is drafted.
Count (default: 1).
Higher = only well-proven patterns are used.
Part of the ngram-simple speculative type.
"@
    spec_ngram_map_k_size_n = @"
ngram-map-k: length N of the lookup n-gram.
Token count (default: 12).
How many tokens of recent context are looked up for a pattern.
Part of the ngram-map-k speculative type.
"@
    spec_ngram_map_k_size_m = @"
ngram-map-k: length M of the drafted m-gram.
Token count (default: 48).
How many tokens are drafted from a matching pattern.
Part of the ngram-map-k speculative type.
"@
    spec_ngram_map_k_min_hits = @"
ngram-map-k: minimum hits before a pattern is drafted.
Count (default: 1).
Higher = only well-proven patterns are used.
Part of the ngram-map-k speculative type.
"@
    spec_ngram_map_k4v_size_n = @"
ngram-map-k4v: length N of the lookup n-gram.
Token count (default: 12).
How many tokens of recent context are looked up for a pattern.
Part of the ngram-map-k4v speculative type.
"@
    spec_ngram_map_k4v_size_m = @"
ngram-map-k4v: length M of the drafted m-gram.
Token count (default: 48).
How many tokens are drafted from a matching pattern.
Part of the ngram-map-k4v speculative type.
"@
    spec_ngram_map_k4v_min_hits = @"
ngram-map-k4v: minimum hits before a pattern is drafted.
Count (default: 1).
Higher = only well-proven patterns are used.
Part of the ngram-map-k4v speculative type.
"@

    # ---- LoRA & Control Vectors ----
    lora = @"
LoRA adapter(s) applied at runtime on top of the base model.
Each adapter has its own scale factor (default 1.0); scale 1.0
adapters emit via --lora, others via --lora-scaled.
Fine-tuned weight modifications without retraining the base
model; multiple adapters can be stacked.
"@
    lora_init_without_apply = @"
Load LoRA adapters without applying them immediately.
on | off (default: off).
on = adapters loaded, applied later via POST /lora-adapters
API; off = applied at load.
"@
    control_vector = @"
Control vector(s) for steering model behavior.
Comma-separated vector paths (default: none).
Applies a learned vector across the layer range to nudge output
direction (style, tone).
"@
    control_vector_scaled = @"
Control vectors with scale factors.
Format FNAME:SCALE,... (default: none).
Same as control_vector with per-vector weights.
"@
    control_vector_layer_range = @"
Layer range affected by control vectors.
START END (inclusive) (default: all layers).
Limits which layers the vectors influence.
"@

    # ---- Multimodal ----
    mmproj_auto = @"
Auto-detect and use a multimodal projector when available.
on | off (default: on).
on = image/audio input works automatically if an mmproj
exists; off = force text-only mode even if one exists.
"@
    mmproj_offload = @"
GPU offload for the multimodal projector.
on | off (default: on).
on = projector runs on GPU (faster image processing); off =
CPU.
"@
    image_min_tokens = @"
Minimum image tokens for dynamic-resolution vision models.
Token count, or 0 = model default (default: 0).
Higher = even small images get more tokens (more detail).
"@
    image_max_tokens = @"
Maximum image tokens for dynamic-resolution vision models.
Token count, or 0 = model default (default: 0).
Higher = more image detail but more VRAM; lower = VRAM cap.
"@
    mmproj_device = @"
Device for the multimodal projector.
'none' | device ID from --list-devices (default: auto).
'none' = no offload (CPU); a device ID pins the projector to
that GPU. 'auto' (the default) sends nothing - the projector
follows --device.
"@
    mtmd_batch_max_tokens = @"
Maximum image tokens processed per batch when encoding images.
Token count (default: 1024).
Lower = reduced peak VRAM for large images; higher = faster
encoding.
"@

    video_ffmpeg_dir = @"
Directory containing ffmpeg and ffprobe executables.
Directory path (default: search PATH).
Required to decode WebP images and videos: the built-in
decoder handles PNG/JPEG only. Point this at e.g. the
ffmpeg bin folder when ffprobe is not on PATH.
"@

    # ---- Logging & Debug ----
    log_disable = @"
Disable all logging output entirely.
on | off (default: off).
on = the server prints nothing; off = normal logging.
"@
    log_file = @"
Write logs to a file instead of stderr.
Path to the log file (default: none).
Useful for keeping a persistent record of server activity.
"@
    log_prompts_dir = @"
Directory to log prompts to (auto-created if missing).
Directory path (default: none).
Debugging feature only - writes each prompt for inspection.
"@
    log_colors = @"
Colored log output.
on, off, auto (default: auto).
auto = colors only when output is a terminal.
"@
    verbosity = @"
Log verbosity level.
0=generic, 1=error, 2=warning, 3=info, 4=trace, 5=debug
(default: 3).
Higher = more detail; 5 = everything (very verbose).
"@
    verbose = @"
Set log verbosity to the maximum level.
on | off (default: off).
Quick alternative to raising verbosity to the maximum.
"@
    log_prefix = @"
Enable log message source prefixes.
on | off (default: on).
on = each message shows which component generated it; off =
plain lines.
"@
    log_timestamps = @"
Enable timestamps in log messages.
on | off (default: on).
Useful for correlating log lines with external events.
"@
    offline = @"
Offline mode: use only cached files, never access the network.
on | off (default: off).
For air-gapped setups; downloads fail instead of going out.
"@

    # ---- MoE & Misc ----
    n_cpu_moe = @"
Keep the first N MoE layers on the CPU.
Layer count, or 0 = none (default: 0).
More layers on CPU = less VRAM but slower MoE inference.
Granular VRAM-vs-speed tradeoff for MoE models.
"@
    override_tensor = @"
Override the buffer type for specific tensors.
Format <pattern>=<type>, e.g. 'blk.0.ffn=CPU' (default: none).
Types: CPU, CUDA0, CUDA1, ... - places matching tensors on the
chosen device (advanced memory layout control).
"@
    override_kv = @"
Override model metadata values.
Format KEY=TYPE:VALUE,
e.g. 'tokenizer.ggml.add_bos_token=bool:false' (default: none).
Changes GGUF metadata at runtime (types: int, float, bool,
str).
"@
    numa = @"
NUMA optimization for multi-socket systems.
distribute, isolate, numactl (default: none).
Distributes threads per NUMA node for better multi-socket
performance. For multi-socket server systems - leave the
default on typical personal PCs.
"@
    pooling = @"
Embedding pooling method.
none, mean, cls, last, rank (default: model default).
Controls how token embeddings are combined into one vector for
/v1/embeddings.
"@
    lookup_cache_static = @"
Static lookup cache path for lookup decoding.
Path to a lookup cache file (default: none).
Lookup decoding = dictionary-based phrase prediction for
speedup. Not updated during generation.
Leave empty unless you use lookup decoding.
"@
    lookup_cache_dynamic = @"
Dynamic lookup cache path for lookup decoding.
Path to a lookup cache file (default: none).
Updated during generation with new phrases.
Leave empty unless you use lookup decoding.
"@
    reverse_prompt = @"
Halt generation when the PROMPT string appears in the output.
Prompt string (default: none).
For multi-turn interactive mode: generation stops at the marker
so the next user turn can start.
"@
    # ---- v1.2 additions ----
    spec_draft_n_ubatch = @"
Physical maximum batch size of the draft context.
Integer (default: 0 = same as ubatch_size).
Use a smaller value to spare VRAM for the draft model.
"@
    spec_synth_len = @"
Target mean synthetic acceptance length, including the target token.
Integer (default: 0).
Benchmarking only: used to synthesize acceptance statistics.
"@
    spec_synth_rates = @"
Comma-separated unconditional per-position synthetic acceptance probabilities.
String (default: none).
Benchmarking only: e.g. 0.9,0.8,0.7.
"@
    spec_draft_sampling = @"
How the draft is sampled: greedy takes its argmax, probabilistic
samples it and the target verifies by rejection sampling.
One of: greedy, probabilistic (default: greedy).
"@
    cpu_moe = @"
Keep all Mixture of Experts (MoE) expert weights in the CPU.
On = all experts stay on CPU (default: off).
Only meaningful for MoE models.
"@
    moe_cache_mib = @"
GPU cache size in MiB for MoE experts kept in the CPU.
Integer in MiB (default: 0 = disabled).
With multiple GPUs the cache is split like the layers.
"@
    moe_cache_cpu_share = @"
Share of MoE cache misses that the CPU computes from host experts
instead of uploading them to the GPU once the cache is full.
Float from 0 to 1 (default: 0.0).
"@
    moe_cache_fit = @"
Pick the MoE cache arguments that are not given from the free memory
and the CPUs: experts kept in CPU, --moe-cache-mib, --load-mode,
--threads, --threads-batch, --ubatch-size and --batch-size.
On = auto-fit (default: off).
"@
    n_cpu_ffn = @"
Keep the dense FFN weights of the first N layers in the CPU.
Integer (default: 0).
For dense models; for MoE expert weights use --n-cpu-moe.
"@
    lazy_mode = @"
On-demand reading of certain tensors (e.g. per-layer embeddings).
One of: auto, on, off (default: auto).
on = read rows from disk on demand (requires mmap);
auto = on, but only for tensors larger than 4 GiB;
off = always keep them resident.
"@
    list_devices = @"
Print the list of available devices and exit.
On = list devices and stop (default: off).
Diagnostic only; the server does not start.
"@
    check_tensors = @"
Check model tensor data for invalid values.
On = verify tensors at load (default: off).
Useful when a GGUF looks corrupt.
"@
    shard = @"
Extra GGUF shards for the model, comma separated.
String of paths (default: none).
May be given more than once; paths may live on different drives.
--ple is an alias for --shard.
"@
    embd_gemma_default = @"
Preset: load the Gemma embeddings model with default settings.
One-shot model shortcut (default: off).
"@
    fim_qwen_1_5b_default = @"
Preset: Qwen FIM 1.5B with default settings.
One-shot model shortcut (default: off).
"@
    fim_qwen_3b_default = @"
Preset: Qwen FIM 3B with default settings.
One-shot model shortcut (default: off).
"@
    fim_qwen_7b_default = @"
Preset: Qwen FIM 7B with default settings.
One-shot model shortcut (default: off).
"@
    fim_qwen_7b_spec = @"
Preset: Qwen FIM 7B with speculative decoding defaults.
One-shot model shortcut (default: off).
"@
    fim_qwen_14b_spec = @"
Preset: Qwen FIM 14B with speculative decoding defaults.
One-shot model shortcut (default: off).
"@
    fim_qwen_30b_default = @"
Preset: Qwen FIM 30B with default settings.
One-shot model shortcut (default: off).
"@
    gpt_oss_20b_default = @"
Preset: gpt-oss 20B with default settings.
One-shot model shortcut (default: off).
"@
    gpt_oss_120b_default = @"
Preset: gpt-oss 120B with default settings.
One-shot model shortcut (default: off).
"@
    vision_gemma_4b_default = @"
Preset: Gemma vision 4B with default settings.
One-shot model shortcut (default: off).
"@
    vision_gemma_12b_default = @"
Preset: Gemma vision 12B with default settings.
One-shot model shortcut (default: off).
"@
    log_jsonl = @"
Log as JSONL (one JSON object per line) to stdout.
On = JSONL logging (default: off).
Also disables colored logging.
"@
    cache_disk = @"
Experimental: directory of the disk prompt cache.
Path (default: disabled).
Prompts dropped from the RAM cache are saved there and loaded back
when needed, also after a restart. Requires cache-ram.
"@
    cache_disk_max_size = @"
Maximum size of the disk prompt cache directory in MiB.
Integer in MiB (default: -1 = no limit).
The oldest files are removed first when over the limit.
"@
    cache_disk_min_tokens = @"
Minimum number of tokens for a prompt to be saved to the disk
prompt cache (and to gain when one is loaded).
Integer (default: 1024).
Fewer tokens are faster to process again than to load.
"@
    kv_unified_preempt = @"
When the unified KV cache is full, pause the newest request and
recompute it later instead of failing.
On = preempt (default: on).
Requires --kv-unified.
"@
    video_fps = @"
Target video frame rate.
Float (default: 4.0).
"@
    video_timestamp_interval = @"
Interval in milliseconds between text timestamps.
Integer in ms (default: 5000).
"@
    tts_lang = @"
Language (ISO 639-1) for audio generation.
String (default: none).
See docs/multimodal/tts.md for per-model usage notes.
"@
    tts_voice = @"
Voice for audio generation (model-dependent).
String (default: none).
See docs/multimodal/tts.md for per-model usage notes.
"@
    connect = @"
Experimental: open a peer-to-peer tunnel for the server using
llama-connect.
On = enable tunnel (default: off).
"@
    connect_code = @"
Manually specify a 40-character code for --connect.
String (default: generate a new one for each run).
"@
    models_memory_margin = @"
For router server: MiB of device memory to keep free per device.
Integer in MiB (default: 0 = disabled).
Unload LRU models until a new one fits.
"@
    service_sock = @"
For router server: UNIX socket (ending in .sock) of the service API.
Path (default: disabled).
Used by 'llama service'.
"@
    ui_mcp_proxy_allow_private_urls = @"
Allow the MCP CORS proxy to reach local or private addresses
(e.g. MCP servers on localhost or LAN).
On = allow private URLs (default: off).
Anyone who can reach the proxy can then reach your local network.
Only has effect with --ui-mcp-proxy.
"@
    allow_unauthenticated_tools = @"
Allow server tools, MCP servers or MCP proxy on a non-loopback
address without an API key.
On = allow (default: off).
Only for trusted networks.
"@
    media_allow_private_urls = @"
Allow http(s) media URLs (e.g. image_url) that point to local or
private addresses.
On = allow (default: off).
"@
    chat_input_special = @"
Experimental: whether to parse special tokens from user input
messages in chat completions.
On = parse special tokens (default: on).
Does not affect the raw /completions endpoint.
"@
}
