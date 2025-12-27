local Io = require("@vectarine/io")
local Vec = require("@vectarine/vec")

-- Helper
local function isMouseInRect(pos, size)
    local m = Io.getMousePos()
    return m.x >= pos.x and m.x <= pos.x + size.x and m.y >= pos.y and m.y <= pos.y + size.y
end

local function clamp01(x: number): number
	return math.max(0, math.min(1, x))
end

local function smoothstep(t: number): number
	t = clamp01(t)
	return t * t * (3 - 2 * t)
end

local function easeOutCubic(t: number): number
	t = clamp01(t)
	local u = 1 - t
	return 1 - (u * u * u)
end

local function rand01(seed: number): number
	local v = math.sin(seed * 127.1) * 43758.5453
	return v - math.floor(v)
end

-- Vector helpers
local function vlen(v: Vec.Vec2): number
	return v:length()
end

local function vnorm(v: Vec.Vec2, fallback: Vec.Vec2): Vec.Vec2
	local l = vlen(v)
	if l < 1e-6 then return fallback end
	return Vec.V2(v.x / l, v.y / l)
end

local function vlerp(a: Vec.Vec2, b: Vec.Vec2, k: number): Vec.Vec2
	return a + (b - a):scale(k)
end

local function smoothVec(current: Vec.Vec2, target: Vec.Vec2, rate: number, dt: number): Vec.Vec2
	return current + (target - current):scale(math.clamp(rate * dt, 0, 1))
end

local M = {
  isMouseInRect = isMouseInRect,
  clamp01 = clamp01,
  smoothstep = smoothstep,
  easeOutCubic = easeOutCubic,
  rand01 = rand01,
  vlen = vlen,
  vnorm = vnorm,
  vlerp = vlerp,
  smoothVec = smoothVec,
}

return M
