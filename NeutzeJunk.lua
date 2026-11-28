-- Neutze's Junk: at a vendor, sells your grey items. Plain food and drinks (no Well Fed) count as junk too, as you
-- choose: None (default), Low (all but the strongest food and the strongest drink) or All. Hold Shift when opening
-- the vendor to skip. Prints what it sold. With Neutze's Restock it sells first and Restock buys after.
-- Optional (off by default): keep a bag slot free. When your bags are full (after looting, or "Inventory is full"),
-- it destroys one junk item: the weakest plain food or drink of your choice first, else the grey with the lowest
-- sell value (price x stack), and says what it destroyed. If the game doesn't let an add-on destroy items, it says
-- so once and /np junk free (or the button on the page) does it on your click.
-- Per character: NeutzePantryCharDB.junk.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Junk", 2) then return end
local GetItemInfo = BF.API.GetItemInfo
local P = BF.Print

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.junk
  if not d then d = { grey = true, foodMode = "none", chat = true, trash = false, free = 1 }; NeutzePantryCharDB.junk = d end
  if not d.foodMode then           -- before 2026-11-28: food on/off plus "keep the strongest"
    d.foodMode = (not d.food) and "none" or (d.keepBest == false and "all" or "low")
    d.food, d.keepBest = nil, nil
  end
  d.free = d.free or 1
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

-- Junk in your bags: { bag, slot, id, count, price, kind, v }. Greys (when grey is on), and plain food and drinks
-- per foodMode ("low": not the strongest of each kind). forTrash: also items with no sell price.
local function Pick(forTrash)
  local d = DB()
  local greys, plain = {}, {}
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local id, quality, count, locked, noValue = SlotInfo(bag, slot)
      if id and not locked and (forTrash or not noValue) then
        local price = select(11, GetItemInfo(id)) or 0
        if price > 0 or forTrash then
          if d.grey and quality == 0 then
            greys[#greys + 1] = { bag = bag, slot = slot, id = id, count = count or 1, price = price }
          elseif d.foodMode ~= "none" and quality and quality <= 1 then
            local _, text = BF.BagText(bag, slot)
            local kind, v = Plain(text or "")
            if kind then plain[#plain + 1] = { bag = bag, slot = slot, id = id, count = count or 1, price = price, kind = kind, v = v } end
          end
        end
      end
    end
  end
  local food = {}
  if #plain > 0 then
    local best = {}
    for _, e in ipairs(plain) do best[e.kind] = math.max(best[e.kind] or 0, e.v) end
    for _, e in ipairs(plain) do
      if d.foodMode == "all" or e.v < best[e.kind] then food[#food + 1] = e end
    end
  end
  return greys, food
end
local function SellList()
  local greys, food = Pick(false)
  for _, e in ipairs(food) do greys[#greys + 1] = e end
  return greys
end

local J = {}
BF.Junk = J
local selling = false
function J.Sell(after)
  if selling or IsShiftKeyDown() or InCombatLockdown() then if after then after() end; return end
  local list = SellList()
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

-- ---------- keep a bag slot free ----------
local GetFree = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots
local Pickup = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
local function FreeSlots()
  local n = 0
  for bag = 0, 4 do
    local free, family = GetFree(bag)
    if (family or 0) == 0 then n = n + (free or 0) end   -- only normal bags: a quiver or soul bag holds no loot
  end
  return n
end
-- The next thing to destroy: the weakest plain food / drink (then the cheapest stack of it), else the grey with
-- the lowest sell value for the whole stack.
local function Victim()
  local greys, food = Pick(true)
  table.sort(food, function(a, b) if a.v ~= b.v then return a.v < b.v end return a.price * a.count < b.price * b.count end)
  if food[1] then return food[1] end
  table.sort(greys, function(a, b) return a.price * a.count < b.price * b.count end)
  return greys[1]
end

local blocked = false             -- the game refused: from now on only on your click
local function Money(c) return GetCoinTextureString and GetCoinTextureString(c) or (c .. "c") end
local function Destroy(byClick)
  if InCombatLockdown() or (CursorHasItem and CursorHasItem()) then return false end
  local e = Victim()
  if not e then
    if byClick then P("nothing to destroy: no grey items" .. (DB().foodMode ~= "none" and " or plain food and drinks" or "") .. " in your bags.") end
    return false
  end
  local link = select(2, GetItemInfo(e.id)) or BF.ItemName(e.id)
  ClearCursor()
  Pickup(e.bag, e.slot)
  local ok = CursorHasItem and CursorHasItem()
  if ok then
    local kind, id = GetCursorInfo()
    ok = kind == "item" and id == e.id          -- only ever delete what we picked up
    if ok then ok = pcall(DeleteCursorItem) end
  end
  if CursorHasItem and CursorHasItem() then ClearCursor(); ok = false end   -- still on the cursor: it wasn't deleted
  if ok and SlotInfo(e.bag, e.slot) == e.id and not (SlotInfo(e.bag, e.slot) == nil) then
    -- the item is back in its slot: deleting is blocked for add-ons on this client
    ok = false
  end
  if not ok then
    if not byClick and not blocked then
      blocked = true
      P("your bags are full, and the game doesn't let an add-on destroy items on its own. Type |cffffd100/np junk free|r (or make a macro of it) to destroy " .. link .. ".")
    elseif byClick then P("couldn't destroy " .. link .. ".") end
    return false
  end
  if DB().chat then P("bags full: destroyed " .. (e.count > 1 and (e.count .. "x ") or "") .. link .. (e.price > 0 and (" (worth " .. Money(e.price * e.count) .. ")") or "") .. ".") end
  return true
end
J.Destroy = Destroy

local function KeepFree()
  local d = DB()
  if not d.trash or blocked or InCombatLockdown() then return end
  if FreeSlots() < d.free then Destroy(false) end   -- one per bag update; the next update frees the next one
end

BF.commands.junk = function(rest)
  if (rest or ""):find("free") then
    if Destroy(true) then blocked = false end
  else BF.Open() end
end

local tev, tq = CreateFrame("Frame"), false
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "LOOT_OPENED", "UI_ERROR_MESSAGE", "PLAYER_REGEN_ENABLED" }) do pcall(tev.RegisterEvent, tev, e) end
tev:SetScript("OnEvent", function(_, e, a, b)
  if e == "UI_ERROR_MESSAGE" then
    local msg = type(b) == "string" and b or a
    if msg ~= ERR_INV_FULL and msg ~= ERR_LOOT_GONE then return end
    if msg == ERR_INV_FULL and DB().trash and not blocked and not InCombatLockdown() then Destroy(false) end
    return
  end
  if tq then return end
  tq = true
  C_Timer.After(0.3, function() tq = false; KeepFree() end)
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
  if BF.Native then BF.Native(cb, fs) end
  return cb
end

local SEC = { group = "qol", display = 93, order = 97, page = "Junk", title = "Junk: sell at the vendor, keep a slot free" }
local MODES = { { "none", "None" }, { "low", "Low: keep the strongest food and drink" }, { "all", "All" } }
SEC.custom = function(p, h)
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText("What counts as junk (sold at a vendor, and destroyed first when your bags are full):")
  local a = Check(p, intro, 0, -6, "Grey items", function() return d.grey end, function(v) d.grey = v end)
  local ft = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  ft:SetPoint("TOPLEFT", a, "BOTTOMLEFT", 4, -6); ft:SetText("Plain food and drinks (never Well Fed food):")
  local radios, prev = {}, ft
  for i, m in ipairs(MODES) do
    local r = CreateFrame("CheckButton", nil, p, "UIRadioButtonTemplate")
    r:SetSize(16, 16); r:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", i == 1 and 4 or 0, -6)
    local fs = r.text or r.Text or p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:ClearAllPoints(); fs:SetPoint("LEFT", r, "RIGHT", 4, 0); fs:SetFontObject("GameFontHighlightSmall"); fs:SetText(m[2])
    r:SetChecked(d.foodMode == m[1])
    r:SetScript("OnClick", function()
      d.foodMode = m[1]
      for j, x in ipairs(radios) do x:SetChecked(MODES[j][1] == d.foodMode) end
    end)
    if BF.Native then BF.Native(r, fs) end
    radios[i], prev = r, r
  end
  local t = Check(p, prev, -8, -10, "Keep a bag slot free: when your bags are full, destroy one junk item (weakest food or drink first, else the cheapest grey stack)",
    function() return d.trash end, function(v) d.trash = v; blocked = false; if v then KeepFree() end end)
  local btn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  btn:SetSize(150, 22); btn:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 26, -4); btn:SetText("Destroy one now")
  btn:SetScript("OnClick", function() if Destroy(true) then blocked = false end end)
  local hint = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("LEFT", btn, "RIGHT", 8, 0); hint:SetText("or /np junk free")
  local e = Check(p, btn, -26, -8, "Say in chat what it sold or destroyed", function() return d.chat end, function(v) d.chat = v end)
  SEC.height = 30 + 26 + 20 + #MODES * 22 + 26 + 28 + 30
  return e
end
BF.RegisterSection(SEC)
