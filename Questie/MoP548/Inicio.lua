-- Arranque: se ejecuta al final, con las bibliotecas ya cargadas.
setfenv(1, QuestieMoPEnv.MoPDefine)
local G = _G
local LD = LibStub("LibDeflate", true)
if LD then
  C_EncodingUtil.CompressString = function(s) return LD:CompressDeflate(s) end
  C_EncodingUtil.DecompressString = function(s) return LD:DecompressDeflate(s) end
end
-- Questie usa su propia copia de las bibliotecas: se traen los tipos de letra y sonidos que otros
-- addons hayan registrado en la biblioteca comun.
do
  local mine = LibStub("LibSharedMedia-3.0", true)
  local shared = G.LibStub and G.LibStub("LibSharedMedia-3.0", true)
  local function Import()
    shared = shared or G.LibStub and G.LibStub("LibSharedMedia-3.0", true)
    if not mine or not shared or mine == shared then return end
    for _, kind in ipairs({"font", "sound", "statusbar", "border", "background"}) do
      for name, path in pairs(shared:HashTable(kind) or {}) do
        if type(path) == "string" and not (mine:HashTable(kind) or {})[name] then mine:Register(kind, name, path) end
      end
    end
  end
  Import()
  local f = G.CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGIN")
  f:SetScript("OnEvent", Import)
end
