<p align="center">
  <img src="assets/banner.svg" alt="SayPrompt — Speak messy. Get a perfect prompt." width="100%">
</p>

<p align="center">
  <b>Press a key, ramble, press it again.<br>A clean, structured prompt is typed straight into Claude, ChatGPT, Cursor, VS Code… wherever your cursor is.</b>
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-c86bfa"></a>
  <img alt="macOS Apple Silicon" src="https://img.shields.io/badge/macOS-Apple%20Silicon-1b1730?logo=apple">
  <img alt="100% local" src="https://img.shields.io/badge/100%25-local%20%26%20offline-ff7a59">
  <img alt="No API key" src="https://img.shields.io/badge/API%20key-not%20needed-2ea44f">
  <a href="https://github.com/Nextroozz/sayprompt/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/Nextroozz/sayprompt?style=flat&color=ffb000"></a>
</p>

<p align="center">
  <a href="#-install">Install</a> ·
  <a href="#-how-it-works">How it works</a> ·
  <a href="#%EF%B8%8F-configuration">Configuration</a> ·
  <a href="#-faq">FAQ</a> ·
  <a href="README.fr.md">🇫🇷 Version française</a>
</p>

---

<!-- TODO: record a 10-second screen capture and save it as assets/demo.gif, then uncomment:
<p align="center"><img src="assets/demo.gif" alt="SayPrompt demo" width="85%"></p>
-->

<p align="center">
  <img src="assets/example.svg" alt="Example: a rambling voice note becomes a structured prompt" width="100%">
</p>

## Why

The best answers from an AI come from well-written prompts: context, a clear goal, constraints, the format you expect. But typing all that takes time, and **talking is much faster than typing**.

Plain dictation gives you a wall of "uh… so… like…". **SayPrompt** gives you the prompt you *meant* to write.

- 🎙 **Push-to-talk anywhere** — `⌥ Space` to start, `⌥ Space` to stop. `Esc` cancels.
- 〰️ **Live waveform widget** — a minimal black pill with your voice level and a timer, out of your way.
- ✨ **Rewritten, not just transcribed** — filler words removed, ideas organized into *Context · Goal · Constraints · Output format*, nothing invented.
- ⌨️ **Typed where your cursor is** — Claude desktop app, Claude Code / VS Code, ChatGPT, Cursor, a browser, Notion, Slack… no copy-paste.
- 🌍 **Multilingual** — language is detected automatically. Speak French, get a French prompt; speak English, get an English one. Never translated.
- 🔒 **100% local & private** — your voice never leaves your Mac. No account, no API key, no subscription. Works offline.
- 🪶 **Raw mode** — `⌥ ⇧ Space` types the plain transcript when you just want dictation.
- 🛠 **Hackable** — the rewrite instructions are a plain text file; swap the model for any Ollama model.

## 🖤 The widget

A small black pill appears while you talk: the waveform follows your voice live, the timer counts, and a ✓ shows when your prompt has been typed. Click it to stop, press `Esc` to cancel.

<p align="center"><img src="assets/widget.svg" alt="SayPrompt widget: listening, writing your prompt, done" width="100%"></p>

## 🚀 Install

Requirements: a Mac with **Apple Silicon** (M1 or later), macOS 13+, ~12 GB of free disk space.

```sh
curl -fsSL https://raw.githubusercontent.com/Nextroozz/sayprompt/main/install.sh | zsh
```

<details>
<summary>Prefer to read it first? Install from a clone.</summary>

```sh
git clone https://github.com/Nextroozz/sayprompt.git
cd sayprompt
zsh install.sh
```
</details>

The installer sets up everything (Homebrew if needed, whisper.cpp, sox, Ollama, Hammerspoon, both models) and picks the rewrite model from your RAM. Then **one manual step that macOS requires**:

1. Turn on **Hammerspoon** in *System Settings → Privacy & Security → Accessibility* (the installer opens that window).
2. Allow **microphone** access when asked.

That's it. Look for 🎙 in your menu bar.

## 🎯 Usage

| Shortcut | What it does |
|---|---|
| `⌥ Space` | Start recording · press again to stop → **clean prompt** is typed |
| `⌥ ⇧ Space` | Same, but types the **raw transcript** |
| `Esc` | Cancel the current recording |

Click in any text field first. The pill at the bottom of the screen shows what is happening (move it to the top with `widgetPosition = "top"`). Your clipboard is restored right after pasting.

## 🧠 How it works

<p align="center"><img src="assets/how-it-works.svg" alt="How SayPrompt works: hotkey, sox, whisper.cpp, Ollama, Hammerspoon" width="100%"></p>

Everything runs on your machine. Nothing is sent to any server.

| Piece | Role |
|---|---|
| [whisper.cpp](https://github.com/ggml-org/whisper.cpp) | Fast, accurate speech-to-text on Apple Silicon |
| [Ollama](https://ollama.com) + [Gemma 3](https://ollama.com/library/gemma3) | Local LLM that rewrites the transcript |
| [sox](https://sourceforge.net/projects/sox/) | Microphone recording |
| [Hammerspoon](https://www.hammerspoon.org) | Global hotkeys, menu-bar icon, pasting |

### Speed

Rough estimates for 30–60 s of speech (the first run after a pause adds a few seconds while the model loads):

| Mac | Rewrite model | Time to prompt |
|---|---|---|
| M-series, 16 GB+ | `gemma3:12b` (default) | ~15–25 s |
| M-series, 8 GB | `gemma3:4b` (default) | ~6–10 s |
| Raw mode (any Mac) | — | ~2–4 s |

Got real numbers on your machine? [Share them](https://github.com/Nextroozz/sayprompt/issues/new?template=feature_request.yml) — PRs to this table are welcome.

## ⚙️ Configuration

Everything lives in `~/.sayprompt/`. You can also open these files from the 🎙 menu.

| File | What to change |
|---|---|
| `config.sh` | Rewrite model, Whisper model, forced language |
| `system-prompt.txt` | The instructions used to turn your dictation into a prompt — make it yours |
| `~/.hammerspoon/sayprompt.lua` | Hotkeys, widget position, sounds, menu-bar icon (top `CONFIG` block) |

**Use another model** — any [Ollama model](https://ollama.com/library) works:

```sh
ollama pull qwen3:8b
sed -i '' 's/^LLM_MODEL=.*/LLM_MODEL="qwen3:8b"/' ~/.sayprompt/config.sh
```

## ❓ FAQ

<details>
<summary><b>Nothing gets typed.</b></summary>

Hammerspoon needs **Accessibility** permission: *System Settings → Privacy & Security → Accessibility → Hammerspoon* on. Then 🔨 menu → *Reload Config*.
</details>

<details>
<summary><b>"Nothing heard" every time.</b></summary>

Check *System Settings → Privacy & Security → Microphone → Hammerspoon*, and that the right input device is selected in *Sound → Input*.
</details>

<details>
<summary><b>It's too slow / my Mac is short on memory.</b></summary>

Switch to `gemma3:4b` (see Configuration). It is about 3× faster and uses ~3 GB of RAM instead of ~8 GB.
</details>

<details>
<summary><b>It detected the wrong language.</b></summary>

Auto-detection can hesitate on very short clips. Force it in `~/.sayprompt/config.sh`: `LANGUAGE="fr"` (or `en`, `es`, `de`…).
</details>

<details>
<summary><b>`⌥ Space` is already used on my Mac.</b></summary>

Change `hotkeyPrompt` / `hotkeyRaw` at the top of `~/.hammerspoon/sayprompt.lua`, then *Reload Config*.
</details>

<details>
<summary><b>Does it work with Claude Code in the terminal? With Cursor?</b></summary>

Yes. SayPrompt pastes into whatever app has the focus, so any chat box or terminal works.
</details>

## 🗑 Uninstall

```sh
zsh uninstall.sh          # removes SayPrompt, keeps Ollama, whisper.cpp & co.
zsh uninstall.sh --all    # also removes the tools and the models
```

## 🗺 Roadmap

- [ ] Hold-to-talk mode (record while the key is held)
- [ ] Per-app rewrite styles (coding prompt in VS Code, email in Mail…)
- [ ] Optional cloud models (Claude, OpenAI) for people who want them
- [ ] Native menu-bar app (no Hammerspoon)
- [ ] Intel Mac / Linux support

Ideas? [Open an issue](https://github.com/Nextroozz/sayprompt/issues/new/choose).

## 🤝 Contributing

Contributions are very welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Better default instructions in `system-prompt.txt` are one of the most useful things you can send.

## 📄 License

[MIT](LICENSE) © Maxandre Severin

If SayPrompt saves you time, a ⭐ helps other people find it.
