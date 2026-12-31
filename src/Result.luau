--!strict
-- Result type for operations that can fail.
-- ok = true → value is the result
-- ok = false → code is a stable error identifier

export type Ok<T> = { ok: true, value: T }
export type Err = { ok: false, code: string, detail: string? }
export type Result<T> = Ok<T> | Err

local Result = {}

function Result.ok<T>(value: T): Ok<T>
	return { ok = true, value = value }
end

function Result.err(code: string, detail: string?): Err
	return { ok = false, code = code, detail = detail }
end

return Result
