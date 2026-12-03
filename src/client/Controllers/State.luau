--!strict
-- Latest server snapshot + 1 s stats, with change signals. Read-only mirror; the server decides everything.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local State = {
	data = nil :: any,
	stats = { cash = 0, power = 1, income = 0, boosts = { cash = 0, train = 0 }, luck = { x10 = 0, x100 = 0 } } :: any,
	Changed = Instance.new("BindableEvent"),
	StatsChanged = Instance.new("BindableEvent"),
}

function State.start()
	Remotes.State.OnClientEvent:Connect(function(snap)
		State.data = snap
		State.stats.cash, State.stats.power, State.stats.income = snap.cash, snap.power, snap.income
		State.stats.boosts, State.stats.luck = snap.boosts, snap.luck
		State.Changed:Fire(snap)
		State.StatsChanged:Fire(State.stats)
	end)
	Remotes.Stats.OnClientEvent:Connect(function(s)
		State.stats = s
		if State.data then
			State.data.cash, State.data.power = s.cash, s.power
			State.data.boosts, State.data.luck = s.boosts, s.luck
		end
		State.StatsChanged:Fire(s)
	end)
end

return State
