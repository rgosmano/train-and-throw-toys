--!strict
-- Client entry. Controllers get a shared context table; nothing here decides money or rolls.
local Controllers = script:WaitForChild("Controllers")
local ctx: any = {}
ctx.UI = require(Controllers.UIKit)
ctx.State = require(Controllers.State)
ctx.HUD = require(Controllers.HUD)
ctx.Panels = require(Controllers.Panels)
ctx.Throw = require(Controllers.ThrowController)
ctx.Gym = require(Controllers.GymController)
ctx.World = require(Controllers.WorldController)
ctx.Ambience = require(Controllers.AmbienceController)
ctx.Wildlife = require(Controllers.WildlifeController)
for _, k in { "HUD", "Panels", "Throw", "Gym", "World", "Ambience", "Wildlife" } do
	ctx[k].init(ctx)
end
ctx.State.start()
for _, k in { "HUD", "Panels", "Throw", "Gym", "World", "Ambience", "Wildlife" } do
	if ctx[k].start then
		ctx[k].start()
	end
end
