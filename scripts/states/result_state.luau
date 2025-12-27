local ResultState = {}

local function ensureAnimDefaults()
	_G.resultAnim = _G.resultAnim or {}
	local a = _G.resultAnim
	a.key = a.key or ""
	a.t = a.t or 0.0
	a.done = a.done or false
end

local function resetAnimForKey(key: string)
	_G.resultAnim = { key = key, t = 0.0, done = false }
end

local function clearResultTransitionAndFx()
	-- Transition gate from PlayingState
	_G.resultDelayActive = false
	_G.resultDelayT = 0
	_G.resultNextState = nil

	_G.resultAnim = nil

	-- Clear FX leftovers
	_G.fxPops = {}
	_G.fxParticles = {}
	_G.fxHitFlash = 0.0
	_G.shakeTime = 0.0
	_G.shakeStrength = 0.0
end

function ResultState.update(dt, deps)
	local Graphics = deps.Graphics
	local Text     = deps.Text
	local Io       = deps.Io
	local Vec      = deps.Vec
	local Vec4     = deps.Vec4
	local Gameplay = deps.Gameplay
	local Utils    = deps.Utils

	local GOOD_COL = Gameplay.GOOD_COL
	local BAD_COL  = Gameplay.BAD_COL
	local resetObjects = Gameplay.resetObjects

	ensureAnimDefaults()

	-- Restart animation when state/outcome changes (won/lost) or level changes
	local nonce = tostring(_G.resultNonce or 0)
	local outcomeKey = tostring(_G.gameState) .. ":" .. tostring(_G.level) .. ":" .. nonce

	if _G.resultAnim.key ~= outcomeKey then
		resetAnimForKey(outcomeKey)
	end

	local a = _G.resultAnim
	a.t = a.t + dt

	-- ---- timings (tweak freely) ----
	local T_BG    = 0.40
	local T_STRIP = 0.35
	local GAP     = 0.05

	local t0 = 0.0
	local t1 = t0 + T_BG
	local t2 = t1 + GAP + T_STRIP

	local pBg    = Utils.easeOutCubic(a.t / T_BG)
	local pStrip = Utils.easeOutCubic((a.t - (t1 + GAP)) / T_STRIP)

	if a.t >= (t2 + 0.6) then a.done = true end

	-- ---- DRAW ----
	-- Full-screen dark panel
	local dark = Vec4.createColor(0, 0, 0, 0.88)
	local bgW = 2.0 * pBg
	Graphics.drawRect(Vec.V2(-1.0, -1.0), Vec.V2(bgW, 2.0), dark)

	-- Mid strip
	local stripH = 0.50
	local stripY = -stripH * 0.5
	local stripCol = Vec4.createColor(0.18, 0.18, 0.20, 1.0)

	local stripP = Utils.clamp01(pStrip)
	local stripW = 2.0
	local stripX = 1.0 - (2.0 * stripP)
	Graphics.drawRect(Vec.V2(stripX, stripY), Vec.V2(stripW, stripH), stripCol)

	-- Staggered text reveal
	local textStart = (t1 + GAP) + 0.08
	local tTitle = Utils.clamp01((a.t - (textStart + 0.00)) / 0.22)
	local tSub   = Utils.clamp01((a.t - (textStart + 0.10)) / 0.22)
	local tNext  = Utils.clamp01((a.t - (textStart + 0.20)) / 0.22)

	local aTitle = Utils.smoothstep(tTitle)
	local aSub   = Utils.smoothstep(tSub)
	local aNext  = Utils.smoothstep(tNext)

	local sTitle = 1.0 + 0.06 * Utils.easeOutCubic(tTitle)
	local sSub   = 1.0 + 0.04 * Utils.easeOutCubic(tSub)
	local sNext  = 1.0 + 0.03 * Utils.easeOutCubic(tNext)

	if tTitle > 0 then
		local isWin = (_G.gameState == "won")
		local msg   = isWin and "VICTORY!" or "GAME OVER!"
		local sub   = isWin and "You got the 3 A's!" or "The glitch got you!"
		local nextT = isWin
			and (_G.level < 8 and "Press 'SPACE' for Next Level" or "Merry Christmas, Master of AAA")
			or "Press 'R' to Restart"

		local base = isWin and GOOD_COL or BAD_COL

		local titleCol = Vec4.createColor(base.x, base.y, base.z, aTitle)
		local subCol   = Vec4.createColor(1, 1, 1, aSub)
		local nextCol  = Vec4.createColor(1, 1, 1, aNext)

		local titleSize = 0.12 * sTitle
		local subSize   = 0.06 * sSub
		local nextSize  = 0.05 * sNext

		local driftTitle = 0.03 * (1 - tTitle)
		local driftSub   = 0.03 * (1 - tSub)
		local driftNext  = 0.03 * (1 - tNext)

		Text.font:drawText(msg,   Vec.V2(-0.25,  0.05 + driftTitle), titleSize, titleCol)
		Text.font:drawText(sub,   Vec.V2(-0.24, -0.06 + driftSub),   subSize,   subCol)
		Text.font:drawText(nextT, Vec.V2(-0.24, -0.16 + driftNext),  nextSize,  nextCol)

		if isWin and _G.level == 8 then
			local aReset = Utils.clamp01((a.t - (textStart + 0.28)) / 0.22)
			local resetCol = Vec4.createColor(1, 1, 1, Utils.smoothstep(aReset))
			Text.font:drawText(
				"Press 'SPACE' to Reset",
				Vec.V2(-0.16, -0.69),
				0.045 * (1.0 + 0.02 * Utils.easeOutCubic(aReset)),
				resetCol
			)
		end
	end

	-- ---- INPUT gating ----
	local canInteract = (tNext >= 0.65)
	if not canInteract then
		return
	end

	local isWin = (_G.gameState == "won")

	if isWin and Io.isKeyJustPressed("space") then
		clearResultTransitionAndFx()

		if _G.level < 8 then
			_G.level = _G.level + 1
			_G.gameState = "playing"
		else
			_G.level = 1
			_G.gameState = "menu"
		end

		_G.score = 0
		_G.playerPos = Vec.V2(0, 0)
		resetObjects()

	elseif (not isWin) and Io.isKeyJustPressed("r") then
		clearResultTransitionAndFx()

		_G.gameState = "playing"
		_G.score = 0
		_G.playerPos = Vec.V2(0, 0)
		resetObjects()
	end
end

return ResultState
