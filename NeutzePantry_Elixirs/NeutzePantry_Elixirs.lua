local BF = NeutzePantry
BF.RegisterSection({ page="Elixirs", sortBySpec=true, display=3, kind="elixir", title="Elixirs", noun="elixir", order=40,
  classify = function(name, text, use, deals)
    if BF.has(name, "elixir") and use ~= "" and not deals then return use end
  end,
  cats = {
    { key="fire",   macro="NPelFire",       label="Fire Power",   words={"fire damage", "fire spell"} },
    { key="frost",  macro="NPelFrost",      label="Frost Power",  words={"frost damage", "frost spell"} },
    { key="shadow", macro="NPelShadow",     label="Shadow Power", words={"shadow damage", "shadow spell"} },
    { key="heal",   macro="NPelHeal",    label="Healing",      words=BF.HEAL_WORDS },
    { key="sp",     macro="NPelSP", label="Spell Power",  words=BF.SP_WORDS },
    { key="ap",     macro="NPelAP",         label="Attack Power", words={"attack power"} },
    { key="agi",    macro="NPelAgi",    label="Agility",      words={"agility"} },
    { key="str",    macro="NPelStr",   label="Strength",     words={"strength"} },
    { key="hp",     macro="NPelHP",     label="Health",       words={"maximum health", "max health"} },
    { key="regen",  macro="NPelHP5",      label="Health Regen", words={"health every 5", "health per 5", "health regeneration"} },
    { key="mp5",    macro="NPelMP5",        label="Mana Regen",   words={"mana every 5", "mana per 5"} },
    { key="armor",  macro="NPelArmor",      label="Armor",        words={"armor"} },
    { key="int",    macro="NPelInt",  label="Intellect",    words={"intellect"} },
    { key="sta",    macro="NPelSta",    label="Stamina",      words={"stamina"} },
    { key="spi",    macro="NPelSpi",     label="Spirit",       words={"spirit"} },
  }})
