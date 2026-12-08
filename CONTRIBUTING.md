# Contributing to SayPrompt

Thanks for taking the time to help! 🎙

## Ways to help

- **Report a bug** — [open an issue](https://github.com/Nextroozz/sayprompt/issues/new?template=bug_report.yml) with your Mac model, macOS version and what happened.
- **Improve the rewrite instructions** — `src/system-prompt.txt` is the heart of the project. Show a dictation, the old output and the new one in your PR.
- **Share speed measurements** — Mac model, RAM, model used, seconds to prompt.
- **Add a feature** from the [roadmap](README.md#-roadmap), or propose one in an issue first.
- **Translate** the README.

## Project layout

```
install.sh                 one-shot installer (also used by curl | zsh)
uninstall.sh
config.example.sh          default user settings → ~/.sayprompt/config.sh
src/sayprompt.lua          Hammerspoon module: hotkeys, recording, menu bar, pasting
src/sayprompt-process.sh   whisper.cpp transcription + Ollama rewrite, prints the result
src/system-prompt.txt      instructions given to the local LLM
assets/                    images used in the README
```

## Developing

1. Fork and clone the repo, then run `zsh install.sh` from your clone — it installs your local `src/` files.
2. After editing `src/sayprompt.lua`, run the installer again (or copy the file to `~/.hammerspoon/`) and use 🔨 → *Reload Config*.
3. Test the processing step without the hotkey:
   ```sh
   rec -r 16000 -c 1 -b 16 /tmp/test.wav   # speak, then Ctrl-C
   zsh src/sayprompt-process.sh prompt /tmp/test.wav
   ```
4. Check syntax before pushing (CI runs the same):
   ```sh
   for f in *.sh src/*.sh; do zsh -n "$f"; done
   luac -p src/sayprompt.lua
   ```

## Pull requests

- One topic per PR, with a short description of what and why.
- Keep it **local-first**: SayPrompt must keep working offline with no account or API key by default.
- Be kind. This project follows the [Code of Conduct](CODE_OF_CONDUCT.md).
