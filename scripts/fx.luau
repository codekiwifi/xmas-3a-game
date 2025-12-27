local Graphics = require("@vectarine/graphics")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")
local Persist = require("@vectarine/persist")
local Loader = require("@vectarine/loader")

-- Existing modules
local utilsRes, Utils = Loader.loadScript("scripts/utils.luau", require("utils.luau"))

-- Persisted FX state
Persist.onReload({}, "fxPops")
Persist.onReload({}, "fxParticles")
Persist.onReload(0.0, "fxHitFlash")

local ITEM_R = 0.060

local function triggerShake(strength: number, duration: number)
	_G.shakeStrength = math.max(_G.shakeStrength or 0.0, strength)
	_G.shakeTime = math.max(_G.shakeTime or 0.0, duration)
end

local function triggerHitFlash(duration: number)
	_G.fxHitFlash = math.max(_G.fxHitFlash or 0.0, duration)
end

-- Pickup pop + particles
local function spawnPickupPop(pos: Vec.Vec2)
	-- 210ms pop
	table.insert(_G.fxPops, { p = pos, t = 0.0, dur = 0.21 })
end

local function spawnParticles(pos: Vec.Vec2, baseColor: Vec4.Vec4)
	local count = 3 + (math.floor(Utils.rand01(((_G.totalTime) or 0) * 10.0) * 4)) -- 3..6
	for i = 1, count do
		local a = (i * 17.0) + (((_G.totalTime) or 0) * 100.0)
		local ang = (a % 360) * (math.pi / 180)
		local spd = 0.6 + Utils.rand01(a * 3.1) * 0.8
		local vel = Vec.V2(math.cos(ang), math.sin(ang)):scale(spd)

		table.insert(_G.fxParticles, {
			p = pos,
			v = vel,
			t = 0.0,
			dur = 0.28 + Utils.rand01(a * 1.7) * 0.10, -- 180..280ms
			s = 0.015 + Utils.rand01(a * 5.3) * 0.008, -- size
			c = baseColor,
		})
	end
end

-- Render + update FX
local function updateAndDrawFX(dt: number)
	-- POPS
	for i = #_G.fxPops, 1, -1 do
		local fx = _G.fxPops[i]
		fx.t = fx.t + dt
		local u = fx.t / fx.dur
		if u >= 1 then
			table.remove(_G.fxPops, i)
		else
			-- scale 1.0 -> 1.25
			local s = 1.0 + 0.25 * Utils.smoothstep(u)

			Graphics.drawCircle(fx.p + _G.cameraOffset, ITEM_R * 1.25 * s, Vec4.createColor(1, 1, 1, 0.18 * (1 - u)))
			Graphics.drawCircle(fx.p + _G.cameraOffset, ITEM_R * 1.05 * s, Vec4.createColor(1, 1, 1, 0.10 * (1 - u)))
		end
	end

	-- PARTICLES
	for i = #_G.fxParticles, 1, -1 do
		local pt = _G.fxParticles[i]
		pt.t = pt.t + dt
		local u = pt.t / pt.dur
		if u >= 1 then
			table.remove(_G.fxParticles, i)
		else
			-- move + damp
			pt.p = pt.p + pt.v:scale(dt)
			pt.v = pt.v:scale(0.90)

			-- fade out
			local a = 0.9 * (1 - Utils.smoothstep(u))
			local c = Vec4.createColor(pt.c.x, pt.c.y, pt.c.z, a)
			Graphics.drawRect(pt.p, Vec.V2(pt.s, pt.s), c)
		end
	end
end

-- Hit vignette overlay
local function drawHitVignette(dt: number)
	if (_G.fxHitFlash or 0) <= 0 then
		return
	end
	_G.fxHitFlash = math.max(0, _G.fxHitFlash - dt)

	local u = 1 - (_G.fxHitFlash / 0.12)
	u = Utils.clamp01(u)
	local a = 0.45 * (1 - Utils.smoothstep(u))

	local thickness = 0.12
	-- Top bar: avoid overlap with sides
	Graphics.drawRect(Vec.V2(-1 + thickness, 1 - thickness), Vec.V2(2 - 2*thickness, thickness), Vec4.createColor(1, 0, 0, a))
	-- Bottom bar
	Graphics.drawRect(Vec.V2(-1 + thickness, -1), Vec.V2(2 - 2*thickness, thickness), Vec4.createColor(1, 0, 0, a))
	-- Left bar
	Graphics.drawRect(Vec.V2(-1, -1), Vec.V2(thickness, 2), Vec4.createColor(1, 0, 0, a))
	-- Right bar
	Graphics.drawRect(Vec.V2(1 - thickness, -1), Vec.V2(thickness, 2), Vec4.createColor(1, 0, 0, a))
end


local M = {
  triggerShake = triggerShake,
  triggerHitFlash = triggerHitFlash,
  spawnPickupPop = spawnPickupPop,
  spawnParticles = spawnParticles,
  updateAndDrawFX = updateAndDrawFX,
  drawHitVignette = drawHitVignette,
}

return M
