--!strict
--[[
	Minimal example catalog.
	Replace this with your own game's items.
	Must implement .get(typeId) -> definition or nil
]]

local ExampleCatalog = {}

local items = {
	wood = { weight = 200, maxStack = 20, size = "medium" },
	stone = { weight = 400, maxStack = 15, size = "medium" },
	apple = { weight = 100, maxStack = 10, size = "small" },
	bandage = { weight = 50, maxStack = 10, size = "small" },
	backpack = { weight = 1200, maxStack = 1, size = "large", equipSlot = "backpack", slotBonus = 8, weightBonus = 8000 },
}

function ExampleCatalog.get(typeId: string)
	return items[typeId]
end

return ExampleCatalog
