-- src/read/baked.lua  (version para el cliente 5.4.8)
--
-- El original lee la base desde los metadatos del TOC con funciones que este cliente no tiene
-- (C_EncodingUtil). Aqui la misma informacion viene en MoP548\Datos*.lua como cadenas compactas
-- y se descifra solo la entidad que se consulta. Formato: ver MoP548\LEEME.txt.
local _, LibQuestieDB = ...

local byte, sub, floor = string.byte, string.sub, math.floor
local tonumber = tonumber

local decode
---@return any value, number nextPosition
function decode(s, p)
  local t = byte(s, p)
  if t < 0x80 then return t, p + 1 end
  if t < 0xC0 then return (t - 0x80) * 256 + byte(s, p + 1), p + 2 end
  if t >= 0xE0 then
    local e = p + t - 0xE0
    return sub(s, p + 1, e), e + 1
  end
  local n
  if t >= 0xD0 then
    n = t - 0xD0
    p = p + 1
  elseif t == 0xC0 then return nil, p + 1
  elseif t == 0xC1 then return false, p + 1
  elseif t == 0xC2 then return true, p + 1
  elseif t == 0xC3 then
    local a, b = byte(s, p + 1, p + 2)
    return a * 256 + b, p + 3
  elseif t == 0xC4 then
    local a, b, c, d = byte(s, p + 1, p + 4)
    return ((a * 256 + b) * 256 + c) * 256 + d, p + 5
  elseif t == 0xC5 then
    local v, q = decode(s, p + 1)
    return -v, q
  elseif t == 0xC6 then
    local a, b = byte(s, p + 1, p + 2)
    return (a * 256 + b) / 100, p + 3
  elseif t == 0xC8 then
    local e = p + 1 + byte(s, p + 1)
    return tonumber(sub(s, p + 2, e)), e + 1
  elseif t == 0xC9 then
    local e = p + 1 + byte(s, p + 1)
    return sub(s, p + 2, e), e + 1
  elseif t == 0xCA then
    local a, b = byte(s, p + 1, p + 2)
    local e = p + 2 + a * 256 + b
    return sub(s, p + 3, e), e + 1
  elseif t == 0xCF then
    local a, b = byte(s, p + 1, p + 2)
    n = a * 256 + b
    p = p + 3
    local r = {}
    for i = 1, n do
      local x1, x2, y1, y2 = byte(s, p, p + 3)
      r[i] = {(x1 * 256 + x2) / 100, (y1 * 256 + y2) / 100}
      p = p + 4
    end
    return r, p
  elseif t == 0xCD or t == 0xCE then
    if t == 0xCD then
      n = byte(s, p + 1)
      p = p + 2
    else
      local a, b = byte(s, p + 1, p + 2)
      n = a * 256 + b
      p = p + 3
    end
    local r = {}
    for _ = 1, n do
      local k, v
      k, p = decode(s, p)
      v, p = decode(s, p)
      r[k] = v
    end
    return r, p
  elseif t == 0xCB then
    n = byte(s, p + 1)
    p = p + 2
  elseif t == 0xCC then
    local a, b = byte(s, p + 1, p + 2)
    n = a * 256 + b
    p = p + 3
  else
    error("QuestieDB: dato desconocido en la base convertida", 0)
  end
  local r = {}
  for i = 1, n do r[i], p = decode(s, p) end
  return r, p
end

--- Numeros de longitud variable (LEB128) -> lista
local function varints(s)
  local r, n, p, e = {}, 0, 1, #s
  while p <= e do
    local b = byte(s, p)
    p = p + 1
    if b >= 128 then
      local v, m = b - 128, 128
      repeat
        b = byte(s, p)
        p = p + 1
        v = v + (b >= 128 and b - 128 or b) * m
        m = m * 128
      until b < 128
      b = v
    end
    n = n + 1
    r[n] = b
  end
  return r, n
end

--- Posicion de cada registro: trozo * 65536 + inicio
local function positions(data)
  local lens, n = varints(data.len)
  local pos, count, chunk, at = {}, 0, 1, 1
  for i = 1, n do
    local l = lens[i]
    if l == 0 then
      chunk, at = chunk + 1, 1
    else
      count = count + 1
      pos[count] = chunk * 65536 + at
      at = at + l - 1
    end
  end
  return pos, count
end

local baked = {decode = decode}

function baked.getStored(key)
  if key == LibQuestieDB.config.l10nHeaderKey then return tostring(LibQuestieDB.config.l10nVersion) end
end

function baked.CreateBackend(meta)
  local data = LibQuestieDB.MoPData[meta.entity]
  local constantValues = meta.constantValues
  local isTable = {}
  for f = 1, meta.fieldCount do isTable[f] = meta.types[f] == "table" end

  local idList = varints(data.ids)
  local idMap, id = {}, 0
  for i = 1, #idList do
    id = id + idList[i]
    idList[i] = id
    idMap[id] = true
  end
  local pos = positions(data)
  data.ids, data.len = nil, nil

  local lastId, lastIndex
  local function find(wanted)
    if wanted == lastId then return lastIndex end
    if not idMap[wanted] then return nil end
    local low, high = 1, #idList
    if lastIndex and idList[lastIndex + 1] == wanted then low, high = lastIndex + 1, lastIndex + 1 end
    while low < high do
      local mid = floor((low + high) / 2)
      if idList[mid] < wanted then low = mid + 1 else high = mid end
    end
    lastId, lastIndex = wanted, low
    return low
  end

  --- Trozo y posicion donde empieza un campo de tipo tabla
  local function locate(wanted, field)
    local i = find(wanted)
    if not i then return nil end
    local a, b = pos[i], pos[i + 1]
    local chunk = floor(a / 65536)
    local s, p = data[chunk], a % 65536
    local stop = b and floor(b / 65536) == chunk and b % 65536 or #s + 1
    local _
    _, p = decode(s, p)
    while p < stop do
      local f = byte(s, p)
      p = p + 1
      local len, m = 0, 1
      while true do
        local x = byte(s, p)
        p = p + 1
        if x < 128 then len = len + x * m break end
        len = len + (x - 128) * m
        m = m * 128
      end
      if f == field then return s, p end
      p = p + len
    end
  end

  local backend = {mode = "baked", hasScalarRows = true}

  function backend.scalarRow(wanted)
    local i = find(wanted)
    if not i then return nil end
    local a = pos[i]
    local row = decode(data[floor(a / 65536)], a % 65536)
    if row and constantValues then
      for fieldIndex in pairs(constantValues) do row[fieldIndex] = nil end
    end
    return row
  end

  function backend.readField(wanted, fieldIndex)
    if constantValues and constantValues[fieldIndex] ~= nil then return nil end
    if not isTable[fieldIndex] then
      local row = backend.scalarRow(wanted)
      return row and row[fieldIndex] or nil
    end
    local s, p = locate(wanted, fieldIndex)
    if s then return (decode(s, p)) end
  end

  function backend.tableProducer(wanted, fieldIndex)
    if constantValues and constantValues[fieldIndex] ~= nil then return nil end
    local s, p = locate(wanted, fieldIndex)
    if s then return function() return (decode(s, p)) end end
  end

  function backend.getAllIds() return idList, idMap end

  return backend
end

--- Columna de traducciones: grupos de 64 textos que se descifran al pedirlos
local function column(data)
  if data.whole then
    return setmetatable({}, {__index = function(t, k)
      if data.whole then
        for key, value in pairs((decode(data.whole, 1))) do rawset(t, key, value) end
        data.whole = nil
      end
      return rawget(t, k)
    end})
  end
  local pos = positions(data)
  data.len = nil
  local lastGroup, lastOffset, lastPos
  return setmetatable({}, {__index = function(_, i)
    if type(i) ~= "number" or i < 1 or i > data.n then return nil end
    local g = floor((i - 1) / 64)
    local k = i - 1 - g * 64
    local a = pos[g + 1]
    local s, p, from = data[floor(a / 65536)], a % 65536, 0
    if lastGroup == g and lastOffset <= k then p, from = lastPos, lastOffset end
    local value
    for _ = from, k do value, p = decode(s, p) end
    lastGroup, lastOffset, lastPos = g, k + 1, p
    return value
  end})
end

local blocks
--- Traducciones disponibles para un idioma (esMX sirve tambien para esES)
function baked.localeBlocks(locale)
  local source = LibQuestieDB.MoPL10n
  if not source or locale:sub(1, 2) ~= source.locale:sub(1, 2) then return {} end
  if not blocks then
    blocks = {}
    for _, entityType in ipairs(LibQuestieDB.config.entityTypes) do
      local columns = source[entityType.name]
      if columns then
        blocks[entityType.name] = {}
        for i, data in pairs(columns) do blocks[entityType.name][i] = column(data) end
      end
    end
  end
  return blocks
end

LibQuestieDB.flavor = LibQuestieDB.config.flavorByName["Mists"]
LibQuestieDB.read = LibQuestieDB.read or {}
LibQuestieDB.read.baked = baked
LibQuestieDB.mode = "baked"

return baked
