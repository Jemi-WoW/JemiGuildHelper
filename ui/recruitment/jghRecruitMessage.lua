local _, JGH = ...
local UI = JGH.UI
local Channels = JGH.Channels

local SAMPLE_NAME = "Firstname Lastname"
local ROW_HEIGHT = 24
local GOLD = { 1, 0.82, 0 }

local view, posted

local function PreviewLine(ch, msg)
  local info = (ch and ChatTypeInfo["CHANNEL" .. ch.id]) or ChatTypeInfo.CHANNEL or { r = 1, g = 0.75, b = 0.75 }
  local name = JGH.PlayerName()
  local _, classFile = UnitClass("player")
  if ChatFrameUtil and ChatFrameUtil.ShouldColorChatByClass and ChatFrameUtil.ShouldColorChatByClass(info) then
    name = JGH.ColorName(name, classFile)
  end
  if C_ChatInfo.ReplaceIconAndGroupExpressions then
    local ok, out = pcall(C_ChatInfo.ReplaceIconAndGroupExpressions, msg)
    if ok and out then msg = out end
  end
  local label = ch and (ch.id .. ". " .. ch.name) or "2. Trade"
  return ("[%s] [%s]: %s"):format(label, name, msg), info.r or 1, info.g or 1, info.b or 1
end

-- Someone from the last scan reads more real than a placeholder.
local function SampleName()
  for name in pairs(JGH.Who and JGH.Who.results or {}) do return name end
  return SAMPLE_NAME
end

local function WhisperLine(tpl)
  local info = ChatTypeInfo.WHISPER_INFORM or { r = 1, g = 0.5, b = 1 }
  local name = SampleName()
  local msg = JGH.CleanChat(JGH.FillTemplate(tpl, name))
  return ("To [%s]: %s"):format(name, msg ~= "" and msg or "..."), info.r or 1, info.g or 0.5, info.b or 1
end

local function CountText(bytes)
  local color = bytes > Channels.MAX_BYTES and "|cffff4040" or "|cffbbbbbb"
  return color .. bytes .. "/" .. Channels.MAX_BYTES .. "|r"
end

local function UpdateChannelRows(nextCh)
  local list = Channels.List()
  view.rows = view.rows or {}
  for i, ch in ipairs(list) do
    local row = view.rows[i]
    if not row then
      row = CreateFrame("Button", nil, view.ChannelBox)
      row:SetHeight(ROW_HEIGHT)
      row:SetPoint("TOPLEFT", view.ChannelHeader, "BOTTOMLEFT", 0, -4 - (i - 1) * ROW_HEIGHT)
      row:SetPoint("TOPRIGHT", view.ChannelHeader, "BOTTOMRIGHT", 0, -4 - (i - 1) * ROW_HEIGHT)
      row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
      row.Tint = row:CreateTexture(nil, "BACKGROUND")
      row.Tint:SetAllPoints()
      row.Tint:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.12)
      row.Edge = row:CreateTexture(nil, "BORDER")
      row.Edge:SetPoint("TOPLEFT")
      row.Edge:SetPoint("BOTTOMLEFT")
      row.Edge:SetWidth(2)
      row.Edge:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.8)
      row.Check = UI.CreateCheck(row, "")
      row.Check:SetPoint("LEFT", 4, 0)
      row.Check:SetScript("OnClick", function(self)
        PlaySound(self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        Channels.SetChecked(self.key, self:GetChecked())
      end)
      -- The whole row ticks the box, not just the box itself.
      row:SetScript("OnClick", function(self)
        if self.Check:IsEnabled() then self.Check:Click() end
      end)
      row.Name = UI.Text(row, "GameFontHighlight")
      row.Name:SetPoint("LEFT", row.Check, "RIGHT", 2, 0)
      row.Name:SetPoint("RIGHT", -64, 0)
      row.Name:SetJustifyH("LEFT")
      row.Name:SetWordWrap(false)
      row.Time = UI.Text(row, "GameFontDisableSmall")
      row.Time:SetPoint("RIGHT", -6, 0)
      view.rows[i] = row
    end
    local isNext = nextCh and nextCh.key == ch.key
    row.Tint:SetShown(isNext)
    row.Edge:SetShown(isNext)
    row.Check.key = ch.key
    row.Check:SetChecked(Channels.IsChecked(ch.key))
    row.Check:SetEnabled(not ch.disabled)
    row.Name:SetText(ch.id .. ". " .. ch.name)
    local shade = ch.disabled and 0.5 or 1
    row.Name:SetTextColor(shade, shade, shade)
    local last = Channels.LastPosted(ch.key)
    if isNext then
      row.Time:SetText("|cff40ff40Next|r")
    else
      row.Time:SetText(last and JGH.TimeAgo(last) or "")
    end
    row:Show()
  end
  for i = #list + 1, #view.rows do view.rows[i]:Hide() end
  view.NoChannels:SetShown(#list == 0)
  -- A long channel list needs the room the hint takes.
  view.How:SetShown(#list <= 8)
  local ticked = #Channels.Targets()
  view.ChannelHeader.Right:SetText(ticked > 0 and (ticked .. " ticked") or "")
end

local function Update()
  if not view or not view:IsShown() then return end
  local g = JGH.GDB()
  view.Loading:SetShown(not g)
  view.Body:SetShown(g ~= nil)
  if not g then return end

  if not view.MessageEdit:HasFocus() and view.MessageEdit:GetText() ~= g.message then
    view.MessageEdit:SetText(g.message or "")
  end
  if not view.TemplateEdit:HasFocus() and view.TemplateEdit:GetText() ~= g.template then
    view.TemplateEdit:SetText(g.template or "")
  end

  local msg = Channels.Message()
  view.MessageHeader.Right:SetText(CountText(#msg))
  local tpl = JGH.CleanChat(JGH.FillTemplate(g.template, SAMPLE_NAME))
  view.TemplateHeader.Right:SetText(CountText(#tpl))

  local nextCh, index, total = Channels.Next()
  local blocker = Channels.Blocker()
  -- Why Post is greyed out shows where the last post's confirmation goes.
  if blocker then
    view.Status:SetText("|cffff8c26" .. blocker .. "|r")
  else
    view.Status:SetText(posted or "")
  end
  view.PostButton.blocker = blocker
  if nextCh then
    view.PostButton:SetText(("Post to %d. %s (%d/%d)"):format(nextCh.id, nextCh.key, index, total))
  else
    view.PostButton:SetText("Post")
  end
  view.PostButton:SetEnabled(blocker == nil)

  UpdateChannelRows(nextCh)
end

-- A multi-line box, so long text stays readable.
local function TextBox(parent, height, onChange)
  local box = UI.CreateBox(parent)
  box:SetHeight(height)
  local edit = CreateFrame("EditBox", nil, box)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetFontObject("GameFontHighlight")
  edit:SetPoint("TOPLEFT", 10, -9)
  edit:SetPoint("BOTTOMRIGHT", -10, 9)
  edit:SetScript("OnEscapePressed", edit.ClearFocus)
  -- Chat is single-line, so Enter finishes instead of adding a line.
  edit:SetScript("OnEnterPressed", edit.ClearFocus)
  edit:SetScript("OnTextChanged", function(self, user)
    if user then onChange(self:GetText()) end
  end)
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", function() edit:SetFocus() end)
  return box, edit
end

-- Hovering shows the text the way chat will, so the boxes stay plain.
local function PreviewButton(header, getLine)
  local btn = CreateFrame("Button", nil, header)
  btn:SetNormalFontObject("GameFontNormalSmall")
  btn:SetHighlightFontObject("GameFontHighlightSmall")
  btn:SetText("Preview")
  btn:SetSize(btn:GetFontString():GetStringWidth() + 20, 16)
  local eye = btn:CreateTexture(nil, "ARTWORK")
  eye:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_02")
  eye:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  eye:SetSize(14, 14)
  eye:SetPoint("LEFT")
  btn:GetFontString():ClearAllPoints()
  btn:GetFontString():SetPoint("LEFT", eye, "RIGHT", 4, 0)
  btn:SetPoint("RIGHT", header.Right, "LEFT", -12, 0)
  btn:SetScript("OnEnter", function(self)
    local line, r, g, b = getLine()
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip_SetTitle(GameTooltip, "How it looks in chat")
    GameTooltip:AddLine(line, r, g, b, true)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", GameTooltip_Hide)
  return btn
end

local function Post()
  local ok, result = Channels.PostNext()
  if ok then
    posted = ("Posted to %d. %s"):format(result.id, result.name)
    Update()
  else
    UIErrorsFrame:AddExternalErrorMessage(result)
  end
end

function JGH.BindingPost()
  if JGH.IsRecruiter() then Post() end
end

local function Header(parent, text, icon)
  local bar = UI.CreateIconHeader(parent, text, icon)
  bar.Right = UI.Text(bar, "GameFontHighlightSmall")
  bar.Right:SetPoint("RIGHT", -8, 0)
  return bar
end

function UI.BuildRecruitMessage(parent, inset)
  view = CreateFrame("Frame", nil, parent)
  view:SetAllPoints(parent)
  local body = CreateFrame("Frame", nil, view)
  body:SetAllPoints()
  view.Body = body

  local card = UI.CreateBox(body)
  card:SetBackdropColor(0, 0, 0, 0.7)
  card:SetPoint("TOPLEFT", inset, "TOPLEFT", 14, -10)
  card:SetPoint("BOTTOMLEFT", inset, "BOTTOMLEFT", 14, 12)
  card:SetWidth(520)

  view.MessageHeader = Header(card, "Channel message", "Interface\\Icons\\Ability_Warrior_BattleShout")
  view.MessageHeader:SetPoint("TOPLEFT", 5, -5)
  view.MessageHeader:SetPoint("TOPRIGHT", -5, -5)
  local msgBox, edit = TextBox(card, 104, function(text)
    local g = JGH.GDB()
    if g then
      g.message = text
      Channels.ResetRound()
    end
  end)
  msgBox:SetPoint("TOPLEFT", view.MessageHeader, "BOTTOMLEFT", 0, -4)
  msgBox:SetPoint("TOPRIGHT", view.MessageHeader, "BOTTOMRIGHT", 0, -4)
  view.MessageEdit = edit
  PreviewButton(view.MessageHeader, function()
    local msg = Channels.Message()
    return PreviewLine(Channels.Next() or Channels.List()[1], msg ~= "" and msg or "...")
  end)

  local divider = card:CreateTexture(nil, "ARTWORK")
  divider:SetHeight(1)
  divider:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.25)
  divider:SetPoint("TOPLEFT", msgBox, "BOTTOMLEFT", 0, -10)
  divider:SetPoint("TOPRIGHT", msgBox, "BOTTOMRIGHT", 0, -10)

  view.TemplateHeader = Header(card, "Whisper", "Interface\\Icons\\INV_Letter_15")
  view.TemplateHeader:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -10)
  view.TemplateHeader:SetPoint("TOPRIGHT", divider, "BOTTOMRIGHT", 0, -10)
  local hint = UI.Text(card, "GameFontDisableSmall",
    "Sent by Whisper on Fast Invite. |cffffd100{name}|r and |cffffd100{guild}|r fill in on their own.")
  hint:SetPoint("TOPLEFT", view.TemplateHeader, "BOTTOMLEFT", 4, -4)
  hint:SetPoint("TOPRIGHT", view.TemplateHeader, "BOTTOMRIGHT", -4, -4)
  hint:SetJustifyH("LEFT")
  hint:SetWordWrap(false)
  local tplBox, tpl = TextBox(card, 1, function(text)
    local g = JGH.GDB()
    if g then
      g.template = text
      Update()
    end
  end)
  tplBox:SetPoint("TOPLEFT", view.TemplateHeader, "BOTTOMLEFT", 0, -20)
  tplBox:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -5, 6)
  tpl:SetMaxBytes(512)
  view.TemplateEdit = tpl
  PreviewButton(view.TemplateHeader, function()
    local g = JGH.GDB()
    return WhisperLine(g and g.template or "")
  end)

  view.ChannelBox = UI.CreateBox(body)
  view.ChannelBox:SetBackdropColor(0, 0, 0, 0.7)
  view.ChannelBox:SetPoint("TOPLEFT", card, "TOPRIGHT", 14, 0)
  view.ChannelBox:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -14, 12)
  view.ChannelHeader = Header(view.ChannelBox, "Channels", "Interface\\Icons\\INV_Misc_Horn_01")
  view.ChannelHeader:SetPoint("TOPLEFT", 5, -5)
  view.ChannelHeader:SetPoint("TOPRIGHT", -5, -5)
  view.NoChannels = UI.Text(view.ChannelBox, "GameFontDisable", "Join a channel to post here.")
  view.NoChannels:SetPoint("CENTER")
  view.How = UI.Text(view.ChannelBox, "GameFontDisableSmall",
    "Tick where to post. Each click on Post sends it to the next ticked channel.")
  view.How:SetPoint("BOTTOMLEFT", 10, 10)
  view.How:SetPoint("BOTTOMRIGHT", -10, 10)
  view.How:SetJustifyH("LEFT")

  view.PostButton = UI.CreateButton(body, "Post", 240, 20)
  view.PostButton:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -3, 3)
  view.PostButton:SetScript("OnClick", Post)
  UI.SetButtonTooltip(view.PostButton, function(self)
    if self.blocker then return self.blocker end
    return "Post to the next channel", "Blizzard allows one channel post per click."
  end)

  view.Status = UI.Text(body, "GameFontHighlightSmall")
  view.Status:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 8, 7)

  view.Loading = UI.Text(view, "GameFontDisable", "Loading guild data...")
  view.Loading:SetPoint("CENTER", inset)

  view:SetScript("OnShow", Update)
  view.elapsed = 0
  view:SetScript("OnUpdate", function(self, dt)
    self.elapsed = self.elapsed + dt
    if self.elapsed > 10 then
      self.elapsed = 0
      Update()
    end
  end)
  JGH.On("ChannelsChanged", Update)
  JGH.On("GuildReady", Update)
  view:Hide()
  return view
end
