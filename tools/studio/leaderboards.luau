-- ------------------------------------------------------------------ leaderboards (filled by LeaderboardService)
do
	local old = workspace:FindFirstChild("Leaderboards")
	if old then
		old:Destroy()
	end
	local lb = F(workspace, "Leaderboards")
	local spots = {
		{ "Earned", "💰 MOST MONEY", CFrame.new(-68, 0, -12) * CFrame.Angles(0, math.rad(-90), 0), C(70, 190, 90) },
		{ "Luck", "⭐ LUCKIEST CATCH", CFrame.new(-68, 0, -48) * CFrame.Angles(0, math.rad(-90), 0), C(255, 180, 40) },
		{ "Power", "💪 STRONGEST", CFrame.new(68, 0, -12) * CFrame.Angles(0, math.rad(90), 0), C(80, 150, 255) },
	}
	for _, sp in spots do
		local m = M(lb, sp[1])
		local base = sp[3]
		for _, sx in { -1, 1 } do
			P(m, "Leg", Vector3.new(1.2, 6, 1.2), base * CFrame.new(sx * 6.5, 3, 0), C(250, 250, 250))
		end
		local board = P(m, "BoardPart", Vector3.new(15, 16, 1), base * CFrame.new(0, 13, 0), sp[4])
		local sg = Instance.new("SurfaceGui")
		sg.Name = "Board"
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 24
		sg.LightInfluence = 0
		sg.MaxDistance = 160
		local bg = Instance.new("Frame")
		bg.Size = UDim2.new(1, -24, 1, -24)
		bg.Position = UDim2.fromOffset(12, 12)
		bg.BackgroundColor3 = C(34, 31, 44)
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 16)
		cr.Parent = bg
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 4)
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = bg
		local function line(name, text, h, order, color)
			local t = Instance.new("TextLabel")
			t.Name = name
			t.Size = UDim2.new(1, -20, 0, h)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = text
			t.TextColor3 = color or C(255, 255, 255)
			t.LayoutOrder = order
			local st = Instance.new("UIStroke")
			st.Thickness = 2
			st.Color = C(20, 16, 30)
			st.Parent = t
			t.Parent = bg
		end
		line("Title", sp[2], 44, 0, sp[4]:Lerp(C(255, 255, 255), 0.4))
		line("Note", "", 18, 1, C(190, 190, 210))
		for i = 1, 10 do
			line("Row" .. i, "", 26, 1 + i, i == 1 and C(255, 215, 60) or i <= 3 and C(220, 225, 240) or C(200, 200, 215))
		end
		bg.Parent = sg
		sg.Parent = board
	end
end

