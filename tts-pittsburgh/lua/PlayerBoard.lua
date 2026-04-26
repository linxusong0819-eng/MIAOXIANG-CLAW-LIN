-- PlayerBoard.lua  ─ attached to each player's industrialist board.
-- Configure in TTS by setting GMNotes to JSON: {"color":"Red"}

local color = nil
local steelTotal = 0
local bridgeCount = 0
local railCount   = 0
local fulfilledThisEra = 0
local techTableau = {}    -- list of card GUIDs in your innovation tableau
local privateContracts = {}

function onLoad(saved)
  if saved and saved ~= "" then
    local s = JSON.decode(saved); if s then
      steelTotal      = s.steelTotal      or 0
      bridgeCount     = s.bridgeCount     or 0
      railCount       = s.railCount       or 0
      fulfilledThisEra= s.fulfilledThisEra or 0
      techTableau     = s.techTableau     or {}
      privateContracts= s.privateContracts or {}
      color           = s.color
    end
  end
  if not color then
    local note = self.getGMNotes() or ""
    local ok, parsed = pcall(JSON.decode, note)
    if ok and parsed and parsed.color then color = parsed.color end
  end
  print("[PGH] PlayerBoard for "..(color or "?").." loaded")
end

function onSave()
  return JSON.encode({
    color=color, steelTotal=steelTotal, bridgeCount=bridgeCount,
    railCount=railCount, fulfilledThisEra=fulfilledThisEra,
    techTableau=techTableau, privateContracts=privateContracts
  })
end

-------------------------------------------------------------------------------
-- Phase callbacks (Global calls these by name)
-------------------------------------------------------------------------------

function onIncomePhase()
  if not color then return end
  -- $ = 3 + buildings + 2*contracts(thisEra) - pollution_level
  local buildings = countBuildings()
  local mod = (Global.getTable("state") or {}).era_modifiers or {}
  local pol = getPolValue()
  local income = 3 + buildings + 2*fulfilledThisEra - pol + (mod.income_phase_delta or 0)
  if income < 0 then income = 0 end

  local m = getObjectFromGUID(Global.getTable("PLAYER_MONEY")[color])
  if m then m.setValue(m.getValue() + income) end
  printToColor(color.." income: $"..income, color, {0.9,1,0.6})

  -- Wharf bonus: +1 free raw per wharf
  local wharves = countBuildingType("wharf")
  if wharves > 0 then
    printToColor("Wharf x"..wharves..": pick "..wharves.." free raw resources from the supply.",
      color, {0.7,0.9,1})
  end
  fulfilledThisEra = 0
end

function onProductionPhase()
  if not color then return end
  -- Coke ovens: 1 coal -> 1 coke each
  local ovens = countBuildingType("coke_oven")
  if ovens > 0 then
    printToColor("Coke ovens x"..ovens..": convert "..ovens.." coal → coke if available.",
      color, {0.8,0.7,0.5})
  end
  -- Wharves: feed market
  -- Secondaries: 2 raw -> 1 goods
  local sec = countBuildingType("secondary")
  if sec > 0 then
    printToColor("Secondary plants x"..sec..": you may convert 2 raw → 1 goods, "..sec.." times.",
      color, {0.85,0.7,0.4})
  end
end

-------------------------------------------------------------------------------
-- Action helpers (called from MainBoard via Global.call indirection)
-------------------------------------------------------------------------------

function recordSteel(n)        steelTotal  = steelTotal + n end
function recordBridge()        bridgeCount = bridgeCount + 1 end
function recordRailSegment()   railCount   = railCount + 1 end
function recordContractFilled()fulfilledThisEra = fulfilledThisEra + 1 end

function getMajorityScores()
  return { steel = steelTotal, bridges = bridgeCount, rail = railCount }
end

-------------------------------------------------------------------------------
-- Building counters (look at building tile snap points by GMNotes "btype:X")
-------------------------------------------------------------------------------

function countBuildings()
  local total = 0
  for _,o in ipairs(self.getObjects() or {}) do  -- tiles attached on the board
    local n = o.getGMNotes() or ""
    if string.find(n, "btype:") then total = total + 1 end
  end
  -- Also count tiles snapped on top via raycast
  local hits = Physics.cast({ origin = self.getPosition(), direction={0,1,0}, type=2,
                              max_distance=1, size=self.getBounds().size })
  for _,h in ipairs(hits) do
    if h.hit_object and h.hit_object ~= self then
      if string.find(h.hit_object.getGMNotes() or "", "btype:") then total = total + 1 end
    end
  end
  return total
end

function countBuildingType(t)
  local n = 0
  local hits = Physics.cast({ origin = self.getPosition(), direction={0,1,0}, type=2,
                              max_distance=1, size=self.getBounds().size })
  for _,h in ipairs(hits) do
    if h.hit_object then
      local gm = h.hit_object.getGMNotes() or ""
      if string.find(gm, "btype:"..t) then n = n + 1 end
    end
  end
  return n
end

function getPolValue()
  local pg = Global.getTable("PLAYER_POLLUTION")[color]
  local p = pg and getObjectFromGUID(pg) or nil
  return p and p.getValue() or 0
end
