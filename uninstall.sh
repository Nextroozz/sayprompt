#!/bin/zsh
# SayPrompt uninstaller.
#   zsh uninstall.sh            → removes SayPrompt, keeps the shared tools and models
#   zsh uninstall.sh --all      → also removes the Ollama model, whisper.cpp, sox, Ollama and Hammerspoon
set -e

INIT="$HOME/.hammerspoon/init.lua"
if [[ -f "$INIT" ]]; then
  awk '/^-- >>> sayprompt/{skip=1} !skip{print} /^-- <<< sayprompt/{skip=0}' "$INIT" > "$INIT.tmp" && mv "$INIT.tmp" "$INIT"
fi
rm -f "$HOME/.hammerspoon/sayprompt.lua"

MODEL=""
[[ -f "$HOME/.sayprompt/config.sh" ]] && MODEL="$(source "$HOME/.sayprompt/config.sh"; echo "$LLM_MODEL")"
rm -rf "$HOME/.sayprompt"
echo "✔ SayPrompt removed (settings, Whisper model and hotkeys)."

if [[ "$1" == "--all" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)" 2>/dev/null || true
  [[ -n "$MODEL" ]] && ollama rm "$MODEL" 2>/dev/null || true
  brew services stop ollama >/dev/null 2>&1 || true
  brew uninstall whisper-cpp sox ollama 2>/dev/null || true
  brew uninstall --cask hammerspoon 2>/dev/null || true
  echo "✔ Tools and models removed."
fi

killall Hammerspoon >/dev/null 2>&1 && open -a Hammerspoon 2>/dev/null || true
