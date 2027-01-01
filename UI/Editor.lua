local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI
local ctx = A._win

local function ensureHistoryBlock(index)
    local block = ctx.historyBlocks[index]
    if block then return block end
    block = CreateFrame("Frame", nil, ctx.ui.historyChild)
    local histW = (UI.EDITOR_W or 360) - 40
    block:SetSize(histW, 58)
    block.bg = UI.rect(block, 0, 0, histW, 58, UI.ROW)
    block.stripe = UI.rect(block, 0, 0, 4, 58, UI.STANCES[1].color, "ARTWORK")
    block.who = UI.text(block, "", 12, 6, histW - 20, "GameFontNormalSmall", UI.HEAD)
    block.body = UI.text(block, "", 12, 24, histW - 20, "GameFontHighlightSmall", UI.INK)
    block.who:SetWordWrap(false)
    block.body:SetWordWrap(true)
    ctx.historyBlocks[index] = block
    return block
end

function ctx.newReport()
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

function ctx.selectEnemy(g)
    ctx.selected, ctx.armedWithdraw = g.key, nil
    ctx.side = "detail"
    local own = ctx.ownReport(g)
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
    ctx.scrollListToSelected()
end

function ctx.beginEdit()
    ctx.side = "edit"
    ctx.armedWithdraw = nil
    local _, lookup = ctx.groups()
    local g = ctx.selected and lookup[ctx.selected]
    local own = ctx.ownReport(g)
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

function ctx.saveReport()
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
    ctx.showInList()
end

function A.prepareEnemyDraft(who, note, draftMode, place)
    if not who then return false, "No enemy identity." end
    if not ctx.panel then ctx.build() end
    local tab = A.normalizePlace(place or A.listPlace()) == "battleground" and "battlegrounds" or "world"
    ctx.panel:Show()
    ctx.switch(tab)
    if A.rememberFace and A.flag(UnitExists, "target") then A.rememberFace("target", who.key) end
    local _, lookup = ctx.groups()
    if lookup[who.name:lower()] then
        ctx.selectEnemy(lookup[who.name:lower()])
        ctx.beginEdit()
    else
        ctx.newReport()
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
    local _, lookup = ctx.groups()
    local g = lookup[who.name:lower()]
    if not g then return A.prepareEnemyDraft(who, nil, nil, norm) end
    ctx.selectEnemy(g)
    return true
end

function ctx.useTarget()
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

function ctx.refreshEditor(lookup)
    local g = ctx.selected and lookup[ctx.selected]
    local own = ctx.ownReport(g)
    local chosen = ctx.stanceInfo(ctx.mode)
    if not g then ctx.side = "edit" end
    local editing = ctx.side == "edit"
    ctx.ui.editorTitle:SetText(g and UI.shorten(g.name, (editing and 18) or 28) or "Add your report")
    -- Room for "Back to reading" on the title row while editing.
    ctx.ui.editorTitle:SetWidth((g and editing) and 140 or 240)
    local editorFace = g and A.faceFor and A.faceFor(g.key)
    UI.paintFace(ctx.ui.editorClass, ctx.ui.editorRace, editorFace)
    if g and editorFace and editorFace.class and UI.classInk then
        ctx.ui.editorTitle:SetTextColor(unpack(UI.classInk(editorFace.class, UI.HEAD)))
    else
        ctx.ui.editorTitle:SetTextColor(unpack(UI.HEAD))
    end
    if g then ctx.ui.name:Disable() else ctx.ui.name:Enable() end
    ctx.ui.save:SetText(own and "Save changes" or "Save report")
    ctx.ui.withdraw:SetEnabled(own ~= nil)
    ctx.ui.withdraw:SetText(ctx.armedWithdraw and "Confirm removal" or "Withdraw")
    local enemyKey = ctx.groupEnemyKey(g)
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
            local s, mixed = ctx.groupStance(g)
            local line = mixed and "Opinion · Mixed stances" or ("Opinion · " .. s.label)
            local seen = enemyKey and A.sightingFor and A.sightingFor(enemyKey, g.place or A.listPlace())
            local seenLine = "Logged · not seen yet"
            if seen and (tonumber(seen.ts) or 0) > 0 then
                seenLine = "Logged · seen " .. (A.formatSeenShort(seen) or "")
            end
            local score = enemyKey and A.scoreFor and A.scoreFor(enemyKey, g.place or A.listPlace()) or { deaths = 0, kills = 0 }
            local guess = "Guessed · D" .. (score.deaths or 0) .. "/K" .. (score.kills or 0)
            ctx.ui.detailBlurb:SetText(seenLine .. "\n" .. line .. " · each report keeps its author\n" .. guess .. " · " .. ctx.reportSummary(g))
            ctx.ui.detailBlurb:Hide()
            if ctx.ui.factLogged then
                ctx.ui.factLogged:SetText(seenLine)
                ctx.ui.factOpinion:SetText(line .. " · each report keeps its author")
                ctx.ui.factGuessed:SetText(guess .. " · " .. ctx.reportSummary(g))
                ctx.ui.factLogged:Show()
                ctx.ui.factOpinion:Show()
                ctx.ui.factGuessed:Show()
            end
        else
            ctx.ui.detailBlurb:Hide()
            if ctx.ui.factLogged then
                ctx.ui.factLogged:Hide()
                ctx.ui.factOpinion:Hide()
                ctx.ui.factGuessed:Hide()
            end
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
            ctx.ui.mute:SetPoint("TOPLEFT", 232, -292)
        else
            ctx.ui.mute:SetPoint("TOPLEFT", 254, -128)
        end
        ctx.ui.mute:SetShown(g ~= nil)
    end
    if ctx.ui.pin then
        local pinned = enemyKey and A.isPinned and A.isPinned(enemyKey, g.place or A.listPlace())
        ctx.ui.pin:SetEnabled(g ~= nil)
        ctx.ui.pin:SetText(pinned and "Unpin" or "Pin")
        ctx.ui.pin:ClearAllPoints()
        ctx.ui.pin:SetPoint("TOPLEFT", 172, -128)
        ctx.ui.pin:SetShown(g ~= nil and not editing)
    end

    ctx.ui.historyTitle:SetText(g and (#g.reports .. (#g.reports == 1 and " report" or " reports")) or "Reports")
    local y = 0
    if g and #g.reports > 0 then
        ctx.ui.historyEmpty:Hide()
        for i, entry in ipairs(g.reports) do
            local block = ensureHistoryBlock(i)
            local r = entry.report
            local s = ctx.stanceInfo(r.mode)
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
            y = y + 62
        end
        for i = #g.reports + 1, #ctx.historyBlocks do ctx.historyBlocks[i]:Hide() end
    else
        for _, block in ipairs(ctx.historyBlocks) do block:Hide() end
        ctx.ui.historyEmpty:Show()
        ctx.ui.historyEmpty:SetText(g and "No active reports on this enemy." or "Select an enemy to read every report.\n\nYour reason stays separate from your friends' reasons.")
    end
    ctx.ui.historyChild:SetHeight(math.max(110, y > 0 and y or 110))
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
    local showAttackers = editing and ctx.onList() and #unlisted > 0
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
        local histW = (UI.EDITOR_W or 360) - 36
        ctx.ui.historyTitle:ClearAllPoints()
        ctx.ui.historyScroll:ClearAllPoints()
        if not editing then
            ctx.ui.historyTitle:SetPoint("TOPLEFT", 12, -168)
            ctx.ui.historyScroll:SetPoint("TOPLEFT", 12, -188)
            ctx.ui.historyScroll:SetSize(histW, 292)
        elseif showAttackers then
            if ctx.ui.attackerLabel then
                ctx.ui.attackerLabel:ClearAllPoints()
                ctx.ui.attackerLabel:SetPoint("TOPLEFT", 12, -324)
            end
            for i = 1, #ctx.attackerButtons do
                local b = ctx.attackerButtons[i]
                if b and b.ClearAllPoints then
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", 12 + (i - 1) * 114, -342)
                end
            end
            ctx.ui.historyTitle:SetPoint("TOPLEFT", 12, -374)
            ctx.ui.historyScroll:SetPoint("TOPLEFT", 12, -392)
            ctx.ui.historyScroll:SetSize(histW, 96)
        else
            ctx.ui.historyTitle:SetPoint("TOPLEFT", 12, -328)
            ctx.ui.historyScroll:SetPoint("TOPLEFT", 12, -348)
            ctx.ui.historyScroll:SetSize(histW, 140)
        end
    end
end

function ctx.buildEditor(e, ew)
    local formW = ew - 28
    ctx.ui.editorClass = e:CreateTexture(nil, "ARTWORK")
    ctx.ui.editorClass:SetSize(28, 28)
    ctx.ui.editorClass:SetPoint("TOPLEFT", 12, -10)
    ctx.ui.editorClass:Hide()
    ctx.ui.editorRace = e:CreateTexture(nil, "ARTWORK")
    ctx.ui.editorRace:SetSize(28, 28)
    ctx.ui.editorRace:SetPoint("LEFT", ctx.ui.editorClass, "RIGHT", 4, 0)
    ctx.ui.editorRace:Hide()
    ctx.ui.editorTitle = UI.text(e, "Add your report", 72, 12, formW - 140, "GameFontNormalLarge", UI.HEAD)
    ctx.ui.editorTitle:SetWordWrap(false)
    ctx.ui.detailBlurb = UI.text(e, "", 12, 48, formW, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.detailBlurb:Hide()
    ctx.ui.factLogged = UI.text(e, "", 12, 48, formW, "GameFontHighlightSmall", UI.LOGGED or UI.INK)
    ctx.ui.factOpinion = UI.text(e, "", 12, 66, formW, "GameFontHighlightSmall", UI.OPINION or UI.GOLD)
    ctx.ui.factGuessed = UI.text(e, "", 12, 84, formW, "GameFontHighlightSmall", UI.GUESSED or UI.INK_MUTED)
    ctx.ui.factLogged:Hide()
    ctx.ui.factOpinion:Hide()
    ctx.ui.factGuessed:Hide()
    ctx.ui.editBtn = UI.button(e, "Edit my report", 12, 128, 148, ctx.beginEdit, "primary")
    ctx.ui.editBtn:Hide()
    ctx.ui.backDetail = UI.button(e, "Back to reading", ew - 132, 10, 116, function()
        ctx.side = "detail"
        ctx.armedWithdraw = nil
        ctx.feedback("Reading reports.")
        A.refresh()
    end)
    ctx.ui.backDetail:Hide()
    ctx.ui.nameLabel = UI.text(e, "Enemy full name", 12, 40, formW, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.name = UI.edit(e, 12, 56, formW, 64)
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
        local b = UI.button(e, s.label, 12 + (i - 1) * 114, 92, 104, function()
            ctx.mode = s.id
            A.refresh()
        end)
        b.mark = UI.rect(b, 8, 24, 88, 2, s.color, "OVERLAY")
        UI.tip(b, s.label, s.hint)
        ctx.stanceButtons[s.id] = b
    end
    ctx.ui.stanceHint = UI.text(e, UI.STANCES[1].hint, 12, 124, formW, "GameFontHighlightSmall", UI.STANCES[1].color)
    ctx.ui.reasonLabel = UI.text(e, "Reason (optional)", 12, 144, formW, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.reasonChips = {}
    for i, label in ipairs(A.REASON_CHIPS or {}) do
        local chip = UI.button(e, label, 12 + (i - 1) * 86, 162, 76, function()
            ctx.filling = true
            ctx.ui.note:SetText(label)
            ctx.filling = false
            ctx.feedback("Reason filled. Edit it or save.")
        end)
        UI.tip(chip, label, "Fills the reason box. You can still edit before saving.")
        ctx.ui.reasonChips[i] = chip
    end
    local noteScroll = CreateFrame("ScrollFrame", nil, e)
    ctx.ui.noteScroll = noteScroll
    noteScroll:SetPoint("TOPLEFT", 12, -194)
    noteScroll:SetSize(formW, 56)
    UI.rect(noteScroll, 0, 0, formW, 56, UI.FIELD or { .03, .025, .028, .86 })
    ctx.ui.note = UI.edit(noteScroll, 0, 0, formW, 96, true)
    noteScroll:SetScrollChild(ctx.ui.note)
    ctx.ui.note:SetScript("OnTabPressed", function() if ctx.ui.gold then ctx.ui.gold:SetFocus() else ctx.ui.name:SetFocus() end end)
    ctx.ui.note:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local current = noteScroll:GetVerticalScroll()
        if not A.plain(current, "number") then current = 0 end
        local bottom = -y + height
        if -y < current then noteScroll:SetVerticalScroll(-y)
        elseif bottom > current + 56 then noteScroll:SetVerticalScroll(bottom - 56) end
    end)
    ctx.ui.goldLabel = UI.text(e, "Gold promised", 12, 260, 120, "GameFontHighlightSmall", UI.INK_MUTED)
    ctx.ui.gold = UI.edit(e, 130, 256, 96, 16)
    UI.placeholder(ctx.ui.gold, "0")
    UI.tip(ctx.ui.gold, "Gold promised", "Friends-only text. No mail or COD. Synced when above 0.")
    ctx.ui.gold:SetScript("OnEnterPressed", ctx.saveReport)
    ctx.ui.gold:SetScript("OnTabPressed", function() ctx.ui.note:SetFocus() end)
    ctx.ui.save = UI.button(e, "Save report", 12, 292, 100, ctx.saveReport, "primary")
    ctx.ui.withdraw = UI.button(e, "Withdraw", 120, 292, 104, function()
        local _, lookup = ctx.groups()
        local own = ctx.ownReport(ctx.selected and lookup[ctx.selected])
        if not own then return end
        if ctx.armedWithdraw ~= ctx.selected then
            ctx.armedWithdraw = ctx.selected
            ctx.feedback("Click Confirm removal to withdraw only your report.")
            A.refresh()
            return
        end
        local ok, err = ctx.withdrawOwn(own)
        ctx.armedWithdraw = nil
        ctx.armedListDelete = nil
        ctx.feedback(ok and "Your report was withdrawn. Your friends' reports stay." or err, not ok)
        if ok then
            ctx.ui.note:SetText("")
            if ctx.ui.gold then ctx.ui.gold:SetText("") end
        end
        A.refresh()
    end, "danger")
    UI.tip(ctx.ui.withdraw, "Withdraw your report", "Only your current character's report is removed. Friends' reports remain. Click twice to confirm.")
    ctx.ui.mute = UI.button(e, "Mute alerts", 232, 292, 108, function()
        local _, lookup = ctx.groups()
        local g = ctx.selected and lookup[ctx.selected]
        if not g then
            ctx.feedback("Select an enemy first.", true)
            return
        end
        local key = ctx.groupEnemyKey(g)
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
    ctx.ui.pin = UI.button(e, "Pin", 172, 128, 70, function()
        local _, lookup = ctx.groups()
        local g = ctx.selected and lookup[ctx.selected]
        if not g then
            ctx.feedback("Select an enemy first.", true)
            return
        end
        local key = ctx.groupEnemyKey(g)
        if not key then return end
        local place = g.place or A.listPlace()
        local on = not (A.isPinned and A.isPinned(key, place))
        local ok, err = A.setPinned(key, place, on)
        ctx.feedback(ok and (on and ("Pinned " .. g.name .. ".") or ("Unpinned " .. g.name .. ".")) or err, not ok)
        A.refresh()
    end)
    UI.tip(ctx.ui.pin, "Pin enemy", "Keeps this enemy at the top of your local list. Not shared.")
    ctx.ui.pin:Hide()
    ctx.ui.attackerLabel = UI.text(e, "Recent attackers", 12, 324, formW, "GameFontNormalSmall", UI.HEAD)
    ctx.ui.attackerLabel:Hide()
    for i = 1, 3 do
        local b = UI.button(e, "", 12 + (i - 1) * 114, 342, 104, function(self)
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
    ctx.ui.historyTitle = UI.text(e, "Reports", 12, 328, formW, "GameFontNormalSmall", UI.HEAD)
    local scroll = CreateFrame("ScrollFrame", "ForeverVendettaHistoryScroll", e, "UIPanelScrollFrameTemplate")
    ctx.ui.historyScroll = scroll
    scroll:SetPoint("TOPLEFT", 12, -348)
    scroll:SetSize(formW - 8, 140)
    ctx.ui.historyChild = CreateFrame("Frame", nil, scroll)
    ctx.ui.historyChild:SetSize(formW - 8, 140)
    scroll:SetScrollChild(ctx.ui.historyChild)
    ctx.ui.historyEmpty = UI.text(ctx.ui.historyChild, "", 0, 0, formW - 20, "GameFontHighlightSmall", UI.INK_MUTED)
end
