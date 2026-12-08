# Changelog

## [0.1.0] — 2026-12

### Added
- Push-to-talk with `⌥ Space`: dictation is rewritten into a structured prompt and pasted at the cursor.
- Raw transcript mode with `⌥ ⇧ Space`, cancel with `Esc`.
- Automatic language detection (the prompt stays in the spoken language).
- Menu-bar icon with recording state and quick access to settings.
- One-line installer that picks the model from the Mac's RAM, and an uninstaller.

### Fixed
- Silent or very short recordings no longer produce a prompt (Whisper blank markers and silence hallucinations are filtered, muted microphone is detected).
