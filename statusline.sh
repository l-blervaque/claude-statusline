#!/usr/bin/env bash
# ~/.claude/statusline.sh
# Claude Code status line — powerline style, Nerd Font glyphs
# Layout:  ✻ Model · effort   branch !N ?N ⇡N          ◔ ctx%  HH:MM
# Input: JSON from stdin (Claude Code statusLine protocol)

export LC_ALL=en_US.UTF-8

input=$(cat)

# ── Palette ──────────────────────────────────────────────────────────────────
reset=$'\033[0m'
SEG1_RGB="235;77;75"   # model block bg, truecolor R;G;B (overridden per model)
SEG1_FG=16             # model block text (dark, on colored bg)
GIT_FG=114    # green — branch text
MOD_FG=220    # yellow — !N modified
UNT_FG=81     # cyan — ?N untracked
STG_FG=114    # green — +N staged
AB_FG=176     # magenta — ⇡⇣ ahead/behind
SEP_FG=240    # dim grey — thin chevron separator
dim=$'\033[2m'

# ── Nerd Font glyphs (hex-escaped UTF-8, immune to copy/paste loss) ─────────
PL=$'\xee\x82\xb0'      #  powerline right arrow   U+E0B0
THIN=$'\xee\x82\xb1'    #  thin powerline chevron  U+E0B1
THINL=$'\xee\x82\xb3'   #  thin chevron (left)     U+E0B3
MDL=$'\xf3\xb0\xad\x86'  # 󰭆 model icon             U+F0B46
GIT=$'\xef\x84\x93'     #  git logo                U+F113
GBR=$'\xee\x9c\xa5'     #  branch                  U+E725
CLK=$'\xef\x80\x97'     #  clock                   U+F017
GAUGE=$'\xf3\xb1\x9e\x8f'   # 󱞏 context gauge          U+F178F
HG=$'\xef\x89\x92'      #  usage / 5h quota        U+F252

# ── Extract fields ───────────────────────────────────────────────────────────
model_name=$(echo "$input" | jq -r '.model.display_name // empty')
effort=$(echo "$input" | jq -r '.effort.level // empty')
cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
usage_5h=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')

if [ -z "$effort" ] && [ -f "$HOME/.claude/settings.json" ]; then
  effort=$(jq -r '.effortLevel // empty' "$HOME/.claude/settings.json" 2>/dev/null)
fi

# ── Model color (block background, truecolor) ────────────────────────────────
case "$model_name" in
  *[Hh]aiku*)  SEG1_RGB="246;229;141" ;;  # #F6E58D pale yellow
  *[Ss]onnet*) SEG1_RGB="249;202;36"  ;;  # #F9CA24 vivid yellow
  *[Oo]pus*)   SEG1_RGB="240;147;43"  ;;  # #F0932B orange
  *[Ff]able*|*[Mm]ythos*) SEG1_RGB="235;77;75" ;;  # #EB4D4B coral
  # #C0392B (192;57;43) reserved for a future model
esac

seg1=$'\033[48;2;'${SEG1_RGB}$'m\033[38;5;'${SEG1_FG}$'m'
# closing cap: filled arrow in the block's color, then back to default bg
seg1_cap=$reset$'\033[38;2;'${SEG1_RGB}$'m'${PL}$reset
git_c=$'\033[38;5;'${GIT_FG}$'m'
sep=$'\033[38;5;'${SEP_FG}$'m'"${THIN} "$reset    # dim thin chevron (right)
sepl=$'\033[38;5;'${SEP_FG}$'m'"${THINL} "$reset  # dim thin chevron (left)

# ── Effort → battery-style gauge (5 slots) ───────────────────────────────────
effort_gauge=""
if [ -n "$effort" ]; then
  case "$effort" in
    low)            filled=1 ;;
    med*)           filled=2 ;;
    xhig*|extra*)   filled=4 ;;
    hig*)           filled=3 ;;
    max*)           filled=5 ;;
    *)              filled=0 ;;
  esac
  if [ "$filled" -gt 0 ]; then
    for i in 1 2 3 4 5; do
      if [ "$i" -le "$filled" ]; then effort_gauge+="▰"; else effort_gauge+="▱"; fi
    done
  else
    effort_gauge="$effort"
  fi
fi

# ── Git info ─────────────────────────────────────────────────────────────────
branch="" ; git_extra="" ; git_extra_c=""
if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  gstatus=$(git -C "$cwd" --no-optional-locks status --porcelain=v1 -b 2>/dev/null)
  if [ -n "$gstatus" ]; then
    bline=$(printf '%s\n' "$gstatus" | head -1)
    branch=$(printf '%s' "$bline" | sed -E 's/^## ([^.[:space:]]+).*/\1/')
    [ "$branch" = "## HEAD (no branch)" ] && branch=$(git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
    ahead=$(printf '%s' "$bline" | grep -oE 'ahead [0-9]+' | grep -oE '[0-9]+')
    behind=$(printf '%s' "$bline" | grep -oE 'behind [0-9]+' | grep -oE '[0-9]+')
    body=$(printf '%s\n' "$gstatus" | tail -n +2)
    staged=$(printf '%s\n' "$body" | grep -c '^[MADRC]')
    modified=$(printf '%s\n' "$body" | grep -c '^.[MD]')
    untracked=$(printf '%s\n' "$body" | grep -c '^??')
    git_extra_c=""
    [ "$staged" -gt 0 ]    && { git_extra+=" +$staged";    git_extra_c+=$' \033[38;5;'${STG_FG}$'m+'$staged; }
    [ "$modified" -gt 0 ]  && { git_extra+=" !$modified";  git_extra_c+=$' \033[38;5;'${MOD_FG}$'m!'$modified; }
    [ "$untracked" -gt 0 ] && { git_extra+=" ?$untracked"; git_extra_c+=$' \033[38;5;'${UNT_FG}$'m?'$untracked; }
    [ -n "$ahead" ]  && { git_extra+=" ⇡$ahead";  git_extra_c+=$' \033[38;5;'${AB_FG}$'m⇡'$ahead; }
    [ -n "$behind" ] && { git_extra+=" ⇣$behind"; git_extra_c+=$' \033[38;5;'${AB_FG}$'m⇣'$behind; }
  fi
fi

# ── Last activity ────────────────────────────────────────────────────────────
last_activity=""
if [ -n "$transcript" ] && [ -f "$transcript" ]; then
  last_activity=$(stat -f "%Sm" -t "%H:%M" "$transcript" 2>/dev/null)
  [ -z "$last_activity" ] && last_activity=$(stat --format="%y" "$transcript" 2>/dev/null | cut -c12-16)
fi
[ -z "$last_activity" ] && last_activity=$(date +%H:%M)

# ── Left: model = colored block, git = flat colored text ─────────────────────
left="" ; left_plain=""

if [ -n "$model_name" ]; then
  mlabel=" ${MDL}  $model_name"
  [ -n "$effort_gauge" ] && mlabel+=" $effort_gauge"
  mlabel+=" "
  left+="${seg1}${mlabel}${seg1_cap}"
  left_plain+="${mlabel}${PL}"
fi

if [ -n "$branch" ]; then
  glabel_c="${git_c}${GIT} ${GBR} $branch${reset}${git_extra_c}${reset}"
  glabel_plain="${GIT} ${GBR} $branch$git_extra"
  [ -n "$left" ] && { left+=" "; left_plain+=" "; }
  left+="$glabel_c"
  left_plain+="$glabel_plain"
fi

# ── Right: usage (5h quota) + ctx + last activity ────────────────────────────
right="" ; right_plain=""

if [ -n "$usage_5h" ]; then
  u_int=$(printf "%.0f" "$usage_5h" 2>/dev/null)
  if [ -n "$u_int" ]; then
    if   [ "$u_int" -ge 75 ]; then u_color=$'\033[38;5;203m'   # red
    elif [ "$u_int" -ge 50 ]; then u_color=$'\033[38;5;220m'   # yellow
    else                           u_color=$'\033[38;5;114m'   # green
    fi
    u_str="${HG} ${u_int}%"
    right+="${u_color}${u_str}${reset}"
    right_plain+="${u_str}"
  fi
fi

if [ -n "$used_pct" ]; then
  pct_int=$(printf "%.0f" "$used_pct" 2>/dev/null)
  if [ -n "$pct_int" ]; then
    if   [ "$pct_int" -ge 75 ]; then ctx_color=$'\033[38;5;203m'   # red
    elif [ "$pct_int" -ge 50 ]; then ctx_color=$'\033[38;5;220m'   # yellow
    else                             ctx_color=$'\033[38;5;114m'   # green
    fi
    ctx_str="${GAUGE} ${pct_int}%"
    [ -n "$right" ] && { right+=" $sepl"; right_plain+=" ${THINL} "; }
    right+="${ctx_color}${ctx_str}${reset}"
    right_plain+="${ctx_str}"
  fi
fi

time_str="${CLK} $last_activity"
[ -n "$right" ] && { right+=" $sepl"; right_plain+=" ${THINL} "; }
right+=$'\033[38;5;110m'"${time_str}${reset}"   # soft blue
right_plain+="$time_str"

# ── Terminal width (no tty on stdin → ask /dev/tty) ─────────────────────────
# No controlling tty here — walk up the process tree to find the tty the
# Claude Code process is attached to, and ask it for its live size.
find_tty() {
  local pid=$$ t
  while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
    t=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
    if [ -n "$t" ] && [ "$t" != "??" ]; then printf '/dev/%s' "$t"; return 0; fi
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
  done
  return 1
}

cols=""
ttydev=$(find_tty)
if [ -n "$ttydev" ] && [ -r "$ttydev" ]; then
  cols=$( { stty size <"$ttydev" | awk '{print $2}'; } 2>/dev/null )
fi
[ -z "$cols" ] && cols="${COLUMNS:-120}"

MARGIN=3  # Claude Code's status line area is slightly narrower than the terminal
pad=$(( cols - MARGIN - ${#left_plain} - ${#right_plain} ))
[ "$pad" -lt 1 ] && pad=1

printf '%s%*s%s\n' "$left" "$pad" "" "$right"
