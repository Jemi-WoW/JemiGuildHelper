local _, JGH = ...
local Raids = JGH.Raids
local W = Raids.Wire

-- Players outside the guild get raids they're on by addon whispers, which never show in chat.
local Guests = {}
JGH.RaidGuests = Guests

local ASK_EVERY = 60
local ASK_GAP = 30
local OPEN_GAP = 5
local NUDGE_GAP = 2
local NUDGE_EVERY = 300
local HEARD_FOR = 900
local SERVE_FOR = 150
local RESEND_GAP = 15
local WAIT = 8
local ACK_WAIT = 4
local MAX_TRIES = 8
local STATUSES = { ["in"] = true, late = true, tent = true, bench = true, absent = true, x = true }

local asking, lastAsk, later, outbox, unsure, resent = {}, {}, {}, {}, {}, {}
local links = {}
local subs, heard = {}, {}
local notifyTimer

local function Me()
  return JGH.PlayerName()
end

local function MyGuild()
  return GetGuildInfo("player")
end

-- Who answered for which guild, so their raid data is trusted as coming from that guild.
local function Contacts()
  local c = JGH.CharDB()
  c.raidHosts = c.raidHosts or {}
  return c.raidHosts
end

local function Hello(target, ask)
  W.Queue(W.Join("H", MyGuild() or "", ask and 1 or 0), target, "H")
end

-- Host side ------------------------------------------------------------

-- A guest who asked lately is kept up to date by this client; known holds the raids they already have.
local function Serve(name)
  local low = name:lower()
  local sub = subs[low] or { known = {}, sent = {} }
  subs[low] = sub
  sub.name, sub.at = name, GetTime()
  heard[low] = sub.at
  return sub
end

local function Serving(name)
  local sub = subs[name:lower()]
  return sub and GetTime() - sub.at < SERVE_FOR and sub or nil
end

local function Nudge(name)
  if IsInGuild() and name:lower() ~= Me():lower() then Hello(name, true) end
end

local function CanNudge(ev)
  return JGH.IsOfficer() or (ev.leader or ""):lower() == Me():lower()
end

-- A check-in can arrive while the same roster is still on its way.
local function SendRoster(ev, sub)
  local n, sum = W.Sig(ev)
  local last = sub.sent[ev.id]
  if last and last.n == n and last.sum == sum and GetTime() - last.at < RESEND_GAP then return end
  sub.sent[ev.id] = { n = n, sum = sum, at = GetTime() }
  W.QueueRoster(ev, sub.name)
end

local function SendAll(ev, sub)
  sub.known[ev.id] = true
  W.QueueEvent(ev, sub.name)
  SendRoster(ev, sub)
end

-- Runs fn for guests on the raid who already have it; those who don't get all of it instead. about is whose sign-up changed.
local function Push(ev, fn, about, from)
  for low, sub in pairs(subs) do
    local key, s = Raids.FindSignup(ev, sub.name)
    if GetTime() - sub.at >= SERVE_FOR then
      subs[low] = nil
    elseif key and sub.known[ev.id] then
      fn(sub)
      -- Taken off the raid, so nothing more about it goes to them; leaving by themselves doesn't count.
      if ev.del or (about == key and s.st == "x" and sub.name ~= from) then sub.known[ev.id] = nil end
    elseif key and s.st ~= "x" and not ev.del then
      SendAll(ev, sub)
    end
  end
end

JGH.On("RaidEdited", function(ev)
  Push(ev, function(sub) W.QueueEvent(ev, sub.name) end)
  if not CanNudge(ev) then return end
  for guest, s in pairs(ev.signups or {}) do
    if s.g and (s.st ~= "x" or ev.del) and not Serving(guest) then Nudge(guest) end
  end
end)

-- from is the guest who made the change themselves; they get an answer instead.
JGH.On("RaidSignup", function(ev, name, from)
  local s = ev.signups[name]
  Push(ev, function(sub)
    if sub.name ~= from then W.QueueSignup(ev.id, name, s, sub.name) end
  end, name, from)
  if s.g and CanNudge(ev) and not Serving(name) then Nudge(name) end
end)

-- What other members change reaches guests through whoever is serving them.
JGH.On("RaidNews", function(id, text, kind, name)
  local store = Raids.Store()
  local ev = store and store[id]
  if not ev or (ev.v or 0) == 0 then return end
  if kind == "S" then
    return Push(ev, function(sub) W.Queue(text, sub.name, "S" .. W.SignupKey(id, name)) end, name)
  end
  Push(ev, function(sub)
    if kind == "E" then W.DropEvent(id, sub.name) end
    W.Queue(text, sub.name, nil, id)
  end)
end)

-- Guests not heard from lately get nudged again, in case they were offline when added.
local function NudgeQuiet()
  if not IsInGuild() then return end
  local now, sent = GetTime(), {}
  for _, ev in ipairs(Raids.List()) do
    if not ev.host and CanNudge(ev) then
      for name, s in pairs(ev.signups or {}) do
        local low = name:lower()
        if s.g and s.st ~= "x" and not sent[low] and now - (heard[low] or -math.huge) > HEARD_FOR then
          sent[low] = true
          Nudge(name)
        end
      end
    end
  end
end

-- Only raids that name the asker are sent, so nobody can read the guild's other raids.
local function OnAsk(sender, list)
  local store = Raids.Store()
  if not store or JGH.IsGuildMember(sender) then return end
  local sub = Serve(sender)
  Hello(sender, false)
  local theirs, now = W.ParseDigest(list), JGH.Now()
  for id, ev in pairs(store) do
    local key, s = Raids.FindSignup(ev, sender)
    local t = theirs[id]
    if key and (ev.v or 0) > 0 and (ev.start or 0) + W.KEEP_ARCHIVE > now and (t or (s.st ~= "x" and not ev.del)) then
      local n, sum = W.Sig(ev)
      sub.known[id] = true
      if not t or t.v < ev.v then W.QueueEvent(ev, sender) end
      if not t or t.n ~= n or t.sum ~= sum then SendRoster(ev, sub) end
    end
  end
end

-- What the host makes of a guest's change; the guest's copy follows it.
local function Answer(sender, ev, key, v)
  W.QueueSignup(ev.id, key, ev.signups[key], sender, "R", v)
end

-- A guest may only change their own sign-up, on a raid they're already on, while it's open.
local function OnGuestSignup(sender, f)
  local store = Raids.Store()
  local ev = store and store[f[3] or ""]
  if not ev or (ev.v or 0) == 0 or JGH.IsGuildMember(sender) then return end
  local key, old = Raids.FindSignup(ev, sender)
  local v, st = tonumber(f[5]) or 0, f[6]
  if not key or (f[4] or ""):lower() ~= sender:lower() or not STATUSES[st] then return end
  local sub = Serve(sender)
  if not sub.known[ev.id] then SendAll(ev, sub) end
  if v <= (old.v or 0) then return Answer(sender, ev, key, v) end
  if ev.del or not Raids.IsOpen(ev) or v > JGH.Now() + 600 then
    W.QueueEvent(ev, sender)
    return Answer(sender, ev, key, v)
  end
  local role = Raids.ROLE_NAMES[f[7] or ""] and f[7] or old.role
  if not role or not Raids.CanRole(old.c, role) then role = Raids.RolesFor(old.c):sub(1, 1) end
  local sr
  if st ~= "x" and st ~= "absent" then
    sr = W.DecodeSoft(f[11])
    local room = Raids.SoftLimit(ev)
    for _, r in ipairs(ev.res or {}) do
      if r.k == "S" and r.n == key then room = room - 1 end
    end
    while sr and #sr > math.max(room, 0) do table.remove(sr) end
    if sr and #sr == 0 then sr = nil end
  end
  local s = {
    v = v, st = st, role = role, c = old.c, g = old.g, sr = sr,
    at = old.st ~= "x" and old.at or JGH.Now(),
    note = W.Clean(f[10], W.NOTE_MAX),
  }
  ev.signups[key] = s
  W.QueueSignup(ev.id, key, s)
  Answer(sender, ev, key, v)
  JGH.Fire("RaidSignup", ev, key, sender)
  W.Changed()
end

-- Guest side -----------------------------------------------------------

local function GuestRaids(guild)
  local out = {}
  for _, ev in pairs(Raids.GuestStore()) do
    if ev.host == guild then out[#out + 1] = ev end
  end
  return out
end

-- Whoever answered last goes first, then the raid's leader and creator, then anyone from that guild on it.
local function Candidates(guild, first)
  local list, seen, me = {}, {}, Me():lower()
  local raids = GuestRaids(guild)
  local guests = {}
  for _, ev in ipairs(raids) do
    for name, s in pairs(ev.signups or {}) do
      if s.g then guests[name:lower()] = true end
    end
  end
  local function Add(name)
    if type(name) ~= "string" or name == "" then return end
    local low = name:lower()
    if low == me or seen[low] or guests[low] then return end
    seen[low] = true
    list[#list + 1] = name
  end
  Add(first)
  local known = {}
  for name, c in pairs(Contacts()) do
    if c.g == guild then known[#known + 1] = { name = name, at = c.at or 0 } end
  end
  table.sort(known, function(a, b) return a.at > b.at end)
  for _, c in ipairs(known) do Add(c.name) end
  for _, ev in ipairs(raids) do
    Add(ev.leader)
    Add(ev.by)
  end
  for _, ev in ipairs(raids) do
    for name, s in pairs(ev.signups or {}) do
      if s.st ~= "x" then Add(name) end
    end
  end
  return list
end

local function Stop(guild)
  local a = asking[guild]
  if a and a.timer then a.timer:Cancel() end
  asking[guild] = nil
end

-- Next contact when the last one is offline or never answers.
local function TryNext(guild)
  local a = asking[guild]
  if not a then return end
  if a.timer then a.timer:Cancel() end
  a.i = a.i + 1
  local name = a.list[a.i]
  if not name or a.i > MAX_TRIES then
    asking[guild] = nil
    return
  end
  a.name = name
  local qid = ("%x"):format(math.random(0, 65535))
  local parts = W.Digest(GuestRaids(guild))
  for i, part in ipairs(parts) do W.Queue(W.Join("A", qid, i, #parts, part), name) end
  a.timer = C_Timer.NewTimer(WAIT + #parts, function() TryNext(guild) end)
end

-- first is asked before the usual contacts; a nudge always gets its ask, others only outside the gap.
function Guests.Ask(guild, first, gap, must)
  if not guild or guild == "" then return end
  local wait = (gap or ASK_GAP) - (GetTime() - (lastAsk[guild] or -math.huge))
  if asking[guild] or wait > 0 then
    if must and not later[guild] then
      later[guild] = C_Timer.NewTimer(math.max(wait, 0.5), function()
        later[guild] = nil
        Guests.Ask(guild, first, gap, must)
      end)
    end
    return
  end
  lastAsk[guild] = GetTime()
  asking[guild] = { list = Candidates(guild, first), i = 0 }
  TryNext(guild)
end

-- Whoever is keeping us up to date, while they still are.
local function Link(guild)
  local l = links[guild]
  if l and GetTime() - l.at < SERVE_FOR then return l end
end

local function AskAll(gap)
  local guilds = {}
  for _, ev in pairs(Raids.GuestStore()) do
    if ev.host and Raids.Get(ev.id) == ev and not Raids.IsArchived(ev) then guilds[ev.host] = true end
  end
  for guild in pairs(guilds) do
    local l = Link(guild)
    Guests.Ask(guild, l and l.name, gap)
  end
end

local function SendOwn(id, target)
  local ev, me = Raids.GuestStore()[id], Me()
  local s = ev and ev.signups[me]
  if s then W.QueueSignup(id, me, s, target, "G") end
end

-- Own changes stay here until the hosting guild answers them.
local function Flush(guild, target)
  for id in pairs(outbox[guild] or {}) do SendOwn(id, target) end
end

-- No answer from our contact, so look for another one.
local function Unlink(guild)
  links[guild] = nil
  if outbox[guild] then Guests.Ask(guild, nil, 0) end
end

JGH.On("GuestSignupChanged", function(ev)
  local guild = ev.host
  outbox[guild] = outbox[guild] or {}
  outbox[guild][ev.id] = true
  local l = Link(guild)
  if not l then return Guests.Ask(guild, nil, 0) end
  SendOwn(ev.id, l.name)
  if unsure[guild] then return end
  unsure[guild] = C_Timer.NewTimer(ACK_WAIT, function()
    unsure[guild] = nil
    if outbox[guild] then Unlink(guild) end
  end)
end)

-- There's no guild chat telling a guest about a raid, so chat says so once.
local function Notify()
  notifyTimer = nil
  for _, ev in ipairs(Raids.List()) do
    if ev.host and not ev.told then
      ev.told = true
      JGH.Msg(("<%s> added you to %s, %s. Type /jgh raids to see it."):format(ev.host, Raids.Title(ev), Raids.When(ev.start)))
    end
  end
end

local function OnHello(sender, guild, ask)
  if guild == "" or guild == MyGuild() then return end
  Contacts()[sender] = { g = guild, at = JGH.Now() }
  Stop(guild)
  if ask then return Guests.Ask(guild, sender, NUDGE_GAP, true) end
  links[guild] = { name = sender, at = GetTime() }
  Flush(guild, sender)
end

local function OnHostSignup(sender, guild, f)
  local store, me = Raids.GuestStore(), Me()
  local ev = store[f[3] or ""]
  local mine = ev and ev.host == guild and ev.signups[me]
  local v = tonumber(f[5]) or 0
  if mine and (f[4] or ""):lower() == me:lower() then
    if v < (mine.v or 0) then
      -- Our last change never reached them, so it goes again, once per change.
      local key = ev.id .. ":" .. mine.v
      if not resent[key] then
        resent[key] = true
        SendOwn(ev.id, sender)
      end
      return
    end
    -- An officer's later word: if that's a removal, the raid goes away.
    if v > (mine.v or 0) then ev.left = nil end
  end
  W.MergeSignup(f, store, guild)
end

-- The host's answer to our own change wins, as long as it's about our latest one.
local function OnAnswer(guild, f)
  local ev, me = Raids.GuestStore()[f[3] or ""], Me()
  local mine = ev and ev.host == guild and ev.signups[me]
  local v, answers = tonumber(f[5]) or 0, tonumber(f[13])
  if not mine or (f[4] or ""):lower() ~= me:lower() or answers ~= mine.v or not STATUSES[f[6]] then return end
  local ids = outbox[guild]
  if ids then
    ids[ev.id] = nil
    if not next(ids) then outbox[guild] = nil end
  end
  ev.signups[me] = W.ReadSignup(f)
  if v > answers or f[6] ~= "x" then ev.left = nil end
  W.Changed()
end

local function OnMessage(_, prefix, text, channel, sender)
  if prefix ~= W.GUEST_PREFIX or channel ~= "WHISPER" then return end
  if JGH.IsSecret(text) or JGH.IsSecret(sender) then return end
  sender = JGH.StripRealm(sender)
  if sender == Me() then return end
  local f = { strsplit("|", text) }
  if f[1] ~= W.PROTO then return end
  local kind = f[2]
  if kind == "A" then
    local list = W.Assemble(sender, f[3] or "", tonumber(f[4]), tonumber(f[5]), f[6])
    if list then OnAsk(sender, list) end
    return
  elseif kind == "G" then
    return OnGuestSignup(sender, f)
  elseif kind == "H" then
    return OnHello(sender, f[3] or "", f[4] == "1")
  end
  local contact = Contacts()[sender]
  local guild = contact and contact.g
  if not guild or guild == MyGuild() then return end
  local l = links[guild]
  if l and l.name == sender then l.at = GetTime() end
  local store = Raids.GuestStore()
  if kind == "E" then
    W.MergeEvent(f, store, guild)
  elseif kind == "D" then
    W.MergeDesc(store, f[3], tonumber(f[4]), tonumber(f[5]), tonumber(f[6]), f[7])
  elseif kind == "L" then
    W.MergeReserves(store, f[3], tonumber(f[4]), tonumber(f[5]), tonumber(f[6]), f[7])
  elseif kind == "S" then
    OnHostSignup(sender, guild, f)
  elseif kind == "M" then
    for _, rec in ipairs(W.UnpackRoster(f)) do OnHostSignup(sender, guild, rec) end
  elseif kind == "R" then
    OnAnswer(guild, f)
  else
    return
  end
  -- The header and the sign-ups come separately, so this waits for both.
  if not notifyTimer then notifyTimer = C_Timer.NewTimer(3, Notify) end
end

-- Offline -------------------------------------------------------------

local notFound
local function MissingName(text)
  if type(text) ~= "string" or JGH.IsSecret(text) or not ERR_CHAT_PLAYER_NOT_FOUND_S then return end
  if not notFound then
    local escaped = ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    notFound = "^" .. escaped:gsub("%%%%s", "(.+)", 1) .. "$"
  end
  return text:match(notFound)
end

local function HideMissing(_, _, text)
  local name = MissingName(text)
  return name ~= nil and Raids.WhisperedRecently(name)
end

local function OnSystem(_, text)
  local name = MissingName(text)
  if not name then return end
  name = name:lower()
  subs[name] = nil
  for guild, l in pairs(links) do
    if l.name:lower() == name then Unlink(guild) end
  end
  for guild, a in pairs(asking) do
    if a.name and a.name:lower() == name then TryNext(guild) end
  end
end

local function Prune()
  W.Prune(Raids.GuestStore())
  local now, contacts = JGH.Now(), Contacts()
  for name, c in pairs(contacts) do
    if (c.at or 0) + W.KEEP_ARCHIVE < now then contacts[name] = nil end
  end
end

function Guests.Init()
  JGH.RegisterEvent("CHAT_MSG_ADDON", OnMessage)
  JGH.RegisterEvent("CHAT_MSG_SYSTEM", OnSystem)
  local filter = ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
  if filter then filter("CHAT_MSG_SYSTEM", HideMissing) end
  Prune()
  C_Timer.After(5, function() AskAll() end)
  C_Timer.NewTicker(ASK_EVERY, function() AskAll() end)
  C_Timer.NewTicker(NUDGE_EVERY, NudgeQuiet)
end

JGH.On("GuildReady", function() C_Timer.After(5, NudgeQuiet) end)
-- Opening Raids checks for news, like the guild's own raids do.
JGH.On("RaidsOpened", function() AskAll(OPEN_GAP) end)
