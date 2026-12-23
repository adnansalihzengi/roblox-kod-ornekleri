-- Destruct: breakable street props. A body flung through a prop (ragdoll, launch, heavy knock), a wall splat into
-- one, or any crater (slams, dive kicks, big skills) next to one breaks it. The server hides the model (no
-- collision, no queries, lights off) and tells every client to throw debris; it stands up again after RESPAWN
-- seconds, once nobody is inside it. Breakable models carry Breakable=true plus DebrisColor and DebrisColor2
-- (set by ServerStorage.RiftTools.ArenaBuild). Debris is client-only, so the server pays nothing for it.
local RunService = game:GetService("RunService")

local Destruct = {}
local Combat

Destruct.RESPAWN = 25 -- seconds a broken prop stays down
local FLING_SPEED = 24 -- studs/s a flung body needs to smash through
local BODY_RADIUS = 3.4
local broken = {} -- [model] = { saved = { [instance] = values }, at = os.clock() }
Destruct.broken = broken
Destruct.count = 0 -- props broken since start (tests)

local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.MaxParts = 40
local function refreshFilter()
	local list = {}
	local a = workspace:FindFirstChild("RiftArena")
	if a then
		local city = a:FindFirstChild("City")
		if city then
			for _, n in ipairs({ "StreetProps", "Green", "Underground" }) do
				local f = city:FindFirstChild(n)
				if f then table.insert(list, f) end
			end
		end
		local props = a:FindFirstChild("Props")
		if props then table.insert(list, props) end
	end
	params.FilterDescendantsInstances = list
end

-- the breakable model a part belongs to (nil if none, or already broken)
function Destruct.owner(inst)
	local m = inst
	while m and m ~= workspace do
		if m:IsA("Model") and m:GetAttribute("Breakable") then
			return (not broken[m]) and m or nil
		end
		m = m.Parent
	end
	return nil
end

local function occupied(cf, size)
	for _, st in pairs(Combat.states) do
		if st.root and st.root.Parent then
			local p = cf:PointToObjectSpace(st.root.Position)
			if math.abs(p.X) < size.X / 2 + 2.5 and math.abs(p.Z) < size.Z / 2 + 2.5 and math.abs(p.Y) < size.Y / 2 + 4 then
				return true
			end
		end
	end
	return false
end

local function restore(m)
	local rec = broken[m]
	if not rec or not m.Parent then broken[m] = nil return end
	local cf, size = m:GetBoundingBox()
	if occupied(cf, size) then
		task.delay(3, restore, m)
		return
	end
	for inst, v in pairs(rec.saved) do
		if inst.Parent then
			if inst:IsA("BasePart") then
				inst.Transparency, inst.CanCollide, inst.CanQuery = v[1], v[2], v[3]
			else
				inst.Enabled = v[1]
			end
		end
	end
	broken[m] = nil
	m:SetAttribute("Broken", nil)
	Combat.fx("Restore", m, cf, size)
end

-- Breaks one model. vel: the velocity that hit it (debris flies along it). Returns true if it broke.
function Destruct.breakModel(m, vel)
	if not m or broken[m] or not m.Parent or not m:GetAttribute("Breakable") then return false end
	local cf, size = m:GetBoundingBox()
	local rec = { saved = {}, at = os.clock() }
	broken[m] = rec
	Destruct.count += 1
	-- the event goes out before the parts vanish, so clients can still read the model as it stood
	Combat.fx("Break", m, cf, size, typeof(vel) == "Vector3" and vel or Vector3.zero)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			rec.saved[d] = { d.Transparency, d.CanCollide, d.CanQuery }
			d.Transparency, d.CanCollide, d.CanQuery = 1, false, false
		elseif d:IsA("Light") then
			rec.saved[d] = { d.Enabled }
			d.Enabled = false
		end
	end
	m:SetAttribute("Broken", true)
	if m:GetAttribute("WeakFloor") then Destruct.floorsBroken += 1 end
	task.delay(tonumber(m:GetAttribute("Respawn")) or Destruct.RESPAWN, restore, m)
	return true
end

-- Weak floors (the market skylights) only give way under a crater or a body coming down hard onto them; a body
-- skidding across the glass does not break it.
local function flungBreaks(m, v)
	if m:GetAttribute("WeakFloor") then return v.Y < -26 or v.Magnitude > 70 end
	return true
end
Destruct.floorsBroken = 0

-- Breaks the prop this part belongs to (wall splats call it with the part the ray hit).
function Destruct.breakAt(inst, vel)
	local m = inst and Destruct.owner(inst)
	return m ~= nil and Destruct.breakModel(m, vel)
end

-- Wall holes: buildings never fall, but a body smashed into one or a projectile on its wall leaves a hole (a decal
-- with a broken rim, drawn by every client, gone after HOLE_LIFE). At most HOLES_PER_BUILDING live per building.
local HOLE_LIFE, HOLES_PER_BUILDING = 35, 6
local holes = {} -- [building model] = count of live holes
Destruct.holeCount = 0
local function buildingOf(inst)
	local a = workspace:FindFirstChild("RiftArena")
	if not a or not inst then return nil end
	local city = a:FindFirstChild("City")
	-- the market's tiled walls are plain parts tagged HoleWall: each wall piece counts as its own building
	if inst:GetAttribute("HoleWall") then return inst end
	local ug = city and city:FindFirstChild("Underground")
	local roots = { city and city:FindFirstChild("Buildings"), a:FindFirstChild("Props"), ug and ug:FindFirstChild("Shops"), ug and ug:FindFirstChild("Pillars") }
	local m = inst.Parent
	while m and m ~= workspace do
		if m:IsA("Model") and not m:GetAttribute("Breakable") then
			for _, r in ipairs(roots) do
				-- props: only the big ruined buildings take holes
				if r and m.Parent == r and (r.Name ~= "Props" or m.Name:find("ruin_building")) then return m end
			end
		end
		m = m.Parent
	end
	return nil
end
Destruct.buildingOf = buildingOf

function Destruct.wallHole(inst, pos, normal, size)
	local b = buildingOf(inst)
	if not b or typeof(pos) ~= "Vector3" or typeof(normal) ~= "Vector3" or math.abs(normal.Y) > 0.5 then return false end
	-- a lit window or sign would wash the decal out: no hole there
	if inst:IsA("BasePart") and inst.Material == Enum.Material.Neon then return false end
	if (holes[b] or 0) >= HOLES_PER_BUILDING then return false end
	holes[b] = (holes[b] or 0) + 1
	Destruct.holeCount += 1
	task.delay(HOLE_LIFE, function() holes[b] = math.max(0, (holes[b] or 1) - 1) end)
	Combat.fx("WallHole", pos, normal, math.clamp(tonumber(size) or 5, 2.5, 9), HOLE_LIFE)
	return true
end

-- Breaks every prop within radius of pos (craters, landings).
function Destruct.impact(pos, radius, vel)
	if typeof(pos) ~= "Vector3" then return 0 end
	local n = 0
	for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, radius or 8, params)) do
		local m = Destruct.owner(p)
		if m then
			local out = m:GetPivot().Position - pos
			out = Vector3.new(out.X, 0, out.Z)
			if Destruct.breakModel(m, (typeof(vel) == "Vector3" and vel) or (out.Magnitude > 0.1 and out.Unit * 40 or Vector3.zero)) then n += 1 end
		end
	end
	return n
end

function Destruct.init(combat)
	Combat = combat
	refreshFilter()
	Combat.breakAt = Destruct.breakAt
	Combat.impact = Destruct.impact
	Combat.wallHole = Destruct.wallHole
	-- every crater any move makes also smashes the props around it
	local fx = Combat.fx
	Combat.fx = function(kind, ...)
		fx(kind, ...)
		if kind == "Crater" then
			local pos, radius = ...
			if typeof(pos) == "Vector3" then task.defer(Destruct.impact, pos, (tonumber(radius) or 8) * 1.1) end
		end
	end
	local acc, refresh = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		refresh += dt
		if refresh > 5 then refresh = 0 refreshFilter() end
		if acc < 0.05 then return end
		acc = 0
		local t = os.clock()
		for _, st in pairs(Combat.states) do
			local root = st.root
			if root and root.Parent and (t < (st.flungUntil or 0) or t < st.ragdollUntil) then
				local v = root.AssemblyLinearVelocity
				-- a body flying fast into a building wall punches a hole where it lands (once per flight)
				local flat = Vector3.new(v.X, 0, v.Z)
				if flat.Magnitude > 38 and t > (st.holeReady or 0) then
					local ray = Combat.mapRay(root.Position, flat.Unit * (flat.Magnitude * 0.08 + 2.5))
					if ray and ray.Instance.Transparency < 1 and Destruct.wallHole(ray.Instance, ray.Position, ray.Normal, flat.Magnitude / 11) then
						st.holeReady = t + 1.2
					end
				end
				if v.Magnitude > FLING_SPEED then
					for _, p in ipairs(workspace:GetPartBoundsInRadius(root.Position + v.Unit * 1.2, BODY_RADIUS, params)) do
						local m = Destruct.owner(p)
						if m and flungBreaks(m, v) then Destruct.breakModel(m, v) end
					end
				end
			end
		end
	end)
end

return Destruct
