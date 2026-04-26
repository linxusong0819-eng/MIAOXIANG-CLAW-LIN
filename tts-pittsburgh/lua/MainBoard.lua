-- MainBoard.lua  ─ attached to the main board object
-- Listens for workers entering action zones; resolves the action.

ACTIONS = {
  A1  = { name="Mine Coal",         slots = 4, resource="coal",       per=2, cost_neutral_money=1 },
  A2  = { name="Mine Iron",         slots = 3, resource="iron",       per=2, cost_neutral_money=1 },
  A3  = { name="Quarry Limestone",  slots = 2, resource="limestone",  per=2, cost_neutral_money=1 },
  A4  = { name="Smelt Steel",       slots = 3, special="smelt" },
  A5  = { name="Build Factory",     slots = 1, special="build_factory" },
  A6  = { name="Build Bridge",      slots = 1, special="build_bridge" },
  A7  = { name="Lay Rail",          slots = 2, special="lay_rail" },
  A8  = { name="River Shipping",    slots = 99, special="river_ship" },
  A9  = { name="Rail Freight",      slots = 99, special="rail_ship" },
  A10 = { name="Hire Immigrants",   slots = 2, special="hire" },
  A11 = { name="Carnegie Library",  slots = 1, special="library" },
  A12 = { name="City Hall",         slots = 1, special="city_hall" },
  A13 = { name="Take Contract",     slots = 2, special="take_contract" },
  A14 = { name="Fulfill Contract",  slots = 99, special="fulfill" },
  A15 = { name="Pitt / Carnegie Tech", slots = 1, special="university" },
  A16 = { name="Heinz Factory",     slots = 1, special="heinz" },
  A17 = { name="Mt Washington Incline", slots = 1, special="incline" },
}

-- Each scripting zone has GMNotes "action:Ax". onObjectEnterScriptingZone fires when
-- a worker meeple is dropped into the zone.

function onObjectEnterScriptingZone(zone, obj)
  if obj.tag ~= "Figurine" then return end
  if not obj.hasTag("worker") then return end

  local note = zone.getGMNotes()
  if not note or note == "" then return end
  local _, _, action = string.find(note, "action:(A%d+)")
  if not action or not ACTIONS[action] then return end

  local color = obj.getColorTint()  -- workers are color-tinted to player color
  local owner = nearestPlayerColor(color)
  if not owner then return end

  resolveAction(action, owner, obj, zone)
end

function resolveAction(act, color, worker, zone)
  local def = ACTIONS[act]
  Global.call("util_log", "Player "..color.." → "..def.name)

  if def.resource then
    Global.call("phaseAction_giveResource", { color=color, resource=def.resource, count=def.per })

  elseif def.special == "smelt" then
    Global.call("phaseAction_smelt",        { color=color })

  elseif def.special == "build_factory" then
    Global.call("phaseAction_buildFactory", { color=color })

  elseif def.special == "build_bridge" then
    Global.call("phaseAction_buildBridge",  { color=color })

  elseif def.special == "lay_rail" then
    Global.call("phaseAction_layRail",      { color=color })

  elseif def.special == "river_ship" or def.special == "rail_ship" then
    Global.call("phaseAction_ship",         { color=color, mode=def.special })

  elseif def.special == "hire" then
    Global.call("phaseAction_hire",         { color=color })

  elseif def.special == "library" then
    Global.call("phaseAction_library",      { color=color })

  elseif def.special == "city_hall" then
    Global.call("phaseAction_cityHall",     { color=color })

  elseif def.special == "take_contract" then
    Global.call("phaseAction_takeContract", { color=color })

  elseif def.special == "fulfill" then
    Global.call("phaseAction_fulfill",      { color=color })

  elseif def.special == "university" then
    Global.call("phaseAction_university",   { color=color })

  elseif def.special == "heinz" then
    Global.call("phaseAction_heinz",        { color=color })

  elseif def.special == "incline" then
    Global.call("phaseAction_incline",      { color=color })
  end
end

function nearestPlayerColor(rgb)
  -- match worker tint to player color set
  local palette = {
    Red    = {0.85,0.15,0.15},
    Yellow = {0.95,0.80,0.10},
    Blue   = {0.20,0.40,0.85},
    Black  = {0.10,0.10,0.10},
  }
  local best, bestDist = nil, 9
  for c,p in pairs(palette) do
    local d = (p[1]-rgb.r)^2 + (p[2]-rgb.g)^2 + (p[3]-rgb.b)^2
    if d < bestDist then best = c; bestDist = d end
  end
  return best
end

function onLoad()
  print("[PGH] MainBoard.lua loaded")
end
