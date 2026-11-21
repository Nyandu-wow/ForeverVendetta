local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI

local banner
local killerOffer
local queue = {}
local QUEUE_MAX = 3
local SHOW_SECS = 6

local function paintForeverPlate(frame, w, h)
    local parch = frame:CreateTexture(nil, "BACKGROUND")
    parch:SetAllPoints()
    if UI.paintParchment then
        UI.paintParchment(parch)
    else
        parch:SetColorTexture(.88, .78, .58, .95)
    end
    UI.rect(frame, 0, 0, w, h, { .12, .08, .05, .25 }, "BACKGROUND")
    local edge = UI.EDGE or { .45, .32, .18, .9 }
    UI.rect(frame, 0, 0, w, 2, edge, "ARTWORK")
    UI.rect(frame, 0, h - 2, w, 2, edge, "ARTWORK")
    UI.rect(frame, 0, 0, 2, h, edge, "ARTWORK")
    UI.rect(frame, w - 2, 0, 2, h, edge, "ARTWORK")
end

local function applyBanner(item)
    local color = UI.HEAD
    for _, s in ipairs(UI.STANCES) do
        if s.id == item.mode then color = s.color break end
    end
    banner.accent:SetColorTexture(color[1], color[2], color[3], 1)
    banner.title:SetTextColor(unpack(color))
    UI.paintFace(banner.classIcon, banner.raceIcon, item.face)
    local shown = (banner.classIcon:IsShown() or banner.raceIcon:IsShown()) and true or false
    local x = shown and 80 or 18
    banner.heading:ClearAllPoints()
    banner.heading:SetPoint("TOPLEFT", x, -8)
    banner.title:ClearAllPoints()
    banner.title:SetPoint("TOPLEFT", x, -26)
    banner.detail:ClearAllPoints()
    banner.detail:SetPoint("TOPLEFT", x, -52)
    banner.heading:SetText(item.preview and "Preview" or "Blacklisted enemy")
    banner.title:SetText(item.title or "")
    banner.detail:SetText(item.detail or "")
    banner.muteName = (not item.preview and A.plain(item.muteName, "string") and item.muteName ~= "") and item.muteName or nil
    if banner.mute then banner.mute:SetShown(banner.muteName ~= nil) end
    if banner.open then banner.open:SetShown(banner.muteName ~= nil) end
    local pending = #queue
    if banner.queueHint then
        if pending > 0 then
            banner.queueHint:SetText("+" .. pending .. " waiting")
            banner.queueHint:Show()
        else
            banner.queueHint:SetText("")
            banner.queueHint:Hide()
        end
    end
    banner.remaining = SHOW_SECS
    banner:SetAlpha(1)
    banner:Show()
end

local function ensureBanner()
    if banner then return end
    banner = CreateFrame("Frame", nil, UIParent)
    banner:SetSize(620, 86)
    banner:SetPoint("TOP", 0, -70)
    UI.fit(banner, 620, 86)
    banner:SetFrameStrata("HIGH")
    -- Plate does not capture mouse — world clicks pass through. Only Mute / Open capture.
    banner:EnableMouse(false)
    paintForeverPlate(banner, 620, 86)
    banner.accent = UI.rect(banner, 0, 0, 4, 86, UI.GOLD, "ARTWORK")
    banner.classIcon = banner:CreateTexture(nil, "OVERLAY")
    banner.classIcon:SetSize(28, 28)
    banner.classIcon:SetPoint("LEFT", 16, 4)
    banner.classIcon:Hide()
    banner.raceIcon = banner:CreateTexture(nil, "OVERLAY")
    banner.raceIcon:SetSize(28, 28)
    banner.raceIcon:SetPoint("LEFT", banner.classIcon, "RIGHT", 4, 0)
    banner.raceIcon:Hide()
    banner.heading = UI.text(banner, "", 18, 8, 400, "GameFontNormalSmall", UI.INK_MUTED)
    banner.title = UI.text(banner, "", 18, 26, 400, "GameFontNormalLarge", UI.HEAD)
    banner.detail = UI.text(banner, "", 18, 52, 400, "GameFontHighlightSmall", UI.INK)
    banner.queueHint = UI.text(banner, "", 430, 8, 100, "GameFontHighlightSmall", UI.INK_MUTED)
    banner.queueHint:Hide()
    banner.open = UI.button(banner, "Open", 430, 30, 70, function()
        local who = banner.muteName and (A.sender(banner.muteName) or A.identity(banner.muteName))
        if not who then return end
        local place = A.pvpPlace and A.pvpPlace()
        if A.openEnemy then
            A.openEnemy(who, place)
        elseif A.toggle then
            A.toggle()
        end
    end, "primary")
    UI.tip(banner.open, "Open report", "Open this enemy in Forever Vendetta.")
    banner.mute = UI.button(banner, "Mute", 510, 30, 90, function()
        local who = banner.muteName
        if not who or not A.ignoreEnemy then return end
        local ok, err = A.ignoreEnemy(who)
        if ok then
            A.print("Muted alerts for " .. who .. " (reports stay).")
            banner.remaining = 0
            banner:Hide()
            if A.changed then A.changed() end
        elseif err then
            A.print(err)
        end
    end, "quiet")
    UI.tip(banner.mute, "Mute alerts", "Stop warnings for this enemy on your client only. Reports stay.")
    banner.remaining = 0
    banner:Hide()
    banner:SetScript("OnUpdate", function(self, dt)
        self.remaining = (self.remaining or 0) - (dt or 0)
        self:SetAlpha(math.min(1, math.max(0, self.remaining / .6)))
        if self.remaining > 0 then return end
        if #queue > 0 then
            applyBanner(table.remove(queue, 1))
        else
            self:Hide()
        end
    end)
end

function A.showBanner(title, detail, preview, mode, face, muteName)
    ensureBanner()
    local item = {
        title = title,
        detail = detail,
        preview = preview,
        mode = mode,
        face = face,
        muteName = muteName,
    }
    -- Same enemy while visible: refresh in place (do not stack duplicates).
    if banner:IsShown() and banner.muteName and item.muteName and banner.muteName == item.muteName then
        applyBanner(item)
        return
    end
    if banner:IsShown() and (banner.remaining or 0) > 0 then
        for i = #queue, 1, -1 do
            if queue[i].muteName and item.muteName and queue[i].muteName == item.muteName then
                table.remove(queue, i)
            end
        end
        while #queue >= QUEUE_MAX do table.remove(queue, 1) end
        queue[#queue + 1] = item
        if banner.queueHint then
            banner.queueHint:SetText("+" .. #queue .. " waiting")
            banner.queueHint:Show()
        end
        return
    end
    applyBanner(item)
end

function A.hideKillerOffer()
    if killerOffer then killerOffer:Hide() end
end

function A.showKillerOffer(pending)
    if not pending then return end
    if not killerOffer then
        killerOffer = CreateFrame("Frame", nil, UIParent)
        killerOffer:SetSize(420, 110)
        killerOffer:SetPoint("TOP", 0, -170)
        UI.fit(killerOffer, 420, 110)
        killerOffer:SetFrameStrata("DIALOG")
        killerOffer:EnableMouse(true)
        paintForeverPlate(killerOffer, 420, 110)
        UI.rect(killerOffer, 0, 0, 4, 110, { .72, .18, .12, 1 }, "ARTWORK")
        killerOffer.heading = UI.text(killerOffer, "Remember this kill?", 16, 10, 380, "GameFontNormal", UI.HEAD)
        killerOffer.body = UI.text(killerOffer, "", 16, 34, 380, "GameFontHighlight", UI.INK)
        killerOffer.note = UI.text(killerOffer, "From your death recap. Not shared until you add them.", 16, 56, 380, "GameFontHighlightSmall", UI.INK_MUTED)
        killerOffer.add = UI.button(killerOffer, "Add as Avenge", 16, 78, 150, function()
            local ok, err = A.acceptKillerOffer("AVENGE")
            if ok then
                A.print("Added to your blacklist.")
            elseif err then
                A.print(err)
            end
        end, "primary")
        killerOffer.skip = UI.button(killerOffer, "Not now", 176, 78, 100, function()
            A.dismissKillerOffer()
        end)
        killerOffer.open = UI.button(killerOffer, "Open /fv", 286, 78, 110, function()
            local p = A.pendingKiller
            if p and A.prepareEnemyDraft then
                A.prepareEnemyDraft({ name = p.name, realm = p.realm, key = p.key }, "Killed me", "AVENGE", p.place)
            elseif A.toggle then
                A.toggle()
            end
            A.dismissKillerOffer()
        end)
    end
    local where = A.pvpPlaceLabel and A.pvpPlaceLabel(pending.place) or pending.place
    killerOffer.body:SetText(pending.name .. " · " .. where)
    killerOffer:Show()
end
