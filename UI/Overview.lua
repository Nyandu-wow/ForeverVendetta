local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI

-- Overview is a control-room, not a second ledger. It answers: who was seen,
-- which reports disagree, who just attacked, and whether sharing is healthy.
function A.buildOverviewUI(ctx)
    local p = ctx.pages.overview
    local cy, ch = UI.CONTENT_Y or 108, UI.CONTENT_H or 430
    local lw, ew = UI.LIST_W or 430, UI.EDITOR_W or 406

    local left = UI.panel(p, 16, cy, lw, ch)
    UI.text(left, "Recently seen", 12, 10, lw - 28, "GameFontNormal", UI.HEAD)
    UI.text(left, "Logged on this character when a listed enemy was visible.", 12, 28, lw - 28, "GameFontHighlightSmall", UI.LOGGED or UI.INK_MUTED)
    ctx.ui.overviewSeen = {}
    for i = 1, 7 do
        local row = CreateFrame("Button", nil, left)
        row:SetPoint("TOPLEFT", 10, -50 - (i - 1) * 36)
        row:SetSize(lw - 24, 34)
        row.bg = UI.rect(row, 0, 0, lw - 24, 34, UI.ROW)
        row.name = UI.text(row, "", 8, 3, lw - 140, "GameFontHighlight", UI.INK)
        row.detail = UI.text(row, "", 8, 17, lw - 40, "GameFontHighlightSmall", UI.INK_MUTED)
        row.name:SetWordWrap(false)
        row.detail:SetWordWrap(false)
        row:SetScript("OnClick", function(self)
            if self.who then A.openEnemy(self.who, self.place) end
        end)
        row:Hide()
        ctx.ui.overviewSeen[i] = row
    end
    ctx.ui.overviewSeenEmpty = UI.text(left, "No sightings yet. Seen fills when a listed enemy is on a nameplate, target, focus, or mouseover.", 12, 56, lw - 36, "GameFontHighlight", UI.INK_MUTED)

    local right = UI.panel(p, 16 + lw + 12, cy, ew, ch)
    UI.text(right, "Needs attention", 12, 10, ew - 28, "GameFontNormal", UI.HEAD)
    ctx.ui.overviewMixed = UI.text(right, "", 12, 32, ew - 28, "GameFontHighlightSmall", UI.OPINION or UI.GOLD)
    ctx.ui.overviewAttack = UI.text(right, "", 12, 72, ew - 28, "GameFontHighlightSmall", UI.INK)
    ctx.ui.overviewSync = UI.text(right, "", 12, 128, ew - 28, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.overviewHonesty = UI.text(right, "Logged = seen by this client.\nOpinion = a friend's report.\nGuessed = local D/K from recap, meter, or PARTY_KILL.", 12, 188, ew - 28, "GameFontHighlightSmall", UI.GUESSED or UI.INK_MUTED)
    UI.button(right, "Open World ledger", 12, 268, 180, function() ctx.switch("world") end, "primary")
    UI.button(right, "Open Friends", 200, 268, 140, function() ctx.switch("friends") end)
    UI.button(right, "Sync with friends", 12, 298, 180, function()
        A.sync()
        ctx.feedback(ctx.syncNote and ctx.syncNote() or "Sync queued.")
        A.refresh()
    end)
    UI.tip(right, "Overview", "A short control-room. The World and Battlegrounds tabs remain the full ledgers.")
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
            row.detail:SetText((item.place == "battleground" and "BG · " or "World · ") .. (when ~= "" and when or "seen"))
        end
    end
    if ctx.ui.overviewSeenEmpty then ctx.ui.overviewSeenEmpty:SetShown(shown == 0) end

    local mixed = 0
    local byName = {}
    for _, entry in ipairs(A.entries and A.entries() or {}) do
        local name = A.enemyName(entry.key)
        if name then
            local g = byName[name] or { modes = {} }
            g.modes[entry.report.mode] = true
            byName[name] = g
        end
    end
    for _, g in pairs(byName) do
        if A.count(g.modes) > 1 then mixed = mixed + 1 end
    end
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
    if ctx.ui.overviewSync then
        ctx.ui.overviewSync:SetText(ctx.syncNote and ctx.syncNote() or "")
    end
end
