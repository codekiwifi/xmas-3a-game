local Debug = require("@vectarine/debug")
local Graphics = require("@vectarine/graphics")
local Text = require("@vectarine/text")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")
local Loader = require("@vectarine/loader")

-- Existing modules
local utilsRes, Utils = Loader.loadScript("scripts/utils.luau", require("utils.luau"))

local function drawPlayer(pos: Vec.Vec2, vel: Vec.Vec2?, t: number?)
	vel = vel or Vec.V2(0, 0)
	t = t or (_G.totalTime or 0)

	-- Motion / orientation --
	local spd = Utils.vlen(vel)
	local thrust = (_G.playerThrust == true)

	-- Visual facing: follow velocity, but keep stable when slow.
	local up = Utils.vnorm(vel, Vec.V2(0, 1))
	local right = Vec.V2(-up.y, up.x)

	-- "Tilt" amount
	local tilt = Utils.clamp01(spd / 1.2)

	-- Subtle hover and breathing
	local hover = math.sin(t * 3.0) * 0.006 + math.sin(t * 6.7) * 0.003
	local breathe = (0.5 + 0.5 * math.sin(t * 2.2)) * 0.004

	local p = pos + Vec.V2(0, hover)

	-- Basis offset helper: coordinates
	local function B(x: number, y: number): Vec.Vec2
		return right:scale(x) + up:scale(y)
	end

	-- Style
	local outline = Vec4.createColor(0, 0.5, 1, 0.2)
	local ink     = Vec4.createColor(0, 0, 0, 0.20)
	local skin    = Vec4.createColor(1.00, 0.84, 0.70, 1)
	local hair    = Vec4.createColor(0.25, 0.25, 0.25, 1)
	local suit    = Vec4.createColor(0.18, 0.60, 1.00, 1)
	local suit2   = Vec4.createColor(0.12, 0.42, 0.85, 1)
	local visor   = Vec4.createColor(0.10, 0.12, 0.18, 0.95)
	local boots   = Vec4.createColor(0.4, 0.4, 0.6, 1)
	local metal   = Vec4.createColor(1, 1, 1, 0.4)

	-- Fake rounded rect using rect + 4 circles
	local function roundedRect(c: Vec.Vec2, w: number, h: number, r: number, col: Vec4)
		-- c = center
		local tl = c + Vec.V2(-w * 0.5 + r,  h * 0.5 - r)
		local tr = c + Vec.V2( w * 0.5 - r,  h * 0.5 - r)
		local bl = c + Vec.V2(-w * 0.5 + r, -h * 0.5 + r)
		local br = c + Vec.V2( w * 0.5 - r, -h * 0.5 + r)

		Graphics.drawRect(c + Vec.V2(-w * 0.5 + r, -h * 0.5), Vec.V2(w - 2 * r, h), col)
		Graphics.drawRect(c + Vec.V2(-w * 0.5, -h * 0.5 + r), Vec.V2(w, h - 2 * r), col)

		Graphics.drawCircle(tl, r, col)
		Graphics.drawCircle(tr, r, col)
		Graphics.drawCircle(bl, r, col)
		Graphics.drawCircle(br, r, col)
	end

	local function roundedRectOutline(c: Vec.Vec2, w: number, h: number, r: number)
		roundedRect(c, w + 0.010, h + 0.010, r + 0.006, outline)
	end

	-- Player body
	local bank = (math.sin(t * 2.0) * 0.15 + 0.85) * tilt
	local bankShift = right:scale(0.030 * bank)

	-- Torso center
	local torsoC = p + B(0.000, -0.005) + bankShift
	local torsoW, torsoH = 0.120, 0.090
	local torsoR = 0.020

	roundedRectOutline(torsoC, torsoW, torsoH, torsoR)
	roundedRect(torsoC, torsoW, torsoH, torsoR, suit)
	-- Chest shading + highlight stripe
	roundedRect(torsoC + B(0.000, -0.012), torsoW * 0.98, torsoH * 0.55, torsoR * 0.90, suit2)
	Graphics.drawRect((torsoC + B(-torsoW * 0.18, torsoH * 0.12)), Vec.V2(torsoW * 0.36, 0.010), Vec4.createColor(1,1,1,0.20))

	-- Head center
	local headC = p + B(0.000, 0.085) + bankShift:scale(0.55)
	local headW, headH = 0.085, 0.070
	local headR = 0.020

	roundedRectOutline(headC, headW, headH, headR)
	roundedRect(headC, headW, headH, headR, skin)

	-- Hair cap
	roundedRect(headC + Vec.V2(0, headH * 0.55), headW * 1.2, headH * 0.45, headR * 0.95, hair)

	-- Visor
	local visorC = headC + Vec.V2(0, -0.004)
	roundedRect(visorC, headW * 0.73, headH * 0.1, 0.010, visor)
	-- Graphics.drawRect(visorC + Vec.V2(-0.115, -0.104), Vec.V2(0.010, 0.010), Vec4.createColor(1, 1, 1, 0.35))

	-- Arms
	local armBob = math.sin(t * 9.0) * 0.010 * (0.4 + 0.6 * tilt)
	local armW, armH = 0.030, 0.060
	local armR = 0.012
	local armYOffset = -0.010

	local lArmC = torsoC + B(-torsoW * 0.52, armYOffset) + up:scale(-armBob)
	local rArmC = torsoC + B( torsoW * 0.52, armYOffset) + up:scale( armBob)

	roundedRectOutline(lArmC, armW, armH, armR)
	roundedRect(lArmC, armW, armH, armR, suit2)
	roundedRectOutline(rArmC, armW, armH, armR)
	roundedRect(rArmC, armW, armH, armR, suit2)

	-- Legs / boots
	local legW, legH = 0.034, 0.060
	local legR = 0.012
	local tuck = 0.018 * tilt
	local legY = -0.080 + tuck

	local lLegC = torsoC + B(-0.030, legY)
	local rLegC = torsoC + B( 0.030, legY)

	roundedRectOutline(lLegC, legW, legH, legR)
	roundedRect(lLegC, legW, legH, legR, boots)
	roundedRectOutline(rLegC, legW, legH, legR)
	roundedRect(rLegC, legW, legH, legR, boots)

	-- Jetpack
	local packC = torsoC + B(0.000, -0.010) - right:scale(0.020 * tilt)
	roundedRectOutline(packC, 0.050, 0.060, 0.014)
	roundedRect(packC, 0.050, 0.060, 0.014, metal)
	Graphics.drawRect(packC + Vec.V2(-0.020, 0.006), Vec.V2(0.040, 0.008), ink)

	-- Flame tail
	local desiredTail = Vec.V2(0, -1)
	if spd > 0.02 then
		desiredTail = up:scale(-1)
	end

	local prev = _G.playerTailDir
	if prev == nil then prev = desiredTail end
	local tailDir = Utils.vnorm(Utils.vlerp(prev, desiredTail, 0.18), desiredTail)
	_G.playerTailDir = tailDir

	local tailRight = Vec.V2(-tailDir.y, tailDir.x)

	local nozzle = torsoC + B(0.000, -torsoH * 0.62) - right:scale(0.010 * tilt)

	-- Tail size
	local pulse = 0.70 + 0.30 * (0.5 + 0.5 * math.sin(t * 18.0))
	local baseLen = 0.060 + 0.120 * tilt + (thrust and 0.090 * pulse or 0.000)
	local baseWid = 0.020 + 0.018 * tilt + (thrust and 0.010 * pulse or 0.000)

	Graphics.drawCircle(nozzle, 0.020, Vec4.createColor(1.0, 1.0, 0.85, thrust and 0.50 or 0.20))

	local SEG = 18
	for i = 1, SEG do
		local u = (i - 1) / (SEG - 1)
		local fade = (1 - u)
		fade = fade * fade

		local curl = math.sin(t * 10.0 + i * 0.75) * (0.020 * tilt + 0.010)
		local jitter = math.sin(t * 22.0 + i * 1.3) * (0.008 + 0.010 * (1 - u))
		local side = (curl + jitter) * (1 - u)

		local pt = nozzle + tailDir:scale(baseLen * u) + tailRight:scale(side)

		local rO = (baseWid * (1 - u)) + 0.006
		local rI = rO * 0.55

		-- Color gradient
		local cr, cg, cb
		if u < 0.20 then
			cr, cg, cb = 1.00, 0.98, 0.80
		elseif u < 0.55 then
			cr, cg, cb = 1.00, 0.75, 0.25
		else
			cr, cg, cb = 1.00, 0.35, 0.12
		end

		Graphics.drawCircle(pt, rO, Vec4.createColor(cr, cg, cb, (thrust and 0.55 or 0.22) * fade))
		Graphics.drawCircle(pt, rI, Vec4.createColor(1.00, 1.00, 0.85, (thrust and 0.80 or 0.28) * fade))
	end

	-- Extra wisps
	local wispLen = baseLen * 0.85
	for s = -1, 1, 2 do
		for i = 1, 9 do
			local u = i / 9
			local off = tailRight:scale(0.018 * s * (1 - u))
			local pt = nozzle + tailDir:scale(wispLen * u) + off + tailRight:scale(math.sin(t * 14.0 + u * 8.0 * s) * 0.012 * (1 - u))
			local r = 0.010 * (1 - u) + 0.003
			Graphics.drawCircle(pt, r, Vec4.createColor(1.0, 0.55, 0.18, (thrust and 0.20 or 0.10) * (1 - u)))
		end
	end

	-- Tiny sparks
	if thrust then
		for i = 1, 3 do
			local u = 0.20 + 0.22 * i
			local pt = nozzle + tailDir:scale(baseLen * u) + tailRight:scale(math.sin(t * 20.0 + i * 3.2) * 0.020)
			Graphics.drawCircle(pt, 0.005, Vec4.createColor(1.0, 0.85, 0.40, 0.35))
		end
	end

	-- Subtle shadow
	Graphics.drawCircle(p + Vec.V2(0, -0.135), 0.040 + 0.020 * tilt, Vec4.createColor(0, 0, 0, 0.10 + 0.10 * tilt))
end

local function drawHudText(text: string, pos: Vec.Vec2, size: number, color: Vec4.Vec4)
	Text.font:drawText(text, pos + Vec.V2(0.008, -0.008), size, Vec4.createColor(0, 0, 0, 0.7))
	Text.font:drawText(text, pos, size, color)
end

local function drawTextShadow(txt: string, pos: Vec.Vec2, size: number, color: Vec4.Vec4)
	Text.font:drawText(txt, pos + Vec.V2(0.01, -0.01), size, Vec4.createColor(0, 0, 0, 0.65))
	Text.font:drawText(txt, pos, size, color)
end

local function drawCenteredLetter(letter: string, center: Vec.Vec2, size: number, color: Vec4.Vec4)
	local base = Vec.V2(size * 0.30, size * 0.43)
	local tweak = {
		A = Vec.V2(0.03, 0.02),
		E = Vec.V2(0.04, 0.02),
		N = Vec.V2(0.01, 0.02),
		T = Vec.V2(0.03, 0.04),
		O = Vec.V2(0.01, 0.03),
		I = Vec.V2(0.18, 0.02),
	}
	local t = tweak[letter] or Vec.V2(0, 0)
	if size > 0 then
		Text.font:drawText(letter, center - base + t:scale(size), size, color)
	end
end

-- Harmonized item rendering
local ITEM_R = 0.060
local ITEM_TEXT_SIZE = 0.055

local function drawItemBall(center: Vec.Vec2, r: number, col: Vec4.Vec4, highlightAlpha: number, ringAlpha: number)
	highlightAlpha = highlightAlpha or 0.22
	ringAlpha = ringAlpha or 0.25

	Graphics.drawCircle(center, r * 1.06, Vec4.createColor(0, 0, 0, ringAlpha))
	Graphics.drawCircle(center, r, col)

	Graphics.drawCircle(
		center + Vec.V2(-r * 0.20, r * 0.35),
		r * 0.43,
		Vec4.createColor(1, 1, 1, highlightAlpha)
	)
end

local function drawLetterBall(letter: string, center: Vec.Vec2, isGood: boolean, color: Vec4.Vec4)
	local hi = isGood and 0.60 or 0.34
	local ring = isGood and 0.22 or 0.30
	drawItemBall(center, ITEM_R, color, hi, ring)
	drawCenteredLetter(letter, center, ITEM_TEXT_SIZE, Vec4.WHITE)
end

local function drawPixel(p: Vec.Vec2, s: number, col: Vec4.Vec4)
	Graphics.drawRect(p, Vec.V2(s, s), col)
end

local function drawOrnamentBall(center: Vec.Vec2, r: number, col: Vec4.Vec4)
	Graphics.drawCircle(center, r * 1.06, Vec4.createColor(0, 0, 0, 0.25))
	Graphics.drawCircle(center, r, col)
	-- Graphics.drawCircle(center + Vec.V2(-r * 0.35, r * 0.35), r * 0.28, Vec4.createColor(1, 1, 1, 0.22))
		Graphics.drawCircle(
		center + Vec.V2(-r * 0.20, r * 0.35),
		r * 0.43,
		Vec4.createColor(1, 1, 1, 0.45)
	)
	Graphics.drawRect(center + Vec.V2(-r * 0.27, r * 0.87), Vec.V2(r * 0.52, r * 0.39), Vec4.createColor(0.8, 0.7, 0.2, 0.9))
end

local function drawVictoryTree(t: number)
	-- Colors
	local outline = Vec4.createColor(0.03, 0.06, 0.10, 0.9)
	local trunk = Vec4.createColor(0.32, 0.18, 0.07, 1)
	local trunkHi = Vec4.createColor(0.42, 0.26, 0.12, 1)

	local g1 = Vec4.createColor(0.08, 0.28, 0.10, 1)
	local g2 = Vec4.createColor(0.10, 0.38, 0.12, 1)
	local g3 = Vec4.createColor(0.14, 0.52, 0.16, 1)

	local base = Vec.V2(0.0, -0.15)

	-- Outline silhouette
	Graphics.drawRect(base + Vec.V2(-0.56, -0.22), Vec.V2(1.12, 0.24), outline)
	Graphics.drawRect(base + Vec.V2(-0.46, 0.02), Vec.V2(0.92, 0.24), outline)
	Graphics.drawRect(base + Vec.V2(-0.34, 0.26), Vec.V2(0.68, 0.22), outline)
	Graphics.drawRect(base + Vec.V2(-0.22, 0.46), Vec.V2(0.44, 0.20), outline)

	-- Foliage layers
	Graphics.drawRect(base + Vec.V2(-0.52, -0.20), Vec.V2(1.04, 0.20), g1)
	Graphics.drawRect(base + Vec.V2(-0.42, 0.04), Vec.V2(0.84, 0.20), g2)
	Graphics.drawRect(base + Vec.V2(-0.30, 0.28), Vec.V2(0.60, 0.18), g3)
	Graphics.drawRect(base + Vec.V2(-0.18, 0.48), Vec.V2(0.36, 0.16), g2)

	local blink = (math.floor(t * 2.5) % 2 == 0)
	local garland = blink and Vec4.createColor(0.9, 0.15, 0.2, 0.9) or Vec4.createColor(0.95, 0.85, 0.2, 0.9)
	Graphics.drawRect(base + Vec.V2(-0.40, 0.12), Vec.V2(0.80, 0.03), garland)
	Graphics.drawRect(base + Vec.V2(-0.28, 0.34), Vec.V2(0.56, 0.03), garland)

	-- Trunk
	Graphics.drawRect(base + Vec.V2(-0.14, -0.48), Vec.V2(0.28, 0.28), trunk)
	Graphics.drawRect(base + Vec.V2(-0.14, -0.48), Vec.V2(0.06, 0.28), trunkHi)

	-- Star
	local starGlow = Vec4.createColor(1, 0.9, 0.2, 0.25)
	local star = Vec4.createColor(1, 0.9, 0.2, 1)
	Graphics.drawRect(base + Vec.V2(-0.07, 0.66), Vec.V2(0.14, 0.14), starGlow)
	Graphics.drawRect(base + Vec.V2(-0.05, 0.68), Vec.V2(0.10, 0.10), star)
end

local M = {
  -- draw functions
  drawPlayer = drawPlayer,
  drawHudText = drawHudText,
  drawTextShadow = drawTextShadow,
  drawCenteredLetter = drawCenteredLetter,
  drawItemBall = drawItemBall,
  drawLetterBall = drawLetterBall,
  drawPixel = drawPixel,
  drawOrnamentBall = drawOrnamentBall,
  drawVictoryTree = drawVictoryTree,

  -- constants
  SEG = SEG,
  ITEM_R = ITEM_R,
  ITEM_TEXT_SIZE = ITEM_TEXT_SIZE,
}

return M
