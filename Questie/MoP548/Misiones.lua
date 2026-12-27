setfenv(1, QuestieMoPEnv.MoPDefine)
-- Misiones, criaturas, objetos y calendario con la forma que espera Questie.
local G, env = _G, QuestieMoPEnv
local nop = function() end
local tonumber, floor = tonumber, math.floor

-------------------------------------------------------------------- identificadores de criaturas
-- 5.4.8: 0xF13 + 0 + id(4+) + spawn. Se convierte a "Creature-0-0-0-0-<id>-<spawn>".
local KIND = {["3"] = "Creature", ["5"] = "Vehicle", ["1"] = "GameObject", ["4"] = "Pet"}
local cache = setmetatable({}, {__mode = "kv"})
local function Guid(g)
  if type(g) ~= "string" or g:sub(1, 2) ~= "0x" then return g end
  local r = cache[g]
  if r then return r end
  local k = g:sub(3, 4) == "F1" and KIND[g:sub(5, 5)]
  if k then
    r = ("%s-0-0-0-0-%d-%s"):format(k, tonumber(g:sub(6, 10), 16) or 0, g:sub(11))
  else
    r = ("Player-%s-%s"):format(g:sub(3, 10), g:sub(11))
  end
  cache[g] = r
  return r
end
MoPGuid = Guid
function UnitGUID(unit) return Guid(G.UnitGUID(unit)) end
function UnitNameUnmodified(unit) return UnitName(unit) end
function UnitAura(...)
  local name, _, icon, count, kind, dur, exp, src, steal, consol, id = G.UnitAura(...)
  return name, icon, count, kind, dur, exp, src, steal, consol, id
end
function GetClassColor(class)
  local c = RAID_CLASS_COLORS[class or ""]
  if not c then return 1, 1, 1, "ffffffff" end
  return c.r, c.g, c.b, c.colorStr or ("ff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255)
end

-------------------------------------------------------------------- registro de misiones
function GetQuestLogTitle(i)
  local title, level, tag, _, header, collapsed, complete, daily, id, start, display = G.GetQuestLogTitle(i)
  if not title then return nil end
  header = header and true or false
  if complete == 0 then complete = nil end
  return title, level, tag, header, collapsed and true or false, complete, daily and 2 or 1, header and 0 or id, start, display
end
function GetQuestIDFromLogIndex(i) return (select(8, GetQuestLogTitle(i))) end
function GetQuestLogIndexByID(id)
  local i = id and G.GetQuestLogIndexByID(id)
  return i or 0
end
local function Objectives(id)
  local index = GetQuestLogIndexByID(id)
  if index == 0 then return nil end
  local r = {}
  for i = 1, GetNumQuestLeaderBoards(index) or 0 do
    local text, kind, done = GetQuestLogLeaderBoard(i, index)
    text = text or ""
    done = done and true or false
    -- "Lobo muerto: 3/8" (tambien "3/8 Lobos")
    local have, need = text:match(":%s*(%d+)%s*/%s*(%d+)%s*$")
    if not have then have, need = text:match("^%s*(%d+)%s*/%s*(%d+)") end
    if kind == "reputation" then have, need = nil, nil end
    have, need = tonumber(have), tonumber(need)
    if not need or need == 0 then need = 1; have = done and 1 or 0 end
    r[i] = {text = text, type = kind, finished = done, numFulfilled = have, numRequired = need}
  end
  return r
end
C_QuestLog = {
  GetQuestObjectives = Objectives,
  GetMaxNumQuestsCanAccept = function() return MAX_QUESTLOG_QUESTS or 25 end,
  IsQuestFlaggedCompleted = function(id) return id ~= nil and IsQuestFlaggedCompleted(id) and true or false end,
  IsOnQuest = function(id) return GetQuestLogIndexByID(id) ~= 0 end,
  GetQuestInfo = function(id) return (GetQuestLogTitle(GetQuestLogIndexByID(id))) end,
}
function HaveQuestData() return true end
-- etiquetas: el registro solo da el texto; se traduce al numero que usa Questie
local TAGS = {[1] = "GROUP", [41] = "PVP", [62] = "RAID", [81] = "DUNGEON_DIFFICULTY1", [83] = "ITEM_QUALITY5_DESC", [85] = "DUNGEON_DIFFICULTY2"}
local byText
function GetQuestTagInfo(id)
  local tag = select(3, GetQuestLogTitle(GetQuestLogIndexByID(id)))
  if not tag or tag == "" then return nil end
  if not byText then
    byText = {}
    for n, k in pairs(TAGS) do if G[k] then byText[G[k]] = n end end
    if G.ELITE then byText[G.ELITE] = 1 end
    if G.LFG_TYPE_DUNGEON then byText[G.LFG_TYPE_DUNGEON] = 81 end
    if G.LFG_TYPE_RAID then byText[G.LFG_TYPE_RAID] = 62 end
    if G.LFG_TYPE_HEROIC_DUNGEON then byText[G.LFG_TYPE_HEROIC_DUNGEON] = 85 end
  end
  local n = byText[tag]
  if not n then return nil end
  return n, tag
end
function GetNumQuestLogRewards(id)
  if id == nil then return G.GetNumQuestLogRewards() end
  return 0
end
function GetQuestLogRewardInfo(i, id)
  if id ~= nil and (not i or i < 1) then return nil end
  return G.GetQuestLogRewardInfo(i)
end
function GetAvailableQuestInfo(i)
  local trivial, daily, repeatable, legendary = G.GetAvailableQuestInfo(i)
  return trivial, daily and 2 or 1, repeatable, legendary, 0
end

-- Ultimas incidencias, en QuestieConfig.global.mopLog, para poder averiguar que ha fallado
do
  local early = {}
  function MoPNote(text)
    local Q = env.Questie
    local list = Q and Q.db and Q.db.global
    if list then
      list.mopLog = list.mopLog or {}
      list = list.mopLog
      for _, t in ipairs(early) do list[#list + 1] = t end
      early = {}
    else
      list = early
    end
    list[#list + 1] = date("%d/%m %H:%M:%S ") .. tostring(text):sub(1, 300)
    while #list > 40 do table.remove(list, 1) end
  end
end

-- Avisos que este cliente no da: mision retirada del registro y mision entregada.
do
  local known, turning = nil, {}
  local function Scan()
    local now, n = {}, 0
    for i = 1, (GetNumQuestLogEntries()) do
      local title, _, _, header, _, _, _, id = GetQuestLogTitle(i)
      if title and not header and id and id > 0 then now[id] = true; n = n + 1 end
    end
    -- una cabecera plegada esconde sus misiones: en ese caso no se saca ninguna conclusion
    local _, total = GetNumQuestLogEntries()
    return now, total == nil or total == n
  end
  local f = G.CreateFrame("Frame")
  for _, e in ipairs({"QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "PLAYER_ENTERING_WORLD"}) do f:RegisterEvent(e) end
  local function Check(event, id)
    if event == "QUEST_ACCEPTED" then
      if known and id then known[id] = true end
      return
    end
    local now, whole = Scan()
    if not known then
      if next(now) or event == "QUEST_LOG_UPDATE" then known = now end
      return
    end
    for q in pairs(known) do
      if not now[q] and (whole or GetQuestLogIndexByID(q) == 0) then
        known[q] = nil
        MoPNote(("retirada %d, entregada=%s, hecha=%s"):format(q, tostring(turning[q] ~= nil), tostring(IsQuestFlaggedCompleted(q) and true or false)))
        if turning[q] and GetTime() - turning[q].at < 15 then
          MoPFireEvent("QUEST_TURNED_IN", q, turning[q].xp, turning[q].money)
        end
        turning[q] = nil
        MoPFireEvent("QUEST_REMOVED", q)
      end
    end
    for q in pairs(now) do known[q] = true end
  end
  f:SetScript("OnEvent", function(_, event, _, id) Check(event, id) end)

  -- Repaso cada 2 segundos, por si algun aviso no llega o su receptor falla: lo que Questie tiene
  -- como activo y ya no esta en el registro se retira, y los cambios de los objetivos se releen.
  local Active, Handler, Available, Icons, lastText
  local missing = {}
  local function Gone(q, now, whole) return not now[q] and (whole or GetQuestLogIndexByID(q) == 0) end
  local function HasOldIcon(names)
    for _, name in pairs(names) do
      local data = _G[name] and _G[name].data
      if data and data.Type ~= "available" and not (data.ObjectiveData and data.ObjectiveData.IsPartyObjective) then return true end
    end
    return false
  end
  local function Clear(q)
    local done = IsQuestFlaggedCompleted(q) and true or false
    MoPNote(("repaso: %d seguia en Questie, hecha=%s"):format(q, tostring(done)))
    if Active.Get(q) then
      if done then
        MoPSafe(Handler.QuestTurnedIn, q)
      else
        MoPSafe(function() QuestieLoader:ImportModule("QuestLifecycle"):AbandonQuest(q) end)
        MoPSafe(QuestieLoader:ImportModule("QuestLogCache").RemoveQuest, q)
      end
      Active.Remove(q)
    end
    if done and Questie.db.char.complete[q] == nil then Questie.db.char.complete[q] = true end
    Available.RemoveQuest(q, function() Available.CalculateAndDrawAll() end)
  end
  local function LogText()
    local t = {}
    for i = 1, (GetNumQuestLogEntries()) do
      local title, _, _, header, _, complete, _, id = GetQuestLogTitle(i)
      if title and not header then
        t[#t + 1] = id .. ":" .. tostring(complete)
        for n = 1, GetNumQuestLeaderBoards(i) or 0 do
          local text, _, done = GetQuestLogLeaderBoard(n, i)
          t[#t + 1] = tostring(text) .. tostring(done)
        end
      end
    end
    return table.concat(t, "|")
  end
  local function Review()
    if not (Questie and Questie.started) then return end
    if not Active then
      Active = QuestieLoader:ImportModule("ActiveQuests")
      Handler = QuestieLoader:ImportModule("QuestEventHandler")
      Available = QuestieLoader:ImportModule("AvailableQuests")
      Icons = QuestieLoader:ImportModule("QuestieMap")
    end
    Check("REPASO")
    local now, whole = Scan()
    local suspects = {}
    for q in Active.Iterate() do
      if Gone(q, now, whole) then suspects[q] = true end
    end
    for q, names in pairs(Icons.questIdFrames) do
      if not now[q] and HasOldIcon(names) and Gone(q, now, whole) then suspects[q] = true end
    end
    for q in pairs(missing) do if not suspects[q] then missing[q] = nil end end
    for q in pairs(suspects) do
      missing[q] = (missing[q] or 0) + 1
      if missing[q] >= 3 then missing[q] = nil; Clear(q) end
    end
    local text = LogText()
    if text ~= lastText then
      if lastText then
        Handler.UnitQuestLogChanged("player")
        Handler.QuestLogUpdate()
      end
      lastText = text
    end
  end
  local wait = 0
  f:SetScript("OnUpdate", function(_, elapsed)
    wait = wait + elapsed
    if wait < 2 then return end
    wait = 0
    MoPSafe(Review)
  end)
  hooksecurefunc(G, "GetQuestReward", function()
    local id = GetQuestID()
    if not id or id == 0 then return end
    turning[id] = {at = GetTime(), xp = GetRewardXP and GetRewardXP() or 0, money = GetRewardMoney and GetRewardMoney() or 0}
    -- las misiones que se entregan sin pasar por el registro no desaparecen de el
    if GetQuestLogIndexByID(id) == 0 then
      C_Timer.After(1, function()
        if turning[id] and IsQuestFlaggedCompleted(id) then
          MoPFireEvent("QUEST_TURNED_IN", id, turning[id].xp, turning[id].money)
          turning[id] = nil
        end
      end)
    end
  end)
end
-- grupo
do
  local inGroup = false
  local f = G.CreateFrame("Frame")
  f:RegisterEvent("GROUP_ROSTER_UPDATE")
  f:RegisterEvent("PLAYER_ENTERING_WORLD")
  f:SetScript("OnEvent", function()
    local now = IsInGroup() and true or false
    if inGroup and not now then MoPFireEvent("GROUP_LEFT") end
    inGroup = now
  end)
end
-- receta aprendida: se deduce del mensaje del sistema
do
  local pattern = G.ERR_LEARN_RECIPE_S and ("^" .. G.ERR_LEARN_RECIPE_S:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1"):gsub("%%s", ".+") .. "$")
  if pattern then
    local f = G.CreateFrame("Frame")
    f:RegisterEvent("CHAT_MSG_SYSTEM")
    f:SetScript("OnEvent", function(_, _, msg) if type(msg) == "string" and msg:find(pattern) then MoPFireEvent("NEW_RECIPE_LEARNED") end end)
  end
end

-------------------------------------------------------------------- profesiones
local function Skills()
  local r = {}
  for _, i in ipairs({1, 2, 3, 4, 5, 6}) do
    local p = select(i, GetProfessions())
    if p then
      local name, _, rank, _, _, _, line = GetProfessionInfo(p)
      if name then r[#r + 1] = {name = name, isHeader = false, isCollapsed = false, rank = rank, skillID = line} end
    end
  end
  return r
end
C_SkillInfo = {
  GetNumSkillLines = function() return #Skills() end,
  GetSkillLineInfo = function(i) return Skills()[i] end,
  ExpandSkillHeader = nop,
  CollapseSkillHeader = nop,
}

-------------------------------------------------------------------- objetos
local function ToID(item)
  if type(item) == "number" then return item end
  if type(item) ~= "string" then return nil end
  local id = tonumber(item) or tonumber((item:match("item:(%d+)")))
  if id then return id end
  local _, link = GetItemInfo(item)
  return link and tonumber((link:match("item:(%d+)")))
end
local pending = {}
do
  local f = G.CreateFrame("Frame")
  f:Hide()
  local t = 0
  f:SetScript("OnUpdate", function(self, el)
    t = t + el
    local done
    for id, p in pairs(pending) do
      if p.now or t > 0.2 then
        local ok = GetItemInfo(id) ~= nil
        p.tries, p.now = p.tries + 1, nil
        if ok or p.tries > 50 then done = done or {}; done[#done + 1] = {id, ok} end
      end
    end
    if t > 0.2 then t = 0 end
    if done then
      for _, d in ipairs(done) do pending[d[1]] = nil end
      for _, d in ipairs(done) do MoPFireEvent("ITEM_DATA_LOAD_RESULT", d[1], d[2]) end
    end
    if next(pending) == nil then self:Hide() end
  end)
  f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
  f:SetScript("OnEvent", function(_, _, id)
    if id and pending[id] then pending[id].now = true else for _, p in pairs(pending) do p.now = true end end
  end)
  MoPRequestItem = function(id)
    if not id or pending[id] then return end
    pending[id] = {tries = 0, now = true}
    f:Show()
  end
end
C_Item = {
  IsItemDataCachedByID = function(item) local id = ToID(item) return id ~= nil and GetItemInfo(id) ~= nil end,
  RequestLoadItemDataByID = function(item) MoPRequestItem(ToID(item)) end,
  GetItemNameByID = function(item) return (GetItemInfo(item)) end,
  IsItemInRange = function(item, unit)
    local r = IsItemInRange(item, unit)
    if r == nil then return nil end
    return r == 1 or r == true
  end,
}
-- Objeto que avisa cuando el cliente ya tiene sus datos
Item = {CreateFromItemID = function(_, id)
  local o = {id = id}
  function o:GetItemID() return self.id end
  function o:GetItemName() return (GetItemInfo(self.id)) end
  function o:GetItemLink() return (select(2, GetItemInfo(self.id))) end
  function o:GetItemIcon() return GetItemIcon(self.id) end
  function o:IsItemEmpty() return self.id == nil end
  function o:IsItemDataCached() return GetItemInfo(self.id) ~= nil end
  function o:ContinueWithCancelOnItemLoad(f)
    if GetItemInfo(self.id) then f() return nop end
    local alive, tries = true, 0
    local function try()
      if not alive then return end
      tries = tries + 1
      if GetItemInfo(self.id) then f() elseif tries < 40 then C_Timer.After(0.25, try) end
    end
    C_Timer.After(0.25, try)
    return function() alive = false end
  end
  function o:ContinueOnItemLoad(f) self:ContinueWithCancelOnItemLoad(f) end
  return o
end}
C_Container = {
  GetContainerNumSlots = function(b) return GetContainerNumSlots(b) or 0 end,
  GetContainerItemInfo = function(b, s)
    local icon, count, locked, quality, readable, loot, link, filtered = GetContainerItemInfo(b, s)
    if not icon then return nil end
    link = link or GetContainerItemLink(b, s)
    return {iconFileID = icon, stackCount = count or 1, isLocked = locked and true or false, quality = quality, isReadable = readable and true or false,
      hasLoot = loot and true or false, hyperlink = link, isFiltered = filtered and true or false, hasNoValue = false,
      itemID = GetContainerItemID(b, s), isBound = false}
  end,
}
C_Spell = {
  GetSpellInfo = function(id) local n, _, icon = GetSpellInfo(id) return n and {name = n, iconID = icon} or nil end,
  GetSpellName = function(id) return (GetSpellInfo(id)) end,
}
C_CurrencyInfo = {
  GetCurrencyInfo = function(id)
    local name, amount, icon, _, _, total = GetCurrencyInfo(id or 0)
    if not name or name == "" then return nil end
    if icon and not icon:find("[\\/]") then icon = "Interface\\Icons\\" .. icon end
    return {name = name, quantity = amount or 0, iconFileID = icon, maxQuantity = total or 0, quality = 1}
  end,
  GetCoinTextureString = function(n, h) return GetCoinTextureString(n, h) end,
}
C_GossipInfo = {
  GetFriendshipReputation = function(id)
    local fid, rep, maxRep, name, text, texture, reaction, threshold, nextT = GetFriendshipReputation(id)
    if not fid then return nil end
    return {friendshipFactionID = fid, standing = rep, maxRep = maxRep, name = name, text = text, texture = texture, reaction = reaction, reactionThreshold = threshold or 0, nextThreshold = nextT}
  end,
}

-------------------------------------------------------------------- fecha y calendario
function GetServerTime() return time() end
function GetCurrentRegion() return 1 end
function GetCurrentRegionName() return "US" end
C_DateAndTime = {
  GetCurrentCalendarTime = function()
    local weekday, month, day, year = CalendarGetDate()
    local h, m = GetGameTime()
    return {weekday = weekday, month = month, monthDay = day, year = year, hour = h or 0, minute = m or 0}
  end,
  GetSecondsUntilDailyReset = function() return GetQuestResetTime() end,
}
C_Calendar = {
  OpenCalendar = function() OpenCalendar() end,
  -- Questie usa meses relativos al actual; no se mueve el calendario si el jugador lo tiene abierto
  SetMonth = function(n)
    if CalendarFrame and CalendarFrame:IsShown() then return end
    local _, month, _, year = CalendarGetDate()
    CalendarSetAbsMonth(month, year)
    if n ~= 0 then CalendarSetMonth(n) end
  end,
  GetNumDayEvents = function(o, d) return CalendarGetNumDayEvents(o, d) or 0 end,
  GetHolidayInfo = function(o, d, i)
    local title, _, _, _, _, _, texture = CalendarGetDayEvent(o, d, i)
    if not title then return nil end
    -- la Feria de la Luna Negra se reconoce por su dibujo; Questie espera un numero
    if type(texture) == "string" and texture:lower():find("darkmoon") then texture = 235448 end
    return {name = title, texture = texture}
  end,
  GetMonthInfo = function(o)
    local month, year, days, first = CalendarGetMonth(o or 0)
    return {month = month, year = year, numDays = days, firstWeekday = first}
  end,
}

-------------------------------------------------------------------- gestas y modo desafio
do
  local real = G.C_Scenario
  C_ScenarioInfo = {GetCriteriaInfo = function(i)
    if not real or not real.GetCriteriaInfo then return nil end
    local text, kind, done, have, need, flags, asset, quantity, id = real.GetCriteriaInfo(i)
    if not text then return nil end
    return {description = text, criteriaType = kind, completed = done and true or false, quantity = have or 0, totalQuantity = need or 0, flags = flags, assetID = asset, quantityString = quantity, criteriaID = id}
  end}
end
C_ChallengeMode = nil

-------------------------------------------------------------------- mensajes de progreso
-- El aviso UI_INFO_MESSAGE solo trae el texto, sin tipo
function GetGameMessageInfo(kind) return kind end

-------------------------------------------------------------------- textos y tipos de letra
do
  local es = (GetLocale() or ""):sub(1, 2) == "es"
  local S = {
    DIALOG_VOLUME = es and "Volumen de diálogos" or "Dialog Volume", FX_VOLUME = G.SOUND_VOLUME or (es and "Efectos" or "Effects"),
    MAP_AND_QUEST_LOG = G.WORLD_MAP or "Map", OPTIONAL_QUEST_OBJECTIVE_DESCRIPTION = es and "%s (opcional)" or "%s (Optional)",
    OVERVIEW = es and "Resumen" or "Overview", QUEST_WATCH_QUEST_READY = es and "Lista para entregar" or "Ready for turn-in",
    SELF_HIGHLIGHT_MODE_OUTLINE = es and "Contorno" or "Outline", WEEKLY = es and "Semanal" or "Weekly",
  }
  for k, v in pairs(S) do if G[k] == nil then rawset(env, k, v) end end
end
UserScaledFontGameNormal, UserScaledFontGameHighlight, UserScaledFontGameDisable = GameFontNormal, GameFontHighlight, GameFontDisable
BACKDROP_DIALOG_32_32 = {bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileEdge = true, tileSize = 32, edgeSize = 32, insets = {left = 11, right = 12, top = 12, bottom = 11}}
-- Como en los clientes modernos: un fallo en un receptor se anota y no corta a los demas
do
  local function Result(ok, ...)
    if ok then return ... end
    MoPNote("error: " .. tostring((...)))
    local h = geterrorhandler()
    if h then pcall(h, (...)) end
  end
  function securecallfunction(f, ...) return Result(pcall(f, ...)) end
end
-- en este cliente UnitInParty("player") puede decir que si aunque se juegue solo
function UnitInParty(unit)
  if not IsInGroup() then return nil end
  return G.UnitInParty(unit)
end
function UnitInRaid(unit)
  if not IsInRaid() then return nil end
  return G.UnitInRaid(unit)
end
CreateAnchor = function(point, rel, relPoint, x, y)
  local a = {point = point, rel = rel, relPoint = relPoint, x = x or 0, y = y or 0}
  function a:SetPoint(f, clear) if clear then f:ClearAllPoints() end f:SetPoint(self.point, self.rel, self.relPoint or self.point, self.x, self.y) end
  function a:Get() return self.point, self.rel, self.relPoint, self.x, self.y end
  return a
end
AnchorUtil = {CreateAnchor = CreateAnchor}

-------------------------------------------------------------------- mensajes entre addons
C_ChatInfo = {
  RegisterAddonMessagePrefix = function(p) return RegisterAddonMessagePrefix(p) end,
  IsAddonMessagePrefixRegistered = function(p) return IsAddonMessagePrefixRegistered(p) end,
  SendAddonMessage = function(...) SendAddonMessage(...) return true end,
  SendChatMessage = function(...) return SendChatMessage(...) end,
}
C_ChatInfo.SendAddonMessageLogged = C_ChatInfo.SendAddonMessage

-------------------------------------------------------------------- opciones de interfaz
Settings.CreateCallbackHandle = nil

-- UI_INFO_MESSAGE solo trae el texto: se compara con los mensajes de progreso del juego
do
  local patterns
  function MoPIsQuestProgress(message, kinds)
    if type(message) ~= "string" then return false end
    if not patterns then
      patterns = {}
      for key in pairs(kinds) do
        local s = G[key]
        if type(s) == "string" then
          s = s:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%%d?%$?[sd]", ".+")
          patterns[#patterns + 1] = "^" .. s .. "$"
        end
      end
    end
    for i = 1, #patterns do if message:find(patterns[i]) then return true end end
    return false
  end
end

-- QUEST_ACCEPTED solo trae la posicion en el registro. Si el registro aun no la tiene, se repite
-- el aviso cuando llegue la siguiente actualizacion.
do
  local f, waiting = G.CreateFrame("Frame"), {}
  f:SetScript("OnEvent", function(self)
    self:UnregisterEvent("QUEST_LOG_UPDATE")
    local list = waiting
    waiting = {}
    for _, index in ipairs(list) do
      local id = GetQuestIDFromLogIndex(index)
      if id and id > 0 then MoPFireEvent("QUEST_ACCEPTED", index, id) end
    end
  end)
  function MoPAcceptedQuest(_, index)
    local id = index and GetQuestIDFromLogIndex(index)
    if id and id > 0 then return id end
    if index then
      waiting[#waiting + 1] = index
      f:RegisterEvent("QUEST_LOG_UPDATE")
    end
  end
end

-------------------------------------------------------------------- mismas funciones, otra respuesta en 5.4.8
-- 5.4.8 devuelve (nombre traducido, clase); los clientes modernos, (clase, id)
function UnitClassBase(unit)
  local _, file, id = UnitClass(unit)
  return file, id
end
-- el tercer valor (id de raza) puede faltar en 5.4.8
local RACE = {Human = 1, Orc = 2, Dwarf = 3, NightElf = 4, Scourge = 5, Tauren = 6, Gnome = 7, Troll = 8, Goblin = 9, BloodElf = 10, Draenei = 11, Worgen = 22}
function UnitRace(unit)
  local name, file, id = _G.UnitRace(unit)
  if not id and file == "Pandaren" then
    local f = UnitFactionGroup(unit)
    id = f == "Alliance" and 25 or f == "Horde" and 26 or 24
  end
  return name, file, id or RACE[file]
end
