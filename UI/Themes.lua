local _, A = ...
local unpack = unpack or table.unpack
local UI = A.UI

-- Original Vendetta palettes for the Field Dossier shell.
-- Stance colors stay fixed so Avenge / Avoid / Watch keep the same meaning.
A.THEMES = {
    {
        id = "dusk",
        label = "Dusk",
        hint = "Default Field Dossier: stone grounds and a bronze accent.",
        GOLD = { .78, .64, .38 },
        INK = { .94, .91, .84 },
        INK_MUTED = { .70, .66, .58 },
        WHITE = { .96, .93, .86 },
        FRAME_MUTED = { .66, .62, .54 },
        FIELD_HINT = { .52, .48, .42 },
        DUSK = { .055, .050, .044, .98 },
        PAGE_VEIL = { .102, .094, .082, .98 },
        RAIL = { .038, .034, .030, .99 },
        FIELD = { .028, .025, .022, .88 },
        ROW = { .145, .132, .112, .78 },
        ROW_ON = { .22, .184, .120, .94 },
        EDGE = { .78, .64, .38, .16 },
        EDGE_STRONG = { .78, .64, .38, .30 },
        BUTTON_FACE = {
            quiet = { .13, .12, .10, 1 },
            primary = { .42, .32, .16, 1 },
            danger = { .46, .16, .14, 1 },
        },
        BUTTON_INK = {
            quiet = { .94, .91, .84 },
            primary = { .96, .93, .86 },
            danger = { 1, .88, .86 },
        },
    },
    {
        id = "parchment",
        label = "Parchment",
        hint = "Warm leather and cream ink. Dark enough to read over the world.",
        GOLD = { .86, .70, .38 },
        INK = { .96, .92, .82 },
        INK_MUTED = { .78, .72, .60 },
        WHITE = { .98, .95, .88 },
        FRAME_MUTED = { .74, .68, .56 },
        FIELD_HINT = { .62, .56, .46 },
        DUSK = { .12, .09, .06, .97 },
        PAGE_VEIL = { .18, .13, .09, .98 },
        RAIL = { .10, .07, .05, .99 },
        FIELD = { .08, .06, .04, .82 },
        ROW = { .24, .18, .12, .70 },
        ROW_ON = { .34, .26, .14, .90 },
        EDGE = { 1, .92, .78, .14 },
        EDGE_STRONG = { 1, .92, .78, .22 },
        BUTTON_FACE = {
            quiet = { .22, .16, .11, 1 },
            primary = { .50, .34, .14, 1 },
            danger = { .46, .18, .14, 1 },
        },
        BUTTON_INK = {
            quiet = { .96, .92, .82 },
            primary = { .98, .95, .88 },
            danger = { 1, .88, .82 },
        },
    },
    {
        id = "alliance",
        label = "Alliance",
        hint = "Deep blue panels with gold trim.",
        GOLD = { .92, .78, .38 },
        INK = { .93, .95, .99 },
        INK_MUTED = { .70, .78, .90 },
        WHITE = { .96, .97, 1 },
        FRAME_MUTED = { .66, .74, .88 },
        FIELD_HINT = { .52, .60, .74 },
        DUSK = { .05, .08, .16, .97 },
        PAGE_VEIL = { .08, .12, .22, .98 },
        RAIL = { .04, .06, .12, .99 },
        FIELD = { .03, .05, .10, .82 },
        ROW = { .10, .16, .28, .70 },
        ROW_ON = { .16, .24, .38, .90 },
        EDGE = { .70, .80, 1, .14 },
        EDGE_STRONG = { .78, .86, 1, .22 },
        BUTTON_FACE = {
            quiet = { .10, .16, .28, 1 },
            primary = { .22, .34, .58, 1 },
            danger = { .48, .18, .18, 1 },
        },
        BUTTON_INK = {
            quiet = { .93, .95, .99 },
            primary = { .96, .97, 1 },
            danger = { 1, .88, .86 },
        },
    },
    {
        id = "horde",
        label = "Horde",
        hint = "Dark crimson panels with gold trim.",
        GOLD = { .92, .72, .34 },
        INK = { .98, .93, .90 },
        INK_MUTED = { .84, .70, .66 },
        WHITE = { 1, .96, .94 },
        FRAME_MUTED = { .80, .66, .62 },
        FIELD_HINT = { .66, .52, .48 },
        DUSK = { .12, .05, .05, .97 },
        PAGE_VEIL = { .18, .08, .08, .98 },
        RAIL = { .09, .03, .03, .99 },
        FIELD = { .08, .03, .03, .82 },
        ROW = { .26, .10, .10, .70 },
        ROW_ON = { .38, .16, .12, .90 },
        EDGE = { 1, .78, .70, .14 },
        EDGE_STRONG = { 1, .82, .74, .22 },
        BUTTON_FACE = {
            quiet = { .24, .10, .10, 1 },
            primary = { .52, .22, .14, 1 },
            danger = { .50, .14, .14, 1 },
        },
        BUTTON_INK = {
            quiet = { .98, .93, .90 },
            primary = { 1, .96, .94 },
            danger = { 1, .88, .86 },
        },
    },
    {
        id = "night",
        label = "Night",
        hint = "Near-black panels with a cold silver accent.",
        GOLD = { .78, .84, .92 },
        INK = { .92, .94, .97 },
        INK_MUTED = { .68, .72, .80 },
        WHITE = { .96, .97, .99 },
        FRAME_MUTED = { .64, .68, .76 },
        FIELD_HINT = { .50, .54, .62 },
        DUSK = { .03, .03, .04, .98 },
        PAGE_VEIL = { .06, .06, .08, .98 },
        RAIL = { .02, .02, .03, .99 },
        FIELD = { .02, .02, .03, .86 },
        ROW = { .10, .10, .13, .72 },
        ROW_ON = { .18, .18, .22, .92 },
        EDGE = { 1, 1, 1, .08 },
        EDGE_STRONG = { 1, 1, 1, .14 },
        BUTTON_FACE = {
            quiet = { .10, .10, .13, 1 },
            primary = { .28, .32, .40, 1 },
            danger = { .42, .16, .16, 1 },
        },
        BUTTON_INK = {
            quiet = { .92, .94, .97 },
            primary = { .96, .97, .99 },
            danger = { 1, .88, .86 },
        },
    },
    {
        id = "ember",
        label = "Ember",
        hint = "Charcoal panels with a hot ember accent.",
        GOLD = { .96, .58, .28 },
        INK = { .97, .94, .90 },
        INK_MUTED = { .80, .72, .64 },
        WHITE = { 1, .97, .94 },
        FRAME_MUTED = { .76, .68, .60 },
        FIELD_HINT = { .62, .54, .46 },
        DUSK = { .08, .06, .05, .97 },
        PAGE_VEIL = { .13, .09, .07, .98 },
        RAIL = { .06, .04, .03, .99 },
        FIELD = { .05, .03, .02, .84 },
        ROW = { .20, .13, .10, .70 },
        ROW_ON = { .32, .18, .10, .90 },
        EDGE = { 1, .82, .64, .12 },
        EDGE_STRONG = { 1, .82, .64, .20 },
        BUTTON_FACE = {
            quiet = { .18, .12, .10, 1 },
            primary = { .58, .28, .12, 1 },
            danger = { .50, .16, .12, 1 },
        },
        BUTTON_INK = {
            quiet = { .97, .94, .90 },
            primary = { 1, .97, .94 },
            danger = { 1, .88, .82 },
        },
    },
}

local function themeById(id)
    id = A.plain(id, "string") and id:lower() or "dusk"
    for _, theme in ipairs(A.THEMES) do
        if theme.id == id then return theme end
    end
    return A.THEMES[1]
end

local function copyColor(dst, src)
    if type(dst) ~= "table" or type(src) ~= "table" then return end
    dst[1], dst[2], dst[3] = src[1], src[2], src[3]
    if src[4] ~= nil then dst[4] = src[4] end
end

function A.themeId()
    local id = A.store and A.store.settings and A.store.settings.theme
    return themeById(id).id
end

function A.applyTheme(id)
    local theme = themeById(id)
    copyColor(UI.GOLD, theme.GOLD)
    copyColor(UI.HEAD, theme.GOLD)
    copyColor(UI.INK, theme.INK)
    copyColor(UI.INK_MUTED, theme.INK_MUTED)
    copyColor(UI.MUTED, theme.INK_MUTED)
    copyColor(UI.WHITE, theme.WHITE)
    copyColor(UI.FRAME_MUTED, theme.FRAME_MUTED)
    copyColor(UI.FIELD_HINT, theme.FIELD_HINT)
    copyColor(UI.DUSK, theme.DUSK)
    copyColor(UI.STONE, theme.DUSK)
    copyColor(UI.PAGE_VEIL, theme.PAGE_VEIL)
    if UI.RAIL and theme.RAIL then copyColor(UI.RAIL, theme.RAIL) end
    copyColor(UI.FIELD, theme.FIELD)
    copyColor(UI.ROW, theme.ROW)
    copyColor(UI.ROW_ON, theme.ROW_ON)
    copyColor(UI.EDGE, theme.EDGE)
    copyColor(UI.EDGE_STRONG, theme.EDGE_STRONG)
    copyColor(UI.OPINION, theme.GOLD)
    for role, face in pairs(theme.BUTTON_FACE) do
        UI.BUTTON_FACE[role] = UI.BUTTON_FACE[role] or {}
        copyColor(UI.BUTTON_FACE[role], face)
    end
    for role, ink in pairs(theme.BUTTON_INK) do
        UI.BUTTON_INK[role] = UI.BUTTON_INK[role] or {}
        copyColor(UI.BUTTON_INK[role], ink)
    end
    A._theme = theme.id
    return theme.id
end

local function paintBit(bit)
    local obj, token = bit.obj, bit.token
    if not obj then return end
    if bit.kind == "text" and obj.SetTextColor then
        local color = UI[token] or UI.INK
        obj:SetTextColor(unpack(color))
    elseif bit.kind == "tex" and obj.SetColorTexture then
        local color = UI[token]
        if color then obj:SetColorTexture(unpack(color)) end
    elseif bit.kind == "button" then
        local role = token or obj.role or "quiet"
        if obj.bg and obj.bg.SetColorTexture then
            obj.bg:SetColorTexture(unpack(UI.BUTTON_FACE[role] or UI.BUTTON_FACE.quiet))
        end
        if obj.label and obj.label.SetTextColor then
            obj.label:SetTextColor(unpack(UI.BUTTON_INK[role] or UI.INK))
        end
        if obj.edgeTop and obj.edgeTop.SetColorTexture then
            obj.edgeTop:SetColorTexture(unpack(UI.EDGE_STRONG))
        end
        if obj.edge and obj.edge.SetColorTexture then
            if role == "danger" then
                obj.edge:SetColorTexture(UI.BURGUNDY[1], UI.BURGUNDY[2], UI.BURGUNDY[3], .9)
            else
                obj.edge:SetColorTexture(unpack(UI.EDGE))
            end
        end
    end
end

function A.paintTheme()
    for i = 1, #(A._themeBits or {}) do
        paintBit(A._themeBits[i])
    end
    local win = A._win
    if win and win.ui then
        if win.ui.wash and win.ui.wash.SetColorTexture then
            win.ui.wash:SetColorTexture(unpack(UI.DUSK))
        end
        if win.ui.rail and win.ui.rail.SetColorTexture then
            win.ui.rail:SetColorTexture(unpack(UI.RAIL or UI.DUSK))
        end
        if win.ui.heading and win.ui.heading.SetTextColor then
            win.ui.heading:SetTextColor(unpack(UI.GOLD))
        end
        if win.ui.summary and win.ui.summary.SetTextColor then
            win.ui.summary:SetTextColor(unpack(UI.FRAME_MUTED))
        end
        if win.ui.wordmark and win.ui.wordmark.SetTextColor then
            win.ui.wordmark:SetTextColor(unpack(UI.GOLD))
        end
    end
    if A.refresh then A.refresh() end
    if A.refreshOptions then A.refreshOptions() end
end

function A.setTheme(id)
    if not A.plain(id, "string") or id == "" then return false, "Unknown theme." end
    local want = id:lower()
    local theme
    for _, row in ipairs(A.THEMES) do
        if row.id == want then theme = row break end
    end
    if not theme then return false, "Unknown theme." end
    if A.store and A.store.settings then
        A.store.settings.theme = theme.id
    end
    A.applyTheme(theme.id)
    A.paintTheme()
    return true, theme.label
end
