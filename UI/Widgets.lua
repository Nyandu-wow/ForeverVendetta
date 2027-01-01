local _, A = ...
local unpack = unpack or table.unpack

-- Field Dossier: custom chrome, left rail, Warcraft stone panels.
-- Original shell. No stock Blizzard window frame. Colors stay tokenized for themes.
local W, H, ROWS, ROW_H = 960, 620, 80, 48
local RAIL_W = 168
local PAGE_X, PAGE_Y = 168, 58
local BTN_H = 26
-- Content panels sit inside the page, under the content header.
local CONTENT_Y, CONTENT_H = 8, 500
local LIST_W, EDITOR_W = 404, 360
-- Accent: action, selection, focus. Field identity is bronze on stone, not ember.
local GOLD = { .78, .64, .38 }
local WHITE = { .96, .93, .86 }
local INK = { .94, .91, .84 }
local INK_MUTED = { .70, .66, .58 }
local MUTED = INK_MUTED
local HEAD = GOLD
local GOOD = { .52, .78, .58 }
local FRAME_MUTED = { .66, .62, .54 }
local ALERT = { .90, .42, .36 }
local FIELD_HINT = { .52, .48, .42 }
-- Layered stone: window wash → rail/panel → field → selected.
local DUSK = { .055, .050, .044, .98 }
local PAGE_VEIL = { .102, .094, .082, .98 }
local RAIL = { .038, .034, .030, .99 }
local FIELD = { .028, .025, .022, .88 }
local STONE = DUSK
local ROW = { .145, .132, .112, .78 }
local ROW_ON = { .22, .184, .120, .94 }
local BURGUNDY = { .68, .24, .20 }
local EDGE = { .78, .64, .38, .16 }
local EDGE_STRONG = { .78, .64, .38, .30 }
local LOGGED = { .70, .80, .88 }
local OPINION = { .78, .64, .38 }
local GUESSED = { .80, .72, .52 }
local CLASS_TEX = "Interface\\TargetingFrame\\UI-Classes-Circles"
local RACE_TEX = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Races"
-- Learned Warcraft class colours. Only applied after a visible sighting this session.
local CLASS_INK = {
    WARRIOR = { .78, .61, .43 }, MAGE = { .41, .80, .94 },
    ROGUE = { 1, .96, .41 }, DRUID = { 1, .49, .04 },
    HUNTER = { .67, .83, .45 }, SHAMAN = { 0, .44, .87 },
    PRIEST = { 1, 1, 1 }, WARLOCK = { .58, .51, .79 },
    PALADIN = { .96, .55, .73 },
}

-- Forever Vanilla classes only — no Death Knight (same honesty as race icons).
local CLASS_COORDS = {
    WARRIOR = { 0, .25, 0, .25 }, MAGE = { .25, .49609375, 0, .25 },
    ROGUE = { .49609375, .7421875, 0, .25 }, DRUID = { .7421875, .98828125, 0, .25 },
    HUNTER = { 0, .25, .25, .5 }, SHAMAN = { .25, .49609375, .25, .5 },
    PRIEST = { .49609375, .7421875, .25, .5 }, WARLOCK = { .7421875, .98828125, .25, .5 },
    PALADIN = { 0, .25, .5, .75 },
}
-- Forever ships the post-Vanilla race atlas (GlueXML RACE_ICON_TCOORDS).
-- Wrong coords made Tauren paint as Draenei ({.5,.625,0,.25} is DRAENEI_MALE).
-- Only the eight Forever races — never Draenei / Blood Elf even if the sheet has them.
local RACE_COORDS = {
    HUMAN_MALE = { 0, .125, 0, .25 }, DWARF_MALE = { .125, .25, 0, .25 },
    GNOME_MALE = { .25, .375, 0, .25 }, NIGHTELF_MALE = { .375, .5, 0, .25 },
    TAUREN_MALE = { 0, .125, .25, .5 }, SCOURGE_MALE = { .125, .25, .25, .5 },
    TROLL_MALE = { .25, .375, .25, .5 }, ORC_MALE = { .375, .5, .25, .5 },
    HUMAN_FEMALE = { 0, .125, .5, .75 }, DWARF_FEMALE = { .125, .25, .5, .75 },
    GNOME_FEMALE = { .25, .375, .5, .75 }, NIGHTELF_FEMALE = { .375, .5, .5, .75 },
    TAUREN_FEMALE = { 0, .125, .75, 1 }, SCOURGE_FEMALE = { .125, .25, .75, 1 },
    TROLL_FEMALE = { .25, .375, .75, 1 }, ORC_FEMALE = { .375, .5, .75, 1 },
}

local STANCES = {
    { id = "AVENGE", label = "Avenge", color = { .82, .42, .28 }, hint = "You want another fight with this player." },
    { id = "AVOID", label = "Avoid", color = { .82, .70, .36 }, hint = "Warn your friends to give this player space." },
    { id = "WATCH", label = "Watch", color = { .56, .68, .78 }, hint = "Keep an eye on this player." },
}

local BUTTON_FACE = {
    quiet = { .13, .12, .10, 1 },
    primary = { .42, .32, .16, 1 },
    danger = { .46, .16, .14, 1 },
}
local BUTTON_INK = {
    quiet = INK,
    primary = WHITE,
    danger = { 1, .88, .86 },
}

local function paintFace(classTex, raceTex, face)
    face = face or {}
    local classCoords = CLASS_COORDS[face.class]
    if classTex then
        if classCoords and classTex.SetTexture then
            classTex:SetTexture(CLASS_TEX)
            classTex:SetTexCoord(classCoords[1], classCoords[2], classCoords[3], classCoords[4])
            classTex:Show()
        elseif classTex.Hide then
            classTex:Hide()
        end
    end
    local sex = face.sex == 3 and "FEMALE" or "MALE"
    local raceCoords = face.race and RACE_COORDS[face.race .. "_" .. sex]
    if raceTex then
        if raceCoords and raceTex.SetTexture then
            raceTex:SetTexture(RACE_TEX)
            raceTex:SetTexCoord(raceCoords[1], raceCoords[2], raceCoords[3], raceCoords[4])
            raceTex:Show()
        elseif raceTex.Hide then
            raceTex:Hide()
        end
    end
end

local function classInk(class, fallback)
    local c = class and CLASS_INK[class]
    if c then return c end
    return fallback or INK
end

local function hexColor(color)
    return string.format("|cff%02x%02x%02x",
        math.floor((color[1] or 1) * 255 + .5),
        math.floor((color[2] or 1) * 255 + .5),
        math.floor((color[3] or 1) * 255 + .5))
end

A._themeBits = A._themeBits or {}

local function tokenOf(color)
    if color == GOLD or color == HEAD then return "GOLD" end
    if color == INK or color == WHITE then return "INK" end
    if color == INK_MUTED or color == MUTED or color == FRAME_MUTED then return "INK_MUTED" end
    if color == PAGE_VEIL then return "PAGE_VEIL" end
    if color == RAIL then return "RAIL" end
    if color == DUSK or color == STONE then return "DUSK" end
    if color == FIELD then return "FIELD" end
    if color == ROW then return "ROW" end
    if color == ROW_ON then return "ROW_ON" end
    if color == EDGE then return "EDGE" end
    if color == EDGE_STRONG then return "EDGE_STRONG" end
    if color == ALERT then return "ALERT" end
    if color == GOOD then return "GOOD" end
    if color == FIELD_HINT then return "FIELD_HINT" end
    if color == LOGGED then return "LOGGED" end
    if color == OPINION then return "OPINION" end
    if color == GUESSED then return "GUESSED" end
    return nil
end

local function track(obj, kind, token)
    if not obj or not token then return obj end
    A._themeBits[#A._themeBits + 1] = { obj = obj, kind = kind, token = token }
    return obj
end

local function text(parent, value, x, y, width, font, color)
    local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    f:SetPoint("TOPLEFT", x, -y)
    f:SetWidth(width)
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    f:SetTextColor(unpack(color or INK))
    f:SetText(value)
    return track(f, "text", tokenOf(color or INK))
end

local function rect(parent, x, y, w, h, color, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetPoint("TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:SetColorTexture(unpack(color))
    return track(t, "tex", tokenOf(color))
end

local function box(parent, x, y, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(w, h)
    return f
end

-- Raised pad with a Warcraft hairline and inner bevel. No stock group-box chrome.
local function panel(parent, x, y, w, h)
    local f = box(parent, x, y, w, h)
    local ground = f:CreateTexture(nil, "BACKGROUND")
    ground:SetAllPoints()
    ground:SetColorTexture(unpack(PAGE_VEIL))
    track(ground, "tex", "PAGE_VEIL")
    f.parchment = ground
    rect(f, 0, 0, w, 1, EDGE_STRONG, "ARTWORK")
    rect(f, 0, h - 1, w, 1, EDGE, "ARTWORK")
    rect(f, 0, 0, 1, h, EDGE, "ARTWORK")
    rect(f, w - 1, 0, 1, h, EDGE, "ARTWORK")
    rect(f, 1, 1, w - 2, 1, EDGE, "ARTWORK")
    rect(f, 2, 2, w - 4, 1, EDGE, "ARTWORK")
    return f
end

local function paintConsole(frame, w, h)
    local wash = frame:CreateTexture(nil, "BACKGROUND")
    wash:SetAllPoints()
    wash:SetColorTexture(unpack(DUSK))
    track(wash, "tex", "DUSK")
    local rail = frame:CreateTexture(nil, "BORDER")
    rail:SetPoint("TOPLEFT", 0, 0)
    rail:SetSize(RAIL_W, h)
    rail:SetColorTexture(unpack(RAIL))
    track(rail, "tex", "RAIL")
    rect(frame, 0, 0, w, 1, EDGE_STRONG, "ARTWORK")
    rect(frame, 0, h - 1, w, 1, EDGE, "ARTWORK")
    rect(frame, 0, 0, 1, h, EDGE, "ARTWORK")
    rect(frame, w - 1, 0, 1, h, EDGE, "ARTWORK")
    rect(frame, RAIL_W, 0, 1, h, EDGE_STRONG, "ARTWORK")
    rect(frame, 1, 1, w - 2, 1, EDGE, "ARTWORK")
    rect(frame, RAIL_W, 56, w - RAIL_W, 1, EDGE, "ARTWORK")
    local accent = rect(frame, 0, 0, 3, h, GOLD, "ARTWORK")
    return wash, rail, accent
end

local function button(parent, value, x, y, w, callback, role)
    role = role or "quiet"
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(w, BTN_H)
    b.role = role
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetColorTexture(unpack(BUTTON_FACE[role]))
    track(b, "button", role)
    b.edgeTop = b:CreateTexture(nil, "BORDER")
    b.edgeTop:SetPoint("TOPLEFT", 0, 0)
    b.edgeTop:SetPoint("TOPRIGHT", 0, 0)
    b.edgeTop:SetHeight(1)
    b.edgeTop:SetColorTexture(unpack(EDGE_STRONG))
    b.edge = b:CreateTexture(nil, "BORDER")
    b.edge:SetPoint("BOTTOMLEFT", 0, 0)
    b.edge:SetPoint("BOTTOMRIGHT", 0, 0)
    b.edge:SetHeight(1)
    b.edge:SetColorTexture(unpack(role == "danger" and { BURGUNDY[1], BURGUNDY[2], BURGUNDY[3], .9 } or EDGE))
    local label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("CENTER", 0, 1)
    b.label = label
    b:SetFontString(label)
    b:SetText(value)
    label:SetTextColor(unpack(BUTTON_INK[role]))
    b:SetScript("OnClick", callback)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    b:SetScript("OnDisable", function(self) self:SetAlpha(.45) end)
    b:SetScript("OnEnter", function(self)
        if self.enabled == false then return end
        if self.bg and self.bg.SetColorTexture then
            local face = BUTTON_FACE[self.role or "quiet"]
            self.bg:SetColorTexture(math.min(1, face[1] + .06), math.min(1, face[2] + .05), math.min(1, face[3] + .04), 1)
        end
    end)
    b:SetScript("OnLeave", function(self)
        if self.bg and self.bg.SetColorTexture then
            self.bg:SetColorTexture(unpack(BUTTON_FACE[self.role or "quiet"]))
        end
        if GameTooltip then GameTooltip:Hide() end
    end)
    return b
end

-- Chips: cream label always; accent only on the underline / selected fill.
local function paintChip(b, on, accent)
    if not b then return end
    local face = on and BUTTON_FACE.primary or BUTTON_FACE.quiet
    if b.bg and b.bg.SetColorTexture then b.bg:SetColorTexture(unpack(face)) end
    if b.label and b.label.SetTextColor then
        b.label:SetTextColor(unpack(on and GOLD or BUTTON_INK.quiet))
    end
    if b.mark then
        b.mark:SetShown(on == true)
        if on and accent then
            b.mark:SetColorTexture(accent[1], accent[2], accent[3], 1)
        elseif on then
            b.mark:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
        end
    end
end

local function tip(frame, title, body)
    local previousEnter = frame:GetScript("OnEnter")
    local previousLeave = frame:GetScript("OnLeave")
    frame:SetScript("OnEnter", function(self)
        if previousEnter then previousEnter(self) end
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, unpack(GOLD))
        GameTooltip:AddLine(body, .9, .9, .9, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function(self)
        if previousLeave then previousLeave(self) end
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local function edit(parent, x, y, w, max, multi)
    local h = multi and 56 or 28
    local e = CreateFrame("EditBox", nil, parent)
    e:SetPoint("TOPLEFT", x, -y)
    e:SetSize(w, h)
    e:SetFontObject("GameFontHighlight")
    e:SetTextInsets(8, 8, 4, 4)
    e:SetAutoFocus(false)
    e:SetMaxBytes(max)
    e:SetMultiLine(multi == true)
    e:SetTextColor(unpack(WHITE))
    rect(e, 0, 0, w, h, FIELD)
    local line = rect(e, 0, h - 1, w, 1, EDGE)
    e:SetScript("OnEditFocusGained", function() line:SetColorTexture(unpack(GOLD)) end)
    e:SetScript("OnEditFocusLost", function() line:SetColorTexture(EDGE[1], EDGE[2], EDGE[3], EDGE[4]) end)
    -- Escape only leaves the field; a second Escape closes the window, so typed notes survive.
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetText("")
    return e
end

local function shorten(value, limit)
    if not A.plain(value, "string") then return "" end
    if #value <= limit then return value end
    return value:sub(1, limit - 3) .. "..."
end

local function placeholder(e, value)
    local hint = text(e, value, 8, 6, 320, "GameFontDisable", FIELD_HINT)
    local previous = e:GetScript("OnTextChanged")
    e:SetScript("OnTextChanged", function(self, user)
        hint:SetShown(self:GetText() == "")
        if previous then previous(self, user) end
    end)
end

local function fit(frame, w, h)
    frame:SetClampedToScreen(true)
    local scale = 1
    local height = A.call(UIParent and UIParent.GetHeight, UIParent)
    local width = A.call(UIParent and UIParent.GetWidth, UIParent)
    if A.plain(height, "number") and height > 160 then scale = math.min(scale, (height - 40) / h) end
    if A.plain(width, "number") and width > 160 then scale = math.min(scale, (width - 40) / w) end
    frame:SetScale(scale)
end

A.UI = {
    W = W,
    H = H,
    ROWS = ROWS,
    ROW_H = ROW_H,
    RAIL_W = RAIL_W,
    PAGE_X = PAGE_X,
    PAGE_Y = PAGE_Y,
    BTN_H = BTN_H,
    CONTENT_Y = CONTENT_Y,
    CONTENT_H = CONTENT_H,
    LIST_W = LIST_W,
    EDITOR_W = EDITOR_W,
    GOLD = GOLD,
    INK = INK,
    INK_MUTED = INK_MUTED,
    WHITE = WHITE,
    MUTED = MUTED,
    HEAD = HEAD,
    GOOD = GOOD,
    FRAME_MUTED = FRAME_MUTED,
    ALERT = ALERT,
    FIELD_HINT = FIELD_HINT,
    DUSK = DUSK,
    PAGE_VEIL = PAGE_VEIL,
    RAIL = RAIL,
    FIELD = FIELD,
    STONE = STONE,
    ROW = ROW,
    ROW_ON = ROW_ON,
    BURGUNDY = BURGUNDY,
    EDGE = EDGE,
    EDGE_STRONG = EDGE_STRONG,
    LOGGED = LOGGED,
    OPINION = OPINION,
    GUESSED = GUESSED,
    STANCES = STANCES,
    BUTTON_FACE = BUTTON_FACE,
    BUTTON_INK = BUTTON_INK,
    CLASS_INK = CLASS_INK,
    classInk = classInk,
    paintFace = paintFace,
    paintConsole = paintConsole,
    hexColor = hexColor,
    text = text,
    rect = rect,
    box = box,
    panel = panel,
    button = button,
    paintChip = paintChip,
    tip = tip,
    edit = edit,
    shorten = shorten,
    placeholder = placeholder,
    fit = fit,
    track = track,
}
