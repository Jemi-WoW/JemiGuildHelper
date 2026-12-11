local _, JGH = ...

-- Options > AddOns > Jemi Guild Helper; pages and settings are added in Options.Init below.
local Options = {}
JGH.Options = Options

local root

-- A page listed under Jemi Guild Helper.
function Options.Page(name)
  return Settings.RegisterVerticalLayoutSubcategory(root, name)
end

-- Every setting is saved as JGH.DB()[key]; onChange runs after a change.
local function Register(page, key, varType, name, default, onChange)
  local function get()
    local v = JGH.DB()[key]
    if v == nil then return default end
    return v
  end
  local function set(v)
    JGH.DB()[key] = v
    if onChange then onChange(v) end
  end
  return Settings.RegisterProxySetting(page, "JEMIGUILDHELPER_" .. key:upper(), varType, name, default, get, set)
end

function Options.Checkbox(page, key, name, default, tooltip, onChange)
  local setting = Register(page, key, Settings.VarType.Boolean, name, default, onChange)
  return setting, Settings.CreateCheckbox(page, setting, tooltip)
end

local ShowPlay

local function PlayRow(row)
  return row.data and row.data.OnEvaluateState == ShowPlay
end

-- Blizzard's row has a wide text button; ours shows a small play arrow instead.
function ShowPlay(row)
  local play = row.JemiPlay
  if not play then
    play = CreateFrame("Button", nil, row)
    play:SetSize(28, 28)
    play:SetPoint("LEFT", row.Checkbox, "RIGHT", 10, 0)
    play:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    play:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
    play:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Disabled")
    play:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    play:SetScript("OnClick", function()
      if PlayRow(row) and row.data.OnButtonClick then row.data.OnButtonClick() end
    end)
    play:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip_SetTitle(GameTooltip, row.data and row.data.buttonText or "")
      GameTooltip:Show()
    end)
    play:SetScript("OnLeave", GameTooltip_Hide)
    row.JemiPlay = play
    -- Rows are reused, so another addon's row gets its own button back.
    hooksecurefunc(row, "Init", function(self)
      local mine = PlayRow(self)
      self.JemiPlay:SetShown(mine)
      self.Button:SetShown(not mine)
    end)
  end
  play:Show()
  play:SetEnabled(row:IsEnabled())
  row.Button:Hide()
end

-- A checkbox with a play arrow beside it; a plain checkbox on clients without that row.
function Options.CheckboxWithPlay(page, key, name, default, tooltip, playText, onPlay, onChange)
  -- Its button is made inside the Options window as it draws, which the Gamepad UI then runs in its own flow.
  if JGH.GamepadUI() or not CreateSettingsCheckboxWithButtonInitializer then return Options.Checkbox(page, key, name, default, tooltip, onChange) end
  local setting = Register(page, key, Settings.VarType.Boolean, name, default, onChange)
  local initializer = CreateSettingsCheckboxWithButtonInitializer(setting, playText, onPlay, ShowPlay, false, tooltip)
  SettingsPanel:GetLayout(page):AddInitializer(initializer)
  return setting, initializer
end

-- fmt turns the value into the text beside the slider, e.g. function(v) return v .. " sec" end.
function Options.Slider(page, key, name, default, min, max, step, tooltip, fmt, onChange)
  local setting = Register(page, key, Settings.VarType.Number, name, default, onChange)
  local opts = Settings.CreateSliderOptions(min, max, step)
  opts:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, fmt or tostring)
  return setting, Settings.CreateSlider(page, setting, opts, tooltip)
end

-- Indents the child under its checkbox and greys it out while that box is off.
function Options.DependsOn(child, parent, isOn)
  if child.SetParentInitializer then child:SetParentInitializer(parent, isOn) end
end

-- choices is a list of { value, label }.
function Options.Dropdown(page, key, name, default, choices, tooltip, onChange)
  local varType = type(default) == "number" and Settings.VarType.Number or Settings.VarType.String
  local setting = Register(page, key, varType, name, default, onChange)
  local function list()
    local c = Settings.CreateControlTextContainer()
    for _, choice in ipairs(choices) do c:Add(choice[1], choice[2]) end
    return c:GetData()
  end
  Settings.CreateDropdown(page, setting, list, tooltip)
  return setting
end

function Options.Header(page, text)
  SettingsPanel:GetLayout(page):AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
end

local function AboutPanel()
  local panel = CreateFrame("Frame")
  local meta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
  local last
  local function Line(text, font, gap)
    local fs = panel:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
    if last then fs:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -(gap or 8)) else fs:SetPoint("TOPLEFT", 16, -16) end
    fs:SetText(text)
    last = fs
  end
  Line(JGH.TITLE, "GameFontNormalLarge")
  Line("Guild crafters, raids and dings, inside the Guild & Communities window.")
  Line("Version: " .. (meta and meta(JGH.ADDON, "Version") or "?"), nil, 18)
  Line("Author: Jamie/Jemi")
  return panel
end

-- Opens on Jemi Guild Helper with its pages unfolded.
function Options.Open()
  if not root then return end
  -- Opening the game's Options from our code under the Gamepad UI blocks its next close.
  if JGH.GamepadUI() then
    JGH.Msg("Settings are in the game's Options, under AddOns, " .. JGH.TITLE .. ".")
    return
  end
  root:SetExpanded(true)
  Settings.OpenToCategory(root:GetID())
end

-- Runs at login, once saved settings are loaded.
function Options.Init()
  if root or not (Settings and Settings.RegisterVerticalLayoutSubcategory) then return end
  root = Settings.RegisterCanvasLayoutCategory(AboutPanel(), JGH.TITLE)
  Settings.RegisterAddOnCategory(root)

  local ding = Options.Page("Ding popup")
  Options.ding = ding
  local _, show = Options.Checkbox(ding, "dings", "Show ding popups", true,
    "Pop up when a guild member levels up or reaches 300 in a profession.")
  local _, from = Options.Slider(ding, "dingMinLevel", "Start from level", JGH.Dings.MIN_LEVEL, 2, 60, 1,
    "Guild members' level-ups below this level don't pop up.")
  Options.DependsOn(from, show, JGH.Dings.Enabled)
  local _, mute = Options.CheckboxWithPlay(ding, "dingMute", "Mute popup sound", false,
    "Popups still show, without playing a sound.", "Preview sound", JGH.UI.PlayToastSound)
  Options.DependsOn(mute, show, JGH.Dings.Enabled)
end
