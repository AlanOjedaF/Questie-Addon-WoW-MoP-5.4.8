setfenv(1, QuestieMoPEnv.MoPDefine)
local max, min = math.max, math.min
MenuResponse = {Open = 1, Refresh = 2, Close = 3, CloseAll = 4}
MenuUtil, MenuTemplates = {}, {}
local ROW, PAD = 20, 10

-------------------------------------------------------------------- descripcion
local D = {}
D.__index = D
local function New(kind, text) return setmetatable({kind = kind, text = text, list = {}, inits = {}, enabled = true}, D) end
function D:Insert(d) self.list[#self.list + 1] = d return d end
function D:CreateButton(text, cb, data)
  local d = New("button", text)
  d.response, d.data = MenuResponse.CloseAll, data
  d.click = cb and function(...) return cb(d.data, ...) end
  return self:Insert(d)
end
function D:CreateRadio(text, is, set, data)
  local d = New("radio", text)
  d.response, d.data = MenuResponse.CloseAll, data
  d.selected = function() return is(d.data) end
  d.click = set and function(...) return set(d.data, ...) end
  return self:Insert(d)
end
function D:CreateCheckbox(text, is, set, data)
  local d = self:CreateRadio(text, is, set, data)
  d.kind, d.response = "check", MenuResponse.Refresh
  return d
end
function D:CreateDivider() return self:Insert(New("divider")) end
function D:CreateSpacer() return self:Insert(New("spacer")) end
function D:CreateTitle(text) return self:Insert(New("title", text)) end
function D:SetScrollMode(h) self.maxHeight = h end
function D:SetTag(t) self.tag = t end
function D:AddInitializer(f) self.inits[#self.inits + 1] = f end
function D:SetTooltip(f) self.tooltip = f end
function D:SetTitleAndTextTooltip(title, text) self.tooltip = function(tip) GameTooltip_SetTitle(tip, title); if text then GameTooltip_AddNormalLine(tip, text) end end end
function D:SetEnabled(e) if type(e) == "function" then self.enabledFn = e else self.enabled = e and true or false end end
function D:IsEnabled() if self.enabledFn then return self.enabledFn(self) and true or false end return self.enabled end
function D:SetResponse(r) self.response = r end
function D:SetResponder(f) self.click = function(...) return f(self.data, ...) end end
function D:SetOnEnter(f) self.onEnter = f end
function D:SetOnLeave(f) self.onLeave = f end
function D:SetData(v) self.data = v end
function D:GetData() return self.data end
function D:HasElements() return #self.list > 0 end
function D:EnumerateElementDescriptions() return ipairs(self.list) end
function D:SetSelectionTranslator(f) self.translate = f end
MenuUtil.CreateRootMenuDescription = function() return New("root") end

-------------------------------------------------------------------- ventanas
local levels, current = {}, nil
local Close
local function CloseFrom(level)
  for i = #levels, level, -1 do levels[i]:Hide() end
end
local function OnRowEnter(row)
  local d, m = row.desc, row.menu
  CloseFrom(m.level + 1)
  row.hl:Show()
  for _, b in ipairs(row.auto) do if b.used then b:Show() end end
  if #d.list > 0 and d:IsEnabled() then MoPOpenLevel(m.level + 1, d, row) end
  if d.tooltip then
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    d.tooltip(GameTooltip, d)
    GameTooltip:Show()
  end
  if d.onEnter then d.onEnter(row, d) end
end
local function OnRowLeave(row)
  if row:IsMouseOver() and GetMouseFocus() ~= row and row:IsVisible() then
    -- el raton sigue dentro, sobre el boton auxiliar de la fila
    for _, b in ipairs(row.auto) do if b.used and b:IsMouseOver() then return end end
  end
  row.hl:Hide()
  for _, b in ipairs(row.auto) do b:Hide() end
  if row.desc.tooltip then GameTooltip:Hide() end
  if row.desc.onLeave then row.desc.onLeave(row, row.desc) end
end
local function Mark(row)
  local d = row.desc
  local on = d.selected and d.selected()
  row.check:SetShown(d.selected ~= nil)
  if d.kind == "radio" then
    row.check:SetTexture("Interface\\Common\\UI-DropDownRadioChecks")
    if on then row.check:SetTexCoord(0, 0.5, 0.5, 1) else row.check:SetTexCoord(0.5, 1, 0.5, 1) end
  elseif d.kind == "check" then
    row.check:SetTexture("Interface\\Common\\UI-DropDownRadioChecks")
    if on then row.check:SetTexCoord(0, 0.5, 0, 0.5) else row.check:SetTexCoord(0.5, 1, 0, 0.5) end
  end
end
local function OnRowClick(row, button)
  local d = row.desc
  if not d:IsEnabled() or d.kind == "title" or not d.click then return end
  PlaySound("igMainMenuOptionCheckBoxOn")
  local owner = current
  local res = d.click({context = 1, buttonName = button}, row.menu)
  if type(res) ~= "number" then res = d.response end
  if res == MenuResponse.CloseAll or res == MenuResponse.Close then
    if current == owner then Close() end
  elseif current == owner then
    for _, l in ipairs(levels) do if l:IsShown() then for _, r in ipairs(l.rows) do if r:IsShown() then Mark(r) end end end end
  end
end
local function NewRow(menu)
  local r = CreateFrame("Button", nil, menu.content)
  r.menu = menu
  r.auto, r.attached = {}, {}
  r:SetHeight(ROW)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  r.fontString = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  r.fontString:SetJustifyH("LEFT")
  r.fontString:SetWordWrap(false)
  r.check = r:CreateTexture(nil, "ARTWORK")
  r.check:SetSize(16, 16)
  r.check:SetPoint("LEFT", 2, 0)
  r.leftTexture1 = r.check
  r.arrow = r:CreateTexture(nil, "ARTWORK")
  r.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
  r.arrow:SetSize(16, 16)
  r.arrow:SetPoint("RIGHT")
  r.line = r:CreateTexture(nil, "ARTWORK")
  r.line:SetColorTexture(1, 1, 1, 0.2)
  r.line:SetHeight(1)
  r.line:SetPoint("LEFT", 2, 0)
  r.line:SetPoint("RIGHT", -2, 0)
  r.hl = r:CreateTexture(nil, "BACKGROUND")
  r.hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
  r.hl:SetBlendMode("ADD")
  r.hl:SetAllPoints()
  r:SetScript("OnEnter", OnRowEnter)
  r:SetScript("OnLeave", OnRowLeave)
  r:SetScript("OnClick", OnRowClick)
  function r:AttachTexture() local t = self:CreateTexture(nil, "ARTWORK") self.attached[#self.attached + 1] = t return t end
  function r:AttachFontString() local t = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight") self.attached[#self.attached + 1] = t return t end
  function r:AttachFrame(kind) local t = CreateFrame(kind, nil, self) self.attached[#self.attached + 1] = t return t end
  return r
end
local Menu = {}
function Menu:Close() Close() end
function Menu:GetLevel() return self.level end
local function GetLevel(level)
  if levels[level] then return levels[level] end
  local m = CreateFrame("Frame", nil, UIParent)
  for k, v in pairs(Menu) do m[k] = v end
  m.level, m.rows = level, {}
  m:SetFrameStrata("FULLSCREEN_DIALOG")
  m:SetToplevel(true)
  m:SetClampedToScreen(true)
  m:EnableMouse(true)
  m:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 16, insets = {left = 4, right = 4, top = 4, bottom = 4}})
  m:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
  m:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
  m.ScrollBox = CreateFrame("Frame", nil, m, "WowScrollBox")
  m.ScrollBox:SetPoint("TOPLEFT", PAD, -PAD)
  m.content = CreateFrame("Frame", nil, m.ScrollBox)
  m.content.scrollable = true
  m.content:SetSize(10, 10)
  m.ScrollBar = CreateFrame("EventFrame", nil, m, "MinimalScrollBar")
  m.ScrollBar:SetPoint("TOPRIGHT", -6, -PAD)
  m.ScrollBar:SetPoint("BOTTOMRIGHT", -6, PAD)
  m.ScrollBox:SetPanExtent(ROW * 3)
  ScrollUtil.InitScrollBoxWithScrollBar(m.ScrollBox, m.ScrollBar, CreateScrollBoxLinearView())
  if level == 1 then
    m:SetScript("OnKeyDown", function(self, key)
      if key == "ESCAPE" then self:SetPropagateKeyboardInput(false); Close() else self:SetPropagateKeyboardInput(true) end
    end)
    local down = false
    m:SetScript("OnShow", function() down = true end) -- ignora la pulsacion que lo abrio
    m:SetScript("OnUpdate", function()
      local d = IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")
      if d and not down then
        local over = false
        for _, l in ipairs(levels) do if l:IsShown() and l:IsMouseOver() then over = true end end
        if not over and not (current and current:IsVisible() and current:IsMouseOver()) then Close() end
      end
      down = d
      if current and current ~= UIParent and not current:IsVisible() then Close() end
    end)
  end
  m:SetScript("OnHide", function(self)
    self:Hide()
    for _, r in ipairs(self.rows) do
      if r.desc and r:IsShown() and r.hl:IsShown() then OnRowLeave(r) end
    end
  end)
  levels[level] = m
  return m
end
function MoPOpenLevel(level, root, anchor, x, y)
  CloseFrom(level + 1)
  local m = GetLevel(level)
  m:Hide()
  m.desc = root
  for _, r in ipairs(m.rows) do r:Hide() end
  local width, h = 60, 0
  for i, d in ipairs(root.list) do
    local r = m.rows[i]
    if not r then r = NewRow(m); m.rows[i] = r end
    r.desc = d
    for _, b in ipairs(r.auto) do b.used = false; b:Hide() end
    for _, b in ipairs(r.attached) do b:Hide() end
    r.attached = {}
    local on = d:IsEnabled()
    r.hl:Hide()
    r.arrow:SetShown(#d.list > 0)
    r.line:SetShown(d.kind == "divider")
    r.fontString:ClearAllPoints()
    r.fontString:SetPoint("LEFT", d.selected and 20 or 4, 0)
    r.fontString:SetFontObject(d.kind == "title" and GameFontNormal or on and GameFontHighlight or GameFontDisable)
    r.fontString:SetText(d.text or "")
    r.check:SetAlpha(on and 1 or 0.4)
    Mark(r)
    r:EnableMouse(d.kind ~= "divider" and d.kind ~= "spacer")
    r:Show()
    local extra = 0
    for _, f in ipairs(d.inits) do MoPSafe(f, r, d, m); extra = 20 end
    local hgt = (d.kind == "divider" or d.kind == "spacer") and 10 or ROW
    r:SetHeight(hgt)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 0, -h)
    r:SetPoint("TOPRIGHT", 0, -h)
    h = h + hgt
    width = max(width, r.fontString:GetStringWidth() + (d.selected and 20 or 4) + (#d.list > 0 and 18 or 0) + extra + 8)
  end
  if h == 0 then h = ROW end
  if level == 1 and current and current ~= UIParent and not x then width = max(width, (current:GetWidth() or 0) - 2 * PAD) end
  local limit = min(root.maxHeight or 1e9, (UIParent:GetHeight() or 700) * 0.8)
  local vis = min(h, limit)
  local bar = h > vis + 0.5
  m.content:SetSize(width, h)
  m.ScrollBox:SetSize(width, vis)
  m:SetSize(width + 2 * PAD + (bar and 14 or 0), vis + 2 * PAD)
  m.ScrollBar:SetShown(bar)
  m:ClearAllPoints()
  if x then m:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
  elseif level > 1 then
    local right = (anchor:GetRight() or 0) * anchor:GetEffectiveScale() + m:GetWidth() * m:GetEffectiveScale()
    if right > (UIParent:GetRight() or 1e9) * UIParent:GetEffectiveScale() then m:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -PAD + 2, PAD) else m:SetPoint("TOPLEFT", anchor, "TOPRIGHT", PAD - 2, PAD) end
  else
    local bottom = (anchor:GetBottom() or 1e9) * anchor:GetEffectiveScale() - m:GetHeight() * m:GetEffectiveScale()
    if bottom < 0 then m:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 0) else m:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, 0) end
  end
  m:Show()
  m.ScrollBox.offset = 0
  m.ScrollBox:FullUpdate()
  return m
end
function Close()
  local owner = current
  if not owner then return end
  current = nil
  CloseFrom(1)
  if owner.mopDropdown then
    owner.menu = nil
    owner:TriggerEvent("OnMenuClose", owner)
  end
end

-------------------------------------------------------------------- boton desplegable
local Drop = {mopDropdown = true}
for _, k in ipairs({"RegisterCallback", "RegisterCallbackWithHandle", "UnregisterCallback", "TriggerEvent"}) do Drop[k] = CallbackRegistryMixin[k] end
function Drop:RegisterForMouse() end
function Drop:SetupMenu(f)
  self.generator = f
  if self:IsVisible() then self:GenerateMenu() end
end
function Drop:GenerateMenu()
  if not self.generator then return end
  local root = New("root")
  self.generator(self, root)
  self.menuDescription = root
  if current == self then
    local m = MoPOpenLevel(1, root, self)
    self.menu = m
  end
  self:UpdateSelectionText()
end
function Drop:SignalUpdate() self:UpdateSelectionText() end
function Drop:UpdateSelectionText()
  if self.disableSelectionText or not self.mopText or not self.menuDescription then return end
  local parts = {}
  local function walk(l) for _, d in ipairs(l) do
    if d.selected and d.selected() then parts[#parts + 1] = self.mopTranslate and self.mopTranslate(d) or d.text end
    walk(d.list)
  end end
  walk(self.menuDescription.list)
  if #parts > 0 then self.mopText:SetText(table.concat(parts, ", ")) else self.mopText:SetText(self.defaultText or "") end
end
function Drop:SetDefaultText(t) self.defaultText = t; self:UpdateSelectionText() end
function Drop:SetSelectionTranslator(f) self.mopTranslate = f end
function Drop:OverrideText(t) self.disableSelectionText = true; if self.mopText then self.mopText:SetText(t) end end
function Drop:IsMenuOpen() return current == self end
function Drop:OpenMenu()
  if not self.generator then return end
  if current then Close() end
  current = self
  self:GenerateMenu()
  self:TriggerEvent("OnMenuOpen", self)
end
function Drop:CloseMenu() if current == self then Close() end end
function Drop:SetMenuOpen(o) if o then self:OpenMenu() else self:CloseMenu() end end
function Drop:ToggleMenu() self:SetMenuOpen(current ~= self) end
function MoPSetupDropdown(f)
  for k, v in pairs(Drop) do f[k] = v end
  f:SetScript("OnMouseDown", function(self) if self:IsEnabled() then self:ToggleMenu() end end)
  f:SetScript("OnShow", function(self) if self.generator then self:GenerateMenu() end end)
  f:SetScript("OnHide", function(self) self:CloseMenu() end)
end
MoPTemplates.WowStyle1DropdownTemplate = {kind = "Button", build = function(f)
  f:SetSize(150, 25)
  local bg = CreateFrame("Frame", nil, f)
  f.Background = bg:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetFrameLevel(max(0, f:GetFrameLevel()))
  bg:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 12, insets = {left = 3, right = 3, top = 3, bottom = 3}})
  bg:SetBackdropColor(0.08, 0.08, 0.08, 0.9)
  bg:SetBackdropBorderColor(0.6, 0.55, 0.4, 1)
  bg:EnableMouse(false)
  f.Arrow = bg:CreateTexture(nil, "OVERLAY")
  f.Arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
  f.Arrow:SetSize(22, 22)
  f.Arrow:SetPoint("RIGHT", -2, 0)
  f.Text = bg:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.Text:SetPoint("LEFT", 9, 0)
  f.Text:SetPoint("RIGHT", -24, 0)
  f.Text:SetJustifyH("LEFT")
  f.Text:SetWordWrap(false)
  f.mopText = f.Text
  f.SetText = function(_, t) f.Text:SetText(t) end
  f.GetText = function() return f.Text:GetText() end
  f:SetScript("OnEnter", function() bg:SetBackdropBorderColor(1, 0.85, 0.4, 1) end)
  f:SetScript("OnLeave", function() bg:SetBackdropBorderColor(0.6, 0.55, 0.4, 1) end)
  f:SetScript("OnDisable", function() f.Text:SetTextColor(0.5, 0.5, 0.5); f.Arrow:SetDesaturated(true) end)
  f:SetScript("OnEnable", function() f.Text:SetTextColor(1, 1, 1); f.Arrow:SetDesaturated(false) end)
end}

function MenuUtil.CreateRadioMenu(dropdown, is, set, ...)
  local entries = {...}
  dropdown:SetupMenu(function(_, root)
    for _, e in ipairs(entries) do root:CreateRadio(e[1], is, set, e[2]) end
  end)
end
function MenuUtil.CreateContextMenu(owner, gen)
  if current then Close() end
  local root = New("root")
  gen(owner, root)
  current = owner or UIParent
  local x, y = GetCursorPosition()
  local s = UIParent:GetEffectiveScale()
  return MoPOpenLevel(1, root, UIParent, x / s, y / s)
end
function MenuUtil.HookTooltipScripts(frame, f)
  frame:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    f(GameTooltip)
    GameTooltip:Show()
  end)
  frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
function MenuTemplates.AttachAutoHideButton(row, atlas)
  local b
  for _, x in ipairs(row.auto) do if not x.used then b = x end end
  if not b then
    b = CreateFrame("Button", nil, row)
    b.Texture = b:CreateTexture(nil, "ARTWORK")
    b.Texture:SetAllPoints()
    row.auto[#row.auto + 1] = b
  end
  b.used = true
  b:ClearAllPoints()
  b:SetFrameLevel(row:GetFrameLevel() + 3)
  b.Texture:SetAtlas(atlas)
  b:SetScript("OnEnter", function() row.hl:Show(); b:Show() end)
  b:SetScript("OnLeave", function() if not row:IsMouseOver() then OnRowLeave(row) end end)
  b:Hide()
  return b
end

-------------------------------------------------------------------- gestor de menus
MenuVariants = {GetDefaultContextMenuMixin = function() return {} end, GetDefaultMenuMixin = function() return {} end}
local Manager = {}
function Manager:OpenMenu(owner, root, anchor)
  if current then Close() end
  current = owner or UIParent
  local m = MoPOpenLevel(1, root, owner or UIParent)
  if anchor then
    m:ClearAllPoints()
    m:SetPoint(anchor:Get())
  end
  return m
end
function Manager:CloseMenus() Close() end
function Manager:CloseMenu(m) if m == nil or m == levels[1] then Close() end end
function Manager:GetOpenMenu() if current and levels[1] and levels[1]:IsShown() then return levels[1] end end
function Manager:IsAnyMenuOpen() return self:GetOpenMenu() ~= nil end
_G.rawset(QuestieMoPEnv, "Menu", {
  GetManager = function() return Manager end,
  PopulateDescription = function(gen, owner, root) gen(owner, root) end,
})
