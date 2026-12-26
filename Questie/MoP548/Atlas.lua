setfenv(1, QuestieMoPEnv.MoPDefine)
local floor, char, byte, concat = math.floor, string.char, string.byte, table.concat
-------------------------------------------------------------------- imagenes
-- nombre moderno -> {archivo, ancho, alto, izq, der, arr, aba, modo, r, g, b}
local I = "Interface\\"
local HL = {I .. "QuestFrame\\UI-QuestTitleHighlight", 128, 16, 0, 1, 0, 1, "ADD"}
local LINE = {I .. "Buttons\\WHITE8X8", 128, 1, 0, 1, 0, 1, "BLEND", 0.45, 0.42, 0.36}
local BU, BD, BX, BH = I .. "Buttons\\UI-Panel-Button-Up", I .. "Buttons\\UI-Panel-Button-Down", I .. "Buttons\\UI-Panel-Button-Disabled", I .. "Buttons\\UI-Panel-Button-Highlight"
local OT, OI = I .. "OptionsFrame\\UI-OptionsFrame-ActiveTab", I .. "OptionsFrame\\UI-OptionsFrame-InActiveTab"
local CB = I .. "CharacterFrame\\UI-Party-Background"
local A = {
  ["Options_List_Hover"] = HL,
  ["Options_List_Active"] = {HL[1], 128, 16, 0, 1, 0, 1, "ADD", 1, 0.82, 0},
  ["Options_HorizontalDivider"] = LINE,
  ["Objective-Header"] = {I .. "QuestFrame\\UI-QuestTitleHighlight", 256, 32, 0, 1, 0, 1, "ADD", 0.9, 0.7, 0.2},
  ["checkbox-minimal"] = {I .. "Buttons\\UI-CheckBox-Up", 26, 26},
  ["Minimal_SliderBar_Button"] = {I .. "Buttons\\UI-SliderBar-Button-Horizontal", 24, 24},
  ["Minimal_SliderBar_Left"] = {I .. "Buttons\\WHITE8X8", 1, 4, 0, 1, 0, 1, "BLEND", 0.3, 0.28, 0.24},
  ["Minimal_SliderBar_Right"] = {I .. "Buttons\\WHITE8X8", 1, 4, 0, 1, 0, 1, "BLEND", 0.3, 0.28, 0.24},
  ["_Minimal_SliderBar_Middle"] = {I .. "Buttons\\WHITE8X8", 32, 4, 0, 1, 0, 1, "BLEND", 0.3, 0.28, 0.24},
  ["128-RedButton-Left"] = {BU, 12, 22, 0, 0.09375, 0, 0.6875}, ["128-RedButton-Right"] = {BU, 12, 22, 0.53125, 0.625, 0, 0.6875}, ["_128-RedButton-Center"] = {BU, 56, 22, 0.09375, 0.53125, 0, 0.6875},
  ["128-RedButton-Left-Pressed"] = {BD, 12, 22, 0, 0.09375, 0, 0.6875}, ["128-RedButton-Right-Pressed"] = {BD, 12, 22, 0.53125, 0.625, 0, 0.6875}, ["_128-RedButton-Center-Pressed"] = {BD, 56, 22, 0.09375, 0.53125, 0, 0.6875},
  ["128-RedButton-Left-Disabled"] = {BX, 12, 22, 0, 0.09375, 0, 0.6875}, ["128-RedButton-Right-Disabled"] = {BX, 12, 22, 0.53125, 0.625, 0, 0.6875}, ["_128-RedButton-Center-Disabled"] = {BX, 56, 22, 0.09375, 0.53125, 0, 0.6875},
  ["128-RedButton-Highlight"] = {BH, 80, 22, 0, 0.625, 0, 0.6875, "ADD"},
  ["Trinket-Frame"] = {I .. "Buttons\\UI-Quickslot2", 34, 34, 0.15, 0.85, 0.15, 0.85}, ["UI-HUD-Minimap-Frame-Cycle"] = {I .. "Buttons\\UI-Quickslot2", 34, 34, 0.15, 0.85, 0.15, 0.85},
  ["common-button-dropdown-open"] = {I .. "Buttons\\UI-MinusButton-Up", 16, 16}, ["common-button-dropdown-closed"] = {I .. "Buttons\\UI-PlusButton-Up", 16, 16},
  ["bags-icon-addslots"] = {I .. "PaperDollInfoFrame\\Character-Plus", 16, 16},
  ["common-icon-redx"] = {I .. "RaidFrame\\ReadyCheck-NotReady", 16, 16}, ["transmog-icon-hidden"] = {I .. "Buttons\\UI-GroupLoot-Pass-Up", 17, 17},
  ["common-dropdown-icon-radialtick-yellow"] = {I .. "Buttons\\UI-RadioButton", 16, 16, 0.25, 0.5, 0, 1}, ["gamepad-flyout-circular-slot-normal"] = {I .. "Buttons\\UI-RadioButton", 16, 16, 0, 0.25, 0, 1},
  ["Options_Tab_Left"] = {OI, 20, 24, 0, 0.15625, 0, 1}, ["Options_Tab_Middle"] = {OI, 64, 24, 0.15625, 0.84375, 0, 1}, ["Options_Tab_Right"] = {OI, 20, 24, 0.84375, 1, 0, 1},
  ["Options_Tab_Active_Left"] = {OT, 20, 24, 0, 0.15625, 0, 1}, ["Options_Tab_Active_Middle"] = {OT, 64, 24, 0.15625, 0.84375, 0, 1}, ["Options_Tab_Active_Right"] = {OT, 20, 24, 0.84375, 1, 0, 1},
}
-- boton de reproducir: la flecha de avance ya mira a la derecha
for _, k in ipairs({"", "-Pressed", "-Disabled", "-Highlight"}) do
  local f = k == "-Highlight" and "UI-Common-MouseHilight" or "UI-SpellbookIcon-NextPage-" .. (k == "" and "Up" or k == "-Pressed" and "Down" or "Disabled")
  A["128-RedButton-ArrowDown" .. k] = {I .. "Buttons\\" .. f, 32, 32, 0, 1, 0, 1, k == "-Highlight" and "ADD" or "BLEND"}
end
for class, c in pairs(CLASS_ICON_TCOORDS or {}) do A["classicon-" .. class:lower()] = {I .. "Glues\\CharacterCreate\\UI-CharacterCreate-Classes", 64, 64, c[1], c[2], c[3], c[4]} end
MoPAtlas = A
C_Texture = {GetAtlasInfo = function(name)
  local a = A[name]
  if not a then return nil end
  return {file = a[1], width = a[2], height = a[3], leftTexCoord = a[4] or 0, rightTexCoord = a[5] or 1, topTexCoord = a[6] or 0, bottomTexCoord = a[7] or 1}
end}
function CreateAtlasMarkup(name, h, w, x, y)
  local a = A[name]
  if not a then return "" end
  return ("|T%s:%d:%d:%d:%d|t"):format(a[1], h or 0, w or h or 0, x or 0, y or 0)
end
-------------------------------------------------------------------- mensajes entre jugadores
C_EncodingUtil = {}

do
  local set = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local rev = {}
  for i = 1, 64 do rev[byte(set, i)] = i - 1 end
  function C_EncodingUtil.EncodeBase64(s)
    local o = {}
    for i = 1, #s, 3 do
      local a, b, c = byte(s, i, i + 2)
      local n = a * 65536 + (b or 0) * 256 + (c or 0)
      local p, q, r, t = floor(n / 262144), floor(n / 4096) % 64, floor(n / 64) % 64, n % 64
      o[#o + 1] = set:sub(p + 1, p + 1) .. set:sub(q + 1, q + 1) .. (b and set:sub(r + 1, r + 1) or "=") .. (c and set:sub(t + 1, t + 1) or "=")
    end
    return concat(o)
  end
  function C_EncodingUtil.DecodeBase64(s)
    local o, n, k = {}, 0, 0
    for i = 1, #s do
      local v = rev[byte(s, i)]
      if v then
        n = n * 64 + v
        k = k + 1
        if k == 4 then
          o[#o + 1] = char(floor(n / 65536), floor(n / 256) % 256, n % 256)
          n, k = 0, 0
        end
      elseif byte(s, i) > 32 and byte(s, i) ~= 61 then
        error("base64")
      end
    end
    if k == 3 then n = n * 64; o[#o + 1] = char(floor(n / 65536), floor(n / 256) % 256) elseif k == 2 then o[#o + 1] = char(floor(n / 16)) end
    return concat(o)
  end
end
do -- compresion "deflate": se escribe sin comprimir (bloques almacenados) y se lee cualquiera
  function C_EncodingUtil.CompressString(s)
    local o, i = {}, 1
    repeat
      local part = s:sub(i, i + 65534)
      i = i + 65535
      local n = #part
      o[#o + 1] = char(i > #s and 1 or 0, n % 256, floor(n / 256), 255 - n % 256, 255 - floor(n / 256)) .. part
    until i > #s
    return concat(o)
  end
  local function tree(len, n)
    local count, nxt, code = {}, {}, 0
    for i = 0, 15 do count[i] = 0 end
    for i = 0, n - 1 do count[len[i] or 0] = count[len[i] or 0] + 1 end
    count[0] = 0
    for i = 1, 15 do code = (code + count[i - 1]) * 2; nxt[i] = code end
    local t = {}
    for i = 1, 15 do t[i] = {} end
    for i = 0, n - 1 do
      local l = len[i] or 0
      if l > 0 then t[l][nxt[l]] = i; nxt[l] = nxt[l] + 1 end
    end
    return t
  end
  local LB, LE, DB, DE = {}, {}, {}, {}
  do
    local b = 3
    for i = 0, 27 do local e = i < 8 and 0 or floor((i - 4) / 4); LB[i], LE[i] = b, e; b = b + 2 ^ e end
    LB[28], LE[28] = 258, 0
    b = 1
    for i = 0, 29 do local e = i < 4 and 0 or floor((i - 2) / 2); DB[i], DE[i] = b, e; b = b + 2 ^ e end
  end
  local ORDER = {16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15}
  local function inflate(s, pos)
    local acc, nb = 0, 0
    local out, n, flushed = {}, 0, {}
    local function bits(k)
      while nb < k do
        local c = byte(s, pos)
        if not c then error("deflate") end
        pos = pos + 1
        acc = acc + c * 2 ^ nb
        nb = nb + 8
      end
      local m = 2 ^ k
      local r = acc % m
      acc = (acc - r) / m
      nb = nb - k
      return r
    end
    local function sym(t)
      local code = 0
      for l = 1, 15 do
        code = code * 2 + bits(1)
        local v = t[l][code]
        if v then return v end
      end
      error("deflate")
    end
    local fixL, fixD
    repeat
      local final, kind = bits(1), bits(2)
      if kind == 0 then
        acc, nb = 0, 0
        local a, b, c, d = byte(s, pos, pos + 3)
        if not d or a + c ~= 255 or b + d ~= 255 then error("deflate") end
        local len = a + b * 256
        if pos + 3 + len > #s then error("deflate") end
        for i = 1, len do n = n + 1; out[n] = byte(s, pos + 3 + i) end
        pos = pos + 4 + len
      elseif kind == 3 then error("deflate")
      else
        local L, D
        if kind == 1 then
          if not fixL then
            local l = {}
            for i = 0, 287 do l[i] = i < 144 and 8 or i < 256 and 9 or i < 280 and 7 or 8 end
            fixL = tree(l, 288)
            l = {}
            for i = 0, 29 do l[i] = 5 end
            fixD = tree(l, 30)
          end
          L, D = fixL, fixD
        else
          local nl, nd, nc = bits(5) + 257, bits(5) + 1, bits(4) + 4
          local l = {}
          for i = 1, nc do l[ORDER[i]] = bits(3) end
          local ct = tree(l, 19)
          local all, i = {}, 0
          while i < nl + nd do
            local v = sym(ct)
            if v < 16 then all[i] = v; i = i + 1
            else
              local r, w = 0, 0
              if v == 16 then w = all[i - 1] or error("deflate"); r = bits(2) + 3 elseif v == 17 then r = bits(3) + 3 else r = bits(7) + 11 end
              for _ = 1, r do all[i] = w; i = i + 1 end
            end
          end
          local dl = {}
          for k = 0, nd - 1 do dl[k] = all[nl + k] end
          L, D = tree(all, nl), tree(dl, nd)
        end
        while true do
          local v = sym(L)
          if v < 256 then n = n + 1; out[n] = v
          elseif v == 256 then break
          else
            v = v - 257
            local len = LB[v] + bits(LE[v])
            local d = sym(D)
            local dist = DB[d] + bits(DE[d])
            if dist > n then error("deflate") end
            for _ = 1, len do n = n + 1; out[n] = out[n - dist] end
          end
        end
      end
    until final == 1
    for i = 1, n, 200 do flushed[#flushed + 1] = char(unpack(out, i, math.min(n, i + 199))) end
    return concat(flushed)
  end
  function C_EncodingUtil.DecompressString(s)
    local a, b = byte(s, 1, 2)
    if a and b and a % 16 == 8 and (a * 256 + b) % 31 == 0 then
      local ok, r = pcall(inflate, s, 3)
      if ok then return r end
    end
    return inflate(s, 1)
  end
end
do -- CBOR
  local function head(t, n)
    t = t * 32
    if n < 24 then return char(t + n) elseif n < 256 then return char(t + 24, n) elseif n < 65536 then return char(t + 25, floor(n / 256), n % 256)
    elseif n < 4294967296 then return char(t + 26, floor(n / 16777216), floor(n / 65536) % 256, floor(n / 256) % 256, n % 256) end
    local h, l = floor(n / 4294967296), n % 4294967296
    return char(t + 27, floor(h / 16777216), floor(h / 65536) % 256, floor(h / 256) % 256, h % 256, floor(l / 16777216), floor(l / 65536) % 256, floor(l / 256) % 256, l % 256)
  end
  local function dbl(v)
    local sign = 0
    if v < 0 then sign = 128; v = -v end
    local m, e = math.frexp(v)
    if v == 0 then m, e = 0, 0 else m = (m * 2 - 1) * 2 ^ 52; e = e + 1022 end
    local r = {}
    for i = 8, 3, -1 do r[i] = m % 256; m = floor(m / 256) end
    r[2] = (e % 16) * 16 + m
    r[1] = sign + floor(e / 16)
    return char(251, unpack(r, 1, 8))
  end
  local function enc(v, o)
    local t = type(v)
    if t == "string" then o[#o + 1] = head(3, #v); o[#o + 1] = v
    elseif t == "number" then
      if v == floor(v) and math.abs(v) < 2 ^ 53 then o[#o + 1] = v >= 0 and head(0, v) or head(1, -1 - v) else o[#o + 1] = dbl(v) end
    elseif t == "boolean" then o[#o + 1] = char(v and 245 or 244)
    elseif t == "table" then
      local n = 0
      for _ in pairs(v) do n = n + 1 end
      if n == #v then
        o[#o + 1] = head(4, n)
        for i = 1, n do enc(v[i], o) end
      else
        o[#o + 1] = head(5, n)
        for k, x in pairs(v) do enc(k, o); enc(x, o) end
      end
    else o[#o + 1] = char(246) end
  end
  function C_EncodingUtil.SerializeCBOR(v) local o = {} enc(v, o) return concat(o) end
  function C_EncodingUtil.DeserializeCBOR(s)
    local p = 1
    local BREAK = {}
    local rd
    local function num(n) local r = 0 for _ = 1, n do local c = byte(s, p) or error("cbor"); r = r * 256 + c; p = p + 1 end return r end
    function rd()
      local h = byte(s, p) or error("cbor")
      p = p + 1
      local t, a = floor(h / 32), h % 32
      if t == 7 then
        if a == 20 then return false elseif a == 21 then return true elseif a == 22 or a == 23 then return nil elseif a == 31 then return BREAK
        elseif a == 25 or a == 26 or a == 27 then
          local eb, mb, by = a == 25 and 5 or a == 26 and 8 or 11, a == 25 and 10 or a == 26 and 23 or 52, a == 25 and 2 or a == 26 and 4 or 8
          local hi = num(2)
          local sign = hi >= 32768 and -1 or 1
          hi = hi % 32768
          local rest = 15 - eb
          local e, m = floor(hi / 2 ^ rest), hi % 2 ^ rest
          for _ = 3, by do m = m * 256 + num(1) end
          local bias = 2 ^ (eb - 1) - 1
          if e == 0 then return sign * m * 2 ^ (1 - bias - mb) elseif e == 2 ^ eb - 1 then return m == 0 and sign * math.huge or 0 / 0 end
          return sign * (1 + m / 2 ^ mb) * 2 ^ (e - bias)
        end
        error("cbor")
      end
      local n
      if a < 24 then n = a elseif a == 24 then n = num(1) elseif a == 25 then n = num(2) elseif a == 26 then n = num(4) elseif a == 27 then n = num(8) elseif a ~= 31 then error("cbor") end
      if t == 0 then return n elseif t == 1 then return -1 - n
      elseif t == 2 or t == 3 then
        if not n then local o = {} while true do local x = rd() if x == BREAK then return concat(o) end o[#o + 1] = x end end
        if p + n - 1 > #s then error("cbor") end
        local r = s:sub(p, p + n - 1)
        p = p + n
        return r
      elseif t == 4 then
        local r, i = {}, 0
        while not n or i < n do local x = rd() if x == BREAK then break end i = i + 1; r[i] = x end
        return r
      elseif t == 5 then
        local r, i = {}, 0
        while not n or i < n do local k = rd() if k == BREAK then break end local v = rd() if k ~= nil then r[k] = v end i = i + 1 end
        return r
      end
      return rd()
    end
    return rd()
  end
end
do -- JSON
  local ESC = {b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/"}
  local function utf(c)
    if c < 128 then return char(c) elseif c < 2048 then return char(192 + floor(c / 64), 128 + c % 64)
    elseif c < 65536 then return char(224 + floor(c / 4096), 128 + floor(c / 64) % 64, 128 + c % 64) end
    return char(240 + floor(c / 262144), 128 + floor(c / 4096) % 64, 128 + floor(c / 64) % 64, 128 + c % 64)
  end
  function C_EncodingUtil.DeserializeJSON(s)
    local p = 1
    local value
    local function ws() p = s:find("[^ \t\r\n]", p) or #s + 1 end
    local function str()
      local o = {}
      p = p + 1
      while true do
        local q = s:find('["\\]', p) or error("json")
        o[#o + 1] = s:sub(p, q - 1)
        if byte(s, q) == 34 then p = q + 1 return concat(o) end
        local e = s:sub(q + 1, q + 1)
        if e == "u" then
          local c = tonumber(s:sub(q + 2, q + 5), 16) or error("json")
          p = q + 6
          if c >= 55296 and c < 56320 and s:sub(p, p + 1) == "\\u" then
            local d = tonumber(s:sub(p + 2, p + 5), 16) or error("json")
            c = 65536 + (c - 55296) * 1024 + (d - 56320)
            p = p + 6
          end
          o[#o + 1] = utf(c)
        else o[#o + 1] = ESC[e] or error("json"); p = q + 2 end
      end
    end
    function value()
      ws()
      local c = s:sub(p, p)
      if c == "{" then
        local r = {}
        p = p + 1
        ws()
        if s:sub(p, p) == "}" then p = p + 1 return r end
        while true do
          ws()
          if s:sub(p, p) ~= '"' then error("json") end
          local k = str()
          ws()
          if s:sub(p, p) ~= ":" then error("json") end
          p = p + 1
          r[k] = value()
          ws()
          local d = s:sub(p, p)
          p = p + 1
          if d == "}" then return r elseif d ~= "," then error("json") end
        end
      elseif c == "[" then
        local r, n = {}, 0
        p = p + 1
        ws()
        if s:sub(p, p) == "]" then p = p + 1 return r end
        while true do
          n = n + 1
          r[n] = value()
          ws()
          local d = s:sub(p, p)
          p = p + 1
          if d == "]" then return r elseif d ~= "," then error("json") end
        end
      elseif c == '"' then return str()
      elseif s:sub(p, p + 3) == "true" then p = p + 4 return true
      elseif s:sub(p, p + 4) == "false" then p = p + 5 return false
      elseif s:sub(p, p + 3) == "null" then p = p + 4 return nil end
      local n = s:match("^-?%d+%.?%d*[eE]?[+-]?%d*", p) or error("json")
      p = p + #n
      return tonumber(n) or error("json")
    end
    local r = value()
    ws()
    if p <= #s then error("json") end
    return r
  end
end
