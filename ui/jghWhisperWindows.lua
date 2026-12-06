local _, JGH = ...
local UI = JGH.UI

-- Pink whisper windows only; Battle.net whispers and every other window stay.
local function WhisperWindows()
  local out = {}
  for _, name in ipairs(CHAT_FRAMES or {}) do
    local f = _G[name]
    if f and f.isTemporary and f.inUse and f.chatType == "WHISPER" then out[#out + 1] = f end
  end
  return out
end

local function Refresh()
  local list = GENERAL_CHAT_DOCK and GENERAL_CHAT_DOCK.overflowButton.list
  local b = list and list.jghClose
  if not b then return end
  local n = #WhisperWindows()
  b:SetText(n > 0 and ("Close whispers (%d)"):format(n) or "No whisper windows")
  b:SetEnabled(n > 0)
end

-- Sits above the chat window list the tab bar's arrow opens, and shows with it.
local function Attach()
  local dock = GENERAL_CHAT_DOCK
  local list = dock and dock.overflowButton and dock.overflowButton.list
  if not list or list.jghClose then return end
  local b = UI.CreateButton(list, "", 160, 22)
  list.jghClose = b
  b:SetPoint("BOTTOMLEFT", list, "TOPLEFT", 0, 2)
  b:SetPoint("BOTTOMRIGHT", list, "TOPRIGHT", 0, 2)
  b:SetScript("OnClick", function()
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    for _, f in ipairs(WhisperWindows()) do
      -- Blizzard hides it with HideUIPanel, which ignores addons in combat and left it stuck over the chat.
      FCF_UnDockFrame(f)
      f:Hide()
      -- The same as each tab's Close Whisper Window, so their messages stay in the main chat.
      FCF_PopInWindow(f)
    end
    Refresh()
  end)
  UI.SetButtonTooltip(b, function()
    return "Close whisper windows", "Closes every pink whisper window. Their messages stay in your main chat."
  end)
  list:HookScript("OnShow", Refresh)
  if FCFDockOverflowList_Update then hooksecurefunc("FCFDockOverflowList_Update", Refresh) end
end

Attach()
JGH.RegisterEvent("PLAYER_LOGIN", Attach)
