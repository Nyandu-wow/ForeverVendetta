local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI

-- Overview is an attention board, not a second ledger. It answers: who was seen,
-- which reports disagree, who just attacked, and whether sharing is healthy.
function A.buildOverviewUI(ctx)
    local p = ctx.pages.overview
    local cy, ch = UI.CONTENT_Y or 8, UI.CONTENT_H or 500
    local lw, ew = UI.LIST_W or 404, UI.EDITOR_W or 360

    local left = UI.panel(p, 12, cy, lw, ch)
    UI.text(left, "Recently seen", 14, 12, lw - 28, "GameFontNormal", UI.HEAD)
    UI.text(left, "Logged on this character when a listed enemy was visible.", 14, 32, lw - 28, "GameFontHighlightSmall", UI.LOGGED or UI.INK_MUTED)
    ctx.ui.overviewSeen = {}
    for i = 1, 5 do
        local row = CreateFrame("Button", nil, left)
        row:SetPoint("TOPLEFT", 10, -56 - (i - 1) * 40)
        row:SetSize(lw - 24, 36)
        row.bg = UI.rect(row, 0, 0, lw - 24, 36, UI.ROW)
        row.stripe = UI.rect(row, 0, 0, 3, 36, UI.LOGGED or UI.GOLD, "ARTWORK")
        row.name = UI.text(row, "", 12, 3, lw - 140, "GameFontNormal", UI.INK)
        row.detail = UI.text(row, "", 12, 18, lw - 40, "GameFontHighlightSmall", UI.INK_MUTED)
        row.name:SetWordWrap(false)
        row.detail:SetWordWrap(false)
        row:SetScript("OnClick", function(self)
            if self.who then A.openEnemy(self.who, self.place) end
        end)
        row:Hide()
        ctx.ui.overviewSeen[i] = row
    end
    ctx.ui.overviewSeenEmpty = UI.text(left, "No sightings yet. Seen fills when a listed enemy is on a nameplate, target, focus, or mouseover.", 14, 64, lw - 36, "GameFontHighlight", UI.INK_MUTED)

    UI.text(left, "Mixed reports", 14, 268, lw - 28, "GameFontNormal", UI.HEAD)
    UI.text(left, "Opinion: friends disagree on Avenge, Avoid, or Watch.", 14, 288, lw - 28, "GameFontHighlightSmall", UI.OPINION or UI.GOLD)
    ctx.ui.overviewMixedRows = {}
    for i = 1, 4 do
        local row = CreateFrame("Button", nil, left)
        row:SetPoint("TOPLEFT", 10, -310 - (i - 1) * 40)
        row:SetSize(lw - 24, 36)
        row.bg = UI.rect(row, 0, 0, lw - 24, 36, UI.ROW)
        row.stripe = UI.rect(row, 0, 0, 3, 36, UI.OPINION or UI.GOLD, "ARTWORK")
        row.name = UI.text(row, "", 12, 3, lw - 140, "GameFontNormal", UI.INK)
        row.detail = UI.text(row, "", 12, 18, lw - 40, "GameFontHighlightSmall", UI.INK_MUTED)
        row.name:SetWordWrap(false)
        row.detail:SetWordWrap(false)
        row:SetScript("OnClick", function(self)
            if self.who then A.openEnemy(self.who, self.place) end
        end)
        row:Hide()
        ctx.ui.overviewMixedRows[i] = row
    end
    ctx.ui.overviewMixedEmpty = UI.text(left, "No mixed stances right now.", 14, 318, lw - 36, "GameFontHighlightSmall", UI.INK_MUTED)

    local right = UI.panel(p, 12 + lw + 12, cy, ew, ch)
    UI.text(right, "Needs attention", 14, 12, ew - 28, "GameFontNormal", UI.HEAD)
    ctx.ui.overviewMixed = UI.text(right, "", 14, 38, ew - 28, "GameFontHighlightSmall", UI.OPINION or UI.GOLD)
    ctx.ui.overviewAttack = UI.text(right, "", 14, 86, ew - 28, "GameFontHighlightSmall", UI.INK)
    ctx.ui.overviewAlert = UI.text(right, "", 14, 128, ew - 28, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.overviewSync = UI.text(right, "", 14, 170, ew - 28, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.overviewHonesty = UI.text(right, "Logged = seen by this client.\nOpinion = a friend's report.\nGuessed = local D/K from recap, meter, or PARTY_KILL.", 14, 230, ew - 28, "GameFontHighlightSmall", UI.GUESSED or UI.INK_MUTED)
    UI.button(right, "Open World ledger", 14, 310, 176, function() ctx.switch("world") end, "primary")
    UI.button(right, "Open Friends", 202, 310, 140, function() ctx.switch("friends") end)
    UI.button(right, "Sync with friends", 14, 344, 188, function()
        A.sync()
        ctx.feedback(ctx.syncNote and ctx.syncNote() or "Sync queued.")
        A.refresh()
    end)
    UI.tip(right, "Overview", "A short attention board. The World and Battlegrounds tabs remain the full ledgers.")
end

function A.refreshOverview(ctx)
    if not ctx or not ctx.ui or not ctx.ui.overviewSeen then return end
    local rows = {}
    if A.store and type(A.store.sightings) == "table" then
        for slot, seen in pairs(A.store.sightings) do
            if type(seen) == "table" and (tonumber(seen.ts) or 0) > 0 then
                local enemyKey, place = A.splitSlot(slot)
                local name = A.enemyName and A.enemyName(enemyKey)
                if name then
                    rows[#rows + 1] = {
                        key = enemyKey,
                        name = name,
                        place = place,
                        ts = tonumber(seen.ts) or 0,
                        zone = A.plain(seen.zone, "string") and seen.zone or "",
                        seen = seen,
                    }
                end
            end
        end
    end
    table.sort(rows, function(a, b) return a.ts > b.ts end)
    local shown = 0
    for i, row in ipairs(ctx.ui.overviewSeen) do
        local item = rows[i]
        row:SetShown(item ~= nil)
        if item then
            shown = shown + 1
            row.who = { name = item.name, realm = A.realm(), key = item.key }
            row.place = item.place
            row.name:SetText(UI.shorten(item.name, 28))
            local when = A.formatSeenShort and A.formatSeenShort(item.seen) or ""
            local place = item.place == "battleground" and "BG" or "World"
            local zone = item.zone ~= "" and (" · " .. item.zone) or ""
            row.detail:SetText(place .. " · " .. (when ~= "" and when or "seen") .. zone)
        end
    end
    if ctx.ui.overviewSeenEmpty then ctx.ui.overviewSeenEmpty:SetShown(shown == 0) end

    local mixed = 0
    local mixedRows = {}
    local bySlot = {}
    for _, entry in ipairs(A.entries and A.entries() or {}) do
        local name = A.enemyName(entry.key)
        if name then
            local place = entry.place or "world"
            local slot = name .. "|" .. place
            local g = bySlot[slot] or { modes = {}, reports = {}, place = place, key = A.splitSlot(entry.key), name = entry.report.name }
            g.modes[entry.report.mode] = true
            g.reports[#g.reports + 1] = entry
            bySlot[slot] = g
        end
    end
    for _, g in pairs(bySlot) do
        if A.count(g.modes) > 1 then
            mixed = mixed + 1
            mixedRows[#mixedRows + 1] = g
        end
    end
    table.sort(mixedRows, function(a, b) return (a.name or "") < (b.name or "") end)
    local mixedShown = 0
    if ctx.ui.overviewMixedRows then
        for i, row in ipairs(ctx.ui.overviewMixedRows) do
            local item = mixedRows[i]
            row:SetShown(item ~= nil)
            if item then
                mixedShown = mixedShown + 1
                row.who = { name = item.name, realm = A.realm(), key = item.key }
                row.place = item.place
                row.name:SetText(UI.shorten(item.name, 28))
                local place = item.place == "battleground" and "BG" or "World"
                row.detail:SetText(place .. " · " .. #item.reports .. " reports · mixed stances")
            end
        end
    end
    if ctx.ui.overviewMixedEmpty then ctx.ui.overviewMixedEmpty:SetShown(mixedShown == 0) end
    if ctx.ui.overviewMixed then
        ctx.ui.overviewMixed:SetText(mixed == 0 and "Opinion: no mixed stances right now."
            or ("Opinion: " .. mixed .. (mixed == 1 and " enemy has" or " enemies have") .. " mixed Avenge / Avoid / Watch reports."))
    end

    local attackers = A.recentAttackers and A.recentAttackers() or {}
    if ctx.ui.overviewAttack then
        if #attackers == 0 then
            ctx.ui.overviewAttack:SetText("Guessed: no recent attackers this session.")
        else
            ctx.ui.overviewAttack:SetText("Guessed: last attacker " .. attackers[1].name .. " · " .. (attackers[1].why or "Attacked you"))
        end
    end
    if ctx.ui.overviewAlert then
        local last = A.lastAlertInfo
        if last and A.plain(last.title, "string") then
            ctx.ui.overviewAlert:SetText("This session: " .. last.title)
        else
            ctx.ui.overviewAlert:SetText("No warning has fired this session.")
        end
    end
    if ctx.ui.overviewSync then
        ctx.ui.overviewSync:SetText(ctx.syncNote and ctx.syncNote() or "")
    end
end
