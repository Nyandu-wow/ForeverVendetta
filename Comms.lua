local _, A = ...
local queue, queued, lastRequest, lastHello, lastSnapshot = {}, {}, {}, {}, {}
local elapsed = 0

local function stampNow()
    local stamp = A.call(time)
    return A.plain(stamp, "number") and stamp or nil
end

local function markHeard(key)
    if not A.plain(key, "string") then return end
    local stamp = stampNow()
    if not stamp then return end
    A.store.lastHeard = A.store.lastHeard or {}
    A.store.lastHeard[key] = stamp
end

local function markSent(key)
    if not A.plain(key, "string") then return end
    local stamp = stampNow()
    if not stamp then return end
    A.store.lastSent = A.store.lastSent or {}
    A.store.lastSent[key] = stamp
end

-- A whisper from this friend means sharing is mutual (or was when they sent).
-- No reply yet may mean offline, not mutual, or messaging blocked — never claim "online".
function A.friendStatus(peer)
    if type(peer) ~= "table" or not A.plain(peer.key, "string") then return "Unknown friend." end
    local n = 0
    for _, r in pairs(A.store.reports[peer.key] or {}) do
        if not r.deleted then n = n + 1 end
    end
    local reports = n .. (n == 1 and " active report" or " active reports")
    local heard = A.store.lastHeard and A.store.lastHeard[peer.key]
    if heard then
        local when = A.call(date, "%d %b %H:%M", heard)
        if A.plain(when, "string") then
            return "Sharing works · " .. reports .. " · Heard " .. when
        end
        return "Sharing works · " .. reports
    end
    return "No reply yet · they must add you · both online"
end

function A.syncStatus()
    local pending = A.pendingCount()
    if A.plain(A.lastSendError, "string") and A.lastSendError ~= "" then return A.lastSendError end
    if pending > 0 then
        return pending .. (pending == 1 and " message queued. " or " messages queued. ")
            .. "Both characters need to be online."
    end
    if A.count(A.store.friends) == 0 then
        return "Add a trusted friend to start sharing."
    end
    local newest
    for _, stamp in pairs(A.store.lastSent or {}) do
        if A.plain(stamp, "number") and (not newest or stamp > newest) then newest = stamp end
    end
    if newest then
        local when = A.call(date, "%d %b %H:%M", newest)
        if A.plain(when, "string") then
            return "Queue clear. Last outbound whisper " .. when .. "."
        end
    end
    return "Queue clear. Sync still needs both characters online together."
end

function A.wire(r, opts)
    -- Withdrawn reports still sync identity + revision, but reasons are not resent.
    -- place is world|battleground. Gold promised is optional: omitted when 0 so older
    -- clients still accept the packet (they stop at place).
    -- opts.stripGold: digest/compat form without the trailing gold field.
    local note = r.deleted and "" or r.note
    local place = A.placeOrWorld(r.place)
    local gold = A.normalizeGold and A.normalizeGold(r.gold) or 0
    if r.deleted or (type(opts) == "table" and opts.stripGold) then gold = 0 end
    local parts = { "1", "E", tostring(r.rev), r.deleted and "1" or "0",
        r.mode, r.name, r.realm, note, place }
    if gold > 0 then parts[#parts + 1] = tostring(gold) end
    return table.concat(parts, "|")
end

local function digest(bucket)
    -- Hash the gold-free wire so mixed-version friends still converge on hello/Q.
    -- Gold still rides on E packets; same-rev enrichment applies it when both peers are new.
    local lines = {}
    for _, r in pairs(bucket or {}) do lines[#lines + 1] = A.wire(r, { stripGold = true }) end
    table.sort(lines)
    local hash = 5381.0
    for _, line in ipairs(lines) do
        for i = 1, #line do hash = (hash * 33 + line:byte(i)) % 2147483647 end
        hash = (hash * 33 + 10) % 2147483647
    end
    return string.format("%.0f", hash)
end

local function enqueue(peer, text)
    if not A.store.friends[peer.key] or #text > 255 or #queue >= 4400 then return false end
    local id = peer.key .. "\t" .. text
    if queued[id] then return true end
    queued[id] = true
    queue[#queue + 1] = { peer = peer, text = text, id = id, attempts = 0 }
    return true
end

-- Gold>0 packets are invisible to older clients. Send a place-only twin first so they
-- still store the report; newer clients then enrich gold at the same revision.
local function enqueueReport(peer, r)
    local gold = A.normalizeGold and A.normalizeGold(r.gold) or 0
    if not r.deleted and gold > 0 then
        enqueue(peer, A.wire(r, { stripGold = true }))
    end
    enqueue(peer, A.wire(r))
end

-- Drop queued whispers as soon as trust ends so a late pump cannot send them.
function A.dropPeer(key)
    if not A.plain(key, "string") then return end
    local kept = {}
    for _, item in ipairs(queue) do
        if item.peer.key ~= key then
            kept[#kept + 1] = item
        else
            queued[item.id] = nil
        end
    end
    queue = kept
    lastRequest[key], lastHello[key], lastSnapshot[key] = nil, nil, nil
end

function A.sync()
    if not A.ready then return end
    local hash = digest(A.store.reports[A.me.key])
    for _, peer in pairs(A.store.friends) do enqueue(peer, "1|H|" .. hash) end
end

function A.broadcast(r)
    for _, peer in pairs(A.store.friends) do enqueueReport(peer, r) end
end

-- Never accept an author in a packet: Blizzard's sender is the report owner.
-- Friends share their own reports only. A third party cannot impersonate A.
function A.receive(prefix, text, channel, sender)
    if not A.ready or not A.plain(prefix, "string") or prefix ~= A.PREFIX then return end
    if not A.plain(channel, "string") or channel ~= "WHISPER" then return end
    if not A.plain(text, "string") or #text > 255 then return end
    local who = A.sender(sender)
    local peer = who and A.store.friends[who.key]
    if not peer or who.key == A.me.key then return end
    local now = A.clock()
    local hash = text:match("^1|H|(%d+)$")
    if hash then
        markHeard(who.key)
        if digest(A.store.reports[who.key]) ~= hash and (not now or not lastRequest[who.key] or now - lastRequest[who.key] >= 30) then
            if now then lastRequest[who.key] = now end
            enqueue(peer, "1|Q")
        end
        -- Reply once per minute so a newly logged-in friend also learns our hash.
        if not now or not lastHello[who.key] or now - lastHello[who.key] >= 60 then
            if now then lastHello[who.key] = now end
            enqueue(peer, "1|H|" .. digest(A.store.reports[A.me.key]))
        end
        if A.refresh then A.refresh() end
        return
    end
    if text == "1|Q" then
        markHeard(who.key)
        if now and lastSnapshot[who.key] and now - lastSnapshot[who.key] < 60 then return end
        if now then lastSnapshot[who.key] = now end
        for _, r in pairs(A.store.reports[A.me.key]) do enqueueReport(peer, r) end
        if A.refresh then A.refresh() end
        return
    end
    local rev, deleted, mode, name, realm, note, place, goldText =
        text:match("^1|E|(%d+)|([01])|([^|]+)|([^|]+)|([^|]+)|([^|]*)|([^|]*)|(%d+)$")
    if not rev then
        rev, deleted, mode, name, realm, note, place = text:match("^1|E|(%d+)|([01])|([^|]+)|([^|]+)|([^|]+)|([^|]*)|([^|]*)$")
    end
    if not rev then
        rev, deleted, mode, name, realm, note = text:match("^1|E|(%d+)|([01])|([^|]+)|([^|]+)|([^|]+)|([^|]*)$")
        place = "world"
    end
    if not rev then return end
    -- Re-sanitize every field. A withdrawn packet never carries a reason.
    name, realm, note = A.text(name, 64), A.text(realm, 48), A.text(note or "", 96)
    if not name or not realm or not note or not A.modes[mode] then return end
    if deleted == "1" then note = "" end
    place = A.normalizePlace(place)
    if not place then return end
    local gold = A.normalizeGold and A.normalizeGold(goldText) or 0
    if deleted == "1" then gold = 0 end
    local r = { rev = tonumber(rev), deleted = deleted == "1", mode = mode, name = name, realm = realm, note = note, place = place, gold = gold }
    markHeard(who.key)
    if A.merge(who.key, r) then
        local stamp = stampNow()
        if stamp then
            A.store.lastReceived = A.store.lastReceived or {}
            A.store.lastReceived[who.key] = stamp
        end
    end
end

function A.pump(dt)
    elapsed = elapsed + dt
    if elapsed < 0.3 then return end
    elapsed = 0
    if #queue == 0 or not A.ready then return end
    -- Keep the queue for later when WoW restricts messaging during combat.
    if A.flag(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown) then return end
    if A.flag(C_ChatInfo and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted) then return end
    local item = queue[1]
    if not A.store.friends[item.peer.key] then
        queued[item.id] = nil
        table.remove(queue, 1)
        return
    end
    if not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return end
    -- Forever routes addon whispers to "First Last". A "-Realm" suffix is not the player name.
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, A.PREFIX, item.text, "WHISPER", item.peer.name)
    -- Enum.SendAddonMessageResult.Success is 0. Older wrappers return nil. A missing enum
    -- must not treat that 0 as failure and drop the whisper.
    local success = ok and (result == nil or result == true or result == 0 or
        (Enum and Enum.SendAddonMessageResult and result == Enum.SendAddonMessageResult.Success))
    item.attempts = item.attempts + 1
    if success or item.attempts >= 3 then
        if success then
            A.lastSendError = nil
            markSent(item.peer.key)
        else
            A.lastSendError = "Message deferred; next sync will retry."
        end
        queued[item.id] = nil
        table.remove(queue, 1)
    end
end

function A.pendingCount() return #queue end
