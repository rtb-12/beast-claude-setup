#!/usr/bin/env bash
# Claude Code status line — responsive, emoji-flavoured
#   Wide  (>=100): 📁 dir 🌿 branch · 🤖 Model  🧠 [████░░░░░░░░░░░░░░░░] 62% · 200K · 💰 $0.42
#   Medium (60-99): 📁 dir 🌿 branch · 🤖 Model 🧠 [██████░░░░] 62% · 💰 $0.42
#   Narrow  (<60):  📁 dir 🌿 branch · 🤖 Model · 62% · 💰 $0.42
#   Fallback:       📁 dir 🌿 branch

export LC_ALL=${LC_ALL:-en_US.UTF-8}

input=$(cat)

# ---------------------------------------------------------------------------
# 0. Terminal width
# ---------------------------------------------------------------------------
# Prefer width from Claude Code JSON input (populated even in non-tty subprocesses).
# Fall back to $COLUMNS, then tput cols. If still empty/non-numeric, use 200 so
# we render the wide tier rather than collapsing to emergency on a wide terminal.
cols=$(printf '%s' "$input" | jq -r '.terminal.width // .screen.width // .columns // empty' 2>/dev/null)
[ -z "$cols" ] && cols=${COLUMNS:-$(tput cols 2>/dev/null)}
case "$cols" in ''|*[!0-9]*) cols=200 ;; esac

# ---------------------------------------------------------------------------
# 1. Working directory (basename) + git branch
# ---------------------------------------------------------------------------
raw_cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""')
[ -z "$raw_cwd" ] && raw_cwd="$PWD"
dir_name=$(basename "$raw_cwd")

branch=$(git -C "$raw_cwd" rev-parse --abbrev-ref HEAD 2>/dev/null)
if [ "$branch" = "HEAD" ]; then
  # Detached HEAD — show short SHA
  branch=$(git -C "$raw_cwd" rev-parse --short HEAD 2>/dev/null)
fi

# ---------------------------------------------------------------------------
# 2. Model display name (full and short — strip leading "Claude ")
# ---------------------------------------------------------------------------
model_full=$(echo "$input" | jq -r '.model.display_name // "--"')
model_short="${model_full#Claude }"

# ---------------------------------------------------------------------------
# 3. Progress bar + context usage percentage
# ---------------------------------------------------------------------------
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

if [ -n "$used" ]; then
  # Wide bar: 20 chars
  filled20=$(printf "%.0f" "$(echo "$used * 20 / 100" | bc -l 2>/dev/null || echo "0")")
  [ "$filled20" -gt 20 ] 2>/dev/null && filled20=20
  [ "$filled20" -lt 0  ] 2>/dev/null && filled20=0
  empty20=$((20 - filled20))
  bar20=""
  for i in $(seq 1 "$filled20" 2>/dev/null); do bar20="${bar20}█"; done
  for i in $(seq 1 "$empty20"  2>/dev/null); do bar20="${bar20}░"; done

  # Medium bar: 10 chars
  filled10=$(printf "%.0f" "$(echo "$used * 10 / 100" | bc -l 2>/dev/null || echo "0")")
  [ "$filled10" -gt 10 ] 2>/dev/null && filled10=10
  [ "$filled10" -lt 0  ] 2>/dev/null && filled10=0
  empty10=$((10 - filled10))
  bar10=""
  for i in $(seq 1 "$filled10" 2>/dev/null); do bar10="${bar10}█"; done
  for i in $(seq 1 "$empty10"  2>/dev/null); do bar10="${bar10}░"; done

  pct=$(printf "%.0f%%" "$used")
else
  bar20="░░░░░░░░░░░░░░░░░░░░"
  bar10="░░░░░░░░░░"
  pct="--%"
fi

# ---------------------------------------------------------------------------
# 4. Context window size (derived from model id)
# ---------------------------------------------------------------------------
model_id=$(echo "$input" | jq -r '.model.id // ""')

ctx_size="200K"  # safe default
if echo "$model_id" | grep -qi '1m'; then
  ctx_size="1M"
elif echo "$model_id" | grep -qiE 'opus-4|sonnet-4|haiku-4'; then
  ctx_size="200K"
fi

# ---------------------------------------------------------------------------
# 5. Session cost
# ---------------------------------------------------------------------------
cost_raw=$(echo "$input" | jq -r '
  if   .cost_usd            != null then .cost_usd
  elif .total_cost_usd      != null then .total_cost_usd
  elif .session_cost_usd    != null then .session_cost_usd
  else null
  end' 2>/dev/null)

if [ -z "$cost_raw" ] || [ "$cost_raw" = "null" ]; then
  transcript=$(echo "$input" | jq -r '.transcript_path // ""')

  if [ -n "$transcript" ] && [ -f "$transcript" ]; then
    totals=$(jq -r '
      select(.type == "assistant" or .role == "assistant")
      | .usage // .message.usage // {}
      | [
          (.input_tokens              // 0),
          (.output_tokens             // 0),
          (.cache_creation_input_tokens // 0),
          (.cache_read_input_tokens   // 0)
        ]
      | @tsv
    ' "$transcript" 2>/dev/null | awk '{
        in_tok   += $1
        out_tok  += $2
        cw_tok   += $3
        cr_tok   += $4
    } END { print in_tok, out_tok, cw_tok, cr_tok }')

    in_tok=$(echo "$totals"  | awk '{print $1}')
    out_tok=$(echo "$totals" | awk '{print $2}')
    cw_tok=$(echo "$totals"  | awk '{print $3}')
    cr_tok=$(echo "$totals"  | awk '{print $4}')

    if echo "$model_id" | grep -qi 'opus-4'; then
      price_in=15; price_out=75
    elif echo "$model_id" | grep -qi 'sonnet-4'; then
      price_in=3;  price_out=15
    elif echo "$model_id" | grep -qi 'haiku-4'; then
      price_in=1;  price_out=5
    else
      price_in=3;  price_out=15
    fi

    cost_raw=$(awk -v in_t="$in_tok" -v out_t="$out_tok" \
                   -v cw_t="$cw_tok" -v cr_t="$cr_tok"  \
                   -v pi="$price_in" -v po="$price_out"  '
      BEGIN {
        cost = (in_t  * pi / 1000000)        \
             + (out_t * po / 1000000)        \
             + (cw_t  * pi * 1.25 / 1000000) \
             + (cr_t  * pi * 0.10 / 1000000)
        printf "%.6f", cost
      }')
  fi
fi

if [ -n "$cost_raw" ] && [ "$cost_raw" != "null" ]; then
  cost_str=$(printf '$%.2f' "$cost_raw")
else
  cost_str='$--'
fi

# ---------------------------------------------------------------------------
# 6. Build the tier strings and pick the right one by column count alone.
#    No visible-length measurement — trust $cols directly.
# ---------------------------------------------------------------------------

# Shared location block (used in all tiers)
if [ -n "$branch" ]; then
  loc="📁 ${dir_name} 🌿 ${branch}"
else
  loc="📁 ${dir_name}"
fi

# --- Wide tier (>=100 cols) ---
wide="📁 ${dir_name}"
[ -n "$branch" ] && wide="${wide} 🌿 ${branch}"
wide="${wide} · 🤖 ${model_full}  🧠 [${bar20}] ${pct} · ${ctx_size} · 💰 ${cost_str}"

# --- Medium tier (60-99 cols) ---
medium="📁 ${dir_name}"
[ -n "$branch" ] && medium="${medium} 🌿 ${branch}"
medium="${medium} · 🤖 ${model_short} 🧠 [${bar10}] ${pct} · 💰 ${cost_str}"

# --- Narrow tier (30-59 cols) ---
narrow="📁 ${dir_name}"
[ -n "$branch" ] && narrow="${narrow} 🌿 ${branch}"
narrow="${narrow} · 🤖 ${model_short} · ${pct} · 💰 ${cost_str}"

# --- Emergency fallback (<30 cols) ---
fallback="$loc"

# Select tier purely by column count — no fit-check loop
if   [ "$cols" -ge 100 ]; then
  printf '%s' "$wide"
elif [ "$cols" -ge 60 ]; then
  printf '%s' "$medium"
elif [ "$cols" -ge 30 ]; then
  printf '%s' "$narrow"
else
  printf '%s' "$fallback"
fi
