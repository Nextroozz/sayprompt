#!/bin/zsh
# sayprompt-process.sh — transcribe the last recording and (optionally) rewrite it as a clean prompt.
# Usage: sayprompt-process.sh [prompt|raw] [audio.wav]
# Prints the result on stdout. Exit code 1 + message on stderr if nothing was heard.

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
export LC_NUMERIC=C   # dot decimals, whatever the Mac's language

SAYPROMPT_HOME="${SAYPROMPT_HOME:-$HOME/.sayprompt}"
CONFIG="$SAYPROMPT_HOME/config.sh"

# ── Defaults (override them in ~/.sayprompt/config.sh) ──────────────────
LLM_MODEL="gemma3:12b"
WHISPER_MODEL="$HOME/.sayprompt/models/ggml-large-v3-turbo.bin"
LANGUAGE="auto"                      # auto | fr | en | es | de | …
SYSTEM_PROMPT_FILE="$SAYPROMPT_HOME/system-prompt.txt"
[[ -f "$CONFIG" ]] && source "$CONFIG"

MODE="${1:-prompt}"
AUDIO="${2:-$SAYPROMPT_HOME/last.wav}"

[[ -s "$AUDIO" ]] || { echo "No audio recorded" >&2; exit 1; }

# Audio guards: too short, or muted microphone
DURATION="$(soxi -D "$AUDIO" 2>/dev/null || echo 0)"
(( DURATION < 1.0 )) && { echo "Too short — speak for at least a second" >&2; exit 1; }
PEAK="$(sox "$AUDIO" -n stat 2>&1 | awk '/Maximum amplitude/{print $3}')"
(( ${PEAK:-0} < 0.001 )) && { echo "Microphone is silent — allow Hammerspoon in Settings › Privacy › Microphone" >&2; exit 1; }

# 1. Speech → text (whisper.cpp, Metal-accelerated on Apple Silicon)
TEXT="$(whisper-cli -m "$WHISPER_MODEL" -l "$LANGUAGE" -nt -np -f "$AUDIO" 2>/dev/null \
        | sed 's/^ *//' | tr '\n' ' ' | sed 's/ *$//')"

# Whisper prints markers like "[BLANK_AUDIO]" and hallucinates stock phrases on silence
USEFUL="$(print -r -- "$TEXT" | sed -E 's/\[[^]]*\]//g; s/\([^)]*\)//g' \
  | sed -E "s/[Ss]ous-titr[^.!?]*[.!?]?//g; s/[Mm]erci d'avoir regard[ée][^.!?]*[.!?]?//g; s/[Aa]bonnez-vous[^.!?]*[.!?]?//g; s/[Tt]hank(s| you) for watching[^.!?]*[.!?]?//g; s/[^ ]*amara\.org[^ ]*//g" \
  | tr -d '[:space:][:punct:]')"
(( ${#USEFUL} < 4 )) && { echo "Nothing heard" >&2; exit 1; }

if [[ "$MODE" == "raw" ]]; then
  print -rn -- "$TEXT"
  exit 0
fi

# 2. Text → clean prompt (local LLM through Ollama)
SYSTEM_PROMPT="$(cat "$SYSTEM_PROMPT_FILE" 2>/dev/null)"
FULL_PROMPT="$SYSTEM_PROMPT

Dictation:
\"\"\"
$TEXT
\"\"\""

RESULT="$(ollama run "$LLM_MODEL" "$FULL_PROMPT" 2>/dev/null)"

# Strip code fences / surrounding quotes some models add anyway
RESULT="$(print -r -- "$RESULT" | sed -E '/^```[a-zA-Z]*$/d' | sed -E '1s/^["«“ ]+//; $s/["»” ]+$//')"

if [[ "$(print -r -- "$RESULT" | tr -d '[:space:]')" == "EMPTY" ]]; then
  echo "Nothing understandable" >&2; exit 1
fi

if [[ -z "${RESULT//[[:space:]]/}" ]]; then
  # Ollama not running or model missing → fall back to the raw transcript
  print -rn -- "$TEXT"
  exit 0
fi

print -rn -- "$RESULT"
