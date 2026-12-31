--!strict
-- Core types for the inventory system.
-- Keep these minimal and game-agnostic.

export type SizeClass = "small" | "medium" | "large"

export type MetaValue = string | number | boolean

export type ItemInstance = {
	typeId: string,
	instanceId: string,
	quantity: number,
	condition: number,
	meta: { [string]: MetaValue },
}

export type Slot = ItemInstance | false

export type ContainerKind = "inventory" | "storage"

export type Container = {
	id: string,
	kind: ContainerKind,
	revision: number,
	baseSlots: number,
	baseMaxWeight: number,
	slots: { Slot },
	equipment: { [string]: ItemInstance },
	hotbar: { string },
	maxSize: SizeClass?,
}

export type ItemDefinition = {
	id: string,
	weight: number,
	maxStack: number,
	size: SizeClass?,
	hasCondition: boolean?,
	equipSlot: string?,
	slotBonus: number?,
	weightBonus: number?,
}

return {}
