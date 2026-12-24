# Verify-Launcher.ps1 - self-contained checks for the launcher's pure functions.
# Run:  powershell -ExecutionPolicy Bypass -File launcher\tests\Verify-Launcher.ps1
# Dot-sources launcher.ps1 (the main loop is guarded by InvocationName), so no
# server is started and no real state/profile file is touched.
$ErrorActionPreference = 'Stop'
. (Join-Path (Split-Path $PSScriptRoot -Parent) 'launcher.ps1') | Out-Null
$fail = 0
function Check($name, $cond) {
    if ($cond) { Write-Host ("PASS  {0}" -f $name) }
    else { Write-Host ("FAIL  {0}" -f $name); $script:fail++ }
}
$Q = '"'; $BS = '\'

# --- Quote-Arg / Split-ExtraArgs ---
Check 'Quote-Arg plain unchanged' ((Quote-Arg 'abc') -eq 'abc')
Check 'Quote-Arg spaces quoted' ((Quote-Arg 'a b') -eq ($Q + 'a b' + $Q))
Check 'Quote-Arg json escaped' ((Quote-Arg '{"a": 1}') -eq ($Q + '{' + $BS + '"a' + $BS + '": 1}' + $Q))
$in = '--webui-config ' + $Q + '{"a": 1, "b": 2}' + $Q
$tok = Split-ExtraArgs $in
Check 'Split json = 2 tokens' ($tok.Count -eq 2)
Check 'Split json keeps quotes' ($tok[1] -eq $in.Substring(15))

# --- Validate-ParamValue ---
Check 'enum bogus rejected' ((-not (Validate-ParamValue 'flash_attn' 'bogus')[0]))
Check 'enum on accepted' ((Validate-ParamValue 'flash_attn' 'on')[0])
Check 'temp 0,8 rejected (invariant)' ((-not (Validate-ParamValue 'temp' '0,8')[0]))
$r = Validate-ParamValue 'temp' '0.8'
Check 'temp 0.8 = 0.8' ($r[0] -and $r[1] -eq 0.8)
Check 'samplers bogus rejected' ((-not (Validate-ParamValue 'samplers' 'bogus;xxx')[0]))
Check 'samplers valid accepted' ((Validate-ParamValue 'samplers' 'top_k;top_p')[0])
Check 'samplers empty rejected' ((-not (Validate-ParamValue 'samplers' '')[0]))
Check 'logit_bias valid accepted' ((Validate-ParamValue 'logit_bias' @('123+1.5'))[0])
Check 'logit_bias bad rejected' ((-not (Validate-ParamValue 'logit_bias' @('bad'))[0]))

# --- Build-ArgList: Always / defaults ---
$cfg = Get-DefaultConfig; $cfg.model = 'C:\m\model.gguf'
Check 'unsent Always not emitted' (-not ((Build-ArgList $cfg) -contains '--parallel'))
Check 'parallel Default is -1 (server auto)' ($Registry['parallel'].Default -eq -1)
$cfg.parallel = 1
Check 'parallel=1 emits -np 1' (((Build-ArgList $cfg) -join ' ') -match '-np 1')
$cfg.parallel = $null; $cfg.reasoning_preserve = $false
Check 'reasoning_preserve off emits --no-' (((Build-ArgList $cfg) -join ' ') -match '--no-reasoning-preserve')
$cfg.reasoning_preserve = $true; $cfg.samplers = ''
Check 'samplers empty not emitted' (-not ((Build-ArgList $cfg) -contains '--samplers'))
$cfg.samplers = $null; $cfg.port = 8080
Check 'explicit port persists in delta' ((Get-ProfileDelta $cfg).ContainsKey('port'))

# --- Mask-Secrets / Test-HasSecrets ---
Check 'Mask-Secrets hides api-key' ((Mask-Secrets 'x --api-key SECRET123 -hft tok999 y') -eq 'x --api-key *** -hft *** y')
Check 'Mask-Secrets leaves plain command' ((Mask-Secrets 'x --port 8080') -eq 'x --port 8080')
$cfg2 = Get-DefaultConfig; $cfg2.api_key = 'k'
Check 'Test-HasSecrets api_key' (Test-HasSecrets $cfg2)
Check 'Test-HasSecrets clean config' (-not (Test-HasSecrets (Get-DefaultConfig)))

# --- Test-ExtraArgDuplicate ---
Check 'extra dup port' ((Test-ExtraArgDuplicate '--port 8080') -eq 'port')
Check 'extra dup model' ((Test-ExtraArgDuplicate '-m foo.gguf') -eq 'model')
Check 'extra unknown flag' ($null -eq (Test-ExtraArgDuplicate '--no-such-flag 1'))

# --- State round-trip via temp file ---
$tmpState = Join-Path $env:TEMP ("launcher-verify-state-" + [guid]::NewGuid().ToString('N') + ".json")
$cfg3 = Get-DefaultConfig
$cfg3.model = 'C:\m\model.gguf'; $cfg3.port = 8080; $cfg3.temp = 0.7
$cfg3.extra_args = @('--fit-print on'); $cfg3.server_exe = 'D:\bin\llama-server.exe'
Save-State $cfg3 $tmpState
$doc = Load-State $tmpState
$cfg4 = Get-DefaultConfig
$null = Apply-State $cfg4 $doc
Check 'state round-trip port' ($cfg4.port -eq 8080)
Check 'state round-trip temp' ($cfg4.temp -eq 0.7)
Check 'state round-trip extra_args' (@($cfg4.extra_args).Count -eq 1 -and @($cfg4.extra_args)[0] -eq '--fit-print on')
Check 'state round-trip server_exe' ($cfg4.server_exe -eq 'D:\bin\llama-server.exe')
Remove-Item $tmpState -ErrorAction SilentlyContinue

# --- Profile round-trip via temp file (array form) ---
$tmpProf = Join-Path $env:TEMP ("launcher-verify-profiles-" + [guid]::NewGuid().ToString('N') + ".json")
$script:ProfileMap['verify-prof'] = [ordered]@{ temp = 0.5; port = 9000 }
Save-ProfileMap $script:ProfileMap $tmpProf
$map2 = Load-ProfileMap $tmpProf
Check 'profile round-trip temp' ($map2['verify-prof'].temp -eq 0.5)
Check 'profile round-trip port' ($map2['verify-prof'].port -eq 9000)
Remove-Item $tmpProf -ErrorAction SilentlyContinue

# --- Regression checks for the 2026-12-21 audit fixes ---
# Apply-State: a cleared (empty-string) directory must overwrite, not resurrect
$cfgA = Get-DefaultConfig; $cfgA.model_dir = 'C:\models'; $cfgA.model = 'C:\m\a.gguf'
$null = Apply-State $cfgA ([PSCustomObject]@{ model_dir = ''; model = '' })
Check 'Apply-State cleared model_dir stays cleared' ($cfgA.model_dir -eq '')
Check 'Apply-State cleared model stays cleared' ($cfgA.model -eq '')
# Mask-Secrets: escaped quote inside a quoted secret must not leak the tail
Check 'Mask-Secrets escaped quote' ((Mask-Secrets 'x --api-key "a\" b" y') -eq 'x --api-key *** y')
# Split-ExtraArgs: single token must stay an array
$st = Split-ExtraArgs '--port'
Check 'Split single token is array' ($st -is [array] -and $st.Count -eq 1 -and $st[0] -eq '--port')
Check 'extra dup single-token --port' ((Test-ExtraArgDuplicate '--port') -eq 'port')
$cfgH = Get-DefaultConfig; $cfgH.extra_args = @('--api-key')
Check 'Test-HasSecrets single-token flag' (Test-HasSecrets $cfgH)
# seed: full unsigned 32-bit range
Check 'seed 4294967295 accepted' ((Validate-ParamValue 'seed' '4294967295')[0])
Check 'seed 4294967296 rejected' ((-not (Validate-ParamValue 'seed' '4294967296')[0]))
Check 'port 0 accepted' ((Validate-ParamValue 'port' '0')[0])
# sampler_chain: spaces after ';' and single names normalise on load
$r = Validate-ParamValue 'samplers' 'penalties; Dry'
Check 'samplers space-separated normalised' ($r[0] -and $r[1] -eq 'penalties;dry')
Check 'samplers single name Dry' (((Validate-ParamValue 'samplers' 'Dry')[1]) -eq 'dry')
# JSON array encoding round-trip (single + empty)
Check 'JSON array single' ((Decode-ConfigValue (Encode-ConfigValue @('only'))) -join ',') -eq 'only'
Check 'JSON array empty' (@(Decode-ConfigValue (Encode-ConfigValue @())).Count -eq 0)
Check 'JSON array multi' (((Decode-ConfigValue (Encode-ConfigValue @('a', 'b'))) -join ',')) -eq 'a,b'
# Parse-Index: overflow returns $null, no throw
Check 'Parse-Index overflow' ($null -eq (Parse-Index '99999999999999999999'))
Check 'Parse-Index ok' ((Parse-Index '42') -eq 42)
# Get-ProfileDirty: array-aware comparison
$script:ProfileMap['dirty-test'] = [ordered]@{ logit_bias = @('1+2.5') }
$cfgD = Get-DefaultConfig; $cfgD.logit_bias = @('1+2.5')
Check 'dirty same array = clean' (-not (Get-ProfileDirty $cfgD 'dirty-test'))
$cfgD.logit_bias = @('1+2.5', '3+4.5')
Check 'dirty extra element = dirty' (Get-ProfileDirty $cfgD 'dirty-test')

# --- Prompt-vs-behavior audit fixes ---
$cfgP = Get-DefaultConfig
Check 'fresh model shows no + marker' ((Get-DisplayValue $cfgP 'model') -notmatch '\+$')
$cfgP.port = 9931
Check 'explicit default port shows + marker' ((Get-DisplayValue $cfgP 'port') -eq '9931 +')
$cfgP.port = $null
Check 'unsent port shows no + marker' ((Get-DisplayValue $cfgP 'port') -notmatch '\+$')
$dummyDir = Join-Path $env:TEMP ("launcher-cand-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dummyDir -Force | Out-Null
Set-Content -Path (Join-Path $dummyDir 'other.exe') -Value 'x'
Set-Content -Path (Join-Path $dummyDir 'llama-server.exe') -Value 'x'
Check 'Test-ServerCandidate rejects other.exe' ($null -eq (Test-ServerCandidate -Value (Join-Path $dummyDir 'other.exe') -From 'test'))
Check 'Test-ServerCandidate accepts llama-server.exe' ($null -ne (Test-ServerCandidate -Value (Join-Path $dummyDir 'llama-server.exe') -From 'test'))
Check 'Test-ServerCandidate folder resolves to exe' ((Test-ServerCandidate -Value $dummyDir -From 'test').Exe -like '*llama-server.exe')
Remove-Item $dummyDir -Recurse -Force
Check 'samplers underscore name top_k' (((Validate-ParamValue 'samplers' 'top_k')[1]) -eq 'top_k')

# --- lora filelist (unified entries with per-adapter scale) ---
$cfgL = Get-DefaultConfig
$cfgL.lora = @(@{ path = 'K:\loras\a.gguf'; scale = 1.0 }, @{ path = 'K:\loras\b.gguf'; scale = 1.0 })
Check 'lora scale 1.0 emits one --lora with comma-joined paths' (((Build-ArgList $cfgL) -join ' ') -match '--lora K:\\loras\\a\.gguf,K:\\loras\\b\.gguf')
Check 'lora display shows count' ((Get-DisplayValueText $cfgL 'lora') -eq '2 adapter(s)')
$cfgL2 = Get-DefaultConfig
Check 'empty lora emits nothing' (-not ((Build-ArgList $cfgL2) -contains '--lora'))
Check 'default config has lora_dir key' ($cfgL2.ContainsKey('lora_dir'))
$script:Server = @{ Dir = 'I:\llama.cpp\infra\build-1220\build\bin'; Exe = 'I:\llama.cpp\infra\build-1220\build\bin\llama-server.exe' }
$cfgL3 = Get-DefaultConfig
$cfgL3.lora = @(@{ path = 'I:\llama.cpp\loras\a.gguf'; scale = 1.1 }, @{ path = 'I:\llama.cpp\loras\b.gguf'; scale = 0.5 }, @{ path = 'K:\loras\c.gguf'; scale = 1.0 })
Check 'scaled adapters emit --lora-scaled (relative)' (((Build-ArgList $cfgL3) -join ' ') -match '--lora-scaled \.\.\\\.\.\\\.\.\\\.\.\\loras\\a\.gguf:1\.1,\.\.\\\.\.\\\.\.\\\.\.\\loras\\b\.gguf:0\.5')
Check 'mixed emits --lora for scale 1.0 only' (((Build-ArgList $cfgL3) -join ' ') -match '--lora K:\\loras\\c\.gguf(?!,)')
$script:Server = $null
$norm = Normalize-LoraEntries @('K:\loras\a.gguf', 'K:\loras\b.gguf')
Check 'Normalize-LoraEntries legacy strings get scale 1.0' ($norm.Count -eq 2 -and $norm[0].path -eq 'K:\loras\a.gguf' -and $norm[0].scale -eq 1.0)
Check 'Normalize-LoraEntries bad scale falls back to 1.0' ((Normalize-LoraEntries @([PSCustomObject]@{ path = 'a.gguf'; scale = 'abc' }))[0].scale -eq 1.0)
Check 'Normalize-LoraEntries NaN scale falls back to 1.0' ((Normalize-LoraEntries @([PSCustomObject]@{ path = 'a.gguf'; scale = 'NaN' }))[0].scale -eq 1.0)
Check 'Normalize-LoraEntries dedupes and drops empty paths' ((Normalize-LoraEntries @([PSCustomObject]@{ path = 'a.gguf'; scale = 1.0 }, [PSCustomObject]@{ path = 'A.GGUF'; scale = 2.0 }, [PSCustomObject]@{ path = ''; scale = 2.0 })).Count -eq 1)
Check 'Normalize-LoraEntries null returns empty array' (@(Normalize-LoraEntries $null).Count -eq 0)
$script:Server = @{ Dir = 'I:\llama.cpp\infra\build-1220\build\bin'; Exe = 'I:\llama.cpp\infra\build-1220\build\bin\llama-server.exe' }
Check 'Get-RelativeToServer same drive' ((Get-RelativeToServer 'I:\llama.cpp\loras\a.gguf') -eq '..\..\..\..\loras\a.gguf')
Check 'Get-RelativeToServer cross drive unchanged' ((Get-RelativeToServer 'K:\loras\a.gguf') -eq 'K:\loras\a.gguf')
$cfgL6 = Get-DefaultConfig
$cfgL6.lora = @([PSCustomObject]@{ path = 'K:\loras\a.gguf'; scale = 1.1 })
Check 'Build-ArgList PSCustomObject entries emit' (((Build-ArgList $cfgL6) -join ' ') -match '--lora K:\\loras\\a\.gguf')
$script:Server = @{ Dir = 'I:\llama.cpp\infra\build-1220\build\bin'; Exe = 'I:\llama.cpp\infra\build-1220\build\bin\llama-server.exe' }
$cfgL6.lora = @(@{ path = 'I:\llama.cpp\loras\a.gguf'; scale = 1.1 })
Check 'Build-ArgList same-drive scaled uses relative path' (((Build-ArgList $cfgL6) -join ' ') -match '--lora-scaled \.\.\\\.\.\\\.\.\\\.\.\\loras\\a\.gguf:1\.1')
$script:Server = $null
$tmpL = Join-Path ([System.IO.Path]::GetTempPath()) "verify-lora-$PID.json"
$cfgL.lora_dir = 'K:\loras'
Save-State $cfgL $tmpL
$cfgL4 = Get-DefaultConfig
Apply-State $cfgL4 (Load-State $tmpL)
Check 'state round-trip lora entries' (@($cfgL4.lora).Count -eq 2 -and $cfgL4.lora[0].path -eq 'K:\loras\a.gguf' -and $cfgL4.lora[1].scale -eq 1.0)
Check 'state round-trip lora_dir' ($cfgL4.lora_dir -eq 'K:\loras')
$tmpL2 = Join-Path ([System.IO.Path]::GetTempPath()) "verify-lora-legacy-$PID.json"
@{ schema_version = 1; lora_scaled = 'K:\loras\a.gguf:1.1,loras\b.gguf:0.5' } | ConvertTo-Json | Set-Content -Path $tmpL2 -Encoding UTF8
$cfgL5 = Get-DefaultConfig
Apply-State $cfgL5 (Load-State $tmpL2)
Check 'legacy lora_scaled migrates to entries' (@($cfgL5.lora).Count -eq 2 -and $cfgL5.lora[0].path -eq 'K:\loras\a.gguf' -and $cfgL5.lora[0].scale -eq 1.1 -and $cfgL5.lora[1].path -eq 'loras\b.gguf')
$tmpL3 = Join-Path ([System.IO.Path]::GetTempPath()) "verify-lora-order-$PID.json"
# lora_scaled written BEFORE lora: migration must still merge (two-pass)
'{"schema_version":1,"lora_scaled":"K:\\loras\\x.gguf:2.0","lora":"@@JSON@@[{\"path\":\"K:\\\\loras\\\\y.gguf\",\"scale\":1.0}]"}' | Set-Content -Path $tmpL3 -Encoding UTF8
$cfgL7 = Get-DefaultConfig
Apply-State $cfgL7 (Load-State $tmpL3)
Check 'migration order-independent (lora_scaled first)' (@($cfgL7.lora).Count -eq 2 -and ($cfgL7.lora | Where-Object { $_.path -eq 'K:\loras\x.gguf' }).scale -eq 2.0 -and ($cfgL7.lora | Where-Object { $_.path -eq 'K:\loras\y.gguf' }).scale -eq 1.0)
Remove-Item $tmpL, $tmpL2, $tmpL3 -ErrorAction SilentlyContinue

Write-Host ("`n{0} failure(s)" -f $fail)
if ($fail -gt 0) { exit 1 }
