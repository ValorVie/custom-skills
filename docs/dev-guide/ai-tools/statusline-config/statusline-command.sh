#!/usr/bin/env bash
# Claude Code status line - Pure/p10k style
# Line 1: session-name · ~/dir - main*
# Line 2: Opus 5.5 xhigh ⚡ | 7d: 15% ↻ 11-05 00:00 | ctx 42% | cache 38m | 03-21 13:19
# Claude Code no longer sends the 5-hour window, so only the weekly limit is shown.

input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""')
model=$(echo "$input" | jq -r '.model.display_name // ""')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
rate_7d=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')
# One jq call for the remaining fields; \x1f (unit separator) keeps empty fields in place.
# cache_warm is "true"/"false", or empty when prompt_cache is absent ("// empty" would drop false).
IFS=$'\x1f' read -r reset_7d session_name effort fast_mode cache_warm cache_expires < <(
  echo "$input" | jq -r '[
    (.rate_limits.seven_day.resets_at // ""),
    (.session_name // ""),
    (.effort.level // ""),
    (.fast_mode // false),
    (if .prompt_cache then (.prompt_cache.warm | tostring) else "" end),
    (.prompt_cache.expires_at // "")
  ] | map(tostring) | join("\u001f")'
)

# Colors (ANSI)
blue='\033[38;5;117m'
grey='\033[38;5;242m'
green='\033[38;5;114m'
yellow='\033[38;5;220m'
orange='\033[38;5;208m'
red='\033[38;5;196m'
reset='\033[0m'
sep="${grey} | ${reset}"

# --- Color picker by percentage ---
pct_color() {
  local val="$1"
  if [ -z "$val" ]; then echo "$grey"; return; fi
  if [ "$val" -ge 95 ]; then echo "$red"
  elif [ "$val" -ge 80 ]; then echo "$orange"
  elif [ "$val" -ge 50 ]; then echo "$yellow"
  else echo "$grey"
  fi
}

# --- Directory (truncate if too long) ---
# Normalize Windows paths: C:/Users/... -> /c/Users/... for $HOME comparison
norm_cwd=$(echo "$cwd" | sed -E 's|^([A-Z]):|/\L\1|')
dir="${norm_cwd/#"$HOME"/\~}"
max_dir_len=40
if [ ${#dir} -gt $max_dir_len ]; then
  last3=$(echo "$dir" | awk -F'/' '{print $(NF-2)"/"$(NF-1)"/"$NF}')
  dir="~/…/${last3}"
fi

# --- Git branch + dirty indicator ---
git_info="(no git)"
if git_branch=$(git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" rev-parse --short HEAD 2>/dev/null); then
  dirty=""
  if ! git -C "$cwd" diff --quiet 2>/dev/null || ! git -C "$cwd" diff --cached --quiet 2>/dev/null; then
    dirty="*"
  elif git -C "$cwd" ls-files --others --exclude-standard --error-unmatch . >/dev/null 2>&1; then
    dirty="*"
  fi
  git_info="${git_branch}${dirty}"
fi

# --- Context usage ---
if [ -n "$used_pct" ]; then
  ctx_int=${used_pct%.*}
  ctx_str="ctx ${ctx_int}%"
else
  ctx_str="ctx --%"
  ctx_int=""
fi

# --- Model + effort + fast mode ---
model_str="$model"
[ -n "$effort" ] && model_str="${model_str} ${effort}"
[ "$fast_mode" = "true" ] && model_str="${model_str} ⚡"

# Epoch seconds -> "MM-DD HH:MM" (GNU date first, then BSD/macOS date)
fmt_epoch() {
  date -d "@$1" +"%m-%d %H:%M" 2>/dev/null || date -r "$1" +"%m-%d %H:%M" 2>/dev/null
}

# --- Weekly rate limit + reset time ---
if [ -n "$rate_7d" ]; then
  r7d_int=${rate_7d%.*}
  r7d_str="7d: ${r7d_int}%"
  if [ -n "$reset_7d" ] && reset_str=$(fmt_epoch "${reset_7d%.*}"); then
    r7d_str="${r7d_str} ↻ ${reset_str}"
  fi
else
  r7d_str="7d: --%"
  r7d_int=""
fi

# --- Prompt cache: minutes until the cached prefix goes cold ---
cache_str=""
cache_color="$grey"
if [ -n "$cache_warm" ]; then
  now=$(date +%s)
  if [ "$cache_warm" = "true" ] && [ -n "$cache_expires" ] && [ "${cache_expires%.*}" -gt "$now" ]; then
    cache_str="cache $(( (${cache_expires%.*} - now + 59) / 60 ))m"
    cache_color="$green"
  else
    cache_str="cache cold"
  fi
fi

# --- Date and time ---
datetime_str=$(date +"%m-%d %H:%M")

# --- Output ---
# Line 1: [session name · ] dir - branch
if [ -n "$session_name" ]; then
  printf "${grey}%s · ${reset}${blue}%s - %s${reset}\n" "$session_name" "$dir" "$git_info"
else
  printf "${blue}%s - %s${reset}\n" "$dir" "$git_info"
fi

# Line 2: model effort | 7d: XX% ↻reset | ctx XX% | cache Nm | datetime
ctx_color=$(pct_color "$ctx_int")
r7d_color=$(pct_color "$r7d_int")

cache_seg=""
[ -n "$cache_str" ] && cache_seg="${sep}${cache_color}${cache_str}${reset}"

printf "${grey}%s${sep}${r7d_color}%s${reset}${sep}${ctx_color}%s${reset}%b${sep}${grey}%s${reset}\n" \
  "$model_str" \
  "$r7d_str" \
  "$ctx_str" \
  "$cache_seg" \
  "$datetime_str"
