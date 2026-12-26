setfenv(1, QuestieMoPEnv.MoPDefine)
local max, min, floor = math.max, math.min, math.floor
BaseScrollBoxEvents = {OnScroll = "OnScroll", OnSizeChanged = "OnSizeChanged", OnAllowScrollChanged = "OnAllowScrollChanged", OnLayout = "OnLayout"}
ScrollBoxConstants = {UpdateImmediately = true, UpdateQueued = false, RetainScrollPosition = true, DiscardScrollPosition = false, NoScrollInterpolation = true, AlignBegin = 0, AlignCenter = 0.5, AlignEnd = 1, AlignNearest = "nearest"}
ScrollControllerMixin = {Directions = {Increase = 1, Decrease = -1}}

-------------------------------------------------------------------- datos
local DP = CreateFromMixins(CallbackRegistryMixin)
function CreateDataProvider(t)
  local d = CreateFromMixins(DP)
  d.collection = {}
  if t then d:InsertTable(t) end
  return d
end
function DP:Changed() if self.box then self.box:Refresh(true) end end
function DP:InsertTable(t) for _, v in ipairs(t) do self.collection[#self.collection + 1] = v end self:Changed() end
function DP:Insert(...) for i = 1, select("#", ...) do self.collection[#self.collection + 1] = (select(i, ...)) end self:Changed() end
function DP:Remove(v) local i = self:FindIndex(v) if i then table.remove(self.collection, i); self:Changed() end end
function DP:Flush() self.collection = {}; self:Changed() end
function DP:FindIndex(v) return tIndexOf(self.collection, v) end
function DP:Find(i) return self.collection[i] end
function DP:GetSize() return #self.collection end
function DP:IsEmpty() return #self.collection == 0 end
function DP:GetCollection() return self.collection end
function DP:Enumerate() return ipairs(self.collection) end
function DP:ForEach(f) for _, v in ipairs(self.collection) do f(v) end end
function DP:FindElementDataByPredicate(p) for _, v in ipairs(self.collection) do if p(v) then return v end end end

-------------------------------------------------------------------- vistas
local View = {}
function View:SetElementExtent(e) self.extent = e end
function View:SetElementExtentCalculator(f) self.calc = f end
function View:SetElementInitializer(kind, f) self.kind, self.init = kind, f end
function View:SetElementResetter(f) self.reset = f end
function View:SetHorizontal(h) self.horizontal = h end
function View:SetPanExtent(e) self.pan = e end
function View:SetPadding(t, b, l, r, s) self.top, self.bottom, self.left, self.right, self.spacing = t or 0, b or 0, l or 0, r or 0, s or 0 end
local function NewView(...) local v = CreateFromMixins(View) v:SetPadding(...) return v end
function CreateScrollBoxLinearView(...) return NewView(...) end
function CreateScrollBoxListLinearView(...) return NewView(...) end

-------------------------------------------------------------------- caja
local Box = CreateFromMixins(CallbackRegistryMixin)
function Box:Init(view)
  self.view = view
  self.offset = 0
  if self.mopList then
    if not self.target then
      self.target = CreateFrame("Frame", nil, self)
      self.target:SetSize(1, 1)
      self:SetScrollChild(self.target)
    end
  else
    for _, c in ipairs({self:GetChildren()}) do
      if c.scrollable then
        self.target = c
        c:ClearAllPoints()
        self:SetScrollChild(c)
        c:SetPoint("TOPLEFT")
        break
      end
    end
  end
  self:FullUpdate(true)
end
function Box:GetView() return self.view end
function Box:GetScrollTarget() return self.target end
function Box:SetPanExtent(e) self.panExtent = e end
function Box:Visible() return (self.view and self.view.horizontal and self:GetWidth() or self:GetHeight()) or 0 end
Box.GetVisibleExtent = Box.Visible
function Box:GetExtent() return self.total or 0 end
function Box:Range() return max(0, self:GetExtent() - self:Visible()) end
Box.GetDerivedScrollRange = Box.Range
function Box:HasScrollableExtent() return self:Range() > 0.5 end
function Box:GetVisibleExtentPercentage()
  local t = self:GetExtent()
  if t <= 0 then return 1 end
  return min(1, self:Visible() / t)
end
function Box:GetScrollPercentage() local r = self:Range() if r <= 0 then return 0 end return min(1, max(0, self.offset / r)) end
function Box:SetScrollPercentage(p) self:ScrollTo((tonumber(p) == p and p or 0) * self:Range()) end
function Box:ScrollToBegin() self:ScrollTo(0) end
function Box:ScrollToEnd() self:ScrollTo(self:Range()) end
function Box:ScrollInDirection(pct, dir) self:SetScrollPercentage(self:GetScrollPercentage() + pct * dir) end
function Box:ScrollToOffset(o) self:ScrollTo(o) end
function Box:ScrollTo(o)
  self.offset = max(0, min(self:Range(), o))
  if self.view and self.view.horizontal then self:SetHorizontalScroll(self.offset) else self:SetVerticalScroll(self.offset) end
  if self.mopList then self:Layout() end
  self:Notify()
end
function Box:Notify()
  local p, v = self:GetScrollPercentage(), self:GetVisibleExtentPercentage()
  if self.bar then self.bar:Sync(p, v) end
  self:TriggerEvent("OnScroll", p, v, self.panExtent)
end
function Box:SetScrollAllowed(a) self.noScroll = not a end
function Box:FullUpdate()
  if not self.view or self.updating then return end
  self.updating = true
  local v = self.view
  if self.mopList then
    self:Measure()
  elseif self.target then
    local c = self.target
    if v.horizontal then
      self.total = (c:GetWidth() or 0) + v.left + v.right
    else
      local w = self:GetWidth()
      if w and w > 0 and math.abs((c:GetWidth() or 0) - w) > 0.5 then c:SetWidth(w) end
      self.total = (c:GetHeight() or 0) + v.top + v.bottom
    end
    self:UpdateScrollChildRect()
  end
  local allow = self:HasScrollableExtent()
  if allow ~= self.allow then
    self.allow = allow
    self:TriggerEvent("OnAllowScrollChanged", allow)
  end
  self:ScrollTo(self.offset or 0)
  self:TriggerEvent("OnSizeChanged", self:GetVisibleExtentPercentage())
  self.updating = false
end
Box.UpdateImmediately = Box.FullUpdate
function Box:Update() self:FullUpdate() end

-- listas: solo existen los marcos de las filas visibles
function Box:Measure()
  local v, y = self.view, self.view.top
  self.pos, self.ext = {}, {}
  local data = self.data and self.data.collection or {}
  for i = 1, #data do
    local e = v.calc and v.calc(i, data[i]) or v.extent or 20
    self.pos[i], self.ext[i] = y, e
    y = y + e + v.spacing
  end
  if #data > 0 then y = y - v.spacing end
  self.total = #data > 0 and y + v.bottom or 0
  self.target:SetHeight(max(1, self.total))
  self.target:SetWidth(max(1, self:GetWidth() or 1))
  self:UpdateScrollChildRect()
end
function Box:SetDataProvider(d, retain)
  if self.data then self.data.box = nil end
  self.data = d
  if d then d.box = self end
  self:Refresh(retain)
end
function Box:RemoveDataProvider() self:SetDataProvider(nil) end
function Box:GetDataProvider() return self.data end
function Box:HasDataProvider() return self.data ~= nil end
function Box:Refresh(retain)
  self:ReleaseRows()
  if not retain then self.offset = 0 end
  self:FullUpdate()
end
Box.Rebuild = Box.Refresh
function Box:ReleaseRows()
  for i = #self.order, 1, -1 do self:ReleaseRow(self.order[i]) end
  self.rows, self.order = {}, {}
end
function Box:ReleaseRow(f)
  if self.view.reset then self.view.reset(f, f.mopData) end
  f:Hide()
  f:ClearAllPoints()
  f.mopData, f.mopIndex, f.GetElementData = nil, nil, nil
  self.free[#self.free + 1] = f
end
local KINDS = {Button = true, Frame = true, CheckButton = true, EditBox = true, DropdownButton = true, ItemButton = true}
local function ElementData(f) return f.mopData end
function Box:AcquireRow()
  local n = #self.free
  if n > 0 then local f = self.free[n]; self.free[n] = nil return f end
  local k = self.view.kind
  if KINDS[k] then return CreateFrame(k, nil, self.target) end
  local info = C_XMLUtil.GetTemplateInfo(k)
  return CreateFrame(info and info.type or "Button", nil, self.target, k)
end
function Box:Layout()
  local v = self.view
  if not v or not self.pos then return end
  local h, o = self:Visible(), self.offset
  local first, last = nil, nil
  for i = 1, #self.pos do
    if self.pos[i] + self.ext[i] > o - 1 and self.pos[i] < o + h + 1 then first = first or i; last = i elseif first then break end
  end
  first, last = first or 1, h > 0 and last or 0
  local changed = false
  for i, f in pairs(self.rows) do
    if i < first or i > last then self.rows[i] = nil; self:ReleaseRow(f); changed = true end
  end
  local data = self.data and self.data.collection or {}
  local fresh
  for i = first, last do
    local f = self.rows[i]
    if not f then
      f = self:AcquireRow()
      self.rows[i] = f
      f.mopIndex, f.mopData, f.GetElementData = i, data[i], ElementData
      fresh = fresh or {}
      fresh[#fresh + 1] = f
      changed = true
    end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", self.target, "TOPLEFT", v.left, -self.pos[i])
    f:SetPoint("TOPRIGHT", self.target, "TOPRIGHT", -v.right, -self.pos[i])
    f:SetHeight(self.ext[i])
  end
  if changed then
    self.order = {}
    for i = first, last do self.order[#self.order + 1] = self.rows[i] end
  end
  if fresh then
    for _, f in ipairs(fresh) do
      f:Show()
      if f.mopData ~= nil then MoPSafe(v.init, f, f.mopData) end
    end
  end
  if changed then self:TriggerEvent("OnLayout") end
end
function Box:GetFrames() return self.order end
function Box:EnumerateFrames() return ipairs(self.order) end
function Box:GetFrameCount() return #self.order end
function Box:ForEachFrame(f) for _, r in ipairs(self.order) do f(r, r.mopData) end end
function Box:FindFrame(d) for _, r in ipairs(self.order) do if r.mopData == d then return r end end end
function Box:ScrollToElementData(d) local i = self.data and self.data:FindIndex(d) if i then self:ScrollTo(self.pos[i] - self:Visible() / 2 + self.ext[i] / 2) end end

function Box:ReinitializeFrames()
  for _, r in ipairs(self.order) do if r.mopData ~= nil then MoPSafe(self.view.init, r, r.mopData) end end
end
function Box:ScrollToElementDataIndex(i, align)
  local p, e = self.pos and self.pos[i], self.ext and self.ext[i]
  if not p then return end
  local v = self:Visible()
  if align == ScrollBoxConstants.AlignNearest then
    if p < self.offset then self:ScrollTo(p) elseif p + e > self.offset + v then self:ScrollTo(p + e - v) end
  else self:ScrollTo(p - v / 2 + e / 2) end
end

local function Build(list)
  return function(f)
    for k, v in pairs(Box) do f[k] = v end
    f:OnLoad()
    f.mopList = list
    f.offset, f.free, f.rows, f.order = 0, {}, {}, {}
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(self, delta)
      if not self.view or not self:HasScrollableExtent() then return end
      local step = self.panExtent or self.view.pan or list and (self.view.extent or 25) * 2 or 40
      self:ScrollTo(self.offset - delta * step)
    end)
    f:SetScript("OnSizeChanged", function(self) if self.view then self:FullUpdate() end end)
    f:SetScript("OnShow", function(self) if self.view then self:FullUpdate() end end)
  end
end
MoPTemplates.WowScrollBox = {kind = "ScrollFrame", build = Build(false)}
MoPTemplates.WowScrollBoxList = {kind = "ScrollFrame", build = Build(true)}

-------------------------------------------------------------------- barra
local Bar = {}
function Bar:Sync(p, v)
  self.visiblePct = v
  local s = self.Slider
  self.busy = true
  s:SetValue(p)
  self.busy = false
  if v < 1 then
    s.thumb:SetHeight(max(18, (s:GetHeight() or 0) * v))
    s.thumb:Show()
    s:EnableMouse(true)
  else
    s.thumb:Hide()
    s:EnableMouse(false)
  end
end
function Bar:SetHideIfUnscrollable(v) self.hideIf = v end
function Bar:SetPanExtentPercentage() end
function Bar:GetScrollPercentage() return self.Slider:GetValue() end
local function BuildBar(width)
  return function(f)
    for k, v in pairs(Bar) do f[k] = v end
    f:SetWidth(width)
    local s = CreateFrame("Slider", nil, f)
    f.Slider = s
    f.Track = s
    s:SetOrientation("VERTICAL")
    s:SetWidth(8)
    s:SetPoint("TOP", 0, -2)
    s:SetPoint("BOTTOM", 0, 2)
    s:SetMinMaxValues(0, 1)
    s:SetValueStep(0.0001)
    s.track = s:CreateTexture(nil, "BACKGROUND")
    s.track:SetAllPoints()
    s.track:SetColorTexture(0, 0, 0, 0.35)
    s.thumb = s:CreateTexture(nil, "ARTWORK")
    s.thumb:SetColorTexture(0.55, 0.5, 0.4, 0.9)
    s.thumb:SetSize(8, 24)
    s:SetThumbTexture(s.thumb)
    s:SetValue(0)
    s:SetScript("OnValueChanged", function(_, v) if not f.busy and f.box then f.box:SetScrollPercentage(v) end end)
    f.Back, f.Forward = CreateFrame("Button", nil, f), CreateFrame("Button", nil, f)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, d) if f.box then f.box:GetScript("OnMouseWheel")(f.box, d) end end)
    f:SetScript("OnSizeChanged", function() if f.box and f.box.view then f:Sync(f.box:GetScrollPercentage(), f.box:GetVisibleExtentPercentage()) end end)
  end
end
MoPTemplates.WowTrimScrollBar = {kind = "Frame", build = BuildBar(16)}
MoPTemplates.MinimalScrollBar = {kind = "Frame", build = BuildBar(10)}

ScrollUtil = {}
function ScrollUtil.RegisterScrollBoxWithScrollBar(box, bar)
  box.bar, bar.box = bar, box
  if box.view then bar:Sync(box:GetScrollPercentage(), box:GetVisibleExtentPercentage()) end
end
function ScrollUtil.InitScrollBoxWithScrollBar(box, bar, view)
  ScrollUtil.RegisterScrollBoxWithScrollBar(box, bar)
  box:Init(view)
end
ScrollUtil.InitScrollBoxListWithScrollBar = ScrollUtil.InitScrollBoxWithScrollBar
function ScrollUtil.AddManagedScrollBarVisibilityBehavior(box, bar, with, without)
  local function Update()
    local allow = box:HasScrollableExtent()
    bar:SetShown(allow)
    local set = allow and with or without
    if type(set) == "table" then
      box:ClearAllPoints()
      for _, a in ipairs(set) do if a.Get then box:SetPoint(a:Get()) else box:SetPoint(unpack(a)) end end
    end
  end
  box:RegisterCallback("OnAllowScrollChanged", Update, bar)
  Update()
  return {EvaluateVisibility = Update}
end

-------------------------------------------------------------------- textos con desplazamiento
ScrollingFontMixin = {}
function ScrollingFontMixin:OnLoad()
  local c = self.ScrollBox.FontStringContainer
  self.mopText = c.FontString
  self.mopText:SetFontObject(_G[self.fontName or "GameFontHighlight"])
  self.mopText:ClearAllPoints()
  self.mopText:SetPoint("TOPLEFT")
  self.mopText:SetPoint("TOPRIGHT")
  self.ScrollBox:SetPanExtent(40)
  self.ScrollBox:Init(CreateScrollBoxLinearView())
end
function ScrollingFontMixin:Resize()
  local w = self.ScrollBox:GetWidth()
  if not w or w <= 0 then return end
  local c = self.ScrollBox.FontStringContainer
  c:SetWidth(w)
  self.mopText:SetWidth(w)
  c:SetHeight(max(1, self.mopText:GetStringHeight() or 1))
  self.ScrollBox:FullUpdate()
end
function ScrollingFontMixin:OnSizeChanged() if self.mopText then self:Resize() end end
function ScrollingFontMixin:SetText(t)
  self.mopText:SetText(t)
  self.ScrollBox.offset = 0
  self:Resize()
end
function ScrollingFontMixin:ClearText() self:SetText("") end
function ScrollingFontMixin:GetScrollBox() return self.ScrollBox end
function ScrollingFontMixin:HasScrollableExtent() return self.ScrollBox:HasScrollableExtent() end
MoPTemplates.InlineHyperlinkFrameTemplate = {kind = "Frame", build = function(f)
  f:SetHyperlinksEnabled(true)
  f:SetScript("OnHyperlinkEnter", function(self, link)
    if link:find("^battlepet:") then return end
    GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
    GameTooltip:SetHyperlink(link)
    GameTooltip:Show()
  end)
  f:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
  f:SetScript("OnHyperlinkClick", function(_, link, text, button) SetItemRef(link, text, button) end)
end}
local Edit = CreateFromMixins(CallbackRegistryMixin)
function Edit:GetScrollBox() return self.ScrollBox end
function Edit:GetEditBox() return self.EditBox end
function Edit:GetInputText() return self.EditBox:GetText() end
function Edit:SetText(t) self.EditBox:SetText(t or ""); self.EditBox:SetCursorPosition(0); self.ScrollBox.offset = 0; self.ScrollBox:FullUpdate() end
function Edit:ClearText() self:SetText("") end
function Edit:SetEnabled(e) self.EditBox:EnableMouse(e); if not e then self.EditBox:ClearFocus() end end
function Edit:SetFocus() self.EditBox:SetFocus() end
function Edit:ClearFocus() self.EditBox:ClearFocus() end
MoPTemplates.ScrollingEditBoxTemplate = {kind = "Frame", build = function(f)
  for k, v in pairs(Edit) do f[k] = v end
  f:OnLoad()
  local box = CreateFrame("Frame", nil, f, "WowScrollBox")
  box:SetAllPoints()
  f.ScrollBox = box
  local e = CreateFrame("EditBox", nil, box)
  f.EditBox, box.EditBox = e, e
  e.scrollable = true
  e:SetMultiLine(true)
  e:SetAutoFocus(false)
  e:SetFontObject(_G[f.fontName or "GameFontHighlight"])
  e:SetSize(100, 14)
  e:SetScript("OnEscapePressed", function() e:ClearFocus() end)
  e:SetScript("OnSizeChanged", function() box:FullUpdate() end)
  e:SetScript("OnTextChanged", function(_, user) box:FullUpdate(); f:TriggerEvent("OnTextChanged", e, user) end)
  e:SetScript("OnCursorChanged", function(_, _, y, _, h)
    if not e:HasFocus() then return end
    y = -y
    if y < box.offset then box:ScrollTo(y) elseif y + h > box.offset + box:Visible() then box:ScrollTo(y + h - box:Visible()) end
  end)
  box:SetPanExtent(40)
  box:Init(CreateScrollBoxLinearView())
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", function() if e:IsMouseEnabled() then e:SetFocus() end end)
end}
