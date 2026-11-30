-- Neutze's Junk: at a vendor, sells your grey items. Plain food and drinks (no Well Fed) count as junk too, as you
-- choose: None (default), Low (all but the strongest food and the strongest drink) or All. Hold Shift when opening
-- the vendor to skip. Raw fish and cooking ingredients are never junk. Prints what it sold. With Neutze's Restock it sells first and Restock buys after.
-- Optional (off by default): keep a bag slot free. When your bags are full (after looting, or "Inventory is full"),
-- it destroys the junk stack with the lowest sell value (price x stack): greys, plain food and drinks of your choice,
-- and (switches, on by default) herbs and trade goods a vendor sells (vials, thread, flux), and on a character
-- without mana every drink. Raw fish and cooking ingredients never. It says what it destroyed. The game lets an add-on destroy only on
-- your click, so a full bag shows a Yes / No box (at most every 30 s); /np junk free or the page's button asks too.
-- Per character: NeutzePantryCharDB.junk.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Junk", 2) then return end
local GetItemInfo = BF.API.GetItemInfo
local P = BF.Printer("Neutze's Junk")

local function DB()
  NeutzePantryCharDB = NeutzePantryCharDB or {}
  local d = NeutzePantryCharDB.junk
  if not d then d = { grey = true, foodMode = "none", chat = true, trash = false, free = 1 }; NeutzePantryCharDB.junk = d end
  if not d.foodMode then           -- before 2026-11-28: food on/off plus "keep the strongest"
    d.foodMode = (not d.food) and "none" or (d.keepBest == false and "all" or "low")
    d.food, d.keepBest = nil, nil
  end
  d.free = d.free or 1
  if d.trashMore == nil then d.trashMore = true end      -- herbs and vendor trade goods (2026-11-29)
  if d.drinkNoMana == nil then d.drinkNoMana = true end  -- no mana: drinks are junk to destroy
  if d.trashSpices == nil then d.trashSpices = true end
  d.askOver = d.askOver or 100                            -- copper: by hand, ask only above this (Johannes: 1s)  -- Mild Spices may be destroyed (Johannes, 2026-11-30)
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

-- Never junk: raw fish and other cooking ingredients (Johannes, 2026-11-29). Some raw fish can be eaten
-- ("remain seated", restores health), so it would pass as plain food. Skip anything named "Raw ...", the
-- edible fish without "raw" in the name, and every trade good (class 7: meat, fish, cooking reagents).
local KEEP = { [13755] = true, [13757] = true, [13888] = true }   -- Winter Squid, Lightning Eel, Darkclaw Lobster
local function Ingredient(id)
  if KEEP[id] then return true end
  local name, _, _, _, _, _, _, _, _, _, _, classID = GetItemInfo(id)
  if classID == 7 then return true end
  return name and name:lower():find("%f[%a]raw%f[%A]") ~= nil
end

-- Trade goods a vendor sells: a few known ones, plus every trade good Junk has seen at a vendor (account-wide).
local VENDOR = { [3371] = true, [3372] = true, [8925] = true, [18256] = true,                 -- vials
  [2320] = true, [2321] = true, [4291] = true, [8343] = true, [14341] = true,                  -- thread
  [2880] = true, [3466] = true, [2324] = true, [2325] = true, [2604] = true, [2605] = true,     -- flux, bleach, dyes
  [4340] = true, [4341] = true, [4342] = true, [6260] = true, [6261] = true, [10290] = true,
  [4399] = true, [4400] = true }                                                               -- gun stocks
local function Seen()
  NeutzePantryDB = NeutzePantryDB or {}
  NeutzePantryDB.junkVendorGoods = NeutzePantryDB.junkVendorGoods or {}
  return NeutzePantryDB.junkVendorGoods
end
local function RememberVendor()
  local seen = Seen()
  for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
    local link = GetMerchantItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    if id and BF.ItemClass(id) == 7 then seen[id] = true end
  end
end
-- Herb, or a trade good a vendor sells, that may be destroyed. Never cooking: raw, spices, salt, flour, meat.
local MILD_SPICES = 2678                -- the one cooking ingredient you may destroy, if you want (switch)
local function Spare(id)
  local name, _, _, _, _, _, _, _, _, _, _, classID, sub = GetItemInfo(id)
  if classID ~= 7 or not name then return end
  local n = name:lower()
  if id == MILD_SPICES then return DB().trashSpices and "vendor" or nil end
  if n:find("%f[%a]raw%f[%A]") or BF.has(n, "spice", "salt", "flour") or KEEP[id] or sub == 8 then return end
  if sub == 9 then return "herb" end
  if VENDOR[id] or Seen()[id] then return "vendor" end
end
local function HasMana() return (UnitPowerMax("player", 0) or 0) > 0 end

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
-- per foodMode ("low": not the strongest of each kind). forTrash: also items with no sell price, and the extra
-- destroy-only candidates in the third list (herbs, vendor trade goods, drinks on a character without mana).
local function Pick(forTrash)
  local d = DB()
  local greys, plain, extra = {}, {}, {}
  local noMana = forTrash and d.drinkNoMana and not HasMana()
  for bag = 0, 4 do
    for slot = 1, (BF.GetNumSlots(bag) or 0) do
      local id, quality, count, locked, noValue = SlotInfo(bag, slot)
      if id and not locked and (forTrash or not noValue) then
        local price = select(11, GetItemInfo(id)) or 0
        if price > 0 or forTrash then
          if d.grey and quality == 0 then
            greys[#greys + 1] = { bag = bag, slot = slot, id = id, count = count or 1, price = price }
          elseif quality and quality <= 1 then
            local e = { bag = bag, slot = slot, id = id, count = count or 1, price = price }
            local spare = forTrash and d.trashMore and price > 0 and Spare(id)
            if spare then
              e.kind = spare; extra[#extra + 1] = e
            elseif (d.foodMode ~= "none" or noMana) and not Ingredient(id) then
              local _, text = BF.BagText(bag, slot)
              local kind, v = Plain(text or "")
              if kind == "drink" and noMana then
                e.kind, e.v = kind, v; extra[#extra + 1] = e
              elseif kind and d.foodMode ~= "none" then
                e.kind, e.v = kind, v; plain[#plain + 1] = e
              end
            end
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
  return greys, food, extra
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
      if n > 0 and DB().chat then P(string.format("sold %d item%s for %s.", n, n == 1 and "" or "s", BF.Money(total))) end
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
  pcall(RememberVendor)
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
-- The next thing to destroy: of all junk (greys, food and drinks, herbs, vendor trade goods), the stack with the
-- lowest sell value (Johannes, 2026-11-29: "if they are lowest price"); on a tie the weaker food first.
local function Victim()
  local greys, food, extra = Pick(true)
  local all = {}
  for _, l in ipairs({ greys, food, extra }) do for _, e in ipairs(l) do all[#all + 1] = e end end
  table.sort(all, function(a, b)
    local x, y = a.price * a.count, b.price * b.count
    if x ~= y then return x < y end
    return (a.v or 0) < (b.v or 0)
  end)
  return all[1]
end

local warned = false              -- said once per session that it asks instead
-- Forever refuses DeleteCursorItem from an add-on without your click (ADDON_ACTION_BLOCKED, seen 2026-11-29), so
-- start as blocked: a full bag asks with the Yes / No box straight away instead of trying and erroring first.
local blocked = true
local function Money(c) return BF.Money(c) end
local function Destroy(byClick, wantId)
  if InCombatLockdown() or (CursorHasItem and CursorHasItem()) then return false end
  local e = Victim()
  if wantId and e and e.id ~= wantId then          -- bags changed since you confirmed: ask again
    P("your bags changed, nothing destroyed. Try again.")
    return false
  end
  if not e then
    if byClick then P("nothing to destroy: no junk in your bags.") end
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
      if not warned then warned = true; P("your bags are full, and the game doesn't let an add-on destroy items on its own. From now on it asks you with a Yes / No box.") end
    elseif byClick then P("couldn't destroy " .. link .. ".") end
    return false
  end
  if DB().chat then P("bags full: destroyed " .. (e.count > 1 and (e.count .. "x ") or "") .. link .. (e.price > 0 and (" (worth " .. Money(e.price * e.count) .. ")") or "") .. ".") end
  return true
end
J.Destroy = Destroy
-- Destroying by hand (button, /np junk free, its key binding) asks first with Blizzard's confirm box when the stack
-- is worth more than your limit (default 1 silver, Johannes 2026-11-30); cheaper stacks go at once. A full bag
-- (fromBags) always shows the box: the game needs your click to destroy, and the click on Yes is that click.
local function AskDestroy(fromBags)
  if InCombatLockdown() then P("not in combat."); return end
  local e = Victim()
  if not e then P("nothing to destroy: no junk in your bags."); return end
  local link = select(2, GetItemInfo(e.id)) or BF.ItemName(e.id)
  if not StaticPopupDialogs or (fromBags ~= true and DB().askOver > 0 and e.price * e.count <= DB().askOver) then Destroy(true, e.id); return end
  StaticPopupDialogs.NEUTZEJUNK_DESTROY = StaticPopupDialogs.NEUTZEJUNK_DESTROY or {
    button1 = YES or "Yes", button2 = NO or "No", timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
    preferredIndex = 3,
    OnAccept = function(_, data) Destroy(true, data) end,
  }
  StaticPopupDialogs.NEUTZEJUNK_DESTROY.text = "Neutze's Junk: destroy %s?"
  local count = (e.count or 1) > 1 and (e.count .. "x ") or ""
  StaticPopup_Show("NEUTZEJUNK_DESTROY", count .. link, nil, e.id)
end
J.AskDestroy = AskDestroy

-- The game blocks DeleteCursorItem unless you click (Forever, 2026-11-30: ADDON_ACTION_BLOCKED), so once it refused,
-- a full bag shows the confirm box instead: your click on Yes is allowed to destroy.
local lastAsk = -60
local function Ask()                 -- at most every 30 s, so a "No" isn't asked again on the next bag update
  if StaticPopup_Visible and StaticPopup_Visible("NEUTZEJUNK_DESTROY") then return end
  if GetTime() - lastAsk < 30 then return end
  lastAsk = GetTime()
  AskDestroy(true)
end
local function KeepFree()
  local d = DB()
  if not d.trash or InCombatLockdown() or FreeSlots() >= d.free then return end
  if blocked then Ask(); return end
  if not Destroy(false) and blocked then Ask() end   -- one per bag update; the next update frees the next one
end

function NeutzeJunk_Free() AskDestroy() end   -- key binding (Bindings.xml)
BINDING_HEADER_NEUTZEJUNK = "Neutze's Junk"
BINDING_NAME_NEUTZEJUNK_FREE = "Destroy the cheapest junk"
BF.commands.junk = function(rest)
  if (rest or ""):find("free") then
    AskDestroy()
  else BF.Open() end
end

local tev, tq = CreateFrame("Frame"), false
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "LOOT_OPENED", "UI_ERROR_MESSAGE", "PLAYER_REGEN_ENABLED" }) do pcall(tev.RegisterEvent, tev, e) end
tev:SetScript("OnEvent", function(_, e, a, b)
  if e == "UI_ERROR_MESSAGE" then
    local msg = type(b) == "string" and b or a
    if msg ~= ERR_INV_FULL and msg ~= ERR_LOOT_GONE then return end
    if msg == ERR_INV_FULL and DB().trash and not InCombatLockdown() then
      if blocked then Ask() elseif not Destroy(false) and blocked then Ask() end
    end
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
  local t = Check(p, prev, -8, -10, "Keep a bag slot free: when your bags are full, destroy the junk stack worth the least (never raw fish or cooking ingredients)",
    function() return d.trash end, function(v) d.trash = v; if v then KeepFree() end end)
  local btn = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
  btn:SetSize(150, 22); btn:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 26, -4); btn:SetText("Destroy one now")
  btn:SetScript("OnClick", function() AskDestroy() end)
  local hint = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("LEFT", btn, "RIGHT", 8, 0); hint:SetText("or /np junk free, or a key (Key Bindings > AddOns)")
  local al = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  al:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -10); al:SetText("By hand, ask first only when the stack is worth more than")
  local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
  box:SetSize(40, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(4)
  box:SetPoint("LEFT", al, "RIGHT", 10, 0); box:SetText(tostring(math.floor(d.askOver / 100)))
  local function apply(b) local n = tonumber(b:GetText()); if n then d.askOver = n * 100 end; b:SetText(tostring(math.floor(d.askOver / 100))) end
  box:SetScript("OnEnterPressed", function(b) apply(b); b:ClearFocus() end)
  box:SetScript("OnEditFocusLost", apply)
  local sv = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  sv:SetPoint("LEFT", box, "RIGHT", 4, 0); sv:SetText("silver (0: always ask)")
  local m1 = Check(p, al, 0, -10, "Also herbs and trade goods a vendor sells (vials, thread, flux), when they are the cheapest stack",
    function() return d.trashMore end, function(v) d.trashMore = v end)
  local m2 = Check(p, m1, 0, -2, "On a character without mana, drinks are junk to destroy (whatever you chose for food)",
    function() return d.drinkNoMana end, function(v) d.drinkNoMana = v end)
  local m3 = Check(p, m2, 0, -2, "Mild Spices count as junk to destroy too (other cooking ingredients never)",
    function() return d.trashSpices end, function(v) d.trashSpices = v end)
  local e = Check(p, m3, -26, -8, "Say in chat what it sold or destroyed", function() return d.chat end, function(v) d.chat = v end)
  SEC.height = 30 + 26 + 20 + #MODES * 22 + 26 + 28 + 30 + 3 * 26 + 30
  return e
end
BF.RegisterSection(SEC)
