# Roblox Inventory System

**v1.0.0** — A clean, modular inventory system for Roblox (Luau).

Built so you can drop it into any game without bringing the whole original project with it.  
You provide your own item catalog and balancing numbers — the system handles containers, weight, slots, equipment and error handling.

## Why this exists

Many Roblox inventories are tightly coupled to one game. This one was extracted from a larger project and cleaned up so other developers can actually use it.

- Pure functions (you always get a new container back)
- Revision number on every successful change
- Weight + overload support
- Size limits for storages
- Equipment and hotbar ready
- Stable error codes instead of random strings

## Quick start

```luau
local Inventory = require(game.ReplicatedStorage.InventorySystem.Inventory)
local catalog = require(game.ReplicatedStorage.InventorySystem.ExampleCatalog)

local config = {
	Inventory = { Slots = 24, MaxWeight = 30000, HotbarSlots = 8 },
	Storage = { Slots = 12, MaxWeight = 200000 },
	Limits = {
		MaxSlots = 120,
		OverloadFactor = 1.5,
		MaxCondition = 100,
		MaxIdLength = 64,
	},
}

local inv = Inventory.new(catalog, config)

local result = inv:createInventory("player_42")
if result.ok then
	print("Created inventory, revision:", result.value.revision)
else
	warn("Failed:", result.code)
end
```

## What you need to provide

Your catalog module only needs one function:

```luau
function catalog.get(typeId: string)
	return {
		weight = 250,          -- grams
		maxStack = 10,
		size = "small",        -- optional: "small" | "medium" | "large"
		equipSlot = "torso",   -- optional
		slotBonus = 4,         -- optional
		weightBonus = 2000,    -- optional
	}
end
```

Everything else (names, descriptions, effects, icons, etc.) stays in your game.

## Current status

Core creation and query functions are included and ready to use.  
Full add / remove / transfer / equip operations follow the same style and can be added later without changing the public API.

## Credits

Wenn du dieses System in deinem Spiel oder Projekt verwendest, erwähne bitte **emilwernerpfeifer** in den Credits / About / Beschreibung.

## License

MIT — use it, change it, ship it.
