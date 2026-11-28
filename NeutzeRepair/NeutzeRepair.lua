-- Neutze's Repair: repairs all your gear when you open a vendor that can repair.
-- Who pays (per character): guild bank first, then your money (default) / your money first, then the guild bank /
-- only your money / only the guild bank. Hold Shift when opening the vendor to skip.
-- The guild bank pays only where the client has guild bank repairs and your rank may use them; otherwise those
-- options fall back to what is left (your money, unless you chose "guild bank only").
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Repair", 2) or BF.Replaces("Neutze's Repair", "NeutzePantry_Repair") then return end
local P = BF.Print

local MODES = {
  { key = "guildfirst", label = "Guild bank first, then my money" },
  { key = "minefirst",  label = "My money first, then the guild bank" },
  { key = "mine",       label = "Only my money" },
  { key = "guild",      label = "Only the guild bank" },
}

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.repair
  if not d then d = { on = true, mode = "guildfirst", chat = true }; NeutzePantryCharDB.repair = d end
  return d
end

local function Money(c) return GetCoinTextureString and GetCoinTextureString(c) or (c .. "c") end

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
  if DB().chat then P("repaired for " .. Money(cost) .. (guild and " from the guild bank." or ".")) end
end

local function Repair()
  local d = DB()
  if not d.on or IsShiftKeyDown() or not (CanMerchantRepair and CanMerchantRepair()) then return end
  local cost, can = GetRepairAllCost()
  if not can or not cost or cost <= 0 then return end
  local mine = GetMoney() >= cost
  local guild = GuildCanPay(cost)
  local order = ({ guildfirst = { "guild", "mine" }, minefirst = { "mine", "guild" }, mine = { "mine" }, guild = { "guild" } })[d.mode]
             or { "guild", "mine" }
  for _, who in ipairs(order) do
    if who == "guild" and guild then return Pay(true, cost) end
    if who == "mine" and mine then return Pay(false, cost) end
  end
  if d.chat then
    P("not repaired: it costs " .. Money(cost) .. (d.mode == "guild" and " and the guild bank can't pay it." or " and you can't pay it."))
  end
end
BF.Repair = Repair

local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW")
ev:SetScript("OnEvent", function() C_Timer.After(0.1, Repair) end)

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

local SEC = { group = "qol", display = 92, order = 96, page = "Repair", title = "Repair: fix your gear at the vendor" }
SEC.custom = function(p, h)
  local d = DB()
  local on = Check(p, "BOTTOMLEFT", h, 0, -6, "Repair automatically when I open a vendor that can repair (hold Shift to skip)",
    function() return d.on end, function(v) d.on = v end)
  local chat = Check(p, "BOTTOMLEFT", on, 0, -2, "Say in chat what it cost", function() return d.chat end, function(v) d.chat = v end)
  local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  t:SetPoint("TOPLEFT", chat, "BOTTOMLEFT", 0, -10); t:SetText("Who pays:")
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
  note:SetText((CanGuildBankRepair and "" or "|cffff8040This client has no guild bank repairs, so your own money pays.|r\n")
    .. "The guild bank pays only if your guild rank allows repairs and today's limit covers the whole bill.")
  SEC.height = 26 + 26 + 24 + #MODES * 28 + 40
  return note
end
BF.RegisterSection(SEC)
