#!/usr/bin/env bash
# Claude Code statusline styled like lualine. Colors come from the active
# theme's ~/.claude/statusline-colors.sh (themes/<name>/claude).
# Layout:  A model | B git | C directory ............ cost | context%
# Claude Code sends session JSON on stdin; see https://code.claude.com/docs/en/statusline

E=$'\e'
BRANCH=$'\ue0a0'  # 

IFS=$'\x1f' read -r model cwd ctx cost < <(
  jq -r '[
    .model.display_name // "Claude",
    .workspace.current_dir // .cwd // "",
    (.context_window.used_percentage // "" | tostring),
    (.cost.total_cost_usd // 0 | tostring)
  ] | join("\u001f")'
)

if ! source "$HOME/.claude/statusline-colors.sh" 2>/dev/null; then
  echo "$model  ${cwd/#$HOME/\~}"  # no theme installed: plain, uncolored
  exit
fi
SEP_L=$SL_SEP_L SEP_R=$SL_SEP_R

# --- Model color (section A) --------------------------------------------------------------
case ${model,,} in
  *opus*)   M=$SL_MODEL_OPUS ;;
  *sonnet*) M=$SL_MODEL_SONNET ;;
  *haiku*)  M=$SL_MODEL_HAIKU ;;
  *fable*)  M=$SL_MODEL_FABLE ;;
  *)        M=$SL_MODEL_OTHER ;;
esac

# --- Context %: gradient low -> mid -> high ---------------------------------
mix() {  # from to t(0-100) -> sets $mixed
  local IFS=';' a b; read -r -a a <<<"$1"; read -r -a b <<<"$2"
  mixed="$(( a[0] + (b[0]-a[0])*$3/100 ));$(( a[1] + (b[1]-a[1])*$3/100 ));$(( a[2] + (b[2]-a[2])*$3/100 ))"
}
if [[ -n $ctx ]]; then
  printf -v ctx '%.0f' "$ctx"
  (( ctx > 100 )) && ctx=100
  if (( ctx <= 50 )); then mix "$SL_CTX_LOW" "$SL_CTX_MID" $(( ctx * 2 ))
  else mix "$SL_CTX_MID" "$SL_CTX_HIGH" $(( (ctx - 50) * 2 )); fi
  Z=$mixed ctx="${ctx}%"
else
  Z=$SL_CTX_LOW ctx="--%"
fi

printf -v cost '$%.2f' "$cost"
dir=${cwd/#$HOME/\~}

# --- Git: branch and uncommitted line changes ----------------------------------
git_text=""
if branch=$(git -C "$cwd" --no-optional-locks branch --show-current 2>/dev/null) && [[ -n $branch ]]; then
  read -r add del < <(git -C "$cwd" --no-optional-locks diff --numstat HEAD 2>/dev/null |
    awk '{a+=$1; d+=$2} END {print a+0, d+0}')
  git_text="$BRANCH $branch"
  (( add )) && git_text+=" +$add"
  (( del )) && git_text+=" -$del"
fi

# --- Render ----------------------------------------------------------------------
# Segments are "bg|fg|bold|text". L/R hold colored output; Lw/Rw plain text for width.
left_segs=("$M|$SL_ACCENT_FG|1|$model")
[[ -n $git_text ]] && left_segs+=("$SL_SEG_BG|$SL_SEG_FG|0|$git_text")
right_segs=("$SL_SEG_BG|$SL_SEG_FG|0|$cost" "$Z|$SL_ACCENT_FG|1|$ctx")

L="" Lw="" R="" Rw=""
for i in "${!left_segs[@]}"; do
  IFS='|' read -r bg fg bold text <<<"${left_segs[i]}"
  next=$SL_BAR_BG; (( i + 1 < ${#left_segs[@]} )) && next=${left_segs[i+1]%%|*}
  b=""; (( bold )) && b="${E}[1m"
  L+="${E}[48;2;${bg}m${E}[38;2;${fg}m${b} ${text} ${E}[22m${E}[48;2;${next}m${E}[38;2;${bg}m${SEP_L}"
  Lw+=" ${text} ${SEP_L}"
done
L+="${E}[38;2;${SL_BAR_FG}m ${dir} "; Lw+=" ${dir} "

prev=$SL_BAR_BG
for seg in "${right_segs[@]}"; do
  IFS='|' read -r bg fg bold text <<<"$seg"
  b=""; (( bold )) && b="${E}[1m"
  R+="${E}[48;2;${prev}m${E}[38;2;${bg}m${SEP_R}${E}[48;2;${bg}m${E}[38;2;${fg}m${b} ${text} ${E}[22m"
  Rw+="${SEP_R} ${text} "
  prev=$bg
done

# Fill the middle with section C's background so the bar spans the width.
pad=1
(( ${COLUMNS:-0} - 4 - ${#Lw} - ${#Rw} > 1 )) && pad=$(( COLUMNS - 4 - ${#Lw} - ${#Rw} ))
printf -v space '%*s' "$pad" ''

printf '%s%s%s%s%s[0m\n' "$L" "${E}[48;2;${SL_BAR_BG}m" "$space" "$R" "$E"
