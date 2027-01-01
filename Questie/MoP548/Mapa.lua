setfenv(1, QuestieMoPEnv.MoPDefine)
-- Mapas: Questie trabaja con los identificadores modernos (uiMapID); este cliente usa
-- mapAreaID + piso. Las tablas MoPMaps / MoPMapToUi (MapaDatos.lua) hacen de puente.
local G, env = _G, QuestieMoPEnv
local nop = function() end
local floor = math.floor
local Maps, ToUi = MoPMaps, MoPMapToUi
local ID, FLOOR, KIND, PARENT, WORLD, LEFT, RIGHT, TOP, BOTTOM, AREA = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10
local realMap = G.WorldMapFrame

UPPER_LEFT_VERTEX, LOWER_LEFT_VERTEX, UPPER_RIGHT_VERTEX, LOWER_RIGHT_VERTEX = 1, 2, 3, 4

local Vector = {}
Vector.__index = Vector
function Vector:GetXY() return self.x, self.y end
function Vector:SetXY(x, y) self.x, self.y = x, y end
function CreateVector2D(x, y) return setmetatable({x = x, y = y}, Vector) end

-------------------------------------------------------------------- mapa que muestra el cliente
local function Floor()
  local level = GetCurrentMapDungeonLevel() or 0
  if level > 0 and DungeonUsesTerrainMap and DungeonUsesTerrainMap() then level = level - 1 end
  return level
end
local function CurrentUi()
  local id = GetCurrentMapAreaID()
  local t = id and ToUi[id]
  if t then
    local f = Floor()
    return t[f] or t[f == 0 and 1 or 0] or (next(t) and t[next(t)])
  end
  local c = GetCurrentMapContinent()
  if c == 0 then return 947 elseif c == -1 then return 946 end
end

-- zona real del jugador y su posicion, sin tocar el mapa que el jugador este mirando
local playerUi, lastX, lastY, lastWorld
local names
local function UiByZoneName()
  local zone = GetRealZoneText()
  if not zone or zone == "" then return end
  if not names then
    names = {}
    for ui, m in pairs(Maps) do
      if m[KIND] == 3 or m[KIND] == 4 then
        local n = GetMapNameByID(m[ID])
        if n and (not names[n] or ui < names[n]) then names[n] = ui end
      end
    end
  end
  return names[zone]
end
local ownChange = false
local function UpdatePlayerMap()
  if not realMap:IsShown() then
    ownChange = true
    SetMapToCurrentZone()
    ownChange = false
    playerUi = CurrentUi()
  else
    playerUi = UiByZoneName() or playerUi
  end
  lastX = nil
end
local function ToWorld(m, x, y)
  return m[TOP] - (m[TOP] - m[BOTTOM]) * y, m[LEFT] - (m[LEFT] - m[RIGHT]) * x
end
local stamp, retry = -1, 0
local function PlayerWorld()
  local now = GetTime()
  if now == stamp then return lastY, lastX, lastWorld end
  stamp = now
  local x, y = GetPlayerMapPosition("player")
  if (not x or (x == 0 and y == 0)) and not realMap:IsShown() and now > retry then
    retry = now + 1
    UpdatePlayerMap()
    x, y = GetPlayerMapPosition("player")
  end
  if x and (x ~= 0 or y ~= 0) then
    local m = Maps[CurrentUi() or 0]
    -- en un mapa de continente la posicion es demasiado basta; solo sirve si no hay otra
    if m and m[LEFT] ~= m[RIGHT] and (m[KIND] ~= 2 or not lastX) then
      lastY, lastX = ToWorld(m, x, y)
      lastWorld = m[WORLD]
    end
  end
  return lastY, lastX, lastWorld
end
function UnitPosition(unit)
  if not UnitIsUnit(unit, "player") then return nil end
  local y, x, world = PlayerWorld()
  if not x then return nil, nil, nil, -1 end
  return y, x, 0, world
end
do
  local f = G.CreateFrame("Frame")
  for _, e in ipairs({"PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA"}) do f:RegisterEvent(e) end
  f:SetScript("OnEvent", UpdatePlayerMap)
end

-------------------------------------------------------------------- C_Map
local function Name(ui, m)
  if ui == 947 then return G.WORLD_MAP or "Azeroth" elseif ui == 946 then return "Cosmos" end
  return GetMapNameByID(m[ID]) or ("Mapa " .. ui)
end
local info, children = {}, nil
local function Info(ui)
  if ui == 946 then return {mapID = 946, name = "Cosmos", mapType = 0, parentMapID = 0, flags = 0} end
  if ui == 947 then return {mapID = 947, name = "Azeroth", mapType = 1, parentMapID = 946, flags = 0} end
  local m = Maps[ui]
  if not m then return nil end
  local i = info[ui]
  if not i then
    i = {mapID = ui, name = Name(ui, m), mapType = m[KIND], parentMapID = m[PARENT], flags = 0}
    info[ui] = i
  end
  return i
end
local byArea
C_Map = {
  GetMapInfo = Info,
  GetMapChildrenInfo = function(ui, kind, all)
    if not children then
      children = {[946] = {947}}
      local ids = {}
      for id in pairs(Maps) do ids[#ids + 1] = id end
      table.sort(ids)
      for _, id in ipairs(ids) do
        local p = Maps[id][PARENT]
        children[p] = children[p] or {}
        table.insert(children[p], id)
      end
    end
    local r = {}
    local function add(p)
      for _, id in ipairs(children[p] or {}) do
        local i = Info(id)
        if not kind or i.mapType == kind then r[#r + 1] = i end
        if all then add(id) end
      end
    end
    add(ui)
    return r
  end,
  GetMapGroupID = nop,
  GetMapGroupMembersInfo = nop,
  GetWorldPosFromMapPos = function(ui, v)
    local m = Maps[ui]
    if not m or m[LEFT] == m[RIGHT] then return m and m[WORLD] or nil end
    local x, y = v:GetXY()
    return m[WORLD], CreateVector2D(ToWorld(m, x, y))
  end,
  GetMapWorldSize = function(ui)
    local m = Maps[ui]
    if not m then return 0, 0 end
    return m[LEFT] - m[RIGHT], m[TOP] - m[BOTTOM]
  end,
  GetMapRectOnMap = nop,
  GetBestMapForUnit = function(unit)
    if not UnitIsUnit(unit, "player") then return nil end
    if not playerUi then UpdatePlayerMap() end
    return playerUi
  end,
  GetPlayerMapPosition = function(ui, unit)
    if not UnitIsUnit(unit, "player") then return nil end
    local m = Maps[ui]
    local y, x, world = PlayerWorld()
    if not m or not x or world ~= m[WORLD] or m[LEFT] == m[RIGHT] then return nil end
    local px, py = (m[LEFT] - x) / (m[LEFT] - m[RIGHT]), (m[TOP] - y) / (m[TOP] - m[BOTTOM])
    if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
    return CreateVector2D(px, py)
  end,
  GetAreaInfo = function(area)
    if not byArea then
      byArea = {}
      for ui, m in pairs(Maps) do
        if m[KIND] ~= 5 and m[AREA] > 0 and (not byArea[m[AREA]] or ui < byArea[m[AREA]]) then byArea[m[AREA]] = ui end
      end
    end
    local ui = byArea[area]
    return ui and GetMapNameByID(Maps[ui][ID]) or nil
  end,
}
-- mapID antiguo y piso (para TomTom y similares)
function MoPLegacyMap(ui)
  local m = Maps[ui]
  if m then return m[ID], m[FLOOR] end
end
-- este cliente no dice que zonas estan exploradas en un punto: se dan todas por vistas
C_MapExplorationInfo = {GetExploredAreaIDsAtPosition = function() return {0} end}

-------------------------------------------------------------------- ventana del mapa
MapCanvasDataProviderMixin = {}
do
  local P = MapCanvasDataProviderMixin
  function P:OnAdded(map) self.owningMap = map end
  function P:OnRemoved() self.owningMap = nil end
  function P:GetMap() return self.owningMap end
  P.RemoveAllData, P.RefreshAllData, P.OnShow, P.OnHide = nop, nop, nop, nop
  function P:OnMapChanged() self:RefreshAllData() end
end
MapCanvasPinMixin = {}
do
  local P = MapCanvasPinMixin
  function P:GetMap() return self.owningMap end
  P.UseFrameLevelType, P.SetScalingLimits, P.OnLoad, P.OnAcquired, P.OnReleased = nop, nop, nop, nop, nop
end

local canvas = G.WorldMapButton
-- Sustituto con los metodos modernos. No se anade nada al WorldMapFrame de verdad, porque
-- otros addons miran esos campos para adivinar la version del juego.
local function Proxy(real, own)
  local cache = {}
  own[0] = real[0] -- el cliente lo acepta como si fuera el marco de verdad
  return setmetatable(own, {__index = function(_, k)
    local v = real[k]
    if type(v) ~= "function" then return v end
    local w = cache[v]
    if not w then
      w = function(self, ...)
        if self == own then self = real end
        return v(self, ...)
      end
      cache[v] = w
    end
    return w
  end})
end
local providers, pins = {}, {}
local scroll = Proxy(canvas, {})
scroll.zoomLevels = {1}
function scroll:GetCanvasScale() return canvas:GetScale() end
function scroll:GetNormalizedCursorPosition()
  local x, y = GetCursorPosition()
  local s, l, t = canvas:GetEffectiveScale(), canvas:GetLeft(), canvas:GetTop()
  if not l then return 0, 0 end
  return Clamp((x / s - l) / canvas:GetWidth(), 0, 1), Clamp((t - y / s) / canvas:GetHeight(), 0, 1)
end
function scroll:HookScript(name, f)
  if canvas:GetScript(name) then canvas:HookScript(name, f) else canvas:SetScript(name, f) end
end
local map = {ScrollContainer = scroll, pinPools = {}, dataProviders = providers}
WorldMapFrame = Proxy(realMap, map)
MoPRealMap = realMap
function map:GetMapID() return CurrentUi() end
function map:SetMapID(ui)
  if ui == 947 then SetMapZoom(0) elseif ui == 946 then SetMapZoom(-1) else
    local m = Maps[ui]
    if not m then return end
    SetMapByID(m[ID])
    if m[FLOOR] > 0 then
      local f = m[FLOOR]
      if DungeonUsesTerrainMap and DungeonUsesTerrainMap() then f = f + 1 end
      SetDungeonMapLevel(f)
    end
  end
end
function map:GetCanvas() return canvas end
function map:GetCanvasContainer() return canvas end
function map:GetCanvasScale() return canvas:GetScale() end
function map:GetCanvasZoomPercent() return 0 end
function map:GetGlobalPinScale() return 1 end
function map:IsMaximized() return true end
map.OnMapChanged = nop
function map:AddDataProvider(p) providers[p] = true; p:OnAdded(map) end
function map:RemoveDataProvider(p) providers[p] = nil; p:OnRemoved(map) end
function map:AcquirePin(template, ...)
  local pin, new = self.pinPools[template]:Acquire()
  pin.pinTemplate, pin.owningMap = template, map
  pins[pin] = true
  if new then pin:OnLoad() end
  pin:Show()
  pin:OnAcquired(...)
  return pin
end
function map:HookScript(name, f)
  if realMap:GetScript(name) then realMap:HookScript(name, f) else realMap:SetScript(name, f) end
end
function HideUIPanel(f, ...) return G.HideUIPanel(f == map and realMap or f, ...) end
function ShowUIPanel(f, ...) return G.ShowUIPanel(f == map and realMap or f, ...) end
function MouseIsOver(f, ...)
  if f == map then f = realMap elseif f == scroll then f = canvas end
  return G.MouseIsOver(f, ...)
end
function GetMouseFoci()
  local f = GetMouseFocus()
  if f == canvas then f = scroll end
  return f and {f} or {}
end
function MoPUnproxy(f)
  if f == map then return realMap elseif f == scroll then return canvas end
  return f
end

-- A pantalla completa el juego esconde UIParent, y GameTooltip con el. Mientras se senala un
-- icono de ese mapa, el cuadro cuelga del mapa; al salir del icono o cerrarlo vuelve a su sitio.
local borrowed
function MoPReturnTooltip()
  if not borrowed then return end
  borrowed = nil
  local tip = G.GameTooltip
  tip:Hide()
  tip:SetParent(G.UIParent)
  tip:SetFrameStrata("TOOLTIP")
end
function MoPBorrowTooltip(tip, icon)
  if tip ~= G.GameTooltip or borrowed or icon.miniMapIcon or G.UIParent:IsVisible() or not realMap:IsVisible() then return end
  borrowed = true
  tip:Hide()
  tip:SetParent(realMap)
  tip:SetFrameStrata("TOOLTIP")
end
map:HookScript("OnHide", MoPReturnTooltip)

-- avisar solo cuando cambia de verdad el mapa mostrado
local shownUi, shownScale
local function Check()
  if not realMap:IsShown() then return end
  local ui = CurrentUi()
  if ui ~= shownUi then
    shownUi = ui
    for p in pairs(providers) do MoPSafe(p.OnMapChanged, p) end
    MoPSafe(map.OnMapChanged, map)
    EventRegistry:TriggerEvent("MapCanvas.MapSet", ui)
  end
  local s = canvas:GetScale() * 10000 + canvas:GetWidth()
  if s ~= shownScale then
    shownScale = s
    for p in pairs(pins) do
      if p.owningMap then
        if p.ApplyCurrentScale then MoPSafe(p.ApplyCurrentScale, p) end
        if p.OnCanvasSizeChanged then MoPSafe(p.OnCanvasSizeChanged, p) end
      end
    end
  end
end
do
  local f = G.CreateFrame("Frame", nil, realMap)
  f:RegisterEvent("WORLD_MAP_UPDATE")
  f:SetScript("OnEvent", function() if not ownChange then Check() end end)
  f:SetScript("OnShow", function()
    for p in pairs(providers) do MoPSafe(p.OnShow, p) end
    Check()
  end)
  local t = 0
  f:SetScript("OnUpdate", function(_, el)
    t = t + el
    if t > 0.1 then t = 0; Check() end
  end)
end

-------------------------------------------------------------------- orden de los iconos
-- El nivel de un marco es limitado en este cliente, asi que se mide desde su padre.
function MoPSetIconLevel(icon, level)
  if level then icon.mopLevel = level end
  local p = icon:GetParent()
  if p and icon.mopLevel then icon:SetFrameLevel(p:GetFrameLevel() + icon.mopLevel) end
end

-------------------------------------------------------------------- lineas
-- Dibuja un segmento recto girando la textura (este cliente no deforma los vertices).
-- x1,y1,x2,y2 en unidades de rel con la y hacia abajo; w = ancho total. La imagen lleva un margen
-- transparente (mu a los lados, mv arriba y abajo) para que no se alargue fuera del segmento.
function MoPDrawLine(tex, rel, x1, y1, x2, y2, w, mu, mv)
  mu, mv = mu or 0, mv or 0
  local dx, dy = x2 - x1, y1 - y2
  local len = math.sqrt(dx * dx + dy * dy)
  tex:ClearAllPoints()
  if len < 0.01 then tex:SetTexCoord(0, 0, 0, 0, 0, 0, 0, 0) tex:SetPoint("CENTER", rel, "TOPLEFT", x1, -y1) tex:SetSize(0.01, 0.01) return end
  local cx, cy = (x1 + x2) / 2, -(y1 + y2) / 2
  local c, s = dx / len, dy / len
  -- caja que contiene el rectangulo girado
  local bw, bh = (math.abs(len * c) + math.abs(w * s)) / 2, (math.abs(len * s) + math.abs(w * c)) / 2
  local function uv(px, py)
    -- esquina de la caja -> coordenadas de la textura (u a lo largo, v a lo ancho)
    return (px * c + py * s) / len * (1 - 2 * mu) + 0.5, 0.5 - (-px * s + py * c) / w * (1 - 2 * mv)
  end
  local ulx, uly = uv(-bw, bh)
  local llx, lly = uv(-bw, -bh)
  local urx, ury = uv(bw, bh)
  local lrx, lry = uv(bw, -bh)
  tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
  tex:SetPoint("BOTTOMLEFT", rel, "TOPLEFT", cx - bw, cy - bh)
  tex:SetPoint("TOPRIGHT", rel, "TOPLEFT", cx + bw, cy + bh)
end
function DrawLine(tex, rel, x1, y1, x2, y2, w) MoPDrawLine(tex, rel, x1, -y1, x2, -y2, w) end

-------------------------------------------------------------------- TomTom
-- TomTom de este cliente usa mapID antiguo + piso y devuelve {mapa, piso, x, y}
function MoPTomTom(ui, x, y, title)
  local id, level = MoPLegacyMap(ui)
  if not id or not TomTom then return nil end
  if TomTom.AddMFWaypoint then return TomTom:AddMFWaypoint(id, level, x, y, {title = title, crazy = true, from = "Questie"}) end
  return TomTom:AddWaypoint(x * 100, y * 100, {title = title, crazy = true, from = "Questie"})
end
