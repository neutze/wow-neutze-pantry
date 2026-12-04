# Neutze's Junk

Sells your grey items at any vendor, and plain food and drinks without Well Fed if you like (none by default, all but the strongest, or all). On a character without mana it can sell plain drinks too (a switch). Hold Shift when opening the vendor to skip. At most 12 stacks per visit (a switch), so the vendor can buy back every one.

Your lists: `/np junk keep` and a Shift-clicked item is never sold or destroyed; `/np junk sell` and an item is always sold at a vendor. Again to take it off; `/np junk lists` shows both. With Neutze's Restock it sells first and Restock buys after. Needs Neutze's Core. /np

## Destroying junk

"Destroy one now" (the button on the Junk page, `/np junk free`, or a key under Key Bindings > AddOns) picks one junk stack and, after you confirm, puts it on your cursor: click the ground and confirm in the game's own delete box (the game does not let add-ons delete items), or right-click to keep it. With "Bags full" switched on, the same confirm box comes up by itself when your bags are full, at most once every 30 seconds. Junk never destroys anything without your clicks, never in combat, and (a switch, on by default) never in a capital city or a rest area such as an inn, where a bank character may stand.

Which stack it picks, as a chart:

```mermaid
flowchart TD
    A["You press Destroy one now, or your bags are full"] --> B{"In combat, a capital city or a rest area?"}
    B -- yes --> X["Nothing is destroyed"]
    B -- no --> C["Look at every stack in your bags"]
    C --> D{"On your keep list, green or better, a quest item, ammunition, a reagent, a bag, a profession tool, campfire wood or flint, raw fish, a cooking ingredient or Well Fed food?"}
    D -- yes --> K["Never destroyed"]
    D -- no --> E{"Which way of choosing is on?"}
    E -- "Cheapest junk (default)" --> F["Candidates: greys, the plain food and drinks you chose to sell, and with their switches herbs and vendor trade goods, and drinks on a character without mana or Mild Spices (both off by default)"]
    E -- "Worth the least of everything" --> G["Candidates: greys, white gear, white trade goods, spare plain food and drink"]
    G --> H["Keep your best food stack, and your best drink stack if you use mana"]
    H --> I{"Spare potions switched on?"}
    I -- yes --> J["Add potions: keep your best healing potion, and your best mana potion if you use mana. Elixirs, flasks, scrolls and other consumables always stay"]
    I -- no --> L
    J --> L["Value of each stack: Auctionator price if known, or the vendor price if higher, times the stack size"]
    F --> M["Value of each stack: vendor price times the stack size"]
    L --> N["The stack worth the least is offered"]
    M --> N
    N --> O{"You click Yes?"}
    O -- no --> X
    O -- yes --> P["The stack goes on your cursor: click the ground and confirm in the game's delete box"]
```

Needs **Neutze's Core** ([NeutzePantry](https://github.com/neutze/wow-neutze-pantry/tree/main/NeutzePantry)).

It reads the game's item and spell texts, so it needs an English or German game client.

Part of the Neutze add-ons for WoW Forever. They all come in one download, [Neutze's Pantry](https://github.com/neutze/wow-neutze-pantry) on CurseForge; switch off the ones you don't want in the AddOns list.

## Feedback and wishes

Feedback and wishes are welcome. Leave a comment on the Neutze's Pantry page on CurseForge or open an issue on GitHub. I read every one, and they decide what goes into the next version.
