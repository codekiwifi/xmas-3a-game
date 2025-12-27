local Graphics = require("@vectarine/graphics")
local Io = require("@vectarine/io")
local Text = require("@vectarine/text")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")
local Loader = require("@vectarine/loader")

-- Existing modules
local utilsRes, Utils = Loader.loadScript("scripts/utils.luau", require("utils.luau"))

local function drawMenu(dt: number, drawPlayerFn, drawTextShadowFn, resetObjectsFn)
    _G.menuTimer = (_G.menuTimer or 0) + dt
    local time = _G.menuTimer -- - 1

    -- BACKGROUND
	Graphics.drawRect(Vec.V2(-1, -1), Vec.V2(2, 2), Vec4.createColor(0.04, 0.04, 0.07, 1))

    -- STARS & SNOW ANIMATION
    for i = 1, 40 do
        local speed = (i % 6 + 1) * 0.12
        local x = -1 + ((i * 0.45 + time * 0.04) % 2)
        local y = 1 - ((i * 0.77 + time * speed) % 2)
        local size = (i % 4 == 0) and 0.008 or 0.004 
        local pAlpha = (0.2 + math.sin(time + i) * 0.1) 
        Graphics.drawRect(Vec.V2(x, y), Vec.V2(size, size), Vec4.createColor(1, 1, 1, pAlpha))
    end

    -- PLAYER FLYING IN THE BACKGROUND
    do
        -- Smooth looping path
        local ax, ay = 0.85, 0.55
        local ox, oy = 0.35, 0.08
        -- local wx, wy = 0.22, 0.31
		local wx, wy = 0.55, 0.75   

        local px = ox + ax * math.sin(time * wx)
        local py = oy + ay * math.cos(time * wy)
        local p = Vec.V2(px, py)

        -- Analytic velocity
        local vx = ax * wx * math.cos(time * wx)
        local vy = -ay * wy * math.sin(time * wy)
        local v = Vec.V2(vx, vy)

        local spd = math.sqrt(vx * vx + vy * vy)
        local dir = (spd > 1e-5) and Vec.V2(vx / spd, vy / spd) or Vec.V2(0, 1)

        for k = 1, 12 do
            local u = (k - 1) / 11
            local back = p - dir:scale(0.030 + u * 0.22)
            local r = 0.010 * (1 - u) + 0.004
            local a = (0.10 * (1 - u))
            Graphics.drawCircle(back, r, Vec4.createColor(0.35, 0.75, 1.0, a))
        end

        local oldThrust = _G.playerThrust
        _G.playerThrust = (math.sin(time * 6.0) > -0.15)
        drawPlayerFn(p, v, time)
        _G.playerThrust = oldThrust

        Graphics.drawRect(Vec.V2(-1, -1), Vec.V2(2, 2), Vec4.createColor(0, 0, 0, 0.10))
    end

    -- THE 3 GIANTS "A"s
    if time < 2.8 then
        for i = 1, 3 do
            local delay = (i - 1) * 0.6
            local aAlpha = math.clamp((time - delay) * 3, 0, 1) * math.clamp((2.5 - time) * 4, 0, 1)
            local xPos = -0.55 + (i - 1) * 0.45
            if aAlpha > 0 then
                local scale = 0.5 + math.sin(time * 2) * 0.02 
                drawTextShadowFn("A", Vec.V2(xPos, -0.15), scale, Vec4.createColor(1, 0.9, 0.2, aAlpha))
            end
        end
        return 
    end

    -- MENU FADE-IN
    local menuAlpha = math.clamp(time - 2.8, 0, 1)
    
    if Io.isKeyJustPressed("down") then _G.menuIndex = (_G.menuIndex % 3) + 1 end
    if Io.isKeyJustPressed("up") then _G.menuIndex = (_G.menuIndex - 2) % 3 + 1 end

    -- TITLE
    local titlePulse = math.sin(time * 3) * 0.006
    drawTextShadowFn("THE CHRISTMAS", Vec.V2(-0.55, 0.54 + titlePulse), 0.19, Vec4.createColor(1, 1, 1, menuAlpha))
    drawTextShadowFn("AAA GAME", Vec.V2(-0.55, 0.28 + titlePulse), 0.29, Vec4.createColor(1, 0.9, 0.2, menuAlpha))

    -- BUTTON OPTIONS
    local options = {
        { label = "EASY MODE",   val = 0.3, col = Vec4.createColor(0.1, 1.0, 0.4, 1) }, 
        { label = "NORMAL MODE", val = 1.8, col = Vec4.createColor(0.2, 0.7, 1.0, 1) },
        { label = "HARD MODE",   val = 2.5, col = Vec4.createColor(1.0, 0.1, 0.2, 1) }  
    }

    for i, opt in ipairs(options) do
        local isSelected = (_G.menuIndex == i)
        local y = 0.18 - (i * 0.22)
        local basePos = Vec.V2(-0.4, y)
        local size = Vec.V2(0.8, 0.14)
        
        local xOffset = isSelected and (0.06 + math.sin(time * 10) * 0.01) or 0
        local drawPos = basePos + Vec.V2(xOffset, 0)

        local bgA = isSelected and 0.25 or 0.1
        Graphics.drawRect(drawPos, size, Vec4.createColor(1, 1, 1, bgA * menuAlpha))
        Graphics.drawRect(drawPos, Vec.V2(0.015, size.y), Vec4.createColor(opt.col.x, opt.col.y, opt.col.z, menuAlpha))
        
        -- Text Label
        local textCol = isSelected and Vec4.WHITE or Vec4.createColor(0.7, 0.7, 0.7, 1)
        textCol.w = menuAlpha
        Text.font:drawText(opt.label, drawPos + Vec.V2(0.06, 0.04), 0.07, textCol)

        if isSelected then
            local markerAlpha = (0.6 + math.sin(time * 12) * 0.4) * menuAlpha
            drawTextShadowFn(">", drawPos - Vec.V2(0.12, -0.04), 0.08, Vec4.createColor(opt.col.x, opt.col.y, opt.col.z, markerAlpha))
        end
    end

    -- FOOTER
    drawTextShadowFn("Press SPACE to Start", Vec.V2(-0.2, -0.75), 0.045, Vec4.createColor(1, 1, 1, menuAlpha * 0.8))
    
    if Io.isKeyJustPressed("space") and menuAlpha > 0.8 then
        _G.STEER_FLEE = options[_G.menuIndex].val
        _G.gameState = "playing"
        _G.menuTimer = 0
        if resetObjectsFn then resetObjectsFn() end
    end
end

local M = { drawMenu = drawMenu }
return M
