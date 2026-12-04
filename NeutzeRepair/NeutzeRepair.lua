-- Neutze's Repair: repairs all your gear when you open a vendor that can repair.
-- Who pays (per character): guild bank first, then your money (default) / your money first, then the guild bank /
-- only your money / only the guild bank. Hold Shift when opening the vendor to skip.
-- The guild bank pays only where the client has guild bank repairs and your rank may use them; otherwise those
-- options fall back to what is left (your money, unless you chose "guild bank only").
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Repair", 2) or BF.Replaces("Neutze's Repair", "NeutzePantry_Repair") then return end
local P = BF.Printer("Neutze's Repair")
local _, ns = ...
local L = ns.L

local MODES = {
  { key = "guildfirst", label = L["Guild bank first, then my money"] },
  { key = "minefirst",  label = L["My money first, then the guild bank"] },
  { key = "mine",       label = L["Only my money"] },
  { key = "guild",      label = L["Only the guild bank"] },
}

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.repair
  if not d then d = { on = true, mode = "guildfirst", chat = true }; NeutzePantryCharDB.repair = d end
  return d
end

local function Money(c) return BF.Money(c) end

-- How much the guild bank will pay for you today (nil: not at all).
local function GuildCanPay(cost)
  if not (IsInGuild and IsInGuild()) then return false end
  if not (CanGuildBankRepair and CanGuildBankRepair()) then return false end
  local limit = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney()
  local bank = GetGuildBankMoney and GetGuildBankMoney()
  if limit and limit >= 0 and limit < cost then return false end      -- -1 = no daily limit (guild master)
  if bank and bank > 0 and bank < cost then return false end           -- 0 = not loaded yet: let the server decide
  return true
end

local function Pay(guild, cost)
  RepairAllItems(guild and true or nil)
  -- Say it only when it happened: the vendor's repair cost is 0 afterwards.
  C_Timer.After(0.5, function()
    if not DB().chat then return end
    local failed
    if MerchantFrame and MerchantFrame:IsShown() then
      failed = ((GetRepairAllCost and GetRepairAllCost()) or 0) > 0
    else                                     -- vendor closed already: it tells no cost any more, so look at the gear
      for slot = 1, 18 do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and cur < max then failed = true; break end
      end
    end
    if failed then
      P(guild and L["not repaired: the guild bank didn't pay."] or L["not repaired."])
    else
      P((guild and L["repaired for %s from the guild bank."] or L["repaired for %s."]):format(Money(cost)))
    end
  end)
end

local function Repair()
  local d = DB()
  if not d.on or IsShiftKeyDown() or not (CanMerchantRepair and CanMerchantRepair()) then return end
  local cost, can = GetRepairAllCost()
  if not can or not cost or cost <= 0 then return end
  local mine = GetMoney() >= cost
  local guild = GuildCanPay(cost)
  local order = ({ guildfirst = { "guild", "mine" }, minefirst = { "mine", "guild" }, mine = { "mine" }, guild = { "guild" } })[d.mode]
             or { "mine" }
  for _, who in ipairs(order) do
    if who == "guild" and guild then return Pay(true, cost) end
    if who == "mine" and mine then return Pay(false, cost) end
  end
  if d.chat then
    P((d.mode == "guild" and L["not repaired: it costs %s and the guild bank can't pay it."] or L["not repaired: it costs %s and you can't pay it."]):format(Money(cost)))
  end
end
BF.Repair = Repair

local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW")
-- With Neutze's Junk installed, Junk sells first and then calls BF.RepairNow, so the money from the sale can pay the
-- repair. Without it, repair right away.
BF.RepairNow = function() Repair() end
ev:SetScript("OnEvent", function() if not BF.Junk then C_Timer.After(0.1, Repair) end end)

-- ---------- setup window (asked once per account; Core's BF.RegisterSetup) ----------
if BF.RegisterSetup then
  BF.RegisterSetup({
    key = "repair", order = 21, title = L["Neutze's Repair"],
    intro = L["What should Repair do as your standard? You can change it later on its options page."],
    build = function(ui)
      local d = DB()
      local on = ui:Check(L["Repair all my gear at every vendor that can repair"], d.on)
      ui:Text(L["Who pays:"], "GameFontNormalSmall")
      local opts = {}
      for _, m in ipairs(MODES) do opts[#opts + 1] = { m.key, m.label } end
      local mode = ui:Radio(opts, d.mode)
      local chat = ui:Check(L["Say in chat what it cost"], d.chat)
      return function() return { on = on(), mode = mode(), chat = chat() } end
    end,
    apply = function(v)
      local d = DB()
      for _, k in ipairs({ "on", "mode", "chat" }) do if v[k] ~= nil then d[k] = v[k] end end
    end,
  })
end

-- ---------- options page ----------
local function Check(parent, point, rel, x, y, text, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", rel, point, x, y)
  if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(text)
  cb:SetChecked(get())
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  if BF.Native then BF.Native(cb, fs) end
  return cb
end

local SEC = { group = "qol", display = 92, order = 96, page = L["Repair"], title = L["Repair: fix your gear at the vendor"] }
SEC.custom = function(p, h)
  local d = DB()
  if BF.SetupButton then BF.SetupButton(p, "repair", h) end
  local on = Check(p, "BOTTOMLEFT", h, 0, -6, L["Repair automatically when I open a vendor that can repair (hold Shift to skip)"],
    function() return d.on end, function(v) d.on = v end)
  local chat = Check(p, "BOTTOMLEFT", on, 0, -2, L["Say in chat what it cost"], function() return d.chat end, function(v) d.chat = v end)
  local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  t:SetPoint("TOPLEFT", chat, "BOTTOMLEFT", 0, -10); t:SetText(L["Who pays:"])
  local boxes, prev = {}, t
  for _, m in ipairs(MODES) do
    local cb = Check(p, "BOTTOMLEFT", prev, 0, -4, m.label, function() return d.mode == m.key end, function()
      d.mode = m.key
      for k, b in pairs(boxes) do b:SetChecked(k == d.mode) end
    end)
    boxes[m.key], prev = cb, cb
  end
  local note = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  note:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -10)
  note:SetWidth(BF.CONTENT_W()); note:SetJustifyH("LEFT")
  note:SetText((CanGuildBankRepair and "" or "|cffff8040" .. L["This client has no guild bank repairs, so your own money pays."] .. "|r\n")
    .. L["The guild bank pays only if your guild rank allows repairs and today's limit covers the whole bill."])
  SEC.height = 26 + 26 + 24 + #MODES * 28 + 40
  return note
end
BF.RegisterSection(SEC)
