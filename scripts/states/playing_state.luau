local PlayingState = {}

function PlayingState.update(dt, deps)
	-- Engine deps
	local Debug    = deps.Debug
	local Graphics = deps.Graphics
	local Io       = deps.Io
	local Vec      = deps.Vec
	local Vec4     = deps.Vec4

	-- Modules
	local FX       = deps.FX
	local Gameplay = deps.Gameplay
	local Draw     = deps.Draw

	-- Constants
	local FLEE_SPEED    = deps.const.FLEE_SPEED
	local CHASE_SPEED   = deps.const.CHASE_SPEED
	local CHASE_RANGE   = deps.const.CHASE_RANGE
	local BG_BLINK_FREQ = deps.const.BG_BLINK_FREQ

	-- Aliases
	local PLAY_MIN = Gameplay.PLAY_MIN
	local PLAY_MAX = Gameplay.PLAY_MAX
	local TRAIL_MAX_POINTS = Gameplay.TRAIL_MAX_POINTS
	local TRAIL_BASE_ALPHA = Gameplay.TRAIL_BASE_ALPHA
	local TRAIL_MIN_SPEED = Gameplay.TRAIL_MIN_SPEED
	local GOOD_COL = Gameplay.GOOD_COL
	local BAD_COL = Gameplay.BAD_COL

	local triggerShake    = FX.triggerShake
	local triggerHitFlash = FX.triggerHitFlash
	local spawnPickupPop  = FX.spawnPickupPop
	local spawnParticles  = FX.spawnParticles

	local resetObjects         = Gameplay.resetObjects
	local smoothVec            = deps.Utils.smoothVec
	local edgeContainmentForce = Gameplay.edgeContainmentForce
	local wanderForce          = Gameplay.wanderForce

	local drawPlayer     = Draw.drawPlayer
	local drawLetterBall = Draw.drawLetterBall
	local ITEM_R         = Draw.ITEM_R

	-- Defensive
	_G.gameItems = _G.gameItems or {}
	_G.playerPos = _G.playerPos or Vec.V2(0, 0)
	_G.playerVel = _G.playerVel or Vec.V2(0, 0)
	_G.totalTime = _G.totalTime or 0

	----------------------------------------------------------------
	-- RESULT TRANSITION DELAY (FX finish gate)
	----------------------------------------------------------------
	local realDt = dt
	local simDt  = dt

	if _G.resultDelayActive then
		_G.resultDelayT = (_G.resultDelayT or 0) + realDt

		local minDelay = 0.25

		-- Always wait for hit flash to complete (for loss and win)
		local flashDone = (_G.fxHitFlash or 0) <= 0.0

		-- Only wait for pickup FX if this was a WIN (not for LOSS)
		local waitPickup = (_G.resultWaitPickupFX == true)
		local popsDone  = (not waitPickup) or (_G.fxPops == nil) or (#_G.fxPops == 0)
		local partsDone = (not waitPickup) or (_G.fxParticles == nil) or (#_G.fxParticles == 0)

		if _G.resultDelayT >= minDelay and flashDone and popsDone and partsDone then
			_G.resultDelayActive = false
			_G.resultDelayT = 0
			_G.resultWaitPickupFX = false

			if _G.resultNextState ~= nil then
				_G.gameState = _G.resultNextState
			end
		end

		-- Freeze movement while waiting (but still render)
		simDt = 0
	end

	----------------------------------------------------------------
	-- BACKGROUND
	----------------------------------------------------------------
	local bgColor = Vec4.createColor(0.05, 0.05, 0.1, 1)
	if _G.level == 8 and _G.gameState == "playing" then
		local bgBlink = math.floor(_G.totalTime * BG_BLINK_FREQ * 2) % 2 == 0
		bgColor = bgBlink and GOOD_COL or BAD_COL
	end
	Graphics.clear(bgColor)

	----------------------------------------------------------------
	-- CAMERA
	----------------------------------------------------------------
	local CAM_STRENGTH = 0.10
	local camOffset = Vec.V2(
		-math.clamp(_G.playerPos.x, -1, 1) * CAM_STRENGTH,
		-math.clamp(_G.playerPos.y, -1, 1) * CAM_STRENGTH
	)

	local shakeOffset = Vec.V2(0, 0)
	if (_G.shakeTime or 0) > 0 then
		_G.shakeTime = _G.shakeTime - realDt
		local t = _G.shakeTime * 60.0
		shakeOffset = Vec.V2(math.sin(t * 12.3), math.cos(t * 17.7)):scale(_G.shakeStrength or 0.0)
		if _G.shakeTime <= 0 then
			_G.shakeStrength = 0.0
		end
	end

	_G.cameraOffset = camOffset + shakeOffset

	----------------------------------------------------------------
	-- ITEMS UPDATE + DRAW
	----------------------------------------------------------------
	for _, item in ipairs(_G.gameItems) do
		if not item.collected then
			item.vel = item.vel or Vec.V2(0, 0)
			item.trail = item.trail or {}

			-- BAD ITEMS (chase)
			if item.type == "bad" and _G.level >= 4 then
				local diff = _G.playerPos - item.pos
				local dist = math.sqrt(diff.x ^ 2 + diff.y ^ 2)

				if dist < CHASE_RANGE then
					local desiredVel = Vec.V2(diff.x / dist, diff.y / dist):scale(CHASE_SPEED)
					item.vel = smoothVec(item.vel, desiredVel, 6.0, simDt)
					item.pos = item.pos + item.vel:scale(simDt)
				else
					item.pos = item.pos + item.vel:scale(simDt)
				end
			elseif _G.level >= 2 then
				item.pos = item.pos + item.vel:scale(simDt)
			end

			-- Bounce for movers
			if _G.level >= 2 and (item.type == "bad" or (item.type == "good" and _G.level >= 6)) then
				if math.abs(item.pos.x) > 0.95 then item.vel = Vec.V2(-item.vel.x, item.vel.y) end
				if math.abs(item.pos.y) > 0.95 then item.vel = Vec.V2(item.vel.x, -item.vel.y) end
			end

			-- GOOD ITEMS (flee + wander + edge)
			if item.type == "good" and _G.level >= 3 then
				local diff = item.pos - _G.playerPos
				local dist = math.sqrt(diff.x ^ 2 + diff.y ^ 2)

				local WANDER_SPEED = (_G.level >= 6) and 0.35 or 0.0
				local desiredVel = Vec.V2(0, 0)

				if _G.level >= 6 then
					local w = wanderForce(item.blinkFreq, _G.totalTime)
					desiredVel = desiredVel + w:scale(WANDER_SPEED)
				end

				if dist < 0.5 then
					local fleeDir = Vec.V2(diff.x / dist, diff.y / dist)
					desiredVel = desiredVel + fleeDir:scale(FLEE_SPEED)
				end

				desiredVel = desiredVel + edgeContainmentForce(item.pos)

				item.vel = smoothVec(item.vel, desiredVel, STEER_FLEE, simDt)
				item.pos = item.pos + item.vel:scale(simDt)

				if item.pos.x < PLAY_MIN then item.pos.x = PLAY_MIN; item.vel.x = -item.vel.x * 0.6
				elseif item.pos.x > PLAY_MAX then item.pos.x = PLAY_MAX; item.vel.x = -item.vel.x * 0.6 end

				if item.pos.y < PLAY_MIN then item.pos.y = PLAY_MIN; item.vel.y = -item.vel.y * 0.6
				elseif item.pos.y > PLAY_MAX then item.pos.y = PLAY_MAX; item.vel.y = -item.vel.y * 0.6 end
			end

			-- Color / blink logic
			local color = (item.type == "good") and GOOD_COL or BAD_COL
			if _G.level >= 7 then
				local isBlink = math.floor(_G.totalTime * item.blinkFreq) % 2 == 0
				color = isBlink and GOOD_COL or BAD_COL
			elseif item.type == "bad" and _G.level >= 5 then
				local isBlink = math.floor(_G.totalTime * item.blinkFreq) % 2 == 0
				color = isBlink and GOOD_COL or BAD_COL
			end

			-- COMET TAIL DRAW
			for i = #item.trail, 1, -1 do
				local p = item.trail[i]
				local u = (i - 1) / math.max(1, #item.trail - 1)
				local a = TRAIL_BASE_ALPHA * (1 - u)
				local r = ITEM_R * (0.75 - u * 0.45)
				local tailCol = Vec4.createColor(color.x * 0.85, color.y * 0.85, color.z * 0.85, a)
				Graphics.drawCircle(p + _G.cameraOffset, r, tailCol)
			end

			drawLetterBall(item.char, item.pos + _G.cameraOffset, item.type == "good", color)
		end
	end

	----------------------------------------------------------------
	-- PLAYER DRAW
	----------------------------------------------------------------
	drawPlayer(_G.playerPos + _G.cameraOffset, _G.playerVel, _G.totalTime)

	----------------------------------------------------------------
	-- PLAYER INPUT + MOVE
	----------------------------------------------------------------
	local PLAYER_MAX_SPEED = 1.3
	local PLAYER_ACCEL = 10.0
	local PLAYER_DAMPING = 3.0

	local input = Vec.V2(0, 0)
	if Io.isKeyDown("up") then input = input + Vec.V2(0, 1) end
	if Io.isKeyDown("down") then input = input + Vec.V2(0, -1) end
	if Io.isKeyDown("left") then input = input + Vec.V2(-1, 0) end
	if Io.isKeyDown("right") then input = input + Vec.V2(1, 0) end

	local hasInput = (input.x ~= 0 or input.y ~= 0)
	_G.playerThrust = hasInput

	if hasInput then
		local len = math.sqrt(input.x ^ 2 + input.y ^ 2)
		input = input:scale(1 / len)
		local targetVel = input:scale(PLAYER_MAX_SPEED)
		_G.playerVel = smoothVec(_G.playerVel, targetVel, PLAYER_ACCEL, simDt)
	else
		_G.playerVel = smoothVec(_G.playerVel, Vec.V2(0, 0), PLAYER_DAMPING, simDt)
	end

	_G.playerPos = _G.playerPos + _G.playerVel:scale(simDt)

	----------------------------------------------------------------
	-- TRAIL UPDATE + COLLISIONS
	----------------------------------------------------------------
	for _, item in ipairs(_G.gameItems) do
		if not item.collected then
			-- TRAIL UPDATE
			item.trail = item.trail or {}
			item.vel = item.vel or Vec.V2(0, 0)

			local speed = math.sqrt(item.vel.x * item.vel.x + item.vel.y * item.vel.y)
			if speed > TRAIL_MIN_SPEED then
				table.insert(item.trail, 1, item.pos)
				if #item.trail > TRAIL_MAX_POINTS then table.remove(item.trail) end
			else
				if #item.trail > 0 then table.remove(item.trail) end
			end

			-- COLLISION
			if not _G.resultDelayActive then
				local d = _G.playerPos - item.pos
				if math.sqrt(d.x ^ 2 + d.y ^ 2) < ITEM_R + 0.02 then
					if item.type == "good" then
						item.collected, _G.score = true, _G.score + 1

						spawnPickupPop(item.pos)
						spawnParticles(item.pos, Vec4.createColor(1.0, 1.0, 1.0, 1.0))
						triggerShake(0.01, 0.05)

						if _G.score >= 3 then
							_G.resultDelayActive = true
							_G.resultDelayT = 0
							_G.resultWaitPickupFX = true -- WIN waits for pickup FX

							if _G.level == 7 then
								_G.victoryToken = (_G.victoryToken or 0) + 1
								_G.resultNextState = "victory_page"
							else
								_G.resultNextState = "won"
							end

							break
						end
					else
						-- LOSS: do NOT wait for old pickup particles/pops
						triggerShake(0.04, 0.17)
						triggerHitFlash(0.12)

						_G.resultDelayActive = true
						_G.resultDelayT = 0
						_G.resultWaitPickupFX = false -- LOSS ignores pickup FX
						_G.resultNextState = "lost"

						break
					end
				end
			end
		end
	end

	Debug.fprint("LEVEL: " .. tostring(_G.level) .. " | Score: " .. tostring(_G.score) .. "/3")
end

return PlayingState
