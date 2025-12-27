local MenuState = {}

function MenuState.update(dt, deps)
	-- drawMenu(deltaTime, drawPlayer, drawTextShadow, resetObjects)
	local Menu = deps.Menu
	local Draw = deps.Draw
	local Gameplay = deps.Gameplay

	Menu.drawMenu(dt, Draw.drawPlayer, Draw.drawTextShadow, Gameplay.resetObjects)
end

return MenuState
