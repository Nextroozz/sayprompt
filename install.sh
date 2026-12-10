#!/bin/zsh
# ════════════════════════════════════════════════════════════════════════
#  SayPrompt installer — macOS on Apple Silicon
#
#  One-liner:
#    curl -fsSL https://raw.githubusercontent.com/Nextroozz/sayprompt/main/install.sh | zsh
#  or, from a clone:
#    zsh install.sh
#
#  Options:  --model <ollama-model>   force the rewrite model (default: picked from your RAM)
#
#  Safe to run again: it updates SayPrompt and keeps your settings.
# ════════════════════════════════════════════════════════════════════════
set -e

REPO_RAW="https://raw.githubusercontent.com/Nextroozz/sayprompt/main"
HOME_DIR="$HOME/.sayprompt"
WHISPER_FILE="ggml-large-v3-turbo.bin"
WHISPER_URL="https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$WHISPER_FILE"

ok()   { print -P "%F{green}✔%f $1"; }
step() { print -P "\n%F{cyan}➜%f %B$1%b"; }
warn() { print -P "%F{yellow}⚠ $1%f"; }
die()  { print -P "%F{red}✖ $1%f"; exit 1; }

# ── Options ────────────────────────────────────────────────────────────
LLM_MODEL=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --model) LLM_MODEL="$2"; shift 2 ;;
    *) die "Unknown option: $1" ;;
  esac
done

print -P "\n%B🎙  SayPrompt — speak, get a clean prompt.%b"

# ── 0. Checks ──────────────────────────────────────────────────────────
[[ "$(uname -s)" == "Darwin" ]] || die "SayPrompt only runs on macOS."
[[ "$(uname -m)" == "arm64" ]]  || die "SayPrompt needs an Apple Silicon Mac (M1 or later)."

RAM_GB=$(( $(sysctl -n hw.memsize) / 1073741824 ))
if [[ -z "$LLM_MODEL" ]]; then
  if (( RAM_GB >= 16 )); then LLM_MODEL="gemma3:12b"; else LLM_MODEL="gemma3:4b"; fi
fi
NEEDED_GB=$([[ "$LLM_MODEL" == "gemma3:4b" ]] && echo 6 || echo 12)
FREE_GB=$(df -g "$HOME" | awk 'NR==2{print $4}')
(( FREE_GB >= NEEDED_GB )) || die "Only ${FREE_GB} GB free, ~${NEEDED_GB} GB needed for the models."
ok "Mac with ${RAM_GB} GB RAM → rewrite model: $LLM_MODEL"

# Where are the source files? (clone, or download them for the curl | zsh install)
SCRIPT_DIR="${0:A:h}"
if [[ -f "$SCRIPT_DIR/src/sayprompt.lua" ]]; then
  SRC="$SCRIPT_DIR/src"
else
  SRC="$(mktemp -d)"
  for f in sayprompt.lua sayprompt-process.sh system-prompt.txt; do
    curl -fsSL "$REPO_RAW/src/$f" -o "$SRC/$f" || die "Could not download $f"
  done
  curl -fsSL "$REPO_RAW/config.example.sh" -o "$SRC/config.example.sh" || die "Could not download config"
fi
[[ -f "$SRC/config.example.sh" ]] || cp "$SCRIPT_DIR/config.example.sh" "$SRC/config.example.sh" 2>/dev/null || true

# ── 1. Homebrew ────────────────────────────────────────────────────────
step "Homebrew"
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  warn "Installing Homebrew (your Mac password will be asked)…"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
ok "Homebrew ready"

# ── 2. Tools ───────────────────────────────────────────────────────────
step "Tools: whisper.cpp, sox, Ollama, Hammerspoon"
brew install whisper-cpp sox ollama >/dev/null
brew list --cask hammerspoon >/dev/null 2>&1 || brew install --cask hammerspoon >/dev/null
ok "Tools installed"

# ── 3. Speech-to-text model ────────────────────────────────────────────
step "Whisper model (large-v3-turbo, ~1.6 GB)"
mkdir -p "$HOME_DIR/models"
TARGET="$HOME_DIR/models/$WHISPER_FILE"
if [[ ! -s "$TARGET" && -s "$HOME/.whisper/$WHISPER_FILE" ]]; then
  cp "$HOME/.whisper/$WHISPER_FILE" "$TARGET"      # reuse an existing download
fi
if [[ ! -s "$TARGET" ]]; then
  curl -L --fail --progress-bar -o "$TARGET.part" "$WHISPER_URL"
  mv "$TARGET.part" "$TARGET"
fi
ok "Whisper model ready"

# ── 4. Rewrite model ───────────────────────────────────────────────────
step "Local LLM ($LLM_MODEL) through Ollama"
brew services start ollama >/dev/null 2>&1 || true
for i in {1..30}; do curl -s http://localhost:11434 >/dev/null 2>&1 && break; sleep 1; done
ollama pull "$LLM_MODEL"
ok "Ollama ready"

# ── 5. SayPrompt files ─────────────────────────────────────────────────
step "SayPrompt"
cp "$SRC/sayprompt-process.sh" "$HOME_DIR/sayprompt-process.sh"
chmod +x "$HOME_DIR/sayprompt-process.sh"
# keep the user's own edits
[[ -f "$HOME_DIR/system-prompt.txt" ]] || cp "$SRC/system-prompt.txt" "$HOME_DIR/system-prompt.txt"
cp "$SRC/system-prompt.txt" "$HOME_DIR/system-prompt.default.txt"
if [[ ! -f "$HOME_DIR/config.sh" ]]; then
  sed "s/^LLM_MODEL=.*/LLM_MODEL=\"$LLM_MODEL\"/" "$SRC/config.example.sh" > "$HOME_DIR/config.sh"
fi

mkdir -p "$HOME/.hammerspoon"
cp "$SRC/sayprompt.lua" "$HOME/.hammerspoon/sayprompt.lua"
INIT="$HOME/.hammerspoon/init.lua"
touch "$INIT"
# remove our previous block (and the one of the early "dictée" prototype), then add the current one
awk '/^-- >>> (sayprompt|dictee)/{skip=1} !skip{print} /^-- <<< (sayprompt|dictee)/{skip=0}' "$INIT" > "$INIT.tmp" && mv "$INIT.tmp" "$INIT"
cat >> "$INIT" <<'LUA'
-- >>> sayprompt  (managed by SayPrompt's installer)
hs.autoLaunch(true)
require("sayprompt")
-- <<< sayprompt
LUA
ok "Shortcuts ⌥Space (prompt) and ⌥⇧Space (raw) configured"

# ── 6. Launch ──────────────────────────────────────────────────────────
killall Hammerspoon >/dev/null 2>&1 || true
sleep 1
open -a Hammerspoon
sleep 3
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

print -P "\n%B%F{green}🎉 SayPrompt is installed.%f%b\n"
print -P "%BLast step (macOS requires you to do it yourself):%b"
print    "  1. In the Accessibility window that just opened, turn on « Hammerspoon »."
print    "  2. Allow microphone access for Hammerspoon when macOS asks."
print    "  3. Click 🎙 in the menu bar… or the 🔨 icon → « Reload Config »."
print -P "\n%BUse it:%b click in any text field, press ⌥Space, talk, press ⌥Space again."
print    "Settings: ~/.sayprompt/config.sh  ·  Uninstall: zsh uninstall.sh\n"
