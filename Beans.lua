local FormatCoins = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString

local CHARACTER_DEFAULTS = {
  dayKey = nil,
  weekKey = nil,
  dailyNet = 0,
  dailyIn = 0,
  dailyOut = 0,
  weeklyNet = 0,
  sessionNet = 0,
  lastMoney = nil,
  options = {
    lockFrame = false,
    showFrame = true,
    display = "session",
    scale = 120,
    opacity = 75,
    showName = true,
    showTooltip = true,
  },
  framePoint = nil,
}

local function GetDayKey()
  return date("%Y-%m-%d")
end

local function GetWeekKey()
  return date("%Y-%U")
end

local function GetCharacterKey()
  -- Forever returns a surname where Classic returns a realm.
  local getName = UnitNameUnmodified or UnitName
  local name, surnameOrRealm = getName("player")
  if not name then
    return "unknown"
  end
  return name .. "-" .. (surnameOrRealm or GetRealmName() or "unknown")
end

local function FormatMoney(amount)
  local copper = math.abs(amount)
  local sign = amount < 0 and "-" or ""
  return sign .. FormatCoins(copper)
end

local function EnsureDefaults()
  if not BeansDB then
    BeansDB = {}
  end

  if not BeansDB.characters then
    BeansDB.characters = {}
  end
end

local function GetCharacterData()
  EnsureDefaults()
  local characterKey = GetCharacterKey()
  if not BeansDB.characters[characterKey] then
    BeansDB.characters[characterKey] = {}
  end

  local data = BeansDB.characters[characterKey]
  for key, value in pairs(CHARACTER_DEFAULTS) do
    if data[key] == nil then
      if type(value) == "table" then
        data[key] = {}
        for innerKey, innerValue in pairs(value) do
          data[key][innerKey] = innerValue
        end
      else
        data[key] = value
      end
    elseif type(value) == "table" then
      for innerKey, innerValue in pairs(value) do
        if data[key][innerKey] == nil then
          data[key][innerKey] = innerValue
        end
      end
    end
  end

  return data
end

local function ResetIfNeeded(data)
  local dayKey = GetDayKey()
  local weekKey = GetWeekKey()

  if data.dayKey ~= dayKey then
    data.dayKey = dayKey
    data.dailyNet = 0
    data.dailyIn = 0
    data.dailyOut = 0
  end

  if data.weekKey ~= weekKey then
    data.weekKey = weekKey
    data.weeklyNet = 0
  end
end

-- Resolve the character at login, before identity restrictions can apply during play.
local data
local settingsPanel, settingsCategory

local function CreateReadout(parent)
  local readout = CreateFrame("Frame", nil, parent)
  readout:SetPoint("CENTER")
  readout.background = readout:CreateTexture(nil, "BACKGROUND")
  readout.background:SetAllPoints()
  readout.background:SetColorTexture(0.04, 0.035, 0.03)
  readout.text = readout:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  readout.text:SetPoint("CENTER")
  return readout
end

local function UpdateReadout(readout)
  local options = data.options
  local display = options.display
  local value
  local label
  if display == "weekly" then
    value = data.weeklyNet
    label = "Week"
  elseif display == "daily" then
    value = data.dailyNet
    label = "Day"
  else
    value = data.sessionNet
    label = "Session"
  end
  local name = options.showName and "|cffffd24aBeans|r   " or ""
  readout.text:SetText(name .. label .. ": " .. FormatMoney(value))
  readout.background:SetAlpha(options.opacity / 100)
  readout:SetScale(options.scale / 100)
  readout:SetSize(math.ceil(readout.text:GetStringWidth()) + 22, 28)
end

local function RefreshTracker()
  -- Scale the contents, keeping the drag anchor in UIParent coordinates.
  local readout = BeansFrame.readout
  UpdateReadout(readout)
  local scale = readout:GetScale()
  BeansFrame:SetSize(readout:GetWidth() * scale, readout:GetHeight() * scale)
  BeansFrame:SetShown(data.options.showFrame)
  if settingsPanel and settingsPanel:IsShown() then
    settingsPanel:OnRefresh()
  end
end

local function SaveFramePosition(frame)
  local point, _, relativePoint, xOfs, yOfs = frame:GetPoint()
  data.framePoint = {
    point = point,
    relativePoint = relativePoint,
    x = xOfs,
    y = yOfs,
  }
end

local function RestoreFramePosition(frame)
  frame:ClearAllPoints()
  if not data.framePoint then
    frame:SetPoint("CENTER", UIParent, "CENTER", -200, 0)
    return
  end

  frame:SetPoint(
    data.framePoint.point,
    UIParent,
    data.framePoint.relativePoint,
    data.framePoint.x,
    data.framePoint.y
  )
end

local function CreateFrameUI()
  local frame = CreateFrame("Button", "BeansFrame", UIParent)
  frame:SetFrameStrata("MEDIUM")
  frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  frame:RegisterForDrag("LeftButton")
  frame.readout = CreateReadout(frame)
  frame.marker = frame.readout:CreateTexture(nil, "ARTWORK")
  frame.marker:SetPoint("BOTTOMLEFT")
  frame.marker:SetPoint("BOTTOMRIGHT")
  frame.marker:SetHeight(3)
  frame.marker:SetColorTexture(1, 0.78, 0.15)
  frame.marker:Hide()

  frame:SetScript("OnDragStart", function(self)
    if data.options.lockFrame then
      return
    end
    self.dragging = true
    self:StartMoving()
    self:SetUserPlaced(false)
  end)

  frame:SetScript("OnDragStop", function(self)
    if not self.dragging then
      return
    end
    self.dragging = nil
    self:StopMovingOrSizing()
    self:SetUserPlaced(false)
    SaveFramePosition(self)
  end)

  frame:SetScript("OnEnter", function(self)
    if not data.options.showTooltip then
      return
    end
    GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 2)
    GameTooltip:AddLine("Beans")
    GameTooltip:AddLine("Daily net: " .. FormatMoney(data.dailyNet), 1, 1, 1)
    GameTooltip:AddLine("Daily in: " .. FormatMoney(data.dailyIn), 1, 1, 1)
    GameTooltip:AddLine("Daily out: " .. FormatMoney(data.dailyOut), 1, 1, 1)
    GameTooltip:AddLine("Weekly net: " .. FormatMoney(data.weeklyNet), 1, 1, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("/beans options for settings", 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)

  frame:SetScript("OnLeave", function(self)
    if GameTooltip:IsOwned(self) then
      GameTooltip:Hide()
    end
  end)

  frame:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      if data.options.display == "session" then
        data.options.display = "daily"
      elseif data.options.display == "daily" then
        data.options.display = "weekly"
      else
        data.options.display = "session"
      end
      RefreshTracker()
    end
  end)

  frame:SetMovable(true)
  frame:SetClampedToScreen(true)

  RestoreFramePosition(frame)
  RefreshTracker()
end

local function PrintMessage(message)
  DEFAULT_CHAT_FRAME:AddMessage("|cff8bc34aBeans:|r " .. message)
end

local function ShowTracker()
  data.options.showFrame = true
  RefreshTracker()
  -- Make repeated /beans show calls visible without moving the tracker.
  local remaining = 3
  BeansFrame.marker:Show()
  BeansFrame:SetScript("OnUpdate", function(self, elapsed)
    remaining = remaining - elapsed
    self.marker:SetAlpha(0.65 + 0.35 * math.cos(remaining * 8))
    if remaining <= 0 then
      self.marker:Hide()
      self:SetScript("OnUpdate", nil)
    end
  end)
end

local function CenterTracker()
  BeansFrame:ClearAllPoints()
  BeansFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  SaveFramePosition(BeansFrame)
  ShowTracker()
  PrintMessage(data.options.lockFrame and "Tracker centered. Use /beans unlock to move it." or "Tracker centered. Drag to move it.")
end

local function CreateSettingsPanel()
  local panel = CreateFrame("Frame")
  panel:Hide()
  panel.name = "Beans"
  local options = data.options
  local controls = {}

  local function Label(text, font, x, y)
    local label = panel:CreateFontString(nil, "ARTWORK", font)
    label:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
    label:SetText(text)
    return label
  end

  Label("Beans", "GameFontNormalHuge", 16, 12)
  Label("Preview changes as you make them. Settings are saved per character.", "GameFontHighlight", 16, 44)
  local canvas = CreateFrame("Frame", nil, panel)
  canvas:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -72)
  canvas:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -16, -72)
  canvas:SetHeight(82)
  local backdrop = canvas:CreateTexture(nil, "BACKGROUND")
  backdrop:SetAllPoints()
  backdrop:SetColorTexture(0.27, 0.32, 0.36)
  local preview = CreateReadout(canvas)

  local function Slider(key, title, y, low, high)
    Label(title, "GameFontHighlight", 20, y + 2)
    local slider = CreateFrame("Slider", nil, panel, "UISliderTemplate")
    slider:SetPoint("TOPLEFT", panel, "TOPLEFT", 174, -y)
    slider:SetSize(286, 18)
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(5)
    slider:SetObeyStepOnDrag(true)
    Label(low .. "%", "GameFontHighlightSmall", 174, y + 23)
    Label(high .. "%", "GameFontHighlightSmall", 435, y + 23)
    local value = Label("", "GameFontNormal", 484, y + 2)
    slider:SetScript("OnValueChanged", function(_, v)
      v = math.floor(v + 0.5)
      if options[key] ~= v then
        options[key] = v
        RefreshTracker()
      end
    end)
    table.insert(controls, function()
      slider:SetValue(options[key])
      value:SetText(options[key] .. "%")
    end)
  end

  local function Choice(key, title, x, y, mode)
    local template = mode and "UIRadioButtonTemplate" or "UICheckButtonTemplate"
    local check = CreateFrame("CheckButton", nil, panel, template)
    local size = mode and 18 or 26
    check:SetSize(size, size)
    check:SetPoint("LEFT", panel, "TOPLEFT", x, -y)
    local text = check:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", check, "RIGHT", 4, 0)
    text:SetText(title)
    check:SetHitRectInsets(0, -text:GetStringWidth() - 4, 0, 0)
    check:SetScript("OnClick", function(self)
      options[key] = mode or self:GetChecked()
      RefreshTracker()
    end)
    table.insert(controls, function()
      check:SetChecked(options[key] == (mode or true))
    end)
  end

  local function Button(title, x, action)
    local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    button:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -480)
    button:SetSize(154, 26)
    button:SetText(title)
    button:SetScript("OnClick", action)
  end

  function panel:OnRefresh()
    for _, sync in ipairs(controls) do
      sync()
    end
    UpdateReadout(preview)
  end

  function panel:OnDefault()
    for key, value in pairs(CHARACTER_DEFAULTS.options) do
      options[key] = value
    end
    RefreshTracker()
  end

  Label("Appearance", "GameFontNormalLarge", 16, 178)
  Slider("scale", "Tracker size", 214, 75, 200)
  Slider("opacity", "Box opacity", 268, 0, 100)

  Label("Tracker", "GameFontNormalLarge", 16, 326)
  Label("Net total", "GameFontHighlight", 20, 361)
  Choice("display", "Session", 174, 368, "session")
  Choice("display", "Daily", 290, 368, "daily")
  Choice("display", "Weekly", 394, 368, "weekly")
  Choice("showFrame", "Show tracker", 16, 405)
  Choice("lockFrame", "Lock position", 286, 405)
  Choice("showName", "Show Beans label", 16, 440)
  Choice("showTooltip", "Show tooltip on hover", 286, 440)

  local hint = Label("", "GameFontHighlight", 18, 527)
  Button("Center tracker", 16, function()
    CenterTracker()
    hint:SetText("Tracker centered. Close Options to see it.")
  end)
  Button("Restore defaults", 182, panel.OnDefault)
  Label("Restoring defaults keeps your totals and position.", "GameFontHighlightSmall", 18, 550)

  panel:SetScript("OnShow", function(self)
    hint:SetText("Drag to move the tracker. Right-click to switch totals.")
    self:OnRefresh()
  end)
  if Settings and Settings.RegisterCanvasLayoutCategory then
    settingsCategory = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(settingsCategory)
  elseif InterfaceOptions_AddCategory then
    panel.default = panel.OnDefault
    panel.refresh = panel.OnRefresh
    InterfaceOptions_AddCategory(panel)
  end
  return panel
end

local function HandleSlashCommand(msg)
  if not data then
    return
  end
  local command = string.lower(msg or "")

  if command == "options" then
    if settingsCategory then
      Settings.OpenToCategory(settingsCategory:GetID())
    elseif InterfaceOptionsFrame_OpenToCategory then
      InterfaceOptionsFrame_OpenToCategory(settingsPanel)
    else
      PrintMessage("Open Options > AddOns > Beans.")
    end
    return
  elseif command == "center" then
    CenterTracker()
    return
  elseif command == "lock" then
    data.options.lockFrame = true
    PrintMessage("Frame locked.")
  elseif command == "unlock" then
    data.options.lockFrame = false
    PrintMessage("Frame unlocked.")
  elseif command == "show" then
    ShowTracker()
    PrintMessage("Look for the flashing gold line. Use /beans center to move the tracker to the center.")
    return
  elseif command == "hide" then
    data.options.showFrame = false
    PrintMessage("Frame hidden.")
  elseif command == "reset day" then
    data.dailyNet = 0
    data.dailyIn = 0
    data.dailyOut = 0
    data.dayKey = GetDayKey()
    PrintMessage("Daily totals reset.")
  elseif command == "reset week" then
    data.weeklyNet = 0
    data.weekKey = GetWeekKey()
    PrintMessage("Weekly totals reset.")
  elseif command == "reset all" then
    data.dailyNet = 0
    data.dailyIn = 0
    data.dailyOut = 0
    data.weeklyNet = 0
    data.dayKey = GetDayKey()
    data.weekKey = GetWeekKey()
    PrintMessage("Daily and weekly totals reset.")
  elseif command == "display session" then
    data.options.display = "session"
    PrintMessage("Frame display set to session net.")
  elseif command == "display daily" then
    data.options.display = "daily"
    PrintMessage("Frame display set to daily net.")
  elseif command == "display weekly" then
    data.options.display = "weekly"
    PrintMessage("Frame display set to weekly net.")
  else
    PrintMessage("Commands:")
    PrintMessage("/beans options - Open tracker settings.")
    PrintMessage("/beans lock - Lock the frame.")
    PrintMessage("/beans unlock - Unlock the frame for dragging.")
    PrintMessage("/beans show - Show and highlight the tracker.")
    PrintMessage("/beans center - Show the tracker at the center of the screen.")
    PrintMessage("/beans hide - Hide the frame.")
    PrintMessage("/beans reset day - Reset daily net.")
    PrintMessage("/beans reset week - Reset weekly net.")
    PrintMessage("/beans reset all - Reset daily and weekly net.")
    PrintMessage("/beans display session - Show session net on the frame.")
    PrintMessage("/beans display daily - Show daily net on the frame.")
    PrintMessage("/beans display weekly - Show weekly net on the frame.")
    PrintMessage("Right-click the total to cycle through session, daily, and weekly totals.")
    return
  end
  RefreshTracker()
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")

frame:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    data = GetCharacterData()
    ResetIfNeeded(data)
    data.sessionNet = 0
    data.lastMoney = GetMoney()
    CreateFrameUI()
    self:RegisterEvent("PLAYER_MONEY")
    settingsPanel = CreateSettingsPanel()
  elseif event == "PLAYER_MONEY" then
    ResetIfNeeded(data)

    local currentMoney = GetMoney()
    local diff = currentMoney - data.lastMoney
    data.lastMoney = currentMoney
    data.dailyNet = data.dailyNet + diff
    data.weeklyNet = data.weeklyNet + diff
    data.sessionNet = data.sessionNet + diff
    if diff > 0 then
      data.dailyIn = data.dailyIn + diff
    elseif diff < 0 then
      data.dailyOut = data.dailyOut + (-diff)
    end
    RefreshTracker()
  end
end)

SLASH_BEANS1 = "/beans"
SlashCmdList.BEANS = HandleSlashCommand
