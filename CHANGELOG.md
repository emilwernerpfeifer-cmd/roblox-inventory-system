# Changelog

## v1.1.0 - 2026-12-31

### Added
- Pure `add(container, typeId, quantity, meta?)` — stacks into existing stacks first, then free slots. Returns new container + instanceIds
- Pure `remove(container, typeId, quantity)` — removes from largest stacks first
- Pure `transfer(from, to, typeId, quantity)` — returns both new containers
- `cloneContainer` helper for immutable updates

## v1.0.0 - 2026-12-31

### Added
- Initial public release
- Modular inventory system extracted and cleaned from DeadHorizon
- Factory-based API with dependency injection (catalog + config)
- Immutable style with Result-based error handling
- Weight, slots, overload, size classes, equipment and hotbar support
- Example catalog and full documentation
