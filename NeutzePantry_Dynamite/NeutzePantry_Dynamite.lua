local BF = NeutzePantry
BF.RegisterSection({ page="Explosives", display=6, kind="explosive", title="Engineering explosives", noun="explosive", order=10, useMax=true,
  classify = function(name, text, use, deals)
    if deals and BF.has(name, "dynamite", "bomb", "grenade", "sapper", "explosive", "land mine", "charge") then return use end
  end,
  cats = {
    { key="grenade",  macro="NPexStun",  label="Stun bomb", words={"stun"} },
    { key="dynamite", macro="NPexDyn", label="Dynamite",       words={"dynamite"}, byName=true },
    { key="bomb",     macro="NPexBomb",     label="Bomb / other",   words={"damage"} },
  }})
