-- TechDeck.lua  ─ attached to the innovation deck.
-- Each card's GMNotes contains the JSON record from data/tech.json.

function onLoad()
  print("[PGH] TechDeck loaded")
end

function draw(n)
  n = n or 1
  local out = {}
  for i = 1, n do
    local c = self.takeObject({
      position = { self.getPosition().x + i*0.5, self.getPosition().y + 3, self.getPosition().z },
      flip = true, smooth = true
    })
    table.insert(out, c)
  end
  return out
end

-- Apply a permanent buff or one-shot effect — gets called when a tech card lands
-- on a player board's "Innovation" zone.
function applyTechEffect(cardGuid, color)
  local card = getObjectFromGUID(cardGuid)
  if not card then return end
  local ok, rec = pcall(JSON.decode, card.getGMNotes() or "")
  if not ok or not rec then return end

  if rec.type == "oneshot" then
    if rec.effect.instant then
      if rec.effect.instant.vp then
        local v = getObjectFromGUID(Global.getTable("PLAYER_VP")[color])
        if v then v.setValue(v.getValue() + rec.effect.instant.vp) end
      end
      if rec.effect.instant.influence then
        local i = getObjectFromGUID(Global.getTable("PLAYER_INFLUENCE")[color])
        if i then i.setValue(i.getValue() + rec.effect.instant.influence) end
      end
    end
    -- conversion effects (e.g. ALCOA, Ford) prompt the player to pay manually
    card.destruct()
  else
    -- permanent: stays in tableau, modifiers read from GMNotes by other scripts
    card.addTag("tech_permanent_"..color)
  end
end
