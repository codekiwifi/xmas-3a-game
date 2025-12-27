local Loader = require("@vectarine/loader")

local Bgm = {}

local track = Loader.loadAudio("bgm/Pixel_Sleigh_over_Saturn.ogg")
local started = false

function Bgm.update()
	if not track or not track.isReady or not track:isReady() then return end

	track:setVolume(0.6)

	-- start once
	if not started then
		track:play()
		started = true
		return
	end

end

return Bgm
