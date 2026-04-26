-- Util.lua  ─ shared helpers, attached to a hidden helper object
-- Other scripts call: Global.call("util_xxx", {args})

util = {}

function util.log(msg)
  print("[PGH] " .. tostring(msg))
  broadcastToAll("[PGH] " .. tostring(msg), {0.9, 0.7, 0.2})
end

function util.shuffleDeck(guid)
  local d = getObjectFromGUID(guid)
  if d then d.shuffle() end
end

function util.dealCards(deckGuid, n, target)
  local d = getObjectFromGUID(deckGuid)
  if not d then return {} end
  local cards = {}
  for i = 1, n do
    local c = d.takeObject({ position = target, smooth = true })
    table.insert(cards, c)
  end
  return cards
end

function util.broadcastPhase(era, round, phase)
  broadcastToAll(
    string.format("Era %s | Round %d | Phase: %s", util.romanize(era), round, phase),
    {0.2, 0.8, 1.0})
end

function util.romanize(n)
  return ({"I","II","III","IV"})[n] or tostring(n)
end

function util.playerColors()
  -- Return the list of seated player colors (Red/Yellow/Blue/Black for this game)
  local seated = {}
  for _, c in ipairs({"Red","Yellow","Blue","Black"}) do
    if Player[c].seated then table.insert(seated, c) end
  end
  return seated
end

function util.spawnResource(resId, position, count)
  -- Pull from a Bag named "bag_<resId>"; bags are tagged with GMNotes "bag:resId"
  local bagGuid = Global.getVar("BAG_" .. string.upper(resId))
  if not bagGuid then
    util.log("Missing bag for resource " .. resId)
    return
  end
  local bag = getObjectFromGUID(bagGuid)
  for i = 1, (count or 1) do
    bag.takeObject({ position = { position.x, position.y + 1 + i*0.2, position.z } })
  end
end

function util.giveMoney(color, amount)
  -- TTS Numeric Counter on each player's mat: GUID stored in Global.PLAYER_MONEY[color]
  local g = Global.getTable("PLAYER_MONEY")[color]
  local c = getObjectFromGUID(g)
  if c then c.setValue(c.getValue() + amount) end
end

function util.giveVP(color, amount)
  local g = Global.getTable("PLAYER_VP")[color]
  local c = getObjectFromGUID(g)
  if c then c.setValue(c.getValue() + amount) end
end

function util.givePollution(color, amount)
  local g = Global.getTable("PLAYER_POLLUTION")[color]
  local c = getObjectFromGUID(g)
  if c then c.setValue(c.getValue() + amount) end
end

function onLoad()
  util.log("Util.lua loaded")
end
