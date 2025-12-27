local FLEE_SPEED, CHASE_SPEED = 0.6, 0.4
local CHASE_RANGE, BG_BLINK_FREQ = 0.45, 1.2

local Debug    = require("@vectarine/debug")
local Graphics = require("@vectarine/graphics")
local Io       = require("@vectarine/io")
local Persist  = require("@vectarine/persist")
local Text     = require("@vectarine/text")
local Vec      = require("@vectarine/vec")
local Vec4     = require("@vectarine/vec4")
local Loader   = require("@vectarine/loader")

-- Existing modules
local utilsRes, Utils       = Loader.loadScript("scripts/utils.luau", require("utils.luau"))
local fxRes, FX             = Loader.loadScript("scripts/fx.luau", require("fx.luau"))
local gpRes, Gameplay       = Loader.loadScript("scripts/gameplay.luau", require("gameplay.luau"))
local drawRes, Draw         = Loader.loadScript("scripts/draw.luau", require("draw.luau"))
local menuRes, Menu         = Loader.loadScript("scripts/menu.luau", require("menu.luau"))
local bgmRes, Bgm           = Loader.loadScript("scripts/bgm.luau", require("bgm.luau"))

-- State modules
local stMenuRes, MenuState      = Loader.loadScript("scripts/states/menu_state.luau", require("states/menu_state.luau"))
local stPlayRes, PlayingState   = Loader.loadScript("scripts/states/playing_state.luau", require("states/playing_state.luau"))
local stVicRes, VictoryState    = Loader.loadScript("scripts/states/victory_state.luau", require("states/victory_state.luau"))
local stResRes, ResultState     = Loader.loadScript("scripts/states/result_state.luau", require("states/result_state.luau"))

local function _modulesReady()
	return utilsRes:isReady()
		and fxRes:isReady()
		and gpRes:isReady()
		and drawRes:isReady()
		and menuRes:isReady()
		and bgmRes:isReady()
		and stMenuRes:isReady()
		and stPlayRes:isReady()
		and stVicRes:isReady()
		and stResRes:isReady()
end

-- Persists
Persist.onReload("menu", "gameState")
Persist.onReload(0, "menuTimer")
Persist.onReload(1, "menuIndex")
Persist.onReload(1.0, "STEER_FLEE")

Persist.onReload(Vec.V2(0, 0), "playerPos")
Persist.onReload(Vec.V2(0, 0), "playerVel")
Persist.onReload(0, "score")
Persist.onReload(1, "level")
Persist.onReload(0, "totalTime")

Persist.onReload({}, "fxPops")
Persist.onReload({}, "fxParticles")
Persist.onReload(0.0, "fxHitFlash")
Persist.onReload(0.0, "shakeTime")
Persist.onReload(0.0, "shakeStrength")

Persist.onReload(Vec.V2(0, 0), "cameraOffset")

local function getStateModule(gameState: string)
	if gameState == "menu" then return MenuState end
	if gameState == "playing" then return PlayingState end
	if gameState == "victory_page" then return VictoryState end
	return ResultState -- "won" / "lost"
end

function Update(deltaTime: number)
	if not _modulesReady() then
		Graphics.clear(Vec4.WHITE)
		Text.font:drawText("Loading...", Vec.V2(-0.18, 0.0), 0.10)
		return
	end

	Bgm.update()

	_G.totalTime = (_G.totalTime or 0) + deltaTime

	local deps = {
		Debug = Debug, Graphics = Graphics, Io = Io, Persist = Persist, Text = Text, Vec = Vec, Vec4 = Vec4,
		Utils = Utils, FX = FX, Gameplay = Gameplay, Draw = Draw, Menu = Menu,
		const = {
			FLEE_SPEED = FLEE_SPEED,
			CHASE_SPEED = CHASE_SPEED,
			CHASE_RANGE = CHASE_RANGE,
			BG_BLINK_FREQ = BG_BLINK_FREQ,
		}
	}

	local state = getStateModule(_G.gameState)
	state.update(deltaTime, deps)

	-- FX on top
	FX.updateAndDrawFX(deltaTime)
	FX.drawHitVignette(deltaTime)
end
