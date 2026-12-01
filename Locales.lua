-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L
local locale = GetLocale()
if locale == "deDE" then
  L["sold %d item for %s."] = "%d Gegenstand für %s verkauft."
  L["sold %d items for %s."] = "%d Gegenstände für %s verkauft."
  L["your bags changed, nothing destroyed. Try again."] = "deine Taschen haben sich geändert, nichts zerstört. Versuch es noch einmal."
  L["nothing to destroy: no junk in your bags."] = "nichts zu zerstören: kein Plunder in deinen Taschen."
  L["couldn't destroy %s."] = "konnte %s nicht zerstören."
  L["destroyed %s."] = "%s zerstört."
  L["(worth %s)"] = "(Wert %s)"
  L["not in combat."] = "nicht im Kampf."
  L["destroy %s?"] = "%s zerstören?"
  L["Destroy the cheapest junk"] = "Den billigsten Plunder zerstören"
  L["Junk"] = "Plunder"
  L["Junk: sell at the vendor, destroy the cheapest"] = "Plunder: beim Händler verkaufen, den billigsten zerstören"
  L["None"] = "Nichts"
  L["Low: keep the strongest food and drink"] = "Schwache: das stärkste Essen und Trinken behalten"
  L["All"] = "Alles"
  L["What counts as junk (sold at a vendor, and destroyed first when your bags are full):"] = "Was als Plunder zählt (beim Händler verkauft und zuerst zerstört, wenn die Taschen voll sind):"
  L["Grey items"] = "Graue Gegenstände"
  L["Plain food and drinks (never Well Fed food):"] = "Einfaches Essen und Trinken (nie Essen mit Satt-Buff):"
  L["Bags full? Destroy the junk stack worth the least (never raw fish or cooking ingredients):"] = "Taschen voll? Den Plunderstapel mit dem geringsten Wert zerstören (nie rohen Fisch oder Kochzutaten):"
  L["Destroy one now"] = "Jetzt einen zerstören"
  L["or /np junk free, or a key (Key Bindings > AddOns)"] = "oder /np junk free, oder eine Taste (Tastaturbelegung > AddOns)"
  L["By hand, ask first only when the stack is worth more than"] = "Von Hand erst fragen, wenn der Stapel mehr wert ist als"
  L["silver (0: always ask)"] = "Silber (0: immer fragen)"
  L["Also herbs and trade goods a vendor sells (vials, thread, flux), when they are the cheapest stack"] = "Auch Kräuter und Handwerkswaren, die ein Händler verkauft (Phiolen, Faden, Flussmittel), wenn sie der billigste Stapel sind"
  L["On a character without mana, drinks are junk to destroy (whatever you chose for food)"] = "Auf einem Charakter ohne Mana sind Getränke Plunder zum Zerstören (egal, was du beim Essen gewählt hast)"
  L["Mild Spices count as junk to destroy too (other cooking ingredients never)"] = "Milde Gewürze zählen auch als Plunder zum Zerstören (andere Kochzutaten nie)"
  L["Say in chat what it sold or destroyed"] = "Im Chat sagen, was verkauft oder zerstört wurde"
end
