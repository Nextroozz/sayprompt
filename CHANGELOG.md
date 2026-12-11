# Changelog

## [0.2.0] — 2026-12

### Added
- New black & white pill widget: live waveform that follows your voice, timer, "writing" animation and ✓ when done. Click it to stop recording.
- `widgetPosition` setting (bottom or top of the screen).
- Smooth, Voice Memos-style waveform: bars scroll continuously at 60 fps from a steady 20-per-second loudness feed.

### Changed
- The installer removes the hotkeys of the older "dictée" prototype so they don't conflict.

## [0.1.0] — 2026-12

### Added
- Push-to-talk with `⌥ Space`: dictation is rewritten into a structured prompt and pasted at the cursor.
- Raw transcript mode with `⌥ ⇧ Space`, cancel with `Esc`.
- Automatic language detection (the prompt stays in the spoken language).
- Menu-bar icon with recording state and quick access to settings.
- One-line installer that picks the model from the Mac's RAM, and an uninstaller.

### Fixed
- Silent or very short recordings no longer produce a prompt (Whisper blank markers and silence hallucinations are filtered, muted microphone is detected).
