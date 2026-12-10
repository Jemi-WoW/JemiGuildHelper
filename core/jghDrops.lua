local _, JGH = ...
local Raids = JGH.Raids

-- Raid loot nobody has listed yet: learned from boss corpses and rolls, then shared with the guild.
local Drops = {}
JGH.Drops = Drops

local KILL_WINDOW = 120
local CHEST_WINDOW = 600
local ASK_GAP = 30
local ASK_EVERY = 900
local CHUNK = 200
local NAME_MAX = 50

local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local static, npcBoss
local lastKill, engaged = nil, {}
local seenLoot = {}
local replying, sharing = {}, {}
local lastAsk = -math.huge

local function B36(n)
  n = math.floor(n or 0)
  if n <= 0 then return "0" end
  local s = ""
  while n > 0 do
    local r = n % 36
    s = DIGITS:sub(r + 1, r + 1) .. s
    n = math.floor(n / 36)
  end
  return s
end

local function Plain(v)
  if JGH.IsSecret(v) then return nil end
  return v
end

local function Key(s)
  return (tostring(s or ""):lower():gsub("&", "and"):gsub("[^%w]", ""))
end

local function CleanName(s)
  return (tostring(s or ""):gsub("[|;~]", ""):sub(1, NAME_MAX))
end

local function Store()
  local db = JGH.DB()
  db.drops = db.drops or {}
  return db.drops
end

-- Boss NPCs the game showed in boss frames, so later kills map straight to their boss.
local function NpcStore()
  local db = JGH.DB()
  db.dropNpcs = db.dropNpcs or {}
  return db.dropNpcs
end

local function Index()
  if static then return end
  static, npcBoss = {}, {}
  for raidKey, bosses in pairs(Raids.LOOT) do
    static[raidKey] = {}
    for _, boss in ipairs(bosses) do
      for _, it in ipairs(boss.items or {}) do static[raidKey][it[1]] = true end
      for _, npc in ipairs(boss.npcs or {}) do npcBoss[npc] = { raidKey, boss.name } end
    end
  end
end

-- Exact boss name from the raid's list, matched loosely so "Ravus & Darlissa" still finds "Ravus and Darlissa".
local function BossNamed(raidKey, name)
  local want = Key(name)
  if want == "" then return end
  if want == "trash" then return "Trash" end
  for _, boss in ipairs(Raids.LOOT[raidKey] or {}) do
    if Key(boss.name) == want then return boss.name end
  end
  if #want < 5 then return end
  for _, boss in ipairs(Raids.LOOT[raidKey] or {}) do
    local k = Key(boss.name)
    if k:find(want, 1, true) or want:find(k, 1, true) then return boss.name end
  end
end

local function CurrentRaid()
  for _, r in ipairs(Raids.LIST) do
    if Raids.LOOT[r.key] and Raids.InsideRaid(r.key) then return r.key end
  end
end

local function ParseGUID(guid)
  guid = Plain(guid)
  if type(guid) ~= "string" then return end
  local kind, _, _, _, _, npc = strsplit("-", guid)
  return kind, tonumber(npc)
end

-- Epics and up, plus the blue quest items and boss shards; BoE world blues stay out.
local function Worth(link, quality)
  if not quality or quality < 3 then return false end
  if quality >= 4 then return true end
  local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local _, _, _, _, _, classID = instant(link)
  return classID == 12 or classID == 15
end

function Drops.Learned(raidKey, bossName)
  local raid = Store()[raidKey]
  return raid and raid[bossName]
end

-- Learned items for a boss, oldest ID first so the list stays put as more come in.
function Drops.For(raidKey, bossName)
  local out = {}
  for id, name in pairs(Drops.Learned(raidKey, bossName) or {}) do out[#out + 1] = { id, name ~= "" and name or nil } end
  table.sort(out, function(a, b) return a[1] < b[1] end)
  return out
end

-- A listed item stays with its listed boss, so a chest credited to the wrong kill can't copy it elsewhere.
local function Known(raidKey, bossName, id)
  Index()
  if static[raidKey] and static[raidKey][id] then return true end
  local l = Drops.Learned(raidKey, bossName)
  return l and l[id] ~= nil
end

local function Share(raidKey, bossName, entries)
  local parts, len = {}, 0
  local function Flush()
    if #parts == 0 then return end
    local body = table.concat(parts, ";")
    Raids.Wire.Queue(Raids.Wire.Join("F", raidKey, bossName, body), nil, "F|" .. raidKey .. "|" .. bossName .. "|" .. body)
    parts, len = {}, 0
  end
  for _, e in ipairs(entries) do
    local piece = B36(e[1]) .. "~" .. CleanName(e[2])
    if len + #piece + 1 > CHUNK then Flush() end
    parts[#parts + 1] = piece
    len = len + #piece + 1
  end
  Flush()
end

local function Learn(raidKey, bossName, id, name, mine)
  id = tonumber(id)
  if not (raidKey and bossName and id and id > 0) then return end
  if Known(raidKey, bossName, id) then return end
  local store = Store()
  store[raidKey] = store[raidKey] or {}
  store[raidKey][bossName] = store[raidKey][bossName] or {}
  store[raidKey][bossName][id] = CleanName(name)
  if mine then
    local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    JGH.Msg(("New loot for %s: %s"):format(bossName, select(2, info(id)) or CleanName(name)))
    -- The whole raid sees the same drop, so whoever waits longest hears it shared and stays quiet.
    local key = raidKey .. "|" .. bossName .. "|" .. id
    sharing[key] = C_Timer.NewTimer(0.5 + math.random() * 6, function()
      sharing[key] = nil
      Share(raidKey, bossName, { { id, name } })
    end)
  end
  JGH.Fire("DropsChanged", raidKey, bossName, id)
end

local function ItemOf(link)
  link = Plain(link)
  if type(link) ~= "string" then return end
  local id, name = link:match("|Hitem:(%d+)[^|]*|h%[(.-)%]|h")
  return tonumber(id or link:match("item:(%d+)")), name, link
end

local function RecentKill(window)
  if lastKill and GetTime() - lastKill.at <= window then return lastKill end
end

-- Who dropped it: a known boss NPC, one seen in a boss frame, a chest after a kill, or trash.
local function SourceBoss(raidKey, guid)
  local kind, npc = ParseGUID(guid)
  if kind == "GameObject" then
    local kill = RecentKill(CHEST_WINDOW)
    return kill and kill.raid == raidKey and kill.boss or nil
  end
  if kind ~= "Creature" and kind ~= "Vehicle" then return end
  if not npc then return end
  Index()
  local hit = npcBoss[npc]
  if hit and hit[1] == raidKey then return hit[2] end
  local saved = NpcStore()[npc]
  if saved then
    local r, b = strsplit("|", saved)
    if r == raidKey then return b end
  end
  -- Loot off an unknown creature right after a kill is most likely the boss itself.
  local kill = RecentKill(KILL_WINDOW)
  if kill then
    if kill.raid == raidKey then return kill.boss end
    return
  end
  return "Trash"
end

local function OnLootWindow()
  local raidKey = CurrentRaid()
  if not raidKey or not GetNumLootItems then return end
  for slot = 1, GetNumLootItems() or 0 do
    local id, name, link = ItemOf(GetLootSlotLink(slot))
    local quality = Plain((select(5, GetLootSlotInfo(slot))))
    local ok, guid = pcall(GetLootSourceInfo, slot)
    if id and ok and Worth(link, quality) then
      local key = tostring(Plain(guid)) .. ":" .. id
      if not seenLoot[key] then
        seenLoot[key] = true
        local boss = SourceBoss(raidKey, guid)
        if boss then Learn(raidKey, boss, id, name, true) end
      end
    end
  end
end

-- Group loot rolls carry no corpse, so only rolls right after a kill count, and for that boss.
local function OnRoll(_, rollID)
  local raidKey = CurrentRaid()
  local kill = RecentKill(KILL_WINDOW)
  if not raidKey or not kill or kill.raid ~= raidKey then return end
  local id, name, link = ItemOf(GetLootRollItemLink(rollID))
  local quality = Plain((select(4, GetLootRollItemInfo(rollID))))
  if id and Worth(link, quality) then Learn(raidKey, kill.boss, id, name, true) end
end

local function OnEncounterStart(_, _, encounterName)
  local raidKey = CurrentRaid()
  local boss = raidKey and BossNamed(raidKey, Plain(encounterName))
  engaged = { raid = raidKey, boss = boss }
end

local function OnEngageUnit()
  if not (engaged.raid and engaged.boss) then return end
  for i = 1, 5 do
    local _, npc = ParseGUID(UnitGUID("boss" .. i))
    if npc then NpcStore()[npc] = engaged.raid .. "|" .. engaged.boss end
  end
end

local function OnEncounterEnd(_, _, encounterName, _, _, success)
  local raidKey = CurrentRaid()
  local boss = raidKey and BossNamed(raidKey, Plain(encounterName))
  if boss and Plain(success) == 1 then lastKill = { raid = raidKey, boss = boss, at = GetTime() } end
  engaged = {}
end

-- Count and ID sum per raid, enough to tell two lists apart.
local function Sig(raidKey)
  local n, sum = 0, 0
  for _, items in pairs(Store()[raidKey] or {}) do
    for id in pairs(items) do
      n = n + 1
      sum = sum + id
    end
  end
  return n, sum
end

function Drops.Ask()
  if not IsInGuild() or GetTime() - lastAsk < ASK_GAP then return end
  lastAsk = GetTime()
  local parts = {}
  for raidKey in pairs(Raids.LOOT) do
    local n, sum = Sig(raidKey)
    parts[#parts + 1] = raidKey .. ":" .. n .. ":" .. B36(sum)
  end
  Raids.Wire.Queue(Raids.Wire.Join("FD", table.concat(parts, ",")), nil, "FD")
end

local function Dump(raidKey)
  replying[raidKey] = nil
  local n, sum = Sig(raidKey)
  if n == 0 then return end
  Raids.Wire.Queue(Raids.Wire.Join("FS", raidKey, n, B36(sum)), nil, "FS|" .. raidKey)
  for bossName in pairs(Store()[raidKey] or {}) do Share(raidKey, bossName, Drops.For(raidKey, bossName)) end
end

-- One member answers after a short random wait; someone else starting the same list cancels ours.
local function OnDigest(list)
  local askBack = false
  for entry in (list or ""):gmatch("[^,]+") do
    local raidKey, n, sum = strsplit(":", entry)
    n, sum = tonumber(n) or 0, tonumber(sum or "", 36) or 0
    if Raids.LOOT[raidKey] then
      local myN, mySum = Sig(raidKey)
      if myN > 0 and (myN ~= n or mySum ~= sum) and not replying[raidKey] then
        replying[raidKey] = C_Timer.NewTimer(1 + math.random() * 5, function() Dump(raidKey) end)
      end
      if n > myN or (n == myN and sum ~= mySum) then askBack = true end
    end
  end
  if askBack then C_Timer.After(6 + math.random() * 4, Drops.Ask) end
end

local function OnSummary(raidKey, n, sum)
  local timer = replying[raidKey]
  if not timer then return end
  local myN, mySum = Sig(raidKey)
  if myN == tonumber(n) and mySum == tonumber(sum or "", 36) then
    timer:Cancel()
    replying[raidKey] = nil
  end
end

local function OnShared(raidKey, bossName, body)
  if not Raids.LOOT[raidKey] then return end
  bossName = BossNamed(raidKey, bossName)
  if not bossName then return end
  for entry in (body or ""):gmatch("[^;]+") do
    local id, name = strsplit("~", entry)
    id = tonumber(id or "", 36)
    local key = id and raidKey .. "|" .. bossName .. "|" .. id
    if key and sharing[key] then
      sharing[key]:Cancel()
      sharing[key] = nil
    end
    Learn(raidKey, bossName, id, name, false)
  end
end

local function OnMessage(_, prefix, text, channel, sender)
  if prefix ~= Raids.Wire.PREFIX or channel ~= "GUILD" then return end
  if JGH.IsSecret(text) or JGH.IsSecret(sender) then return end
  if JGH.StripRealm(sender) == JGH.PlayerName() then return end
  local f = { strsplit("|", text) }
  if f[1] ~= Raids.Wire.PROTO then return end
  if f[2] == "F" then
    OnShared(f[3], f[4], f[5])
  elseif f[2] == "FS" then
    OnSummary(f[3], f[4], f[5])
  elseif f[2] == "FD" then
    OnDigest(f[3])
  end
end

function Drops.Init()
  JGH.RegisterEvent("CHAT_MSG_ADDON", OnMessage)
  JGH.RegisterEvent("LOOT_OPENED", OnLootWindow)
  JGH.RegisterEvent("LOOT_READY", OnLootWindow)
  JGH.RegisterEvent("LOOT_CLOSED", function() wipe(seenLoot) end)
  JGH.RegisterEvent("START_LOOT_ROLL", OnRoll)
  JGH.RegisterEvent("ENCOUNTER_START", OnEncounterStart)
  JGH.RegisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT", OnEngageUnit)
  JGH.RegisterEvent("ENCOUNTER_END", OnEncounterEnd)
  C_Timer.NewTicker(ASK_EVERY, Drops.Ask)
end

JGH.On("GuildReady", function() C_Timer.After(40, Drops.Ask) end)
