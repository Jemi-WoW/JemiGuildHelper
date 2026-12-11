local _, JGH = ...
local UI = JGH.UI

local GF = {}
UI.GuildFrame = GF
UI.features = {}

local BLIZZ_TABS = { "ChatTab", "RosterTab", "GuildBenefitsTab", "GuildInfoTab", "GuildPreferredPlaySettingsTab" }
local ROCK = "Interface\\FrameGeneral\\UI-Background-Rock"

local cf, under, page, sideTab, discord
local currentKey
local openAfterCombat

function UI.RegisterFeature(f)
  table.insert(UI.features, f)
end

local function Feature(key)
  for _, f in ipairs(UI.features) do
    if f.key == key then return f end
  end
  return UI.features[1]
end

-- Reopens where the player left off; first time, officers start on Recruitment.
local function DefaultKey()
  return currentKey or JGH.DB().lastFeature or (JGH.IsRecruiter() and "recruitment" or "crafters")
end

local function SavedTab(f)
  local tabs = JGH.DB().lastTabs
  return tabs and tabs[f.key]
end

local function IsGuildClub(clubId)
  return clubId ~= nil and clubId == C_Club.GetGuildClubId()
end

-- Re-check the Blizzard tab that matches the mode left underneath.
local function CheckBlizzardTab()
  local M, mode = COMMUNITIES_FRAME_DISPLAY_MODES, cf:GetDisplayMode()
  local key = (mode == M.CHAT and "ChatTab")
    or ((mode == M.ROSTER or (cf.IsShowingApplicantList and cf:IsShowingApplicantList())) and "RosterTab")
    or (mode == M.GUILD_BENEFITS and "GuildBenefitsTab")
    or (mode == M.GUILD_INFO and "GuildInfoTab")
    or (mode == M.GUILD_PREFERRED_PLAY_SETTINGS and "GuildPreferredPlaySettingsTab")
  if key and cf[key] then cf[key]:SetChecked(true) end
end

local function UncheckBlizzardTabs()
  for _, key in ipairs(BLIZZ_TABS) do
    if cf[key] then cf[key]:SetChecked(false) end
  end
end

local function Swallow() end

-- Under the Gamepad UI the page gets a window of its own, as the game's guild window runs our code inside its gamepad flow.
local function Hosted()
  return JGH.GamepadUI()
end

local function TiledRock(frame, layer, sub)
  local t = frame:CreateTexture(nil, layer, nil, sub)
  t:SetTexture(ROCK, "REPEAT", "REPEAT")
  t:SetHorizTile(true)
  t:SetVertTile(true)
  return t
end

-- Under the portrait: hides Blizzard content while the portrait stays on top.
local function BuildUnder()
  under = CreateFrame("Frame", nil, cf)
  under:SetPoint("TOPLEFT", cf, "TOPLEFT", 2, -21)
  under:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", -2, 2)
  under:SetFrameLevel(math.max(1, (cf.PortraitOverlay and cf.PortraitOverlay:GetFrameLevel() or 300) - 1))
  under:EnableMouse(true)
  under:EnableMouseWheel(true)
  under:SetScript("OnMouseWheel", Swallow)
  TiledRock(under, "BACKGROUND", -6):SetAllPoints()
  local streaks = under:CreateTexture(nil, "BORDER", "_UI-Frame-TopTileStreaks")
  streaks:SetPoint("TOPLEFT")
  streaks:SetPoint("TOPRIGHT")
  under:Hide()
end

local function BuildLock()
  local lock = CreateFrame("Frame", nil, page)
  lock:SetAllPoints(page.Inset)
  lock:SetFrameLevel(page.Inset:GetFrameLevel() + 5)
  lock.Icon = lock:CreateTexture(nil, "ARTWORK")
  lock.Icon:SetAtlas("communities-icon-lock")
  lock.Icon:SetSize(36, 45)
  lock.Icon:SetPoint("CENTER", 0, 40)
  lock.Text = UI.Text(lock, "GameFontNormalLarge")
  lock.Text:SetPoint("TOP", lock.Icon, "BOTTOM", 0, -12)
  lock.Sub = UI.Text(lock, "GameFontHighlight")
  lock.Sub:SetPoint("TOP", lock.Text, "BOTTOM", 0, -8)
  lock:Hide()
  page.Lock = lock
end

local function BuildTopTabs()
  local prev
  for _, f in ipairs(UI.features) do
    local b = UI.CreateIconTab(page, f.icon, f.title)
    if prev then
      b:SetPoint("LEFT", prev, "RIGHT", 1, 0)
    else
      b:SetPoint("BOTTOMLEFT", cf, "TOPLEFT", 64, -60)
    end
    b:SetScript("OnClick", function()
      PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
      GF.SelectFeature(f.key)
    end)
    f.iconTab = b
    prev = b
  end
  page.Title = UI.Text(page, "GameFontNormalLarge")
  page.Title:SetPoint("LEFT", prev, "RIGHT", 12, -2)
end

local function BuildBottomTabs(f)
  local holder = CreateFrame("Frame", nil, cf)
  holder:SetSize(1, 1)
  holder:SetPoint("TOPLEFT", cf, "BOTTOMLEFT", 12, 2)
  holder:SetFrameLevel(math.max(1, (cf.NineSlice or cf):GetFrameLevel() - 10))
  holder.tabPadding, holder.minTabWidth = 20, 70
  holder:Hide()
  for i, label in ipairs(f.tabs) do
    local t = CreateFrame("Button", nil, holder, "PanelTabButtonTemplate")
    t:SetID(i)
    t:SetText(label)
    t:SetScript("OnClick", function(self)
      PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
      GF.SelectSubTab(f, self:GetID())
    end)
    if i == 1 then
      t:SetPoint("TOPLEFT", holder, "TOPLEFT")
    else
      t:SetPoint("TOPLEFT", holder.Tabs[i - 1], "TOPRIGHT", 3, 0)
    end
  end
  PanelTemplates_SetNumTabs(holder, #holder.Tabs)
  f.holder = holder
end

local function BuildPage()
  if page then return true end
  if not Hosted() then BuildUnder() end

  page = CreateFrame("Frame", "JemiGuildHelperPage", cf)
  page:SetPoint("TOPLEFT", cf, "TOPLEFT", 2, -21)
  page:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", -2, 2)
  page:SetFrameLevel((cf.ChatEditBox or cf):GetFrameLevel() + 10)
  page:EnableMouse(true)
  page:Hide()

  -- The chat edit box sits above the portrait level, so this strip covers it.
  local strip = TiledRock(page, "BACKGROUND", -6)
  strip:SetPoint("BOTTOMLEFT")
  strip:SetPoint("BOTTOMRIGHT")
  strip:SetHeight(26)

  page.Inset = CreateFrame("Frame", nil, page, "InsetFrameTemplate")
  page.Inset:SetPoint("TOPLEFT", cf, "TOPLEFT", 4, -60)
  page.Inset:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", -6, 26)
  page.Inset:SetFrameLevel(page:GetFrameLevel() + 1)

  BuildTopTabs()
  BuildLock()
  for _, f in ipairs(UI.features) do
    if f.tabs then BuildBottomTabs(f) end
  end
  return true
end

local function BuildFeature(f)
  if f.frame then return end
  f.frame = CreateFrame("Frame", nil, page)
  f.frame:SetAllPoints(page)
  f.frame:SetFrameLevel(page.Inset:GetFrameLevel() + 2)
  f.build(f.frame, page.Inset)
end

function GF.RefreshTabLabels()
  for _, f in ipairs(UI.features) do
    if f.holder and f.tabLabel then
      for i, t in ipairs(f.holder.Tabs) do
        local label = f.tabLabel(i)
        if label and label ~= t:GetText() then
          t:SetText(label)
          PanelTemplates_TabResize(t, f.holder.tabPadding, nil, f.holder.minTabWidth)
        end
      end
    end
  end
  if sideTab then
    sideTab.Unread:SetShown(JGH.IsRecruiter() and JGH.Inbox.Unread() > 0)
  end
end

function GF.SelectSubTab(f, index)
  f.lastTab = index
  JGH.DB().lastTabs = JGH.DB().lastTabs or {}
  JGH.DB().lastTabs[f.key] = index
  PanelTemplates_SetTab(f.holder, index)
  if f.selectTab then f.selectTab(index) end
end

-- Lock texts may be functions, for wording that changes with guild settings.
local function Resolve(v)
  if type(v) == "function" then return v() end
  return v
end

function GF.SelectFeature(key)
  local f = Feature(key)
  if not f then return end
  currentKey = f.key
  JGH.DB().lastFeature = f.key
  local allowed = not f.access or f.access()
  for _, other in ipairs(UI.features) do
    UI.SetIconTabSelected(other.iconTab, other == f)
    if other ~= f then
      if other.frame then other.frame:Hide() end
      if other.holder then other.holder:Hide() end
    end
  end
  page.Title:SetText(f.title)
  page.Lock.Text:SetText(Resolve(f.lockText) or "")
  page.Lock.Sub:SetText(Resolve(f.lockSub) or "")
  page.Lock:SetShown(not allowed)
  if allowed then
    BuildFeature(f)
    f.frame:Show()
    if f.holder then
      f.holder:Show()
      GF.RefreshTabLabels()
      GF.SelectSubTab(f, f.lastTab or SavedTab(f) or 1)
    end
  else
    if f.frame then f.frame:Hide() end
    if f.holder then f.holder:Hide() end
  end
end

function GF.IsShown()
  return page ~= nil and page:IsShown()
end

-- tabIndex optionally picks a bottom tab.
function GF.ShowPage(key, tabIndex)
  if not cf or not BuildPage() then return end
  key = key or DefaultKey()
  if tabIndex then Feature(key).lastTab = tabIndex end
  if under then under:Show() end
  page:Show()
  local bar = cf.Chat and cf.Chat.ScrollBar
  if bar and bar:GetFrameStrata() == "HIGH" then
    bar:SetFrameStrata("MEDIUM")
    GF.loweredBar = bar
  end
  if sideTab then
    sideTab:SetChecked(true)
    UncheckBlizzardTabs()
  end
  GF.SelectFeature(key)
  JGH.RequestRoster()
end

function GF.HidePage(recheck)
  if not page or not page:IsShown() then return end
  page:Hide()
  if under then under:Hide() end
  if GF.loweredBar then
    GF.loweredBar:SetFrameStrata("HIGH")
    GF.loweredBar = nil
  end
  for _, f in ipairs(UI.features) do
    if f.holder then f.holder:Hide() end
  end
  if sideTab then
    sideTab:SetChecked(false)
    if recheck then CheckBlizzardTab() end
  end
end

local function BuildSideTab()
  sideTab = CreateFrame("CheckButton", "JemiGuildHelperCommunitiesTab", cf, "RightSideTabTemplate")
  sideTab:SetFrameLevel(cf.ChatTab:GetFrameLevel())
  sideTab:SetPoint("BOTTOMLEFT", cf, "BOTTOMRIGHT", 0, 40)
  sideTab.Icon:SetTexture(JGH.ICON_TEXTURE)
  sideTab.Icon:SetTexCoord(0, 1, 0, 1)
  sideTab.tooltip = JGH.TITLE
  sideTab.Unread = sideTab:CreateTexture(nil, "OVERLAY")
  sideTab.Unread:SetAtlas("communities-icon-notification")
  sideTab.Unread:SetSize(16, 16)
  sideTab.Unread:SetPoint("CENTER", sideTab, "TOPRIGHT", -3, -3)
  sideTab.Unread:Hide()
  sideTab:SetScript("OnClick", function(self)
    RightSideTabMixin.OnClick(self)
    GF.ShowPage()
  end)
  sideTab:Hide()
end

-- Without a link only officers see it, to add one. The minimized title bar has no room for it.
local function UpdateDiscord()
  if not discord then return end
  local link = JGH.Discord.Link()
  local edit = not link and JGH.IsOfficer()
  discord:SetText(edit and "Edit Discord Link" or "Join Discord")
  discord:SetWidth(edit and 124 or 100)
  local minimized = cf.GetDisplayMode and cf:GetDisplayMode() == COMMUNITIES_FRAME_DISPLAY_MODES.MINIMIZED
  discord:SetShown((link ~= nil or edit) and not minimized)
end

local function BuildDiscordButton()
  local corner = cf.MaximizeMinimizeFrame or cf.CloseButton
  discord = UI.CreateButton(cf, "Join Discord", 100, 18)
  discord:SetPoint("RIGHT", corner, "LEFT", -4, 0)
  -- The title bar art would otherwise cover it.
  discord:SetFrameLevel(corner:GetFrameLevel())
  discord:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  discord:SetScript("OnClick", function(_, button)
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    local link = JGH.Discord.Link()
    if link and (button ~= "RightButton" or not JGH.IsOfficer()) then
      JGH.ShowCopyBox((GetGuildInfo("player") or "Guild") .. " Discord", "Ctrl+C, then paste it in your browser", link)
    elseif JGH.IsOfficer() then
      UI.OpenGuildControlPage()
    end
  end)
  UI.SetButtonTooltip(discord, function()
    return JGH.Discord.Link() and "Join our Discord" or "No Discord link yet"
  end)
  UpdateDiscord()
end

local function BuildHost()
  local f = CreateFrame("Frame", "JemiGuildHelperFrame", UIParent, "ButtonFrameTemplate")
  f:SetSize(814, 426)
  f:SetPoint("CENTER", 0, 40)
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:SetTitle(JGH.TITLE)
  f:SetPortraitToAsset(JGH.ICON_TEXTURE)
  f:SetScript("OnShow", UpdateDiscord)
  f:SetScript("OnHide", function() GF.HidePage(false) end)
  f:Hide()
  return f
end

local function Setup()
  if cf then return end
  if Hosted() then
    cf = BuildHost()
    BuildDiscordButton()
    GF.RefreshTabLabels()
    return
  end
  cf = CommunitiesFrame
  if not cf then return end
  BuildSideTab()
  BuildDiscordButton()

  hooksecurefunc(cf, "UpdateCommunitiesTabs", function(self)
    local show = self.ChatTab:IsShown() and IsGuildClub(self:GetSelectedClubId())
    sideTab:SetShown(show)
    if not show then
      GF.HidePage(false)
    elseif GF.IsShown() then
      UncheckBlizzardTabs()
    end
  end)
  for _, key in ipairs(BLIZZ_TABS) do
    if cf[key] then cf[key]:HookScript("OnClick", function() GF.HidePage(true) end) end
  end
  cf:RegisterCallback(CommunitiesFrameMixin.Event.DisplayModeChanged, function()
    GF.HidePage(false)
    UpdateDiscord()
  end, GF)
  cf:RegisterCallback(CommunitiesFrameMixin.Event.ClubSelected, function(_, clubId)
    if not IsGuildClub(clubId) then GF.HidePage(true) end
  end, GF)
  -- Guild info may not have arrived when the button was built.
  cf:HookScript("OnShow", UpdateDiscord)
  cf:HookScript("OnHide", function() GF.HidePage(false) end)
  GF.RefreshTabLabels()
end

-- Opens Guild & Communities on our page without calling Communities methods.
function JGH.OpenPage(key, tabIndex)
  -- Outside a guild only guest raids are left, shown in a window of their own.
  if not IsInGuild() and (key == nil or key == "raids") then
    UI.ToggleRaidsWindow(true)
    return
  end
  if not IsInGuild() then
    UIErrorsFrame:AddExternalErrorMessage("You are not in a guild.")
    return
  end
  if Hosted() then
    Setup()
    cf:Show()
    GF.ShowPage(key, tabIndex)
    return
  end
  if InCombatLockdown() then
    openAfterCombat = { key, tabIndex }
    UIErrorsFrame:AddExternalErrorMessage(ERR_NOT_IN_COMBAT)
    return
  end
  if not C_AddOns.IsAddOnLoaded("Blizzard_Communities") then C_AddOns.LoadAddOn("Blizzard_Communities") end
  Setup()
  if not cf then return end
  local guildClubId = C_Club.GetGuildClubId()
  if cf:IsShown() and (cf:GetSelectedClubId() ~= guildClubId or cf.MaximizeMinimizeFrame:IsMinimized()) then
    HideUIPanel(cf)
  end
  if not cf:IsShown() then
    if guildClubId then SetCVar("lastSelectedClubId", guildClubId) end
    SetCVar("miniCommunitiesFrame", "0")
    ToggleGuildFrame()
  end
  if cf:IsShown() and IsGuildClub(cf:GetSelectedClubId()) and sideTab:IsShown() then
    GF.ShowPage(key, tabIndex)
  end
end

function JGH.TogglePage()
  if not IsInGuild() then
    UI.ToggleRaidsWindow()
  elseif GF.IsShown() and cf:IsShown() then
    if Hosted() then cf:Hide() else HideUIPanel(cf) end
  else
    JGH.OpenPage()
  end
end

JGH.RegisterEvent("PLAYER_REGEN_ENABLED", function()
  if openAfterCombat then
    local args = openAfterCombat
    openAfterCombat = nil
    JGH.OpenPage(args[1], args[2])
  end
end)

JGH.On("InboxChanged", GF.RefreshTabLabels)
JGH.On("DiscordChanged", UpdateDiscord)
JGH.On("OfficerChanged", function()
  UpdateDiscord()
  GF.RefreshTabLabels()
  if GF.IsShown() then GF.SelectFeature(currentKey) end
end)
-- The lock names the allowed ranks, so it rewords when they change.
JGH.On("RankAccessChanged", function()
  if GF.IsShown() and page and page.Lock:IsShown() then GF.SelectFeature(currentKey) end
end)

function GF.Init()
  if not Hosted() then EventUtil.ContinueOnAddOnLoaded("Blizzard_Communities", Setup) end
end
