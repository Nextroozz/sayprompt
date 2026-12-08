-- SayPrompt — push-to-talk dictation that types a clean prompt where your cursor is.
-- Loaded by Hammerspoon (~/.hammerspoon/init.lua → require("sayprompt")).
-- Edit the CONFIG block, then click the Hammerspoon menu-bar icon → "Reload Config".

------------------------------------------------------------------ CONFIG
local CONFIG = {
  hotkeyPrompt = { mods = {"alt"},          key = "space" },  -- speak → clean prompt
  hotkeyRaw    = { mods = {"alt", "shift"}, key = "space" },  -- speak → raw transcript
  cancelKey    = "escape",                                    -- cancel while recording
  sounds       = true,
  menubar      = true,
  restoreClipboard = true,
}
--------------------------------------------------------------------------

local HOME = os.getenv("HOME")
local S = {
  dir      = HOME .. "/.sayprompt",
  rec      = nil,      -- hs.task while recording
  busy     = false,    -- true while transcribing / rewriting
  cancel   = false,
  mode     = "prompt",
  menu     = nil,
}
S.audio   = S.dir .. "/last.wav"
S.process = S.dir .. "/sayprompt-process.sh"

local function findBin(name)
  for _, p in ipairs({"/opt/homebrew/bin/", "/usr/local/bin/"}) do
    if hs.fs.attributes(p .. name) then return p .. name end
  end
  return name
end
local REC = findBin("rec")

local function play(name)
  if not CONFIG.sounds then return end
  local s = hs.sound.getByName(name)
  if s then s:play() end
end

local function say(text, seconds)
  hs.alert.closeAll()
  hs.alert.show(text, seconds or 2)
end

local function setMenu(state)
  if not S.menu then return end
  local titles = { idle = "🎙", rec = "🔴", busy = "⏳" }
  S.menu:setTitle(titles[state] or "🎙")
end

local function paste(text)
  local previous = hs.pasteboard.getContents()
  hs.pasteboard.setContents(text)
  hs.eventtap.keyStroke({"cmd"}, "v")
  if CONFIG.restoreClipboard and previous then
    hs.timer.doAfter(1, function() hs.pasteboard.setContents(previous) end)
  end
end

local cancelHotkey

local function process()
  S.busy = true
  setMenu("busy")
  say(S.mode == "raw" and "📝 Transcribing…" or "📝 Transcribing  ✨ writing prompt…", 300)
  hs.task.new("/bin/zsh", function(code, out, err)
    S.busy = false
    setMenu("idle")
    hs.alert.closeAll()
    if code ~= 0 or not out or out:match("^%s*$") then
      play("Basso")
      say("❌ " .. ((err and err ~= "") and err:gsub("%s+$", "") or "Nothing heard"), 3)
      return
    end
    paste(out)
    play("Glass")
  end, {S.process, S.mode, S.audio}):start()
end

local function stopRecording(cancelled)
  if not S.rec then return end
  S.cancel = cancelled or false
  if cancelHotkey then cancelHotkey:disable() end
  S.rec:interrupt()          -- SIGINT lets sox finalize the WAV; the callback continues
end

local function startRecording(mode)
  S.mode, S.cancel = mode, false
  os.remove(S.audio)
  S.rec = hs.task.new(REC, function()
    S.rec = nil
    if S.cancel then
      setMenu("idle"); say("✖ Cancelled", 1); play("Funk")
      return
    end
    process()
  end, {"-q", "-r", "16000", "-c", "1", "-b", "16", S.audio})
  if not S.rec:start() then
    S.rec = nil
    say("❌ Could not start recording (is sox installed?)", 3)
    return
  end
  if cancelHotkey then cancelHotkey:enable() end
  setMenu("rec")
  play("Tink")
  say("🎙 Listening…  (same shortcut to stop · Esc to cancel)", 600)
end

local function toggle(mode)
  if S.busy then say("⏳ Still working on the last one…"); return end
  if S.rec then stopRecording(false) else startRecording(mode) end
end

-- Hotkeys
hs.hotkey.bind(CONFIG.hotkeyPrompt.mods, CONFIG.hotkeyPrompt.key, function() toggle("prompt") end)
hs.hotkey.bind(CONFIG.hotkeyRaw.mods,    CONFIG.hotkeyRaw.key,    function() toggle("raw") end)
cancelHotkey = hs.hotkey.new({}, CONFIG.cancelKey, function() stopRecording(true) end)

-- Menu bar
if CONFIG.menubar then
  S.menu = hs.menubar.new()
  if S.menu then
    setMenu("idle")
    S.menu:setTooltip("SayPrompt — ⌥Space to dictate a prompt")
    S.menu:setMenu(function()
      return {
        { title = S.rec and "Stop recording" or "Dictate a prompt  (⌥Space)", fn = function() toggle("prompt") end },
        { title = "Dictate raw text  (⌥⇧Space)", fn = function() toggle("raw") end, disabled = S.rec ~= nil },
        { title = "-" },
        { title = "Edit settings…", fn = function() hs.execute("open -t '" .. S.dir .. "/config.sh'") end },
        { title = "Edit rewrite instructions…", fn = function() hs.execute("open -t '" .. S.dir .. "/system-prompt.txt'") end },
      }
    end)
  end
end

-- Ask for permissions on first load
hs.accessibilityState(true)
hs.microphoneState(true)

return S
