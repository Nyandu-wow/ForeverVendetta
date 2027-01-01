local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI
local ctx = A._win

-- Group presentation only. Each author's stored report remains independent.
function ctx.rowHeight()
    local compact = ctx.compact
    if A.store and A.store.settings and A.store.settings.ledgerCompact ~= nil then
        compact = A.store.settings.ledgerCompact == true
    end
    ctx.compact = compact == true
    return compact and 36 or (UI.ROW_H or 48)
end

function ctx.groupEnemyKey(g)
    if not g then return nil end
    if g.enemyKey then return g.enemyKey end
    if g.reports and g.reports[1] then return A.splitSlot(g.reports[1].key) end
    return nil
end

function ctx.stanceInfo(id)
    for _, s in ipairs(UI.STANCES) do
        if s.id == id then return s end
    end
    return UI.STANCES[1]
end

function ctx.groupStance(g)
    if not g then return ctx.stanceInfo("AVENGE"), false end
    local mixed = A.count(g.modes) > 1
    local id = g.modes.AVOID and "AVOID" or (g.modes.AVENGE and "AVENGE" or "WATCH")
    return ctx.stanceInfo(id), mixed
end

function ctx.ownReport(g)
    if g then
        for _, e in ipairs(g.reports) do
            if e.owner == A.me.key then return e.report end
        end
    end
end

function ctx.withdrawOwn(own)
    if not own then return false, "No report of yours to delete." end
    return A.report(own.name, own.note, own.mode, true, own.realm, own.place or A.listPlace(), 0)
end

function ctx.groups()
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
        local enemyKey = ctx.groupEnemyKey(g)
        if not enemyKey or not A.sightingFor then return 0 end
        local seen = A.sightingFor(enemyKey, g.place or place)
        return seen and (tonumber(seen.ts) or 0) or 0
    end
    local sort = ctx.sort or (A.store and A.store.settings and A.store.settings.ledgerSort) or "seen"
    table.sort(list, function(a, b)
        local pa = A.isPinned and A.isPinned(a.enemyKey or a.key, a.place or place) or false
        local pb = A.isPinned and A.isPinned(b.enemyKey or b.key, b.place or place) or false
        if pa ~= pb then return pa end
        if sort == "name" then
            return a.key < b.key
        end
        if sort == "stance" then
            local function rank(g)
                if A.count(g.modes) > 1 then return 0 end
                if g.modes.AVOID then return 1 end
                if g.modes.AVENGE then return 2 end
                return 3
            end
            local ra, rb = rank(a), rank(b)
            if ra ~= rb then return ra < rb end
            return a.key < b.key
        end
        local sa, sb = seenTs(a), seenTs(b)
        if sa ~= sb then return sa > sb end
        return a.key < b.key
    end)
    return list, lookup
end

function ctx.filterGroups()
    local all, lookup = ctx.groups()
    local filtered, query = {}, ""
    if ctx.ui.search and ctx.ui.search.GetText then
        query = (ctx.ui.search:GetText() or ""):lower()
    end
    for _, g in ipairs(all) do
        local haystack = g.name
        for _, e in ipairs(g.reports) do
            haystack = haystack .. " " .. e.report.note .. " " .. A.personName(e.owner)
        end
        if ctx.groupPassesFilter(g) and haystack:lower():find(query, 1, true) then
            filtered[#filtered + 1] = g
        end
    end
    ctx.lastFiltered = filtered
    return all, lookup, filtered, query
end

local function scoreText(g)
    if not (A.scoreFor and g) then return "" end
    local enemyKey = ctx.groupEnemyKey(g)
    if not enemyKey then return "" end
    local score = A.scoreFor(enemyKey, g.place or A.listPlace())
    if score.deaths == 0 and score.kills == 0 then return "" end
    return " · guessed D" .. score.deaths .. "/K" .. score.kills
end

function ctx.reportSummary(g)
    local n = #g.reports
    local own = ctx.ownReport(g)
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
    local enemyKey = ctx.groupEnemyKey(g)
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

function ctx.groupPassesFilter(g)
    if ctx.filter == "ALL" then return true end
    if ctx.filter == "AVENGE" or ctx.filter == "AVOID" or ctx.filter == "WATCH" then
        return g.modes[ctx.filter] == true
    end
    local enemyKey = ctx.groupEnemyKey(g)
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

function ctx.scrollListToSelected()
    local filtered = ctx.lastFiltered
    if not filtered or not ctx.selected or not ctx.ui.listScroll then return end
    local rowH = ctx.rowHeight()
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

function ctx.showInList()
    ctx.filter = "ALL"
    ctx.ui.search:SetText("")
    A.refresh()
    ctx.scrollListToSelected()
end

function ctx.buildLedger(list, lw, ch)
    ctx.ui.search = UI.edit(list, 10, 10, lw - 90, 96)
    UI.tip(ctx.ui.search, "Search ledger", "Find an enemy, a reporting friend, or words in a reason.")
    ctx.ui.search:SetScript("OnTextChanged", function() A.refresh() end)
    UI.placeholder(ctx.ui.search, "Search enemy, friend, or reason...")
    ctx.ui.clearSearch = UI.button(list, "Clear", lw - 70, 11, 56, function() ctx.ui.search:SetText("") end)
    for i, item in ipairs({ { "ALL", "All" }, { "AVENGE", "Avenge" }, { "AVOID", "Avoid" }, { "WATCH", "Watch" } }) do
        local id, caption = item[1], item[2]
        local b = UI.button(list, caption, 10 + (i - 1) * 98, 48, 90, function()
            ctx.filter = id
            A.refresh()
        end)
        b.caption = caption
        b.mark = UI.rect(b, 8, 24, 74, 2, UI.GOLD, "OVERLAY")
        ctx.filters[id] = b
    end
    for i, item in ipairs({
        { "MUTED", "Muted", "Only enemies you muted locally. Reports stay." },
        { "PINNED", "Pinned", "Enemies you pinned locally. They sort to the top of the list." },
        { "SEEN", "Seen", "Enemies you have sighted on this character (saved locally)." },
    }) do
        local id, caption, tipText = item[1], item[2], item[3]
        local b = UI.button(list, caption, 10 + (i - 1) * 98, 84, 90, function()
            ctx.filter = id
            A.refresh()
        end)
        b.caption = caption
        b.mark = UI.rect(b, 8, 24, 74, 2, UI.GOLD, "OVERLAY")
        UI.tip(b, caption, tipText)
        ctx.filters[id] = b
    end
    ctx.sortButtons = {}
    for i, item in ipairs({ { "seen", "By seen" }, { "name", "By name" }, { "stance", "By stance" } }) do
        local id, caption = item[1], item[2]
        local b = UI.button(list, caption, 10 + (i - 1) * 84, 120, 76, function()
            ctx.sort = id
            if A.store and A.store.settings then
                A.store.settings.ledgerSort = id
                A.changed()
            end
            A.refresh()
        end)
        b.caption = caption
        b.mark = UI.rect(b, 6, 24, 64, 2, UI.GOLD, "OVERLAY")
        ctx.sortButtons[id] = b
    end
    ctx.ui.compact = UI.button(list, "Compact", 270, 120, 72, function()
        local on = not (A.store and A.store.settings and A.store.settings.ledgerCompact == true)
        ctx.compact = on
        if A.store and A.store.settings then
            A.store.settings.ledgerCompact = on
            A.changed()
        end
        A.refresh()
    end)
    UI.tip(ctx.ui.compact, "Compact rows", "Shorter ledger rows. Reports, search, and Delete stay the same.")
    ctx.ui.colName = UI.text(list, "Enemy", 12, 154, 180, "GameFontHighlightSmall", UI.INK_MUTED)
    local rowH = UI.ROW_H or 48
    local listScroll = CreateFrame("ScrollFrame", "ForeverVendettaListScroll", list, "UIPanelScrollFrameTemplate")
    listScroll:SetPoint("TOPLEFT", 8, -170)
    listScroll:SetSize(lw - 36, ch - 216)
    local listChild = CreateFrame("Frame", nil, listScroll)
    listChild:SetSize(lw - 56, ch - 216)
    listScroll:SetScrollChild(listChild)
    ctx.ui.listScroll = listScroll
    ctx.ui.listChild = listChild
    local rowW = lw - 56
    local DEL_W, DEL_PAD, CHIP_W, CHIP_GAP, TEXT_GAP = 72, 8, 76, 10, 8
    local deleteX = rowW - DEL_PAD - DEL_W
    local chipX = deleteX - CHIP_GAP - CHIP_W
    ctx.ui.colStance = UI.text(list, "Stance", 8 + chipX, 154, CHIP_W, "GameFontHighlightSmall", UI.INK_MUTED)

    local function rowWidth(row)
        if row and row.rowW then return row.rowW end
        local got = row and row.GetWidth and row:GetWidth()
        if A.plain(got, "number") and got > 100 then return got end
        return rowW
    end

    function ctx.layoutListRow(row, nameX)
        if not row then return end
        local width = rowWidth(row)
        local delX = width - DEL_PAD - DEL_W
        local stanceX = delX - CHIP_GAP - CHIP_W
        nameX = nameX or 12
        local textW = math.max(80, stanceX - TEXT_GAP - nameX)
        if row.chip then
            row.chip:ClearAllPoints()
            row.chip:SetPoint("TOPLEFT", stanceX, -12)
            row.chip:SetSize(CHIP_W, 20)
        end
        if row.tag then
            row.tag:ClearAllPoints()
            row.tag:SetPoint("TOPLEFT", stanceX, -14)
            row.tag:SetWidth(CHIP_W)
        end
        if row.name then
            row.name:SetWidth(textW)
        end
        if row.detail then
            row.detail:SetWidth(textW)
        end
        if row.delete then
            row.delete:ClearAllPoints()
            row.delete:SetPoint("TOPLEFT", delX, ctx.compact and -3 or -9)
            row.delete:SetSize(DEL_W, 26)
        end
    end

    ctx.ensureListRow = function(i)
        if ctx.rows[i] then return ctx.rows[i] end
        local row = CreateFrame("Button", nil, listChild)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
        row:SetSize(rowW, rowH - 4)
        row.rowW = rowW
        row.bg = UI.rect(row, 0, 0, rowW, rowH - 4, UI.ROW)
        row.stripe = UI.rect(row, 0, 0, 4, rowH - 4, { .72, .18, .12, 1 }, "ARTWORK")
        row.classIcon = row:CreateTexture(nil, "ARTWORK")
        row.classIcon:SetSize(24, 24)
        row.classIcon:SetPoint("TOPLEFT", 12, -10)
        row.classIcon:Hide()
        row.raceIcon = row:CreateTexture(nil, "ARTWORK")
        row.raceIcon:SetSize(24, 24)
        row.raceIcon:SetPoint("LEFT", row.classIcon, "RIGHT", 3, 0)
        row.raceIcon:Hide()
        row.chip = UI.rect(row, chipX, 12, CHIP_W, 20, UI.ROW, "ARTWORK")
        row.name = UI.text(row, "", 12, 6, chipX - TEXT_GAP - 12, "GameFontNormal", UI.INK)
        row.detail = UI.text(row, "", 12, 24, chipX - TEXT_GAP - 12, "GameFontHighlightSmall", UI.INK_MUTED)
        row.tag = UI.text(row, "", chipX, 14, CHIP_W, "GameFontNormalSmall")
        row.delete = UI.button(row, "Delete", deleteX, 9, DEL_W, function()
            local g = row.group
            local own = ctx.ownReport(g)
            if not own then
                ctx.feedback("You can only delete a report you wrote.", true)
                return
            end
            if ctx.armedListDelete ~= g.key then
                ctx.armedListDelete = g.key
                ctx.feedback("Click Confirm to delete only your report.")
                A.refresh()
                return
            end
            local ok, err = ctx.withdrawOwn(own)
            ctx.armedListDelete = nil
            ctx.armedWithdraw = nil
            if ok then
                if ctx.selected == g.key then
                    ctx.ui.note:SetText("")
                    if ctx.ui.gold then ctx.ui.gold:SetText("") end
                end
                ctx.feedback("Your report was deleted. Your friends' reports stay.")
            else
                ctx.feedback(err or "Could not delete that report.", true)
            end
            A.refresh()
        end, "danger")
        UI.tip(row.delete, "Delete your report", "Removes only your current character's report. Friends' reports stay. Click twice to confirm.")
        row.delete:Hide()
        row.name:SetWordWrap(false)
        row.detail:SetWordWrap(false)
        row.tag:SetWordWrap(false)
        if row.tag.SetJustifyH then row.tag:SetJustifyH("CENTER") end
        row:SetScript("OnEnter", function(self)
            if self.group and self.bg and self.bg.SetColorTexture and ctx.selected ~= self.group.key then
                self.bg:SetColorTexture(UI.ROW_ON[1], UI.ROW_ON[2], UI.ROW_ON[3], .72)
            end
            if not self.group or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.group.name, unpack(UI.GOLD))
            GameTooltip:AddLine("Click to read. Delete on the row withdraws only your report.", .9, .9, .9, true)
            local key = ctx.groupEnemyKey(self.group)
            local seen = key and A.sightingFor and A.sightingFor(key, self.group.place or A.listPlace())
            local when = A.formatSeenWhen and A.formatSeenWhen(seen)
            if when then
                local line = "Last seen " .. when
                if seen.zone ~= "" then line = line .. " · " .. seen.zone end
                GameTooltip:AddLine(line, .72, .68, .58, true)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function(self)
            if self.group and self.bg and self.bg.SetColorTexture then
                self.bg:SetColorTexture(unpack(ctx.selected == self.group.key and UI.ROW_ON or UI.ROW))
            end
            if GameTooltip then GameTooltip:Hide() end
        end)
        row:SetScript("OnClick", function(self)
            if self.group and ctx.selectEnemy then ctx.selectEnemy(self.group) end
        end)
        ctx.rows[i] = row
        return row
    end
    for i = 1, 12 do ctx.ensureListRow(i) end

    ctx.ui.empty = CreateFrame("Frame", nil, list)
    ctx.ui.empty:SetPoint("TOPLEFT", 18, -186)
    ctx.ui.empty:SetSize(lw - 50, 180)
    ctx.ui.emptyTitle = UI.text(ctx.ui.empty, "", 0, 0, lw - 60, "GameFontNormalLarge", UI.HEAD)
    ctx.ui.emptyBody = UI.text(ctx.ui.empty, "", 0, 36, lw - 60, "GameFontHighlight", UI.INK_MUTED)
    ctx.ui.emptyFriends = UI.button(ctx.ui.empty, "Open Friends", 0, 92, 148, function()
        ctx.switch("friends")
    end, "primary")
    ctx.ui.emptyFriends:Hide()
    ctx.ui.listOverflow = UI.text(list, "", 10, ch - 40, 220, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.listOverflow:Hide()
    -- Hidden leftovers from the old pager. Tests still require these widgets.
    ctx.ui.prev = UI.button(list, "Previous", 8, ch - 28, 72, function() end)
    ctx.ui.prev:Hide()
    ctx.ui.pagination = UI.text(list, "", 84, ch - 22, 70, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.pagination:Hide()
    ctx.ui.reveal = UI.button(list, "Show in list", lw - 132, ch - 34, 118, ctx.showInList)
    ctx.ui.next = UI.button(list, "Next", lw - 80, ch - 28, 64, function() end)
    ctx.ui.next:Hide()
end

function ctx.refreshLedger(all, filtered, lookup)
    if ctx.ui.prev then ctx.ui.prev:Hide() end
    if ctx.ui.next then ctx.ui.next:Hide() end
    if ctx.ui.pagination then ctx.ui.pagination:Hide() end
    local query = ctx.ui.search:GetText():lower()
    ctx.ui.clearSearch:SetEnabled(query ~= "")
    for id, b in pairs(ctx.filters) do
        b:SetText(b.caption)
        UI.paintChip(b, id == ctx.filter)
    end
    if ctx.sortButtons then
        local sort = ctx.sort or "seen"
        for id, b in pairs(ctx.sortButtons) do
            b:SetText(b.caption)
            UI.paintChip(b, id == sort)
        end
    end
    if ctx.ui.compact then
        ctx.ui.compact:SetText(ctx.compact and "Comfort" or "Compact")
    end
    local pool = UI.ROWS or 80
    local rowH = ctx.rowHeight()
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
                if row.SetHeight then row:SetHeight(rowH - 3) end
                if row.bg and row.bg.SetHeight then row.bg:SetHeight(rowH - 3) end
                if row.stripe and row.stripe.SetHeight then row.stripe:SetHeight(rowH - 3) end
                row.name:SetText(UI.shorten(g.name, 28))
                local face = A.faceFor and A.faceFor(g.key)
                UI.paintFace(row.classIcon, row.raceIcon, face)
                local faced = (row.classIcon and row.classIcon.shown) or (row.raceIcon and row.raceIcon.shown)
                local nameX = faced and 66 or 12
                if ctx.layoutListRow then ctx.layoutListRow(row, nameX) end
                if ctx.compact then
                    row.detail:Hide()
                    row.name:ClearAllPoints()
                    row.name:SetPoint("TOPLEFT", nameX, -8)
                else
                    row.detail:Show()
                    row.name:ClearAllPoints()
                    row.name:SetPoint("TOPLEFT", nameX, -6)
                    row.detail:ClearAllPoints()
                    row.detail:SetPoint("TOPLEFT", nameX, -24)
                end
                local s, mixed = ctx.groupStance(g)
                row.tag:SetText(mixed and "Mixed" or s.label)
                local color = mixed and UI.MUTED or s.color
                row.tag:SetTextColor(unpack(color))
                row.stripe:SetColorTexture(color[1], color[2], color[3], 1)
                if row.chip then
                    row.chip:SetColorTexture(color[1], color[2], color[3], mixed and .18 or .28)
                end
                row.detail:SetText(ctx.reportSummary(g))
                local nameColor = UI.INK
                if face and face.class and UI.classInk then
                    nameColor = UI.classInk(face.class, UI.INK)
                end
                row.name:SetTextColor(unpack(nameColor))
                row.detail:SetTextColor(unpack(UI.INK_MUTED))
                row.bg:SetColorTexture(unpack(ctx.selected == g.key and UI.ROW_ON or UI.ROW))
                if row.delete then
                    local own = ctx.ownReport(g)
                    row.delete:SetShown(own ~= nil)
                    if own then
                        row.delete:SetText(ctx.armedListDelete == g.key and "Confirm" or "Delete")
                    end
                end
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
            ctx.ui.emptyBody:SetText("Add target, or type a full name.\nYou can keep a private list. Open Friends when you want to share.")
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
        ctx.ui.emptyFriends:SetShown(#all == 0 and friendsN == 0 and ctx.onList())
    end
    ctx.ui.reveal:SetShown(lookup[ctx.selected] ~= nil and not selectionInFilter)
end
