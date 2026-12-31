--!strict
--[[
	Modular Inventory System for Roblox (Luau)

	Pure functional design:
	- Operations never mutate the input container.
	- Success returns a new container with revision + 1.
	- Failure returns a Result.err with a stable code.

	Usage:
		local Inventory = require(path.to.Inventory)
		local catalog = require(path.to.YourItemCatalog)
		local config = { Limits = { ... }, Inventory = { Slots = 24, MaxWeight = 30000, HotbarSlots = 8 } }

		local inv = Inventory.new(catalog, config)
		local result = inv.createInventory("player_123")
]]

local Result = require("./Result")
local Types = require("./Types")

type Container = Types.Container
type ItemInstance = Types.ItemInstance
type ItemDefinition = Types.ItemDefinition
type SizeClass = Types.SizeClass

export type Change = { container: Container }
export type AddChange = { container: Container, instanceIds: { string } }

local Inventory = {}
Inventory.__index = Inventory

-- Error codes (stable strings)
Inventory.Codes = table.freeze({
	INVALID_CONTAINER = "INVALID_CONTAINER",
	INVALID_SLOT = "INVALID_SLOT",
	INVALID_QUANTITY = "INVALID_QUANTITY",
	INVALID_ID = "INVALID_ID",
	INVALID_CONDITION = "INVALID_CONDITION",
	INVALID_META = "INVALID_META",
	INVALID_ITEM = "INVALID_ITEM",
	UNKNOWN_ITEM = "UNKNOWN_ITEM",
	SLOT_EMPTY = "SLOT_EMPTY",
	SLOT_OCCUPIED = "SLOT_OCCUPIED",
	NOT_ENOUGH_SPACE = "NOT_ENOUGH_SPACE",
	NOT_ENOUGH_ITEMS = "NOT_ENOUGH_ITEMS",
	TOO_HEAVY = "TOO_HEAVY",
	TOO_LARGE = "TOO_LARGE",
	STACK_FULL = "STACK_FULL",
	DUPLICATE_ID = "DUPLICATE_ID",
})

function Inventory.new(itemCatalog: any, config: any)
	local self = setmetatable({}, Inventory)
	self.catalog = itemCatalog
	self.config = config or {}
	self.limits = self.config.Limits or {
		MaxSlots = 120,
		MaxMaxWeight = 1000000,
		OverloadFactor = 1.5,
		MaxOperationQuantity = 10000,
		MaxCondition = 100,
		MaxIdLength = 64,
		MaxMetaKeys = 16,
		MaxMetaKeyLength = 40,
		MaxMetaTextLength = 200,
	}
	return self
end

-- Helpers ----------------------------------------------------------------

local function isWhole(value: any, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

local function plain(value: any): any
	return if value == 0 then 0 else value
end

local function isText(value: any, maxLength: number): boolean
	return type(value) == "string" and #value >= 1 and #value <= maxLength
end

function Inventory:getDefinition(typeId: string): ItemDefinition?
	return self.catalog.get(typeId)
end

function Inventory:weight(container: Container): number
	local total = 0
	for _, item in container.slots do
		if item then
			local def = self:getDefinition(item.typeId)
			if def then
				total += def.weight * item.quantity
			end
		end
	end
	for _, item in container.equipment do
		local def = self:getDefinition(item.typeId)
		if def then
			total += def.weight * item.quantity
		end
	end
	return total
end

function Inventory:capacity(container: Container): number
	local total = container.baseSlots
	for _, item in container.equipment do
		local def = self:getDefinition(item.typeId)
		if def and def.slotBonus then
			total += def.slotBonus
		end
	end
	return math.clamp(math.floor(total), 0, self.limits.MaxSlots)
end

function Inventory:maxWeight(container: Container): number
	local total = container.baseMaxWeight
	for _, item in container.equipment do
		local def = self:getDefinition(item.typeId)
		if def and def.weightBonus then
			total += def.weightBonus
		end
	end
	return total
end

function Inventory:hardLimit(container: Container): number
	local maxW = self:maxWeight(container)
	if container.kind == "inventory" then
		return math.floor(maxW * (self.limits.OverloadFactor or 1.5))
	end
	return maxW
end

-- Creation ----------------------------------------------------------------

function Inventory:createInventory(id: string): Result.Result<Container>
	local slots = (self.config.Inventory and self.config.Inventory.Slots) or 24
	local maxWeight = (self.config.Inventory and self.config.Inventory.MaxWeight) or 30000
	local hotbarSlots = (self.config.Inventory and self.config.Inventory.HotbarSlots) or 8

	if not isText(id, self.limits.MaxIdLength) then
		return Result.err(Inventory.Codes.INVALID_ID)
	end

	local hotbar = table.create(hotbarSlots, "")

	return Result.ok({
		id = id,
		kind = "inventory",
		revision = 0,
		baseSlots = slots,
		baseMaxWeight = plain(maxWeight),
		slots = table.create(slots, false),
		equipment = {},
		hotbar = hotbar,
		maxSize = nil,
	})
end

function Inventory:createStorage(id: string, slots: number?, maxWeight: number?, maxSize: SizeClass?): Result.Result<Container>
	slots = slots or ((self.config.Storage and self.config.Storage.Slots) or 12)
	maxWeight = maxWeight or ((self.config.Storage and self.config.Storage.MaxWeight) or 200000)

	if not isText(id, self.limits.MaxIdLength) then
		return Result.err(Inventory.Codes.INVALID_ID)
	end

	return Result.ok({
		id = id,
		kind = "storage",
		revision = 0,
		baseSlots = slots,
		baseMaxWeight = plain(maxWeight),
		slots = table.create(slots, false),
		equipment = {},
		hotbar = {},
		maxSize = maxSize,
	})
end

-- Note: Add, remove, transfer, equip etc. follow the same pure style.
-- Full operation implementations can be extended from the original Dead Horizon system.
-- This modular shell is ready to receive them while staying independent of any single game.

return Inventory
