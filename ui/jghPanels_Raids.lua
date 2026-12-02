local _, JGH = ...
local UI = JGH.UI

UI.RegisterFeature({
  key = "raids",
  title = "Raids",
  icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
  build = function(frame, inset)
    UI.MountRaids(frame, inset)
    -- The view may have moved to the window for players outside a guild since.
    frame:HookScript("OnShow", function() UI.MountRaids(frame, inset) end)
  end,
})
