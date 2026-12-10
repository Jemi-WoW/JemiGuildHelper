local _, JGH = ...
local UI = JGH.UI
local Raids = JGH.Raids

-- The boss and item list for loot reserves, shared by the raid editor and the raid view.
local items
local opts = {}

local COMPACT = { 320, 340 }
local WIDE = { 860, 520 }
local NO_LOOT, NOT_YOURS = "No loot known, autofills", "No loot for your class"
local RESERVED_ICON = "Interface\\Icons\\INV_Misc_Note_01"

function UI.ItemLabel(id, size)
  return ("|T%s:%d:%d|t |c%s%s|r"):format(Raids.ItemIcon(id), size, size, Raids.ItemColor(id), Raids.ItemName(id))
end

-- Each boss with the loot that passes the class filter and search, and what to say when that leaves nothing.
local function Groups(filter)
  local groups = {}
  local mine = not JGH.DB().lootShowAll
  local icon = Raids.Info(opts.raid).icon
  for _, boss in ipairs(Raids.Bosses(opts.raid)) do
    local bossHit = filter ~= "" and boss.name:lower():find(filter, 1, true)
    local matched = {}
    for _, it in ipairs(boss.all) do
      if (not mine or Raids.ForMe(it.id)) and (filter == "" or bossHit or Raids.ItemName(it.id):lower():find(filter, 1, true)) then
        matched[#matched + 1] = { item = it, boss = boss.name }
      end
    end
    if #matched > 0 or filter == "" or bossHit then
      groups[#groups + 1] = {
        name = boss.name, display = boss.display, icon = boss.name ~= "Trash" and icon or nil,
        items = matched, note = #boss.all == 0 and NO_LOOT or NOT_YOURS,
      }
    end
  end
  return groups
end

local function Reserved()
  local picked, cards = {}, {}
  for _, entry in ipairs(opts.reserved and opts.reserved() or {}) do
    picked[entry.r.i] = true
    cards[#cards + 1] = { reserved = entry.r, remove = entry.remove }
  end
  return picked, cards
end

-- Bosses fold open on click, or on their own while searching or when there's only one.
local function Rows(filter)
  local rows = {}
  local groups = Groups(filter)
  local single = #groups == 2
  for _, g in ipairs(groups) do
    local state = items.open[g.name]
    if state == nil then state = single and g.name ~= "Trash" end
    local open = filter ~= "" or state
    rows[#rows + 1] = { boss = g.name, count = #g.items, open = open }
    if open then
      for _, d in ipairs(g.items) do rows[#rows + 1] = d end
      if #g.items == 0 then rows[#rows + 1] = { note = g.note } end
    end
  end
  local _, cards = Reserved()
  if #cards > 0 then
    rows[#rows + 1] = { title = "Reserved now, click one to remove it" }
    for _, d in ipairs(cards) do rows[#rows + 1] = d end
  end
  return rows
end

-- One boss at a time; the reserves get their own entry at the bottom of the boss list.
local function Board(filter)
  local groups = Groups(filter)
  local picked, cards = Reserved()
  if #cards > 0 and filter == "" then
    groups[#groups + 1] = { name = "Reserved", icon = RESERVED_ICON, items = cards, sub = "Click one to remove it" }
  end
  local selected, first
  for _, g in ipairs(groups) do
    if g.name == items.selected then selected = g end
    if not first and #g.items > 0 then first = g end
  end
  selected = selected or first or groups[1]
  local name = selected and selected.name
  items.Board:Update(groups, selected, picked, name == items.shown)
  items.selected, items.shown = name, name
  return #groups
end

local function Refresh()
  local filter = strtrim(items.Search:GetText()):lower()
  local count
  if items.expanded then
    count = Board(filter)
  else
    local rows = Rows(filter)
    items.List:SetRows(rows)
    count = #rows
  end
  items.Empty:SetShown(not items.expanded and count == 0)
  if not items.error then items.Status:SetText(opts.status and opts.status() or "") end
end

local function Scroll()
  return items.expanded and items.Board.Loot or items.List.ScrollBox
end

local function Click(row)
  local d = row.data
  items.error = nil
  if d.count then
    items.open[d.boss] = not d.open
  elseif d.item then
    local ok, reason = true, nil
    if opts.canPick then ok, reason = opts.canPick() end
    if not ok then
      items.error = true
      items.Status:SetText("|cffff6060" .. (reason or "") .. "|r")
      return
    end
    local onPick = opts.onPick
    items.resume = { search = items.Search:GetText(), scroll = Scroll():GetScrollPercentage() }
    if not opts.stay then items:Hide() end
    onPick(d.item, d.boss)
  elseif d.remove then
    d.remove()
  end
  if items:IsShown() then Refresh() end
end

local function Enter(row)
  local d = row.data
  local id = (d.item and d.item.id) or (d.reserved and d.reserved.i)
  if not id then return end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  Raids.ShowItemTooltip(GameTooltip, id)
  if d.item and d.item.chance then GameTooltip:AddLine(("Estimated drop chance: ~%d%%"):format(d.item.chance), 0.6, 0.8, 1) end
  if d.item and d.item.learned then GameTooltip:AddLine("Seen dropping in game by your guild.", 0.6, 0.8, 1) end
  if d.reserved then
    local kind = d.reserved.k == "H" and "Hard reserve" or "Soft reserve"
    GameTooltip:AddLine(("%s for %s, from %s"):format(kind, d.reserved.n, d.reserved.b), 0.6, 0.8, 1)
  end
  GameTooltip:Show()
end

local function InitRow(row, data)
  if not row.Text then
    row:SetHighlightTexture("Interface\\FriendsFrame\\UI-FriendsFrame-HighlightBar", "ADD")
    row.Toggle = row:CreateTexture(nil, "ARTWORK")
    row.Toggle:SetSize(14, 14)
    row.Toggle:SetPoint("LEFT", 4, 0)
    row.Text = UI.CreateCell(row, "GameFontHighlightSmall")
    row.Text:SetPoint("LEFT", 22, 0)
    row.Text:SetPoint("RIGHT", -44, 0)
    row.Right = UI.CreateCell(row, "GameFontDisableSmall", "RIGHT")
    row.Right:SetPoint("RIGHT", -6, 0)
    row:SetScript("OnClick", Click)
    row:SetScript("OnEnter", Enter)
    row:SetScript("OnLeave", GameTooltip_Hide)
  end
  row.data = data
  row.itemID = (data.item and data.item.id) or (data.reserved and data.reserved.i) or nil
  row:GetHighlightTexture():SetAlpha((data.title or data.note) and 0 or 1)
  row.Toggle:SetShown(data.count ~= nil)
  if data.count then
    row.Toggle:SetTexture(data.open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
    row.Text:SetText("|cffffd100" .. data.boss .. "|r")
    row.Right:SetText(("|cffaaaaaa%d|r"):format(data.count))
  elseif data.title then
    row.Text:SetText("|cffffd100" .. data.title .. "|r")
    row.Right:SetText("")
  elseif data.note then
    row.Text:SetText("   |cff888888" .. data.note .. "|r")
    row.Right:SetText("")
  elseif data.item then
    row.Text:SetText("   " .. UI.ItemLabel(data.item.id, 16))
    row.Right:SetText(data.item.chance and ("~%d%%"):format(data.item.chance) or "")
  else
    local r = data.reserved
    local info = JGH.RosterInfo(r.n)
    row.Text:SetText(UI.ItemLabel(r.i, 14) .. "  " .. JGH.ColorName(r.n, info and info.classFile))
    row.Right:SetText(data.remove and "|cffff6060remove|r" or "")
  end
end

local function Content()
  return items.expanded and items.Board or items.List
end

local function ExpandArt()
  local size = items.expanded and "Smaller" or "Bigger"
  items.Expand:SetNormalTexture("Interface\\Buttons\\UI-Panel-" .. size .. "Button-Up")
  items.Expand:SetPushedTexture("Interface\\Buttons\\UI-Panel-" .. size .. "Button-Down")
end

-- Grows or shrinks between the list and the board, then fades the new view in.
local function SetExpanded(on, animate)
  items.expanded = on
  ExpandArt()
  items.List:Hide()
  items.Board:Hide()
  items.Empty:Hide()
  local w, h = unpack(on and WIDE or COMPACT)
  if not animate then
    items.Anim:SetScript("OnUpdate", nil)
    items:SetSize(w, h)
    Content():SetAlpha(1)
    Content():Show()
    return
  end
  local fromW, fromH = items:GetSize()
  local grow, fade = 0, 0
  items.Anim:SetScript("OnUpdate", function(self, elapsed)
    if grow < 1 then
      grow = math.min(grow + elapsed / 0.2, 1)
      local ease = 1 - (1 - grow) ^ 3
      items:SetSize(fromW + (w - fromW) * ease, fromH + (h - fromH) * ease)
      if grow == 1 then
        Content():SetAlpha(0)
        Content():Show()
        Refresh()
      end
      return
    end
    fade = math.min(fade + elapsed / 0.15, 1)
    Content():SetAlpha(fade)
    if fade == 1 then self:SetScript("OnUpdate", nil) end
  end)
end

local function Build()
  items = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
  items.open = {}
  items:SetSize(unpack(COMPACT))
  items:SetFrameStrata("FULLSCREEN_DIALOG")
  items:SetClampedToScreen(true)
  items:EnableMouse(true)
  items:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
  })
  items:SetBackdropColor(0.05, 0.05, 0.05, 1)
  items:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
  items.Anim = CreateFrame("Frame", nil, items)

  items.Expand = CreateFrame("Button", nil, items)
  items.Expand:SetSize(26, 26)
  items.Expand:SetPoint("TOPRIGHT", -6, -3)
  items.Expand:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
  items.Expand:SetScript("OnClick", function(self)
    JGH.DB().lootCompact = items.expanded or nil
    SetExpanded(not items.expanded, true)
    if self:IsMouseOver() then self:GetScript("OnEnter")(self) end
  end)
  items.Expand:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(items.expanded and "Compact view" or "Expand view")
    if not items.expanded then
      GameTooltip:AddLine("Bigger cards for each boss's loot, easier to browse and pick.", 1, 1, 1, true)
    end
    GameTooltip:Show()
  end)
  items.Expand:SetScript("OnLeave", GameTooltip_Hide)

  items.Mine = UI.CreateCheck(items, "Only for you")
  items.Mine:SetPoint("RIGHT", items.Expand, "LEFT", -((items.Mine.Text and items.Mine.Text:GetStringWidth() or 60) + 6), 0)
  items.Mine:SetScript("OnClick", function(self)
    JGH.DB().lootShowAll = not self:GetChecked() or nil
    Refresh()
  end)
  items.Mine:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Only for you")
    GameTooltip:AddLine("Shows only your class's armor type, weapons, tokens and class items.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  items.Mine:SetScript("OnLeave", GameTooltip_Hide)

  items.Title = UI.Text(items, "GameFontNormal")
  items.Title:SetPoint("TOPLEFT", 12, -10)
  items.Title:SetPoint("RIGHT", items.Mine, "LEFT", -4, 0)
  items.Title:SetJustifyH("LEFT")
  items.Title:SetWordWrap(false)
  items.Search = CreateFrame("EditBox", nil, items, "SearchBoxTemplate")
  items.Search:SetHeight(20)
  items.Search:SetPoint("TOPLEFT", 16, -28)
  items.Search:SetPoint("TOPRIGHT", -10, -28)
  items.Search:HookScript("OnTextChanged", function()
    items.error = nil
    Refresh()
  end)
  items.Search:SetScript("OnEscapePressed", function() items:Hide() end)

  items.List = UI.CreateTable(items, { { title = "", width = 0 } }, nil, 20, InitRow)
  items.List:SetPoint("TOPLEFT", 8, -54)
  items.List:SetPoint("BOTTOMRIGHT", -8, 26)
  items.List.Header:Hide()
  items.List.ScrollBox:SetPoint("TOPLEFT", items.List, "TOPLEFT", 0, 0)
  items.Board = UI.CreateLootBoard(items, {
    select = function(name)
      items.selected = name
      items.error = nil
      Refresh()
    end,
    click = Click,
    enter = Enter,
  })
  items.Board:SetPoint("TOPLEFT", 8, -54)
  items.Board:SetPoint("BOTTOMRIGHT", -8, 26)
  items.Board:Hide()

  items.Empty = UI.Text(items, "GameFontDisableSmall", "No item by that name.")
  items.Empty:SetPoint("CENTER", 0, -10)
  items.Status = UI.Text(items, "GameFontHighlightSmall")
  items.Status:SetPoint("BOTTOMLEFT", 12, 10)
  items.Status:SetPoint("BOTTOMRIGHT", -12, 10)
  items.Status:SetJustifyH("LEFT")
  -- Closes on a click anywhere else, like a normal dropdown.
  items:SetScript("OnUpdate", function(self)
    local down = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
    if down and not self:IsMouseOver() and not (self.owner and self.owner:IsMouseOver()) then self:Hide() end
  end)
  items:SetScript("OnHide", function(self) self.Search:ClearFocus() end)
  items:Hide()
  UI.RegisterPopup(items)
end

-- o: raid, title, onPick(item, boss), optional reserved() -> { { r, remove } }, canPick() -> ok, reason, status(), stay, above,
-- resume to come back to the search and scroll spot of the last pick.
function UI.ToggleItemPicker(owner, o)
  if not items then Build() end
  if items:IsShown() and items.owner == owner then
    items:Hide()
    return
  end
  opts = o
  Raids.PreloadLoot(o.raid)
  -- Folds and the chosen boss start fresh for each raid.
  if items.raid ~= o.raid then
    items.open = {}
    items.selected, items.shown = nil, nil
    items.raid = o.raid
  end
  items.owner = owner
  items.error = nil
  items.Title:SetText(o.title or "")
  items.Mine:SetChecked(not JGH.DB().lootShowAll)
  -- Opens by growing into the board, unless the player chose the list or is coming back from a pick.
  local wide = not JGH.DB().lootCompact
  if wide and not o.resume then
    items:SetSize(unpack(COMPACT))
    SetExpanded(true, true)
  else
    SetExpanded(wide, false)
  end
  items:ClearAllPoints()
  if o.above then
    items:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 2)
  else
    items:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
  end
  local resume = o.resume and items.resume
  items.Search:SetText(resume and resume.search or "")
  UI.ClosePopups(items)
  items:Show()
  Refresh()
  if resume then Scroll():SetScrollPercentage(resume.scroll, true) end
  items.Search:SetFocus()
end

function UI.RefreshItemPicker()
  if items and items:IsShown() then Refresh() end
end
JGH.On("DropsChanged", UI.RefreshItemPicker)

-- Class checks and card details firm up as item data arrives, so the open list catches up.
local waiting
JGH.RegisterEvent("GET_ITEM_INFO_RECEIVED", function()
  if waiting or not (items and items:IsShown()) then return end
  waiting = true
  C_Timer.After(0.3, function()
    waiting = nil
    UI.RefreshItemPicker()
  end)
end)

-- owner limits it to a picker opened from that button.
function UI.HideItemPicker(owner)
  if items and (not owner or items.owner == owner) then items:Hide() end
end
