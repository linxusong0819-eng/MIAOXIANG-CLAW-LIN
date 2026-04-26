-- EventDeck.lua  ─ attached to each of the 4 era event decks.
-- Reveals top card; the card's GMNotes is the JSON record from data/events.json.

function onLoad()
  local note = self.getGMNotes() or ""
  -- expected GMNotes: {"era":1}
  local ok, p = pcall(JSON.decode, note); if ok and p then era = p.era end
  print("[PGH] EventDeck era="..(era or "?").." loaded")
end

function reveal()
  if self.getQuantity() == 0 then return end
  local card = self.takeObject({
    position = { self.getPosition().x, self.getPosition().y + 4, self.getPosition().z + 4 },
    flip = true, smooth = true
  })
  Wait.time(function()
    if not card then return end
    local rec = nil
    local ok, p = pcall(JSON.decode, card.getGMNotes() or "")
    if ok then rec = p end
    if rec and rec.effects then
      Global.call("applyEventEffects", rec.effects)
      broadcastToAll("Event: "..(rec.name or "?").." — "..(rec.flavor or ""), {0.4,0.9,1})
    end
  end, 1.5)
end
