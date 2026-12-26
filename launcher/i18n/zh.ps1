# i18n\zh.ps1 - Chinese detailed parameter descriptions
# Loaded by launcher.ps1 (dot-sourced). If this file is missing or corrupt,
# the built-in short descriptions are used instead.

$script:DescDetailZh = @{
    # ---- Model Loading ----
    model = @"
要加载的模型文件。必须是 .gguf 格式的量化模型文件。
.gguf 文件路径（默认：无）。
唯一必须设置的参数——没有模型服务器无法启动。
用 [1]（模型）或模型目录浏览器选择。
"@
    mmproj = @"
视觉/音频模型（图像、语音输入）的多模态投影器。
.gguf 投影器文件路径（默认：无）。
设置 = 模型接受图像/语音输入；留空 = 纯文本推理。
视觉/音频模型必须设置；纯文本模型保持为空。
"@
    alias = @"
模型在 REST API 中使用的名称。
逗号分隔的别名列表（默认：无——使用文件名）。
别名出现在模型列表和 API 响应中，客户端可以用友好名称
代替文件名来指定模型。
"@
    hf_repo = @"
启动时从 Hugging Face 下载模型。
仓库格式 <用户>/<模型>[:量化]（默认：无）。
设置 = 从 Hugging Face 下载模型（及匹配的 mmproj）并缓存到
本地。:quant 后缀选择 GGUF 变体，例如
ggml-org/gemma-3-1b-it-GGUF:Q4_K_M。
需要联网；离线模式则强制使用缓存文件。
"@
    hf_file = @"
覆盖从 Hugging Face 仓库取哪个 GGUF 文件。
仓库内的文件路径（默认：无）。
设置 = 当仓库含多个量化变体时使用指定的文件；
覆盖 hf_repo 的 :quant 后缀。
"@
    hf_token = @"
Hugging Face 访问令牌，用于私有/受门禁的模型仓库。
令牌字符串（默认：HF_TOKEN 环境变量的值）。
设置 = 可下载私有/受门禁仓库；留空 = 仅公开仓库。
也可以改用 HF_TOKEN 环境变量设置。
"@
    model_url = @"
直接从 URL 下载模型文件。
完整的 http(s):// URL 指向 .gguf 文件（默认：无）。
设置 = 从该 URL 下载模型并缓存到本地（支持断点续传）。
用于自托管或非 HuggingFace 的模型来源。
"@
    docker_repo = @"
从 Docker Hub 下载模型。
仓库格式 [repo/]<模型>[:量化]（默认：无）。
设置 = 从 Docker Hub 拉取模型，作为 Hugging Face 的
替代；repo 默认为 'ai/'，例如 gemma3 = ai/gemma3。
"@
    tags = @"
描述模型的信息性标签。
逗号分隔的标签列表（默认：无）。
标签供前端分类或筛选模型；不用于路由，
不影响推理。
"@
    mmproj_url = @"
从 URL 下载多模态投影器文件。
完整的 http(s):// URL 指向投影器文件（默认：无）。
设置 = 从该 URL 下载投影器并缓存到本地。
是指定本地 mmproj 路径的替代方式。
"@

    # ---- Context & Generation ----
    ctx_size = @"
提示上下文大小（token 数，模型输入 + 对话记忆）。
token 数，或 0 = 使用模型训练时的上下文（默认：0）。
越大 = 对话越长，越占 VRAM/RAM。常用值：
4096-32768；131072+ 需要大量显存。
超过模型训练长度可能需要 RoPE 缩放
（见 rope_scaling）。
"@
    batch_size = @"
提示处理的逻辑最大批次大小。
token 数（默认：2048）。
越大 = 提示处理吞吐越高，但占更多内存。
与 ubatch_size 共同控制 token 分组；
典型范围 512-20000，取决于显存。
"@
    ubatch_size = @"
物理最大微批次大小——实际的处理单元。
token 数（默认：512），必须 <= batch_size。
越小 = 提示处理时内存峰值越低。
默认 512 对多数配置安全。
"@
    flash_attn = @"
Flash Attention（快速注意力）：降低显存占用并加速
注意力计算。
'on' | 'off' | 'auto'（默认：auto）。
on = 启用；off = 传统注意力；auto = 后端支持时启用。
仅在遇到问题时关闭。
"@
    n_predict = @"
每次响应最多生成的 token 数。
token 数，或 -1 = 不限（默认：-1）。
不限 = 生成到 EOS token 或上下文上限为止。
设正值 = 硬性上限；用作防止失控生成的保险。
"@
    keep = @"
上下文滑动时保留的初始提示 token 数。
token 数，或 -1 = 保留全部（默认：0）。
长对话的上下文滑动中，保留提示开头（如系统提示）。
仅在 context_shift 启用时相关。
"@
    swa_full = @"
使用全尺寸滑动窗口注意力缓存，而不是滚动缓冲区。
on | off（默认：off）。
on = 完整 SWA 缓存，对某些模型可提升质量但占更多
内存；off = 滚动缓冲区，占内存少。
"@
    perf = @"
启用 libllama 内部性能计时测量。
on | off（默认：on）。
on = 打印计时数据，便于排查性能问题；off = 不测量。
有轻微开销；默认开启对大多数使用无妨。
"@
    escape = @"
处理模型输出中的转义序列（\n、\r、\t、\'）。
on | off（默认：on）。
on = 转义序列转换为实际字符；off = 原始 token 输出
原样通过。
"@
    warmup = @"
接受请求前先用空提示跑一次预热。
on | off（默认：on）。
on = 预分配显存并初始化 CUDA kernel，首个请求更快；
off = 启动更快，首个请求承担预热开销。
"@
    spm_infill = @"
代码补全用 SPM 模式（Suffix/Prefix/Middle），替代默认的
PSM 模式。
on | off（默认：off）。
on = Suffix/Prefix/Middle 顺序；off = Prefix/Suffix/Middle
顺序。
仅对 FIM（中间填充）代码补全相关；某些代码模型
（如 Qwen Coder）需要 SPM。
"@
    special = @"
在生成文本中保留特殊 token（如 <|eot_id|>）。
on | off（默认：off）。
on = 特殊 token 出现在输出中；off = 被过滤掉，
普通对话需要 off。
仅调试分词器行为时用 on。
"@
    ignore_eos = @"
忽略 End-of-Sequence token，继续生成。
on | off（默认：off）。
on = 生成不停在 EOS，直到上下文上限；
off = 模型在自然结尾处停止。
谨慎使用——输出可能退化；用于测试。
"@

    # ---- GPU & Multi-GPU ----
    ngl = @"
卸载到 GPU 显存的模型层数。
'auto' | 'all' | N（任意整数，默认：auto）。
GPU 层数越多 = 推理越快。'all' = 全部上 GPU；
显存不足时调低；0 = 纯 CPU 推理。
最重要的性能参数。
"@
    split_mode = @"
模型在多 GPU 间的拆分方式。
none, layer, row, tensor（默认：layer）。
layer = 按层流水线；row = 权重张量按行拆分并行处理；
tensor = 实验性张量级并行；none = 仅单 GPU。
"@
    main_gpu = @"
模型执行的主 GPU 索引（0 起始）。
GPU 编号（默认：0）。
split_mode=none 时这是唯一使用的 GPU；
split_mode=row 时中间结果和 KV 缓存留在该 GPU。
"@
    tensor_split = @"
每个 GPU 卸载的模型比例。
逗号分隔的比例，例如 '3,1'（默认：无）。
'3,1' = 75% 模型在 GPU0，25% 在 GPU1。
必须与可用 GPU 数量匹配。
"@
    fit = @"
自动调整未设置的参数以适配设备可用内存。
'on' | 'off'（默认：on）。
on = 自动降低 ctx_size 等参数以适配显存；
off = 不自动调整，每个参数完全由你控制。
"@
    fit_target = @"
fit 自动调整的每设备目标内存余量。
大小（MiB）（默认：1024）。
fit 算法为每个设备保留这么多显存；其他进程需要
GPU 内存时调大。
"@
    fit_ctx = @"
fit 自动调整允许设置的上下文最小值。
token 数（默认：4096）。
防止 fit 把上下文降到该值以下。
应用需要最小上下文窗口时调大。
"@
    device = @"
用于卸载的设备 ID。
逗号分隔的设备列表（默认：未设置 = 使用全部检测
到的设备）。
用主菜单 [U]（检测设备）查看可用索引；
'none' = 不卸载（纯 CPU）。
"@
    rpc = @"
分布式推理的 RPC 服务器地址。
逗号分隔的 host:port 列表（默认：无）。
设置 = 模型分片通过 RPC 跨多台机器运行；留空 =
仅单机。每个远程节点运行一个 rpc-server 实例。
"@
    op_offload = @"
把主机张量操作卸载到 GPU。
on | off（默认：on）。
on = 更多操作在 GPU 上运行（更快）；off = 留在 CPU，
遇到 CUDA 错误时使用。
仅在 GPU 卸载时相关。
"@

    # ---- CPU & Threads ----
    threads = @"
token 生成的 CPU 线程数。
线程数，或 -1 = 自动检测（默认：-1）。
线程越多 = CPU 推理越快，直到物理核心数。
GPU 卸载时主要影响 CPU 侧操作。
"@
    threads_batch = @"
批次/提示处理的 CPU 线程数。
线程数（默认：-1 = 同 threads）。
提示处理比生成更易于并行；多核系统可设为高于
threads 以加快提示摄入。
"@
    cpu_mask = @"
把线程绑定到指定 CPU 核心（十六进制位掩码）。
十六进制掩码，例如 'FF' = 核心 0-7（默认：无）。
设置 = 线程只在掩码核心上运行（可复现、
NUMA 感知绑定）；留空 = 操作系统自由调度。
cpu_range 是更简单的替代形式。
"@
    cpu_range = @"
把线程绑定到 CPU 核心范围。
格式 lo-hi 的范围，例如 '0-7'（默认：无）。
设置 = 线程只在核心 lo..hi 上运行；留空 = 自由
调度。
十六进制 cpu_mask 的简单替代。
"@
    cpu_strict = @"
强制执行按亲和掩码/范围的严格 CPU 放置。
on | off（默认：off）。
on = 线程永不跨越允许的核心迁移（可复现的
基准测试）；off = 系统可在范围内迁移线程。
"@
    prio = @"
生成线程的优先级。
-1=低, 0=正常, 1=中, 2=高, 3=实时（默认：0）。
优先级越高 = 延迟越低，但可能饿死其他进程。
实时 (3) 通常需要管理员权限。
"@
    poll = @"
CPU 轮询级别——忙等待的权衡。
0-100（默认：50）。
越高 = 延迟越低、CPU 消耗越大；0 = 完全不轮询。
"@
    cpu_mask_batch = @"
把批次/提示线程绑定到指定 CPU 核心（十六进制位掩码）。
十六进制掩码（默认：同 cpu_mask）。
批次线程独立于生成线程使用掩码核心。
"@
    cpu_range_batch = @"
把批次/提示线程绑定到 CPU 核心范围。
格式 lo-hi 的范围（默认：同 cpu_range）。
批次线程独立于生成线程使用该范围。
"@
    cpu_strict_batch = @"
对批次线程强制执行严格 CPU 放置。
on | off（默认：off，同 cpu_strict）。
on = 批次线程永不跨越允许的核心迁移。
"@
    prio_batch = @"
批次/提示线程的优先级。
0=正常, 1=中, 2=高, 3=实时（默认：0）。
越高 = 批次工作抢占其他进程。
"@
    poll_batch = @"
批次/提示线程的 CPU 轮询级别。
0-100（默认：同 poll）。
越高 = 批次处理延迟越低、CPU 消耗越大。
"@
    threads_http = @"
HTTP 请求处理的线程数。
线程数，或 -1 = 自动（默认：-1）。
并发 API 客户端多时调大；与推理线程独立。
"@

    # ---- KV Cache & Memory ----
    cache_type_k = @"
KV 缓存中 K 缓存（键张量）的数据类型。
f32, f16, bf16, f8_e4m3, q8_0, q4_0, q4_1, iq4_nl, q5_0, q5_1
（默认：f16）。
q8_0 = 常用质量/体积折中；q4_0 = 最省显存但质量
损失更大；f16/f32 = 最高质量。
注意：这是量化 KV 缓存，不是模型权重。
"@
    cache_type_v = @"
KV 缓存中 V 缓存（值张量）的数据类型。
选项同 cache_type_k（默认：f16）。
V 缓存对量化比 K 缓存更敏感——
要最佳质量保持 f16。
"@
    cache_type_k_swa = @"
仅对滑动窗口注意力（SWA）层生效的 K 缓存数据类型。
选项同 cache_type_k（默认：未设置时继承 -ctk）。
用于只量化全局层、把 SWA 层保持在 f16——
例如 -ctk q4_1 时把此项设为 f16。留空则不下发，
服务器继承 -ctk。
"@
    cache_type_v_swa = @"
仅对滑动窗口注意力（SWA）层生效的 V 缓存数据类型。
选项同 cache_type_v（默认：未设置时继承 -ctv）。
用于只量化全局层、把 SWA 层保持在 f16——
例如 -ctv q4_1 时把此项设为 f16。留空则不下发，
服务器继承 -ctv。
"@
    cache_ram = @"
所有服务器槽位的 KV 缓存总大小上限。
大小（MiB），或 -1 = 不限，0 = 禁用缓存（默认：8192）。
越大 = 可同时缓存的提示越多；越小 = 占 RAM 越少。
"@
    kv_offload = @"
把 KV 缓存卸载到 GPU 显存。
on | off（默认：on）。
on = 生成更快、占显存；off = KV 留在 CPU，省显存、
更慢但可用更大上下文。
"@
    kv_unified = @"
所有服务器槽位共享的统一 KV 缓冲区。
on | off（默认：off）。
on = 一个共享 KV 缓冲区，总内存更少，槽位共享
容量；off = 每个槽位有自己的缓冲区。
与 cache_idle_slots 配合：只有开启统一 KV 时
才会清理空闲槽位。
"@
    kv_unified_per_slot = @"
开启 --kv-unified 时，每个槽位的上下文上限。
共享 KV 池里，每个槽最多用 N 个 token，不管池里
还有多少空余。池子本身仍由 -c 定容（没设 -c 时按
n_parallel × N 定容）。
0 = 未设置（默认），不设上限。
"@
    cache_idle_slots = @"
保存并清除空闲槽位以释放内存。
on | off（默认：on）。
on = 空闲槽位状态存到磁盘并释放 RAM，返回时
重新加载；off = 槽位状态留在 RAM 中即时复用。
需要 cache_ram；只有开启统一 KV 时才会清理
空闲槽位。
"@
    context_shift = @"
滑动上下文窗口，实现准无限长的对话。
on | off（默认：off）。
on = 上下文满时旧 token 滑出（配合 keep）
而不是停止；off = 生成到上下文上限停止。
"@
    cache_reuse = @"
通过 KV 移位复用 KV 缓存的最小块大小。
大小（token），或 0 = 禁用（默认：0）。
越大 = 复用机会越多（重复前缀更快）。
需要 cache_prompt 启用。
"@
    cache_prompt = @"
服务器端提示缓存，加快重复提示。
on | off（默认：on）。
on = 已处理提示的 KV 状态被保存，匹配提示时
即时复用；off = 每个提示完整重新处理。
"@
    load_mode = @"
模型加载模式。
auto, none, mmap, mlock, mmap+mlock, dio（默认：auto）。
auto = 除非设备不支持否则 mmap；mmap = 内存映射；
mlock = 完整保留在 RAM（不换页）；dio = Direct I/O。
取代单独的 mmap / mlock / direct_io 参数。
"@
    repack = @"
加载时为更好的内存布局重排权重。
on | off（默认：on）。
on = 优化布局（访问更快）；off = 原始布局，
重排导致非常规模型格式问题时用。
"@
    no_host = @"
绕过主机 CPU 缓冲区，使用额外 GPU 缓冲区。
on | off（默认：off）。
on = 可在 GPU 上放更大模型；实验性，可能
不稳定。
"@

    # ---- Sampling - Core ----
    temp = @"
采样温度：控制输出随机性。
0.0-10.0（默认：0.8）。
低 (0.1-0.5) = 确定性强，适合事实问答；
高 (1.0-2.0) = 更有创意；0 = 贪婪（永远选最可能
的 token）。
配合 top_k/top_p/min_p 精细控制。
"@
    top_k = @"
只从 K 个最可能的 token 中采样。
整数，或 0 = 禁用（默认：40）。
越小 = 输出越聚焦；越大 = 越多样。
与 top_p/min_p/typical_p 共同作用。
"@
    top_p = @"
核采样：累计概率达到 P 为止考虑 token。
0.0-1.0（默认：0.95）。1.0 = 禁用。
越小 = 越收紧、越一致；越大 = 越多样。
流行搭配：0.7-0.9 配 temp 0.7-0.8。
"@
    min_p = @"
移除概率低于最高 token 概率 P 倍的 token。
0.0-1.0（默认：0.05）。0.0 = 禁用。
移除明显错误的 token；越大 = 过滤越激进。
与 temp=1.0 搭配效果好。
"@
    top_n_sigma = @"
只保留均值 logit N 个标准差以内的 token。
数值，或 -1 = 禁用（默认：-1）。
N 小 = 分布收紧；N 大 = 宽松。
top_k/top_p 的自适应替代。
"@
    typical_p = @"
局部典型采样：优先选"典型"信息量的 token。
0.0-1.0（默认：1.0 = 禁用）。
越小 = 越典型、越少意外的输出；~0.2 是常用
起点。
作为 top_p 的替代，做更平滑的 token 过滤。
"@
    repeat_last_n = @"
重复惩罚考虑的最近 token 数。
token 数，或 0 = 禁用（默认：64）。
越大 = 惩罚记住越多的近期文本。
负值会被二进制拒绝。
"@
    repeat_penalty = @"
惩罚最近出现过的 token。
倍率，1.0 = 禁用（默认：1.0）。范围：1.0-100.0。
1.05-1.15 = 常用；越大 = 对重复词的抑制越强。
用于防止长生成中的重复循环。
"@
    presence_penalty = @"
惩罚出现过的 token，与频率无关。
-2.0 到 2.0（默认：0）。
正值 = 任何重复 token 被抑制；负值 = 鼓励
重复。
比 frequency_penalty 更弱、更宽泛。
"@
    frequency_penalty = @"
按出现频率成比例惩罚 token。
0.0-100.0（默认：0）。
越大 = 对高频 token 惩罚越强；比单用
presence_penalty 抑制力更强。
用于对常用短语循环的啰嗦模型。
"@
    seed = @"
可复现采样的 RNG 种子。
整数，或 -1 = 随机（默认：-1）。
固定种子 = 同一提示输出相同；-1 = 每次输出
不同。
不保证不同硬件/后端上结果完全一致。
"@

    # ---- Sampling - Advanced ----
    xtc_probability = @"
XTC（排除最优项）：以概率 P 从候选池移除 top
token，打断重复输出。
0.0-1.0（默认：0 = 关）。
0.1-0.3 = 温和效果；越高 = 越有创意但越不
连贯。
仅在 repeat_penalty 压不住重复循环时有用。
"@
    xtc_threshold = @"
XTC：定义哪些 token 算"最优选择"的概率截断。
0.0-1.0（默认：0.10）。1.0 = 关。
高于此概率的 token 才有资格被 XTC 移除。
与 xtc_probability 配合使用。
"@
    dry_multiplier = @"
DRY（勿重复自己）：惩罚与之前输出匹配的
token 序列。
倍率（默认：0.0 = 关）。
越大 = 序列级抑制越强；比 repeat_penalty
（按 token 工作）更激进。
用于重复整句的模型。
"@
    dry_base = @"
DRY：应用倍率前的基础惩罚值。
数值（默认：1.75）。
越大 = 对重复序列的基础惩罚越强。
与 dry_multiplier 配合使用。
"@
    dry_allowed_length = @"
DRY：短于此长度的序列不被惩罚。
整数（默认：2）。
越大 = 忽略更短的序列，只惩罚更长的重复。
DRY 家族之一（见 dry_multiplier）。
"@
    dry_penalty_last_n = @"
DRY：检查序列匹配时回看多少最近 token。
token 数，或 0 = 禁用（默认：64）。
越大 = 记住越多的近期输出。
DRY 家族之一（见 dry_multiplier）。
"@
    dry_sequence_breaker = @"
DRY：打断序列的字符（跨越它们不惩罚）。
自定义字符列表（默认：换行、':'、'"'、'*'）。
设置自定义字符会替换内置默认值。
DRY 家族之一（见 dry_multiplier）。
"@
    adaptive_target = @"
Adaptive-P：基于模型置信度动态调整采样松紧度，
逼近目标概率。
概率，负值 = 禁用（默认：-1）。
采样器放松或收紧，使输出保持接近目标置信度。
详见 github.com/ggml-org/llama.cpp/pull/17927。
"@
    adaptive_decay = @"
Adaptive-P：适应衰减率。
0.0-0.99（默认：0.90）。
越小 = 适应越快（更灵敏）；越大 = 越慢、
越平滑。
与 adaptive_target 配合使用。
"@
    dynatemp_range = @"
动态温度：温度随熵在 +-range 内变化。
0.0-10.0（默认：0 = 关）。
越大 = 随输出不确定性变化温度摆动越宽。
配合 dynatemp_exp 塑形曲线。
"@
    dynatemp_exp = @"
动态温度：塑形温度曲线的指数。
数值（默认：1.0）。
越大 = 对熵变化的响应越陡。
与 dynatemp_range 配合使用。
"@
    mirostat = @"
Mirostat 自适应采样：在不同提示间保持一致
困惑度。
0 = 关, 1 = v1, 2 = v2（默认：0）。
v2 = 现代版本（v1 是遗留版）。启用时覆盖
top_k/top_p/typical_p。
"@
    mirostat_lr = @"
Mirostat：熵适应的学习率 (eta)。
0.0-1.0（默认：0.10）。
越大 = 向目标熵适应越快。
与 mirostat=2 配合使用。
"@
    mirostat_ent = @"
Mirostat：目标熵 (tau)。
数值（默认：5.0）。
越大 = 输出越多样；越小 = 越一致。
与 mirostat=2 配合使用。
"@
    samplers = @"
采样器链顺序（分号分隔的采样器名）。
采样器名列表（默认：完整内置链）。
采样器按此顺序执行；从列表移除即完全禁用
它。
"@
    sampler_seq = @"
简写采样器序列。
单字母序列（默认：edskypmxt）。
字母：e=penalties, d=dry, s=top_n_sigma, k=top_k,
y=typ_p, p=top_p, m=min_p, x=xtc, t=temp。
顺序 = 应用顺序。
"@
    logit_bias = @"
按 token ID 偏置其出现可能性。
格式 TOKEN_ID(+|-)BIAS，可多个（默认：无）。
正偏置 = token 更可能出现；负 = 更不易出现。
用分词器查看工具找 token ID。
"@
    grammar = @"
BNF 语法规则字符串，约束输出到结构化格式
（JSON、代码、自定义格式）。
语法规则字符串（默认：无）。
设置 = 输出被强制匹配语法；留空 = 自由文本。
JSON 输出用 json_schema；示例见 grammars/
目录。
"@
    grammar_file = @"
从文件读取 BNF 语法规则，替代内联。
语法规则文件路径（默认：无）。
效果同 grammar，但从文件读取——
用于大型语法规则。
"@
    json_schema = @"
JSON Schema，约束输出为合法 JSON。
Schema 字符串，'{}' = 任意 JSON 对象（默认：无）。
设置 = 输出保证匹配 Schema；留空 = 自由文本。
含 `$refs 的 Schema 用 grammar +
json_schema_to_grammar.py。
"@
    json_schema_file = @"
从文件读取 JSON Schema，替代内联。
JSON Schema 文件路径（默认：无）。
效果同 json_schema，但从文件读取。
"@
    backend_sampling = @"
在 GPU 后端而不是 CPU 上运行采样。
on | off（默认：off）。
on = 受支持时采样更快；off = CPU 采样。
实验性——可能与某些采样器不兼容。
"@

    # ---- Server & Network ----
    host = @"
HTTP 服务器监听的地址。
IP 地址（默认：127.0.0.1）。
127.0.0.1 = 仅本机（安全）；0.0.0.0 = 所有网卡
（服务器暴露到网络——请加 api_key）。
"@
    port = @"
HTTP 服务器的 TCP 端口。
端口号（默认：9931）。
Always 参数：只有显式设置时才下发（留空 = 用服务器
默认）。端口被占用时修改。
"@
    path = @"
提供静态文件的目录。
目录路径（默认：无）。
设置 = 从该目录提供服务并从中启用 Web UI；
留空 = 使用内置默认 Web UI。
"@
    api_key = @"
Bearer token 认证的 API 密钥。
密钥字符串，逗号分隔可多个（默认：无）。
设置 = 客户端每个请求必须带
'Authorization: Bearer <key>' 头；留空 = 服务器
接受未认证请求。
"@
    api_key_file = @"
从文件读取 API 密钥（每行一个）。
密钥文件路径（默认：无）。
效果同 api_key，但密钥不出现在命令行中。
"@
    ssl_key_file = @"
HTTPS 用的 PEM 编码 SSL 私钥。
密钥文件路径（默认：无）。
与 ssl_cert_file 一起设置时启用 HTTPS。
"@
    ssl_cert_file = @"
HTTPS 用的 PEM 编码 SSL 证书。
证书文件路径（默认：无）。
与 ssl_key_file 一起设置时启用 HTTPS。
"@
    timeout = @"
HTTP 读写超时。
秒（默认：3600）。
越大 = 长生成不会中途被切断；越小 = 被放弃的
连接回收更快。
"@
    api_prefix = @"
加在所有 API 端点前的 URL 前缀。
不带尾部斜杠的路径，例如 '/v1'（默认：无）。
'/v1' = 端点服务在 /v1/... 下（反向代理后
有用）。
"@
    reuse_port = @"
允许多个套接字使用同一端口（SO_REUSEPORT）。
on | off（默认：off）。
on = 多个服务器进程可共享一个端口；off = 一个
端口一个进程。
"@
    webui = @"
启用内置 Web UI。
on | off（默认：on）。
on = 浏览器界面（http://host:port）；off = 纯
API 无头服务器。
"@
    webui_config = @"
作为 JSON 字符串的 WebUI 默认设置。
JSON 字符串（默认：无）。
覆盖该服务器的 WebUI 内置默认值。
"@
    webui_mcp_proxy = @"
启用 WebUI 中的 MCP CORS 代理。
on | off（默认：off）。
实验性——切勿暴露到不受信任的网络。
"@
    tools = @"
内置 AI 代理工具（read_file、write_file、
exec_shell_command、...）。
'all' = 全部工具（默认：无 = 无工具）。
设置 = 模型可在你的机器上调用列出的工具；
留空 = 无工具调用。
切勿用于生产环境。
"@
    embedding = @"
启用 /v1/embeddings 端点。
on | off（默认：off）。
on = 服务器可返回向量嵌入；off = 端点不可用。
仅与专用嵌入模型一起用。
"@
    reranking = @"
启用 /v1/rerank 端点，用于文档重排序。
on | off（默认：off）。
on = 服务器可对文档列表重排序；off = 端点
不可用。
"@
    metrics = @"
启用 Prometheus 兼容的 /metrics 端点。
on | off（默认：off）。
on = 可抓取监控指标；off = 端点不可用。
"@
    props = @"
允许通过 POST /props 修改全局属性。
on | off（默认：off）。
on = 客户端可在运行时修改服务器属性；off =
只读。
"@
    slots_endpoint = @"
暴露显示槽位状态的 /slots 监控端点。
on | off（默认：on）。
on = 槽位状态可通过 API 查看；off = 隐藏。
"@
    slot_save_path = @"
保存槽位 KV 缓存以在重启间持久化的目录。
目录路径（默认：无）。
设置 = 槽位状态在服务器重启后保留；留空 =
退出时清除。
"@
    media_path = @"
加载本地媒体文件的目录。
目录路径（默认：无）。
设置 = 媒体可通过相对路径的 file:// URL 访问；
留空 = 本地媒体不可用。
"@
    embd_normalize = @"
应用于 /v1/embeddings 输出的归一化。
-1=无, 0=max abs int16, 1=L1, 2=L2（默认：2）,
>2 = p-norm。
控制向量尺度；某些客户端期望 L2 归一化嵌入。
"@
    sse_ping_interval = @"
Server-Sent Events 心跳间隔。
秒，或 -1 = 禁用（默认：30）。
让长连接穿过代理保持存活。
"@
    webui_config_file = @"
从 JSON 文件读取 WebUI 默认设置。
JSON 文件路径（默认：无）。
格式同内联 webui_config JSON；覆盖 UI 默认值。
"@
    cors_origins = @"
CORS 允许的源。
逗号分隔的源，'*' = 任意（默认：*）。
特殊值 'localhost' 仅对 localhost 反射 Origin
头。
"@
    cors_methods = @"
CORS 允许的 HTTP 方法。
逗号分隔的方法（默认：GET, POST, DELETE, OPTIONS）。
其他方法的请求会被浏览器拒绝。
"@
    cors_headers = @"
CORS 允许的请求头。
逗号分隔的头，'*' = 任意（默认：*）。
设置 = 跨域请求只允许列出的头；'*' = 任意头
通过。
"@
    cors_credentials = @"
允许 CORS 请求携带凭证。
on | off（默认：on）。
cors_origins 为 *（默认）时，Origin 头被反射，
凭证总是被允许。
"@
    tools_runtime = @"
内置工具的运行时环境。
'none', 'docker:<image>', 'podman:<image>',
'docker-container:<id>', 'podman-container:<id>',
'ssh:<target>'（默认：none）。
none = 工具在你的主机环境运行；docker/podman =
隔离容器（所有调用复用）；ssh = 远程 POSIX
主机（密钥认证）。实验性。
"@
    mcp_servers_config = @"
从 JSON 文件读取 MCP 服务器定义（Cursor 兼容）。
JSON 文件路径（默认：无）。
启用 MCP 工具集成。出于安全，默认把
cors_origins 限制为 localhost。
不要在不受信任的环境启用。实验性。
"@
    mcp_servers_json = @"
以 JSON 字符串内联 MCP 服务器定义（Cursor 兼容）。
JSON 字符串（默认：无）。
同 mcp_servers_config 但内联。出于安全，默认把
cors_origins 限制为 localhost。
不要在不受信任的环境启用。实验性。
"@
    agent = @"
一次性启用 CORS 代理和全部内置工具。
on | off（默认：off）。
MCP + 工具的简写。出于安全，默认把
cors_origins 限制为 localhost。
不要在不受信任的环境启用。
"@
    models_dir = @"
路由器服务器模式：包含待路由模型的目录。
目录路径（默认：无 = 禁用）。
启用多模型路由：请求被路由到该目录中的
模型。
"@
    models_preset = @"
路由器服务器模式：模型预设 INI 文件路径。
INI 文件路径（默认：无）。
预设定义路由器加载哪些模型以及如何加载。
"@
    models_max = @"
路由器服务器模式：同时加载的最大模型数。
数量，或 0 = 不限（默认：4）。
越大 = 并发模型越多，占显存越多。
"@
    models_autoload = @"
路由器服务器模式：启动时自动加载模型。
on | off（默认：on）。
on = 模型立即可用；off = 首次请求时加载
（首次响应慢，启动开销低）。
"@

    # ---- Parallel & Concurrency ----
    parallel = @"
并发请求的服务器槽位数。
槽位数，或 -1 = 自动（默认：未设置 = 自动，服务器
开 4 个槽）。要单流就设 1。
槽位越多 = 并发用户越多，但按比例占更多
VRAM/RAM。每个槽位运行独立的对话。
"@
    cont_batching = @"
并发请求的连续（动态）批处理。
on | off（默认：on）。
on = 多个请求并行处理（吞吐更高）；off = 请求
逐个按顺序处理。
"@
    slot_prompt_similarity = @"
槽位提示缓存的相似度阈值。
0.0-1.0（默认：0.10）。0 = 禁用。
越大 = 只有非常相似的提示才复用槽位
（要求更接近）；越小 = 更多槽位被复用。
"@
    sleep_idle_seconds = @"
服务器进入睡眠模式前的空闲秒数。
秒，或 -1 = 永不睡眠（默认：-1）。
睡眠 = 模型从内存卸载，直到下一个请求
（空闲时释放 RAM）。
"@
    ctx_checkpoints = @"
每槽位最大上下文检查点数（启用上下文回滚）。
数量（默认：32）。
检查点允许回滚对话上下文；0 = 无检查点。
详见 github.com/ggml-org/llama.cpp/pull/15293。
"@
    checkpoint_min_step = @"
上下文检查点之间的最小间隔（token 数）。
token 数（默认：8192）。0 = 无最小值。
控制检查点粒度（已移除的 --checkpoint-every-n
参数的继任者）。
"@

    # ---- Chat Templates ----
    jinja = @"
使用 Jinja 模板引擎进行对话格式化。
on | off（默认：on）。
on = 正确处理 system/user/assistant 角色；
off = 无角色处理的遗留格式。
"@
    chat_template = @"
对话模板名（覆盖模型 GGUF 元数据中的模板）。
模板名，50+ 内置：llama3, chatml, gemma,
deepseek3, ...（默认：模型元数据）。
不同模板对相同消息的格式不同——
使用匹配你模型的那个。
"@
    chat_template_file = @"
从文件读取对话模板，替代内置名。
Jinja 模板文件路径（默认：无）。
效果同 chat_template，但基于文件——
用于自定义模板。
"@
    chat_template_kwargs = @"
模板解析器的额外 JSON 参数。
JSON 字符串，例如 '{"key1":"value1"}'（默认：无）。
作为变量传给模板（模型特定行为）。
"@
    reasoning_format = @"
推理模型中思考标签的处理方式。
none, deepseek, deepseek-legacy, auto（默认：auto）。
deepseek = 思考提取到 reasoning_content；
deepseek-legacy = 标签保留内联；none = 不解析；
auto = 从模板检测。
"@
    reasoning = @"
启用/禁用聊天中的推理（思考）。
on | off | auto（默认：auto，取自模板）。
on = 始终启用思考；off = 从不；auto = 模板
默认。
"@
    reasoning_effort = @"
传给对话模板的推理努力级别。
'default', 'minimal', 'low', 'medium', 'high',
'xhigh', 'max'（默认：default）。
越大 = 模型思考越深（推理更长）。仅影响
支持努力级别的模板。
"@
    reasoning_preserve = @"
在完整对话历史中保留推理痕迹。
on | off（默认：on）。
on = 所有历史消息保留思考（占更多上下文
token）；off = 仅最后一条 assistant 消息
保留。
"@
    reasoning_budget = @"
思考阶段的 token 预算。
token 数：-1 = 不限，0 = 不思考，N > 0 = 限制
（默认：-1）。
越大 = 思考越长；0 = 直接回答。
"@
    reasoning_budget_message = @"
预算耗尽时注入思考结束标签前的消息。
文本字符串（默认：无）。
告诉模型为什么思考被截断。
"@
    skip_chat_parsing = @"
强制纯内容解析器，跳过 Jinja 解析。
on | off（默认：off）。
on = 所有内容（推理、工具）都进 content 字段；
off = 结构化解析。
自定义模板破坏标准解析时使用。
"@
    prefill_assistant = @"
最后一条消息来自 assistant 时预填充其回复。
on | off（默认：on）。
on = 续写未完成的 assistant 消息；off = 将其
视为完整消息。
"@

    # ---- RoPE Scaling ----
    rope_scaling = @"
RoPE 频率缩放，把上下文扩展到训练长度之外。
none, linear, yarn（默认：linear）。
none = 不扩展；linear = 安全，大幅扩展可能
降质；yarn = 大幅上下文扩展推荐。
"@
    rope_scale = @"
RoPE 上下文缩放因子 N。
因子（默认：0 = 无）。
按 N 倍扩展上下文：例如 4K 训练上下文的
rope_scale=4 = 16K 有效上下文。
"@
    rope_freq_base = @"
NTK 感知缩放的 RoPE 基础频率。
频率（默认：0 = 使用模型默认值）。
更高值扩展上下文（大上下文模型常用
1000000）。
"@
    rope_freq_scale = @"
RoPE 频率缩放因子。
因子（默认：0 = 无）。
按 1/N 扩展上下文——rope_scale 的倒数。
"@
    yarn_orig_ctx = @"
YaRN：原始训练上下文大小。
token 数，或 0 = 从模型元数据自动检测
（默认：0）。
仅当自动检测失败时手动设置。
"@
    yarn_ext_factor = @"
YaRN：外推混合因子。
-1.0 = auto, 0.0 = 完全插值, >0 = 混合
（默认：-1.0）。
控制安全插值与激进外推之间的混合。
"@
    yarn_attn_factor = @"
YaRN：注意力幅度缩放。
-1.0 = auto（默认：-1.0）。
调整注意力得分中的 sqrt(t) 因子。
"@
    yarn_beta_slow = @"
YaRN：高维校正因子 (alpha)。
-1.0 = auto（默认：-1.0）。
控制高频 RoPE 维度。
"@
    yarn_beta_fast = @"
YaRN：低维校正因子 (beta)。
-1.0 = auto（默认：-1.0）。
控制低频 RoPE 维度。
"@

    # ---- Speculative Decoding ----
    spec_draft_model = @"
推测解码的草稿模型路径
（draft-simple、draft-eagle3、draft-dflash、
draft-dspark）。
GGUF 草稿模型路径（默认：无）。
draft-mtp 不需要：MTP 头要么内置于主模型 GGUF
（如 Qwen3.8），要么随 MTP 转换版 GGUF 提供
（如 Qwen3.6）——只需把 spec_type 设为
draft-mtp。
"@
    spec_type = @"
推测解码类型。
draft-simple, draft-eagle3, draft-mtp,
draft-dflash, draft-dspark, ngram-cache,
ngram-simple, ngram-map-k, ngram-map-k4v,
ngram-mod（默认：none = 关）。
draft-* = 独立草稿模型提出 token；ngram-* = 无
草稿模型，复用提示中的模式。MTP 在 GGUF 有
内置 MTP 头时可用（如 Qwen3.8）——
不需要独立草稿模型。
"@
    spec_draft_n_max = @"
每轮推测的最大草稿 token 数。
token 数（默认：3；默认不下发）。
越大 = 每轮草稿 token 越多（潜在加速越大）。
draft-mtp 用 1-2：每个 MTP 模块每步草拟 1 个
token（Qwen3.8 有 1 个 MTP 层 -> 用 1）。
"@
    spec_draft_n_min = @"
每轮接受的最小草稿 token 数。
token 数（默认：0）。
草稿 token 少于该值的轮次被跳过。
"@
    draft_p_split = @"
推测分裂概率。
0.0-1.0（默认：0.10）。
控制草稿接受中贪婪与采样的分裂。
"@
    draft_p_min = @"
最小推测概率（贪婪接受阈值）。
0.0-1.0（默认：0.0）。
越大 = 只接受非常确定的草稿（更安全、加速
更少）；越小 = 接受更多。
"@
    spec_draft_ngl = @"
草稿模型在 GPU 上的层数。
'auto' | 'all' | 数字（默认：auto）。
层数越多 = 草稿生成越快；显存紧张时调低。
"@
    spec_draft_device = @"
草稿模型卸载的设备列表。
逗号分隔的设备列表（默认：无）。
与主模型设备独立——例如把草稿放在
另一块 GPU。
"@
    cpu_moe_draft = @"
草稿模型的 MoE 权重保留在 CPU。
on | off（默认：off）。
on = 为草稿模型省显存；off = MoE 权重在
GPU。
"@
    spec_ngram_mod_n_min = @"
ngram-mod：用于草稿的最小 n-gram 长度。
token 数（默认：48）。
越小 = 越多（更短的）模式有资格草稿。
ngram-mod 推测类型的一部分。
"@
    spec_ngram_mod_n_max = @"
ngram-mod：用于草稿的最大 n-gram 长度。
token 数（默认：64）。
越大 = 考虑更长的模式。
ngram-mod 推测类型的一部分。
"@
    spec_ngram_mod_n_match = @"
ngram-mod：n-gram 查找/匹配长度。
token 数（默认：24）。
模式复用前必须匹配的 token 数。
ngram-mod 推测类型的一部分。
"@
    spec_draft_type_k = @"
草稿/MTP 模型 K 张量的 KV 缓存数据类型。
选项同 cache_type_k（默认：f16）。
精度越低 = 草稿模型缓存占显存越少。
"@
    spec_draft_type_v = @"
草稿/MTP 模型 V 张量的 KV 缓存数据类型。
选项同 cache_type_v（默认：f16）。
精度越低 = 草稿模型缓存占显存越少。
"@
    spec_draft_hf = @"
从 Hugging Face 下载独立的草稿模型。
仓库格式 <用户>/<模型>[:量化]（默认：无）。
用于 draft-simple/draft-eagle3/dflash/dspark。
MTP 不使用——MTP 头随主 GGUF 提供。
"@
    spec_draft_threads = @"
草稿模型生成的 CPU 线程数。
线程数，或 -1 = 自动（默认：-1）。
与主模型线程独立。
"@
    spec_draft_threads_batch = @"
草稿模型批次/提示处理的 CPU 线程数。
线程数，或 -1 = 同 spec_draft_threads
（默认：-1）。
"@
    spec_draft_cpu_mask = @"
把草稿模型生成线程绑定到 CPU 核心（十六进制
位掩码）。
十六进制掩码（默认：同 cpu_mask）。
与主模型的 cpu_mask 独立。
"@
    spec_draft_cpu_range = @"
把草稿模型生成线程绑定到 CPU 核心范围。
格式 lo-hi 的范围（默认：同 cpu_range）。
与主模型的 cpu_range 独立。
"@
    spec_draft_cpu_strict = @"
对草稿模型生成线程强制执行严格 CPU 放置。
on | off（默认：同 cpu_strict）。
与主模型的 cpu_strict 独立。
"@
    spec_draft_prio = @"
草稿模型生成的线程优先级。
0=正常, 1=中, 2=高, 3=实时（默认：0）。
与主模型的 prio 独立。
"@
    spec_draft_poll = @"
草稿模型生成的 CPU 轮询级别。
0-100（默认：同 poll）。
越大 = 延迟越低、CPU 消耗越大。
"@
    spec_draft_cpu_mask_batch = @"
把草稿模型批次线程绑定到 CPU 核心（十六进制
位掩码）。
十六进制掩码（默认：同 cpu_mask_batch）。
与主模型的 cpu_mask_batch 独立。
"@
    spec_draft_cpu_strict_batch = @"
对草稿模型批次线程强制执行严格 CPU 放置。
on | off（默认：同 cpu_strict_batch）。
与主模型的 cpu_strict_batch 独立。
"@
    spec_draft_prio_batch = @"
草稿模型批次线程的优先级。
0=正常, 1=中, 2=高, 3=实时（默认：0）。
与主模型的 prio_batch 独立。
"@
    spec_draft_poll_batch = @"
草稿模型批次线程的 CPU 轮询级别。
0-100（默认：同 poll_batch）。
越大 = 批次处理延迟越低、CPU 消耗越大。
"@
    spec_draft_n_cpu_moe = @"
草稿模型的前 N 层 MoE 权重保留在 CPU。
层数，或 0 = 无（默认：0）。
CPU 层数越多 = 草稿模型占显存越少。
"@
    spec_draft_override_tensor = @"
覆盖草稿模型的张量缓冲区类型。
格式 <pattern>=<type>，例如 'blk.*.ffn=CPU'
（默认：无）。
类型：CPU、CUDA0、CUDA1、...——把匹配的张量
放到所选设备。
"@
    spec_draft_backend_sampling = @"
在 GPU 后端运行草稿模型采样。
on | off（默认：on）。
on = 草稿采样更快；off = CPU 采样。
"@
    spec_default = @"
启用内置默认推测解码配置（ngram-mod）。
on | off（默认：off）。
on = ngram-mod 加合理的内置值；off = 手动
设置。
"@
    spec_ngram_simple_size_n = @"
ngram-simple：查找 n-gram 的长度 N。
token 数（默认：12）。
回看多少 token 的近期上下文来找模式。
ngram-simple 推测类型的一部分。
"@
    spec_ngram_simple_size_m = @"
ngram-simple：草拟 m-gram 的长度 M。
token 数（默认：48）。
匹配模式时草拟多少 token。
ngram-simple 推测类型的一部分。
"@
    spec_ngram_simple_min_hits = @"
ngram-simple：草稿前的最小命中次数。
次数（默认：1）。
越大 = 只用经过充分验证的模式。
ngram-simple 推测类型的一部分。
"@
    spec_ngram_map_k_size_n = @"
ngram-map-k：查找 n-gram 的长度 N。
token 数（默认：12）。
回看多少 token 的近期上下文来找模式。
ngram-map-k 推测类型的一部分。
"@
    spec_ngram_map_k_size_m = @"
ngram-map-k：草拟 m-gram 的长度 M。
token 数（默认：48）。
匹配模式时草拟多少 token。
ngram-map-k 推测类型的一部分。
"@
    spec_ngram_map_k_min_hits = @"
ngram-map-k：草稿前的最小命中次数。
次数（默认：1）。
越大 = 只用经过充分验证的模式。
ngram-map-k 推测类型的一部分。
"@
    spec_ngram_map_k4v_size_n = @"
ngram-map-k4v：查找 n-gram 的长度 N。
token 数（默认：12）。
回看多少 token 的近期上下文来找模式。
ngram-map-k4v 推测类型的一部分。
"@
    spec_ngram_map_k4v_size_m = @"
ngram-map-k4v：草拟 m-gram 的长度 M。
token 数（默认：48）。
匹配模式时草拟多少 token。
ngram-map-k4v 推测类型的一部分。
"@
    spec_ngram_map_k4v_min_hits = @"
ngram-map-k4v：草稿前的最小命中次数。
次数（默认：1）。
越大 = 只用经过充分验证的模式。
ngram-map-k4v 推测类型的一部分。
"@

    # ---- LoRA & Control Vectors ----
    lora = @"
运行时叠加在基础模型上的 LoRA 适配器。
每个适配器有自己的缩放系数（默认 1.0）；1.0 的走
--lora，其他走 --lora-scaled。
微调权重修改，不重新训练基础模型；
可叠加多个适配器。
"@
    lora_init_without_apply = @"
加载 LoRA 适配器但不立即应用。
on | off（默认：off）。
on = 适配器已加载，稍后经 POST /lora-adapters
API 应用；off = 加载时即应用。
"@
    control_vector = @"
控制模型行为的控制向量。
逗号分隔的向量路径（默认：无）。
在指定层范围应用学习得到的向量，
调整输出方向（风格、语气）。
"@
    control_vector_scaled = @"
带缩放系数的控制向量。
格式 FNAME:SCALE,...（默认：无）。
同 control_vector，带每向量权重。
"@
    control_vector_layer_range = @"
控制向量影响的层范围。
START END（含两端）（默认：全部层）。
限制向量影响哪些层。
"@

    # ---- Multimodal ----
    mmproj_auto = @"
可用时自动检测并使用多模态投影器。
on | off（默认：on）。
on = 有 mmproj 时图像/语音输入自动可用；
off = 即使存在也强制纯文本模式。
"@
    mmproj_offload = @"
多模态投影器的 GPU 卸载。
on | off（默认：on）。
on = 投影器在 GPU 运行（图像处理更快）；
off = CPU。
"@
    image_min_tokens = @"
动态分辨率视觉模型的最小图像 token 数。
token 数，或 0 = 模型默认（默认：0）。
越大 = 小图像也获得越多 token（细节更多）。
"@
    image_max_tokens = @"
动态分辨率视觉模型的最大图像 token 数。
token 数，或 0 = 模型默认（默认：0）。
越大 = 图像细节越多但占显存越多；越小 =
显存上限。
"@
    mmproj_device = @"
多模态投影器的设备。
'none' | --list-devices 中的设备 ID
（默认：auto）。
'none' = 不卸载（CPU）；设备 ID 把投影器
固定到该 GPU。'auto'（默认）不下发——投影器
跟随 --device。
"@
    mtmd_batch_max_tokens = @"
编码图像时每批次处理的最大图像 token 数。
token 数（默认：1024）。
越小 = 大图像的峰值显存更低；越大 = 编码
更快。
"@

    video_ffmpeg_dir = @"
包含 ffmpeg 和 ffprobe 可执行文件的目录。
目录路径（默认：搜索 PATH）。
解码 WebP 图像和视频必需：内置解码器只
支持 PNG/JPEG。ffprobe 不在 PATH 时，把
这里指向 ffmpeg 的 bin 文件夹即可。
"@

    # ---- Logging & Debug ----
    log_disable = @"
完全禁用所有日志输出。
on | off（默认：off）。
on = 服务器不打印任何内容；off = 正常日志。
"@
    log_file = @"
把日志写入文件，而不是 stderr。
日志文件路径（默认：无）。
便于保留服务器活动的持久记录。
"@
    log_prompts_dir = @"
记录提示的目录（不存在则自动创建）。
目录路径（默认：无）。
仅调试功能——写入每个提示供检查。
"@
    log_colors = @"
彩色日志输出。
on, off, auto（默认：auto）。
auto = 仅当输出是终端时启用颜色。
"@
    verbosity = @"
日志详细级别。
0=generic, 1=error, 2=warning, 3=info, 4=trace,
5=debug（默认：3）。
越大 = 细节越多；5 = 全部（非常啰嗦）。
"@
    verbose = @"
把日志详细级别设为最高。
on | off（默认：off）。
把 verbosity 提高到最高级别的快速替代。
"@
    log_prefix = @"
启用日志消息来源前缀。
on | off（默认：on）。
on = 每条消息显示由哪个组件产生；off =
普通行。
"@
    log_timestamps = @"
在日志消息中启用时间戳。
on | off（默认：on）。
便于把日志行与外部事件对应。
"@
    offline = @"
离线模式：只用缓存文件，永不访问网络。
on | off（默认：off）。
用于气隔环境；下载失败而不是外连。
"@

    # ---- MoE & Misc ----
    n_cpu_moe = @"
前 N 层 MoE 层保留在 CPU。
层数，或 0 = 无（默认：0）。
CPU 层数越多 = 显存越少但 MoE 推理更慢。
MoE 模型的显存-速度精细折中。
"@
    override_tensor = @"
覆盖特定张量的缓冲区类型。
格式 <pattern>=<type>，例如 'blk.0.ffn=CPU'
（默认：无）。
类型：CPU、CUDA0、CUDA1、...——把匹配的张量
放到所选设备（高级内存布局控制）。
"@
    override_kv = @"
覆盖模型元数据值。
格式 KEY=TYPE:VALUE，
例如 'tokenizer.ggml.add_bos_token=bool:false'
（默认：无）。
运行时修改 GGUF 元数据（类型：int、float、
bool、str）。
"@
    numa = @"
多插槽系统的 NUMA 优化。
distribute, isolate, numactl（默认：无）。
按 NUMA 节点分配线程，改善多插槽性能。
面向多插槽服务器系统——普通个人电脑保持
默认。
"@
    pooling = @"
嵌入池化方法。
none, mean, cls, last, rank（默认：模型默认）。
控制 token 嵌入如何合并为一个向量，用于
/v1/embeddings。
"@
    lookup_cache_static = @"
lookup decoding 的静态查找缓存路径。
查找缓存文件路径（默认：无）。
lookup decoding = 基于词典的短语预测，
用于加速。生成期间不更新。
不使用 lookup decoding 时保持为空。
"@
    lookup_cache_dynamic = @"
lookup decoding 的动态查找缓存路径。
查找缓存文件路径（默认：无）。
生成期间用新短语更新。
不使用 lookup decoding 时保持为空。
"@
    reverse_prompt = @"
输出中出现 PROMPT 字符串时停止生成。
提示字符串（默认：无）。
用于多轮交互模式：生成停在标记处，
下一轮用户输入即可开始。
"@
    # ---- v1.2 additions ----
    spec_draft_n_ubatch = @"
草稿上下文的物理最大批大小。
整数（默认：0 = 与 ubatch_size 相同）。
想给草稿模型省显存时调小。
"@
    spec_synth_len = @"
目标平均合成接受长度（含目标 token）。
整数（默认：0）。
仅用于 benchmark：合成接受统计。
"@
    spec_synth_rates = @"
逗号分隔的每位置无条件合成接受概率。
字符串（默认：无）。
仅用于 benchmark，例如 0.9,0.8,0.7。
"@
    spec_draft_sampling = @"
草稿的采样方式：greedy 取 argmax，probabilistic
采样后由目标模型用拒绝采样验证。
可选：greedy、probabilistic（默认：greedy）。
"@
    cpu_moe = @"
把全部 MoE 专家权重保留在 CPU 上。
开 = 全部专家留在 CPU（默认：关）。
仅对 MoE 模型有意义。
"@
    moe_cache_mib = @"
CPU 上 MoE 专家的 GPU 缓存大小（MiB）。
整数，单位 MiB（默认：0 = 禁用）。
多 GPU 时按层的方式分摊。
"@
    moe_cache_cpu_share = @"
MoE 缓存未命中中由 CPU 直接从宿主专家计算的比例，
而非缓存满后上传到 GPU。
浮点 0 到 1（默认：0.0）。
"@
    moe_cache_fit = @"
根据空闲内存和 CPU 自动挑选未给定的 MoE 缓存参数：
CPU 上保留的专家、--moe-cache-mib、--load-mode、
--threads、--threads-batch、--ubatch-size 和 --batch-size。
开 = 自动适配（默认：关）。
"@
    n_cpu_ffn = @"
把前 N 层的 dense FFN 权重保留在 CPU 上。
整数（默认：0）。
用于稠密模型；MoE 专家权重用 --n-cpu-moe。
"@
    lazy_mode = @"
按需读取某些张量（例如逐层嵌入）。
可选：auto、on、off（默认：auto）。
on = 按需从磁盘读行（需要 mmap）；
auto = on，但仅对大于 4 GiB 的张量；
off = 始终常驻。
"@
    list_devices = @"
打印可用设备列表并退出。
开 = 列出设备并停止（默认：关）。
仅诊断用，服务端不会启动。
"@
    check_tensors = @"
检查模型张量数据是否有非法值。
开 = 加载时校验张量（默认：关）。
怀疑 GGUF 损坏时有用。
"@
    shard = @"
模型的额外 GGUF 分片，逗号分隔。
路径字符串（默认：无）。
可多次给出，路径可以分布在不同盘上。
--ple 是 --shard 的别名。
"@
    embd_gemma_default = @"
预设：用默认设置加载 Gemma 嵌入模型。
一次性模型快捷方式（默认：关）。
"@
    fim_qwen_1_5b_default = @"
预设：Qwen FIM 1.5B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    fim_qwen_3b_default = @"
预设：Qwen FIM 3B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    fim_qwen_7b_default = @"
预设：Qwen FIM 7B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    fim_qwen_7b_spec = @"
预设：Qwen FIM 7B + 推测解码默认设置。
一次性模型快捷方式（默认：关）。
"@
    fim_qwen_14b_spec = @"
预设：Qwen FIM 14B + 推测解码默认设置。
一次性模型快捷方式（默认：关）。
"@
    fim_qwen_30b_default = @"
预设：Qwen FIM 30B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    gpt_oss_20b_default = @"
预设：gpt-oss 20B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    gpt_oss_120b_default = @"
预设：gpt-oss 120B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    vision_gemma_4b_default = @"
预设：Gemma 视觉 4B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    vision_gemma_12b_default = @"
预设：Gemma 视觉 12B 默认设置。
一次性模型快捷方式（默认：关）。
"@
    log_jsonl = @"
以 JSONL 格式（每行一个 JSON 对象）写日志到 stdout。
开 = JSONL 日志（默认：关）。
同时禁用彩色日志。
"@
    cache_disk = @"
实验性：磁盘提示缓存目录。
路径（默认：禁用）。
从 RAM 缓存淘汰的提示会存到这里，需要时再读回，
重启后同样有效。需要 cache-ram。
"@
    cache_disk_max_size = @"
磁盘提示缓存目录的最大大小（MiB）。
整数，单位 MiB（默认：-1 = 无上限）。
超出上限时最旧的文件先被删除。
"@
    cache_disk_min_tokens = @"
提示存入磁盘提示缓存的最小 token 数
（读回时同理）。
整数（默认：1024）。
token 更少时重新处理比读回更快。
"@
    kv_unified_preempt = @"
统一 KV 池满时，暂停最新请求稍后重算，
而不是直接失败。
开 = 抢占（默认：开）。
需要 --kv-unified。
"@
    video_fps = @"
目标视频帧率。
浮点（默认：4.0）。
"@
    video_timestamp_interval = @"
文本时间戳之间的间隔（毫秒）。
整数，单位毫秒（默认：5000）。
"@
    tts_lang = @"
音频生成的语言（ISO 639-1）。
字符串（默认：无）。
各模型用法见 docs/multimodal/tts.md。
"@
    tts_voice = @"
音频生成的音色（模型相关）。
字符串（默认：无）。
各模型用法见 docs/multimodal/tts.md。
"@
    connect = @"
实验性：用 llama-connect 为服务端打开点对点隧道。
开 = 启用隧道（默认：关）。
"@
    connect_code = @"
手动指定 --connect 的 40 字符码。
字符串（默认：每次运行生成一个）。
"@
    models_memory_margin = @"
Router 服务端：每设备保留的显存（MiB）。
整数，单位 MiB（默认：0 = 禁用）。
新模型放不下时卸载 LRU 模型。
"@
    service_sock = @"
Router 服务端：服务 API 的 UNIX socket（以 .sock 结尾）。
路径（默认：禁用）。
供 'llama service' 使用。
"@
    ui_mcp_proxy_allow_private_urls = @"
允许 MCP CORS 代理访问本地或私有地址
（例如 localhost 或局域网上的 MCP 服务）。
开 = 允许私有地址（默认：关）。
能访问代理的人就能访问你的本地网络。
仅在 --ui-mcp-proxy 开启时生效。
"@
    allow_unauthenticated_tools = @"
在非回环地址上允许无 API key 使用服务端工具、
MCP 服务或 MCP 代理。
开 = 允许（默认：关）。
仅限可信网络。
"@
    media_allow_private_urls = @"
允许指向本地或私有地址的 http(s) 媒体 URL
（例如 image_url）。
开 = 允许（默认：关）。
"@
    chat_input_special = @"
实验性：是否从用户输入消息中解析特殊 token
（仅 chat completions，不影响原始 /completions）。
开 = 解析特殊 token（默认：开）。
"@
}
