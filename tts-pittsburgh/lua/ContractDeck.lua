-- ContractDeck.lua  ─ attached to the contract deck object
-- Each card's GMNotes contains the JSON record from data/contracts.json.

function onLoad()
  print("[PGH] ContractDeck loaded")
end

-- Drawing a contract: triggered by Global.call("phaseAction_takeContract", {color=…})
-- so this object exposes draw(n) for that.
function draw(n)
  n = n or 1
  local out = {}
  for i = 1, n do
    local c = self.takeObject({ position = { self.getPosition().x, self.getPosition().y + 3, self.getPosition().z + i*0.5 },
                                flip = true, smooth = true })
    table.insert(out, c)
  end
  return out
end

-- Attempt to fulfill a contract: pass the card object's GMNotes; verify resources
-- are present in the player's hand zone, return reward if ok.
function attemptFulfill(card, color)
  if not card then return false, "no card" end
  local rec = nil
  local ok, parsed = pcall(JSON.decode, card.getGMNotes() or "")
  if ok then rec = parsed end
  if not rec then return false, "card data missing" end

  -- TODO: verify resources in player's hand zone, route connectivity check, etc.
  -- For TTS simplicity we trust the players to pay; this script only awards reward:
  if rec.reward then
    local money = rec.reward.money or 0
    local vp    = rec.reward.vp or 0
    if money > 0 then
      local m = getObjectFromGUID(Global.getTable("PLAYER_MONEY")[color])
      if m then m.setValue(m.getValue() + money) end
    end
    if vp > 0 then
      local v = getObjectFromGUID(Global.getTable("PLAYER_VP")[color])
      if v then v.setValue(v.getValue() + vp) end
    end
  end

  card.destruct()
  -- Inform player board
  for _,o in ipairs(getObjectsWithTag("player_board")) do
    local note = o.getGMNotes() or ""
    if string.find(note, '"color":"'..color..'"') then
      o.call("recordContractFilled")
    end
  end
  return true
end
