local _, JGH = ...

-- Under the Gamepad UI the chat box closes after a typed addon command, and that close is then blocked.
if JGH.GamepadUI() then return end

SLASH_JEMIGUILDHELPER1 = "/guildhelper"
SLASH_JEMIGUILDHELPER2 = "/jgh"

local function PrintHelp()
  JGH.Msg("Commands:")
  JGH.Msg("  |cffffd100/jgh|r - open the Guild window page where you left off")
  JGH.Msg("  |cffffd100/jgh craft <item>|r - find who in the guild can craft it")
  JGH.Msg("  |cffffd100/jgh raids|r - open raid sign-ups")
  JGH.Msg("  |cffffd100/jgh roll [item]|r - start a roll for an item (raid leader, assistant or master looter)")
  JGH.Msg("  |cffffd100/jgh dings preview|r - move the level-up popups (|cffffd100reset|r puts them back)")
  JGH.Msg("  |cffffd100/jgh minimap|r - show or hide the minimap icon")
  JGH.Msg("  |cffffd100/jgh map minimap on|r or |cffffd100off|r - guild members on the minimap")
  JGH.Msg("  |cffffd100/jgh invite chat|r or |cffffd100copy|r - how Invite hands you /ginvite")
  JGH.Msg("  |cffffd100/jgh sync on|r or |cffffd100off|r - share contacts with other officers")
  JGH.Msg("  |cffffd100/jgh days <n>|r - hide contacted players for n days (now " .. (JGH.DB().hideDays or 3) .. ")")
  JGH.Msg("  |cffffd100/jgh resetcontacts|r - forget every whisper, invite and decline")
end

SlashCmdList["JEMIGUILDHELPER"] = function(msg)
  local raw = msg or ""
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local cmd, arg = msg:match("^(%S*)%s*(.-)$")

  if cmd == "" then
    JGH.OpenPage()
    return
  end

  if cmd == "craft" or cmd == "crafters" then
    JGH.OpenPage("crafters")
    if arg ~= "" then JGH.UI.CraftersSearch(arg) end
    return
  end

  if cmd == "raids" or cmd == "raid" then
    JGH.OpenPage("raids")
    return
  end

  if cmd == "roll" then
    -- Item links keep their case, so they come from the raw text.
    local link = raw:match("(|c.-|Hitem:.-|h.-|h|r)")
    if link then JGH.Loot.Start(link) else JGH.Msg("Shift-click an item into the command: /jgh roll [item]") end
    return
  end

  if cmd == "itemrolltest" then
    if arg == "enable" or arg == "disable" then JGH.Loot.SetTest(arg == "enable") end
    JGH.Msg(JGH.Loot.test and "Item roll test is on: loot anything inside a planned raid and the roll panel opens, or use /jgh roll [item]. Any reserve in the raid counts for whatever you loot."
      or "Item roll test is off.")
    return
  end

  if cmd == "dings" or cmd == "ding" then
    if arg == "reset" then
      JGH.UI.ResetToastPosition()
      JGH.Msg("Popups are back in their default spot.")
    else
      JGH.UI.PreviewDing()
    end
    return
  end

  if cmd == "help" or cmd == "?" then
    PrintHelp()
    return
  end

  if cmd == "minimap" then
    local shown = JGH.ToggleMinimapButton()
    JGH.Msg("Minimap icon " .. (shown and "shown." or "hidden."))
    return
  end

  -- The world map has its own button; the minimap pins have no other switch.
  if cmd == "map" then
    local value = arg:match("^minimap%s+(%a+)$")
    if value == "on" or value == "off" then JGH.Map.SetMinimap(value == "on") end
    JGH.Msg("Guild members on the minimap: " .. (JGH.Map.MinimapShowing() and "on." or "off."))
    return
  end

  if cmd == "invite" then
    if arg == "chat" or arg == "copy" then
      JGH.DB().inviteMode = arg
      JGH.Msg(arg == "chat" and "Invite opens chat with /ginvite ready." or "Invite opens a copy box with /ginvite.")
    else
      JGH.Msg("Invite mode: " .. (JGH.DB().inviteMode or "copy") .. ". Use /jgh invite chat or /jgh invite copy.")
    end
    return
  end

  if cmd == "sync" then
    if arg == "on" or arg == "off" then
      JGH.DB().sync = arg == "on"
      if arg == "on" then JGH.Sync.Hello() end
    end
    JGH.Msg("Officer sync is " .. (JGH.DB().sync and "on." or "off."))
    return
  end

  if cmd == "days" then
    local n = tonumber(arg)
    if n and n >= 0 and n <= 60 then
      JGH.DB().hideDays = math.floor(n)
      JGH.Fire("ContactsChanged")
    end
    JGH.Msg("Contacted players stay hidden for " .. (JGH.DB().hideDays or 3) .. " days.")
    return
  end

  if cmd == "resetcontacts" then
    JGH.Contacts.ResetAll()
    JGH.Msg("Contact history cleared for this guild.")
    return
  end

  PrintHelp()
end
