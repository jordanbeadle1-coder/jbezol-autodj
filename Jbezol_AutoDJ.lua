--[[
    JBEZOL AUTO-DJ  v6.4  -  for Matcha (Lua VM)  -  THE RAVE DJ console
    Built from the real DJConsole layout. Buttons are found by POSITION (Matcha can't read
    their text), the deck times / titles / track list are read directly.

    F6 = start/stop   F10 = skip / mix now   END = panic stop
    F7 = aim test   F8 = test click   F4 = self-test
]]

print("[Auto-DJ] v6.4 loading...")
-- remove the old Matcha tab from earlier versions, and stop any older copy of this script
pcall(function() UI.RemoveTab("Jbezol Auto-DJ") end)
local RUN_ID = tostring(os and os.clock and os.clock() or 0) .. "-" .. tostring(math.random(1, 1e9))
pcall(function() _G.JBEZOL_RUN = RUN_ID end)
local function alive()
    local ok, cur = pcall(function() return _G.JBEZOL_RUN end)
    return (not ok) or cur == nil or cur == RUN_ID
end
pcall(function() setrobloxinput(true) end)

------------------------------------------------------------------------------------------
-- SETLIST (key = lowercase piece of the title)
------------------------------------------------------------------------------------------
local TRACKS = {
    { key = "crash the world",       name = "Kruelty - Crash The World",           bpm = 120   },
    { key = "blow - turbo",          name = "BLOW - TurboJimothy",                 bpm = 129.8 },
    { key = "4 by 4 beats",          name = "4 BY 4 BEATS - COONE",                bpm = 150   },
    { key = "feel the ground shake", name = "Feel The Ground Shake",               bpm = 150   },
    { key = "just dance",            name = "JUST DANCE (Dead x) DP62",            bpm = 150   },
    { key = "been mellow",           name = "Have You Been Mellow (Moppa)",        bpm = 150   },
    { key = "12 inch kior",          name = "12 INCH KIOR bootleg DP62",           bpm = 150   },
    { key = "that acid",             name = "Marie Vaunt - That Acid",             bpm = 155   },
    { key = "sitty music",           name = "TURBO - Sitty Music",                 bpm = 155   },
    { key = "barbiegirl",            name = "Parkineos - BarbieGirl",              bpm = 155   },
    { key = "shimusic",              name = "PARKINEOS - ShiMusic",                bpm = 160   },
    { key = "thund3rkopft",          name = "THUND3RKOPFT MONYAL ROLLING HELL",    bpm = 160   },
    { key = "voices in my head",     name = "Voices In My Head (ACRA)",            bpm = 160   },
    { key = "take my hand",          name = "Take My Hand (DJ PEYOTIE)",           bpm = 160   },
    { key = "disturbia",             name = "Parkineos - Disturbia",               bpm = 160   },
    { key = "i am chaos",            name = "PARKINEOS - i am CHAOS",              bpm = 164.9 },
    { key = "sweater weather",       name = "Sweater Weather (Techno)",            bpm = 165   },
    { key = "scandal",               name = "PARKINEOS - Scandal",                 bpm = 166.4 },
    { key = "peygan",                name = "DP62 - PEYGAN",                       bpm = 170   },
    { key = "nuclear bomb",          name = "NUCLEAR BOMB - SCREAM",               bpm = 170   },
    { key = "fein x booyah",         name = "FEIN x booyah - TURBO",               bpm = 170   },
    { key = "skyfall",               name = "GO$PEL - SKYFALL",                    bpm = 180   },
    { key = "gasolina",              name = "DP62 - GASOLINA",                     bpm = 200   },
    { key = "instakill",             name = "DP62 - Revized - Instakill",          bpm = 200   },
    { key = "wakeyouup",             name = "PARKINEOS - WakeYouUp",               bpm = 200   },
    { key = "tokyodrift",            name = "PARKINEOS - TokyoDrift",              bpm = 200.1 },
    { key = "adrenokrome",           name = "Adrenokrome - Sample & Cutz",         bpm = 205   },
    { key = "game of h",             name = "PARKINEOS - Game Of H.",              bpm = 209.9 },
    { key = "partyriser",            name = "PARKINEOS - Gabba - Partyriser",      bpm = 215   },
}

-- label/genre tags (from the browser) -> used by Smart mode to keep the vibe consistent
local TAGS = {
    ["crash the world"] = "DP62", ["blow - turbo"] = "DP62", ["4 by 4 beats"] = "WAYZ", ["feel the ground shake"] = "WAYZ",
    ["just dance"] = "UPTEMPO", ["been mellow"] = "UPTEMPO", ["12 inch kior"] = "DP62", ["that acid"] = "SCHRANZ",
    ["sitty music"] = "TURBO", ["barbiegirl"] = "HARD TECHNO", ["shimusic"] = "HARD TECHNO", ["thund3rkopft"] = "HARD TECHNO",
    ["voices in my head"] = "ACRA", ["take my hand"] = "UPTEMPO", ["disturbia"] = "UPTEMPO", ["i am chaos"] = "SCHRANZ",
    ["sweater weather"] = "HARD TECHNO", ["scandal"] = "HARD TECHNO", ["peygan"] = "DP62", ["nuclear bomb"] = "WAYZ",
    ["fein x booyah"] = "TURBO", ["skyfall"] = "HARD TECHNO", ["gasolina"] = "DP62", ["instakill"] = "DP62",
    ["wakeyouup"] = "UPTEMPO", ["tokyodrift"] = "UPTEMPO", ["adrenokrome"] = "FRENCHCORE", ["game of h"] = "UPTEMPO",
    ["partyriser"] = "UPTEMPO",
}
local function styleOf(t)
    local tag = t.tag or ""
    if tag == "UPTEMPO" or tag == "FRENCHCORE" or (t.bpm or 0) >= 190 then return "uptempo" end
    return "techno"
end
for _, t in ipairs(TRACKS) do t.tag = TAGS[t.key]; t.style = styleOf(t) end

local VK = { DROP = 0x47, STROBE = 0x46, HORN = 0x31, SIREN = 0x36, PANIC = 0x23, F6 = 0x75 }

------------------------------------------------------------------------------------------
-- BASICS
------------------------------------------------------------------------------------------
local LP = game:GetService("Players").LocalPlayer
local clock = (os and os.clock) or tick

local S = {
    running = false, busy = false, abort = false, startT = 0,
    set = {}, idx = 0, live = nil, liveTrack = nil,
    nextLoaded = false, nextT = nil, nextI = nil,
    skip = false, lastFx = 0, kills = { A = {}, B = {} },
    scrollAmt = 1, scrollDir = 1, wave = {}, status = "Idle - sit at the decks and press F6",
}
local PLAY = { A = {}, B = {} } -- elapsed-time tracking per deck

local CFG = {} -- all settings (edited by the Jbezol menu, saved to jbezol_autodj.cfg)
local function V(id, d) local v = CFG[id]; if v ~= nil then return v end; return d end
local function log(...) print("[Auto-DJ]", ...) end
-- click offset: windowed Roblox has a title bar (~24px), fullscreen has none. Auto-detect it from
-- the game's viewport height vs. standard screen heights.
local STD_H = { 720, 768, 800, 864, 900, 960, 1024, 1050, 1080, 1200, 1440, 1600, 2160 }
local function autoYoff()
    local ok, vy = pcall(function() return workspace.CurrentCamera.ViewportSize.Y end)
    if not ok or type(vy) ~= "number" or vy <= 0 then return nil end
    vy = math.floor(vy + 0.5)
    for _, h in ipairs(STD_H) do
        local d = h - vy
        if d >= 0 and d <= 60 then return d, vy end
    end
    return 0, vy
end
local function yoff()
    if V("adj_autoyoff", true) then
        if S.autoY == nil or clock() - (S.autoYT or 0) > 2 then
            S.autoY, S.viewY = autoYoff()
            S.autoYT = clock()
        end
        if S.autoY then return S.autoY end
    end
    return V("adj_yoff2", 24)
end
local function other(s) return s == "A" and "B" or "A" end

local function P(o)
    if not o then return nil end
    local ok1, p = pcall(function() return o.AbsolutePosition end)
    local ok2, s = pcall(function() return o.AbsoluteSize end)
    if ok1 and ok2 and p and s then return p.X, p.Y, s.X, s.Y end
end
local function T(o) local ok, t = pcall(function() return o.Text end); if ok and type(t) == "string" then return t end end
local function vis(o) local ok, v = pcall(function() return o.Visible end); return not (ok and v == false) end

local function hold(sec)
    local t0 = clock()
    while clock() - t0 < sec do
        if S.abort then assert(false, "aborted") end
        task.wait(0.03)
    end
end
local function waitUntil(t) local d = t - clock(); if d > 0 then hold(d) end end
local function tap(vk) if S.abort then return end keypress(vk); task.wait(0.05); keyrelease(vk) end

-- AUTO-AIM: move, read where Roblox thinks the mouse is, correct, repeat
local mouseObj
local function mousePos()
    local ok, x, y = pcall(function()
        mouseObj = mouseObj or LP:GetMouse()
        return mouseObj.X, mouseObj.Y
    end)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
end
local function chk() if S.abort then assert(false, "aborted") end end
local function moveTo(x, y)
    chk()
    local cx, cy = x, y + yoff()
    mousemoveabs(math.floor(cx), math.floor(cy))
    if not V("adj_autoaim2", false) then return 0, yoff() end
    for _ = 1, 4 do
        task.wait(0.05)
        local mx, my = mousePos()
        if not mx then break end
        local dx, dy = x - mx, y - my
        if math.abs(dx) <= 1 and math.abs(dy) <= 1 then break end
        if math.abs(dx) > 30 or math.abs(dy) > 30 then break end -- bad reading, trust the raw move
        cx, cy = cx + dx, cy + dy
        mousemoveabs(math.floor(cx), math.floor(cy))
    end
    return cx - x, cy - y -- correction that was needed here
end

local function clickXY(x, y)
    chk()
    moveTo(x, y)
    task.wait(0.12)                                   -- let Roblox register the hover
    mousemoverel(1, 0); task.wait(0.04); mousemoverel(-1, 0)
    task.wait(0.08)
    mouse1press(); task.wait(0.09); mouse1release()
    task.wait(0.12)
end
local function clickBtn(b) if b then clickXY(b.cx, b.cy); return true end return false end

------------------------------------------------------------------------------------------
-- READING THE CONSOLE
------------------------------------------------------------------------------------------
local function root()
    local pg = LP:FindFirstChild("PlayerGui"); if not pg then return nil end
    local c = pg:FindFirstChild("DJConsole"); if not c then return nil end
    local ok, en = pcall(function() return c.Enabled end)
    if ok and en == false then return nil end
    local r = c:FindFirstChild("Root")
    if r and not vis(r) then return nil end
    return r
end

local function readDeck(side)
    local r = root(); if not r then return nil end
    local panel = r:FindFirstChild("Panel")
    local d = panel and panel:FindFirstChild("Deck" .. side)
    if not d then return nil end
    local info, btns, title = { side = side }, {}, nil
    for _, c in ipairs(d:GetChildren()) do
        local cn = c.ClassName
        if cn == "TextButton" and c.Name == "TextButton" then
            local x, y, w, h = P(c)
            if x and w > 4 and h > 4 then btns[#btns + 1] = { o = c, x = x, y = y, w = w, h = h, cx = x + w / 2, cy = y + h / 2 } end
        elseif cn == "TextLabel" then
            local t = T(c)
            if t then
                local a, b, cc, e = t:match("(%d+):(%d%d)%s*/%s*(%d+):(%d%d)")
                if a then
                    info.elapsed = tonumber(a) * 60 + tonumber(b)
                    info.total = tonumber(cc) * 60 + tonumber(e)
                    info.remaining = info.total - info.elapsed
                elseif t:find("BPM", 1, true) then
                    info.bpm = tonumber(t:match("([%d%.]+)%s*BPM"))
                elseif #t >= 6 and t ~= "PITCH" and not t:match("^[%-%+%d:%.%%%s]+$") then
                    if not title or #t > #title then title = t end
                end
            end
        end
    end
    info.title, info.tl = title, (title and title:lower() or "")
    -- group buttons into rows (top to bottom)
    table.sort(btns, function(a, b) if math.abs(a.y - b.y) > 4 then return a.y < b.y end return a.x < b.x end)
    local rows = {}
    for _, bt in ipairs(btns) do
        local last = rows[#rows]
        if last and math.abs(last[1].y - bt.y) <= 4 then last[#last + 1] = bt else rows[#rows + 1] = { bt } end
    end
    info.header = rows[1] and rows[1][1]                       -- "Browse tracks" bar
    for _, row in ipairs(rows) do
        if #row == 2 and not info.play then info.play, info.cue = row[1], row[2] end        -- PLAY / CUE
        if #row == 1 and row ~= rows[1] and row[1].w > 200 then info.seek = row[1] end     -- waveform seek bar
        if #row == 3 and (not info.tap or row[1].h < info.tap.h) then                         -- TAP / SYNC / RESET
            info.tap, info.sync, info.reset = row[1], row[2], row[3]
        end
    end
    -- playing = elapsed time moved in the last ~1.7s
    local tr = PLAY[side]
    if info.elapsed and info.elapsed ~= tr.el then
        if tr.el ~= nil then tr.changed = clock() end
        tr.el = info.elapsed
    end
    info.playing = (tr.changed ~= nil) and (clock() - tr.changed < 1.7)
    return info
end

local function sliderParts(fr)
    local track, knob
    for _, c in ipairs(fr:GetChildren()) do
        if c.ClassName == "Frame" and c.Name == "Frame" then track = c; break end
    end
    if track then for _, c in ipairs(track:GetChildren()) do if c:FindFirstChild("Cap") then knob = c end end end
    return track, knob
end

local function readMixer()
    local r = root(); if not r then return nil end
    local pn = r:FindFirstChild("Panel")
    local mx = pn and pn:FindFirstChild("Mixer")
    if not mx then return nil end
    local mxX, _, mxW = P(mx); if not mxX then return nil end
    local mid = mxX + mxW / 2
    local m = { eq = { A = {}, B = {} }, mid = mid }
    local kills = {}
    for _, c in ipairs(mx:GetChildren()) do
        if c.ClassName == "Frame" and c.Name == "Frame" then
            local x, y, w, h = P(c)
            if x then
                if c:FindFirstChild("Tick") then
                    if w > h * 3 then m.xfade = c
                    elseif h > 150 then if x + w / 2 < mid then m.volA = c else m.volB = c end
                    else m.master = c end
                else
                    local lbl
                    for _, k in ipairs(c:GetChildren()) do if k.ClassName == "TextLabel" then lbl = T(k); break end end
                    if lbl == "ECHO" or lbl == "REVERB" then m[lbl] = c
                    elseif lbl == "HI" or lbl == "MID" or lbl == "LO" or lbl == "FILTER" then
                        m.eq[(x + w / 2 < mid) and "A" or "B"][lbl] = { o = c, y = y }
                    end
                end
            end
        elseif c.ClassName == "TextButton" and c.Name == "TextButton" then
            local x, y, w, h = P(c)
            if x and w < 30 and h < 25 then kills[#kills + 1] = { x = x, y = y, cx = x + w / 2, cy = y + h / 2 } end
        end
    end
    for _, k in ipairs(kills) do -- attach each little "K" button to the nearest EQ row on its side
        local side = k.cx < mid and "A" or "B"
        local best, bd
        for band, e in pairs(m.eq[side]) do
            local d = math.abs(e.y - k.y)
            if not bd or d < bd then best, bd = band, d end
        end
        if best then m.eq[side][best].kill = k end
    end
    return m
end

-- sliders: v = 0..1 (horizontal: 0 = left / deck A ; vertical: 1 = top / loudest)
local function sliderGet(fr, vertical)
    local t, k = sliderParts(fr)
    local tx, ty, tw, th = P(t); local kx, ky, kw, kh = P(k)
    if not tx or not kx then return nil end
    if vertical then return 1 - ((ky + kh / 2) - ty) / th end
    return ((kx + kw / 2) - tx) / tw
end
local function sliderPos(fr, v, vertical)
    local t = sliderParts(fr)
    local tx, ty, tw, th = P(t)
    if not tx then return nil end
    v = math.max(0, math.min(1, v))
    if vertical then return tx + tw / 2, ty + (1 - v) * th end
    return tx + v * tw, ty + th / 2
end
local function sliderDrag(fr, target, dur, vertical)
    if not fr then return end
    local cur = sliderGet(fr, vertical) or target
    local x, y = sliderPos(fr, cur, vertical)
    if not x then return end
    local ox, oy = moveTo(x, y); task.wait(0.15)
    mousemoverel(1, 0); task.wait(0.04); mousemoverel(-1, 0); task.wait(0.06)
    mouse1press(); task.wait(0.05)
    local steps = math.max(1, math.floor(dur / 0.03))
    local ok, err = pcall(function()
        for i = 1, steps do
            local nx, ny = sliderPos(fr, cur + (target - cur) * i / steps, vertical)
            mousemoveabs(math.floor(nx + ox), math.floor(ny + oy))
            hold(dur / steps)
        end
    end)
    task.wait(0.03); mouse1release()
    if not ok then assert(false, err) end
end

------------------------------------------------------------------------------------------
-- DECK ACTIONS
------------------------------------------------------------------------------------------
local function setPlaying(side, want)
    local d = readDeck(side)
    if not d or not d.play then return false end
    if d.playing ~= want then
        clickBtn(d.play)
        PLAY[side].changed = want and clock() or -100
    end
    return true
end

local function setKill(side, band, on)
    if (S.kills[side][band] or false) == on then return end
    local m = readMixer()
    local e = m and m.eq[side][band]
    if e and e.kill then clickXY(e.kill.cx, e.kill.cy); S.kills[side][band] = on end
end
local function unkillAll(side) for _, b in ipairs({ "HI", "MID", "LO" }) do setKill(side, b, false) end end

local resetFx, loudEq
local function makeLoud()
    local m = readMixer(); if not m then return end
    S.status = "LOUD: pushing MASTER + channel faders to max"
    if m.master then
        for _ = 1, 3 do
            sliderDrag(m.master, 1, 0.3, true)
            hold(0.2)
            local v = sliderGet(m.master, true)
            if v and v >= 0.93 then break end
            log("MASTER only at " .. tostring(v and math.floor(v * 100)) .. "% - trying again")
        end
    end
    if m.volA then sliderDrag(m.volA, 1, 0.2, true) end
    if m.volB then sliderDrag(m.volB, 1, 0.2, true) end
    if V("adj_knobs", true) then pcall(resetFx); pcall(loudEq) end
end

------------------------------------------------------------------------------------------
-- KNOBS (EQ / FILTER / ECHO / REVERB) - turned with live feedback from their value label
------------------------------------------------------------------------------------------
local function parseKnob(t)
    if not t then return nil end
    local u = t:upper()
    if u == "OFF" then return 0 end
    if u:find("KILL", 1, true) then return -99 end
    local n = tonumber(t:match("[%+%-]?%d+%.?%d*"))
    if not n then return nil end
    if u:find("LPF", 1, true) then n = -math.abs(n) end
    return n
end

local function knobParts(fr)
    if not fr then return nil end
    local name, val, btn
    for _, c in ipairs(fr:GetChildren()) do
        if c.ClassName == "TextLabel" then if not name then name = c elseif not val then val = c end
        elseif c.ClassName == "TextButton" then btn = c end
    end
    return val, btn, name and T(name)
end

local function knobFrame(side, kind)
    local m = readMixer(); if not m then return nil end
    if kind == "ECHO" or kind == "REVERB" then return m[kind] end
    local e = m.eq[side] and m.eq[side][kind]
    return e and e.o
end

local function knobGet(fr) local val = knobParts(fr); return val and parseKnob(T(val)) end

S.gain = {}
-- turn a knob to `target` over `dur` seconds (vertical drag, learns direction + speed)
local function knobTo(fr, target, dur, tol)
    tol = tol or 2
    local val, btn, kind = knobParts(fr)
    if not val or not btn then return false end
    local function read()
        local v = parseKnob(T(val))
        if v and v < -50 then v = -50 end -- KILL
        return v
    end
    local v0 = read(); if not v0 then return false end
    if math.abs(v0 - target) <= tol then return true end
    local x, y, w, h = P(btn); if not x then return false end
    kind = (kind == "HI" or kind == "MID" or kind == "LO") and "EQ" or (kind or "?")
    moveTo(x + w / 2, y + h / 2); task.wait(0.15)
    mousemoverel(1, 0); task.wait(0.04); mousemoverel(-1, 0); task.wait(0.06)
    mouse1press(); task.wait(0.05)
    local ok, err = pcall(function()
        local gain = S.gain[kind] -- value change per px of UPWARD drag
        if not gain then
            local dy = 0
            for _ = 1, 15 do
                local st = (target > v0) and -3 or 3
                mousemoverel(0, st); dy = dy + st; hold(0.08)
                local v2 = read()
                if v2 and math.abs(v2 - v0) >= 1 and v2 > -50 and v0 > -50 then gain = (v2 - v0) / (-dy); break end
            end
            if not gain or gain == 0 then assert(false, "knob didn't respond to dragging") end
            S.gain[kind] = gain
            log(("Learned %s knob: %.2f per px"):format(kind, gain))
        end
        -- smooth sweep in small steps (big jumps get dropped by the game)
        local cur = read() or v0
        local totalPx = -(target - cur) / gain
        local n = math.max(1, math.ceil(math.abs(totalPx) / 5), math.floor(dur / 0.04))
        local done = 0
        for i = 1, n do
            local step = math.floor(totalPx * 0.9 * i / n - done + 0.5) -- aim 90%, then correct
            if step ~= 0 then mousemoverel(0, step); done = done + step end
            hold(math.max(0.03, dur / n))
        end
        -- settle + damped correction, stop if the knob stops moving (end of its range)
        local last, stall = nil, 0
        for _ = 1, 25 do
            hold(0.09)
            local vv = read(); if not vv then break end
            local e = target - vv
            if math.abs(e) <= tol then break end
            if last and math.abs(vv - last) < 0.5 then
                stall = stall + 1
                if stall >= 3 then break end
            else stall = 0 end
            last = vv
            local st = -e / gain * 0.7
            st = math.max(-10, math.min(10, st))
            if math.abs(st) < 1 then st = st > 0 and 1 or -1 end
            mousemoverel(0, math.floor(st + 0.5))
        end
    end)
    task.wait(0.03); mouse1release()
    if not ok then log("Knob " .. tostring(kind) .. ": " .. tostring(err)); return false end
    return true
end

local function knob(side, kind, target, dur, tol) return knobTo(knobFrame(side, kind), target, dur or 0.15, tol) end

local FILT_LP, FILT_HP = -40, 40 -- filter targets (LPF = negative, HPF = positive)

resetFx = function()
    knob("A", "FILTER", 0, 0.1); knob("B", "FILTER", 0, 0.1)
    knob(nil, "ECHO", 0, 0.1); knob(nil, "REVERB", 0, 0.1)
end

loudEq = function()
    for _, side in ipairs({ "A", "B" }) do
        knob(side, "LO", 6, 0.15); knob(side, "MID", 0, 0.15); knob(side, "HI", 3, 0.15)
    end
end

------------------------------------------------------------------------------------------
-- TRACK BROWSER
------------------------------------------------------------------------------------------
local function browser() local r = root(); return r and r:FindFirstChild("TrackBrowser") end
local function browserFor()
    local tb = browser(); if not tb or not vis(tb) then return nil end
    for _, c in ipairs(tb:GetChildren()) do
        if c.ClassName == "TextLabel" then
            local t = T(c)
            if t and t:find("LOAD DECK", 1, true) then return t:sub(-1) end
        end
    end
    return "?"
end
local function closeBrowser()
    local tb = browser(); if not tb or not vis(tb) then return end
    for _, c in ipairs(tb:GetChildren()) do
        if c.ClassName == "TextButton" then
            local x, y, w, h = P(c)
            if x then clickXY(x + w / 2, y + h / 2) end
            return
        end
    end
end
local function trackList()
    local tb = browser(); if not tb then return nil end
    local best, bh
    for _, c in ipairs(tb:GetChildren()) do
        if c.ClassName == "ScrollingFrame" then
            local _, _, _, h = P(c)
            if h and (not bh or h > bh) then best, bh = c, h end
        end
    end
    return best
end
local function findRow(list, key)
    for _, row in ipairs(list:GetChildren()) do
        if row.ClassName == "TextButton" and vis(row) then
            local lbl = row:FindFirstChildOfClass("TextLabel")
            local t = lbl and T(lbl)
            if t and t:lower():find(key, 1, true) then return row end
        end
    end
end
-- reads every track showing in the browser's current tab: title, BPM, length
local function scanLibrary()
    local list = trackList()
    if not list then return {} end
    local out, seen = {}, {}
    for _, row in ipairs(list:GetChildren()) do
        if row.ClassName == "TextButton" and vis(row) then
            local title, bpm, len, tag
            for _, c in ipairs(row:GetChildren()) do
                if c.ClassName == "TextLabel" then
                    local t = T(c)
                    if t then
                        if not title then title = t
                        elseif not bpm and t:match("^%d+%.?%d*$") and tonumber(t) and tonumber(t) >= 60 then bpm = tonumber(t)
                        elseif t:match("^%d+:%d%d$") then len = t end
                    end
                elseif c.ClassName == "Frame" and not tag then
                    for _, k in ipairs(c:GetChildren()) do
                        if k.ClassName == "TextLabel" then
                            local kt = T(k)
                            if kt and kt ~= "LOADED" and kt ~= "NEW" and not kt:find("DECK", 1, true) then tag = kt:upper(); break end
                        end
                    end
                end
            end
            if title and #title > 2 then
                local key = title:lower()
                if not seen[key] then
                    seen[key] = true
                    local tr = { key = key, name = title, bpm = bpm or 160, len = len, tag = tag }
                    tr.style = styleOf(tr)
                    out[#out + 1] = tr
                end
            end
        end
    end
    return out
end

-- camera zoom distance: if a scroll changes it, the mouse was over the game world (browser closed)
local function zoomDist()
    local ok, d = pcall(function()
        local cam = workspace.CurrentCamera.CFrame.Position
        local ch = LP.Character
        local part = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head")
        local p = part.Position
        local dx, dy, dz = cam.X - p.X, cam.Y - p.Y, cam.Z - p.Z
        return math.sqrt(dx * dx + dy * dy + dz * dz)
    end)
    if ok and type(d) == "number" then return d end
end
-- scroll, but undo it if it clearly zoomed the camera. returns false if the browser isn't there
local function safeScroll(amount)
    local z0 = zoomDist()
    mousescroll(amount)
    hold(0.1)
    local z1 = zoomDist()
    if z0 and z1 and math.abs(z1 - z0) > math.max(1.0, z0 * 0.1) then
        mousescroll(-amount); hold(0.1)
        log(("Scroll zoomed the camera (%.1f -> %.1f), undid it - browser must be closed"):format(z0, z1))
        return false
    end
    return true
end

-- returns true (row in view), "closed" (browser not open), or false (gave up)
local function scrollIntoView(list, row)
    local lx, ly, lw, lh = P(list)
    if not lx or lw < 100 or lh < 60 then log("Track list box looks wrong - not scrolling"); return false end
    moveTo(lx + lw / 2, ly + lh / 2) -- park the mouse inside the list once
    task.wait(0.05)
    local stuck = 0
    for _ = 1, 90 do
        local _, y, _, h = P(row)
        if not y then return false end
        local cy = y + h / 2
        local mid = ly + lh / 2
        if cy > ly + h * 0.6 and cy < ly + lh - h * 0.6 then return true end
        local dist = cy - mid                                   -- + = row is below
        local units = S.scrollAmt
        if S.pxPerUnit then units = math.max(1, math.min(300, math.floor(math.abs(dist) / S.pxPerUnit + 0.5))) end
        local amount = (dist > 0 and -1 or 1) * units * S.scrollDir
        if not safeScroll(amount) then return "closed" end
        hold(0.08) -- let smooth scrolling finish
        local _, y2 = P(row)
        local moved = (y2 or y) - y
        if moved == 0 then
            stuck = stuck + 1
            if not S.pxPerUnit then S.scrollAmt = math.min(S.scrollAmt * 2, 480) end
            if stuck >= 6 then log("List won't scroll any further"); return false end
        else
            stuck = 0
            if (dist > 0 and moved > 0) or (dist < 0 and moved < 0) then
                S.scrollDir = -S.scrollDir                     -- went the wrong way, flip
            else
                S.pxPerUnit = math.abs(moved) / units          -- learn scroll speed
            end
        end
    end
    return false
end

-- SEARCH-BOX LOADING: type the song name, then click the first result (no scrolling needed)
local function browserParts()
    local tb = browser(); if not tb then return nil end
    local label, box, sfs = nil, nil, {}
    for _, c in ipairs(tb:GetChildren()) do
        if c.ClassName == "TextLabel" then
            local t = T(c)
            if t and t:find("LOAD DECK", 1, true) then label = c end
        elseif c.ClassName == "TextBox" then box = c
        elseif c.ClassName == "ScrollingFrame" then sfs[#sfs + 1] = c end
    end
    local tabs, list, th, lh
    for _, sf in ipairs(sfs) do
        local _, _, _, h = P(sf)
        if h then
            if not lh or h > lh then
                if list then tabs, th = list, lh end
                list, lh = sf, h
            elseif not th or h < th then tabs, th = sf, h end
        end
    end
    return tb, label, box, tabs, list
end
local function boxText(box)
    if not box then return nil end
    local ok, t = pcall(function() return box.Text end)
    if ok and type(t) == "string" then return t end
end
local function vkFor(ch)
    if ch:match("%a") then return string.byte(ch:upper()) end
    if ch:match("%d") then return string.byte(ch) end
    if ch == " " then return 0x20 end
end
local function typeText(str) for i = 1, #str do local vk = vkFor(str:sub(i, i)); if vk then tap(vk); task.wait(0.035) end end end
local function searchTerm(t)
    local k = t.search or t.key
    k = k:match("^(.-)%s+%-%s+") or k        -- "blow - turbo" -> "blow"
    k = k:gsub("[^%w ]", ""):gsub("%s+", " ")
    return k
end

local function trySearchPick(side, t)
    local tb, label, box, tabs, list = browserParts()
    if not (tb and label and tabs and list) then return "fail" end
    if boxText(box) == nil then return "nosearch" end    -- Matcha can't read the box: use scrolling instead
    local _, ly, _, lh = P(label)
    local _, ty = P(tabs)
    local bx, _, bw = P(tb)
    if not (ly and ty and bx) then return "fail" end
    local sx, sy = bx + bw * 0.4, (ly + lh) + 0.6 * (ty - (ly + lh))
    clickXY(sx, sy); hold(0.25)                          -- focus the search box
    keypress(0x11); tap(0x41); keyrelease(0x11); tap(0x08); hold(0.1) -- select all + delete
    local term = searchTerm(t)
    tap(vkFor(term:sub(1, 1)) or 0x20); hold(0.2)
    local bt = (boxText(box) or ""):lower()
    if not bt:find(term:sub(1, 1), 1, true) then return "closed" end -- box didn't take the typing
    typeText(term:sub(2))
    hold(0.7)                                             -- let the list filter
    local lx, lyy, lw = P(list)
    clickXY(lx + lw * 0.25, lyy + 22)                     -- first result
    for _ = 1, 16 do
        hold(0.25)
        local d = readDeck(side)
        if d and d.tl:find(t.key, 1, true) then return "ok" end
    end
    return "noload"
end

-- click the browser tab we need: 2nd tab = "All", 3rd tab = "Favorites"
local function selectTab()
    local _, _, _, tabs = browserParts()
    if not tabs then return end
    local btns = {}
    for _, c in ipairs(tabs:GetChildren()) do
        if c.ClassName == "TextButton" then
            local x, y, w, h = P(c)
            if x and w > 5 then btns[#btns + 1] = { x = x, y = y, w = w, h = h } end
        end
    end
    table.sort(btns, function(a, b) return a.x < b.x end)
    local want = S.libMode and 2 or 3
    local b = btns[want]
    if b then clickXY(b.x + b.w / 2, b.y + b.h / 2); hold(0.5) end
end

-- one attempt at clicking the track in the (hopefully open) browser
local function tryPick(side, t)
    local list = trackList()
    local row = list and findRow(list, t.key)
    if not row then return "norow" end
    local r = scrollIntoView(list, row)
    if r ~= true then return r == "closed" and "closed" or "fail" end
    local x, y, w, h = P(row)
    for _ = 1, 10 do -- let the list settle
        hold(0.12)
        local x2, y2 = P(row)
        if x2 == x and y2 == y then break end
        x, y = x2, y2
    end
    x, y, w, h = P(row)
    clickXY(x + w * 0.2, y + h / 2) -- title area (headphone + star are on the right)
    for _ = 1, 16 do
        hold(0.25)
        local d = readDeck(side)
        if d and d.tl:find(t.key, 1, true) then return "ok" end
    end
    return "noload"
end

-- Matcha can't see if the browser is open, so: click the deck bar, try, and if it was the
-- wrong state (camera moved / nothing loaded) click the bar again and retry.
local function loadTrack(side, t)
    for attempt = 1, 4 do
        local d = readDeck(side)
        if d and d.tl:find(t.key, 1, true) then return true end
        if not d or not d.header then log("Deck " .. side .. " browse bar not found"); return false end
        if S.browser ~= side then
            S.status = "Opening deck " .. side .. " browser (try " .. attempt .. ")"
            clickBtn(d.header); hold(0.9)
            S.browser = side
            pcall(selectTab)
        end
        local r = trySearchPick(side, t)
        if r == "nosearch" or r == "fail" then r = tryPick(side, t) end
        if r == "ok" then S.browser = nil; return true end
        if r == "norow" then log("'" .. t.name .. "' isn't in the track list"); S.browser = nil; return false end
        log("Load try " .. attempt .. " for deck " .. side .. ": " .. r .. " - toggling the browser")
        S.browser = nil
    end
    log("Gave up loading '" .. t.name .. "'")
    return false
end

------------------------------------------------------------------------------------------
-- RAVE FX
------------------------------------------------------------------------------------------
local function strobeBurst(sec) tap(VK.STROBE); hold(sec); tap(VK.STROBE) end
local function clickNamed(name)
    local r = root(); local pn = r and r:FindFirstChild("Panel"); local b = pn and pn:FindFirstChild(name)
    local x, y, w, h = P(b); if x then clickXY(x + w / 2, y + h / 2) end
end
local function dropFx(beat)
    local hype = V("adj_hype", 2)
    if hype <= 0 then return end
    tap(VK.DROP)
    if V("adj_horn", true) then tap(VK.HORN) end
    if hype >= 2 then
        task.spawn(function() pcall(strobeBurst, beat * 8) end)
        if V("adj_pyro", true) then clickNamed("FireButton"); clickNamed("CO2Button") end
    end
    if hype >= 3 then hold(beat * 4); tap(VK.SIREN) end
    S.lastFx = clock()
end

------------------------------------------------------------------------------------------
-- WAVEFORM READING: finds each song's first drop and where its outro starts
------------------------------------------------------------------------------------------
local function mmss(t) return ("%d:%02d"):format(math.floor(t / 60), math.floor(t % 60)) end

local function analyzeWave(side)
    local d = readDeck(side)
    if not d or not d.title or not d.total or d.total <= 0 then return nil end
    if S.wave[d.title] then return S.wave[d.title] end
    local r = root(); local pn = r and r:FindFirstChild("Panel")
    local deck = pn and pn:FindFirstChild("Deck" .. side)
    if not deck then return nil end
    local wf, most
    for _, c in ipairs(deck:GetChildren()) do
        if c.ClassName == "Frame" then
            local n = #c:GetChildren()
            if not most or n > most then wf, most = c, n end
        end
    end
    if not wf or most < 40 then return nil end
    local wx, _, ww = P(wf)
    if not wx or ww < 50 then return nil end
    local cols, keys = {}, {}
    for _, c in ipairs(wf:GetChildren()) do
        if c.ClassName == "Frame" and c.Name == "Frame" then
            local x, _, w, h = P(c)
            if x and w >= 2 and w <= 4 and h then
                local k = math.floor(x - wx + 0.5)
                if cols[k] == nil then cols[k] = h; keys[#keys + 1] = k elseif h > cols[k] then cols[k] = h end
            end
        end
    end
    table.sort(keys)
    local n = #keys
    if n < 30 then return nil end
    local sm, peak = {}, 0
    for i = 1, n do
        local a, c = 0, 0
        for j = math.max(1, i - 2), math.min(n, i + 2) do a = a + cols[keys[j]]; c = c + 1 end
        sm[i] = a / c
        if sm[i] > peak then peak = sm[i] end
    end
    if peak <= 0 then return nil end
    local function tOf(i) return math.max(0, math.min(d.total, keys[i] / ww * d.total)) end
    local outro, drop
    for i = n, math.floor(n * 0.5), -1 do
        if sm[i] >= 0.6 * peak then outro = tOf(math.min(n, i + 1)); break end
    end
    for i = math.floor(n * 0.04) + 1, math.floor(n * 0.7) do
        if sm[i] >= 0.75 * peak and (sm[i + 1] or 0) >= 0.7 * peak and (sm[i + 2] or 0) >= 0.7 * peak then drop = tOf(i); break end
    end
    -- every drop = energy jumping from a low section (breakdown) to a high one
    local drops, wasLow = {}, true
    for i = 1, n do
        if sm[i] < 0.45 * peak then wasLow = true
        elseif wasLow and sm[i] >= 0.72 * peak then
            local t = tOf(i)
            if t > 3 then drops[#drops + 1] = t end
            wasLow = false
        end
    end
    if not drop then drop = drops[1] end
    local info = { outro = outro, drop = drop, drops = drops }
    S.wave[d.title] = info
    local dl = {}
    for _, t in ipairs(drops) do dl[#dl + 1] = mmss(t) end
    log(("Waveform '%s': drops at %s | outro %s | length %s"):format(d.title,
        #dl > 0 and table.concat(dl, ", ") or "?", outro and mmss(outro) or "?", mmss(d.total)))
    return info
end

-- hard cuts: jump the (paused) incoming song to its first drop
local function dropStart(inS)
    if not V("adj_dropstart", true) then return end
    local d = readDeck(inS)
    local wv = d and d.title and S.wave[d.title]
    if not (d and d.seek and d.total and d.total > 0 and wv and wv.drop and wv.drop > 3) then return end
    local x = d.seek.x + (wv.drop - 0.3) / d.total * d.seek.w
    clickXY(x, d.seek.cy)
    log("Cued deck " .. inS .. " to its drop at " .. mmss(wv.drop))
end

------------------------------------------------------------------------------------------
-- TRANSITIONS
------------------------------------------------------------------------------------------
local function sideV(s) return s == "A" and 0 or 1 end

local function doBlend(outS, inS, bars, beat)
    local total = bars * 4 * beat
    local t0 = clock()
    S.status = ("BLEND (%d bars) -> %s"):format(bars, S.nextT.name)
    local m = readMixer()
    setKill(inS, "LO", true)
    local I = readDeck(inS)
    if I and I.sync then clickBtn(I.sync) end
    setPlaying(inS, true)
    if m and m.xfade then sliderDrag(m.xfade, 0.5, total * 0.4) end
    waitUntil(t0 + total * 0.5)                         -- bass swap
    setKill(outS, "LO", true)
    setKill(inS, "LO", false)
    if V("adj_hype", 2) >= 2 then task.spawn(function() pcall(strobeBurst, beat * 2) end) end
    waitUntil(t0 + total * 0.6)
    m = readMixer()
    if m and m.xfade then sliderDrag(m.xfade, sideV(inS), total * 0.35) end
    waitUntil(t0 + total)
    setPlaying(outS, false)
    unkillAll(outS)
    if V("adj_reset", true) then local d = readDeck(inS); if d and d.reset then clickBtn(d.reset) end end
    dropFx(beat)
    if V("adj_knobs", true) then pcall(resetFx) end -- make sure nothing is left stuck
end

-- FILTER SWEEP BLEND: old track thins out (HPF), new one comes in muffled (LPF) then opens up
local function doFilterBlend(outS, inS, bars, beat)
    local total = bars * 4 * beat
    local t0 = clock()
    S.status = ("FILTER BLEND (%d bars) -> %s"):format(bars, S.nextT.name)
    knob(inS, "FILTER", FILT_LP, 0.15, 3)
    setKill(inS, "LO", true)
    local I = readDeck(inS)
    if I and I.sync then clickBtn(I.sync) end
    setPlaying(inS, true)
    local m = readMixer()
    if m and m.xfade then sliderDrag(m.xfade, 0.5, total * 0.25) end
    knob(outS, "FILTER", FILT_HP, total * 0.3, 3)            -- old track sweeps up
    waitUntil(t0 + total * 0.6)                              -- bass swap
    setKill(outS, "LO", true); setKill(inS, "LO", false)
    if V("adj_hype", 2) >= 2 then task.spawn(function() pcall(strobeBurst, beat * 2) end) end
    knob(inS, "FILTER", 0, total * 0.25, 3)                  -- new track opens up
    m = readMixer()
    if m and m.xfade then sliderDrag(m.xfade, sideV(inS), total * 0.1) end
    waitUntil(t0 + total)
    setPlaying(outS, false)
    unkillAll(outS)
    knob(outS, "FILTER", 0, 0.1, 3)
    if V("adj_reset", true) then local d = readDeck(inS); if d and d.reset then clickBtn(d.reset) end end
    dropFx(beat)
    if V("adj_knobs", true) then pcall(resetFx) end -- make sure nothing is left stuck
end

-- ECHO OUT: sweep + reverb wash on the old track, echo throw, slam the new one on the drop
local function doEchoOut(outS, inS, bars, beat)
    local bar = 4 * beat
    local k = (bars or 4) / 4 -- 4 bars normally, shorter when skipping
    local t0 = clock()
    S.status = ("ECHO OUT -> %s (%.0f BPM)"):format(S.nextT.name, S.nextT.bpm)
    pcall(dropStart, inS)
    knob(outS, "FILTER", FILT_HP, bar * 2 * k, 3)                -- 2-bar riser
    knob(nil, "REVERB", 50, bar * 0.5 * k, 3)
    waitUntil(t0 + bar * 3 * k)
    if V("adj_hype", 2) >= 1 then tap(VK.STROBE) end
    setKill(outS, "LO", true)
    waitUntil(t0 + bar * 3.5 * k)
    knob(nil, "ECHO", 100, 0.12, 5)                          -- echo throw
    waitUntil(t0 + bar * 4 * k)                                  -- THE DROP
    setPlaying(outS, false)
    setPlaying(inS, true)
    local m = readMixer()
    if m and m.xfade then sliderDrag(m.xfade, sideV(inS), 0.06) end
    if V("adj_hype", 2) >= 1 then tap(VK.STROBE) end
    dropFx(60 / S.nextT.bpm)
    knob(nil, "REVERB", 0, 0.1, 3)
    knob(outS, "FILTER", 0, 0.1, 3)
    unkillAll(outS)
    hold(bar)
    knob(nil, "ECHO", 0, 0.5, 3)                              -- let the echo tail ring, then clean up
    if V("adj_knobs", true) then pcall(resetFx) end -- make sure nothing is left stuck
end

-- MID-SONG TRICKS (crazy mode)
local function trickFilterDip(side, beat)
    S.status = "TRICK: filter build + drop"
    knob(side, "FILTER", FILT_HP, beat * 8, 3)               -- 2-bar build
    if V("adj_hype", 2) >= 2 then tap(VK.STROBE) end
    hold(beat * 0.5)
    knob(side, "FILTER", 0, 0.05, 3)                         -- snap back on the drop
    if V("adj_hype", 2) >= 2 then tap(VK.STROBE) end
    tap(VK.DROP)
end
local function trickEchoThrow(side, beat)
    S.status = "TRICK: echo throw"
    knob(nil, "ECHO", 70, 0.1, 5)
    hold(beat * 2)
    knob(nil, "ECHO", 0, beat * 2, 3)
end
local function trickBassDrop(side, beat)
    S.status = "TRICK: bass cut + slam"
    setKill(side, "LO", true)
    hold(beat * 4)
    setKill(side, "LO", false)
    tap(VK.DROP)
    if V("adj_horn", true) then tap(VK.HORN) end
end
local function trickLowpass(side, beat)
    S.status = "TRICK: underwater lowpass"
    knob(side, "FILTER", FILT_LP, beat * 4, 3)
    hold(beat * 4)
    knob(side, "FILTER", 0, beat * 2, 3)
    tap(VK.DROP)
end
local TRICKS = { trickFilterDip, trickEchoThrow, trickBassDrop, trickLowpass }

local function doCut(outS, inS, bars, beat)
    local bar = 4 * beat
    local k = (bars or 4) / 4 -- 4 bars normally, shorter when skipping
    local t0 = clock()
    S.status = ("HARD CUT -> %s (%.0f BPM)"):format(S.nextT.name, S.nextT.bpm)
    pcall(dropStart, inS)
    waitUntil(t0 + bar * 2 * k)
    setKill(outS, "LO", true)                           -- pull the kick for tension
    waitUntil(t0 + bar * 3 * k)
    if V("adj_hype", 2) >= 1 then tap(VK.STROBE) end
    waitUntil(t0 + bar * 4 * k)                             -- THE DROP
    setPlaying(inS, true)
    local m = readMixer()
    if m and m.xfade then sliderDrag(m.xfade, sideV(inS), 0.06) end
    setPlaying(outS, false)
    if V("adj_hype", 2) >= 1 then tap(VK.STROBE) end
    dropFx(60 / S.nextT.bpm)
    unkillAll(outS)
    if V("adj_knobs", true) then pcall(resetFx) end -- make sure nothing is left stuck
end

------------------------------------------------------------------------------------------
-- SETLIST
------------------------------------------------------------------------------------------
local function shuffle(t) for i = #t, 2, -1 do local j = math.random(i); t[i], t[j] = t[j], t[i] end return t end
local function buildSet()
    local order = V("adj_order", 0)                -- 0 smart, 1 build-up, 2 shuffled
    local minBpm = V("adj_minbpm", 0)              -- 0 = every song
    S.smart = (order == 0)
    S.played, S.setStart = {}, clock()
    local source = TRACKS
    S.libMode = (V("adj_lib", 0) == 1)
    if S.libMode then
        local lib = scanLibrary()
        if #lib > 0 then
            source = lib; S.library = lib
            log("Whole library: " .. #lib .. " songs (the browser will be switched to the All tab)")
        else
            S.libMode = false
            log("Couldn't read the library (open the track browser once) - using your favorites")
        end
    end
    local list = {}
    for _, t in ipairs(source) do
        t.style = t.style or styleOf(t)
        if (t.bpm or 0) >= minBpm - 0.5 then list[#list + 1] = t end
    end
    if #list == 0 then
        log("No songs at " .. minBpm .. "+ BPM - using every song instead")
        for _, t in ipairs(source) do list[#list + 1] = t end
    end
    table.sort(list, function(a, b) return a.bpm < b.bpm end)
    if order == 2 then
        list = shuffle(list)
    elseif order == 1 then
        local tiers, ord = {}, {}
        for _, t in ipairs(list) do
            local k = math.floor(t.bpm / 10)
            if not tiers[k] then tiers[k] = {}; ord[#ord + 1] = k end
            table.insert(tiers[k], t)
        end
        list = {}
        for _, k in ipairs(ord) do for _, t in ipairs(shuffle(tiers[k])) do list[#list + 1] = t end end
    end
    log(("Set: %d songs%s, order: %s"):format(#list, minBpm > 0 and (" at " .. minBpm .. "+ BPM") or "",
        ({ "Smart", "Build-up", "Shuffled" })[order + 1] or "?"))
    return list
end
local function matchTrack(d)
    if d and d.title then
        for _, t in ipairs(S.set or {}) do if d.tl:find(t.key, 1, true) or t.key:find(d.tl, 1, true) then return t end end
        for _, t in ipairs(TRACKS) do if d.tl:find(t.key, 1, true) then return t end end
        return { key = "?", name = d.title, bpm = d.bpm or 160 }
    end
end
local function indexOf(t) for i, x in ipairs(S.set) do if x == t then return i end end return 0 end
-- SMART PICK: score every song for how well it follows the current one
local function smartPick(cur)
    cur = cur or { bpm = 150, style = "techno" }
    local minB, maxB = math.huge, 0
    for _, t in ipairs(S.set) do minB = math.min(minB, t.bpm); maxB = math.max(maxB, t.bpm) end
    local nPlayed = 0
    for _ in pairs(S.played) do nPlayed = nPlayed + 1 end
    local p = math.min(1, nPlayed / math.max(1, #S.set - 1))
    local target = minB + (maxB - minB) * (p ^ 0.8)            -- energy builds across the whole set
    local best, bs
    for _, t in ipairs(S.set) do
        if t.key ~= cur.key and not S.played[t.key] then
            local gap = (t.bpm - (cur.bpm or 150)) / (cur.bpm or 150) * 100
            local sc = -math.abs(t.bpm - target) * 0.5           -- follow the energy curve
            if gap >= -1 and gap <= 6 then sc = sc + 12          -- smooth step up = perfect
            elseif math.abs(gap) <= V("adj_blendmax", 5) then sc = sc + 6
            elseif gap > 6 and gap <= 20 then sc = sc + 3        -- big jump up = hard cut moment
            elseif gap < -8 then sc = sc - 8 end                 -- big drop down kills the vibe
            if t.style == cur.style then sc = sc + 5 end
            if t.tag and t.tag == cur.tag then sc = sc + 2 end
            sc = sc + math.random() * 4                          -- a bit of surprise
            if not bs or sc > bs then best, bs = t, sc end
        end
    end
    return best
end

local function nextTrack()
    if S.smart then
        local t = smartPick(S.liveTrack)
        if t then return t, 0 end
        -- every song in the set has played
        if not V("adj_loop", false) then return nil end
        S.played = {}
        if S.liveTrack and S.liveTrack.key then S.played[S.liveTrack.key] = true end
        log("Played every song in the set - starting a new round")
        t = smartPick(S.liveTrack)
        if t then return t, 0 end
        return nil
    end
    local n = S.idx + 1
    if n > #S.set then if not V("adj_loop", false) then return nil end; n = 1 end
    return S.set[n], n
end

local function stopDJ(msg)
    S.status = msg; log(msg)
    S.running = false; S.forceOn = false
    CFG["adj_on"] = false
end

------------------------------------------------------------------------------------------
-- BIG WAVEFORM LANES (top of the console): ~32s each side of the playhead, with bar lines.
-- Used to time drops to a fraction of a second and snap them to the bar grid.
------------------------------------------------------------------------------------------
local function laneRead(side)
    local r = root(); local pn = r and r:FindFirstChild("Panel")
    local wfs = pn and pn:FindFirstChild("Waveforms")
    local lane = wfs and wfs:FindFirstChild("Lane" .. side)
    if not lane then return nil end
    local lx, _, lw, lh = P(lane)
    if not lx or lw < 100 then return nil end
    local zoom = 32
    local zl = wfs:FindFirstChild("ZoomLabel")
    local zn = zl and T(zl) and tonumber(T(zl):match("(%d+)"))
    if zn and zn > 0 then zoom = zn end
    local pps = lw / (2 * zoom)
    local cont, most, phx = nil, nil, nil
    local lines = {}
    for _, c in ipairs(lane:GetChildren()) do
        if c.ClassName == "Frame" then
            local nk = #c:GetChildren()
            if not most or nk > most then cont, most = c, nk end
            local x, _, w, h = P(c)
            if x and h and h >= lh - 3 then
                if w >= 5 and w <= 9 then phx = x + w / 2
                elseif w <= 1 then lines[#lines + 1] = x end
            end
        end
    end
    if not cont or most < 20 then return nil end
    phx = phx or (lx + lw / 2)
    local cols = {}
    for _, b in ipairs(cont:GetChildren()) do
        if b.ClassName == "Frame" then
            local x, _, w, h = P(b)
            if x and w and w <= 2 and h then cols[#cols + 1] = { t = (x - phx) / pps, h = h } end
        end
    end
    table.sort(cols, function(a, b) return a.t < b.t end)
    local grid = {}
    for _, x in ipairs(lines) do
        local t = (x - phx) / pps
        if math.abs(t) > 0.15 then grid[#grid + 1] = t end -- skip the playhead line itself
    end
    table.sort(grid)
    return cols, grid
end

-- seconds until the drop nearest `expect` (seconds ahead), snapped to the bar grid
local function laneDropAhead(side, expect, minA, maxA)
    local cols, grid = laneRead(side)
    if not cols or #cols < 30 then return nil end
    local peak = 0
    local sm = {}
    for i = 1, #cols do
        local a, c = 0, 0
        for j = math.max(1, i - 3), math.min(#cols, i + 3) do a = a + cols[j].h; c = c + 1 end
        sm[i] = a / c
        if sm[i] > peak then peak = sm[i] end
    end
    if peak <= 0 then return nil end
    local best, bd
    local lowT = nil
    for i = 1, #cols do
        local t = cols[i].t
        if sm[i] < 0.45 * peak then lowT = t
        elseif lowT and sm[i] >= 0.7 * peak and t - lowT < 4 then
            if t >= minA and t <= maxA then
                local dd = expect and math.abs(t - expect) or t
                if not bd or dd < bd then best, bd = t, dd end
            end
            lowT = nil
        end
    end
    if not best then return nil end
    -- snap to the nearest bar line
    local snap, sd = nil, nil
    for _, g in ipairs(grid or {}) do
        local dd = math.abs(g - best)
        if not sd or dd < sd then snap, sd = g, dd end
    end
    if snap and sd < 0.9 then best = snap end
    return best
end

-- precise song position (seconds) using when the time label last ticked
local function preciseElapsed(side, d)
    local tr = PLAY[side]
    if not d.elapsed then return nil end
    if d.playing and tr.changed and tr.changed > 0 then return d.elapsed + math.min(0.99, clock() - tr.changed) end
    return d.elapsed
end

-- seek a paused deck to a song time using its little waveform
local function seekDeck(side, t)
    local d = readDeck(side)
    if not (d and d.seek and d.total and d.total > 0) then return false end
    t = math.max(0, math.min(d.total - 1, t))
    clickXY(d.seek.x + t / d.total * d.seek.w, d.seek.cy)
    return true
end

-- DROP-TO-DROP: the new song's drop lands exactly on the old song's drop
local function doDropMix(outS, inS, _, beat)
    local plan = S.curPlan or {}
    local bar = 4 * beat
    local blend = plan.blend
    local leadIn = blend and plan.bars * bar or 2 * bar             -- how much of the new song plays before its drop
    S.status = ("DROP MIX -> %s (%s)"):format(S.nextT.name, blend and "blend into the drop" or "drop swap")
    local m = readMixer()
    if m and m.xfade then sliderDrag(m.xfade, sideV(outS), 0.1) end -- new song silent until we say so
    -- 1) cue the new song leadIn seconds before its drop
    local I = readDeck(inS)
    if I and I.reset and not blend then clickBtn(I.reset) end          -- drop swaps play at native tempo
    seekDeck(inS, (plan.inDrop or leadIn) - leadIn - 0.3)
    hold(0.6)
    if blend then
        setKill(inS, "LO", true)
        if V("adj_knobs", true) then knob(inS, "FILTER", FILT_LP, 0.2, 3) end
        I = readDeck(inS); if I and I.sync then clickBtn(I.sync) end
    end
    -- 2) exact time until the new song's drop (track seconds), from lane B
    local aheadIn = laneDropAhead(inS, leadIn, 0.3, 31) or leadIn
    local rate = blend and ((readDeck(outS).bpm or S.liveTrack.bpm or 160) / (S.nextT.bpm or 160)) or 1
    local realIn = aheadIn / rate
    -- 3) exact time until the old song's drop, from lane A (fallback: the time label)
    local O = readDeck(outS)
    local el = preciseElapsed(outS, O) or 0
    local expect = (plan.outDrop or el) - el
    local aheadOut = (expect < 31) and laneDropAhead(outS, expect, 0.2, 31) or nil
    local tDrop = clock() + (aheadOut or expect)
    log(("Drop mix: old drop in %.1fs (%s), new drop %.1fs after start"):format(tDrop - clock(), aheadOut and "lane" or "label", realIn))
    -- 4) start the new song so both drops line up
    local startAt = tDrop - realIn
    if startAt < clock() then startAt = clock() end
    -- tension on the old song over the last bars before the drop
    local riseAt = tDrop - math.min(4 * bar, tDrop - clock())
    if blend then
        waitUntil(startAt)
        setPlaying(inS, true)
        local fadeTime = math.max(0.5, (tDrop - clock()) * 0.6)
        if m and m.xfade then sliderDrag(m.xfade, 0.5, fadeTime) end
        waitUntil(riseAt)
        if V("adj_knobs", true) then knob(outS, "FILTER", FILT_HP, math.max(0.3, tDrop - clock() - 0.4), 3) end
    else
        if V("adj_knobs", true) then
            waitUntil(math.min(riseAt, startAt))
            knob(outS, "FILTER", FILT_HP, math.max(0.3, math.min(startAt, tDrop) - clock() - 0.2), 3)
        end
        waitUntil(startAt)
        setPlaying(inS, true)                                       -- plays silently on the far side
        if V("adj_hype", 2) >= 1 then
            waitUntil(tDrop - bar); tap(VK.STROBE)
        end
    end
    -- 5) THE DROP: swap everything at once
    waitUntil(tDrop - 0.05)
    m = readMixer()
    if m and m.xfade then sliderDrag(m.xfade, sideV(inS), 0.05) end
    setKill(inS, "LO", false)
    setPlaying(outS, false)
    if not blend and V("adj_hype", 2) >= 1 then tap(VK.STROBE) end
    dropFx(60 / (S.nextT.bpm or 160))
    if V("adj_knobs", true) then knob(inS, "FILTER", 0, 0.1, 3); knob(outS, "FILTER", 0, 0.1, 3) end
    unkillAll(outS)
    if blend and V("adj_reset", true) then
        -- after a few bars, ease back to the new song's own tempo
        hold(bar * 4)
        local d = readDeck(inS); if d and d.reset then clickBtn(d.reset) end
    end
    if V("adj_knobs", true) then pcall(resetFx) end
end

------------------------------------------------------------------------------------------
-- TRANSITION PLANNER: picks the move and when to start it
------------------------------------------------------------------------------------------
local function planTransition(cur, nxt, L)
    local beat = 60 / (cur.bpm or 160)
    local signed = ((nxt.bpm or 160) - (cur.bpm or 160)) / (cur.bpm or 160) * 100
    local blendmax = V("adj_blendmax", 5)
    local useKnobs = V("adj_knobs", true)
    local style = V("adj_style2", 0)
    local fn, bars, label
    if style == 0 then -- SMART
        cur.style = cur.style or styleOf(cur); nxt.style = nxt.style or styleOf(nxt)
        if math.abs(signed) <= blendmax then
            if nxt.style == cur.style and useKnobs then fn, label = doFilterBlend, "filter blend"
            else fn, label = doBlend, "bass swap blend" end
            bars = (nxt.style == cur.style) and V("adj_bars", 16) or 8
        elseif signed > 0 then
            fn, bars, label = doCut, 4, "HARD CUT on the drop"
        else
            fn, bars, label = useKnobs and doEchoOut or doCut, 4, useKnobs and "echo out" or "hard cut"
        end
    else
        local st = style - 1 -- 0 mix, 1 filter, 2 echo, 3 bass swap
        local blend = math.abs(signed) <= blendmax
        bars = blend and V("adj_bars", 16) or 4
        if blend then
            if not useKnobs or st == 3 then fn = doBlend
            elseif st == 1 then fn = doFilterBlend
            elseif st == 2 then fn = doEchoOut
            else fn = (math.random() < 0.6) and doFilterBlend or doBlend end
        else
            if not useKnobs or st == 1 then fn = doCut
            else fn = (st == 2 or math.random() < 0.6) and doEchoOut or doCut end
        end
        label = (fn == doCut and "hard cut") or (fn == doEchoOut and "echo out") or (fn == doFilterBlend and "filter blend") or "bass swap blend"
    end
    if fn == doCut or fn == doEchoOut then bars = 4 end

    -- DROP-TO-DROP (default): pick a drop in the playing song and land the new song's drop on it
    local dmode = V("adj_mixout2", 0)
    if dmode == 0 and V("adj_wave", true) then
        local wo = L.title and S.wave[L.title]
        local nd = readDeck(other(S.live))
        local wi = nd and nd.title and S.wave[nd.title]
        if wo and wo.drops and wi and wi.drops and #wi.drops > 0 and L.total then
            local blend = math.abs(signed) <= blendmax
            local bars2 = blend and 8 or 4
            local prep = blend and bars2 * 4 * beat or 4 * 4 * beat
            local el = L.elapsed or 0
            local minPlay = V("adj_minplay", 60)
            local outDrop
            for _, t in ipairs(wo.drops) do
                if t >= el + prep + 8 and t >= minPlay and t <= L.total - 6 then outDrop = t; break end
            end
            local inDrop
            for _, t in ipairs(wi.drops) do
                if t >= (blend and prep + 1 or 4) then inDrop = t; break end
            end
            if outDrop and inDrop then
                local startAt = outDrop - prep - 6                     -- set up ~6s before the build starts
                return { fn = doDropMix, bars = bars2, blend = blend, outDrop = outDrop, inDrop = inDrop,
                         lead = L.total - startAt,
                         label = (blend and "blend into the drop" or "DROP SWAP") .. " at " .. mmss(outDrop) }
            end
        end
    end
    -- WHEN to mix out: at the outro (smooth), right after the last drop, or after a time limit
    local mode = math.max(0, dmode - 1)
    local total = L.total or 0
    local wv = V("adj_wave", true) and L.title and S.wave[L.title]
    local outro = wv and wv.outro
    local tail = (outro and total > 0) and (total - outro) or nil
    local mixEnd = total                                   -- when the new song should have fully taken over
    if mode == 1 and outro then mixEnd = outro; label = label .. " right after the last drop"
    elseif mode == 2 then
        mixEnd = math.min(total, V("adj_maxplay", 90))
        label = label .. " at " .. mmss(mixEnd)
    end
    local lead
    if fn == doCut or fn == doEchoOut then
        local slamAt = mixEnd
        if mode == 0 and tail and tail > 2 and tail < 45 then slamAt = outro; label = label .. " (at the outro)" end
        lead = (total - slamAt) + bars * 4 * beat + 0.4
    else
        if mode == 0 and tail and tail >= 8 and tail <= 70 then
            local b2 = 4
            while b2 < 32 and (b2 * 2) * 4 * beat <= tail do b2 = b2 * 2 end
            bars = b2; label = label .. " over the outro"
        end
        lead = (total - mixEnd) + bars * 4 * beat + 0.4
    end
    return { fn = fn, bars = bars, lead = lead, label = label }
end

------------------------------------------------------------------------------------------
-- BRAIN
------------------------------------------------------------------------------------------
local function startTransition(fn, outS, inS, bars, beat)
    S.busy = true
    S.mixing = true
    task.spawn(function()
        local ok, err = pcall(fn, outS, inS, bars, beat)
        mouse1release()
        if ok then
            S.live, S.liveTrack, S.idx = inS, S.nextT, S.nextI
            if S.played and S.nextT and S.nextT.key then S.played[S.nextT.key] = true end
        elseif not S.panicking then S.status = "Transition stopped: " .. tostring(err); log(S.status) end
        S.nextLoaded = false
        S.mixing = false
        S.busy = false
    end)
end

local function djTick(A, B)
    if not A or not B then S.status = "Open the DJ console (get on the decks)"; return end
    if clock() - S.startT < 2.2 then S.status = "Listening to the decks..."; return end

    -- pick the live deck
    if not S.live then
        local m = readMixer()
        local live
        if A.playing and B.playing then live = ((m and m.xfade and sliderGet(m.xfade)) or 0) < 0.5 and "A" or "B"
        elseif A.playing then live = "A" elseif B.playing then live = "B" end
        if not live then
            -- a deck counts only if its track isn't already finished
            local function usable(d) return d.title and d.remaining and d.remaining > 8 end
            if usable(A) then live = "A"
            elseif usable(B) then live = "B"
            else
                local opener = (S.smart and smartPick(nil)) or S.set[1]
                S.busy = true; S.status = "Loading opener: " .. opener.name
                local ok = loadTrack("A", opener); S.busy = false
                if ok then S.liveTrack = opener end
                if not ok then stopDJ("Couldn't load a track. Load one on deck A yourself, then press F6"); return end
                live = "A"
            end
            S.status = "Pressing PLAY on deck " .. live
            setPlaying(live, true)
        end
        if m and m.xfade then sliderDrag(m.xfade, sideV(live), 0.25) end
        if V("adj_loud", true) then makeLoud() end
        S.live = live
        S.liveTrack = matchTrack(readDeck(live)) or { name = "?", bpm = 160 }
        S.idx = indexOf(S.liveTrack)
        if S.played and S.liveTrack.key then S.played[S.liveTrack.key] = true end
        log("Live deck: " .. live .. " (" .. tostring(S.liveTrack.name) .. ")")
        dropFx(60 / (S.liveTrack.bpm or 160))
        return
    end

    local L = S.live == "A" and A or B
    local inS = other(S.live)
    if not L.remaining then S.status = "Can't read deck " .. S.live .. " time"; return end

    if not L.playing then
        if L.remaining <= 2 then
            if S.nextLoaded then
                setPlaying(inS, true)
                local m = readMixer(); if m and m.xfade then sliderDrag(m.xfade, sideV(inS), 0.06) end
                S.live, S.liveTrack, S.idx, S.nextLoaded = inS, S.nextT, S.nextI, false
            else S.live = nil end
        else
            S.status = "Deck " .. S.live .. " is paused - press its PLAY or Skip"
        end
        return
    end

    -- cue up the next track on the other deck
    if not S.nextLoaded then
        if L.remaining < 12 then S.status = "Too close to the end to load the next track"; return end
        local nt, ni = nextTrack()
        if not nt then
            local cnt = 0
            for _ in pairs(S.played or {}) do cnt = cnt + 1 end
            S.status = "Set finished - played every song (" .. math.max(cnt, #S.set) .. "). Turn on Loop to keep going"
            return
        end
        S.busy = true
        S.status = "Cueing next on deck " .. inS .. ": " .. nt.name .. (S.skip and "  (skip queued)" or "")
        local N = inS == "A" and A or B
        if N.playing then setPlaying(inS, false); hold(0.3) end
        local ok = loadTrack(inS, nt)
        if ok then
            local e1 = readDeck(inS).elapsed; hold(1.4); local d2 = readDeck(inS)
            if d2 and e1 and d2.elapsed and d2.elapsed > e1 then clickBtn(d2.play); PLAY[inS].changed = -100 end -- it auto-played: pause it
            S.nextLoaded, S.nextT, S.nextI = true, nt, ni
            S.plan = nil
            pcall(analyzeWave, inS)
            S.kills[inS] = {}
            S.fails = 0
        else
            S.idx = ni
            if S.played and nt.key then S.played[nt.key] = true end -- don't keep retrying a song that won't load
            S.fails = (S.fails or 0) + 1
            if S.fails >= 3 then stopDJ("Can't load tracks - set the browser tab to Favorites and send Claude the console log") end
        end
        S.busy = false
        return
    end

    local cur = S.liveTrack or { bpm = 160 }
    local beat = 60 / (cur.bpm or 160)
    if L.title and not S.wave[L.title] then pcall(analyzeWave, S.live) end
    if S.plan and S.plan.fn == doDropMix and S.plan.outDrop and L.elapsed and L.elapsed > S.plan.outDrop then S.plan = nil end
    if not S.plan or S.planFor ~= S.nextT then
        S.plan = planTransition(cur, S.nextT, L)
        S.planFor = S.nextT
        log("Plan: " .. S.plan.label .. " into " .. S.nextT.name)
    end
    local plan = S.plan
    local lead = plan.lead
    if S.skip or L.remaining <= lead then
        local bars = plan.bars
        if S.skip and plan.fn == doDropMix then plan.fn = doCut end -- skipping can't wait for a drop
        if S.skip then
            if plan.fn == doEchoOut or plan.fn == doCut then bars = 2 else bars = math.min(bars, 4) end
            log("SKIP -> " .. plan.label .. " into " .. S.nextT.name)
        end
        S.skip = false
        S.plan = nil
        S.curPlan = plan
        startTransition(plan.fn, S.live, inS, bars, beat)
        return
    end

    local cnt = 0
    for _ in pairs(S.played or {}) do cnt = cnt + 1 end
    S.status = ("[%d/%d] %s - %d:%02d left | next: %s (%s in %ds)"):format(
        math.max(1, cnt), #S.set, cur.name or "?", math.floor(L.remaining / 60), math.floor(L.remaining % 60),
        S.nextT.name, plan.label, math.floor(L.remaining - lead))

    if V("adj_knobs", true) and clock() - (S.lastSanity or 0) > 8 then
        S.lastSanity = clock()
        local fv = knobGet(knobFrame(S.live, "FILTER"))
        if fv and math.abs(fv) > 4 then S.status = "Fixing a stuck filter on deck " .. S.live; knob(S.live, "FILTER", 0, 0.3, 2) end
        local ev = knobGet(knobFrame(nil, "ECHO"))
        if ev and ev > 5 then knob(nil, "ECHO", 0, 0.3, 3) end
        local rv = knobGet(knobFrame(nil, "REVERB"))
        if rv and rv > 5 then knob(nil, "REVERB", 0, 0.3, 3) end
    end

    if V("adj_crazy", true) and V("adj_knobs", true) and L.remaining > lead + 20
        and clock() - S.lastFx > V("adj_trickbars", 32) * 4 * beat then
        S.lastFx = clock()
        local trick = TRICKS[math.random(#TRICKS)]
        local side = S.live
        S.busy = true
        task.spawn(function()
            local ok, err = pcall(trick, side, beat)
            mouse1release()
            if not ok then log("Trick stopped: " .. tostring(err)) end
            S.busy = false
        end)
        return
    elseif V("adj_hype", 2) >= 2 and clock() - S.lastFx > 32 * 4 * beat then
        S.lastFx = clock()
        task.spawn(function() pcall(strobeBurst, beat * 4) end)
    end
end

------------------------------------------------------------------------------------------
-- MENU
------------------------------------------------------------------------------------------
local function testClick()
    local d = readDeck("A")
    if not d then S.status = "DJ console not open"; return end
    if not d.play then S.status = "Deck A PLAY not found"; return end
    if not d.elapsed then S.status = "Deck A has no track loaded"; return end
    local e1 = d.elapsed
    task.wait(1.2)
    local was = readDeck("A").elapsed ~= e1
    clickBtn(d.play)
    local e2 = readDeck("A").elapsed
    task.wait(1.6)
    local now = readDeck("A").elapsed ~= e2
    if was ~= now then S.status = "Click WORKS - deck A is now " .. (now and "playing" or "paused")
    else S.status = "Click MISSED - try the Y offset slider (e.g. 30-60) and test again" end
    log(S.status)
end

local function countdown(label)
    for i = 3, 1, -1 do
        S.status = label .. " in " .. i .. "..."
        log(S.status)
        task.wait(1)
    end
end

local function aimTest()
    local d = readDeck("A")
    if not d or not d.header or not d.play then S.status = "Open the DJ console first"; return end
    local _, oy1 = moveTo(d.header.cx, d.header.cy); task.wait(0.8)
    local _, oy2 = moveTo(d.play.cx, d.play.cy)
    local mx, my = mousePos()
    S.status = ("Aim: needed %d px at the top, %d px at PLAY, mouse reads %s"):format(
        math.floor(oy1), math.floor(oy2), mx and (math.floor(mx) .. "," .. math.floor(my)) or "NOTHING")
    log(S.status)
end

local function runTest(label, fn, wait)
    if S.testing then return end
    S.testing = true
    task.spawn(function()
        if wait then countdown(label) end
        local ok, e = pcall(fn)
        if not ok then S.status = label .. " error: " .. tostring(e); log(S.status) end
        S.testing = false
    end)
end

local function selfTest_offset()
    local a, vy = autoYoff()
    log("Click offset: auto=" .. tostring(a) .. " (game height " .. tostring(vy) .. "), using " .. tostring(yoff()))
end
local function selfTest()
    pcall(selfTest_offset)
    local A, B, m = readDeck("A"), readDeck("B"), readMixer()
    local function s(b) return b and (math.floor(b.cx) .. "," .. math.floor(b.cy)) or "MISSING" end
    log("Deck A: title=" .. tostring(A and A.title) .. " time=" .. tostring(A and A.remaining) ..
        " play@" .. s(A and A.play) .. " sync@" .. s(A and A.sync) .. " header@" .. s(A and A.header))
    log("Deck B: title=" .. tostring(B and B.title) .. " time=" .. tostring(B and B.remaining) ..
        " play@" .. s(B and B.play) .. " sync@" .. s(B and B.sync) .. " header@" .. s(B and B.header))
    if m then
        log(("Mixer: xfade=%s master=%s volA=%s volB=%s"):format(
            tostring(m.xfade and sliderGet(m.xfade)), tostring(m.master and sliderGet(m.master, true)),
            tostring(m.volA and sliderGet(m.volA, true)), tostring(m.volB and sliderGet(m.volB, true))))
        local kc = 0
        for _, side in ipairs({ "A", "B" }) do for _, e in pairs(m.eq[side]) do if e.kill then kc = kc + 1 end end end
        log("Kill buttons found: " .. kc .. " (should be 6)")
        local kv = {}
        for _, side in ipairs({ "A", "B" }) do
            for _, b in ipairs({ "HI", "MID", "LO", "FILTER" }) do kv[#kv + 1] = side .. b .. "=" .. tostring(knobGet(knobFrame(side, b))) end
        end
        kv[#kv + 1] = "ECHO=" .. tostring(knobGet(knobFrame(nil, "ECHO")))
        kv[#kv + 1] = "REVERB=" .. tostring(knobGet(knobFrame(nil, "REVERB")))
        log("Knobs: " .. table.concat(kv, " "))
    else log("Mixer: MISSING") end
    S.status = "Self-test printed to console"
end

------------------------------------------------------------------------------------------
-- MAIN LOOP
------------------------------------------------------------------------------------------
-- ON-SCREEN STATUS (Matcha Drawing) so you can see what it's doing with the menu closed
local overlay
pcall(function()
    overlay = Drawing.new("Text")
    overlay.Size = 22
    overlay.Color = Color3.fromRGB(255, 70, 90)
    overlay.Outline = true
    overlay.Center = true
    local w = 1920
    pcall(function() w = workspace.CurrentCamera.ViewportSize.X end)
    overlay.Position = Vector2.new(w / 2, 70)
    overlay.Visible = true
    overlay.Text = "Jbezol Auto-DJ loaded - F6 to start"
end)
local function updateOverlay()
    if not overlay then return end
    pcall(function()
        overlay.Visible = V("adj_overlay", true)
        overlay.Text = "AUTO-DJ: " .. tostring(S.status)
    end)
end

-- PANIC (END): its own loop, so it works even while the script is busy loading / mixing
task.spawn(function()
    while alive() do
        if iskeypressed(VK.PANIC) and not S.panicking then
            S.panicking = true
            S.abort = true
            pcall(mouse1release)
            S.running = false; S.forceOn = false
            CFG["adj_on"] = false
            S.status = "PANIC STOP (END) - everything stopped"
            log(S.status)
            task.wait(1.5)
            S.abort = false
            S.busy = false; S.mixing = false
            S.panicking = false
        end
        task.wait(0.03)
    end
end)

S.loadT = clock()
S.prevOn = true -- treat the saved toggle as "already on" so it can't auto-start
CFG["adj_on"] = false

task.spawn(function()
    while alive() do
        local f6 = iskeypressed(VK.F6)
        if f6 and not S.f6 then
            local want = not (S.running)
            CFG["adj_on"] = want
            S.forceOn = want
            log("F6 -> " .. (want and "ON" or "OFF"))
        end
        S.f6 = f6
        local f10 = iskeypressed(0x79) -- F10 = skip / mix now
        if f10 and not S.f10 then
            if not S.running then S.status = "F10 -> auto DJ isn't running (press F6 first)"
            elseif S.mixing then S.status = "F10 -> already mixing into the next track"
            else
                S.skip = true
                if S.nextLoaded and not S.busy then S.status = "F10 -> skipping now"
                else S.status = "F10 -> skip queued, it'll fire as soon as the next track is ready" end
            end
        end
        S.f10 = f10
        for vk, t in pairs({ [0x76] = { "Aim test", aimTest }, [0x77] = { "Test click", testClick }, [0x73] = { "Self-test", selfTest } }) do
            local down = iskeypressed(vk)
            S.hk = S.hk or {}
            if down and not S.hk[vk] and not S.running then runTest(t[1], t[2], false) end
            S.hk[vk] = down
        end
        local on = V("adj_on", false)
        if S.forceOn ~= nil then
            if on == S.forceOn then S.forceOn = nil else on = S.forceOn end
        end

        -- only start when the toggle is switched ON after loading (or F6), never from a saved setting
        local rising = on and not S.prevOn
        S.prevOn = on
        if clock() - S.loadT < 1.5 then
            if on and S.forceOn == nil then CFG["adj_on"] = false end
            rising = false
        end
        if rising and not S.running then
            S.running, S.startT, S.set, S.idx, S.live, S.nextLoaded = true, clock(), buildSet(), 0, nil, false
            log("STARTED - " .. #S.set .. " tracks in the setlist")
        elseif not on and S.running then
            S.running = false; S.status = "Stopped"
        end

        local A, B
        pcall(function() A = readDeck("A"); B = readDeck("B") end)
        if S.running and not S.busy and not S.abort then
            local ok, err = pcall(djTick, A, B)
            if not ok then
                if not S.panicking then S.status = "Error: " .. tostring(err); log(S.status) end
                S.busy = false
            end
        end
        if S.status ~= S.lastStatus then log(S.status); S.lastStatus = S.status end
        updateOverlay()
        task.wait(0.25)
    end
end)

------------------------------------------------------------------------------------------
-- JBEZOL WINDOW (red + black, drawn over Roblox, mouse controlled, animated)
-- INSERT or RIGHT SHIFT = show/hide. Drag it by the header.
------------------------------------------------------------------------------------------
local CFG_FILE = "jbezol_autodj.cfg"
local function saveCfg()
    pcall(function()
        local t = {}
        for k, v in pairs(CFG) do if k ~= "adj_on" then t[#t + 1] = k .. "=" .. tostring(v) end end
        writefile(CFG_FILE, table.concat(t, "\n"))
    end)
end
local function loadCfg()
    pcall(function()
        if not isfile(CFG_FILE) then return end
        for line in readfile(CFG_FILE):gmatch("[^\n]+") do
            local k, v = line:match("^([%w_]+)=(.*)$")
            if k and k ~= "adj_on" then
                if v == "true" then CFG[k] = true elseif v == "false" then CFG[k] = false else CFG[k] = tonumber(v) or v end
            end
        end
    end)
end
loadCfg()
CFG.adj_on = false

local function knobTest()
    local before = knobGet(knobFrame("A", "FILTER"))
    local ok1 = knob("A", "FILTER", FILT_HP, 0.8, 3)
    local mid = knobGet(knobFrame("A", "FILTER"))
    task.wait(0.5)
    local ok2 = knob("A", "FILTER", 0, 0.5, 3)
    local after = knobGet(knobFrame("A", "FILTER"))
    S.status = ("Knob test: filter A %s -> %s -> %s (%s)"):format(tostring(before), tostring(mid), tostring(after),
        (ok1 and ok2) and "WORKS" or "didn't move - tell Claude")
    log(S.status)
end

-- PAGES: what's on each tab of the window
local PAGES = {
    { name = "AUTO DJ", items = {
        { id = "adj_lib", label = "Songs from", kind = "combo", def = 0, opts = { "My favorites", "Whole library" } },
        { id = "adj_minbpm", label = "Only songs at BPM or faster", kind = "num", def = 0, min = 0, max = 220, step = 5 },
        { id = "adj_order", label = "Order", kind = "combo", def = 0, opts = { "Smart", "Build-up", "Shuffled" } },
        { id = "adj_bars", label = "Blend length (bars)", kind = "num", def = 16, min = 4, max = 32, step = 4 },
        { id = "adj_blendmax", label = "Blend if BPM gap under %", kind = "num", def = 5, min = 1, max = 12, step = 0.5 },
        { id = "adj_reset", label = "Reset pitch after blend", kind = "toggle", def = true },
        { id = "adj_loop", label = "Start over after every song", kind = "toggle", def = false },
        { act = "skip", label = "SKIP / MIX NOW" },
    } },
    { name = "MIXING", items = {
        { id = "adj_style2", label = "Transition style", kind = "combo", def = 0, opts = { "Smart", "Mix it up", "Filter sweeps", "Echo outs", "Bass swap" } },
        { id = "adj_mixout2", label = "Mix out", kind = "combo", def = 0, opts = { "On the drops", "At the outro", "After last drop", "Time limit" } },
        { id = "adj_minplay", label = "Drops: play at least (s)", kind = "num", def = 60, min = 20, max = 180, step = 10 },
        { id = "adj_maxplay", label = "Time limit per song (s)", kind = "num", def = 90, min = 45, max = 240, step = 15 },
        { id = "adj_wave", label = "Read the waveform", kind = "toggle", def = true },
        { id = "adj_dropstart", label = "Hard cuts start at the drop", kind = "toggle", def = true },
        { id = "adj_knobs", label = "Use mixer knobs", kind = "toggle", def = true },
        { id = "adj_crazy", label = "Crazy mode (tricks)", kind = "toggle", def = true },
        { id = "adj_trickbars", label = "Trick every (bars)", kind = "num", def = 32, min = 8, max = 64, step = 8 },
    } },
    { name = "RAVE FX", items = {
        { id = "adj_loud", label = "LOUD on start", kind = "toggle", def = true },
        { id = "adj_hype", label = "Hype level", kind = "num", def = 2, min = 0, max = 3, step = 1 },
        { id = "adj_horn", label = "Air horn on drops", kind = "toggle", def = true },
        { id = "adj_pyro", label = "Fire + CO2 on drops", kind = "toggle", def = true },
        { id = "adj_overlay", label = "Status text at the top", kind = "toggle", def = true },
        { act = "loud", label = "MAKE IT LOUD NOW" },
        { act = "drop", label = "FIRE A DROP NOW" },
    } },
    { name = "SETUP", items = {
        { id = "adj_autoyoff", label = "Auto click offset", kind = "toggle", def = true },
        { id = "adj_yoff2", label = "Manual click offset (px)", kind = "num", def = 24, min = -80, max = 80, step = 2 },
        { id = "adj_mousedot", label = "Show mouse dot", kind = "toggle", def = true },
        { act = "calib", label = "RE-CALIBRATE MOUSE" },
        { act = "selftest", label = "SELF-TEST" },
        { act = "testclick", label = "TEST CLICK" },
        { act = "aim", label = "AIM TEST" },
        { act = "knobtest", label = "KNOB TEST" },
    } },
}

-- colours
local C = {
    red = Color3.fromRGB(230, 25, 50), redHi = Color3.fromRGB(255, 70, 90), redDim = Color3.fromRGB(110, 10, 25),
    bg = Color3.fromRGB(11, 11, 13), panel = Color3.fromRGB(17, 17, 20), side = Color3.fromRGB(14, 14, 17),
    row = Color3.fromRGB(24, 24, 28), rowHi = Color3.fromRGB(34, 20, 24), track = Color3.fromRGB(45, 45, 52),
    white = Color3.fromRGB(240, 240, 242), gray = Color3.fromRGB(130, 130, 140), dark = Color3.fromRGB(6, 6, 8),
}

------------------------------------------------------------------------------------------
-- MOUSE: Matcha's mouse reading is in a different space than its drawing, so we measure
-- the mapping once (moves your mouse to two spots for about a second).
------------------------------------------------------------------------------------------
local MS = { sx = 1, sy = 1, ox = 0, oy = 0, ok = false }
local function rawMouse()
    local ok, x, y = pcall(function() local m = LP:GetMouse(); return m.X, m.Y end)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
end
local function calibrateMouse()
    local pts, got = { { 420, 380 }, { 900, 660 } }, {}
    for i, pt in ipairs(pts) do
        mousemoveabs(pt[1], pt[2]); task.wait(0.5)
        local x, y = rawMouse()
        if not x then log("Mouse calibration: Matcha gave no mouse position"); return false end
        got[i] = { x, y }
    end
    local dx, dy = got[2][1] - got[1][1], got[2][2] - got[1][2]
    if math.abs(dx) < 40 or math.abs(dy) < 40 then log("Mouse calibration: readings didn't change"); return false end
    MS.sx = (pts[2][1] - pts[1][1]) / dx; MS.sy = (pts[2][2] - pts[1][2]) / dy
    MS.ox = pts[1][1] - got[1][1] * MS.sx; MS.oy = pts[1][2] - got[1][2] * MS.sy
    MS.ok = true
    log(("Mouse calibrated: scale %.2f x %.2f, offset %d, %d"):format(MS.sx, MS.sy, MS.ox, MS.oy))
    return true
end
-- mouse in drawing space (mousemoveabs space minus the window title bar)
local function mouseXY()
    local x, y = rawMouse()
    if not x then return nil end
    return x * MS.sx + MS.ox, y * MS.sy + MS.oy - yoff()
end

------------------------------------------------------------------------------------------
-- DRAWING HELPERS (everything is pooled; alpha multiplies for the open/close animation)
------------------------------------------------------------------------------------------
local W = { x = 60, y = 110, w = 580, h = 420, page = 1, open = true, anim = 0, drawn = {}, hits = {} }
local POOL_SQ, POOL_TX = {}, {}
local sqUsed, txUsed = 0, 0
local ALPHA = 1

local function getSq()
    sqUsed = sqUsed + 1
    local o = POOL_SQ[sqUsed]
    if not o then o = Drawing.new("Square"); o.Thickness = 1; POOL_SQ[sqUsed] = o end
    return o
end
local function getTx()
    txUsed = txUsed + 1
    local o = POOL_TX[txUsed]
    if not o then o = Drawing.new("Text"); o.Outline = false; POOL_TX[txUsed] = o end
    return o
end
local function box(x, y, w, h, color, filled, a)
    local o = getSq()
    o.Position = Vector2.new(x, y); o.Size = Vector2.new(w, h); o.Color = color; o.Filled = filled ~= false
    pcall(function() o.Transparency = (a or 1) * ALPHA end)
    o.Visible = ALPHA > 0.02
    return o
end
local function text(str, x, y, size, color, center, outline)
    local o = getTx()
    o.Text = str; o.Position = Vector2.new(x, y); o.Size = size; o.Color = color; o.Center = center or false
    o.Outline = outline or false
    pcall(function() o.Transparency = ALPHA end)
    o.Visible = ALPHA > 0.02
    return o
end
local function hit(x, y, w, h, fn, drag) W.hits[#W.hits + 1] = { x = x, y = y, w = w, h = h, fn = fn, drag = drag } end
local function inside(mx, my, r) return mx and mx >= r.x and mx <= r.x + r.w and my >= r.y and my <= r.y + r.h end

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function setNum(it, v)
    v = clamp(v, it.min, it.max)
    v = it.min + math.floor((v - it.min) / it.step + 0.5) * it.step
    CFG[it.id] = v
end

local ACTIONS
local anims = {} -- per-toggle knob slide
local MOUSE = { x = nil, y = nil }

local function hovered(x, y, w, h) return inside(MOUSE.x, MOUSE.y, { x = x, y = y, w = w, h = h }) end

------------------------------------------------------------------------------------------
-- RENDER
------------------------------------------------------------------------------------------
local function render()
    sqUsed, txUsed = 0, 0
    W.hits = {}
    local t = clock()
    ALPHA = W.anim
    local slide = (1 - W.anim) * 26
    local X, Y, WW, HH = W.x, W.y + slide, W.w, W.h

    if ALPHA > 0.02 then
        -- shadow + body
        box(X + 7, Y + 9, WW, HH, C.dark, true, 0.55)
        box(X, Y, WW, HH, C.bg, true, 0.97)
        box(X, Y, WW, HH, C.redDim, false, 1)
        -- header
        box(X, Y, WW, 46, C.panel, true, 1)
        box(X, Y + 46, WW, 2, C.red, true, 1)
        box(X, Y, 4, 46, C.red, true, 1)
        text("JBEZOL", X + 18, Y + 9, 24, C.red, false, true)
        text("AUTO-DJ", X + 112, Y + 9, 24, C.white, false, true)
        -- running dot (pulses while running)
        local pulse = S.running and (0.55 + 0.45 * math.sin(t * 6)) or 1
        box(X + 222, Y + 19, 9, 9, S.running and C.red or C.gray, true, pulse)
        text(S.running and "LIVE" or "OFF", X + 237, Y + 15, 14, S.running and C.redHi or C.gray)
        -- close / minimise
        local cx = X + WW - 34
        local hc = hovered(cx, Y + 9, 26, 26)
        box(cx, Y + 9, 26, 26, hc and C.red or C.row, true, 1)
        text("X", cx + 13, Y + 13, 16, C.white, true)
        hit(cx, Y + 9, 26, 26, function() W.open = false; saveCfg() end)
        -- drag the window by the header
        hit(X, Y, WW - 40, 46, nil, function(mx, my, first)
            if first then W.dx, W.dy = mx - W.x, my - W.y end
            W.x, W.y = mx - W.dx, my - W.dy
        end)

        -- sidebar
        box(X, Y + 48, 140, HH - 48 - 32, C.side, true, 1)
        for i, pg in ipairs(PAGES) do
            local ty = Y + 62 + (i - 1) * 42
            local active = (W.page == i)
            local hv = hovered(X + 8, ty, 124, 34)
            if active then
                box(X + 8, ty, 124, 34, C.rowHi, true, 1)
                box(X + 8, ty, 3, 34, C.red, true, 1)
            elseif hv then
                box(X + 8, ty, 124, 34, C.row, true, 1)
            end
            text(pg.name, X + 22, ty + 9, 16, active and C.white or (hv and C.white or C.gray))
            hit(X + 8, ty, 124, 34, function() W.page = i end)
        end
        -- big START / STOP
        local by = Y + HH - 32 - 52
        local hb = hovered(X + 10, by, 120, 40)
        if S.running then
            box(X + 10, by, 120, 40, hb and C.redDim or C.panel, true, 1)
            box(X + 10, by, 120, 40, C.red, false, 1)
            text("STOP", X + 70, by + 11, 18, C.redHi, true)
        else
            box(X + 10, by, 120, 40, hb and C.redHi or C.red, true, 1)
            text("START", X + 70, by + 11, 18, C.white, true)
        end
        hit(X + 10, by, 120, 40, function()
            local want = not S.running
            CFG["adj_on"] = want; S.forceOn = want
        end)

        -- content
        local pg = PAGES[W.page]
        local cx0, cw = X + 156, WW - 172
        text(pg.name, cx0, Y + 60, 18, C.white, false)
        box(cx0, Y + 82, 36, 2, C.red, true, 1)
        for i, it in ipairs(pg.items) do
            local ry = Y + 94 + (i - 1) * 32
            local hv = hovered(cx0 - 6, ry, cw + 6, 28)
            if it.act then
                box(cx0, ry + 1, cw, 26, hv and C.redDim or C.panel, true, 1)
                box(cx0, ry + 1, cw, 26, C.red, false, 1)
                text(it.label, cx0 + cw / 2, ry + 6, 14, hv and C.white or C.redHi, true)
                hit(cx0, ry + 1, cw, 26, function() ACTIONS(it.act) end)
            else
                if hv then box(cx0 - 6, ry, cw + 6, 28, C.row, true, 1) end
                text(it.label, cx0, ry + 6, 15, C.white)
                local v = V(it.id, it.def)
                local rx = cx0 + cw - 180
                if it.kind == "toggle" then
                    local a = anims[it.id] or (v and 1 or 0)
                    a = a + ((v and 1 or 0) - a) * 0.35; anims[it.id] = a
                    local tx0 = cx0 + cw - 50
                    box(tx0, ry + 6, 44, 18, v and C.red or C.track, true, 1)
                    box(tx0 + 3 + a * 26, ry + 8, 14, 14, C.white, true, 1)
                    hit(cx0 - 6, ry, cw + 6, 28, function() CFG[it.id] = not v; saveCfg() end)
                elseif it.kind == "combo" then
                    local name = tostring(it.opts[(v or 0) + 1] or "?")
                    local hl = hovered(rx, ry + 3, 24, 22)
                    local hr = hovered(rx + 156, ry + 3, 24, 22)
                    box(rx, ry + 3, 180, 22, C.panel, true, 1)
                    text("<", rx + 12, ry + 5, 16, hl and C.redHi or C.red, true)
                    text(name, rx + 90, ry + 6, 14, C.white, true)
                    text(">", rx + 168, ry + 5, 16, hr and C.redHi or C.red, true)
                    hit(rx, ry + 3, 90, 22, function() CFG[it.id] = ((v or 0) - 1) % #it.opts; saveCfg() end)
                    hit(rx + 90, ry + 3, 90, 22, function() CFG[it.id] = ((v or 0) + 1) % #it.opts; saveCfg() end)
                elseif it.kind == "num" then
                    local sx0, sw = rx, 132
                    local f = (v - it.min) / (it.max - it.min)
                    box(sx0, ry + 12, sw, 5, C.track, true, 1)
                    box(sx0, ry + 12, sw * f, 5, C.red, true, 1)
                    box(sx0 + sw * f - 5, ry + 8, 10, 13, hv and C.redHi or C.white, true, 1)
                    local sv = (it.step < 1) and ("%.1f"):format(v) or tostring(math.floor(v + 0.5))
                    text(sv, rx + 172, ry + 6, 15, C.redHi, true)
                    hit(sx0 - 6, ry, sw + 12, 28, nil, function(mx)
                        setNum(it, it.min + clamp((mx - sx0) / sw, 0, 1) * (it.max - it.min))
                    end)
                end
            end
        end

        -- status bar
        local sy = Y + HH - 30
        box(X, sy, WW, 30, C.panel, true, 1)
        box(X, sy, WW, 1, C.redDim, true, 1)
        local st = tostring(S.status or "")
        if #st > 70 then st = st:sub(1, 68) .. ".." end
        text(st, X + 12, sy + 8, 13, C.white)
        text("v6.4  |  INSERT", X + WW - 12 - 100, sy + 8, 12, C.gray)
    end

    -- small "JBEZOL" pill when the window is closed
    if not W.open and W.anim < 0.5 then
        ALPHA = 1
        local px, py = 14, 180
        local hp = hovered(px, py, 92, 28)
        box(px, py, 92, 28, hp and C.redDim or C.bg, true, 0.95)
        box(px, py, 92, 28, C.red, false, 1)
        box(px, py, 4, 28, C.red, true, 1)
        text("JBEZOL", px + 50, py + 6, 15, C.redHi, true)
        hit(px, py, 92, 28, function() W.open = true end)
    end

    -- red dot where the window thinks your mouse is (Setup > Show mouse dot)
    if V("adj_mousedot", true) and MOUSE.x then
        ALPHA = 1
        box(MOUSE.x - 4, MOUSE.y - 4, 8, 8, C.redHi, true, 1)
        box(MOUSE.x - 6, MOUSE.y - 6, 12, 12, C.white, false, 1)
    end

    -- hide unused pool objects
    for i = sqUsed + 1, #POOL_SQ do POOL_SQ[i].Visible = false end
    for i = txUsed + 1, #POOL_TX do POOL_TX[i].Visible = false end
end

ACTIONS = function(a)
    if a == "skip" then
        if S.running then S.skip = true; S.status = "Skip queued" else S.status = "Press START first" end
    elseif a == "loud" then task.spawn(function() pcall(makeLoud) end)
    elseif a == "drop" then task.spawn(function() pcall(dropFx, 60 / ((S.liveTrack and S.liveTrack.bpm) or 160)) end)
    elseif a == "calib" then task.spawn(function() S.status = "Calibrating mouse - hands off for a second"; S.status = calibrateMouse() and "Mouse calibrated" or "Mouse calibration failed" end)
    elseif a == "selftest" then runTest("Self-test", selfTest, false)
    elseif a == "testclick" then runTest("Test click", testClick, true)
    elseif a == "aim" then runTest("Aim test", aimTest, true)
    elseif a == "knobtest" then runTest("Knob test", knobTest, true) end
end

------------------------------------------------------------------------------------------
-- LOOP: animation + mouse + INSERT / RIGHT SHIFT toggle
------------------------------------------------------------------------------------------
local menuOk = pcall(function() local o = Drawing.new("Square"); o.Visible = false; POOL_SQ[1] = o end)
if not menuOk then log("Couldn't draw the Jbezol window (Drawing not available) - use the hotkeys") end

task.spawn(function()
    if not menuOk then return end
    S.status = "Calibrating mouse - hands off for a second"
    if not calibrateMouse() then S.status = "Mouse calibration failed - tell Claude" end
    S.status = S.running and S.status or "Ready - press START"
    local wasDown, active, wasKey = false, nil, false
    while alive() do
        -- open/close animation (ease out)
        local target = W.open and 1 or 0
        W.anim = W.anim + (target - W.anim) * 0.22
        if math.abs(target - W.anim) < 0.01 then W.anim = target end

        MOUSE.x, MOUSE.y = mouseXY()
        local down = false
        local okp, perr = pcall(function() down = ismouse1pressed() end)
        if not okp and not W.pressLogged then W.pressLogged = true; log("ismouse1pressed failed: " .. tostring(perr)) end
        local ok, rerr = pcall(render)
        if not ok and not W.errLogged then W.errLogged = true; log("Window draw error: " .. tostring(rerr)); S.status = "Window error - tell Claude: " .. tostring(rerr) end
        if not MOUSE.x and not W.noMouseLogged then W.noMouseLogged = true; log("Window: Matcha gives no mouse position") end
        if down and not wasDown then log(("Click at %s, %s (raw %s)"):format(tostring(MOUSE.x and math.floor(MOUSE.x)), tostring(MOUSE.y and math.floor(MOUSE.y)), tostring(select(1, rawMouse())))) end
        if ok and MOUSE.x then
            if down and not wasDown then
                active = nil
                for i = #W.hits, 1, -1 do
                    local h = W.hits[i]
                    if inside(MOUSE.x, MOUSE.y, h) then
                        if h.drag then active = h; h.drag(MOUSE.x, MOUSE.y, true)
                        elseif h.fn then h.fn() end
                        break
                    end
                end
            elseif down and active and active.drag then
                active.drag(MOUSE.x, MOUSE.y, false)
            elseif not down and wasDown and active then
                active = nil; saveCfg()
            end
        end
        wasDown = down

        local key = iskeypressed(0x2D) or iskeypressed(0xA1) -- INSERT / RIGHT SHIFT
        if key and not wasKey then W.open = not W.open; saveCfg() end
        wasKey = key
        task.wait(0.016)
    end
    for _, o in ipairs(POOL_SQ) do pcall(function() o:Remove() end) end
    for _, o in ipairs(POOL_TX) do pcall(function() o:Remove() end) end
    pcall(function() overlay:Remove() end)
end)

log("Loaded. Window: INSERT or RIGHT SHIFT to show/hide. Get on the decks and press START (or F6).")
