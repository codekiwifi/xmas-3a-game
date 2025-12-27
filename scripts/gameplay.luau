local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")

-- Screen shake + hit flash
-- Soft play area
local PLAY_MIN = -0.92
local PLAY_MAX =  0.92
local EDGE_PUSH_DIST = 0.18
local EDGE_PUSH_FORCE = 1.2

local TRAIL_MAX_POINTS = 18
local TRAIL_BASE_ALPHA = 0.15
local TRAIL_MIN_SPEED = 0.03   -- below no trail

local GOOD_COL = Vec4.createColor(0.20, 0.95, 0.35, 1) -- green
local BAD_COL  = Vec4.createColor(0.95, 0.20, 0.25, 1) -- red

local function getSafeRandomPos()
	local pos = Vec.V2(0, 0)
	while true do
		pos = Vec.V2(math.random() * 1.6 - 0.8, math.random() * 1.6 - 0.8)
		if math.sqrt(pos.x ^ 2 + pos.y ^ 2) > 0.4 then
			return pos
		end
	end
end

local function getRandomVel()
	return Vec.V2(math.random() * 0.8 - 0.4, math.random() * 0.8 - 0.4)
end

local function resetObjects()
	local newItems = {}
	for i = 1, 3 do
		local velocity = (_G.level >= 6) and getRandomVel() or Vec.V2(0, 0)
		table.insert(newItems, {
			pos = Vec.V2(math.random() * 1.6 - 0.8, math.random() * 1.6 - 0.8),
			char = "A",
			type = "good",
			collected = false,
			vel = velocity,
			blinkFreq = math.random() * 1.5 + 2,
			trail = {},
		})
	end
	local badLetters = { "N", "T", "O", "I", "N", "E" }
	for _, letter in ipairs(badLetters) do
		local velocity = (_G.level >= 2) and getRandomVel() or Vec.V2(0, 0)
		table.insert(newItems, {
			pos = getSafeRandomPos(),
			char = letter,
			type = "bad",
			collected = false,
			vel = velocity,
			blinkFreq = math.random() * 1.5 + 2,
			trail = {},
		})
	end
	_G.gameItems = newItems
end

if _G.gameItems == nil then
	resetObjects()
end


local function edgeContainmentForce(pos: Vec.Vec2): Vec.Vec2
	local fx, fy = 0, 0

	-- X axis
	if pos.x < PLAY_MIN + EDGE_PUSH_DIST then
		local t = (PLAY_MIN + EDGE_PUSH_DIST - pos.x) / EDGE_PUSH_DIST
		fx = fx + t * EDGE_PUSH_FORCE
	elseif pos.x > PLAY_MAX - EDGE_PUSH_DIST then
		local t = (pos.x - (PLAY_MAX - EDGE_PUSH_DIST)) / EDGE_PUSH_DIST
		fx = fx - t * EDGE_PUSH_FORCE
	end

	-- Y axis
	if pos.y < PLAY_MIN + EDGE_PUSH_DIST then
		local t = (PLAY_MIN + EDGE_PUSH_DIST - pos.y) / EDGE_PUSH_DIST
		fy = fy + t * EDGE_PUSH_FORCE
	elseif pos.y > PLAY_MAX - EDGE_PUSH_DIST then
		local t = (pos.y - (PLAY_MAX - EDGE_PUSH_DIST)) / EDGE_PUSH_DIST
		fy = fy - t * EDGE_PUSH_FORCE
	end

	return Vec.V2(fx, fy)
end

-- Small continuous wander force
local function wanderForce(id: number, t: number): Vec.Vec2
	local a = math.sin(t * 0.7 + id * 13.7)
	local b = math.cos(t * 0.9 + id * 9.2)
	return Vec.V2(a, b)
end

-- local RADIUS, SPEED = 0.09, 1.3
local SPEED = 1.3
local FLEE_SPEED, CHASE_SPEED = 0.6, 0.4
local CHASE_RANGE, BG_BLINK_FREQ = 0.45, 1.2

local M = {
  PLAY_MIN = PLAY_MIN,
  PLAY_MAX = PLAY_MAX,
  EDGE_PUSH_DIST = EDGE_PUSH_DIST,
  EDGE_PUSH_FORCE = EDGE_PUSH_FORCE,
  TRAIL_MAX_POINTS = TRAIL_MAX_POINTS,
  TRAIL_BASE_ALPHA = TRAIL_BASE_ALPHA,
  TRAIL_MIN_SPEED = TRAIL_MIN_SPEED,
  GOOD_COL = GOOD_COL,
  BAD_COL = BAD_COL,

  getSafeRandomPos = getSafeRandomPos,
  getRandomVel = getRandomVel,
  resetObjects = resetObjects,

  edgeContainmentForce = edgeContainmentForce,
  wanderForce = wanderForce,
}

return M
