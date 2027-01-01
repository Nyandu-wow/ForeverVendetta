local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI
local GAME_FRIEND_ROW_H = 28

function A.buildFriendsUI(ctx)
    local p = ctx.pages.friends
    local ui = ctx.ui
    local cy, ch = UI.CONTENT_Y or 8, UI.CONTENT_H or 500
    local lw, ew = UI.LIST_W or 404, UI.EDITOR_W or 360
    local list = UI.panel(p, 12, cy, lw, ch)
    UI.text(list, "These characters exchange reports with you.", 14, 12, lw - 30, "GameFontHighlightSmall", UI.INK_MUTED)
    UI.text(list, "Sharing works only after both sides add each other.", 14, 26, lw - 30, "GameFontHighlightSmall", UI.INK_MUTED)
    for i = 1, 7 do
        local row = CreateFrame("Frame", nil, list)
        row:SetPoint("TOPLEFT", 10, -52 - (i - 1) * 42)
        row:SetSize(lw - 28, 38)
        UI.rect(row, 0, 0, lw - 28, 38, UI.ROW)
        row.name = UI.text(row, "", 10, 4, lw - 130, "GameFontNormal", UI.INK)
        row.detail = UI.text(row, "", 10, 20, lw - 130, "GameFontHighlightSmall", UI.INK_MUTED)
        row.name:SetWordWrap(false)
        row.detail:SetWordWrap(false)
        row:EnableMouse(true)
        row:SetScript("OnEnter", function(self)
            if self.peer and GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self.peer.name)
                local line = A.friendStatus and A.friendStatus(self.peer)
                if line then GameTooltip:AddLine(line, 1, 1, 1, true) end
                GameTooltip:AddLine("Sharing works only after they also add your full name.", .7, .7, .7, true)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        row.remove = UI.button(row, "Remove", lw - 116, 6, 80, function()
            if not row.peer then return end
            if ctx.armedFriend ~= row.peer.key then
                ctx.armedFriend = row.peer.key
                ctx.feedback("Click Confirm remove to stop sharing and hide this friend's reports.")
                A.refresh()
                return
            end
            local name = row.peer.name
            A.untrust(name)
            ctx.armedFriend = nil
            A.refresh()
            ctx.feedback(name .. " removed from trusted friends.")
        end, "danger")
        ctx.friendRows[i] = row
    end
    ui.friendEmpty = UI.text(list, "No trusted friends yet.\nAdd their First Last name on the right,\nthen paste your /fv trust line to them.", 16, 68, lw - 48, "GameFontHighlight", UI.INK_MUTED)
    ui.syncHealth = UI.text(list, "", 14, ch - 84, lw - 40, "GameFontHighlightSmall", UI.HEAD)
    ui.friendPrev = UI.button(list, "Previous", 10, ch - 52, 80, function() ctx.friendPage = ctx.friendPage - 1; A.refresh() end)
    ui.friendPagination = UI.text(list, "", 98, ch - 46, 140, "GameFontHighlightSmall", UI.INK_MUTED)
    ui.friendNext = UI.button(list, "Next", lw - 100, ch - 52, 80, function() ctx.friendPage = ctx.friendPage + 1; A.refresh() end)

    local setup = UI.panel(p, 12 + lw + 12, cy, ew, ch)
    UI.text(setup, "Add a trusted friend", 14, 12, ew - 30, "GameFontNormal", UI.HEAD)
    ui.friendName = UI.edit(setup, 14, 38, ew - 36, 112)
    UI.placeholder(ui.friendName, "First name and surname")
    local function addFriend()
        local who = A.sender(ui.friendName:GetText())
        if not who or not who.name:find("%s") then
            ctx.feedback("Enter your friend's first name and surname.", true)
            return
        end
        local ok, err = A.trust(ui.friendName:GetText())
        ctx.feedback(ok and "Friend added. They must add your character too." or err, not ok)
        if ok then
            ui.friendName:SetText("")
            ui.friendName:ClearFocus()
            A.sync()
            if ui.syncNote then ui.syncNote:SetText(ctx.syncNote()) end
        end
    end
    UI.button(setup, "Add trusted friend", 14, 74, ew - 36, addFriend, "primary")
    ui.friendName:SetScript("OnEnterPressed", addFriend)
    UI.text(setup, "From your friends list (fills the name only):", 14, 108, 290, "GameFontHighlightSmall", UI.INK_MUTED)
    -- Scrollable picker: up to 12 First Last names; ~4 visible without scrolling.
    local GAME_FRIEND_SLOTS = 12
    local scroll = CreateFrame("ScrollFrame", "ForeverVendettaFriendPickScroll", setup, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -128)
    scroll:SetSize(ew - 52, 108)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(ew - 52, GAME_FRIEND_SLOTS * GAME_FRIEND_ROW_H)
    scroll:SetScrollChild(child)
    ui.gameFriendScroll = scroll
    ui.gameFriendChild = child
    ui.gameFriendButtons = {}
    for i = 1, GAME_FRIEND_SLOTS do
        local b = UI.button(child, "", 0, (i - 1) * GAME_FRIEND_ROW_H, ew - 68, function(self)
            if not self.friendName then return end
            ui.friendName:SetText(self.friendName)
            ui.friendName:SetFocus()
            ctx.feedback("Name filled. Click Add trusted friend — they must still add you.")
        end)
        b:SetHeight(GAME_FRIEND_ROW_H - 2)
        b:Hide()
        ui.gameFriendButtons[i] = b
    end
    ui.gameFriendEmpty = UI.text(setup, "No readable First Last names on your friends list.", 14, 160, ew - 36, "GameFontHighlightSmall", UI.INK_MUTED)
    ui.gameFriendEmpty:Hide()
    UI.text(setup, "They must add you too. Paste this to them:", 14, 250, 290, "GameFontHighlightSmall", UI.INK_MUTED)
    ui.trustCmd = UI.edit(setup, 14, 270, ew - 36, 96)
    ui.trustCmd:SetText("/fv trust " .. (A.me and A.me.name or ""))
    UI.tip(ui.trustCmd, "Trust command", "Click, Ctrl+C, and send this to your friend. They run it so sharing becomes mutual.")
    ui.trustCmd:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    ui.trustCmd:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    ui.trustCmd:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    ui.trustCmd:SetScript("OnTextChanged", function(self)
        local want = "/fv trust " .. (A.me and A.me.name or "")
        if self:GetText() ~= want then self:SetText(want) end
    end)
    ui.sync = UI.button(setup, "Sync with friends", 14, 310, ew - 36, function()
        A.sync()
        local note = ctx.syncNote()
        ctx.feedback(note, A.plain(A.lastSendError, "string") and A.lastSendError ~= "")
        if ui.syncNote then ui.syncNote:SetText(note) end
        A.refresh()
    end)
    UI.tip(ui.sync, "Sync with friends", "Queues hello whispers. Delivery needs both characters online. Status updates below and on the left.")
    ui.syncNote = UI.text(setup, "", 14, 344, ew - 36, "GameFontHighlightSmall", UI.INK_MUTED)
end

function A.refreshFriendsUI(ctx)
    if not ctx or not ctx.ui or not ctx.ui.friendPagination then return end
    local friends = {}
    for _, peer in pairs(A.store.friends) do friends[#friends + 1] = peer end
    table.sort(friends, function(a, b) return a.name < b.name end)
    local maxFriends = math.max(1, math.ceil(#friends / 7))
    ctx.friendPage = math.max(1, math.min(ctx.friendPage, maxFriends))
    local manyFriends = #friends > 7
    ctx.ui.friendPagination:SetText(manyFriends and ("Page " .. ctx.friendPage .. " of " .. maxFriends) or "")
    ctx.ui.friendPagination:SetShown(manyFriends)
    ctx.ui.friendPrev:SetShown(manyFriends)
    ctx.ui.friendNext:SetShown(manyFriends)
    ctx.ui.sync:SetEnabled(#friends > 0)
    ctx.ui.friendPrev:SetEnabled(ctx.friendPage > 1)
    ctx.ui.friendNext:SetEnabled(ctx.friendPage < maxFriends)
    ctx.ui.friendEmpty:SetShown(#friends == 0)
    for i, row in ipairs(ctx.friendRows) do
        local peer = friends[(ctx.friendPage - 1) * 7 + i]
        row.peer = peer
        row:SetShown(peer ~= nil)
        if peer then
            local n = 0
            for _, r in pairs(A.store.reports[peer.key] or {}) do
                if not r.deleted then n = n + 1 end
            end
            row.name:SetText(UI.shorten(peer.name, 28))
            row.name:SetTextColor(unpack(UI.INK))
            local status = A.friendStatus and A.friendStatus(peer)
            if not status then
                local received = A.store.lastReceived and A.store.lastReceived[peer.key]
                local stamp = received and A.call(date, "%d %b %H:%M", received)
                status = n .. (n == 1 and " active report" or " active reports")
                if stamp then status = status .. " · Last report " .. stamp end
            end
            row.detail:SetText(UI.shorten(status, 48))
            local heard = A.store.lastHeard and A.store.lastHeard[peer.key]
            row.detail:SetTextColor(unpack(heard and UI.GOOD or UI.INK_MUTED))
            row.remove:SetText(ctx.armedFriend == peer.key and "Confirm remove" or "Remove")
        end
    end
    if ctx.view ~= "friends" then return end
    local note = ctx.syncNote()
    ctx.ui.footer:SetText("")
    if ctx.ui.syncHealth then ctx.ui.syncHealth:SetText(note) end
    if ctx.ui.syncNote then ctx.ui.syncNote:SetText(note) end
    if ctx.ui.trustCmd and A.me and A.plain(A.me.name, "string") then
        ctx.ui.trustCmd:SetText("/fv trust " .. A.me.name)
    end
    if ctx.ui.gameFriendButtons and A.gameFriends then
        local picks = A.gameFriends()
        local shown = 0
        for i, b in ipairs(ctx.ui.gameFriendButtons) do
            local who = picks[i]
            if who then
                b.friendName = who.name
                b:SetText(UI.shorten(who.name, 28))
                b:Show()
                shown = shown + 1
            else
                b.friendName = nil
                b:Hide()
            end
        end
        if ctx.ui.gameFriendChild then
            ctx.ui.gameFriendChild:SetHeight(math.max(108, shown * GAME_FRIEND_ROW_H))
        end
        if ctx.ui.gameFriendScroll then
            ctx.ui.gameFriendScroll:SetShown(#picks > 0)
            if ctx.ui.gameFriendScroll.SetVerticalScroll then
                ctx.ui.gameFriendScroll:SetVerticalScroll(0)
            end
        end
        if ctx.ui.gameFriendEmpty then ctx.ui.gameFriendEmpty:SetShown(#picks == 0) end
    end
end
