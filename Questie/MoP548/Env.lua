-- Capa de compatibilidad para Mists of Pandaria 5.4.8 (18414).
-- Todo lo que falta en este cliente vive en una tabla privada, no en el espacio global,
-- para no afectar a la interfaz del juego ni a otros addons.
local _G = _G
local rawset, rawget, type, select, pairs = rawset, rawget, type, select, pairs
local env = {}
QuestieMoPEnv = env
setmetatable(env, {__index = _G, __newindex = _G})
rawset(env, "_G", _G)
-- Las capas siguientes definen "globales" que en realidad van a env.
rawset(env, "MoPDefine", setmetatable({}, {
  __index = env,
  __newindex = function(_, k, v) rawset(env, k, v) end,
}))
setfenv(1, env.MoPDefine)

function MoPSafe(f, ...)
  local ok, err = pcall(f, ...)
  if not ok then
    if MoPNote then MoPNote("error: " .. tostring(err)) end
    local h = geterrorhandler()
    if h then h(err) end
  end
  return ok
end

function CallErrorHandler(...) return geterrorhandler()(...) end

function xpcall(f, handler, ...)
  local n = select("#", ...)
  if n == 0 then return _G.xpcall(f, handler) end
  local args = {...}
  return _G.xpcall(function() return f(unpack(args, 1, n)) end, handler)
end

-- hooksecurefunc: entiende tambien las funciones de la tabla privada
local realHook = _G.hooksecurefunc
function hooksecurefunc(a, b, c)
  if type(a) == "string" then
    local own = rawget(env, a)
    if own ~= nil then
      realHook(env, a, b)
    end
    if type(_G[a]) == "function" and _G[a] ~= own then
      realHook(a, b)
    end
    return
  end
  return realHook(a, b, c)
end

table = setmetatable({
  freeze = function(t) return t end,
  create = function() return {} end,
  wipe = wipe,
  unpack = unpack,
  pack = function(...) return {n = select("#", ...), ...} end,
}, {__index = _G.table})
