setfenv(1, QuestieMoPEnv.MoPDefine)
local G = _G
local env = QuestieMoPEnv
local floor, max, min = math.floor, math.max, math.min
local nop = function() end

-------------------------------------------------------------------- tablas
function Mixin(object, ...)
  for i = 1, select("#", ...) do
    for k, v in pairs((select(i, ...))) do object[k] = v end
  end
  return object
end
function CreateFromMixins(...) return Mixin({}, ...) end
function CreateAndInitFromMixin(mixin, ...)
  local o = CreateFromMixins(mixin)
  o:Init(...)
  return o
end
function CopyTable(t, shallow)
  local r = {}
  for k, v in pairs(t) do
    if type(v) == "table" and not shallow then r[k] = CopyTable(v) else r[k] = v end
  end
  return r
end
function tIndexOf(t, item)
  for i, v in ipairs(t) do if v == item then return i end end
end
function tContains(t, item) return tIndexOf(t, item) ~= nil end
function tAppendAll(t, add)
  for _, v in ipairs(add) do t[#t + 1] = v end
  return t
end
function tFilter(t, pred, isIndex)
  local out = {}
  if isIndex then
    for _, v in ipairs(t) do if pred(v) then out[#out + 1] = v end end
  else
    for k, v in pairs(t) do if pred(v) then out[k] = v end end
  end
  return out
end
function tCompare(a, b, depth)
  depth = depth or 1
  for k, v in pairs(a) do
    if type(v) == "table" and type(b[k]) == "table" and depth > 1 then
      if not tCompare(v, b[k], depth - 1) then return false end
    elseif v ~= b[k] then return false end
  end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end
function tInvert(t) local r = {} for k, v in pairs(t) do r[v] = k end return r end
function FindInTableIf(t, pred)
  for k, v in pairs(t) do if pred(v) then return k, v end end
end
function FindValueInTableIf(t, pred)
  for _, v in pairs(t) do if pred(v) then return v end end
end
function GetKeysArray(t) local r = {} for k in pairs(t) do r[#r + 1] = k end return r end
function GetValuesArray(t) local r = {} for _, v in pairs(t) do r[#r + 1] = v end return r end
function Clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
function Lerp(a, b, t) return a + (b - a) * t end
function Round(v) return floor(v + 0.5) end
function CountTable(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
FlagsUtil = {IsSet = function(f, m) return bit.band(f or 0, m or 0) == m end}
function GenerateClosure(f, ...)
  local n, a = select("#", ...), {...}
  return function(...)
    local m = select("#", ...)
    local b = {}
    for i = 1, n do b[i] = a[i] end
    for i = 1, m do b[n + i] = (select(i, ...)) end
    return f(unpack(b, 1, n + m))
  end
end

-------------------------------------------------------------------- version
WOW_PROJECT_MAINLINE = 1
WOW_PROJECT_CLASSIC = 2
WOW_PROJECT_BURNING_CRUSADE_CLASSIC = 5
WOW_PROJECT_WRATH_CLASSIC = 11
WOW_PROJECT_CATACLYSM_CLASSIC = 14
WOW_PROJECT_MISTS_CLASSIC = 19
WOW_PROJECT_ID = WOW_PROJECT_MISTS_CLASSIC
LE_EXPANSION_LEVEL_CURRENT = 4
LE_ITEM_QUALITY_UNCOMMON = 2
function IsUsingLegacyAuctionClient() return true end
GetTimePreciseSec = function() return debugprofilestop() / 1000 end
C_UI = {Reload = function() ReloadUI() end}
C_GameRules = {IsGameRuleActive = function() return false end}
Constants = {CharacterNameSeparatorConsts = {CHARACTERNAME_SURNAME_SEPARATOR = " "}}

local function NormRealm(r) return (r or ""):gsub("[%s%-']", "") end
function GetNormalizedRealmName() return (NormRealm(GetRealmName())) end
function UnitFullName(unit)
  local name, realm = UnitName(unit)
  if G.UnitFullName then
    local n, r = G.UnitFullName(unit)
    name, realm = n or name, r
  end
  if (realm == nil or realm == "") and UnitIsUnit(unit, "player") then realm = GetNormalizedRealmName() end
  return name, realm
end
function GetAutoCompleteRealms()
  local r = G.GetAutoCompleteRealms and G.GetAutoCompleteRealms()
  if type(r) ~= "table" then return {} end
  return r
end

C_AddOns = {
  IsAddOnLoaded = function(n)
    local a, b = IsAddOnLoaded(n)
    a = a and true or false
    if b == nil then b = a end
    return a, b and true or false
  end,
  GetAddOnMetadata = function(...) return GetAddOnMetadata(...) end,
  DoesAddOnExist = function(n)
    local _, _, _, _, _, reason = GetAddOnInfo(n)
    return GetAddOnInfo(n) ~= nil and reason ~= "MISSING"
  end,
  EnableAddOn = function(n) return EnableAddOn(n) end,
  DisableAddOn = function(n) return DisableAddOn(n) end,
  GetAddOnEnableState = function(n)
    local _, _, _, enabled = GetAddOnInfo(n)
    return enabled and 2 or 0
  end,
  IsAddOnLoadable = function(n)
    local _, _, _, enabled, loadable, reason = GetAddOnInfo(n)
    return (enabled and (loadable or reason == nil or reason == "DEMAND_LOADED")) and true or false, reason
  end,
  GetAddOnDependencies = function(n) return GetAddOnDependencies(n) end,
}

-------------------------------------------------------------------- enumeraciones
Enum = {
  BagIndex = {Accountbanktab = -5, Characterbanktab = -6, Keyring = -2, Bank = -1, Backpack = 0, Bag_1 = 1, Bag_2 = 2, Bag_3 = 3, Bag_4 = 4, ReagentBag = 105, Reagentbank = -3},
  ItemClass = {Consumable = 0, Container = 1, Weapon = 2, Gem = 3, Armor = 4, Reagent = 5, Projectile = 6, Tradegoods = 7, ItemEnhancement = 8, Recipe = 9, CurrencyTokenObsolete = 10, Quiver = 11, Questitem = 12, Key = 13, PermanentObsolete = 14, Miscellaneous = 15, Glyph = 16, Battlepet = 17, WoWToken = 18, Profession = 19, Housing = 20},
  ItemQuality = {Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Artifact = 6, Heirloom = 7},
  ItemReagentSubclass = {Reagent = 0, Keystone = 1},
  ItemMiscellaneousSubclass = {Junk = 0, Reagent = 1, CompanionPet = 2, Holiday = 3, Other = 4, Mount = 5},
  ItemGemSubclass = {Artifactrelic = 11},
  ItemHousingSubclass = {Decor = 0},
  ItemArmorSubclass = {Generic = 0, Cloth = 1, Leather = 2, Mail = 3, Plate = 4, Cosmetic = 5, Shield = 6},
  ItemWeaponSubclass = {Axe1H = 0, Axe2H = 1, Bows = 2, Guns = 3, Mace1H = 4, Mace2H = 5, Polearm = 6, Sword1H = 7, Sword2H = 8, Warglaive = 9, Staff = 10},
  PlayerInteractionType = {None = 0, TradePartner = 1, Item = 2, Gossip = 3, QuestGiver = 4, Merchant = 5, TaxiNode = 6, Trainer = 7, Banker = 8, GuildBanker = 10, Vendor = 12, MailInfo = 17, Auctioneer = 21, VoidStorageBanker = 26, ItemUpgrade = 53, ItemInteraction = 45, ScrappingMachine = 40, Soulbind = 50, AccountBanker = 68},
  BankType = {Character = 0, Guild = 1, Account = 2},
  BankLockedReason = {NoAccountInventoryLock = 1, BankDisabled = 2},
  BagSlotFlags = {DisableAutoSort = 1, ClassEquipment = 2, ClassConsumables = 4, ClassProfessionGoods = 8, ClassJunk = 16, ClassQuestItems = 32, ExcludeJunkSell = 64, ClassReagents = 128, ExpansionCurrent = 256, ExpansionLegacy = 512},
  AddOnEnableState = {None = 0, Some = 1, All = 2},
  GameRule = {PvPRuleset = 1, RPRuleset = 2, HardcoreRuleset = 3},
  TooltipDataType = {Item = 0, Spell = 1, Currency = 5},
  TooltipDataLineType = {None = 0, SellPrice = 11},
  Cursormode = {PointCursor = 1, CastCursor = 2},
  AuctionHouseNotification = {AuctionSold = 1, AuctionExpired = 2},
  AuctionStatus = {Active = 0, Sold = 1},
  ItemTryOnReason = {Success = 0},
}

-------------------------------------------------------------------- colores
ColorMixin = {}
function ColorMixin:SetRGBA(r, g, b, a) self.r, self.g, self.b, self.a = r, g, b, a end
ColorMixin.SetRGB = ColorMixin.SetRGBA
function ColorMixin:GetRGB() return self.r, self.g, self.b end
function ColorMixin:GetRGBA() return self.r, self.g, self.b, self.a or 1 end
local function byte(v) return max(0, min(255, floor((v or 0) * 255 + 0.5))) end
function ColorMixin:GetRGBAsBytes() return byte(self.r), byte(self.g), byte(self.b) end
function ColorMixin:GenerateHexColorNoAlpha() return ("%02x%02x%02x"):format(self:GetRGBAsBytes()) end
function ColorMixin:GenerateHexColor() return "ff" .. self:GenerateHexColorNoAlpha() end
function ColorMixin:GenerateHexColorMarkup() return "|c" .. self:GenerateHexColor() end
function ColorMixin:WrapTextInColorCode(text) return "|cff" .. self:GenerateHexColorNoAlpha() .. tostring(text) .. "|r" end
function ColorMixin:IsEqualTo(o) return self.r == o.r and self.g == o.g and self.b == o.b end
function CreateColor(r, g, b, a) return Mixin({r = r, g = g, b = b, a = a}, ColorMixin) end
function CreateColorFromRGBHexString(h)
  return CreateColor((tonumber(h:sub(1, 2), 16) or 255) / 255, (tonumber(h:sub(3, 4), 16) or 255) / 255, (tonumber(h:sub(5, 6), 16) or 255) / 255, 1)
end
CreateColorFromHexString = function(h) return CreateColorFromRGBHexString(h:sub(3)) end
CreateColorFromRGBAHexString = CreateColorFromRGBHexString
function CreateColorFromBytes(r, g, b, a) return CreateColor(r / 255, g / 255, b / 255, (a or 255) / 255) end
function WrapTextInColorCode(t, h) return "|c" .. h .. t .. "|r" end
local COL = {PASSIVE_SPELL = {0.77, 0.64, 0},
  NORMAL = {1, 0.82, 0}, RED = {1, 0.125, 0.125}, GREEN = {0.1, 1, 0.1}, GRAY = {0.5, 0.5, 0.5}, WHITE = {1, 1, 1}, HIGHLIGHT = {1, 1, 1},
  BLUE = {0, 0.44, 0.87}, LIGHTGRAY = {0.6, 0.6, 0.6}, LIGHTBLUE = {0.53, 0.67, 1}, LINK = {0.4, 0.73, 1}, TRANSMOGRIFY = {1, 0.5, 1},
  YELLOW = {1, 1, 0}, ORANGE = {1, 0.5, 0.25}, DISABLED = {0.5, 0.5, 0.5}, BRIGHTBLUE = {0, 0.8, 1},
}
for k, c in pairs(COL) do rawset(env, k .. "_FONT_COLOR", CreateColor(c[1], c[2], c[3], 1)) end
ITEM_QUALITY_COLORS = {}
do
  local q = {[0] = {0.62, 0.62, 0.62}, {1, 1, 1}, {0.12, 1, 0}, {0, 0.44, 0.87}, {0.64, 0.21, 0.93}, {1, 0.5, 0}, {0.9, 0.8, 0.5}, {0.9, 0.8, 0.5}}
  for i = -1, 7 do
    local n = G.ITEM_QUALITY_COLORS and G.ITEM_QUALITY_COLORS[i]
    local d = q[i] or q[1]
    local r, g, b = n and n.r or d[1], n and n.g or d[2], n and n.b or d[3]
    local c = CreateColor(r, g, b, 1)
    ITEM_QUALITY_COLORS[i] = {r = r, g = g, b = b, color = c, hex = c:GenerateHexColorMarkup()}
  end
end
BAG_ITEM_QUALITY_COLORS = {}
for i = 1, 7 do BAG_ITEM_QUALITY_COLORS[i] = ITEM_QUALITY_COLORS[i] end
NEW_ITEM_ATLAS_BY_QUALITY = {[0] = "bags-glow-white", "bags-glow-white", "bags-glow-green", "bags-glow-blue", "bags-glow-purple", "bags-glow-orange", "bags-glow-heirloom", "bags-glow-heirloom"}

-------------------------------------------------------------------- textos
local STR = {
  STAT_ARMOR = G.RESISTANCE0_NAME or G.ARMOR or "Armor", REPLACE = G.REPLACE or "Replace", CURRENCY_TOTAL = "Total: %s%s",
  PVP_ITEM_LEVEL_TOOLTIP = "\1%d", ITEM_UPGRADE_TOOLTIP_FORMAT_STRING = G.ITEM_UPGRADE_TOOLTIP_FORMAT and nil, TOY = "Toy",
  WORLD_QUEST_REWARD_FILTERS_ANIMA = "Anima", BAG_NAME_BACKPACK = G.BACKPACK_TOOLTIP or "Backpack", QUESTION_MARK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark",
}
local es = (GetLocale() or ""):sub(1, 2) == "es"
if es then STR.TOY = "Juguete"; if not G.REPLACE then STR.REPLACE = "Reemplazar" end end
for k, v in pairs(STR) do if G[k] == nil then rawset(env, k, v) end end
for i = 1, 4 do if G["BAG_NAME_BAG_" .. i] == nil then rawset(env, "BAG_NAME_BAG_" .. i, (es and "Bolsa " or "Bag ") .. i) end end

local function group(n)
  local s = tostring(floor(math.abs(n) + 0.5))
  local sep = G.LARGE_NUMBER_SEPERATOR or ","
  local out = s:reverse():gsub("(%d%d%d)", "%1\1"):reverse():gsub("^\1", "")
  return (n < 0 and "-" or "") .. (out:gsub("\1", (sep:gsub("%%", "%%%%"))))
end
function FormatLargeNumber(n) return group(tonumber(n) or 0) end
function AbbreviateNumbers(n)
  if n >= 1e6 then return ("%.1fM"):format(floor(n / 1e5) / 10) elseif n >= 1e4 then return ("%dK"):format(floor(n / 1e3)) end
  return tostring(n)
end
function CreateTextureMarkup(file, fw, fh, w, h, l, r, t, b, x, y)
  return ("|T%s:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d|t"):format(tostring(file), h, w, x or 0, y or 0, fw, fh, l * fw, r * fw, t * fh, b * fh)
end
LinkUtil = {
  ExtractLink = function(s)
    local a, b, c = (s or ""):match("|H(%a+):([^|]*)|h(.-)|h")
    return a, b, c
  end,
}
TimeUtil = {
  GetRecentTimeDate = function(y, mo, d, h)
    return RecentTimeDate(y, mo, d, h)
  end,
}
function CreateSimpleTextureMarkup(f, h, w) return ("|T%s:%d:%d|t"):format(tostring(f), h or 0, w or h or 0) end

-------------------------------------------------------------------- temporizadores
do
  local frame = G.CreateFrame("Frame")
  local list, count = {}, 0
  local T = {}
  T.__index = T
  function T:Cancel() self.cancelled = true end
  function T:IsCancelled() return self.cancelled == true or self.done == true end
  local function add(sec, fn, reps)
    local t = setmetatable({at = GetTime() + max(sec or 0, 0), every = sec or 0, fn = fn, left = reps, frame = false}, T)
    -- "despues de 0 s" significa siempre el fotograma siguiente
    list[#list + 1] = t
    frame:Show()
    return t
  end
  frame:Hide()
  frame:SetScript("OnUpdate", function()
    local now, run = GetTime(), list
    list = {}
    for i = 1, #run do
      local t = run[i]
      if not t.cancelled then
        if t.at <= now then
          if t.left and t.left ~= 0 then t.left = t.left - 1 end
          if t.left == 0 then t.done = true else t.at = now + t.every end
          MoPSafe(t.fn, t)
          if not t.done and not t.cancelled then list[#list + 1] = t end
        else
          list[#list + 1] = t
        end
      end
    end
    if #list == 0 then frame:Hide() end
  end)
  C_Timer = {
    After = function(s, f) add(s, function() f() end, 1) end,
    NewTimer = function(s, f) return add(s, f, 1) end,
    NewTicker = function(s, f, n) return add(s, f, n or -1) end,
  }
end
function RunNextFrame(f) C_Timer.After(0, f) end

-------------------------------------------------------------------- avisos entre modulos
CallbackRegistryMixin = {}
function CallbackRegistryMixin:OnLoad() self.mopCallbacks = self.mopCallbacks or {} end
function CallbackRegistryMixin:SetUndefinedEventsAllowed(a) self.mopAny = a end
function CallbackRegistryMixin:GenerateCallbackEvents(events)
  self.Event = self.Event or {}
  for _, e in ipairs(events) do self.Event[e] = e end
end
local ownerID = 0
function CallbackRegistryMixin:RegisterCallback(event, func, owner, ...)
  if type(event) ~= "string" then error("RegisterCallback: evento no valido", 2) end
  self.mopCallbacks = self.mopCallbacks or {}
  if owner == nil then ownerID = ownerID + 1; owner = ownerID end
  local n = select("#", ...)
  if n > 0 then
    local f, a = func, {...}
    func = function(o, ...)
      local b, m = {unpack(a, 1, n)}, select("#", ...)
      for i = 1, m do b[n + i] = (select(i, ...)) end
      return f(o, unpack(b, 1, n + m))
    end
  end
  local l = self.mopCallbacks[event]
  if not l then l = {}; self.mopCallbacks[event] = l end
  for i = 1, #l do if l[i].owner == owner then l[i] = {owner = owner, func = func}; return owner end end
  l[#l + 1] = {owner = owner, func = func}
  return owner
end
function CallbackRegistryMixin:RegisterCallbackWithHandle(event, func, owner)
  owner = self:RegisterCallback(event, func, owner)
  return {Unregister = function() self:UnregisterCallback(event, owner) end}
end
function CallbackRegistryMixin:UnregisterCallback(event, owner)
  local l = self.mopCallbacks and self.mopCallbacks[event]
  if not l then return end
  for i = #l, 1, -1 do
    if l[i].owner == owner then l[i].gone = true; tremove(l, i) end
  end
end
function CallbackRegistryMixin:HasRegistrantsForEvent(event)
  local l = self.mopCallbacks and self.mopCallbacks[event]
  return l ~= nil and #l > 0
end
function CallbackRegistryMixin:TriggerEvent(event, ...)
  local l = self.mopCallbacks and self.mopCallbacks[event]
  if not l or #l == 0 then return end
  local copy = {unpack(l)}
  for i = 1, #copy do
    local c = copy[i]
    if not c.gone then
      local ok, err = pcall(c.func, c.owner, ...)
      if not ok then geterrorhandler()(err) end
    end
  end
end
EventRegistry = CreateFromMixins(CallbackRegistryMixin)
EventRegistry:OnLoad()
EventUtil = {ContinueOnAddOnLoaded = function(name, cb)
  if select(2, C_AddOns.IsAddOnLoaded(name)) then return cb() end
  local f = G.CreateFrame("Frame")
  f:RegisterEvent("ADDON_LOADED")
  f:SetScript("OnEvent", function(self, _, n) if n == name then self:UnregisterAllEvents(); cb() end end)
end}
FrameUtil = {
  RegisterFrameForEvents = function(f, ev) for _, e in ipairs(ev) do f:RegisterEvent(e) end end,
  UnregisterFrameForEvents = function(f, ev) for _, e in ipairs(ev) do f:UnregisterEvent(e) end end,
}
C_EventUtils = {IsEventValid = function(e) return MoPEventSupported(e) end}

-------------------------------------------------------------------- reservas de marcos
function Pool_HideAndClearAnchors(_, o) o:Hide(); o:ClearAllPoints() end
FramePool_HideAndClearAnchors = Pool_HideAndClearAnchors
local Pool = {}
Pool.__index = Pool
function Pool:Acquire()
  local n = #self.free
  local o, new
  if n > 0 then o = self.free[n]; self.free[n] = nil else o = (self.creationFunc or self.create)(self); new = true end
  self.active[o] = true
  self.count = self.count + 1
  return o, new
end
function Pool:Release(o)
  if not self.active[o] then return false end
  self.active[o] = nil
  self.count = self.count - 1
  local reset = self.resetterFunc or self.reset
  if reset then reset(self, o) end
  self.free[#self.free + 1] = o
  return true
end
function Pool:ReleaseAll()
  local l = {}
  for o in pairs(self.active) do l[#l + 1] = o end
  for i = 1, #l do self:Release(l[i]) end
end
function Pool:EnumerateActive() return pairs(self.active) end
function Pool:GetNextActive(c) return (next(self.active, c)) end
function Pool:GetNumActive() return self.count end
function Pool:IsActive(o) return self.active[o] ~= nil end
function Pool:EnumerateInactive() return ipairs(self.free) end
function Pool:SetResetDisallowedIfNew(v) self.noFirst = v ~= false end
function CreateObjectPool(create, reset) return setmetatable({create = create, reset = reset, free = {}, active = {}, count = 0}, Pool) end
function CreateFramePool(kind, parent, template, reset, _, init)
  return CreateObjectPool(function()
    local f = CreateFrame(kind, nil, parent, template)
    if init then init(f) end
    return f
  end, reset or Pool_HideAndClearAnchors)
end
function CreateFontStringPool(parent, layer, sub, font, reset)
  return CreateObjectPool(function() return parent:CreateFontString(nil, layer, font, sub) end, reset or Pool_HideAndClearAnchors)
end
function CreateTexturePool(parent, layer, sub, _, reset)
  return CreateObjectPool(function() return parent:CreateTexture(nil, layer, nil, sub) end, reset or Pool_HideAndClearAnchors)
end

-------------------------------------------------------------------- sonido
SOUNDKIT = {
  IG_BACKPACK_OPEN = "igBackPackOpen", IG_BACKPACK_CLOSE = "igBackPackClose", IG_CHARACTER_INFO_OPEN = "igCharacterInfoOpen", IG_CHARACTER_INFO_CLOSE = "igCharacterInfoClose",
  IG_CHARACTER_INFO_TAB = "igCharacterInfoTab", IG_MAINMENU_OPEN = "igMainMenuOpen", IG_MAINMENU_CLOSE = "igMainMenuClose", IG_MAINMENU_OPTION = "igMainMenuOption",
  IG_MAINMENU_OPTION_CHECKBOX_ON = "igMainMenuOptionCheckBoxOn", IG_MAINMENU_OPTION_CHECKBOX_OFF = "igMainMenuOptionCheckBoxOff",
}
MuteSoundFile, UnmuteSoundFile = nop, nop

-------------------------------------------------------------------- ayudas emergentes
function GameTooltip_SetTitle(tip, text, color, wrap)
  color = color or HIGHLIGHT_FONT_COLOR
  tip:SetText(text, color.r, color.g, color.b, 1, wrap ~= false)
end
function GameTooltip_AddColoredLine(tip, text, c, wrap) tip:AddLine(text, c.r, c.g, c.b, wrap ~= false) end
function GameTooltip_AddNormalLine(tip, text, wrap) GameTooltip_AddColoredLine(tip, text, NORMAL_FONT_COLOR, wrap) end
function GameTooltip_AddHighlightLine(tip, text, wrap) GameTooltip_AddColoredLine(tip, text, HIGHLIGHT_FONT_COLOR, wrap) end
function GameTooltip_AddBlankLineToTooltip(tip) tip:AddLine(" ") end
function ContainerFrameItemButton_OnLeave() GameTooltip_Hide(); ResetCursor() end
function ContainerFrameItemButton_SetForceExtended() end

-------------------------------------------------------------------- opciones
Settings = {}
do
  local byID = {}
  function Settings.RegisterCanvasLayoutCategory(frame, name)
    local cat = {frame = frame, name = name, ID = name}
    function cat:GetID() return self.ID end
    function cat:GetName() return self.name end
    return cat
  end
  function Settings.RegisterCanvasLayoutSubcategory(parent, frame, name)
    local cat = Settings.RegisterCanvasLayoutCategory(frame, name)
    frame.parent = parent.name
    cat.ID = parent.name .. "/" .. name
    return cat, frame
  end
  function Settings.RegisterAddOnCategory(cat)
    cat.frame.name = cat.name
    byID[cat.ID] = cat
    InterfaceOptions_AddCategory(cat.frame)
  end
  function Settings.OpenToCategory(id)
    local cat = byID[id]
    if not cat then return end
    -- la primera llamada solo abre la ventana en este cliente
    InterfaceOptionsFrame_OpenToCategory(cat.frame)
    InterfaceOptionsFrame_OpenToCategory(cat.frame)
  end
end

function CallMethodOnNearestAncestor(self, method, ...)
  local a = self:GetParent()
  while a and not a[method] do a = a:GetParent() end
  if a then return true, a[method](a, ...) end
  return false
end


-------------------------------------------------------------------- lo que pide Questie
Enum.UIMapType = {Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6}
Enum.ItemQuality.Standard = 1
Enum.ItemQuality.Good = 2
Enum.CompressionMethod = {Deflate = 0, Zlib = 1, Gzip = 2}
Enum.CompressionLevel = {Default = 0, OptimizeForSpeed = 1, OptimizeForSize = 2}
Enum.TooltipDataType = nil
Enum.TooltipDataLineType = nil
C_GameRules.IsHardcoreActive = function() return false end
C_UIFileAsset = {IsKnownFile = function() return true end}
C_AddOns.GetNumAddOns = function() return GetNumAddOns() end
C_AddOns.GetAddOnInfo = function(n) return GetAddOnInfo(n) end
SOUNDKIT.OPEN_SOUND = "igMainMenuOpen"
function GetTimePreciseSec() return debugprofilestop() / 1000 end
SettingsPanel = {Container = {SettingsCanvas = InterfaceOptionsFramePanelContainer or UIParent}, IsShown = function() return InterfaceOptionsFrame ~= nil and InterfaceOptionsFrame:IsShown() end}

function CreateIndexRangeDataProvider(n)
  local t = {}
  for i = 1, n do t[i] = i end
  return CreateDataProvider(t)
end

-- globo de ayuda sencillo
HelpTip = {
  Point = {TopEdgeLeft = 1, TopEdgeCenter = 2, TopEdgeRight = 3, BottomEdgeLeft = 4, BottomEdgeCenter = 5, BottomEdgeRight = 6, RightEdgeTop = 7, RightEdgeCenter = 8, RightEdgeBottom = 9, LeftEdgeTop = 10, LeftEdgeCenter = 11, LeftEdgeBottom = 12},
  ButtonStyle = {None = 1, Close = 2, Okay = 3, GotIt = 4, Next = 5},
}
do
  local tips = {}
  local AT = {[2] = {"BOTTOM", "TOP", 0, 8}, [5] = {"TOP", "BOTTOM", 0, -8}, [8] = {"LEFT", "RIGHT", 8, 0}, [11] = {"RIGHT", "LEFT", -8, 0}}
  local function New()
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetWidth(220)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 16, insets = {left = 4, right = 4, top = 4, bottom = 4}})
    f:SetBackdropColor(0.1, 0.08, 0, 0.95)
    f:SetBackdropBorderColor(1, 0.82, 0, 1)
    f.Text = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    f.Text:SetPoint("TOPLEFT", 12, -12)
    f.Text:SetWidth(196)
    f.Text:SetJustifyH("LEFT")
    f.Ok = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.Ok:SetSize(110, 22)
    f.Ok:SetPoint("BOTTOM", 0, 10)
    f.Ok:SetText((GetLocale() or ""):sub(1, 2) == "es" and "Entendido" or (OKAY or "OK"))
    f.Ok:SetScript("OnClick", function()
      local cb = f.info and f.info.onAcknowledgeCallback
      f.info = nil
      f:Hide()
      if cb then MoPSafe(cb) end
    end)
    f:SetScript("OnUpdate", function() if not f.target or not f.target:IsVisible() then f.info = nil; f:Hide() end end)
    return f
  end
  local function Free() for _, f in ipairs(tips) do if not f.info then return f end end local f = New(); tips[#tips + 1] = f return f end
  function HelpTip:Show(parent, info, relative)
    for _, t in ipairs(tips) do if t.info and t.parent == parent and t.info.text == info.text then return true end end
    local f = Free()
    f.parent, f.info, f.target = parent, info, relative or parent
    local a = AT[info.targetPoint] or AT[5]
    f:ClearAllPoints()
    f:SetPoint(a[1], f.target, a[2], a[3] + (info.offsetX or 0), a[4] + (info.offsetY or 0))
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f.Text:SetText(info.text)
    f:SetHeight((f.Text:GetStringHeight() or 14) + 54)
    f:Show()
    return true
  end
  function HelpTip:Hide(parent, text)
    for _, t in ipairs(tips) do if t.info and t.parent == parent and (not text or t.info.text == text) then t.info = nil; t:Hide() end end
  end
  function HelpTip:IsShowing(parent, text)
    for _, t in ipairs(tips) do if t.info and t.parent == parent and (not text or t.info.text == text) then return true end end
    return false
  end
end

C_KeyBindings = {GetBindingByKey = function(key) local a = GetBindingByKey(key) return a ~= "" and a or nil end}
