local BF = NeutzePantry
BF.RegisterSection({ page="Flasks", sortBySpec=true, display=4, kind="flask", title="Flasks", noun="flask", order=30,
  classify = function(name, text, use, deals)
    if BF.has(name, "flask") and use ~= "" and not deals then return use end
  end,
  cats = {
    { key="sp",     macro="NPflSP", label="Spell Power",   words=BF.SP_WORDS },
    { key="heal",   macro="NPflHeal",    label="Healing",       words=BF.HEAL_WORDS },
    { key="ap",     macro="NPflAP",         label="Attack Power",  words={"attack power"} },
    { key="hp",     macro="NPflHP",     label="Health",        words={"maximum health", "max health"} },
    { key="mana",   macro="NPflMana",       label="Mana",          words={"maximum mana", "max mana", "mana every 5", "mana per 5"} },
    { key="res",    macro="NPflResist",     label="Resistance",    words={"resistance"} },
    { key="immune", macro="NPflPetrify",    label="Petrification", words={"immune", "stone"} },
    { key="agi",    macro="NPflAgi",    label="Agility",       words={"agility"} },
    { key="str",    macro="NPflStr",   label="Strength",      words={"strength"} },
    { key="sta",    macro="NPflSta",    label="Stamina",       words={"stamina"} },
    { key="int",    macro="NPflInt",  label="Intellect",     words={"intellect"} },
  }})
