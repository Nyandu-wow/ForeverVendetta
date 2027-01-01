local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI
local ctx = A._win

-- Custom console shell: left rail, dossier list, independent report cards.
function A.refresh()
    if not ctx.panel or not ctx.panel:IsShown() then return end
    -- Faces are only painted on Overview and the ledgers. Friends/Alerts skip the plate walk.
    if A.scanFaces and (ctx.view == "overview" or ctx.onList()) then A.scanFaces() end
    local all, lookup, filtered = ctx.filterGroups()
    if ctx.view == "overview" then
        ctx.ui.heading:SetText("Overview")
        ctx.ui.summary:SetText("Seen, mixed reports, attackers, and sync.")
    elseif ctx.view == "friends" then
        local friendsN = A.count(A.store.friends)
        ctx.ui.heading:SetText("Trusted friends")
        ctx.ui.summary:SetText(friendsN .. (friendsN == 1 and " character. " or " characters. ") .. "Both sides add each other.")
    elseif ctx.view == "alerts" then
        ctx.ui.heading:SetText("Warnings")
        ctx.ui.summary:SetText("Nameplates, target, focus, and mouseover.")
    elseif ctx.view == "battlegrounds" then
        ctx.ui.heading:SetText("Battlegrounds")
        ctx.ui.summary:SetText(#all .. (#all == 1 and " BG enemy" or " BG enemies") .. " · last seen first · local D/K")
    else
        ctx.ui.heading:SetText("World PvP")
        ctx.ui.summary:SetText(#all .. (#all == 1 and " world enemy" or " world enemies") .. " · last seen first · local D/K")
    end
    if ctx.onList() and ctx.ui.summary then
        local sort = ctx.sort or "seen"
        local how = sort == "name" and "name A-Z" or (sort == "stance" and "stance" or "last seen first")
        local noun = ctx.view == "battlegrounds" and " BG enem" or " world enem"
        ctx.ui.summary:SetText(#all .. (#all == 1 and (noun .. "y") or (noun .. "ies")) .. " · " .. how .. " · local D/K")
    end
    if A.refreshOverview then A.refreshOverview(ctx) end
    if ctx.ui.addEnemy then ctx.ui.addEnemy:SetShown(ctx.onList()) end
    if ctx.ui.addTarget then ctx.ui.addTarget:SetShown(ctx.onList()) end
    if not (ctx.selected and lookup[ctx.selected]) then ctx.side = "edit" end
    ctx.refreshAttackers()
    ctx.refreshLedger(all, filtered, lookup)
    ctx.refreshEditor(lookup)
    for id, b in pairs(ctx.nav) do
        local on = ctx.view == id
        if type(b.mark) == "table" then b.mark:SetShown(on) end
        if b.bg and b.bg.SetColorTexture then
            b.bg:SetColorTexture(unpack(on and UI.ROW_ON or UI.BUTTON_FACE.quiet))
        end
        if b.label and b.label.SetTextColor then
            b.label:SetTextColor(unpack(on and UI.GOLD or UI.INK_MUTED))
        end
        b:SetText(b.caption)
    end
    if A.refreshFriendsUI then A.refreshFriendsUI(ctx) end
    if A.refreshAlertsUI then A.refreshAlertsUI(ctx) end
    if ctx.view ~= "friends" and ctx.view ~= "alerts" then
        local placeNow = A.pvpPlaceLabel and A.pvpPlaceLabel(A.pvpPlace and A.pvpPlace() or "world") or "World"
        local queued = A.pendingCount and A.pendingCount() or 0
        ctx.ui.footer:SetText(placeNow .. " · " .. A.count(A.store.friends) .. " friends · " .. queued .. " queued")
    end
    if ctx.ui.syncNote then ctx.ui.syncNote:SetText(ctx.syncNote()) end
end

local function buildEnemies()
    local p = ctx.pages.enemies
    local cy, ch = UI.CONTENT_Y or 8, UI.CONTENT_H or 500
    local lw, ew = UI.LIST_W or 404, UI.EDITOR_W or 360
    local list = UI.panel(p, 12, cy, lw, ch)
    ctx.buildLedger(list, lw, ch)
    local e = UI.panel(p, 12 + lw + 12, cy, ew, ch)
    ctx.buildEditor(e, ew, ch)
end

function A.close()
    if not ctx.panel then return end
    ctx.panel:Hide()
    for _, p in pairs(ctx.pages) do p:Hide() end
end

local function wireClose(close)
    if type(close) ~= "table" then return end
    if close.SetFrameLevel then
        local level = 1
        if ctx.panel and type(ctx.panel.GetFrameLevel) == "function" then
            local got = ctx.panel:GetFrameLevel()
            if type(got) == "number" then level = got end
        end
        close:SetFrameLevel(level + 20)
    end
    if close.EnableMouse then close:EnableMouse(true) end
    if close.Show then close:Show() end
    if close.SetScript then
        close:SetScript("OnClick", function() A.close() end)
    end
end

ctx.build = function()
    if A.applyTheme and A.store and A.store.settings then
        A.applyTheme(A.store.settings.theme)
        ctx.sort = A.store.settings.ledgerSort or "seen"
        ctx.compact = A.store.settings.ledgerCompact == true
    end
    local pageX, pageY = UI.PAGE_X or 168, UI.PAGE_Y or 58
    local pageW, pageH = UI.W - pageX, UI.H - pageY - 28
    ctx.panel = CreateFrame("Frame", "ForeverVendettaWindow", UIParent)
    ctx.panel:SetSize(UI.W, UI.H)
    local pos = A.store and A.store.settings and A.store.settings.windowPos
    if type(pos) == "table" and A.plain(pos.point, "string") then
        ctx.panel:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, tonumber(pos.x) or 0, tonumber(pos.y) or 0)
    else
        ctx.panel:SetPoint("CENTER")
    end
    UI.fit(ctx.panel, UI.W, UI.H)
    local ver = (A.addonVersion and A.addonVersion()) or A.VERSION or ""
    if not ctx.panel.TitleText then
        ctx.panel.TitleText = ctx.panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        ctx.panel.TitleText:SetPoint("TOPLEFT", 16, -18)
        ctx.panel.TitleText:SetWidth(140)
        ctx.panel.TitleText:SetJustifyH("LEFT")
    end
    ctx.panel.TitleText:SetText(ver ~= "" and ("Forever Vendetta  ·  " .. ver) or "Forever Vendetta")
    ctx.panel:SetMovable(true)
    ctx.panel:EnableMouse(true)
    ctx.panel:SetToplevel(true)
    if ctx.panel.SetClampedToScreen then ctx.panel:SetClampedToScreen(true) end
    if ctx.panel.SetFrameStrata then ctx.panel:SetFrameStrata("HIGH") end

    -- Drag the header. Keep it off the close control.
    local drag = CreateFrame("Frame", nil, ctx.panel)
    drag:SetPoint("TOPLEFT", 8, -2)
    drag:SetPoint("TOPRIGHT", -40, -2)
    drag:SetHeight(28)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() ctx.panel:StartMoving() end)
    drag:SetScript("OnDragStop", function()
        ctx.panel:StopMovingOrSizing()
        if not A.store or type(A.store.settings) ~= "table" then return end
        local point, _, relativePoint, x, y = ctx.panel:GetPoint(1)
        if not point then return end
        A.store.settings.windowPos = {
            point = point,
            relativePoint = relativePoint or point,
            x = x or 0,
            y = y or 0,
        }
        if A.changed then A.changed() end
    end)

    local close = CreateFrame("Button", nil, ctx.panel)
    close:SetSize(28, 28)
    close:SetPoint("TOPRIGHT", -10, -10)
    close.bg = close:CreateTexture(nil, "BACKGROUND")
    close.bg:SetAllPoints()
    close.bg:SetColorTexture(unpack(UI.BUTTON_FACE.quiet))
    local closeLabel = close:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    closeLabel:SetPoint("CENTER", 0, 1)
    closeLabel:SetText("X")
    closeLabel:SetTextColor(unpack(UI.INK))
    close:SetFontString(closeLabel)
    close:SetText("X")
    ctx.panel.CloseButton = close
    wireClose(close)

    if UISpecialFrames then table.insert(UISpecialFrames, "ForeverVendettaWindow") end
    -- Forever may not always route Escape through UISpecialFrames; close ourselves too.
    if ctx.panel.EnableKeyboard then ctx.panel:EnableKeyboard(true) end
    ctx.panel:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            if ctx.fieldHasFocus() then
                if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
                return
            end
            A.close()
            if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
        elseif self.SetPropagateKeyboardInput then
            self:SetPropagateKeyboardInput(true)
        end
    end)

    local wash, rail = UI.paintConsole(ctx.panel, UI.W, UI.H)
    ctx.ui.wash = wash
    ctx.ui.rail = rail
    ctx.ui.wordmark = UI.text(ctx.panel, "VENDETTA", 16, 16, 140, "GameFontNormalLarge", UI.GOLD)
    ctx.ui.railHint = UI.text(ctx.panel, "Field dossier", 16, 40, 140, "GameFontHighlightSmall", UI.INK_MUTED)
    -- TitleText carries the version for tests; the rail wordmark is the visible brand.
    if ctx.panel.TitleText.Hide then ctx.panel.TitleText:Hide() end

    ctx.ui.heading = UI.text(ctx.panel, "Vendetta", pageX + 16, 12, 280, "GameFontNormalLarge", UI.GOLD)
    ctx.ui.summary = UI.text(ctx.panel, "", pageX + 16, 34, 360, "GameFontHighlightSmall", UI.FRAME_MUTED)
    ctx.ui.addEnemy = UI.button(ctx.panel, "Add enemy", UI.W - 276, 16, 118, function()
        if not ctx.onList() then ctx.switch("world") end
        ctx.newReport()
    end, "primary")
    ctx.ui.addTarget = UI.button(ctx.panel, "Add target", UI.W - 148, 16, 100, ctx.useTarget, "primary")

    local function makePage(name)
        local p = CreateFrame("Frame", name, ctx.panel)
        p:SetPoint("TOPLEFT", pageX, -pageY)
        p:SetSize(pageW, pageH)
        if p.EnableMouse then p:EnableMouse(false) end
        p:Hide()
        return p
    end
    ctx.pages.enemies = makePage(nil)
    ctx.pages.overview = makePage(nil)
    ctx.pages.friends = makePage("ForeverVendettaFriends")
    ctx.pages.alerts = makePage(nil)

    for i, item in ipairs({
        { "overview", "Overview" },
        { "world", "World" },
        { "battlegrounds", "Battlegrounds" },
        { "friends", "Friends" },
        { "alerts", "Alerts" },
    }) do
        local id, caption = item[1], item[2]
        local b = CreateFrame("Button", nil, ctx.panel)
        b:SetPoint("TOPLEFT", 12, -78 - (i - 1) * 48)
        b:SetSize(144, 40)
        b.caption = caption
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(unpack(UI.BUTTON_FACE.quiet))
        b.mark = UI.rect(b, 0, 8, 3, 24, UI.GOLD, "OVERLAY")
        b.mark:Hide()
        local label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("LEFT", 16, 0)
        b.label = label
        b:SetFontString(label)
        b:SetText(caption)
        label:SetTextColor(unpack(UI.INK_MUTED))
        b:SetScript("OnClick", function() ctx.switch(id) end)
        ctx.nav[id] = b
    end

    buildEnemies()
    if A.buildOverviewUI then A.buildOverviewUI(ctx) end
    A.buildFriendsUI(ctx)
    A.buildAlertsUI(ctx)
    local footY = UI.H - 22
    ctx.ui.feedback = UI.text(ctx.panel, "", pageX + 16, footY, 320, "GameFontHighlightSmall", UI.GOLD)
    ctx.ui.footer = UI.text(ctx.panel, "", pageX + 340, footY, 280, "GameFontHighlightSmall", UI.FRAME_MUTED)
    ctx.ui.version = UI.text(ctx.panel, ver ~= "" and ("v" .. ver) or "", UI.W - 64, footY, 50, "GameFontHighlightSmall", UI.FRAME_MUTED)
    ctx.panel:SetScript("OnHide", function()
        for _, p in pairs(ctx.pages) do p:Hide() end
        ctx.armedFriend, ctx.armedWithdraw, ctx.armedListDelete = nil, nil, nil
    end)
    wireClose(ctx.panel.CloseButton)
    ctx.panel:Hide()
end

function A.toggle()
    if not ctx.panel then ctx.build() end
    if ctx.panel:IsShown() then
        A.close()
    else
        ctx.panel:Show()
        ctx.switch(ctx.view)
    end
end

function A.toggleFriends()
    if not ctx.panel then ctx.build() end
    if ctx.panel:IsShown() and ctx.view == "friends" then
        A.close()
    else
        ctx.panel:Show()
        ctx.switch("friends")
    end
end
