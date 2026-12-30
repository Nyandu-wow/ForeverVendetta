local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI

local ctx = {
    panel = nil,
    pages = {},
    nav = {},
    ui = {},
    rows = {},
    friendRows = {},
    filters = {},
    stanceButtons = {},
    historyBlocks = {},
    attackerButtons = {},
    view = "world",
    overviewRows = {},
    page = 1,
    friendPage = 1,
    filter = "ALL",
    mode = "AVENGE",
    side = "edit", -- "detail" reads reports; "edit" writes your report
    selected = nil,
    selectedRealm = nil,
    filling = nil,
    armedFriend = nil,
    armedWithdraw = nil,
    lastFiltered = nil,
}
A._win = ctx

function A.listPlace()
    return A.tabPlace(ctx.view)
end

local function onList()
    return ctx.view == "world" or ctx.view == "battlegrounds"
end

local function fieldHasFocus()
    local fields = {
        ctx.ui.search, ctx.ui.name, ctx.ui.note, ctx.ui.gold,
        ctx.ui.friendName, ctx.ui.trustCmd,
    }
    for _, field in ipairs(fields) do
        if field and field.HasFocus and field:HasFocus() then return true end
    end
    return false
end

-- One charcoal ledger inside the normal WoW frame.
ctx.feedback = function(msg, bad)
    if ctx.ui.feedback then
        ctx.ui.feedback:SetTextColor(unpack(bad and UI.ALERT or UI.GOLD))
        ctx.ui.feedback:SetText(msg)
    end
end

ctx.switch = function(to)
    ctx.feedback("")
    ctx.view = to
    ctx.armedFriend, ctx.armedWithdraw = nil, nil
    local showList = to == "world" or to == "battlegrounds"
    for id, p in pairs(ctx.pages) do
        if id == "enemies" then p:SetShown(ctx.panel:IsShown() and showList)
        else p:SetShown(ctx.panel:IsShown() and id == ctx.view) end
    end
    A.refresh()
end

-- Group presentation only. Each author's stored report remains independent.
local function groups()
    local list, lookup = {}, {}
    local place = A.listPlace()
    for _, entry in ipairs(A.entries(place)) do
        local enemyKey = A.splitSlot(entry.key)
        local key = A.enemyName(entry.key)
        local g = lookup[key]
        if not g then
            g = { key = key, enemyKey = enemyKey, name = entry.report.name, reports = {}, modes = {}, place = place }
            lookup[key] = g
            list[#list + 1] = g
        end
        g.reports[#g.reports + 1] = entry
        g.modes[entry.report.mode] = true
    end
    local function seenTs(g)
        local enemyKey = g.enemyKey
        if not enemyKey and g.reports and g.reports[1] then enemyKey = A.splitSlot(g.reports[1].key) end
        if not enemyKey or not A.sightingFor then return 0 end
        local seen = A.sightingFor(enemyKey, g.place or place)
        return seen and (tonumber(seen.ts) or 0) or 0
    end
    table.sort(list, function(a, b)
        local pa = A.isPinned and A.isPinned(a.enemyKey or a.key, a.place or place) or false
        local pb = A.isPinned and A.isPinned(b.enemyKey or b.key, b.place or place) or false
        if pa ~= pb then return pa end
        local sa, sb = seenTs(a), seenTs(b)
        if sa ~= sb then return sa > sb end
        return a.key < b.key
    end)
    return list, lookup
end

local function ownReport(g)
    if g then
        for _, e in ipairs(g.reports) do
            if e.owner == A.me.key then return e.report end
        end
    end
end

local function stanceInfo(id)
    for _, s in ipairs(UI.STANCES) do
        if s.id == id then return s end
    end
    return UI.STANCES[1]
end

local function scoreText(g)
    if not (A.scoreFor and g) then return "" end
    local enemyKey = g.enemyKey
    if not enemyKey and g.reports and g.reports[1] then enemyKey = A.splitSlot(g.reports[1].key) end
    if not enemyKey then return "" end
    local score = A.scoreFor(enemyKey, g.place or A.listPlace())
    if score.deaths == 0 and score.kills == 0 then return "" end
    return " · D" .. score.deaths .. "/K" .. score.kills
end

local function reportSummary(g)
    local n = #g.reports
    local own = ownReport(g)
    local score = scoreText(g)
    local base
    if n == 1 then
        local entry = g.reports[1]
        if entry.owner == A.me.key then base = "1 report · yours" .. score
        else base = "1 report · " .. UI.shorten(A.personName(entry.owner), 14) .. score end
    elseif own then
        base = n .. " reports · yours + friends" .. score
    else
        base = n .. " reports · friends" .. score
    end
    local enemyKey = g.enemyKey
    if not enemyKey and g.reports and g.reports[1] then enemyKey = A.splitSlot(g.reports[1].key) end
    local seen = enemyKey and A.sightingFor and A.sightingFor(enemyKey, g.place or A.listPlace())
    local short = A.formatSeenShort and A.formatSeenShort(seen) or ""
    if short ~= "" then base = base .. " · " .. short end
    if A.isIgnored and enemyKey and A.isIgnored(enemyKey) then base = base .. " · muted" end
    if A.isPinned and enemyKey and A.isPinned(enemyKey, g.place or A.listPlace()) then base = base .. " · pinned" end
    local gold = 0
    for _, e in ipairs(g.reports) do
        local gld = A.normalizeGold and A.normalizeGold(e.report.gold) or 0
        if gld > gold then gold = gld end
    end
    if gold > 0 and A.formatGold then base = base .. " · " .. A.formatGold(gold) end
    return base
end

local function ensureHistoryBlock(index)
    local block = ctx.historyBlocks[index]
    if block then return block end
    block = CreateFrame("Frame", nil, ctx.ui.historyChild)
    block:SetSize(280, 50)
    block.bg = UI.rect(block, 0, 0, 280, 50, UI.ROW)
    block.stripe = UI.rect(block, 0, 0, 3, 50, UI.STANCES[1].color, "ARTWORK")
    block.who = UI.text(block, "", 10, 5, 260, "GameFontNormalSmall", UI.HEAD)
    block.body = UI.text(block, "", 10, 22, 260, "GameFontHighlightSmall", UI.INK)
    block.who:SetWordWrap(false)
    block.body:SetWordWrap(true)
    ctx.historyBlocks[index] = block
    return block
end

local function scrollListToSelected()
    local filtered = ctx.lastFiltered
    if not filtered or not ctx.selected or not ctx.ui.listScroll then return end
    local rowH = UI.ROW_H or 26
    local viewH = (ctx.ui.listScroll.GetHeight and ctx.ui.listScroll:GetHeight()) or 210
    if not A.plain(viewH, "number") or viewH < 40 then viewH = 210 end
    for i, enemy in ipairs(filtered) do
        if enemy.key == ctx.selected then
            local top = (i - 1) * rowH
            local bottom = top + rowH
            local current = ctx.ui.listScroll:GetVerticalScroll()
            if not A.plain(current, "number") then current = 0 end
            if top < current then
                ctx.ui.listScroll:SetVerticalScroll(top)
            elseif bottom > current + viewH then
                ctx.ui.listScroll:SetVerticalScroll(math.max(0, bottom - viewH))
            end
            return
        end
    end
end

local function newReport()
    ctx.selected, ctx.selectedRealm, ctx.armedWithdraw = nil, nil, nil
    ctx.side = "edit"
    ctx.filling = true
    ctx.ui.name:SetText("")
    ctx.ui.note:SetText("")
    if ctx.ui.gold then ctx.ui.gold:SetText("") end
    ctx.filling = false
    ctx.mode = "AVENGE"
    ctx.ui.historyScroll:SetVerticalScroll(0)
    ctx.feedback("")
    A.refresh()
    ctx.ui.name:SetFocus()
end

local function selectEnemy(g)
    ctx.selected, ctx.armedWithdraw = g.key, nil
    ctx.side = "detail"
    local own = ownReport(g)
    ctx.selectedRealm = own and own.realm or A.realm()
    ctx.filling = true
    ctx.ui.name:SetText(g.name)
    -- Never silently copy another author's reason into your report.
    ctx.ui.note:SetText(own and own.note or "")
    if ctx.ui.gold then
        local gold = own and A.normalizeGold(own.gold) or 0
        ctx.ui.gold:SetText(gold > 0 and tostring(gold) or "")
    end
    ctx.filling = false
    ctx.mode = own and own.mode or "AVENGE"
    ctx.ui.historyScroll:SetVerticalScroll(0)
    ctx.feedback(own and "Reading. Edit when you want to change yours." or "Reading friends' reports. Add your own when you want one.")
    A.refresh()
    scrollListToSelected()
end

local function showInList()
    ctx.filter = "ALL"
    ctx.ui.search:SetText("")
    A.refresh()
    scrollListToSelected()
end

local function beginEdit()
    ctx.side = "edit"
    ctx.armedWithdraw = nil
    local _, lookup = groups()
    local g = ctx.selected and lookup[ctx.selected]
    local own = ownReport(g)
    ctx.feedback(own and "Editing your report. Friends' reasons stay theirs." or "Your report stays separate from your friends'.")
    A.refresh()
    if ctx.ui.note then ctx.ui.note:SetFocus() end
end

local function readGoldField()
    if not ctx.ui.gold then return 0, true end
    local raw = ctx.ui.gold:GetText() or ""
    raw = raw:match("^%s*(.-)%s*$") or ""
    if raw == "" then return 0, true end
    if not raw:match("^%d+$") then return nil, false end
    return A.normalizeGold and A.normalizeGold(raw) or tonumber(raw) or 0, true
end

local function saveReport()
    local who = A.sender(ctx.ui.name:GetText())
    if not who or not who.name:find("%s") then
        ctx.feedback("Enter a first name and surname, or use Add target.", true)
        ctx.ui.name:SetFocus()
        return
    end
    local gold, goldOk = readGoldField()
    if not goldOk then
        ctx.feedback("Gold promised must be a whole number (or blank).", true)
        return
    end
    local ok, err = A.report(who.name, ctx.ui.note:GetText(), ctx.mode, false, ctx.selectedRealm, A.listPlace(), gold)
    if not ok then
        ctx.feedback(err or "Could not save that report.", true)
        return
    end
    ctx.selected, ctx.selectedRealm = who.name:lower(), ctx.selectedRealm or who.realm
    ctx.armedWithdraw = nil
    ctx.side = "detail"
    ctx.ui.name:SetText(who.name)
    ctx.ui.name:ClearFocus()
    ctx.ui.note:ClearFocus()
    if ctx.ui.gold then ctx.ui.gold:ClearFocus() end
    ctx.feedback("Saved on this character.")
    showInList()
end

function A.prepareEnemyDraft(who, note, draftMode, place)
    if not who then return false, "No enemy identity." end
    if not ctx.panel then ctx.build() end
    local tab = A.normalizePlace(place or A.listPlace()) == "battleground" and "battlegrounds" or "world"
    ctx.panel:Show()
    ctx.switch(tab)
    if A.rememberFace and A.flag(UnitExists, "target") then A.rememberFace("target", who.key) end
    local _, lookup = groups()
    if lookup[who.name:lower()] then
        selectEnemy(lookup[who.name:lower()])
        beginEdit()
    else
        newReport()
        ctx.filling = true
        ctx.ui.name:SetText(who.name)
        ctx.filling = false
        ctx.selectedRealm = who.realm
        ctx.selected = who.name:lower()
    end
    if A.plain(note, "string") and note ~= "" then
        ctx.filling = true
        ctx.ui.note:SetText(note)
        ctx.filling = false
    end
    if A.plain(draftMode, "string") and A.modes[draftMode] then
        ctx.mode = draftMode
    end
    ctx.side = "edit"
    ctx.ui.note:SetFocus()
    A.refresh()
    return true
end

-- Read an enemy's reports (banner Open); falls back to a fresh draft when unlisted here.
function A.openEnemy(who, place)
    if not who then return false, "No enemy identity." end
    if not ctx.panel then ctx.build() end
    local norm = A.normalizePlace(place) or A.placeOrWorld(A.listPlace())
    ctx.panel:Show()
    ctx.switch(norm == "battleground" and "battlegrounds" or "world")
    local _, lookup = groups()
    local g = lookup[who.name:lower()]
    if not g then return A.prepareEnemyDraft(who, nil, nil, norm) end
    selectEnemy(g)
    return true
end

local function useTarget()
    if not A.flag(UnitIsPlayer, "target") or not A.flag(UnitIsEnemy, "player", "target") then
        ctx.feedback("Select an enemy player in the game, then click Add target.", true)
        return
    end
    local who = A.unitName("target")
    if not who then
        ctx.feedback("That name is unavailable. Try outside combat or enter it yourself.", true)
        return
    end
    A.prepareEnemyDraft(who, nil, nil, A.listPlace())
end

local function refreshEditor(lookup)
    local g = ctx.selected and lookup[ctx.selected]
    local own = ownReport(g)
    local chosen = stanceInfo(ctx.mode)
    if not g then ctx.side = "edit" end
    local editing = ctx.side == "edit"
    ctx.ui.editorTitle:SetText(g and UI.shorten(g.name, (editing and 18) or 28) or "Add your report")
    -- Room for "Back to reading" on the title row while editing.
    ctx.ui.editorTitle:SetWidth((g and editing) and 140 or 240)
    UI.paintFace(ctx.ui.editorClass, ctx.ui.editorRace, g and A.faceFor and A.faceFor(g.key))
    if g then ctx.ui.name:Disable() else ctx.ui.name:Enable() end
    ctx.ui.save:SetText(own and "Save changes" or "Save report")
    ctx.ui.withdraw:SetEnabled(own ~= nil)
    ctx.ui.withdraw:SetText(ctx.armedWithdraw and "Confirm removal" or "Withdraw")
    local enemyKey = g and (g.enemyKey or (g.reports[1] and A.splitSlot(g.reports[1].key)))
    local muted = enemyKey and A.isIgnored and A.isIgnored(enemyKey)
    if ctx.ui.mute then
        ctx.ui.mute:SetEnabled(g ~= nil)
        ctx.ui.mute:SetText(editing and (muted and "Unmute" or "Mute alerts") or (muted and "Unmute" or "Mute"))
    end
    for _, s in ipairs(UI.STANCES) do
        local b = ctx.stanceButtons[s.id]
        b:SetText(s.label)
        UI.paintChip(b, ctx.mode == s.id, s.color)
    end
    ctx.ui.stanceHint:SetText(chosen.hint)
    ctx.ui.stanceHint:SetTextColor(unpack(chosen.color))

    if ctx.ui.detailBlurb then
        if g and not editing then
            local mixed = A.count(g.modes) > 1
            local s = stanceInfo(g.modes.AVOID and "AVOID" or (g.modes.AVENGE and "AVENGE" or "WATCH"))
            local line = mixed and "Mixed stances from friends" or (s.label .. " · " .. s.hint)
            local enemyKey = g.enemyKey or (g.reports[1] and A.splitSlot(g.reports[1].key))
            local seen = enemyKey and A.sightingFor and A.sightingFor(enemyKey, g.place or A.listPlace())
            local seenLine = "Logged: not seen on this character yet"
            if seen and (tonumber(seen.ts) or 0) > 0 then
                seenLine = "Logged: last seen " .. (A.formatSeenShort(seen) or "")
            end
            local score = enemyKey and A.scoreFor and A.scoreFor(enemyKey, g.place or A.listPlace()) or { deaths = 0, kills = 0 }
            local guess = "Guessed: D" .. (score.deaths or 0) .. "/K" .. (score.kills or 0) .. " local only"
            ctx.ui.detailBlurb:SetText(line .. "\n" .. reportSummary(g) .. "\n" .. seenLine .. "\nOpinion: each report keeps its author.\n" .. guess)
            ctx.ui.detailBlurb:SetTextColor(unpack(mixed and UI.INK_MUTED or s.color))
            ctx.ui.detailBlurb:Show()
        else
            ctx.ui.detailBlurb:Hide()
        end
    end
    if ctx.ui.editBtn then
        ctx.ui.editBtn:SetShown(g ~= nil and not editing)
        ctx.ui.editBtn:SetText(own and "Edit my report" or "Add your report")
    end
    if ctx.ui.backDetail then
        ctx.ui.backDetail:SetShown(g ~= nil and editing)
    end

    local editBits = {
        ctx.ui.nameLabel, ctx.ui.name, ctx.ui.stanceHint, ctx.ui.reasonLabel,
        ctx.ui.noteScroll, ctx.ui.save, ctx.ui.goldLabel, ctx.ui.gold,
    }
    for _, s in ipairs(UI.STANCES) do
        editBits[#editBits + 1] = ctx.stanceButtons[s.id]
    end
    if ctx.ui.reasonChips then
        for _, chip in ipairs(ctx.ui.reasonChips) do
            editBits[#editBits + 1] = chip
        end
    end
    for _, bit in ipairs(editBits) do
        if bit and bit.SetShown then bit:SetShown(editing) end
    end
    if ctx.ui.withdraw then ctx.ui.withdraw:SetShown(editing) end
    if ctx.ui.mute and ctx.ui.mute.ClearAllPoints then
        ctx.ui.mute:ClearAllPoints()
        if editing then
            ctx.ui.mute:SetPoint("TOPLEFT", 226, -232)
        else
            ctx.ui.mute:SetPoint("TOPLEFT", 236, -78)
        end
        ctx.ui.mute:SetShown(g ~= nil)
    end
    if ctx.ui.pin then
        local pinned = enemyKey and A.isPinned and A.isPinned(enemyKey, g.place or A.listPlace())
        ctx.ui.pin:SetEnabled(g ~= nil)
        ctx.ui.pin:SetText(pinned and "Unpin" or "Pin")
        ctx.ui.pin:ClearAllPoints()
        ctx.ui.pin:SetPoint("TOPLEFT", 158, -78)
        ctx.ui.pin:SetShown(g ~= nil and not editing)
    end

    ctx.ui.historyTitle:SetText(g and (#g.reports .. (#g.reports == 1 and " report" or " reports")) or "Reports")
    local y = 0
    if g and #g.reports > 0 then
        ctx.ui.historyEmpty:Hide()
        for i, entry in ipairs(g.reports) do
            local block = ensureHistoryBlock(i)
            local r = entry.report
            local s = stanceInfo(r.mode)
            local who = entry.owner == A.me.key and "You" or A.personName(entry.owner)
            local role = entry.owner == A.me.key and "yours" or "friend"
            local goldBit = A.formatGold and A.formatGold(r.gold) or ""
            block.who:SetText(UI.shorten(who .. " · " .. s.label .. " · " .. role, 42))
            local body = r.note ~= "" and r.note or "No reason provided."
            if goldBit ~= "" then body = body .. " · " .. goldBit end
            block.body:SetText(body)
            block.stripe:SetColorTexture(s.color[1], s.color[2], s.color[3], 1)
            block:ClearAllPoints()
            block:SetPoint("TOPLEFT", 0, -y)
            block:Show()
            y = y + 54
        end
        for i = #g.reports + 1, #ctx.historyBlocks do ctx.historyBlocks[i]:Hide() end
    else
        for _, block in ipairs(ctx.historyBlocks) do block:Hide() end
        ctx.ui.historyEmpty:Show()
        ctx.ui.historyEmpty:SetText(g and "No active reports on this enemy." or "Select an enemy to read every report.\n\nYour reason stays separate from your friends' reasons.")
    end
    ctx.ui.historyChild:SetHeight(math.max(110, y > 0 and y or 110))
end

ctx.syncNote = function()
    if A.syncStatus then return A.syncStatus() end
    local pending = A.pendingCount()
    if A.plain(A.lastSendError, "string") and A.lastSendError ~= "" then return A.lastSendError end
    if pending > 0 then
        return pending .. (pending == 1 and " whisper queued. " or " whispers queued. ")
            .. "Both characters need to be online."
    end
    return "Sync health: whispers catch up when both characters are online."
end

local function groupEnemyKey(g)
    if not g then return nil end
    if g.enemyKey then return g.enemyKey end
    if g.reports and g.reports[1] then return A.splitSlot(g.reports[1].key) end
    return nil
end

local function groupPassesFilter(g)
    if ctx.filter == "ALL" then return true end
    if ctx.filter == "AVENGE" or ctx.filter == "AVOID" or ctx.filter == "WATCH" then
        return g.modes[ctx.filter] == true
    end
    local enemyKey = groupEnemyKey(g)
    if ctx.filter == "MUTED" then
        return enemyKey and A.isIgnored and A.isIgnored(enemyKey) or false
    end
    if ctx.filter == "PINNED" then
        return enemyKey and A.isPinned and A.isPinned(enemyKey, g.place or A.listPlace()) or false
    end
    if ctx.filter == "SEEN" then
        if not enemyKey or not A.sightingFor then return false end
        local seen = A.sightingFor(enemyKey, g.place or A.listPlace())
        return seen ~= nil and (tonumber(seen.ts) or 0) > 0
    end
    return true
end

function A.refresh()
    if not ctx.panel or not ctx.panel:IsShown() then return end
    if A.scanFaces then A.scanFaces() end
    local all, lookup = groups()
    local filtered, query = {}, ctx.ui.search:GetText():lower()
    for _, g in ipairs(all) do
        local haystack = g.name
        for _, e in ipairs(g.reports) do
            haystack = haystack .. " " .. e.report.note .. " " .. A.personName(e.owner)
        end
        if groupPassesFilter(g) and haystack:lower():find(query, 1, true) then
            filtered[#filtered + 1] = g
        end
    end
    ctx.lastFiltered = filtered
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
        ctx.ui.summary:SetText(#all .. (#all == 1 and " BG enemy" or " BG enemies") .. " · local D/K")
    else
        ctx.ui.heading:SetText("World PvP")
        ctx.ui.summary:SetText(#all .. (#all == 1 and " world enemy" or " world enemies") .. " · local D/K")
    end
    if A.refreshOverview then A.refreshOverview(ctx) end
    if ctx.ui.prev then ctx.ui.prev:Hide() end
    if ctx.ui.next then ctx.ui.next:Hide() end
    if ctx.ui.pagination then ctx.ui.pagination:Hide() end
    if ctx.ui.addEnemy then ctx.ui.addEnemy:SetShown(onList()) end
    if ctx.ui.addTarget then ctx.ui.addTarget:SetShown(onList()) end
    if not (ctx.selected and lookup[ctx.selected]) then ctx.side = "edit" end
    ctx.refreshAttackers()
    ctx.ui.clearSearch:SetEnabled(query ~= "")
    for id, b in pairs(ctx.filters) do
        b:SetText(b.caption)
        UI.paintChip(b, id == ctx.filter)
    end
    local pool = UI.ROWS or 60
    local rowH = UI.ROW_H or 26
    local selectionInFilter = false
    local shown = math.min(#filtered, pool)
    for i = 1, math.max(#ctx.rows, shown) do
        local row = ctx.rows[i]
        if not row and i <= shown and ctx.ensureListRow then
            row = ctx.ensureListRow(i)
        end
        if row then
            local g = filtered[i]
            row.group = g
            row:SetShown(g ~= nil and i <= shown)
            if g then
                if ctx.selected == g.key then selectionInFilter = true end
                row:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
                row.name:SetText(UI.shorten(g.name, 30))
                UI.paintFace(row.classIcon, row.raceIcon, A.faceFor and A.faceFor(g.key))
                local mixed = A.count(g.modes) > 1
                local s = stanceInfo(g.modes.AVOID and "AVOID" or (g.modes.AVENGE and "AVENGE" or "WATCH"))
                row.tag:SetText(mixed and "Mixed" or s.label)
                local color = mixed and UI.MUTED or s.color
                row.tag:SetTextColor(unpack(color))
                row.stripe:SetColorTexture(color[1], color[2], color[3], 1)
                row.detail:SetText(reportSummary(g))
                row.name:SetTextColor(unpack(UI.INK))
                row.detail:SetTextColor(unpack(UI.INK_MUTED))
                row.bg:SetColorTexture(unpack(ctx.selected == g.key and UI.ROW_ON or UI.ROW))
            end
        end
    end
    if ctx.ui.listChild then
        ctx.ui.listChild:SetHeight(math.max(210, shown * rowH + 4))
    end
    if ctx.ui.listOverflow then
        local over = #filtered > pool
        ctx.ui.listOverflow:SetShown(over)
        if over then ctx.ui.listOverflow:SetText("Showing first " .. pool .. " of " .. #filtered) end
    end
    ctx.ui.empty:SetShown(#filtered == 0)
    ctx.ui.emptyTitle:SetText(#all == 0 and "No enemies yet" or "No enemies match")
    local friendsN = A.count(A.store.friends)
    if #all == 0 then
        if friendsN == 0 then
            ctx.ui.emptyBody:SetText("Open Friends and trust each other first.\nThen Add target, or type a full name.")
        else
            ctx.ui.emptyBody:SetText("Add target, or type a full name.")
        end
    elseif ctx.filter == "MUTED" then
        ctx.ui.emptyBody:SetText("Nothing muted. Mute from the detail card or the banner.")
    elseif ctx.filter == "PINNED" then
        ctx.ui.emptyBody:SetText("Nothing pinned. Pin from the detail card.")
    elseif ctx.filter == "SEEN" then
        ctx.ui.emptyBody:SetText("No sightings yet. Seen fills when a listed enemy is on screen.")
    else
        ctx.ui.emptyBody:SetText("Clear the search, or set the filter to All.")
    end
    if ctx.ui.emptyFriends then
        ctx.ui.emptyFriends:SetShown(#all == 0 and friendsN == 0 and onList())
    end
    ctx.ui.reveal:SetShown(lookup[ctx.selected] ~= nil and not selectionInFilter)
    refreshEditor(lookup)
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
    for key, c in pairs(ctx.ui.checks) do c:SetChecked(A.store.settings[key] == true) end
    if A.refreshMinimap then A.refreshMinimap() end
    if ctx.ui.soundButtons then
        local current = A.soundById(A.store.settings.alertSound)
        current = current and current.id
        for id, b in pairs(ctx.ui.soundButtons) do
            b:SetText(b.caption)
            UI.paintChip(b, id == current)
        end
    end
    if ctx.ui.themeButtons then
        local current = A.themeId and A.themeId() or "dusk"
        for id, b in pairs(ctx.ui.themeButtons) do
            b:SetText(b.caption)
            UI.paintChip(b, id == current)
        end
    end
    ctx.ui.cooldownLabel:SetText(A.store.settings.cooldown .. " seconds")
    if ctx.ui.cooldown:GetValue() ~= A.store.settings.cooldown then ctx.ui.cooldown:SetValue(A.store.settings.cooldown) end
    local placeNow = A.pvpPlaceLabel and A.pvpPlaceLabel(A.pvpPlace and A.pvpPlace() or "world") or "World"
    local queued = A.pendingCount and A.pendingCount() or 0
    local status = placeNow .. " · " .. A.count(A.store.friends) .. " friends · " .. queued .. " queued"
    if ctx.view == "alerts" then
        local places = {}
        if A.store.settings.world ~= false then places[#places + 1] = "World" end
        if A.store.settings.battlegrounds then places[#places + 1] = "BG" end
        if A.store.settings.instances then places[#places + 1] = "Arenas" end
        ctx.ui.footer:SetText((#places > 0 and table.concat(places, " · ") or "No alert places") .. " · " .. A.store.settings.cooldown .. "s cooldown")
    elseif ctx.view == "friends" then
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
                local rowH = 22
                ctx.ui.gameFriendChild:SetHeight(math.max(96, shown * rowH))
            end
            if ctx.ui.gameFriendScroll then
                ctx.ui.gameFriendScroll:SetShown(#picks > 0)
                if ctx.ui.gameFriendScroll.SetVerticalScroll then
                    ctx.ui.gameFriendScroll:SetVerticalScroll(0)
                end
            end
            if ctx.ui.gameFriendEmpty then ctx.ui.gameFriendEmpty:SetShown(#picks == 0) end
        end
    else
        ctx.ui.footer:SetText(status)
    end
    if ctx.ui.syncNote then ctx.ui.syncNote:SetText(ctx.syncNote()) end
end

ctx.refreshAttackers = function()
    if not ctx.ui.attackerLabel then return end
    local place = A.listPlace()
    local recent = A.recentAttackers and A.recentAttackers(place) or {}
    local unlisted = {}
    for i = 1, #recent do
        local row = recent[i]
        local slot = A.slotKey(row.key, row.place)
        local mine = A.store.reports[A.me.key] and A.store.reports[A.me.key][slot]
        if not (type(mine) == "table" and not mine.deleted) then
            unlisted[#unlisted + 1] = row
        end
    end
    local editing = ctx.side == "edit"
    local showAttackers = editing and onList() and #unlisted > 0
    ctx.ui.attackerLabel:SetShown(showAttackers)
    for i = 1, #ctx.attackerButtons do
        local b = ctx.attackerButtons[i]
        local row = unlisted[i]
        b:SetShown(showAttackers and row ~= nil)
        if row then
            b.row = row
            b:SetText(UI.shorten(row.name, 12))
        end
    end
    -- Detail: reports fill the card. Edit: form first, history underneath (and attackers if any).
    if ctx.ui.historyTitle and ctx.ui.historyScroll then
        local histW = (UI.EDITOR_W or 348) - 36
        ctx.ui.historyTitle:ClearAllPoints()
        ctx.ui.historyScroll:ClearAllPoints()
        if not editing then
            ctx.ui.historyTitle:SetPoint("TOPLEFT", 12, -156)
            ctx.ui.historyScroll:SetPoint("TOPLEFT", 12, -172)
            ctx.ui.historyScroll:SetSize(histW, 230)
        elseif showAttackers then
            if ctx.ui.attackerLabel then
                ctx.ui.attackerLabel:ClearAllPoints()
                ctx.ui.attackerLabel:SetPoint("TOPLEFT", 12, -262)
            end
            for i = 1, #ctx.attackerButtons do
                local b = ctx.attackerButtons[i]
                if b and b.ClearAllPoints then
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", 12 + (i - 1) * 104, -278)
                end
            end
            ctx.ui.historyTitle:SetPoint("TOPLEFT", 12, -304)
            ctx.ui.historyScroll:SetPoint("TOPLEFT", 12, -320)
            ctx.ui.historyScroll:SetSize(histW, 36)
        else
            ctx.ui.historyTitle:SetPoint("TOPLEFT", 12, -260)
            ctx.ui.historyScroll:SetPoint("TOPLEFT", 12, -276)
            ctx.ui.historyScroll:SetSize(histW, 72)
        end
    end
end

local function buildEnemies()
    local p = ctx.pages.enemies
    local cy, ch = UI.CONTENT_Y or 96, UI.CONTENT_H or 368
    local lw, ew = UI.LIST_W or 372, UI.EDITOR_W or 348
    local list = UI.panel(p, 16, cy, lw, ch)
    ctx.ui.search = UI.edit(list, 10, 10, 210, 96)
    UI.tip(ctx.ui.search, "Search blacklist", "Find an enemy, a reporting friend, or words in a reason.")
    ctx.ui.search:SetScript("OnTextChanged", function() ctx.page = 1; A.refresh() end)
    UI.placeholder(ctx.ui.search, "Search names or reasons...")
    ctx.ui.clearSearch = UI.button(list, "Clear", 228, 10, 56, function() ctx.ui.search:SetText("") end)
    ctx.ui.search:SetWidth(210)
    -- Stance filters on one rail; local filters on the next.
    for i, item in ipairs({ { "ALL", "All" }, { "AVENGE", "Avenge" }, { "AVOID", "Avoid" }, { "WATCH", "Watch" } }) do
        local id, caption = item[1], item[2]
        local b = UI.button(list, caption, 10 + (i - 1) * 86, 42, 82, function()
            ctx.filter = id
            ctx.page = 1
            A.refresh()
        end)
        b.caption = caption
        b.mark = UI.rect(b, 6, 20, 70, 2, UI.GOLD, "OVERLAY")
        ctx.filters[id] = b
    end
    for i, item in ipairs({
        { "MUTED", "Muted", "Only enemies you muted locally. Reports stay." },
        { "PINNED", "Pinned", "Enemies you pinned locally. They sort to the top of the list." },
        { "SEEN", "Seen", "Enemies you have sighted on this character (saved locally)." },
    }) do
        local id, caption, tipText = item[1], item[2], item[3]
        local b = UI.button(list, caption, 10 + (i - 1) * 86, 68, 82, function()
            ctx.filter = id
            ctx.page = 1
            A.refresh()
        end)
        b.caption = caption
        b.mark = UI.rect(b, 6, 20, 70, 2, UI.GOLD, "OVERLAY")
        UI.tip(b, caption, tipText)
        ctx.filters[id] = b
    end
    local rowH = UI.ROW_H or 30
    local listScroll = CreateFrame("ScrollFrame", nil, list, "UIPanelScrollFrameTemplate")
    listScroll:SetPoint("TOPLEFT", 8, -96)
    listScroll:SetSize(lw - 44, ch - 140)
    local listChild = CreateFrame("Frame", nil, listScroll)
    listChild:SetSize(lw - 64, ch - 140)
    listScroll:SetScrollChild(listChild)
    ctx.ui.listScroll = listScroll
    ctx.ui.listChild = listChild
    local rowW = lw - 64

    ctx.ensureListRow = function(i)
        if ctx.rows[i] then return ctx.rows[i] end
        local row = CreateFrame("Button", nil, listChild)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
        row:SetSize(rowW, rowH - 2)
        row.bg = UI.rect(row, 0, 0, rowW, rowH - 2, UI.ROW)
        row.stripe = UI.rect(row, 0, 0, 3, rowH - 2, { .72, .18, .12, 1 }, "ARTWORK")
        row.classIcon = row:CreateTexture(nil, "ARTWORK")
        row.classIcon:SetSize(18, 18)
        row.classIcon:SetPoint("TOPLEFT", 8, -5)
        row.classIcon:Hide()
        row.raceIcon = row:CreateTexture(nil, "ARTWORK")
        row.raceIcon:SetSize(18, 18)
        row.raceIcon:SetPoint("LEFT", row.classIcon, "RIGHT", 2, 0)
        row.raceIcon:Hide()
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.name = UI.text(row, "", 50, 2, rowW - 140, "GameFontHighlight", UI.INK)
        row.detail = UI.text(row, "", 50, 15, rowW - 140, "GameFontHighlightSmall", UI.INK_MUTED)
        row.tag = UI.text(row, "", rowW - 88, 7, 84, "GameFontNormalSmall")
        row.name:SetWordWrap(false)
        row.detail:SetWordWrap(false)
        row.tag:SetWordWrap(false)
        row:SetScript("OnEnter", function(self)
            if not self.group or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.group.name, unpack(UI.GOLD))
            GameTooltip:AddLine("Click to read. Edit when you want to change yours.", .9, .9, .9, true)
            local key = self.group.enemyKey
            if not key and self.group.reports and self.group.reports[1] then
                key = A.splitSlot(self.group.reports[1].key)
            end
            local seen = key and A.sightingFor and A.sightingFor(key, self.group.place or A.listPlace())
            local when = A.formatSeenWhen and A.formatSeenWhen(seen)
            if when then
                local line = "Last seen " .. when
                if seen.zone ~= "" then line = line .. " · " .. seen.zone end
                GameTooltip:AddLine(line, .72, .68, .58, true)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function()
            if GameTooltip then GameTooltip:Hide() end
        end)
        row:SetScript("OnClick", function(self)
            if self.group then selectEnemy(self.group) end
        end)
        ctx.rows[i] = row
        return row
    end
    for i = 1, 12 do ctx.ensureListRow(i) end

    ctx.ui.empty = CreateFrame("Frame", nil, list)
    ctx.ui.empty:SetPoint("TOPLEFT", 18, -150)
    ctx.ui.empty:SetSize(lw - 50, 160)
    ctx.ui.emptyTitle = UI.text(ctx.ui.empty, "", 0, 0, lw - 60, "GameFontNormalLarge", UI.HEAD)
    ctx.ui.emptyBody = UI.text(ctx.ui.empty, "", 0, 32, lw - 60, "GameFontHighlight", UI.INK_MUTED)
    ctx.ui.emptyFriends = UI.button(ctx.ui.empty, "Open Friends", 0, 86, 140, function()
        ctx.switch("friends")
    end, "primary")
    ctx.ui.emptyFriends:Hide()
    ctx.ui.listOverflow = UI.text(list, "", 10, ch - 40, 220, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.listOverflow:Hide()
    ctx.ui.prev = UI.button(list, "Previous", 8, ch - 28, 72, function() end)
    ctx.ui.prev:Hide()
    ctx.ui.pagination = UI.text(list, "", 84, ch - 22, 70, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.pagination:Hide()
    ctx.ui.reveal = UI.button(list, "Show in list", lw - 140, ch - 36, 110, showInList)
    ctx.ui.next = UI.button(list, "Next", lw - 80, ch - 28, 64, function() end)
    ctx.ui.next:Hide()

    local e = UI.panel(p, 16 + lw + 12, cy, ew, ch)
    local formW = ew - 28
    ctx.ui.editorClass = e:CreateTexture(nil, "ARTWORK")
    ctx.ui.editorClass:SetSize(22, 22)
    ctx.ui.editorClass:SetPoint("TOPLEFT", 12, -8)
    ctx.ui.editorClass:Hide()
    ctx.ui.editorRace = e:CreateTexture(nil, "ARTWORK")
    ctx.ui.editorRace:SetSize(22, 22)
    ctx.ui.editorRace:SetPoint("LEFT", ctx.ui.editorClass, "RIGHT", 3, 0)
    ctx.ui.editorRace:Hide()
    ctx.ui.editorTitle = UI.text(e, "Add your report", 60, 10, formW - 120, "GameFontNormal", UI.HEAD)
    ctx.ui.editorTitle:SetWordWrap(false)
    ctx.ui.detailBlurb = UI.text(e, "", 12, 36, formW, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.detailBlurb:Hide()
    ctx.ui.editBtn = UI.button(e, "Edit my report", 12, 78, 138, beginEdit, "primary")
    ctx.ui.editBtn:Hide()
    ctx.ui.backDetail = UI.button(e, "Back to reading", ew - 124, 8, 108, function()
        ctx.side = "detail"
        ctx.armedWithdraw = nil
        ctx.feedback("Reading reports.")
        A.refresh()
    end)
    ctx.ui.backDetail:Hide()
    ctx.ui.nameLabel = UI.text(e, "Enemy full name", 12, 32, formW, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.name = UI.edit(e, 12, 46, formW, 64)
    ctx.ui.name:SetScript("OnTextChanged", function(_, user)
        if user and not ctx.filling then
            ctx.selected, ctx.selectedRealm, ctx.armedWithdraw = nil, nil, nil
            A.refresh()
        end
    end)
    ctx.ui.name:SetScript("OnEnterPressed", function() ctx.ui.note:SetFocus() end)
    ctx.ui.name:SetScript("OnTabPressed", function() ctx.ui.note:SetFocus() end)
    UI.placeholder(ctx.ui.name, "First name and surname")
    for i, s in ipairs(UI.STANCES) do
        local b = UI.button(e, s.label, 12 + (i - 1) * 108, 76, 100, function()
            ctx.mode = s.id
            A.refresh()
        end)
        -- Tests and paintChip expect a 96-wide stance chip mark; keep visual weight.
        b:SetWidth(96)
        b.mark = UI.rect(b, 5, 22, 86, 2, s.color, "OVERLAY")
        UI.tip(b, s.label, s.hint)
        ctx.stanceButtons[s.id] = b
    end
    ctx.ui.stanceHint = UI.text(e, UI.STANCES[1].hint, 12, 102, formW, "GameFontHighlightSmall", UI.STANCES[1].color)
    ctx.ui.reasonLabel = UI.text(e, "Reason (optional)", 12, 120, formW, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.reasonChips = {}
    for i, label in ipairs(A.REASON_CHIPS or {}) do
        local chip = UI.button(e, label, 12 + (i - 1) * 78, 136, 72, function()
            ctx.filling = true
            ctx.ui.note:SetText(label)
            ctx.filling = false
            ctx.feedback("Reason filled. Edit it or save.")
        end)
        chip:SetWidth(68)
        UI.tip(chip, label, "Fills the reason box. You can still edit before saving.")
        ctx.ui.reasonChips[i] = chip
    end
    local noteScroll = CreateFrame("ScrollFrame", nil, e)
    ctx.ui.noteScroll = noteScroll
    noteScroll:SetPoint("TOPLEFT", 12, -158)
    noteScroll:SetSize(formW, 44)
    UI.rect(noteScroll, 0, 0, formW, 44, UI.FIELD or { .05, .06, .10, .72 })
    ctx.ui.note = UI.edit(noteScroll, 0, 0, formW, 96, true)
    noteScroll:SetScrollChild(ctx.ui.note)
    ctx.ui.note:SetScript("OnTabPressed", function() if ctx.ui.gold then ctx.ui.gold:SetFocus() else ctx.ui.name:SetFocus() end end)
    ctx.ui.note:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local current = noteScroll:GetVerticalScroll()
        if not A.plain(current, "number") then current = 0 end
        local bottom = -y + height
        if -y < current then noteScroll:SetVerticalScroll(-y)
        elseif bottom > current + 44 then noteScroll:SetVerticalScroll(bottom - 44) end
    end)
    ctx.ui.goldLabel = UI.text(e, "Gold promised", 12, 210, 120, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.gold = UI.edit(e, 130, 206, 90, 16)
    UI.placeholder(ctx.ui.gold, "0")
    UI.tip(ctx.ui.gold, "Gold promised", "Friends-only text. No mail or COD. Synced when above 0.")
    ctx.ui.gold:SetScript("OnEnterPressed", saveReport)
    ctx.ui.gold:SetScript("OnTabPressed", function() ctx.ui.note:SetFocus() end)
    ctx.ui.save = UI.button(e, "Save report", 12, 232, 100, saveReport, "primary")
    ctx.ui.withdraw = UI.button(e, "Withdraw", 118, 232, 96, function()
        local _, lookup = groups()
        local own = ownReport(ctx.selected and lookup[ctx.selected])
        if not own then return end
        if ctx.armedWithdraw ~= ctx.selected then
            ctx.armedWithdraw = ctx.selected
            ctx.feedback("Click Confirm removal to withdraw only your report.")
            A.refresh()
            return
        end
        local ok, err = A.report(own.name, own.note, own.mode, true, own.realm, own.place or A.listPlace(), 0)
        ctx.armedWithdraw = nil
        ctx.feedback(ok and "Your report was withdrawn. Your friends' reports stay." or err, not ok)
        if ok then
            ctx.ui.note:SetText("")
            if ctx.ui.gold then ctx.ui.gold:SetText("") end
        end
        A.refresh()
    end, "danger")
    UI.tip(ctx.ui.withdraw, "Withdraw your report", "Only your current character's report is removed. Friends' reports remain. Click twice to confirm.")
    ctx.ui.mute = UI.button(e, "Mute alerts", 226, 232, 100, function()
        local _, lookup = groups()
        local g = ctx.selected and lookup[ctx.selected]
        if not g then
            ctx.feedback("Select an enemy first.", true)
            return
        end
        local key = g.enemyKey or (g.reports[1] and A.splitSlot(g.reports[1].key))
        if not key then return end
        if A.isIgnored(key) then
            local ok, err = A.unignoreEnemy(g.name)
            ctx.feedback(ok and "Alerts unmuted for " .. g.name .. "." or err, not ok)
        else
            local ok, err = A.ignoreEnemy(g.name)
            ctx.feedback(ok and "Alerts muted for " .. g.name .. " (reports stay)." or err, not ok)
        end
        A.refresh()
    end)
    UI.tip(ctx.ui.mute, "Mute alerts", "Stops sound/banner/party announce for this enemy. Reports stay. Local only.")
    ctx.ui.pin = UI.button(e, "Pin", 158, 78, 70, function()
        local _, lookup = groups()
        local g = ctx.selected and lookup[ctx.selected]
        if not g then
            ctx.feedback("Select an enemy first.", true)
            return
        end
        local key = g.enemyKey or (g.reports[1] and A.splitSlot(g.reports[1].key))
        if not key then return end
        local place = g.place or A.listPlace()
        local on = not (A.isPinned and A.isPinned(key, place))
        local ok, err = A.setPinned(key, place, on)
        ctx.feedback(ok and (on and ("Pinned " .. g.name .. ".") or ("Unpinned " .. g.name .. ".")) or err, not ok)
        A.refresh()
    end)
    UI.tip(ctx.ui.pin, "Pin enemy", "Keeps this enemy at the top of your local list. Not shared.")
    ctx.ui.pin:Hide()
    ctx.ui.attackerLabel = UI.text(e, "Recent attackers", 12, 262, formW, "GameFontNormalSmall", UI.HEAD)
    ctx.ui.attackerLabel:Hide()
    for i = 1, 3 do
        local b = UI.button(e, "", 12 + (i - 1) * 104, 278, 98, function(self)
            local row = self.row
            if not row then return end
            A.prepareEnemyDraft({
                name = row.name,
                realm = row.realm,
                key = row.key,
            }, row.why == "Death recap" and "Killed me" or row.why, "AVENGE", row.place)
        end)
        b:Hide()
        ctx.attackerButtons[i] = b
    end
    ctx.ui.historyTitle = UI.text(e, "Reports", 12, 260, formW, "GameFontNormalSmall", UI.HEAD)
    local scroll = CreateFrame("ScrollFrame", nil, e, "UIPanelScrollFrameTemplate")
    ctx.ui.historyScroll = scroll
    scroll:SetPoint("TOPLEFT", 12, -276)
    scroll:SetSize(formW - 8, 72)
    ctx.ui.historyChild = CreateFrame("Frame", nil, scroll)
    ctx.ui.historyChild:SetSize(formW - 8, 80)
    scroll:SetScrollChild(ctx.ui.historyChild)
    ctx.ui.historyEmpty = UI.text(ctx.ui.historyChild, "", 0, 0, formW - 20, "GameFontHighlightSmall", UI.INK_MUTED)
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
    end
    ctx.panel = CreateFrame("Frame", "ForeverVendettaWindow", UIParent, "BasicFrameTemplateWithInset")
    ctx.panel:SetSize(UI.W, UI.H)
    local pos = A.store and A.store.settings and A.store.settings.windowPos
    if type(pos) == "table" and A.plain(pos.point, "string") then
        ctx.panel:SetPoint(pos.point, UIParent, pos.relativePoint or pos.point, tonumber(pos.x) or 0, tonumber(pos.y) or 0)
    else
        ctx.panel:SetPoint("CENTER")
    end
    UI.fit(ctx.panel, UI.W, UI.H)
    local ver = (A.addonVersion and A.addonVersion()) or A.VERSION or ""
    if ctx.panel.TitleText then
        ctx.panel.TitleText:SetText(ver ~= "" and ("Forever Vendetta  ·  " .. ver) or "Forever Vendetta")
    end
    ctx.panel:SetMovable(true)
    ctx.panel:EnableMouse(true)
    ctx.panel:SetToplevel(true)
    if ctx.panel.SetClampedToScreen then ctx.panel:SetClampedToScreen(true) end

    -- Keep the title drag off the close button. Covering that X is what makes the window feel stuck.
    local drag = CreateFrame("Frame", nil, ctx.panel)
    drag:SetPoint("TOPLEFT", 8, -2)
    drag:SetPoint("TOPRIGHT", -36, -2)
    drag:SetHeight(24)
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

    local close = ctx.panel.CloseButton
    if type(close) ~= "table" then
        close = CreateFrame("Button", nil, ctx.panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", 2, 2)
        ctx.panel.CloseButton = close
    end
    wireClose(close)

    if UISpecialFrames then table.insert(UISpecialFrames, "ForeverVendettaWindow") end
    -- Forever may not always route Escape through UISpecialFrames; close ourselves too.
    if ctx.panel.EnableKeyboard then ctx.panel:EnableKeyboard(true) end
    ctx.panel:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            if fieldHasFocus() then
                if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
                return
            end
            A.close()
            if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
        elseif self.SetPropagateKeyboardInput then
            self:SetPropagateKeyboardInput(true)
        end
    end)

    -- Keep Forever's wood/bronze chrome + red X; dusk wash underneath the instrument panels.
    local host = type(ctx.panel.Inset) == "table" and ctx.panel.Inset or ctx.panel
    local wash = host:CreateTexture(nil, "BACKGROUND")
    wash:SetAllPoints()
    wash:SetColorTexture(unpack(UI.DUSK or { .09, .11, .16, .96 }))
    ctx.ui.wash = wash

    ctx.ui.heading = UI.text(ctx.panel, "Vendetta", 20, 32, 220, "GameFontNormal", UI.GOLD)
    ctx.ui.summary = UI.text(ctx.panel, "", 20, 52, 380, "GameFontHighlightSmall", UI.FRAME_MUTED)
    ctx.ui.addEnemy = UI.button(ctx.panel, "Add enemy", UI.W - 252, 32, 112, function()
        if not onList() then ctx.switch("world") end
        newReport()
    end, "primary")
    ctx.ui.addTarget = UI.button(ctx.panel, "Add target", UI.W - 132, 32, 112, useTarget, "primary")

    ctx.pages.enemies = CreateFrame("Frame", nil, ctx.panel)
    ctx.pages.enemies:SetPoint("TOPLEFT", 0, -30)
    ctx.pages.enemies:SetSize(UI.W, UI.H - 30)
    if ctx.pages.enemies.EnableMouse then ctx.pages.enemies:EnableMouse(false) end
    ctx.pages.enemies:Hide()

    ctx.pages.overview = CreateFrame("Frame", nil, ctx.panel)
    ctx.pages.overview:SetPoint("TOPLEFT", 0, -30)
    ctx.pages.overview:SetSize(UI.W, UI.H - 30)
    if ctx.pages.overview.EnableMouse then ctx.pages.overview:EnableMouse(false) end
    ctx.pages.overview:Hide()

    for i, item in ipairs({
        { "overview", "Overview" },
        { "world", "World" },
        { "battlegrounds", "Battlegrounds" },
        { "friends", "Friends" },
        { "alerts", "Alerts" },
    }) do
        local id, caption = item[1], item[2]
        local p
        if id == "friends" or id == "alerts" then
            p = CreateFrame("Frame", id == "friends" and "ForeverVendettaFriends" or nil, ctx.panel)
            p:SetPoint("TOPLEFT", 0, -30)
            p:SetSize(UI.W, UI.H - 30)
            if p.EnableMouse then p:EnableMouse(false) end
            p:Hide()
            ctx.pages[id] = p
        end
        -- Quiet segment tabs: slate face, accent underline when selected.
        local b = CreateFrame("Button", nil, ctx.panel)
        b:SetPoint("TOPLEFT", 16 + (i - 1) * 108, -76)
        b:SetSize(104, 26)
        b.caption = caption
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(unpack(UI.BUTTON_FACE.quiet))
        b.mark = UI.rect(b, 8, 24, 80, 2, UI.GOLD, "OVERLAY")
        b.mark:Hide()
        local label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        label:SetPoint("CENTER", 0, 1)
        b.label = label
        b:SetFontString(label)
        b:SetText(caption)
        label:SetTextColor(unpack(UI.INK_MUTED))
        b:SetScript("OnClick", function() ctx.switch(id) end)
        ctx.nav[id] = b
    end

    local splitX = 16 + (UI.LIST_W or 372) + 5
    UI.rect(ctx.panel, splitX, UI.CONTENT_Y or 96, 1, UI.CONTENT_H or 368, UI.EDGE or { 1, 1, 1, .10 }, "ARTWORK")

    buildEnemies()
    if A.buildOverviewUI then A.buildOverviewUI(ctx) end
    A.buildFriendsUI(ctx)
    A.buildAlertsUI(ctx)
    local footY = UI.H - 28
    ctx.ui.feedback = UI.text(ctx.panel, "", 20, footY, 360, "GameFontHighlightSmall", UI.GOLD)
    ctx.ui.footer = UI.text(ctx.panel, "", 390, footY, 280, "GameFontHighlightSmall", UI.FRAME_MUTED)
    ctx.ui.version = UI.text(ctx.panel, ver ~= "" and ("v" .. ver) or "", UI.W - 70, footY, 54, "GameFontHighlightSmall", UI.FRAME_MUTED)
    ctx.panel:SetScript("OnHide", function()
        for _, p in pairs(ctx.pages) do p:Hide() end
        ctx.armedFriend, ctx.armedWithdraw = nil, nil
    end)
    -- Re-assert close after children so nothing ends up above the X.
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

