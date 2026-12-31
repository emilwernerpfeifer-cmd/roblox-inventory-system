# Roblox Inventory System

Modular, pure-functional inventory for Roblox (Luau).

Extracted and cleaned from the Dead Horizon project so it can be dropped into other games without the original game’s data or systems.

## Features

- Immutable operations (never mutates the container you pass in)
- Revision counter on every successful change
- Weight + overload support (inventories can go over 100 %)
- Size classes (`small` / `medium` / `large`) for storages
- Stacking, equipment slots, hotbar
- Stable error codes via `Result`
- Game-agnostic – you provide the item catalog and config

## Quick start

```luau
local Inventory = require(script.Parent.Inventory)
local catalog = require(script.Parent.YourItemCatalog) -- must have .get(typeId)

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
	print(result.value.revision) -- 0
end
```

## Item Catalog contract

Your catalog module must expose:

```luau
function catalog.get(typeId: string): ItemDefinition?
```

`ItemDefinition` should at least contain:
- `weight: number`
- `maxStack: number`
- optional `size`, `equipSlot`, `slotBonus`, `weightBonus`, `hasCondition`

## Status

This is a clean modular foundation based on the original Dead Horizon inventory logic.
Core creation and query functions are included. Full add / remove / transfer / equip operations can be added following the same pure style.

## License

MIT
