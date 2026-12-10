-- SayPrompt — push-to-talk dictation that types a clean prompt where your cursor is.
-- Loaded by Hammerspoon (~/.hammerspoon/init.lua → require("sayprompt")).
-- Edit the CONFIG block, then click the Hammerspoon menu-bar icon → "Reload Config".

------------------------------------------------------------------ CONFIG
local CONFIG = {
  hotkeyPrompt     = { mods = {"alt"},          key = "space" },  -- speak → clean prompt
  hotkeyRaw        = { mods = {"alt", "shift"}, key = "space" },  -- speak → raw transcript
  cancelKey        = "escape",                                    -- cancel while recording
  widgetPosition   = "bottom",   -- "bottom" or "top" of the screen
  widgetMargin     = 28,         -- distance from the screen edge, in points
  sounds           = true,
  menubar          = true,
  restoreClipboard = true,
  maxSeconds       = 600,        -- recording stops by itself after this
}
--------------------------------------------------------------------------

local HOME = os.getenv("HOME")
local RATE = 16000                      -- 16 kHz, mono, 16-bit
local S = {
  dir = HOME .. "/.sayprompt",
  rec = nil, busy = false, cancel = false, mode = "prompt",
  meter = nil, started = 0, menu = nil,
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

local stopRecording -- forward declaration

-- ═══════════════════════════════════════════════════════════════ WIDGET
-- A black pill:  ( mic )  ▂▅▇▃▆▂▁▅  0:12
local W = { c = nil, timer = nil, state = "hidden", t0 = 0 }
local PW, PH, R = 284, 48, 24           -- pill size and corner radius
local NB = 24                           -- number of waveform bars
local BAR_W = 3
local BARS_X, BARS_W = 54, PW - 54 - 64 -- waveform area
local MID = PH / 2
local BLACK = { white = 0, alpha = 1 }
local WHITE = { white = 1, alpha = 1 }

local levels, shown = {}, {}
for i = 1, NB do levels[i], shown[i] = 0, 0 end

-- element indices
local E = { bg = 1, circle = 2, micBody = 3, micCup = 4, micStand = 5, check = 6, msg = 7, clock = 8, bar1 = 9 }

local function styled(text, size, align, font)
  return hs.styledtext.new(text, {
    font = { name = font or "Helvetica Neue", size = size },
    color = WHITE,
    paragraphStyle = { alignment = align or "left", lineBreak = "truncateTail" },
  })
end

local function cupPoints()          -- the "U" holding the mic
  local pts = {}
  for t = 0, 10 do
    local a = math.pi * t / 10
    pts[#pts + 1] = { x = 24 + 7 * math.cos(a), y = 22 + 7 * math.sin(a) }
  end
  return pts
end

local function build()
  local sf = hs.screen.mainScreen():frame()
  local x = sf.x + (sf.w - PW) / 2
  local y = (CONFIG.widgetPosition == "top") and (sf.y + CONFIG.widgetMargin)
                                              or (sf.y + sf.h - PH - CONFIG.widgetMargin)
  local c = hs.canvas.new({ x = x, y = y, w = PW, h = PH })
  c:level(hs.canvas.windowLevels.overlay)
  c:behaviorAsLabels({ "canJoinAllSpaces", "stationary", "ignoresCycle" })
  c:clickActivating(false)                       -- never steal focus from your text field
  c:canvasMouseEvents(false, true)
  c:mouseCallback(function(_, msg) if msg == "mouseUp" and S.rec then stopRecording(false) end end)

  c[E.bg] = { type = "rectangle", action = "strokeAndFill",
    fillColor = { white = 0.04, alpha = 0.94 }, strokeColor = { white = 1, alpha = 0.22 }, strokeWidth = 1,
    roundedRectRadii = { xRadius = R, yRadius = R }, frame = { x = 0.5, y = 0.5, w = PW - 1, h = PH - 1 } }
  c[E.circle] = { type = "circle", action = "fill", fillColor = WHITE,
    center = { x = 24, y = MID }, radius = 17 }
  c[E.micBody] = { type = "rectangle", action = "fill", fillColor = BLACK,
    roundedRectRadii = { xRadius = 3.5, yRadius = 3.5 }, frame = { x = 20.5, y = 12, w = 7, h = 13 } }
  c[E.micCup] = { type = "segments", action = "stroke", closed = false, strokeColor = BLACK,
    strokeWidth = 2, strokeCapStyle = "round", coordinates = cupPoints() }
  c[E.micStand] = { type = "segments", action = "stroke", closed = false, strokeColor = BLACK,
    strokeWidth = 2, strokeCapStyle = "round",
    coordinates = { { x = 24, y = 29 }, { x = 24, y = 34 }, { x = 20, y = 34 }, { x = 28, y = 34 } } }
  c[E.check] = { type = "text", action = "skip", frame = { x = 7, y = 11, w = 34, h = 26 },
    text = hs.styledtext.new("✓", { font = { name = "Helvetica Neue Bold", size = 20 },
      color = BLACK, paragraphStyle = { alignment = "center" } }) }
  c[E.msg] = { type = "text", action = "skip", frame = { x = BARS_X, y = 15, w = PW - BARS_X - 16, h = 20 },
    text = styled("", 13) }
  c[E.clock] = { type = "text", action = "fill", frame = { x = PW - 60, y = 14, w = 46, h = 20 },
    text = styled("0:00", 14, "right", "Menlo") }

  local step = BARS_W / NB
  for i = 1, NB do
    c[E.bar1 + i - 1] = { type = "rectangle", action = "fill", fillColor = WHITE,
      roundedRectRadii = { xRadius = BAR_W / 2, yRadius = BAR_W / 2 },
      frame = { x = BARS_X + (i - 1) * step + (step - BAR_W) / 2, y = MID - 1.5, w = BAR_W, h = 3 } }
  end
  return c
end

local function show(idx, visible, action)
  W.c[idx].action = visible and (action or "fill") or "skip"
end

local function setMic(visible)
  show(E.micBody, visible); show(E.micCup, visible, "stroke"); show(E.micStand, visible, "stroke")
end

local function setBars(visible)
  for i = 1, NB do show(E.bar1 + i - 1, visible) end
end

local function fmt(sec)
  sec = math.floor(sec)
  return string.format("%d:%02d", sec // 60, sec % 60)
end

local function render()
  if not W.c then return end
  local now = hs.timer.secondsSinceEpoch()
  local step = BARS_W / NB
  for i = 1, NB do
    local target
    if W.state == "busy" then          -- calm "thinking" wave
      target = 0.18 + 0.22 * (0.5 + 0.5 * math.sin((now - W.t0) * 5 - i * 0.45))
    else
      target = levels[i]
    end
    shown[i] = shown[i] + (target - shown[i]) * 0.45
    local h = math.max(3, math.min(PH - 18, 3 + shown[i] * (PH - 21)))
    W.c[E.bar1 + i - 1].frame = { x = BARS_X + (i - 1) * step + (step - BAR_W) / 2, y = MID - h / 2, w = BAR_W, h = h }
  end
  if W.state == "recording" then
    W.c[E.clock].text = styled(fmt(now - S.started), 14, "right", "Menlo")
    W.c[E.circle].fillColor = { white = 1, alpha = 0.82 + 0.18 * math.sin((now - W.t0) * 4) }
    if now - S.started > CONFIG.maxSeconds then stopRecording(false) end
  end
end

local function widgetShow()
  if W.c then W.c:delete() end
  W.c = build()
  for i = 1, NB do levels[i], shown[i] = 0, 0 end
  W.t0 = hs.timer.secondsSinceEpoch()
  if W.timer then W.timer:stop() end
  W.timer = hs.timer.doEvery(1 / 30, render)
  W.c:show(0.12)
end

local function widgetHide(delay)
  local c, t = W.c, W.timer
  W.c, W.timer, W.state = nil, nil, "hidden"
  hs.timer.doAfter(delay or 0, function()
    if t then t:stop() end
    if c then c:hide(0.25); hs.timer.doAfter(0.3, function() c:delete() end) end
  end)
end

local function widgetRecording()
  W.state = "recording"
  widgetShow()
  W.state = "recording"
end

local function widgetBusy()
  if not W.c then widgetShow() end
  W.state = "busy"
  W.t0 = hs.timer.secondsSinceEpoch()
  W.c[E.circle].fillColor = WHITE
  W.c[E.clock].text = styled(S.mode == "raw" and "text" or "prompt", 12, "right")
end

local function widgetDone()
  if not W.c then return end
  W.state = "done"
  setMic(false); show(E.check, true)
  W.c[E.clock].text = styled("", 12, "right")
  for i = 1, NB do levels[i] = 0 end
  widgetHide(0.7)
end

local function widgetMessage(text, seconds)
  if not W.c then widgetShow() end
  W.state = "message"
  W.c[E.circle].fillColor = WHITE
  setBars(false); show(E.msg, true)
  W.c[E.msg].text = styled(text, 13)
  W.c[E.clock].text = styled("", 12, "right")
  widgetHide(seconds or 2.5)
end

-- ═══════════════════════════════════════════════════════ AUDIO LEVELS
-- A second, light "rec" reads the mic at 8 kHz and prints one peak value
-- (0–32767) every 40 ms as text, which Hammerspoon turns into the waveform.
local METER_CMD = REC .. [[ -q --buffer 640 -t raw -r 8000 -c 1 -b 16 -e signed-integer - 2>/dev/null ]]
  .. [[| od -An -v -t d2 ]]
  .. [[| awk '{ for (i = 1; i <= NF; i++) { v = $i < 0 ? -$i : $i; if (v > m) m = v; ]]
  .. [[if (++n >= 320) { print m; fflush(); m = 0; n = 0 } } }']]

local function pushLevel(v)
  table.remove(levels, 1)
  levels[NB] = v
end

local function startMeter()
  S.meter = hs.task.new("/bin/zsh", nil, function(_, out)
    if out then
      for num in out:gmatch("%d+") do
        local v = (tonumber(num) / 32768) ^ 0.55 * 1.25
        pushLevel(v > 1 and 1 or v)
      end
    end
    return true
  end, { "-c", METER_CMD })
  S.meter:start()
end

local function stopMeter()
  if S.meter then
    if S.meter:isRunning() then S.meter:terminate() end
    S.meter = nil
  end
  hs.execute("pkill -f 'rec -q --buffer 640 -t raw -r 8000' 2>/dev/null")
end

-- ═══════════════════════════════════════════════════════════ PASTING
local function paste(text)
  local previous = hs.pasteboard.getContents()
  hs.pasteboard.setContents(text)
  hs.eventtap.keyStroke({ "cmd" }, "v")
  if CONFIG.restoreClipboard and previous then
    hs.timer.doAfter(1, function() hs.pasteboard.setContents(previous) end)
  end
end

local function setMenu(state)
  if S.menu then S.menu:setTitle(({ idle = "🎙", rec = "🔴", busy = "⏳" })[state] or "🎙") end
end

-- ═══════════════════════════════════════════════════════════ PIPELINE
local cancelHotkey

local function process()
  S.busy = true
  setMenu("busy")
  widgetBusy()
  hs.task.new("/bin/zsh", function(code, out, err)
    S.busy = false
    setMenu("idle")
    if code ~= 0 or not out or out:match("^%s*$") then
      play("Basso")
      widgetMessage(((err and err ~= "") and err:gsub("%s+$", "") or "Nothing heard"), 2.5)
      return
    end
    paste(out)
    play("Glass")
    widgetDone()
  end, { S.process, S.mode, S.audio }):start()
end

stopRecording = function(cancelled)
  if not S.rec then return end
  S.cancel = cancelled or false
  if cancelHotkey then cancelHotkey:disable() end
  stopMeter()
  S.rec:interrupt()              -- SIGINT: sox finalizes the WAV, then onRecordEnd runs
end

local function onRecordEnd()
  S.rec = nil
  stopMeter()
  if S.cancel then
    os.remove(S.audio)
    setMenu("idle"); play("Funk")
    widgetHide(0)
    return
  end
  process()
end

local function startRecording(mode)
  S.mode, S.cancel = mode, false
  os.remove(S.audio)
  S.rec = hs.task.new(REC, onRecordEnd,
    { "-q", "-r", tostring(RATE), "-c", "1", "-b", "16", S.audio })
  if not S.rec:start() then
    S.rec = nil
    widgetMessage("Could not start recording — is sox installed?", 3)
    return
  end
  S.started = hs.timer.secondsSinceEpoch()
  startMeter()
  if cancelHotkey then cancelHotkey:enable() end
  setMenu("rec")
  play("Tink")
  widgetRecording()
end

local function toggle(mode)
  if S.busy then play("Funk"); return end
  if S.rec then stopRecording(false) else startRecording(mode) end
end

-- ═══════════════════════════════════════════════════════════ SETUP
hs.hotkey.bind(CONFIG.hotkeyPrompt.mods, CONFIG.hotkeyPrompt.key, function() toggle("prompt") end)
hs.hotkey.bind(CONFIG.hotkeyRaw.mods,    CONFIG.hotkeyRaw.key,    function() toggle("raw") end)
cancelHotkey = hs.hotkey.new({}, CONFIG.cancelKey, function() stopRecording(true) end)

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

hs.accessibilityState(true)
hs.microphoneState(true)

return S
