local VictoryState = {}

function VictoryState.update(dt, deps)
	local Graphics = deps.Graphics
	local Io       = deps.Io
	local Vec      = deps.Vec
	local Vec4     = deps.Vec4
	local Utils    = deps.Utils

	local Gameplay = deps.Gameplay
	local Draw     = deps.Draw

	-- helpers
	local function smoothstep(a: number, b: number, x: number): number
		local t = Utils.clamp01((x - a) / (b - a))
		return t * t * (3 - 2 * t)
	end

	local function withAlpha(col, a: number)
		return Vec4.createColor(col.x, col.y, col.z, (col.w or 1) * a)
	end

	local drawTextShadow      = Draw.drawTextShadow
	local drawCenteredLetter  = Draw.drawCenteredLetter
	local drawOrnamentBall    = Draw.drawOrnamentBall
	local drawPlayer          = Draw.drawPlayer
	local resetObjects        = Gameplay.resetObjects

	-- Reset the timer the first frame we land on victory_page
    local token = _G.victoryToken or 0
    if _G._lastVictoryToken ~= token then
    _G._lastVictoryToken = token
    _G.victoryT = 0
    end
    _G.victoryT = (_G.victoryT or 0) + dt

	local t = _G.victoryT

	-- ====== TIMELINE ======
	-- ornaments appear first
	local ornA   = smoothstep(0.00+1, 0.55+1, t)
	-- then background/tree/scene
	local sceneA = smoothstep(0.25+1, 1.10+1, t)
	-- then titles
	local titleA = smoothstep(0.55+1, 1.35+1, t)
	-- then footer
	local footA  = smoothstep(1.05+1, 1.85+1, t)

	local ornScale = ornA -- 0.85 + 0.15 * ornA

	-- Start from black
	Graphics.clear(Vec4.createColor(0, 0, 0, 1))

	-- SAFE FRAME
	local TOP_Y = 0.68
	local SUB_Y = 0.59
	local TREE_Y = -0.05
	local FOOT1_Y = -0.66
	local FOOT2_Y = -0.80

	-- BACKGROUND (night + subtle gradient)
	local cTop = Vec4.createColor(0.03, 0.05, 0.12, 1)
	local cMid = Vec4.createColor(0.02, 0.03, 0.08, 1)
	local cBot = Vec4.createColor(0.01, 0.02, 0.05, 1)

	Graphics.drawRect(Vec.V2(-1, -1), Vec.V2(2, 2), withAlpha(cMid, sceneA))
	Graphics.drawRect(Vec.V2(-1, 0.15), Vec.V2(2, 0.85), withAlpha(cTop, sceneA))
	Graphics.drawRect(Vec.V2(-1, -1), Vec.V2(2, 0.55), withAlpha(cBot, sceneA))
	Graphics.drawRect(Vec.V2(-1, -1), Vec.V2(2, 2), Vec4.createColor(0, 0, 0, 0.18 * sceneA))

	-- STARS
	for i = 1, 55 do
		local fi = i
		local x = math.sin(fi * 12.9898) * 43758.5453
		x = x - math.floor(x)
		x = x * 2 - 1

		local y = math.sin(fi * 78.233) * 12345.678
		y = y - math.floor(y)
		y = y * 0.9 + 0.05

		local a = (0.15 + (fi % 6) * 0.05) * sceneA
		Graphics.drawCircle(Vec.V2(x, y), 0.0025, Vec4.createColor(1, 1, 1, a))
	end

	-- SNOW
	for i = 1, 55 do
		local fi = i
		local x = math.sin(fi * 91.345) * 9876.123
		x = x - math.floor(x)
		x = x * 2 - 1

		local speed = 0.08 + (fi % 10) * 0.01
		local y = 1.1 - ((_G.totalTime * speed + (fi * 0.08)) % 2.3)

		local r = 0.0025 + (fi % 6) * 0.001
		local a = (0.16 + (fi % 5) * 0.06) * sceneA
		Graphics.drawCircle(Vec.V2(x, y), r, Vec4.createColor(1, 1, 1, a))
	end

	-- SNOW GROUND
	local snow = Vec4.createColor(0.92, 0.95, 1.0, 0.95)
	local snowShade = Vec4.createColor(0.65, 0.72, 0.92, 0.22)

	Graphics.drawCircle(Vec.V2(0.0, -1.27), 0.57, withAlpha(snowShade, sceneA))
	Graphics.drawCircle(Vec.V2(0.0, -1.28), 0.52, withAlpha(snow, sceneA))

	-- Snow speckle
	for i = 1, 70 do
		local fi = i
		local x = math.sin(fi * 17.17) * 3333.33
		x = x - math.floor(x)
		x = x * 2 - 1

		local y = -0.98 + (math.sin(fi * 9.31) * 999.9)
		y = y - math.floor(y)
		y = y * 0.22

		local a = (0.08 + (fi % 5) * 0.04) * sceneA
		Graphics.drawCircle(Vec.V2(x, y), 0.002, Vec4.createColor(1, 1, 1, a))
	end

	-- TITLES
	drawTextShadow("VICTORY!", Vec.V2(-0.39, TOP_Y), 0.24, Vec4.createColor(1, 0.9, 0.2, titleA))
	drawTextShadow("You found all the 3 A's", Vec.V2(-0.28, SUB_Y), 0.075, Vec4.createColor(0.95, 0.97, 1.0, titleA))

	-- TREE
	local base = Vec.V2(0.0, TREE_Y)
	local px = 0.055

	local gD = Vec4.createColor(0.06, 0.22, 0.08, 1)
	local gM = Vec4.createColor(0.09, 0.34, 0.12, 1)
	local gL = Vec4.createColor(0.12, 0.48, 0.16, 1)

	local function row(y: number, half: number, col)
		local w = (half * 1.2 + 1.5) * px
		Graphics.drawRect(base + Vec.V2(-w * 0.5, y - 0.12), Vec.V2(w, px + 0.05), withAlpha(col, sceneA))
	end

	row(0.52, 0, gL); row(0.46, 1, gM); row(0.40, 2, gL); row(0.34, 3, gM); row(0.28, 4, gL)
	row(0.22, 5, gM); row(0.16, 6, gL); row(0.10, 7, gM); row(0.04, 8, gL); row(0.08-0.1, 9, gM)
	row(0.02-0.1, 10, gL); row(-0.14, 11, gM); row(-0.22, 12, gL); row(-0.3, 13, gM); row(-0.4, 14, gL)

	-- Trunk
	local trunk = Vec4.createColor(0.32, 0.18, 0.07, 1)
	local trunkHi = Vec4.createColor(0.45, 0.28, 0.12, 1)
	Graphics.drawRect(base + Vec.V2(-0.10, -0.82), Vec.V2(0.20, 0.30), withAlpha(trunk, sceneA))
	Graphics.drawRect(base + Vec.V2(-0.10, -0.82), Vec.V2(0.05, 0.30), withAlpha(trunkHi, sceneA))

	-- Star
	local starGlow = Vec4.createColor(1, 0.9, 0.2, 0.22)
	local star = Vec4.createColor(1, 0.9, 0.2, 1)
	Graphics.drawRect(base + Vec.V2(-0.06, 0.48), Vec.V2(0.12, 0.12), Vec4.createColor(1, 0.9, 0.2, 0.22 * sceneA))
	Graphics.drawRect(base + Vec.V2(-0.04, 0.50), Vec.V2(0.08, 0.08), withAlpha(star, sceneA))

	-- LIGHTS
	local function lightColor(k: number, tt: number)
		local s = (math.floor(tt * 4 + k) % 4)
		if s == 0 then return Vec4.createColor(1.0, 0.25, 0.25, 1)
		elseif s == 1 then return Vec4.createColor(0.25, 1.0, 0.35, 1)
		elseif s == 2 then return Vec4.createColor(1.0, 0.95, 0.25, 1)
		else return Vec4.createColor(0.40, 0.75, 1.0, 1) end
	end

	local lights = {}
	local foliageRows = {
		{ y = 0.45, half = 0 }, { y = 0.46, half = 1 }, { y = 0.40, half = 2 }, { y = 0.34, half = 3 },
		{ y = 0.28, half = 4 }, { y = 0.22, half = 5 }, { y = 0.16, half = 6 }, { y = 0.10, half = 7 },
		{ y = 0.04, half = 8 }, { y = 0.08 - 0.10, half = 9 }, { y = 0.02 - 0.10, half = 10 },
		{ y = -0.14, half = 11 }, { y = -0.22, half = 12 }, { y = -0.30, half = 13 }, { y = -0.40, half = 14 },
	}

	local function rowWidth(half: number): number
		return (half * 1.2 + 1.5) * px + 0.17
	end

	local function hash01(i: number, j: number): number
		local v = math.sin(i * 110.5 + j * 301.9) * 43758.9
		return v - math.floor(v)
	end

	for i, r in ipairs(foliageRows) do
		local w = rowWidth(r.half)
		local yStrip = (r.y - 0.12) + (px + 0.05) * 0.62

		local margin = 0.06
		local xMax = w * 0.5 - margin
		if xMax < 0.05 then xMax = 0.05 end

		local density = 10.0
		local minLights = 2
		local n = math.floor(w * density)
		if n < minLights then n = minLights end
		if n > 14 then n = 14 end

		local stagger = (i % 2 == 0) and 0.5 or 0.0

		for k = 1, n do
			local tt = ((k - 1 + stagger) / n) * 2 - 1
			local jx = (hash01(i, k) - 0.5) * 0.05
			local jy = (hash01(i + 99, k) - 0.5) * 0.010
			local x = tt * xMax + jx
			table.insert(lights, base + Vec.V2(x, yStrip + jy))
		end
	end

	for i, p in ipairs(lights) do
		local c = lightColor(i, _G.totalTime)
		Graphics.drawRect(p, Vec.V2(0.016, 0.016), withAlpha(c, sceneA))
		Graphics.drawRect(p + Vec.V2(0.004, 0.004), Vec.V2(0.008, 0.008), Vec4.createColor(1, 1, 1, 0.18 * sceneA))
	end

	-- ORNAMENTS
	local ornaments = {
		{ p = base + Vec.V2(-0.10, 0.25), c = "A" },
		{ p = base + Vec.V2(0.02, 0.40), c = "A" },
		{ p = base + Vec.V2(-0.22, 0.04), c = "A" },
		{ p = base + Vec.V2(0.00, 0.11), c = "A" },
		{ p = base + Vec.V2(0.15, 0.19), c = "A" },
		{ p = base + Vec.V2(-0.16, -0.34), c = "A" },
		{ p = base + Vec.V2(-0.05, 0.02-0.1), c = "A" },
		{ p = base + Vec.V2(0.12, -0.24), c = "A" },
		{ p = base + Vec.V2(0.38, -0.34), c = "A" },
		{ p = base + Vec.V2(-0.34, -0.22), c = "A" },
		{ p = base + Vec.V2(0.24, -0.12), c = "A" },
		{ p = base + Vec.V2(-0.41, -0.46), c = "A" },
		{ p = base + Vec.V2(0.24, -0.45), c = "A" },
		{ p = base + Vec.V2(0.04, -0.48), c = "A" },
		{ p = base + Vec.V2(0.48, -0.49), c = "A" },
	}

	for i, o in ipairs(ornaments) do
		local blink = (math.floor(_G.totalTime * 2 + i) % 2 == 0)
		local ballBase = blink and Vec4.createColor(0.95, 0.18, 0.22, 1) or Vec4.createColor(0.10, 0.95, 0.25, 1)
		local ball = withAlpha(ballBase, ornA)

		-- pop scale
		drawOrnamentBall(o.p, 0.060 * ornScale, ball)
		drawCenteredLetter(o.c, o.p, 0.055 * ornScale, Vec4.createColor(1, 1, 1, ornA))
	end

	-- PRESENTS
	local function present(pos, w: number, h: number, col, ribbon)
		Graphics.drawRect(pos, Vec.V2(w, h), withAlpha(col, sceneA))
		Graphics.drawRect(pos + Vec.V2(w * 0.45, 0.0), Vec.V2(w * 0.10, h), withAlpha(ribbon, sceneA))
		Graphics.drawRect(pos + Vec.V2(0.0, h * 0.45), Vec.V2(w, h * 0.10), withAlpha(ribbon, sceneA))
		Graphics.drawRect(pos + Vec.V2(w * 0.40, h * 0.82), Vec.V2(w * 0.08, h * 0.12), withAlpha(ribbon, sceneA))
		Graphics.drawRect(pos + Vec.V2(w * 0.52, h * 0.82), Vec.V2(w * 0.08, h * 0.12), withAlpha(ribbon, sceneA))
	end

	present(Vec.V2(-0.29, -0.94), 0.18, 0.11, Vec4.createColor(0.85, 0.20, 0.25, 1), Vec4.createColor(0.95, 0.90, 0.25, 1))
	present(Vec.V2(0.04, -0.9), 0.16, 0.10, Vec4.createColor(0.20, 0.70, 0.95, 1), Vec4.createColor(0.95, 0.90, 0.25, 1))

	-- PLAYER
	drawPlayer(_G.playerPos + _G.cameraOffset, _G.playerVel, _G.totalTime)

	-- FOOTER TEXT
	drawTextShadow("FINAL LEVEL UNLOCKED!", Vec.V2(-0.97, FOOT1_Y - 0.06), 0.095, Vec4.createColor(0.98, 0.98, 1, footA))
	drawTextShadow("Press SPACE to enter...", Vec.V2(-0.97, FOOT2_Y - 0.01), 0.060, Vec4.createColor(0.98, 0.98, 1, 0.95 * footA))
	drawTextShadow("...the Glitch Dimension", Vec.V2(0.49, FOOT2_Y - 0.01), 0.060, Vec4.createColor(0.98, 0.98, 1, 0.95 * footA))

	if Io.isKeyJustPressed("space") then
		_G.level = 8
		_G.gameState, _G.score, _G.playerPos = "playing", 0, Vec.V2(0, 0)
		resetObjects()
	end
end

return VictoryState
