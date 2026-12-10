local _, JGH = ...
local UI = JGH.UI
local Raids = JGH.Raids

-- The expanded reserve picker: bosses down the left, the chosen boss's loot as cards on the right.
local board

local TRASH_ICON = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
local FLAT = { bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 }
local PANEL = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true, tileSize = 16, edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local COLORS = {
  panel = { 0.07, 0.05, 0.03, 0.92 }, panelEdge = { 0.5, 0.4, 0.25, 1 },
  card = { 0.14, 0.1, 0.07, 0.95 }, edge = { 0.32, 0.25, 0.15, 1 },
  hover = { 0.21, 0.15, 0.09, 0.95 }, hoverEdge = { 0.85, 0.68, 0.3, 1 },
  picked = { 0.4, 0.23, 0.07, 0.95 }, pickedEdge = { 1, 0.8, 0.35, 1 },
}

local function Paint(f, bg, edge)
  f:SetBackdropColor(unpack(COLORS[bg]))
  f:SetBackdropBorderColor(unpack(COLORS[edge]))
end

local function Panel(parent)
  local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  p:SetBackdrop(PANEL)
  Paint(p, "panel", "panelEdge")
  return p
end

-- Round face from the boss's creature model, or a round icon where no model is known.
local function Portrait(tex, group)
  if group.display and SetPortraitTextureFromCreatureDisplayID
    and pcall(SetPortraitTextureFromCreatureDisplayID, tex, group.display) then return end
  local icon = group.icon or TRASH_ICON
  if SetPortraitToTexture then SetPortraitToTexture(tex, icon) else tex:SetTexture(icon) end
end

local function Scroller(parent, extent, init)
  local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
  local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
  bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 5, -2)
  bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 5, 2)
  local view = CreateScrollBoxListLinearView()
  view:SetElementExtent(extent)
  view:SetElementInitializer("Button", init)
  ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
  return box
end

local function QualityRGB(id)
  local q = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
  local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 4]
  if c then return c.r, c.g, c.b end
  return 0.64, 0.21, 0.93
end

local function InitBoss(row, d)
  if not row.Card then
    row.Card = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.Card:SetPoint("TOPLEFT", 0, -2)
    row.Card:SetPoint("BOTTOMRIGHT", 0, 2)
    row.Card:SetBackdrop(FLAT)
    row.Face = row.Card:CreateTexture(nil, "ARTWORK")
    row.Face:SetSize(30, 30)
    row.Face:SetPoint("LEFT", 4, 0)
    row.Count = UI.CreateCell(row.Card, "GameFontDisableSmall", "RIGHT")
    row.Count:SetPoint("RIGHT", -8, 0)
    row.Name = UI.CreateCell(row.Card, "GameFontHighlight")
    row.Name:SetPoint("LEFT", row.Face, "RIGHT", 8, 0)
    row.Name:SetPoint("RIGHT", row.Count, "LEFT", -6, 0)
    row:SetScript("OnClick", function(self) board.onSelect(self.group.name) end)
    row:SetScript("OnEnter", function(self)
      if not self.selected then Paint(self.Card, "hover", "hoverEdge") end
    end)
    row:SetScript("OnLeave", function(self)
      if not self.selected then Paint(self.Card, "card", "edge") end
    end)
  end
  row.group, row.selected = d.group, d.selected
  Portrait(row.Face, d.group)
  row.Name:SetFontObject(d.selected and "GameFontNormal" or "GameFontHighlight")
  row.Name:SetText(d.group.name)
  row.Count:SetText(#d.group.items)
  if d.selected then
    Paint(row.Card, "picked", "pickedEdge")
  elseif row:IsMouseOver() then
    Paint(row.Card, "hover", "hoverEdge")
  else
    Paint(row.Card, "card", "edge")
  end
end

local function NewCard(row)
  local c = CreateFrame("Button", nil, row, "BackdropTemplate")
  c:SetBackdrop(FLAT)
  c.Icon = c:CreateTexture(nil, "ARTWORK")
  c.Icon:SetSize(36, 36)
  c.Icon:SetPoint("LEFT", 6, 0)
  c.Frame = c:CreateTexture(nil, "OVERLAY")
  c.Frame:SetTexture("Interface\\Common\\WhiteIconFrame")
  c.Frame:SetAllPoints(c.Icon)
  c.Check = c:CreateTexture(nil, "OVERLAY", nil, 1)
  c.Check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
  c.Check:SetSize(16, 16)
  c.Check:SetPoint("BOTTOMRIGHT", c.Icon, 5, -5)
  c.Chance = UI.CreateCell(c, "GameFontDisableSmall", "RIGHT")
  c.Chance:SetPoint("TOPRIGHT", -8, -8)
  c.Name = UI.CreateCell(c, "GameFontNormal")
  c.Name:SetPoint("TOPLEFT", c.Icon, "TOPRIGHT", 8, -3)
  c.Name:SetPoint("RIGHT", c.Chance, "LEFT", -4, 0)
  c.Kind = UI.CreateCell(c, "GameFontHighlightSmall")
  c.Kind:SetPoint("BOTTOMLEFT", c.Icon, "BOTTOMRIGHT", 8, 3)
  c.Kind:SetPoint("RIGHT", -8, 0)
  c.Kind:SetTextColor(0.8, 0.74, 0.62)
  c:SetScript("OnClick", function(self) board.onClick(self) end)
  c:SetScript("OnEnter", function(self)
    Paint(self, "hover", "hoverEdge")
    board.onEnter(self)
  end)
  c:SetScript("OnLeave", function(self)
    Paint(self, "card", "edge")
    GameTooltip_Hide()
  end)
  return c
end

local function FillCard(c, d)
  c.data = d
  c:SetShown(d ~= nil)
  if not d then return end
  local id = d.item and d.item.id or d.reserved.i
  c.itemID = id
  c.Icon:SetTexture(Raids.ItemIcon(id))
  c.Frame:SetVertexColor(QualityRGB(id))
  c.Name:SetText(("|c%s%s|r"):format(Raids.ItemColor(id), Raids.ItemName(id)))
  if d.reserved then
    local info = JGH.RosterInfo(d.reserved.n)
    c.Kind:SetText(JGH.ColorName(d.reserved.n, info and info.classFile) .. "  |cff9d9d9d" .. (d.reserved.b or "") .. "|r")
    c.Chance:SetText(d.remove and "|cffff6060remove|r" or "")
    c.Check:Hide()
  else
    c.Kind:SetText(Raids.ItemKind(id) or "|cff9d9d9dNot looted yet|r")
    c.Chance:SetText(d.item.chance and ("~%d%%"):format(d.item.chance) or "")
    c.Check:SetShown(board.picked[id] == true)
  end
  if c:IsMouseOver() then Paint(c, "hover", "hoverEdge") else Paint(c, "card", "edge") end
end

local function InitPair(row, d)
  if not row.Cards then
    row.Cards = { NewCard(row), NewCard(row) }
    row.Cards[1]:SetPoint("TOPLEFT", 0, -2)
    row.Cards[1]:SetPoint("BOTTOMRIGHT", row, "BOTTOM", -3, 2)
    row.Cards[2]:SetPoint("TOPLEFT", row, "TOP", 3, -2)
    row.Cards[2]:SetPoint("BOTTOMRIGHT", 0, 2)
  end
  FillCard(row.Cards[1], d[1])
  FillCard(row.Cards[2], d[2])
end

local function Update(self, groups, selected, picked, keepScroll)
  self.picked, self.group = picked, selected
  local rows = {}
  for _, g in ipairs(groups) do rows[#rows + 1] = { group = g, selected = g == selected } end
  self.Bosses:SetDataProvider(CreateDataProvider(rows), ScrollBoxConstants.RetainScrollPosition)
  local cards = {}
  for i = 1, selected and #selected.items or 0, 2 do cards[#cards + 1] = { selected.items[i], selected.items[i + 1] } end
  self.Loot:SetDataProvider(CreateDataProvider(cards), keepScroll and ScrollBoxConstants.RetainScrollPosition or ScrollBoxConstants.DiscardScrollPosition)
  self.Face:SetShown(selected ~= nil)
  if not selected then
    self.Name:SetText("")
    self.Sub:SetText("")
    self.Note:SetText("No item by that name.")
    self.Note:Show()
    return
  end
  Portrait(self.Face, selected)
  local n = #selected.items
  self.Name:SetText(selected.name)
  self.Sub:SetText(selected.sub or (n == 1 and "1 item" or n .. " items"))
  self.Note:SetText(selected.note or "")
  self.Note:SetShown(n == 0)
end

-- handlers: select(bossName), click(card) and enter(card), with card.data shaped like the compact list's rows.
function UI.CreateLootBoard(parent, handlers)
  board = CreateFrame("Frame", nil, parent)
  board.onSelect, board.onClick, board.onEnter = handlers.select, handlers.click, handlers.enter
  board.picked = {}
  board.Update = Update

  local left = Panel(board)
  left:SetPoint("TOPLEFT")
  left:SetPoint("BOTTOMLEFT")
  left:SetWidth(250)
  board.Bosses = Scroller(left, 40, InitBoss)
  board.Bosses:SetPoint("TOPLEFT", 6, -6)
  board.Bosses:SetPoint("BOTTOMRIGHT", -18, 6)

  local right = Panel(board)
  right:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
  right:SetPoint("BOTTOMRIGHT")
  board.Face = right:CreateTexture(nil, "ARTWORK")
  board.Face:SetSize(50, 50)
  board.Face:SetPoint("TOPLEFT", 12, -10)
  board.Name = UI.CreateCell(right, "GameFontNormalLarge")
  board.Name:SetPoint("TOPLEFT", board.Face, "TOPRIGHT", 12, -9)
  board.Name:SetPoint("RIGHT", -12, 0)
  board.Sub = UI.CreateCell(right, "GameFontHighlightSmall")
  board.Sub:SetPoint("TOPLEFT", board.Name, "BOTTOMLEFT", 0, -6)
  board.Sub:SetTextColor(0.8, 0.74, 0.62)
  local line = right:CreateTexture(nil, "ARTWORK")
  line:SetAtlas("Options_HorizontalDivider")
  line:SetHeight(2)
  line:SetPoint("TOPLEFT", 8, -68)
  line:SetPoint("TOPRIGHT", -8, -68)
  board.Loot = Scroller(right, 52, InitPair)
  board.Loot:SetPoint("TOPLEFT", 10, -76)
  board.Loot:SetPoint("BOTTOMRIGHT", -20, 8)
  board.Note = UI.Text(right, "GameFontDisable")
  board.Note:SetPoint("TOP", board.Loot, "TOP", 0, -40)

  -- Creature models can take a moment to load, so the faces get a second try.
  board:SetScript("OnShow", function(self)
    C_Timer.After(1, function()
      if not self:IsShown() then return end
      if self.group then Portrait(self.Face, self.group) end
      self.Bosses:ForEachFrame(function(row)
        if row.group then Portrait(row.Face, row.group) end
      end)
    end)
  end)
  return board
end
