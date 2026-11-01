# Claude Code status line - PowerShell version (Windows)
# Line 1: session-name · ~/dir - main*
# Line 2: Opus 5.5 xhigh ⚡ | 7d: 15% ↻ 11-05 00:00 | ctx 42% | cache 38m | 03-21 13:19
# Claude Code no longer sends the 5-hour window, so only the weekly limit is shown.

$input_json = [Console]::In.ReadToEnd() | ConvertFrom-Json

$cwd   = $input_json.workspace.current_dir
$model = $input_json.model.display_name
$pct   = if ($null -ne $input_json.context_window.used_percentage) {
             [int]$input_json.context_window.used_percentage
         } else { $null }
$rate_7d = if ($null -ne $input_json.rate_limits.seven_day.used_percentage) {
               [int]$input_json.rate_limits.seven_day.used_percentage
           } else { $null }
$reset_7d     = $input_json.rate_limits.seven_day.resets_at
$session_name = $input_json.session_name
$effort       = $input_json.effort.level
$fast_mode    = $input_json.fast_mode -eq $true
$cache        = $input_json.prompt_cache

$e = [char]0x1B
$blue   = "$e[38;5;117m"
$grey   = "$e[38;5;242m"
$green  = "$e[38;5;114m"
$yellow = "$e[38;5;220m"
$orange = "$e[38;5;208m"
$red    = "$e[38;5;196m"
$reset  = "$e[0m"
$sep    = "$grey | $reset"

# --- Color picker by percentage ---
function Get-PctColor($val) {
    if ($null -eq $val) { return $grey }
    if ($val -ge 95) { return $red }
    if ($val -ge 80) { return $orange }
    if ($val -ge 50) { return $yellow }
    return $grey
}

# --- Directory (replace home with ~, truncate if too long) ---
$home_path = $env:USERPROFILE.Replace('\', '/')
$cwd_norm = if ($cwd) { $cwd.Replace('\', '/') } else { "" }
$dir = if ($cwd_norm -and $cwd_norm.StartsWith($home_path)) {
    "~" + $cwd_norm.Substring($home_path.Length)
} else { $cwd_norm }
if ($dir.Length -gt 40) {
    $parts = $dir.TrimStart('/').Split('/')
    $last3 = $parts[-3..-1] -join '/'
    $dir = "~/…/$last3"
}

# --- Git branch + dirty indicator ---
$git_info = "(no git)"
try {
    $branch = git -C $cwd symbolic-ref --short HEAD 2>$null
    if (-not $branch) { $branch = git -C $cwd rev-parse --short HEAD 2>$null }
    if ($branch) {
        $dirty = if (git -C $cwd status --porcelain 2>$null) { "*" } else { "" }
        $git_info = "$branch$dirty"
    }
} catch {}

# --- Model + effort + fast mode ---
$model_str = $model
if ($effort) { $model_str += " $effort" }
if ($fast_mode) { $model_str += " " + [char]::ConvertFromUtf32(0x26A1) }

# --- Context, weekly rate limit + reset time ---
$ctx_str = if ($null -ne $pct) { "ctx $pct%" } else { "ctx --%" }
$r7d_str = if ($null -ne $rate_7d) { "7d: $rate_7d%" } else { "7d: --%" }
if ($null -ne $rate_7d -and $null -ne $reset_7d) {
    $reset_str = [DateTimeOffset]::FromUnixTimeSeconds([long]$reset_7d).LocalDateTime.ToString("MM-dd HH:mm")
    $r7d_str += " " + [char]0x21BB + " " + $reset_str
}

$ctx_color = Get-PctColor $pct
$r7d_color = Get-PctColor $rate_7d

# --- Prompt cache: minutes until the cached prefix goes cold ---
$cache_seg = ""
if ($null -ne $cache) {
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    if ($cache.warm -eq $true -and $null -ne $cache.expires_at -and [long]$cache.expires_at -gt $now) {
        $mins = [math]::Ceiling(([long]$cache.expires_at - $now) / 60)
        $cache_seg = "${sep}${green}cache ${mins}m${reset}"
    } else {
        $cache_seg = "${sep}${grey}cache cold${reset}"
    }
}

# --- Date and time ---
$datetime_str = Get-Date -Format "MM-dd HH:mm"

# Line 1: [session name · ] dir - branch
$session_prefix = if ($session_name) { "${grey}$session_name $([char]0x00B7) ${reset}" } else { "" }
Write-Host "${session_prefix}${blue}$dir - $git_info${reset}"
# Line 2: model effort | 7d: XX% ↻reset | ctx XX% | cache Nm | datetime
Write-Host "${grey}${model_str}${sep}${r7d_color}${r7d_str}${reset}${sep}${ctx_color}${ctx_str}${reset}${cache_seg}${sep}${grey}${datetime_str}${reset}"
