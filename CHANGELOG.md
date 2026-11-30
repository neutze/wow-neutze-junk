# Changelog

## v0.1.0 — 2026-11-30
- "0: always ask" now really asks before destroying, also for items with no sell price.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- "Destroy one now", `/np junk free` and its key ask before destroying anything. The automatic "keep a bag slot free" option is gone: Junk never destroys on its own.
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- Every price shows as gold, silver and copper, each in its coin's colour with its coin icon (Best Buys, Junk, Repair, Restock), never as a bare copper number.
- Junk: one choice for plain food and drinks (no Well Fed), used for selling and for destroying: None, Low (all but the strongest food and drink) or All. New, off by default: **keep a bag slot free**. When your bags are full it destroys one junk item, the weakest plain food or drink first, else the grey stack with the lowest sell value, and says what it destroyed. If the client doesn't let add-ons destroy items, it says so once; `/np junk free` or the "Destroy one now" button does it on your click.
- New add-on **Neutze's Junk** : sells your grey items when you open a vendor. Optional, off by default: also plain food and drinks that give no Well Fed, with "keep the strongest food and the strongest drink" on by default. Shift skips; prints what it sold. With Restock installed it sells first, then Restock buys.
