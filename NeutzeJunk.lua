-- Neutze's Junk: at a vendor, sells your grey items. Optional (off by default): also plain food and drinks that
-- give no Well Fed buff, either all of them or (default when on) all but the strongest one of each, so the best
-- food and the best drink stay in your bags. Hold Shift when opening the vendor to skip. Prints what it sold.
-- With Neutze's Restock it sells first and Restock buys after, so freed slots are used and nothing just bought
-- is sold again. Per character: NeutzePantryCharDB.junk.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Junk", 2) then return end
local GetItemInfo = BF.API.GetItemInfo
local P = BF.Print

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.junk
  if not d then d = { grey = true, food = false, keepBest = true, chat = true }; NeutzePantryCharDB.junk = d end
  return d
end

local function Value(use) local m = 0; for s in (use:gsub(",", "")):gmatch("(%d+)") do m = math.max(m, tonumber(s)) end; return m end
-- "food" or "drink" with its strength, for plain food / drinks (you sit to eat or drink, no Well Fed).
local function Plain(text)
  local p = text:find("use:", 1, true)
  local use = p and text:sub(p) or ""
  if use == "" or not text:find("remain seated", 1, true) or text:find("well fed", 1, true) then return end
  if use:find("mana", 1, true) then return "drink", Value(use) end
  if use:find("health", 1, true) then return "food", Value(use) end
end

local function SlotInfo(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local i = C_Container.GetContainerItemInfo(bag, slot)
    if i then return i.itemID, i.quality, i.stackCount, i.isLocked, i.hasNoValue end
    return
  end
  local _, count, locked, quality, _, _, link, _, noValue, id = GetContainerItemInfo(bag, slot)
  return id or (link and tonumber(link:match("item:(%d+)"))), quality, count, locked, noValue
end
local UseItem = (C_Container and C_Container.UseContainerItem) or UseContainerItem

-- What to sell: { bag, slot, id, count, price }.
local function Pick()
  local d = DB()
  local list, plain = {}, {}
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local id, quality, count, locked, noValue = SlotInfo(bag, slot)
      if id and not locked and not noValue then
        local price = select(11, GetItemInfo(id)) or 0
        if price > 0 then
          if d.grey and quality == 0 then
            list[#list + 1] = { bag = bag, slot = slot, id = id, count = count or 1, price = price }
          elseif d.food then
            local _, text = BF.BagText(bag, slot)
            local kind, v = Plain(text or "")
            if kind then plain[#plain + 1] = { bag = bag, slot = slot, id = id, count = count or 1, price = price, kind = kind, v = v } end
          end
        end
      end
    end
  end
  if #plain > 0 then
    local best = {}
    if d.keepBest then for _, e in ipairs(plain) do best[e.kind] = math.max(best[e.kind] or 0, e.v) end end
    for _, e in ipairs(plain) do
      if not d.keepBest or e.v < best[e.kind] then list[#list + 1] = e end
    end
  end
  return list
end

local J = {}
BF.Junk = J
local selling = false
function J.Sell(after)
  if selling or IsShiftKeyDown() or InCombatLockdown() then if after then after() end; return end
  local list = Pick()
  if #list == 0 then if after then after() end; return end
  selling = true
  local k, total, n = 0, 0, 0
  local function step()
    k = k + 1
    local e = list[k]
    if not e or not MerchantFrame or not MerchantFrame:IsShown() then
      selling = false
      if n > 0 and DB().chat then P(string.format("sold %d item%s for %s.", n, n == 1 and "" or "s", GetCoinTextureString and GetCoinTextureString(total) or (total .. "c"))) end
      if after then C_Timer.After(0.5, after) end
      return
    end
    local id = SlotInfo(e.bag, e.slot)
    if id == e.id then
      UseItem(e.bag, e.slot)
      n, total = n + e.count, total + e.price * e.count
    end
    C_Timer.After(0.2, step)
  end
  step()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("MERCHANT_SHOW"); ev:RegisterEvent("MERCHANT_CLOSED")
ev:SetScript("OnEvent", function(_, e)
  if e == "MERCHANT_CLOSED" then selling = false; return end
  C_Timer.After(0.1, function() J.Sell(BF.RestockNow) end)   -- Restock waits for us when we are installed
end)

-- ---------- options page ----------
local function Check(parent, rel, x, y, text, get, set)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", rel, "BOTTOMLEFT", x, y)
  if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(text)
  cb:SetChecked(get())
  cb:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
  return cb
end

local SEC = { group = "qol", display = 93, order = 97, page = "Junk", title = "Junk: sell at the vendor" }
SEC.custom = function(p, h)
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText("When you open a vendor, sell (hold Shift to skip):")
  local a = Check(p, intro, 0, -6, "Grey items (junk)", function() return d.grey end, function(v) d.grey = v end)
  local b = Check(p, a, 0, -2, "Plain food and drinks (no Well Fed)", function() return d.food end, function(v) d.food = v end)
  local c = Check(p, b, 24, -2, "but keep the strongest food and the strongest drink", function() return d.keepBest end, function(v) d.keepBest = v end)
  local e = Check(p, c, -24, -6, "Say in chat what it sold for", function() return d.chat end, function(v) d.chat = v end)
  SEC.height = 30 + 4 * 26
  return e
end
BF.RegisterSection(SEC)
