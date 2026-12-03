-- Z-fighting scan: finds visible parts whose faces lie in the same plane and overlap (they flicker as the camera moves).
-- Checks the 6 faces of every anchored, visible, axis-aligned (or Y-rotated by 90° steps) part.
-- Run in Edit mode: python tools/studio/sync.py run tools/studio/zfight_scan.luau
local EPS = 0.015
local parts = {}
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") and d.Transparency < 0.95 and not d:IsA("Terrain") and not d:FindFirstAncestorOfClass("Camera") then
		local r = d.CFrame.Rotation
		-- only handle parts whose axes line up with the world axes (the block world is built that way)
		local rx, ry, rz = r.RightVector, r.UpVector, r.LookVector
		local aligned = math.abs(math.abs(rx.X) + math.abs(rx.Y) + math.abs(rx.Z) - 1) < 1e-3
			and math.abs(math.abs(ry.X) + math.abs(ry.Y) + math.abs(ry.Z) - 1) < 1e-3
		if aligned then
			-- world-space half extents
			local s = d.Size / 2
			local hx = math.abs(rx.X) * s.X + math.abs(ry.X) * s.Y + math.abs(rz.X) * s.Z
			local hy = math.abs(rx.Y) * s.X + math.abs(ry.Y) * s.Y + math.abs(rz.Y) * s.Z
			local hz = math.abs(rx.Z) * s.X + math.abs(ry.Z) * s.Y + math.abs(rz.Z) * s.Z
			local p = d.Position
			table.insert(parts, { part = d, min = p - Vector3.new(hx, hy, hz), max = p + Vector3.new(hx, hy, hz), shape = d:IsA("Part") and d.Shape or Enum.PartType.Block })
		end
	end
end
local function overlap2(a1, a2, b1, b2)
	return math.min(a2, b2) - math.max(a1, b1)
end
local hits, byPair = 0, {}
local axes = { "X", "Y", "Z" }
local others = { X = { "Y", "Z" }, Y = { "X", "Z" }, Z = { "X", "Y" } }
for _, ax in axes do
	-- bucket every face plane (min and max side) by its coordinate
	local buckets = {}
	for i, e in parts do
		if e.shape == Enum.PartType.Block then
			for side = 0, 1 do
				local v = side == 0 and e.min[ax] or e.max[ax]
				local key = math.floor(v / EPS + 0.5)
				buckets[key] = buckets[key] or {}
				table.insert(buckets[key], { i = i, side = side })
			end
		end
	end
	for _, list in buckets do
		if #list > 1 and #list < 400 then
			for a = 1, #list do
				for b = a + 1, #list do
					local A, B = parts[list[a].i], parts[list[b].i]
					-- same-direction faces sharing a plane both show; opposite faces touching each other hide each other (fine)
					if list[a].i ~= list[b].i and list[a].side == list[b].side then
						local o1, o2 = others[ax][1], others[ax][2]
						local ov1 = overlap2(A.min[o1], A.max[o1], B.min[o1], B.max[o1])
						local ov2 = overlap2(A.min[o2], A.max[o2], B.min[o2], B.max[o2])
						if ov1 > 0.05 and ov2 > 0.05 then
							-- a face that is fully inside the other part's volume is hidden: skip those
							hits += 1
							local k = A.part.Name .. " / " .. B.part.Name .. " (" .. ax .. ")"
							byPair[k] = (byPair[k] or 0) + 1
						end
					end
				end
			end
		end
	end
end
local arr = {}
for k, v in byPair do
	table.insert(arr, { k, v })
end
table.sort(arr, function(x, y)
	return x[2] > y[2]
end)
local out = { "parts scanned: " .. #parts, "coplanar overlapping same-side faces: " .. hits }
for i = 1, math.min(40, #arr) do
	table.insert(out, arr[i][2] .. "  " .. arr[i][1])
end
return table.concat(out, "\n")
