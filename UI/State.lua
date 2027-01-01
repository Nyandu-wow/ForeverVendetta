local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI

-- Shared window state. Ledger, editor, and shell all read A._win.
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
    friendPage = 1,
    filter = "ALL",
    sort = "seen",
    compact = false,
    mode = "AVENGE",
    side = "edit",
    selected = nil,
    selectedRealm = nil,
    filling = nil,
    armedFriend = nil,
    armedWithdraw = nil,
    armedListDelete = nil,
    lastFiltered = nil,
}
A._win = ctx

function A.listPlace()
    return A.tabPlace(ctx.view)
end

function ctx.onList()
    return ctx.view == "world" or ctx.view == "battlegrounds"
end

function ctx.fieldHasFocus()
    local fields = {
        ctx.ui.search, ctx.ui.name, ctx.ui.note, ctx.ui.gold,
        ctx.ui.friendName, ctx.ui.trustCmd,
    }
    for _, field in ipairs(fields) do
        if field and field.HasFocus and field:HasFocus() then return true end
    end
    return false
end

ctx.feedback = function(msg, bad)
    if ctx.ui.feedback then
        ctx.ui.feedback:SetTextColor(unpack(bad and UI.ALERT or UI.GOLD))
        ctx.ui.feedback:SetText(msg)
    end
end

ctx.switch = function(to)
    ctx.feedback("")
    ctx.view = to
    ctx.armedFriend, ctx.armedWithdraw, ctx.armedListDelete = nil, nil, nil
    local showList = to == "world" or to == "battlegrounds"
    for id, p in pairs(ctx.pages) do
        if id == "enemies" then p:SetShown(ctx.panel:IsShown() and showList)
        else p:SetShown(ctx.panel:IsShown() and id == ctx.view) end
    end
    A.refresh()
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
