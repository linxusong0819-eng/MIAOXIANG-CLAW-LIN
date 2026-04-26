-- Global.lua  ─ Pittsburgh: City of Steel
-- Master state machine + setup. Paste into TTS Global script slot.

-------------------------------------------------------------------------------
-- 1.  Configuration (GUIDs are placeholders — fill in after building the save)
-------------------------------------------------------------------------------

GUIDS = {
  mainBoard      = "MMMMMM",
  contractDeck   = "CONDCK",
  techDeck       = "TECDCK",
  eventDeckEra1  = "EVTDK1",
  eventDeckEra2  = "EVTDK2",
  eventDeckEra3  = "EVTDK3",
  eventDeckEra4  = "EVTDK4",

  market_slots   = { "MKT001","MKT002","MKT003","MKT004","MKT005","MKT006","MKT007" },
  expo_slots     = { "EXP001","EXP002","EXP003","EXP004","EXP005","EXP006" },

  era_track      = "ERATRK",
  round_track    = "RNDTRK",
  phase_track    = "PHSTRK",
  start_player   = "SPLAY1",  -- Smithfield Bridge token

  startButton    = "BTNGO1",
  passButton     = "BTNPS1",
  scoreButton    = "BTNSC1",
}

-- Counters (Numeric Counters / scripted UI)
PLAYER_MONEY     = { Red="MNYRED", Yellow="MNYYLW", Blue="MNYBLU", Black="MNYBLK" }
PLAYER_VP        = { Red="VPRED",  Yellow="VPYLW",  Blue="VPBLU",  Black="VPBLK"  }
PLAYER_POLLUTION = { Red="POLRED", Yellow="POLYLW", Blue="POLBLU", Black="POLBLK" }
PLAYER_INFLUENCE = { Red="INFRED", Yellow="INFYLW", Blue="INFBLU", Black="INFBLK" }

BAG_COAL      = "BAGCOL"
BAG_IRON      = "BAGIRN"
BAG_LIMESTONE = "BAGLST"
BAG_STEEL     = "BAGSTL"
BAG_COKE      = "BAGCOK"
BAG_GOODS     = "BAGGDS"
BAG_POLLUTION = "BAGPOL"

-------------------------------------------------------------------------------
-- 2.  Game state
-------------------------------------------------------------------------------

state = {
  started      = false,
  era          = 0,           -- 1..4
  round        = 0,           -- 1..4
  phase        = "lobby",     -- lobby / income / action / production / market / cleanup
  activePlayer = nil,
  passed       = {},          -- color -> bool (action phase pass tracking)
  era_modifiers = {},         -- merged modifiers from current event
  data = {                    -- loaded from JSON via WebRequest or paste-in
    contracts = nil,
    tech      = nil,
    events    = nil,
    scoring   = nil,
    buildings = nil,
    neighborhoods = nil,
  }
}

PHASES = {"income","action","production","market","cleanup"}

-------------------------------------------------------------------------------
-- 3.  onLoad — wire up the start button
-------------------------------------------------------------------------------

function onLoad(savedState)
  if savedState and savedState ~= "" then
    state = JSON.decode(savedState)
  end

  printToAll("Pittsburgh: City of Steel — ready. Host presses START.", {1,0.6,0})

  -- Bind start button
  local startBtn = getObjectFromGUID(GUIDS.startButton)
  if startBtn then
    startBtn.clearButtons()
    startBtn.createButton({
      label = "START GAME", click_function = "uiStart",
      function_owner = self, position = {0,0.2,0},
      width=900, height=300, font_size=200, color={0.7,0.1,0.1},
      font_color={1,1,1}, tooltip="Host only"
    })
  end

  local passBtn = getObjectFromGUID(GUIDS.passButton)
  if passBtn then
    passBtn.clearButtons()
    passBtn.createButton({
      label = "PASS", click_function = "uiPass",
      function_owner = self, position = {0,0.2,0},
      width=600, height=200, font_size=140, color={0.2,0.6,0.2},
      font_color={1,1,1}
    })
  end

  local scoreBtn = getObjectFromGUID(GUIDS.scoreButton)
  if scoreBtn then
    scoreBtn.clearButtons()
    scoreBtn.createButton({
      label = "FINAL SCORE", click_function = "uiFinalScore",
      function_owner = self, position = {0,0.2,0},
      width=800, height=250, font_size=160, color={0.2,0.2,0.7},
      font_color={1,1,1}
    })
  end

  refreshHUD()
end

function onSave()
  return JSON.encode(state)
end

-------------------------------------------------------------------------------
-- 4.  UI handlers
-------------------------------------------------------------------------------

function uiStart(_, color)
  if state.started then
    printToColor("Game already started.", color, {1,0.4,0.4})
    return
  end
  if not Player[color].host then
    printToColor("Only host can start.", color, {1,0.4,0.4})
    return
  end
  startGame()
end

function uiPass(_, color)
  if not state.started then return end
  if state.phase ~= "action" then
    printToColor("PASS only matters in Action Phase.", color, {1,0.5,0})
    return
  end
  state.passed[color] = true
  printToAll(color .. " passed.", {0.6,0.6,0.6})
  if allPassed() then advancePhase() end
end

function uiFinalScore(_, color)
  if not Player[color].host then return end
  finalScore()
end

-------------------------------------------------------------------------------
-- 5.  Setup
-------------------------------------------------------------------------------

function startGame()
  state.started = true
  state.era     = 1
  state.round   = 1
  state.phase   = "income"
  state.passed  = {}

  printToAll("Pittsburgh: City of Steel — game start!", {0.95,0.7,0.2})

  -- Shuffle decks
  local toShuffle = { GUIDS.contractDeck, GUIDS.techDeck,
                      GUIDS.eventDeckEra1, GUIDS.eventDeckEra2,
                      GUIDS.eventDeckEra3, GUIDS.eventDeckEra4 }
  for _, g in ipairs(toShuffle) do
    local d = getObjectFromGUID(g); if d then d.shuffle() end
  end

  Wait.time(function() dealMarketContracts() end, 1.5)
  Wait.time(function() dealExpoTech()        end, 2.5)
  Wait.time(function() revealEraEvent(1)     end, 3.5)
  Wait.time(function() distributeStartingResources() end, 4.5)
  Wait.time(function() refreshHUD(); broadcastPhase() end, 5.5)
end

function dealMarketContracts()
  local deck = getObjectFromGUID(GUIDS.contractDeck)
  if not deck then return end
  for i, slot in ipairs(GUIDS.market_slots) do
    if i > 5 then break end
    local s = getObjectFromGUID(slot)
    if s then deck.takeObject({ position = s.getPosition(), flip = true, smooth = true }) end
  end
end

function dealExpoTech()
  local deck = getObjectFromGUID(GUIDS.techDeck)
  if not deck then return end
  for i, slot in ipairs(GUIDS.expo_slots) do
    local s = getObjectFromGUID(slot)
    if s then deck.takeObject({ position = s.getPosition(), flip = true, smooth = true }) end
  end
end

function revealEraEvent(era)
  local g = ({GUIDS.eventDeckEra1,GUIDS.eventDeckEra2,
              GUIDS.eventDeckEra3,GUIDS.eventDeckEra4})[era]
  local deck = getObjectFromGUID(g)
  if not deck then return end
  local card = deck.takeObject({ position = {0,3,0}, flip = true, smooth = true })
  printToAll("Era "..({"I","II","III","IV"})[era].." event revealed.", {0.4,0.9,1})
  -- Modifiers parsed from card.GMNotes (JSON of effects)
  if card and card.getGMNotes() ~= "" then
    local ok, parsed = pcall(JSON.decode, card.getGMNotes())
    if ok and parsed and parsed.effects then
      applyEventEffects(parsed.effects)
    end
  end
end

function distributeStartingResources()
  local seated = {}
  for _,c in ipairs({"Red","Yellow","Blue","Black"}) do
    if Player[c].seated then table.insert(seated,c) end
  end
  local n = #seated
  local give = {
    [1] = { money=8,  coal=1, iron=1, limestone=0, workers=3 },
    [2] = { money=9,  coal=1, iron=1, limestone=1, workers=3 },
    [3] = { money=10, coal=1, iron=1, limestone=1, workers=4 },
    [4] = { money=12, coal=2, iron=1, limestone=1, workers=4 },
  }
  local pkg = give[n] or give[2]
  for _,c in ipairs(seated) do
    grantResources(c, pkg)
  end
end

function grantResources(color, pkg)
  local moneyCounter = getObjectFromGUID(PLAYER_MONEY[color])
  if pkg.money and moneyCounter then
    moneyCounter.setValue((moneyCounter.getValue() or 0) + pkg.money)
  end
  for _,r in ipairs({"coal","iron","limestone","steel","coke","goods"}) do
    if pkg[r] and pkg[r] > 0 then
      spawnResourceOnPlayerBoard(color, r, pkg[r])
    end
  end
end

function spawnResourceOnPlayerBoard(color, resId, count)
  local bagGuid = ({coal=BAG_COAL,iron=BAG_IRON,limestone=BAG_LIMESTONE,
                    steel=BAG_STEEL,coke=BAG_COKE,goods=BAG_GOODS})[resId]
  if not bagGuid then return end
  local bag = getObjectFromGUID(bagGuid)
  if not bag then return end
  -- Drop on player hand zone offset (TTS handles snap)
  local handPos = Player[color].getHandTransform() and
                  Player[color].getHandTransform().position or {0,5,0}
  for i = 1, count do
    bag.takeObject({ position = { handPos.x, handPos.y + 1, handPos.z + i*0.6 } })
  end
end

-------------------------------------------------------------------------------
-- 6.  Phase machine
-------------------------------------------------------------------------------

function advancePhase()
  local idx = 0
  for i,p in ipairs(PHASES) do if p == state.phase then idx = i end end
  if idx == #PHASES then
    -- Cleanup just finished → next round / era
    nextRound()
    return
  end
  state.phase = PHASES[idx + 1]
  state.passed = {}
  broadcastPhase()
  runPhase()
end

function broadcastPhase()
  broadcastToAll(string.format("=== Era %s | Round %d | Phase: %s ===",
    ({"I","II","III","IV"})[state.era] or "?", state.round, state.phase),
    {0.2, 0.85, 1.0})
  refreshHUD()
end

function runPhase()
  if     state.phase == "income"     then phaseIncome()
  elseif state.phase == "action"     then phaseAction()
  elseif state.phase == "production" then phaseProduction()
  elseif state.phase == "market"     then phaseMarket()
  elseif state.phase == "cleanup"    then phaseCleanup() end
end

-------------------------------------------------------------------------------
-- 7.  Phase implementations
-------------------------------------------------------------------------------

function phaseIncome()
  -- $ = 3 + buildings - pollution + 2*contractsFulfilledThisEra
  -- We rely on each PlayerBoard's onIncomePhase() callback (if its script defines it).
  for _,c in ipairs(seatedColors()) do
    local boardGuid = Global.getTable("PLAYER_BOARDS") and Global.getTable("PLAYER_BOARDS")[c]
    if boardGuid then
      local b = getObjectFromGUID(boardGuid)
      if b and b.getVar("onIncomePhase") then b.call("onIncomePhase") end
    end
  end
  Wait.time(advancePhase, 3)
end

function phaseAction()
  -- Players act in turn; each PASS sets state.passed; allPassed() advances.
  local seated = seatedColors()
  state.activePlayer = seated[1]
  printToAll("Action phase — place workers, click PASS when done.", {1,0.9,0.5})
end

function phaseProduction()
  -- Auto: coke ovens, wharves, secondaries
  for _,c in ipairs(seatedColors()) do
    local boardGuid = (Global.getTable("PLAYER_BOARDS") or {})[c]
    if boardGuid then
      local b = getObjectFromGUID(boardGuid)
      if b and b.getVar("onProductionPhase") then b.call("onProductionPhase") end
    end
  end
  Wait.time(advancePhase, 4)
end

function phaseMarket()
  printToAll("Market phase — sell raw at $1, steel at $3 (each player limited). Old contract slot 5 will be discarded.", {0.7,1,0.7})
  -- Players may interact via their board's market UI.
  Wait.time(function()
    -- Discard market slot 5
    local slot = getObjectFromGUID(GUIDS.market_slots[5])
    if slot then
      local hits = Physics.cast({
        origin = slot.getPosition(), direction = {0,1,0}, type=2, max_distance=1, size={2,1,2}
      })
      for _,h in ipairs(hits) do
        if h.hit_object and h.hit_object.tag == "Card" then h.hit_object.destruct() end
      end
    end
    advancePhase()
  end, 6)
end

function phaseCleanup()
  -- 1. recall workers (worker bag has tag "worker")
  for _,obj in ipairs(getObjectsWithTag("worker")) do
    -- send back to player's worker pool — handled per-player
    if obj.getVar("home_pool") then
      local home = obj.getTable("home_pool")
      if home and home.position then obj.setPositionSmooth(home.position) end
    end
  end

  -- 2. pollution check
  for _,c in ipairs(seatedColors()) do
    local pol = getObjectFromGUID(PLAYER_POLLUTION[c])
    if pol then
      local v = pol.getValue() or 0
      if v >= 9 then
        getObjectFromGUID(PLAYER_VP[c]).setValue(getObjectFromGUID(PLAYER_VP[c]).getValue() - 2)
        broadcastToColor("Pollution >=9: -2 VP", c, {1,0.4,0.4})
      end
      if v >= 6 then
        broadcastToColor("Pollution >=6: lose 1 worker (return to bag)", c, {1,0.4,0.4})
      end
    end
  end

  -- 3. rotate start player
  Wait.time(advanceRound, 2)
end

function advanceRound()
  state.round = state.round + 1
  if state.round > 4 then
    advanceEra()
    return
  end
  state.phase = "income"
  state.passed = {}
  broadcastPhase()
  runPhase()
end

function advanceEra()
  if state.era >= 4 then
    finalScore()
    return
  end
  -- Mid-era scoring (II, III)
  if state.era == 2 or state.era == 3 then
    midEraScore()
  end
  state.era = state.era + 1
  state.round = 1
  state.phase = "income"
  state.passed = {}
  state.era_modifiers = {}
  revealEraEvent(state.era)
  broadcastPhase()
  Wait.time(runPhase, 3)
end

function midEraScore()
  printToAll("Mid-era scoring: steel & bridge majorities.", {0.4,0.9,1})
  -- Pseudo: query player boards for steelTotal and bridgeCount, award
end

-------------------------------------------------------------------------------
-- 8.  Event modifier merge
-------------------------------------------------------------------------------

function applyEventEffects(eff)
  state.era_modifiers = {}
  if eff.immediate then
    if eff.immediate.all_players_gain then
      for _,c in ipairs(seatedColors()) do grantResources(c, eff.immediate.all_players_gain) end
    end
    if eff.immediate.all_players_lose then
      for _,c in ipairs(seatedColors()) do
        if eff.immediate.all_players_lose.workers then
          broadcastToColor("Lose 1 worker.", c, {1,0.4,0.4})
        end
        if eff.immediate.all_players_lose.money then
          local m = getObjectFromGUID(PLAYER_MONEY[c])
          if m then m.setValue(math.max(0, m.getValue() - eff.immediate.all_players_lose.money)) end
        end
      end
    end
  end
  if eff.era_modifier then
    state.era_modifiers = eff.era_modifier
  end
end

-------------------------------------------------------------------------------
-- 9.  HUD (XML UI)
-------------------------------------------------------------------------------

function refreshHUD()
  local txt = string.format(
    "Era %s  |  Round %d / 4  |  Phase: %s",
    ({"I","II","III","IV"})[state.era or 1] or "—",
    state.round or 0, state.phase or "—")
  UI.setXml([[
    <Defaults>
      <Text fontSize="40" color="#FFD96A" font="font_teutonic-arctic"/>
    </Defaults>
    <Panel position="0 380 -10" width="1400" height="80" color="rgba(0,0,0,0.6)">
      <Text id="phaseTxt" alignment="MiddleCenter">]]..txt..[[</Text>
    </Panel>
  ]])
end

-------------------------------------------------------------------------------
-- 10. Helpers
-------------------------------------------------------------------------------

function seatedColors()
  local out = {}
  for _,c in ipairs({"Red","Yellow","Blue","Black"}) do
    if Player[c].seated then table.insert(out, c) end
  end
  return out
end

function allPassed()
  for _,c in ipairs(seatedColors()) do
    if not state.passed[c] then return false end
  end
  return true
end

-------------------------------------------------------------------------------
-- 11. Final scoring
-------------------------------------------------------------------------------

function finalScore()
  printToAll("=== FINAL SCORING ===", {1,0.85,0})
  -- 1. money / 10
  for _,c in ipairs(seatedColors()) do
    local m = getObjectFromGUID(PLAYER_MONEY[c])
    local vp = getObjectFromGUID(PLAYER_VP[c])
    if m and vp then
      local bonus = math.floor(m.getValue() / 10)
      vp.setValue(vp.getValue() + bonus)
      printToColor("Money/10 → +"..bonus.." VP", c, {1,0.9,0.4})
    end
  end
  -- 2-N. majorities — compute by querying player boards (boards expose steelTotal etc.)
  -- TODO: extend with actual majority math when player boards are wired.
  printToAll("Final scores updated. Highest VP wins. (Tiebreak: steel total)", {1,0.85,0})
end
