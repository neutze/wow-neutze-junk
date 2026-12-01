# Changelog

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: raw fish and cooking ingredients are recognized on a German client (needs Neutze's Core v0.2.0 for the German word list).
- New: your own lists. `/np junk keep` and a Shift-clicked item: never sold or destroyed, even a grey. `/np junk sell` and an item: always sold at a vendor (only sold, never destroyed for being on the list). Again to take it off; `/np junk lists` shows both, and so does the Junk page.
- New: sells at most 12 stacks per vendor visit, the most valuable first, so the vendor can still buy back every one (a switch on the Junk page, on by default). The chat line says how many are left for next time.

## v0.1.1 — 2026-12-01
- Fixed: selling stops at once when a trade, the mailbox, the bank or the auction house opens, so a junk item can never go anywhere but to the vendor.
- Fixed: only trade goods a vendor has in unlimited supply are remembered as "a vendor sells this"; the remembered list starts again once.
- Fixed: "Also herbs and trade goods a vendor sells" is off for new installs (it only ever applied to "Destroy one now", after its confirm box). Your own choice stays.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- "0: always ask" now really asks before destroying, also for items with no sell price.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- "Destroy one now", `/np junk free` and its key ask before destroying anything. The automatic "keep a bag slot free" option is gone: Junk never destroys on its own.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Every price shows as gold, silver and copper, each in its coin's colour with its coin icon (Best Buys, Junk, Repair, Restock), never as a bare copper number.
- Junk: one choice for plain food and drinks (no Well Fed), used for selling and for destroying: None, Low (all but the strongest food and drink) or All.
- New add-on **Neutze's Junk** : sells your grey items when you open a vendor. Optional, off by default: also plain food and drinks that give no Well Fed, with "keep the strongest food and the strongest drink" on by default. Shift skips; prints what it sold. With Restock installed it sells first, then Restock buys.
