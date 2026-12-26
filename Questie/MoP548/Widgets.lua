setfenv(1, QuestieMoPEnv.MoPDefine)
local G, env = _G, QuestieMoPEnv
local function realCreate(kind, name, parent, ...)
  if parent ~= nil and MoPUnproxy then parent = MoPUnproxy(parent) end
  return G.CreateFrame(kind, name, parent, ...)
end
local nop = function() end
MoPXML = {T = {}}
MoPTemplates = {} -- plantillas modernas hechas a mano: nombre -> {kind=, native=, inh=, build=function(frame)}
local T, B = MoPXML.T, MoPTemplates

-------------------------------------------------------------------- metodos que faltan
local host = realCreate("Frame")
host:Hide()
local function Index(o) return getmetatable(o).__index end
local M = {}
for _, k in ipairs({"Frame", "Button", "CheckButton", "EditBox", "Slider", "ScrollFrame", "StatusBar", "Cooldown", "ColorSelect"}) do M[k] = Index(realCreate(k, nil, host)) end
M.GameTooltip = Index(GameTooltip)
do local e = realCreate("EditBox", nil, host) e:SetAutoFocus(false) e:Hide() end
local texture, fontString = host:CreateTexture(), host:CreateFontString()
M.Texture, M.FontString = Index(texture), Index(fontString)
local function Add(kinds, name, f)
  for k in kinds:gmatch("%a+") do
    if M[k][name] == nil then M[k][name] = f end
  end
end
local FRAMES = "Frame Button CheckButton EditBox Slider ScrollFrame StatusBar Cooldown ColorSelect GameTooltip"
local BUTTONS = "Button CheckButton"

local setTexture = M.Texture.SetTexture
Add("Texture", "SetColorTexture", function(self, r, g, b, a) setTexture(self, r, g, b, a or 1) end)
function SetAtlasOwn(self, name, useSize)
  local a = MoPAtlas[name]
  self.mopAtlas = a and name or nil
  if not a then setTexture(self, nil) return end
  setTexture(self, a[1])
  self:SetTexCoord(a[4] or 0, a[5] or 1, a[6] or 0, a[7] or 1)
  self:SetBlendMode(a[8] or "BLEND")
  self:SetVertexColor(a[9] or 1, a[10] or 1, a[11] or 1)
  if useSize == true then self:SetWidth(a[2]); self:SetHeight(a[3]) end
end
Add("Texture", "GetAtlas", function(self) return self.mopAtlas end)
Add("Texture", "GetMaskTexture", function() return nil end)
for _, n in ipairs({"AddMaskTexture", "RemoveMaskTexture", "SetMask", "SetTextureSliceMargins", "SetTextureSliceMode", "SetSnapToPixelGrid", "SetTexelSnappingBias"}) do Add("Texture", n, nop) end
Add("Texture FontString", "SetIgnoreParentScale", nop)
Add("Texture FontString", "SetIgnoreParentAlpha", nop)
Add("Texture FontString", "SetShown", function(self, s) if s then self:Show() else self:Hide() end end)
Add("Texture FontString " .. FRAMES, "SetSize", function(self, w, h) self:SetWidth(w); self:SetHeight(h) end)
Add("Texture FontString", "IsMouseOver", function(self, ...) return MouseIsOver(self, ...) end)

local measure = host:CreateFontString()
Add("FontString", "GetUnboundedStringWidth", function(self)
  local f, s, fl = self:GetFont()
  if not f then return 0 end
  measure:SetFont(f, s, fl)
  measure:SetText(self:GetText() or "")
  return measure:GetStringWidth()
end)
Add("FontString", "GetLineHeight", function(self) local _, s = self:GetFont() return s or 12 end)
Add("FontString", "SetTextScale", function(self, scale)
  local f, s, fl = self:GetFont()
  if not f then return end
  if self.mopScaledSize == nil or math.abs(self.mopScaledSize - s) > 0.6 then self.mopBaseSize = s end
  self.mopScaledSize = self.mopBaseSize * scale
  self:SetFont(f, self.mopScaledSize, fl)
end)
Add("FontString", "SetScale", function(self, scale) self:SetTextScale(scale) self.mopScale = scale end)
Add("Texture", "SetScale", function(self, scale)
  local w, h, old = self:GetWidth(), self:GetHeight(), self.mopScale or 1
  self.mopScale = scale
  if w and w > 0 then self:SetWidth(w / old * scale) self:SetHeight(h / old * scale) end
end)
Add("Texture FontString", "GetScale", function(self) return self.mopScale or 1 end)

-- textos y texturas no reciben raton en este cliente: se les pone un marco invisible encima
local MOUSE = {OnEnter = true, OnLeave = true, OnMouseDown = true, OnMouseUp = true, OnMouseWheel = true}
local function Overlay(region)
  if region.mopOverlay then return region.mopOverlay end
  local o = realCreate("Frame", nil, region:GetParent())
  o:SetAllPoints(region)
  o:SetShown(region:IsShown())
  region.mopOverlay = o
  hooksecurefunc(region, "Show", function() o:Show() end)
  hooksecurefunc(region, "Hide", function() o:Hide() end)
  hooksecurefunc(region, "SetShown", function(_, s) if s then o:Show() else o:Hide() end end)
  if region.SetParent then hooksecurefunc(region, "SetParent", function(_, p) o:SetParent(p); o:SetAllPoints(region) end) end
  return o
end
-- los tooltips solo aceptan marcos como dueno; para un texto se usa su marco invisible
function MoPOwner(o)
  if type(o) == "table" and o.IsObjectType and (o:IsObjectType("FontString") or o:IsObjectType("Texture")) then return Overlay(o) end
  return o
end
Add("Texture FontString", "SetScript", function(self, name, f)
  local o = Overlay(self)
  if MOUSE[name] and f then o:EnableMouse(true) end
  if name == "OnMouseWheel" then o:EnableMouseWheel(f ~= nil) end
  o:SetScript(name, f and function(_, ...) return f(self, ...) end or nil)
end)
Add("Texture FontString", "HookScript", function(self, name, f)
  local o = Overlay(self)
  if MOUSE[name] then o:EnableMouse(true) end
  o:HookScript(name, function(_, ...) return f(self, ...) end)
end)
Add("Texture FontString", "EnableMouse", function(self, v) Overlay(self):EnableMouse(v) end)

ButtonAtlasOwn = {}
for _, w in ipairs({"Normal", "Highlight", "Pushed", "Disabled"}) do
  Add(BUTTONS, "Clear" .. w .. "Texture", function(self)
    local t = self["Get" .. w .. "Texture"](self)
    if t then setTexture(t, nil) end
    self["Set" .. w .. "Texture"](self, "")
  end)
  ButtonAtlasOwn[w] = function(self, name, mode)
    local a = MoPAtlas[name]
    if not a then return end
    self["Set" .. w .. "Texture"](self, a[1])
    local t = self["Get" .. w .. "Texture"](self)
    if t then
      t:SetTexCoord(a[4] or 0, a[5] or 1, a[6] or 0, a[7] or 1)
      t:SetVertexColor(a[9] or 1, a[10] or 1, a[11] or 1)
      t:SetBlendMode(mode or a[8] or (w == "Highlight" and "ADD" or "BLEND"))
    end
  end
end
for _, n in ipairs({"SetIgnoreParentScale", "SetIgnoreParentAlpha", "SetFlattensRenderLayers", "SetMotionScriptsWhileDisabled", "SetFixedFrameStrata", "SetFixedFrameLevel", "SetClipsChildren", "DesaturateHierarchy"}) do Add(FRAMES, n, nop) end
Add(FRAMES, "SetResizeBounds", function(self, a, b, c, d) self:SetMinResize(a, b); if c then self:SetMaxResize(c, d) end end)
Add(FRAMES, "IsMouseOver", function(self, ...) return MouseIsOver(self, ...) end)
Add("EditBox", "ClearHighlightText", function(self) self:HighlightText(0, 0) end)
Add("EditBox", "ClearText", function(self) self:SetText("") end)
Add("Cooldown", "Clear", function(self) self:SetCooldown(0, 0); self:Hide() end)
for _, n in ipairs({"SetDrawEdge", "SetDrawSwipe", "SetDrawBling", "SetHideCountdownNumbers", "SetEdgeTexture", "SetSwipeColor"}) do Add("Cooldown", n, nop) end
Add("ColorSelect", "SetupColorPickerAndShow", function(_, info) OpenColorPicker(info) end)
Add("Texture", "SetDesaturation", function(self, v) self:SetDesaturated(v and v > 0) end)
Add("FontString", "SetFontHeight", function(self, h) local f, _, fl = self:GetFont() if f then self:SetFont(f, h, fl) end end)
if not G.GameFontNormalMed1 then
  local f = CreateFont("GameFontNormalMed1")
  f:CopyFontObject(GameFontNormal)
  local p, _, fl = GameFontNormal:GetFont()
  f:SetFont(p, 13, fl)
end

-- otros addons pueden haber definido ya SetAtlas con su propia tabla: se consulta la nuestra primero
do
  local function Wrap(m, name, mine, hasMode)
    local prev = m[name]
    m[name] = function(self, atlas, ...)
      if MoPAtlas[atlas] or not prev then return mine(self, atlas, ...) end
      return prev(self, atlas, ...)
    end
  end
  Wrap(M.Texture, "SetAtlas", SetAtlasOwn)
  for _, k in ipairs({"Button", "CheckButton"}) do for w, f in pairs(ButtonAtlasOwn) do Wrap(M[k], "Set" .. w .. "Atlas", f) end end
end
-- mascaras: aqui no existen; se entrega una textura escondida para que el codigo siga
Add(FRAMES, "CreateMaskTexture", function(self) local t = self:CreateTexture(nil, "BACKGROUND") t:Hide() t.Show = nop return t end)
Add("Texture", "SetVertexOffset", nop)
Add(FRAMES, "ShouldButtonPassThrough", function() return true end)
Add(FRAMES, "SetPassThroughButtons", nop)
Add(FRAMES, "SetPropagateMouseMotion", nop)
Add(FRAMES, "SetPropagateMouseClicks", nop)
Add(FRAMES, "IsMouseMotionFocus", function(self) return GetMouseFocus() == self end)
Add("FontString", "CalculateScreenAreaFromCharacterSpan", nop)
Add("FontString", "GetWrappedWidth", function(self) return self:GetWidth() end)
Add("FontString", "GetNumLines", function(self)
  local _, size = self:GetFont()
  local t = self:GetText()
  if not t or t == "" or not size then return 0 end
  local h = size + (self:GetSpacing() or 0)
  return math.max(1, math.floor((self:GetStringHeight() or h) / h + 0.5))
end)
Add("ColorSelect", "GetColorAlpha", function(self) return self.hasOpacity and OpacitySliderFrame and OpacitySliderFrame:GetValue() or 0 end)
Add("ColorSelect", "GetPreviousValues", function(self)
  local p = self.previousValues or {}
  return p.r or 1, p.g or 1, p.b or 1, p.opacity or 0
end)
do
  local ok, m = pcall(realCreate, "PlayerModel", nil, host)
  if ok then
    M.PlayerModel = Index(m)
    Add("PlayerModel", "GetModelFileID", function(self) local f = self.GetModel and self:GetModel() if type(f) == "string" and f ~= "" then return f end end)
  end
end
do
  local file = GameFontNormal:GetFont()
  for name, d in pairs({Game10Font_o1 = {10, "OUTLINE"}, Game13Font = {13, ""}}) do
    if not G[name] then
      local f = CreateFont(name)
      f:SetFont(file, d[1], d[2])
      f:SetTextColor(1, 1, 1)
    end
  end
end

-------------------------------------------------------------------- animaciones de transparencia
local driver = realCreate("Frame")
driver:Hide()
local playing = {}
driver:SetScript("OnUpdate", function(self, el)
  if next(playing) == nil then self:Hide() return end
  for g in pairs(playing) do g:Step(el) end
end)
local AG, AA = {}, {}
AG.__index, AA.__index = AG, AA
for _, n in ipairs({"SetSmoothing", "SetScript", "SetStartDelay", "SetEndDelay"}) do AA[n] = nop end
function AA:SetFromAlpha(v) self.from = v end
function AA:SetToAlpha(v) self.to = v end
function AA:SetDuration(v) self.dur = v end
function AA:SetOrder(v) self.order = v end
function AA:SetTarget(t) self.target = t end
function AG:CreateAnimation() local a = setmetatable({from = 1, to = 1, dur = 0, order = 1, target = self.owner}, AA) self.anims[#self.anims + 1] = a return a end
function AG:SetLooping(v) self.loop = v end
function AG:SetToFinalAlpha(v) self.final = v end
AG.SetScript = nop
AG.HookScript = nop
function AG:IsPlaying() return playing[self] ~= nil end
function AG:Play()
  if playing[self] then return end
  self.time, self.orig = 0, {}
  for _, a in ipairs(self.anims) do if self.orig[a.target] == nil then self.orig[a.target] = a.target:GetAlpha() end end
  playing[self] = true
  driver:Show()
end
AG.Restart = function(self) self:Stop(); self:Play() end
function AG:Stop()
  if not playing[self] then return end
  playing[self] = nil
  for t, a in pairs(self.orig) do t:SetAlpha(a) end
end
function AG:Finish() self:Stop() end
function AG:Step(el)
  self.time = self.time + el
  local dur, last = {}, 0
  for _, a in ipairs(self.anims) do dur[a.order] = math.max(dur[a.order] or 0, a.dur); last = math.max(last, a.order) end
  local total = 0
  for i = 1, last do total = total + (dur[i] or 0) end
  if total <= 0 then self:Stop() return end
  if self.time >= total then
    if self.loop == "REPEAT" then self.time = self.time % total
    else
      self:Stop()
      if self.final then for _, a in ipairs(self.anims) do a.target:SetAlpha(a.to) end end
      return
    end
  end
  local at, order = self.time, 1
  while order < last and at >= (dur[order] or 0) do at = at - (dur[order] or 0); order = order + 1 end
  for _, a in ipairs(self.anims) do
    if a.order == order then
      local p = a.dur > 0 and math.min(1, at / a.dur) or 1
      p = 0.5 - 0.5 * math.cos(p * math.pi)
      a.target:SetAlpha(a.from + (a.to - a.from) * p)
    end
  end
end

-------------------------------------------------------------------- avisos del juego que no existian
local emu = {}
local EMULATED = {}
for _, e in ipairs({"PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "ITEM_DATA_LOAD_RESULT", "CURSOR_CHANGED", "BAG_CONTAINER_UPDATE", "GLOBAL_MOUSE_DOWN", "GLOBAL_MOUSE_UP", "NEW_MOUNT_ADDED", "QUEST_REMOVED", "QUEST_TURNED_IN", "GROUP_LEFT", "NEW_RECIPE_LEARNED"}) do EMULATED[e] = true end
local ABSENT = {}
for e in ([[AUCTION_HOUSE_AUCTIONS_EXPIRED AUCTION_HOUSE_AUCTION_CREATED AUCTION_HOUSE_PURCHASE_COMPLETED AUCTION_CANCELED AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION
AUCTION_HOUSE_THROTTLED_SYSTEM_READY ACCOUNT_MONEY BANK_TABS_CHANGED BANK_TAB_SETTINGS_UPDATED CHALLENGE_MODE_START COMMODITY_PURCHASE_SUCCEEDED CURRENCY_TRANSFER_FAILED
CURRENCY_TRANSFER_LOG_UPDATE ENGRAVING_MODE_CHANGED HOUSE_DECOR_ADDED_TO_CHEST ITEM_CHANGED NEW_PET_ADDED NEW_TOY_ADDED OWNED_AUCTIONS_UPDATED PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED
CHALLENGE_MODE_RESET INPUT_DEVICE_INTERFACE_TRANSITION MAP_EXPLORATION_UPDATED NAME_PLATE_UNIT_ADDED NAME_PLATE_UNIT_REMOVED SUPER_TRACKING_CHANGED TRACKED_ACHIEVEMENT_LIST_CHANGED TRACKED_RECIPE_UPDATE UPDATE_ALL_UI_WIDGETS QUEST_WATCH_LIST_CHANGED
RUNE_UPDATED TRADE_SKILL_ITEM_CRAFTED_RESULT TRANSMOG_COLLECTION_SOURCE_ADDED]]):gmatch("%S+") do ABSENT[e] = true end
function MoPEventSupported(e) return not ABSENT[e] end
function MoPFireEvent(event, ...)
  local reg = emu[event]
  if not reg then return end
  local l = {}
  for f in pairs(reg) do l[#l + 1] = f end
  for i = 1, #l do
    if reg[l[i]] then
      local h = l[i]:GetScript("OnEvent")
      if h then MoPSafe(h, l[i], event, ...) end
    end
  end
end
local mouse = realCreate("Frame")
mouse:Hide()
do
  local names, down = {"LeftButton", "RightButton", "MiddleButton", "Button4", "Button5"}, {}
  mouse:SetScript("OnShow", function() for _, n in ipairs(names) do down[n] = IsMouseButtonDown(n) and true or false end end)
  mouse:SetScript("OnUpdate", function()
    for _, n in ipairs(names) do
      local d = IsMouseButtonDown(n) and true or false
      if d ~= down[n] then
        down[n] = d
        MoPFireEvent(d and "GLOBAL_MOUSE_DOWN" or "GLOBAL_MOUSE_UP", n)
      end
    end
  end)
end
local function MouseNeeded()
  local need = emu.GLOBAL_MOUSE_DOWN and next(emu.GLOBAL_MOUSE_DOWN) or emu.GLOBAL_MOUSE_UP and next(emu.GLOBAL_MOUSE_UP)
  if need then mouse:Show() else mouse:Hide() end
end
local O = {} -- sustituciones por marco
function O:RegisterEvent(event)
  if ABSENT[event] then return false end
  if EMULATED[event] then
    emu[event] = emu[event] or {}
    emu[event][self] = true
    if event:find("^GLOBAL_") then MouseNeeded() end
    return true
  end
  return M.Frame.RegisterEvent(self, event)
end
function O:RegisterUnitEvent(event, ...) return M.Frame.RegisterUnitEvent(self, event, ...) end
function O:UnregisterEvent(event)
  if ABSENT[event] then return end
  if EMULATED[event] then
    if emu[event] then emu[event][self] = nil end
    if event:find("^GLOBAL_") then MouseNeeded() end
    return
  end
  return M.Frame.UnregisterEvent(self, event)
end
function O:UnregisterAllEvents()
  for _, r in pairs(emu) do r[self] = nil end
  MouseNeeded()
  return M.Frame.UnregisterAllEvents(self)
end
function O:IsEventRegistered(event)
  if EMULATED[event] then return emu[event] ~= nil and emu[event][self] == true end
  return M.Frame.IsEventRegistered(self, event)
end
local MS = {OnEnter = 1, OnLeave = 1, OnMouseDown = 1, OnMouseUp = 1, OnDragStart = 1, OnReceiveDrag = 1}
local function Enable(self, name, f)
  if not f then
    if (name == "OnKeyDown" or name == "OnKeyUp") and self:GetObjectType() ~= "EditBox" then self:EnableKeyboard(false) end
    return
  end
  if MS[name] then self:EnableMouse(true)
  elseif name == "OnMouseWheel" then self:EnableMouseWheel(true)
  elseif (name == "OnKeyDown" or name == "OnKeyUp") and self:GetObjectType() ~= "EditBox" then
    self:EnableKeyboard(true)
    self:SetPropagateKeyboardInput(true)
  end
end
function O:SetScript(name, f)
  getmetatable(self).__index.SetScript(self, name, f)
  Enable(self, name, f)
end
function O:HookScript(name, f)
  if self:GetScript(name) then getmetatable(self).__index.HookScript(self, name, f) else getmetatable(self).__index.SetScript(self, name, f) end
  Enable(self, name, f)
end
function O:SetParent(p, ...)
  if MoPUnproxy then p = MoPUnproxy(p) end
  return getmetatable(self).__index.SetParent(self, p, ...)
end
function O:SetPoint(a, r, ...)
  if r ~= nil and MoPUnproxy then r = MoPUnproxy(r) end
  if r == nil and select("#", ...) == 0 then return getmetatable(self).__index.SetPoint(self, a) end
  return getmetatable(self).__index.SetPoint(self, a, r, ...)
end
function O:CreateAnimationGroup() return setmetatable({owner = self, anims = {}}, AG) end


-------------------------------------------------------------------- construccion desde plantillas
local serial = 0
local function NewName() serial = serial + 1 return "QuestieMoPFrame" .. serial end
local function Prepare(f)
  for k, v in pairs(O) do f[k] = v end
  return f
end
MoPPrepare = Prepare

local function Resolve(name, defs, native)
  local t, b = T[name], B[name]
  if t then
    if t.inh then for _, n in ipairs(t.inh) do Resolve(n, defs, native) end end
    defs[#defs + 1] = t
  elseif b then
    if b.inh then for _, n in ipairs(b.inh) do Resolve(n, defs, native) end end
    if b.native then native[#native + 1] = b.native end
    defs[#defs + 1] = b
  else
    native[#native + 1] = name
  end
end
C_XMLUtil = {GetTemplateInfo = function(name)
  if T[name] or B[name] then return {type = (T[name] or B[name]).t or B[name].kind or "Frame", width = 0, height = 0} end
  if name == "BackpackTokenTemplate" then return {type = "Button", width = 50, height = 12} end
end}
function DoesTemplateExist(name) return T[name] ~= nil or B[name] ~= nil end

local KIND = {EventFrame = "Frame", DropdownButton = "Button", ItemButton = "Button", ModelScene = "Frame"}
local function Text(s) local v = _G[s] if type(v) == "string" then return v end return s end
local function Relative(frame, key)
  if key == nil then return frame:GetParent() end
  if key:sub(1, 1) == "@" then
    local n = key:sub(2)
    if n:find("%$parent") then n = n:gsub("%$parent", function() return frame:GetParent():GetName() or "" end) end
    return _G[n]
  end
  local r = frame
  for part in key:gmatch("[^%.]+") do
    if part == "$parent" then r = r:GetParent() else r = r[part] end
    if r == nil then error("ancla sin resolver: " .. key) end
  end
  return r
end
local function Anchors(f, an)
  for _, p in ipairs(an) do f:SetPoint(p[1], Relative(f, p[2]), p[3] or p[1], p[4], p[5]) end
end
local function Size(f, sz)
  if sz[1] then f:SetWidth(sz[1]) end
  if sz[2] then f:SetHeight(sz[2]) end
end
local function Key(f, parent, d)
  if d.pk then parent[d.pk] = f end
  if d.pa then parent[d.pa] = parent[d.pa] or {}; table.insert(parent[d.pa], f) end
end
local REGION = {
  file = function(r, v) r:SetTexture(v) end, atlas = function(r, v) r:SetAtlas(v) end, alpha = function(r, v) r:SetAlpha(v) end,
  alphaMode = function(r, v) r:SetBlendMode(v) end, justifyH = function(r, v) r:SetJustifyH(v) end, justifyV = function(r, v) r:SetJustifyV(v) end,
  nonspacewrap = function(r, v) r:SetNonSpaceWrap(v) end, setAllPoints = function(r) r:SetAllPoints() end, hidden = function(r, v) if v then r:Hide() end end,
  enableMouse = function(r, v) r:EnableMouse(v) end,
  wordwrap = function(r, v) r:SetWordWrap(v) end, maxLines = function(r, v) r:SetMaxLines(v) end, scale = nop, useAtlasSize = nop,
}
local function Region(parent, layer, sub, d)
  local r
  if d.t == "FontString" then
    r = parent:CreateFontString(nil, layer, d.inh and d.inh[1])
    if not d.inh then r:SetFontObject(GameFontNormal) end
  else
    r = parent:CreateTexture(nil, layer, d.inh and d.inh[1], sub)
  end
  Key(r, parent, d)
  if d.kv then for _, k in ipairs(d.kv) do r[k[1]] = k[2] end end
  if d.a then for _, a in ipairs(d.a) do (REGION[a[1]] or error("atributo " .. a[1]))(r, a[2]) end end
  if d.sz then Size(r, d.sz) end
  if d.an then Anchors(r, d.an) elseif d.t ~= "FontString" then r:SetAllPoints() end
  if d.text then r:SetText(Text(d.text)) end
  return r
end
local ATTR = {
  topLevel = function(f, v) f:SetToplevel(v) end, enableMouse = function(f, v) f:EnableMouse(v) end, clampedToScreen = function(f, v) f:SetClampedToScreen(v) end,
  frameLevel = function(f, v) f:SetFrameLevel(v) end, frameStrata = function(f, v) f:SetFrameStrata(v) end, scale = function(f, v) f:SetScale(v) end,
  registerForClicks = function(f, v) f:RegisterForClicks(strsplit(",", (v:gsub("%s", "")))) end, letters = function(f, v) f:SetMaxLetters(v) end,
  autoFocus = function(f, v) f:SetAutoFocus(v) end, setAllPoints = function(f, v) if v then f:SetAllPoints() end end, movable = function(f, v) f:SetMovable(v) end,
  id = function(f, v) f:SetID(v) end, alpha = function(f, v) f:SetAlpha(v) end, multiLine = function(f, v) f:SetMultiLine(v) end,
  hidden = nop, motionScriptsWhileDisabled = nop, useParentLevel = function(f, v) if v then f:SetFrameLevel(f:GetParent():GetFrameLevel()) end end,
}
ATTR.toplevel = ATTR.topLevel

local Make
local function Apply(f, d)
  if d.build then d.build(f) return end
  if d.a then for _, a in ipairs(d.a) do (ATTR[a[1]] or error("atributo " .. a[1]))(f, a[2]) end end
  if d.sz then Size(f, d.sz) end
  if d.an then Anchors(f, d.an) end
  if d.nfont then f:SetNormalFontObject(_G[d.nfont]) end
  for _, w in ipairs({"NormalTexture", "HighlightTexture", "PushedTexture"}) do
    local t = d[w]
    if t then
      f["Set" .. w](f, t[1])
      if t[2] and f["Get" .. w](f) then f["Get" .. w](f):SetBlendMode(t[2]) end
    end
  end
  if d.ly then for _, l in ipairs(d.ly) do for i = 3, #l do Region(f, l[1], l[2], l[i]) end end end
  if d.fr then
    for _, c in ipairs(d.fr) do
      local own = c
      local name = c.name and c.name:gsub("%$parent", function() return f:GetName() or "" end)
      Make(c.t, name, f, c.inh, own)
    end
  end
  if d.text then f:SetText(Text(d.text)) end
end

function Make(kind, name, parent, inherits, own, id)
  local defs, native = {}, {}
  if inherits then for _, n in ipairs(inherits) do Resolve(n, defs, native) end end
  if own then defs[#defs + 1] = own end
  local shown, real = true, KIND[kind] or kind
  for _, d in ipairs(defs) do
    if d.kind then real = d.kind end
    if d.a then for _, a in ipairs(d.a) do
      if a[1] == "hidden" then shown = not a[2] elseif a[1] == "motionScriptsWhileDisabled" and a[2] then native[#native + 1] = "QuestieMoPMotionTemplate" end
    end end
  end
  local isItem = kind == "ItemButton" and not tContains(native, "ItemButtonTemplate") and not tContains(native, "ContainerFrameItemButtonTemplate")
  if isItem then table.insert(native, 1, "ItemButtonTemplate") end
  if #native > 0 and not name then name = NewName() end
  local f
  if #native > 0 then f = realCreate(real, name, parent, table.concat(native, ",")) else f = realCreate(real, name, parent) end
  if id then f:SetID(id) end
  Prepare(f)
  if kind == "DropdownButton" then MoPSetupDropdown(f) end
  if #defs > 0 and not f:IsShown() then shown = false end
  if #defs > 0 then
    f:Hide()
    f.Show = function() shown = true end
    f.Hide = function() shown = false end
    f.SetShown = function(_, s) shown = s and true or false end
    f.IsShown = function() return shown end
  end
  if parent then for _, d in ipairs(defs) do if not d.build then Key(f, parent, d) end end end
  for _, n in ipairs(native) do if MoPNativeFix[n] then MoPNativeFix[n](f) end end
  for _, d in ipairs(defs) do
    if d.mixin then for _, m in ipairs(d.mixin) do Mixin(f, _G[m] or env[m] or error("falta " .. m)) end end
    if d.kv then for _, k in ipairs(d.kv) do if k[3] then f[k[1]] = env[k[2]] else f[k[1]] = k[2] end end end
  end
  for _, d in ipairs(defs) do Apply(f, d) end
  -- guiones: la plantilla derivada sustituye a la base salvo que pida encadenarse
  local sc, order = {}, {}
  for _, d in ipairs(defs) do
    if d.sc then
      for _, s in ipairs(d.sc) do
        local n = s[1]
        local fn = s.f or s.g and env[s.g] or s.m and f[s.m]
        if fn then
          local prev = sc[n]
          if prev == nil then order[#order + 1] = n end
          if s.inh and n ~= "OnLoad" and prev == nil and f:GetScript(n) then prev = f:GetScript(n) end
          if s.inh and prev then
            local a, b = fn, prev
            if s.inh == "append" then a, b = prev, fn end
            sc[n] = function(...) a(...) b(...) end
          else sc[n] = fn end
        end
      end
    end
  end
  for _, n in ipairs(order) do if n ~= "OnLoad" then f:SetScript(n, sc[n]) end end
  if sc.OnLoad then MoPSafe(sc.OnLoad, f) end
  if #defs > 0 then
    f.Show, f.Hide, f.SetShown, f.IsShown = nil, nil, nil, nil
    if shown then f:Show() end
  end
  return f
end

function CreateFrame(kind, name, parent, templates, id)
  if templates == nil or templates == "" then
    if KIND[kind] == nil then
      local f = Prepare(realCreate(kind, name, parent))
      if id then f:SetID(id) end
      return f
    end
    return Make(kind, name, parent, nil, nil, id)
  end
  local l = {}
  for n in templates:gmatch("[^,%s]+") do l[#l + 1] = n end
  return Make(kind, name, parent, l, nil, id)
end
