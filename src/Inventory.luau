--!strict
--[[
	Modular Inventory System for Roblox (Luau)

	Design goals:
	- Pure functions: never mutate the container you pass in
	- Success → new container with revision + 1
	- Failure → Result.err with a stable code (never throws on bad input)
	- Game-agnostic: you provide the item catalog and config

	Quick start:
		local Inventory = require(path.to.Inventory)
		local catalog = require(path.to.ExampleCatalog) -- or your own
		local inv = Inventory.new(catalog, config)
		local result = inv:createInventory("player_1")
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

-- Stable error codes. Use these in your UI / localization instead of free text.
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

--[[
	Create a new inventory system bound to a catalog and config.

	catalog must implement:
		catalog.get(typeId: string) -> ItemDefinition? 

	config is optional and can contain:
		Inventory = { Slots, MaxWeight, HotbarSlots }
		Storage = { Slots, MaxWeight }
		Limits = { MaxSlots, OverloadFactor, MaxCondition, MaxIdLength, ... }
]]
function Inventory.new(itemCatalog: any, config: any?)
	local self = setmetatable({}, Inventory)
	self.catalog = itemCatalog
	self.config = config or {}
	self.limits = self.config.Limits or {
		MaxSlots = 120,
		MaxMaxWeight = 1000000,
		OverloadFactor = 1.5, -- inventories may go up to 150% weight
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

-- Whole number in range (rejects NaN, Infinity, floats)
local function isWhole(value: any, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max and value % 1 == 0
end

-- Avoid -0 (JSON round-trip issue in Roblox)
local function plain(value: any): any
	return if value == 0 then 0 else value
end

local function isText(value: any, maxLength: number): boolean
	return type(value) == "string" and #value >= 1 and #value <= maxLength
end

local function cloneContainer(container: Container): Container
	local slots = table.create(#container.slots, false)
	for i, item in container.slots do
		slots[i] = if item then table.clone(item) else false
	end
	local equipment = {}
	for slot, item in container.equipment do
		equipment[slot] = table.clone(item)
	end
	return {
		id = container.id,
		kind = container.kind,
		revision = container.revision + 1,
		baseSlots = container.baseSlots,
		baseMaxWeight = container.baseMaxWeight,
		slots = slots,
		equipment = equipment,
		hotbar = table.clone(container.hotbar),
		maxSize = container.maxSize,
	}
end

-- Public queries ----------------------------------------------------------

-- Get item definition from the bound catalog
function Inventory:getDefinition(typeId: string): ItemDefinition?
	return self.catalog.get(typeId)
end

-- Total weight in grams (slots + equipment)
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

-- Current number of slots (base + bonuses from equipped items)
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

-- Maximum weight including equipment bonuses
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

-- Hard weight limit (inventories can overload up to OverloadFactor)
function Inventory:hardLimit(container: Container): number
	local maxW = self:maxWeight(container)
	if container.kind == "inventory" then
		return math.floor(maxW * (self.limits.OverloadFactor or 1.5))
	end
	return maxW
end

-- Useful for UI: current weight, max, hard limit, overloaded flag
function Inventory:weightStatus(container: Container)
	local weight = self:weight(container)
	local maxWeight = self:maxWeight(container)
	return {
		weight = weight,
		maxWeight = maxWeight,
		hardMaxWeight = self:hardLimit(container),
		overloaded = weight > maxWeight,
	}
end

-- Creation ----------------------------------------------------------------

--[[
	Create a player inventory.
	Uses config.Inventory or sensible defaults.
]]
function Inventory:createInventory(id: string): Result.Result<Container>
	local slots = (self.config.Inventory and self.config.Inventory.Slots) or 24
	local maxWeight = (self.config.Inventory and self.config.Inventory.MaxWeight) or 30000
	local hotbarSlots = (self.config.Inventory and self.config.Inventory.HotbarSlots) or 8

	if not isText(id, self.limits.MaxIdLength) then
		return Result.err(Inventory.Codes.INVALID_ID, "Inventory id is empty or too long")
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

--[[
	Create a storage container (chest, crate, fridge, ...).
	maxSize limits which item sizes can be put inside (optional).
]]
function Inventory:createStorage(
	id: string,
	slots: number?,
	maxWeight: number?,
	maxSize: SizeClass?
): Result.Result<Container>
	slots = slots or ((self.config.Storage and self.config.Storage.Slots) or 12)
	maxWeight = maxWeight or ((self.config.Storage and self.config.Storage.MaxWeight) or 200000)

	if not isText(id, self.limits.MaxIdLength) then
		return Result.err(Inventory.Codes.INVALID_ID, "Storage id is empty or too long")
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

-- Count how many of a specific item type are in the container (slots + equipment)
function Inventory:count(container: Container, typeId: string): number
	local total = 0
	for _, item in container.slots do
		if item and item.typeId == typeId then
			total += item.quantity
		end
	end
	for _, item in container.equipment do
		if item.typeId == typeId then
			total += item.quantity
		end
	end
	return total
end

-- Operations ----------------------------------------------------------------

--[[
	Add items of a given type into the container (stacks into existing stacks first, then free slots).
	Returns a new container + the instanceIds that were created/updated.
]]
function Inventory:add(container: Container, typeId: string, quantity: number, meta: { [string]: any }?): Result.Result<AddChange>
	if not isWhole(quantity, 1, self.limits.MaxOperationQuantity) then
		return Result.err(Inventory.Codes.INVALID_QUANTITY, "Quantity must be a positive whole number")
	end

	local def = self:getDefinition(typeId)
	if not def then
		return Result.err(Inventory.Codes.UNKNOWN_ITEM, `Unknown item type: {typeId}`)
	end

	local newContainer = cloneContainer(container)
	local remaining = quantity
	local instanceIds: { string } = {}

	-- First try to stack into existing stacks
	for i, item in newContainer.slots do
		if item and item.typeId == typeId and item.quantity < def.maxStack then
			local space = def.maxStack - item.quantity
			local addAmount = math.min(space, remaining)
			item.quantity += addAmount
			remaining -= addAmount
			table.insert(instanceIds, item.instanceId)
			if remaining <= 0 then
				break
			end
		end
	end

	-- Then fill free slots
	if remaining > 0 then
		for i = 1, #newContainer.slots do
			if not newContainer.slots[i] then
				local addAmount = math.min(def.maxStack, remaining)
				local instanceId = `{typeId}_{os.clock()}_{math.random(1000, 9999)}`
				newContainer.slots[i] = {
					typeId = typeId,
					instanceId = instanceId,
					quantity = addAmount,
					condition = def.hasCondition and self.limits.MaxCondition or 100,
					meta = meta or {},
				}
				table.insert(instanceIds, instanceId)
				remaining -= addAmount
				if remaining <= 0 then
					break
				end
			end
		end
	end

	if remaining > 0 then
		return Result.err(Inventory.Codes.NOT_ENOUGH_SPACE, "Not enough free slots")
	end

	-- Weight check
	local newWeight = self:weight(newContainer)
	local hardLimit = self:hardLimit(newContainer)
	if newWeight > hardLimit then
		return Result.err(Inventory.Codes.TOO_HEAVY, "Would exceed hard weight limit")
	end

	return Result.ok({ container = newContainer, instanceIds = instanceIds })
end

--[[
	Remove a quantity of an item type from the container (from stacks, highest quantity first).
]]
function Inventory:remove(container: Container, typeId: string, quantity: number): Result.Result<Change>
	if not isWhole(quantity, 1, self.limits.MaxOperationQuantity) then
		return Result.err(Inventory.Codes.INVALID_QUANTITY, "Quantity must be a positive whole number")
	end

	if self:count(container, typeId) < quantity then
		return Result.err(Inventory.Codes.NOT_ENOUGH_ITEMS, "Not enough items of that type")
	end

	local newContainer = cloneContainer(container)
	local remaining = quantity

	-- Remove from slots (prefer larger stacks)
	local slotIndices = {}
	for i, item in newContainer.slots do
		if item and item.typeId == typeId then
			table.insert(slotIndices, i)
		end
	end
	table.sort(slotIndices, function(a, b)
		return (newContainer.slots[a] :: ItemInstance).quantity > (newContainer.slots[b] :: ItemInstance).quantity
	end)

	for _, i in slotIndices do
		local item = newContainer.slots[i] :: ItemInstance
		local removeAmount = math.min(item.quantity, remaining)
		item.quantity -= removeAmount
		remaining -= removeAmount
		if item.quantity <= 0 then
			newContainer.slots[i] = false
		end
		if remaining <= 0 then
			break
		end
	end

	return Result.ok({ container = newContainer })
end

--[[
	Transfer items from one container to another (pure: returns both new containers).
]]
function Inventory:transfer(
	from: Container,
	to: Container,
	typeId: string,
	quantity: number
): Result.Result<{ from: Container, to: Container }>
	local removeResult = self:remove(from, typeId, quantity)
	if not removeResult.ok then
		return removeResult
	end

	local addResult = self:add(removeResult.value.container, typeId, quantity)
	if not addResult.ok then
		return addResult
	end

	return Result.ok({
		from = removeResult.value.container,
		to = addResult.value.container,
	})
end

return Inventory
