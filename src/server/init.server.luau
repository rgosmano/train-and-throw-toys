--!strict
-- Server entry: creates remotes, wires services. Every RemoteEvent is validated in its service.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local remoteNames = {
	"State", "Stats", "Notify", "Popup",
	"ThrowBegin", "ThrowRelease", "ThrowResult", "ThrowDone", "ThrowFx",
	"GymStart", "GymStop", "GymRep", "GymUpgrade", "GymState", "Rep",
	"Animal", "SellShack", "Trail", "ToyBuy", "PenUpgrade", "Buy", "Announce", "Settings", "Race", "Gift", "Caught", "Admin", "Stay", "Purchased",
}
local folder = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
folder.Name = "Remotes"
local Remotes = {}
for _, n in remoteNames do
	local r = folder:FindFirstChild(n) or Instance.new("RemoteEvent")
	r.Name = n
	r.Parent = folder
	Remotes[n] = r
end
folder.Parent = ReplicatedStorage

local Services = script:WaitForChild("Services")
local S = {
	Remotes = Remotes,
	Data = require(Services.DataService),
	Player = require(Services.PlayerService),
	Throw = require(Services.ThrowService),
	Gym = require(Services.GymService),
	Animal = require(Services.AnimalService),
	Shop = require(Services.ShopService),
	Leaderboard = require(Services.LeaderboardService),
	Analytics = require(Services.Analytics),
	Event = require(Services.EventService),
	Admin = require(Services.AdminService),
}
S.Data.init()
for _, k in { "Player", "Throw", "Gym", "Animal", "Shop", "Leaderboard", "Event", "Admin" } do
	S[k].init(S)
end
for _, k in { "Event", "Throw", "Gym", "Animal", "Shop", "Player", "Leaderboard", "Admin" } do
	S[k].start()
end
print("[Train & Throw] server ready")

-- Studio-only test hook: workspace:SetAttribute("Debug", "cash 1e6" | "power 5000" | "luck100" | "toy 5")
if game:GetService("RunService"):IsStudio() then
	workspace:GetAttributeChangedSignal("Debug"):Connect(function()
		local cmd = tostring(workspace:GetAttribute("Debug") or "")
		local word, n = cmd:match("^(%S+)%s*(%S*)")
		local num = tonumber(n) or 0
		for _, p in game:GetService("Players"):GetPlayers() do
			local d = S.Data.get(p)
			if d then
				if word == "cash" then
					d.cash += num
				elseif word == "power" then
					d.power += num
				elseif word == "size" then
					workspace:SetAttribute("DebugSize", num) -- next catches use this size (Studio only)
				elseif word == "perfect" then
					workspace:SetAttribute("DebugPerfect", num ~= 0) -- "perfect 1" / "perfect 0"
				elseif word == "luck100" then
					d.luck.x100 += 1
				elseif word == "toy" then
					for i = 1, math.clamp(num, 1, #Config.Toys) do
						d.toys[i] = true
					end
					d.toy = math.clamp(num, 1, #Config.Toys)
				end
				S.Player.pushState(p)
				S.Player.pushStats(p)
			end
		end
		print("[Debug]", cmd)
	end)
end
