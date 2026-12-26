setfenv(1, QuestieMoPEnv.MoPDefine)
local B = MoPTemplates
local nop = function() end
BackdropTemplateMixin = {}
MoPNativeFix = {}
local FIX = MoPNativeFix

-------------------------------------------------------------------- ventanas
local BORDERS = {"Bg", "TitleBg", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "TopRightCorner", "TopLeftCorner", "TopBorder"}
FIX.ButtonFrameTemplate = function(f)
  local n = f:GetName()
  for _, k in ipairs(BORDERS) do if not f[k] then f[k] = _G[n .. k] end end
  f.TopLeftCorner = f.TopLeftCorner or f.topLeftCorner
  f.TopBorder = f.TopBorder or f.topBorderBar
  f.LeftBorder = f.LeftBorder or f.leftBorderBar
  f.TopTileStreaks = f.TopTileStreaks or _G[n .. "TopTileStreaks"]
  function f:SetTitle(t) self.TitleText:SetText(t) end
  if f.CloseButton then f.CloseButton:SetScript("OnClick", function() f:Hide() end) end
end
B.ButtonFrameTemplateNoPortrait = {kind = "Frame", native = "ButtonFrameTemplate", build = function(f) ButtonFrameTemplate_HidePortrait(f) end}

-------------------------------------------------------------------- botones
FIX.UIPanelButtonTemplate = function(f)
  local n = f:GetName()
  for _, k in ipairs({"Left", "Middle", "Right", "Text"}) do f[k] = f[k] or _G[n .. k] end
end
function DynamicResizeButton_Resize(self)
  local w = self:GetTextWidth() + (self.padding or 40)
  self:SetWidth(math.max(w, 40))
end
B.UIPanelDynamicResizeButtonTemplate = {kind = "Button", native = "UIPanelButtonTemplate", build = function(f)
  f:SetHeight(22)
  local own = f.SetText
  function f:SetText(t) own(self, t); DynamicResizeButton_Resize(self) end
  f.SetTextToFit = f.SetText
end}
B.InsecureActionButtonTemplate = {kind = "Button", native = "SecureActionButtonTemplate", build = nop}

-- las pestanas dan por hecho que el texto ya mide algo
FIX.InputBoxTemplate = function(f)
  local n = f:GetName()
  f.Left, f.Middle, f.Right = _G[n .. "Left"], _G[n .. "Middle"], _G[n .. "Right"]
end
B.SearchBoxTemplate = {kind = "EditBox", native = "InputBoxTemplate", build = function(f)
  f:SetAutoFocus(false)
  f:SetFontObject(ChatFontSmall or GameFontHighlightSmall)
  f:SetTextInsets(16, 20, 0, 0)
  f.searchIcon = f:CreateTexture(nil, "OVERLAY")
  f.searchIcon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
  f.searchIcon:SetSize(14, 14)
  f.searchIcon:SetPoint("LEFT", 0, -2)
  f.searchIcon:SetVertexColor(0.6, 0.6, 0.6)
  f.Instructions = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  f.Instructions:SetPoint("LEFT", 16, 0)
  f.Instructions:SetPoint("RIGHT", -20, 0)
  f.Instructions:SetJustifyH("LEFT")
  f.Instructions:SetText(SEARCH)
  local c = CreateFrame("Button", nil, f)
  f.clearButton = c
  c:SetSize(17, 17)
  c:SetPoint("RIGHT", -3, 0)
  c.texture = c:CreateTexture(nil, "ARTWORK")
  c.texture:SetTexture("Interface\\FriendsFrame\\ClearBroadcastIcon")
  c.texture:SetAllPoints()
  c.texture:SetAlpha(0.5)
  c:SetScript("OnEnter", function() c.texture:SetAlpha(1) end)
  c:SetScript("OnLeave", function() c.texture:SetAlpha(0.5) end)
  c:SetScript("OnClick", function() f:SetText(""); f:ClearFocus() end)
  c:Hide()
  local function State()
    local has = f:GetText() ~= ""
    f.Instructions:SetShown(not has)
    c:SetShown(has or f:HasFocus())
    if has or f:HasFocus() then f.searchIcon:SetVertexColor(1, 1, 1) else f.searchIcon:SetVertexColor(0.6, 0.6, 0.6) end
  end
  f:SetScript("OnTextChanged", State)
  f:SetScript("OnEditFocusGained", function() f:HighlightText(); State() end)
  f:SetScript("OnEditFocusLost", function() f:HighlightText(0, 0); State() end)
  f:SetScript("OnEscapePressed", function() f:ClearFocus() end)
  f:SetScript("OnEnterPressed", function() f:ClearFocus() end)
end}

local function Check(f)
  f:SetSize(26, 26)
  f:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
  f:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
  f:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
  f:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
  f:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
  f:SetNormalFontObject(GameFontHighlight)
  -- el texto por defecto queda centrado en el boton: se deja a la vista del que lo coloque
  f:SetText(" ")
  local fs = f:GetFontString()
  if fs then fs:ClearAllPoints() end
  f.HoverBackground = f:CreateTexture(nil, "BACKGROUND")
  f.HoverBackground:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  f.HoverBackground:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
  f.HoverBackground:SetColorTexture(1, 1, 1, 0.08)
  f.HoverBackground:Hide()
  function f:OnEnter() self:LockHighlight() self.HoverBackground:Show() end
  function f:OnLeave() self:UnlockHighlight() self.HoverBackground:Hide() end
  -- aqui GetChecked da 1 o nil; las opciones se guardan como verdadero o falso
  local get = getmetatable(f).__index.GetChecked
  function f:GetChecked() return get(self) and true or false end
end
B.SettingsCheckboxTemplate = {kind = "CheckButton", build = Check}
B.SettingsCheckBoxTemplate = B.SettingsCheckboxTemplate
FIX.UICheckButtonTemplate = function(f)
  f.Text = f.Text or f.text or _G[f:GetName() .. "Text"]
  f.text = f.text or f.Text
end
B.ColorSwatchTemplate = {kind = "Button", build = function(f)
  f.currentColor = CreateColor(1, 1, 1)
  f:SetSize(22, 22)
  f.Border = f:CreateTexture(nil, "BACKGROUND")
  f.Border:SetSize(20, 20)
  f.Border:SetPoint("CENTER")
  f.Border:SetColorTexture(1, 1, 1)
  f.Color = f:CreateTexture(nil, "ARTWORK")
  f.Color:SetSize(16, 16)
  f.Color:SetPoint("CENTER")
  f.Color:SetColorTexture(1, 1, 1)
  function f:SetColorRGB(r, g, b) self.Color:SetColorTexture(r, g, b) end
  function f:SetColor(c) self.Color:SetColorTexture(c:GetRGB()) end
end}

-------------------------------------------------------------------- deslizadores
local function SliderArt(s)
  s:SetOrientation("HORIZONTAL")
  s:SetBackdrop({bgFile = "Interface\\Buttons\\UI-SliderBar-Background", edgeFile = "Interface\\Buttons\\UI-SliderBar-Border", tile = true, tileSize = 8, edgeSize = 8, insets = {left = 3, right = 3, top = 6, bottom = 6}})
  s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  s:SetHeight(17)
end
B.UISliderTemplate = {kind = "Slider", build = SliderArt}
MinimalSliderWithSteppersMixin = {Event = {OnValueChanged = "OnValueChanged", OnInteractStart = "OnInteractStart", OnInteractEnd = "OnInteractEnd"}, Label = {Left = 1, Right = 2, Top = 3, Min = 4, Max = 5}}
function CreateMinimalSliderFormatter(_, f) return f or function(v) return v end end
B.MinimalSliderWithSteppersTemplate = {kind = "Frame", build = function(f)
  Mixin(f, CallbackRegistryMixin)
  f:OnLoad()
  local s = CreateFrame("Slider", nil, f, "UISliderTemplate")
  f.Slider = s
  s:SetPoint("LEFT", 18, 0)
  s:SetPoint("RIGHT", -18, 0)
  s:SetMinMaxValues(0, 1)
  f.RightText = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  f.RightText:SetPoint("LEFT", f, "RIGHT", 4, 0)
  local function Step(name, dir, point)
    local b = CreateFrame("Button", nil, f)
    f[name] = b
    b:SetSize(16, 16)
    b:SetPoint(point)
    b:SetNormalTexture("Interface\\MoneyFrame\\Arrow-" .. (dir < 0 and "Left" or "Right") .. "-Up")
    b:SetPushedTexture("Interface\\MoneyFrame\\Arrow-" .. (dir < 0 and "Left" or "Right") .. "-Down")
    b:SetDisabledTexture("Interface\\MoneyFrame\\Arrow-" .. (dir < 0 and "Left" or "Right") .. "-Disabled")
    b:SetScript("OnClick", function() f:SetValue(s:GetValue() + dir * (f.step or 1)) end)
  end
  Step("Back", -1, "LEFT")
  Step("Forward", 1, "RIGHT")
  local function Show(v)
    local r = f.formatters and f.formatters[MinimalSliderWithSteppersMixin.Label.Right]
    if r then f.RightText:SetText(r(v)) end
  end
  s:SetScript("OnValueChanged", function(_, v)
    v = f.low and f.low + math.floor((v - f.low) / f.step + 0.5) * f.step or v
    Show(v)
    if not f.quiet and v ~= f.value then
      f.value = v
      f:TriggerEvent("OnValueChanged", v)
    end
    f.value = v
  end)
  function f:Init(value, low, high, steps, formatters)
    self.quiet = true
    self.formatters, self.low, self.step = formatters, low, steps > 0 and (high - low) / steps or 1
    s:SetMinMaxValues(low, high)
    s:SetValueStep(self.step)
    s:SetObeyStepOnDrag(true)
    s:SetValue(value)
    Show(value)
    self.quiet = false
  end
  function f:SetValue(v) s:SetValue(v) end
  function f:GetValue() return self.value end
  function f:SetEnabled(e)
    for _, x in ipairs({s, self.Back, self.Forward}) do if e then x:Enable() else x:Disable() end end
    self:SetAlpha(e and 1 or 0.5)
  end
  function f:Enable() self:SetEnabled(true) end
  function f:Disable() self:SetEnabled(false) end
end}

-------------------------------------------------------------------- marcos con borde
NineSliceUtil = {}
function NineSliceUtil.ApplyLayout() end
function NineSliceUtil.ApplyLayoutByName(f)
  f:SetBackdrop({edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 32, insets = {left = 11, right = 12, top = 12, bottom = 11}})
end
B.NineSlicePanelTemplate = {kind = "Frame", build = function(f)
  f:SetAllPoints()
  f:SetFrameLevel(f:GetParent() and f:GetParent():GetFrameLevel() or 1)
  function f:GetFrameLayoutTextureKit() return nil end
end}
B.FlatPanelBackgroundTemplate = {kind = "Frame", build = function(f)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints()
  t:SetColorTexture(0.06, 0.06, 0.06, 0.95)
end}

-- marco que toma el tamano de lo que contiene
local function LayoutNow(f)
  f.mopDirty = nil
  local left, top = f:GetLeft(), f:GetTop()
  if not left or not top then f.mopDirty = true return false end
  local right, bottom = left + 1, top - 1
  local function eat(r)
    if r and r:IsShown() and not r.ignoreInLayout then
      local rr, rb = r:GetRight(), r:GetBottom()
      if rr and rr > right then right = rr end
      if rb and rb < bottom then bottom = rb end
    end
  end
  for _, c in ipairs({f:GetChildren()}) do eat(c) end
  for _, c in ipairs({f:GetRegions()}) do eat(c) end
  f:SetHeight(f.fixedHeight or top - bottom + (f.heightPadding or 0))
  if not f.scrollable then f:SetWidth(f.fixedWidth or right - left + (f.widthPadding or 0)) end
  if f.OnCleaned then f:OnCleaned() end
  return true
end
B.ResizeLayoutFrame = {kind = "Frame", build = function(f)
  function f:MarkDirty() self.mopDirty = true end
  function f:Layout() LayoutNow(self) end
  function f:IsDirty() return self.mopDirty end
  function f:SetFixedWidth(w) self.fixedWidth = w; if w then self:SetWidth(w) end end
  function f:SetFixedHeight(h) self.fixedHeight = h end
  f:SetScript("OnUpdate", function(self) if self.mopDirty then LayoutNow(self) end end)
  f:SetScript("OnShow", function(self) self.mopDirty = true end)
  f.mopDirty = true
end}

-------------------------------------------------------------------- pestanas (aqui las busca por nombre; el addon las guarda en .Tabs)
function PanelTemplates_UpdateTabs(frame)
  if not frame.Tabs then return _G.PanelTemplates_UpdateTabs(frame) end
  if not frame.selectedTab then return end
  for i, tab in ipairs(frame.Tabs) do
    if tab.isDisabled then _G.PanelTemplates_SetDisabledTabState(tab)
    elseif i == frame.selectedTab then _G.PanelTemplates_SelectTab(tab)
    else _G.PanelTemplates_DeselectTab(tab) end
  end
end
function PanelTemplates_SetTab(frame, id)
  frame.selectedTab = id
  PanelTemplates_UpdateTabs(frame)
end

if ColorPickerFrame and not ColorPickerFrame.SetupColorPickerAndShow then
  function ColorPickerFrame:SetupColorPickerAndShow(info)
    self.func, self.opacityFunc, self.cancelFunc = nil, nil, nil
    self:Hide()
    self:SetColorRGB(info.r, info.g, info.b)
    self.hasOpacity, self.opacity = info.hasOpacity, info.opacity
    self.previousValues = {r = info.r, g = info.g, b = info.b, opacity = info.opacity}
    self.func, self.opacityFunc, self.cancelFunc = info.swatchFunc, info.opacityFunc, info.cancelFunc
    self:Show()
  end
end

-------------------------------------------------------------------- plantillas que usa Questie
B.BackdropTemplate = {build = nop} -- vale para cualquier tipo de marco
B.PortraitFrameTemplate = {kind = "Frame", native = "ButtonFrameTemplate", build = function(f)
  local n = f:GetName()
  local inset = f.Inset or _G[n .. "Inset"]
  if inset then inset:Hide() end
  f.PortraitFrame = f.portraitFrame
  local p = f.portrait or _G[n .. "Portrait"]
  f.PortraitContainer = {portrait = p}
  function f:SetPortraitTextureRaw(t) p:SetTexture(t) end
  for _, k in ipairs({"BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder"}) do local t = f[k] or _G[n .. k] if t then t:Hide() end end
end}
B.PanelResizeButtonTemplate = {kind = "Button", build = function(f)
  f:SetSize(16, 16)
  f:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  f:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  f:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  function f:Init(target, w, h, maxW, maxH)
    self.target = target
    target:SetResizable(true)
    target:SetMinResize(w, h)
    target:SetMaxResize(maxW or UIParent:GetWidth(), maxH or UIParent:GetHeight())
  end
  function f:SetOnResizeStoppedCallback(cb) self.stopped = cb end
  function f:SetOnResizeCallback() end
  function f:IsActive() return self.active == true end
  function f:OnMouseDown() self.active = true; self.target:StartSizing("BOTTOMRIGHT") end
  function f:OnMouseUp()
    if not self.active then return end
    self.active = false
    self.target:StopMovingOrSizing()
    if self.stopped then self.stopped(self.target) end
  end
  f:SetScript("OnMouseDown", f.OnMouseDown)
  f:SetScript("OnMouseUp", f.OnMouseUp)
end}
B.DialogBorderDarkTemplate = {kind = "Frame", build = function(f)
  f:SetAllPoints()
  local l = f:GetParent() and f:GetParent():GetFrameLevel() or 1
  f:SetFrameLevel(l)
  f:SetBackdrop({bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32, insets = {left = 11, right = 12, top = 12, bottom = 11}})
end}
B.ScrollFrameTemplate = {kind = "ScrollFrame", native = "UIPanelScrollFrameTemplate", build = function(f)
  f.ScrollBar = f.ScrollBar or _G[f:GetName() .. "ScrollBar"]
  -- el rastreador esconde la barra y se mueve con la rueda; que no vuelva a aparecer sola
  f.scrollBarHideable = 1
end}
