# SayPrompt settings — ~/.sayprompt/config.sh
# After editing, nothing to restart: the next dictation uses the new values.

# Local model used to rewrite your dictation (any Ollama model works).
#   gemma3:12b → best quality, ~8 GB RAM   (recommended with 16 GB+)
#   gemma3:4b  → ~3× faster, ~3 GB RAM     (recommended with 8 GB)
# Run `ollama pull <model>` after changing it.
LLM_MODEL="gemma3:12b"

# Speech-to-text model (whisper.cpp ggml file).
WHISPER_MODEL="$HOME/.sayprompt/models/ggml-large-v3-turbo.bin"

# Spoken language: "auto" detects it on every dictation.
# Force it ("fr", "en", "es", "de", …) if detection ever picks the wrong one on short clips.
LANGUAGE="auto"

# Instructions given to the model to turn your dictation into a prompt.
SYSTEM_PROMPT_FILE="$HOME/.sayprompt/system-prompt.txt"
