local _, JGH = ...

-- Addons can't go online, so copies tell each other their version and an older one hears a newer one is out.
local Version = {}
JGH.Version = Version

local PREFIX = "JGHVersion"
local SEND_THROTTLE = 10
local REMEMBER_FOR = 3 * 24 * 60 * 60

-- Repeats while outdated, since one line at login is easily buried under General and Trade.
local FIRST_REPEAT = 5 * 60
local REPEAT = 20 * 60

local newest, repeating
local lastSent, replies = {}, {}
local groupSize = 0

local function Mine()
  local meta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
  return meta and meta(JGH.ADDON, "Version")
end

local function Parse(text)
  if type(text) ~= "string" or #text > 16 then return end
  local a, b, c = text:match("^(%d+)%.(%d+)%.?(%d*)$")
  if not a then return end
  return { tonumber(a), tonumber(b), tonumber(c) or 0 }
end

local function Newer(a, b)
  for i = 1, 3 do
    if a[i] ~= b[i] then return a[i] > b[i] end
  end
  return false
end

local function Say()
  JGH.Msg(("Version %s is available (you have %s). Update on CurseForge."):format(newest, Mine() or "?"))
end

-- A newer one heard later shows from the next repeat on, so chat isn't spammed.
local function Tell(version)
  if newest and not Newer(Parse(version), Parse(newest)) then return end
  newest = version
  if repeating then return end
  repeating = true
  Say()
  C_Timer.After(FIRST_REPEAT, function()
    Say()
    C_Timer.NewTicker(REPEAT, Say)
  end)
end

local function Send(channel)
  local version = Mine()
  if not Parse(version) then return end
  local now = GetTime()
  if lastSent[channel] and now - lastSent[channel] < SEND_THROTTLE then return end
  lastSent[channel] = now
  pcall(C_ChatInfo.SendAddonMessage, PREFIX, version, channel)
end

local function SendGroup()
  if IsInRaid() then Send("RAID") elseif IsInGroup() then Send("PARTY") end
end

-- A random wait lets one newer copy answer for everyone instead of the whole guild at once.
local function Reply(channel)
  if replies[channel] then return end
  replies[channel] = C_Timer.NewTimer(1 + math.random() * 4, function()
    replies[channel] = nil
    Send(channel)
  end)
end

-- Kept for a few days, so the notice still shows at login when no newer copy is online.
local function Remember(text, theirs)
  local db = JGH.DB()
  local known = db.newestVersion and Parse(db.newestVersion.version)
  if not known or not Newer(known, theirs) then db.newestVersion = { version = text, at = JGH.Now() } end
end

local function OnMessage(_, prefix, text, channel, sender)
  if prefix ~= PREFIX or JGH.IsSecret(text) or JGH.IsSecret(sender) then return end
  local theirs, mine = Parse(text), Parse(Mine())
  if not theirs or not mine then return end
  if Newer(mine, theirs) then
    if channel == "GUILD" or channel == "PARTY" or channel == "RAID" then Reply(channel) end
    return
  end
  -- Someone at least as new already answered.
  if replies[channel] then
    replies[channel]:Cancel()
    replies[channel] = nil
  end
  if Newer(theirs, mine) then
    Remember(text, theirs)
    Tell(text)
  end
end

local function LoginCheck()
  local db, mine = JGH.DB(), Parse(Mine())
  local seen = db.newestVersion
  local known = seen and Parse(seen.version)
  if mine and known and Newer(known, mine) and JGH.Now() - (seen.at or 0) < REMEMBER_FOR then
    Tell(seen.version)
  else
    db.newestVersion = nil
  end
  if IsInGuild() then Send("GUILD") end
  SendGroup()
end

function Version.Init()
  if C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
  JGH.RegisterEvent("CHAT_MSG_ADDON", OnMessage)
  groupSize = GetNumGroupMembers()
  C_Timer.After(8, LoginCheck)
end

-- Someone joining the group may have a different version than the guild.
JGH.RegisterEvent("GROUP_ROSTER_UPDATE", function()
  local size = GetNumGroupMembers()
  if size > groupSize then SendGroup() end
  groupSize = size
end)
