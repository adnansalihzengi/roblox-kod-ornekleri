-- Excerpt from the client script (RiftClient.Boot). It is not a standalone module: Fx (pooled particles, camera shake),
-- Kit (distance check, sounds), handlers and WHITE are defined elsewhere in the game.

-- a street prop shattered (RiftServer.Destruct): real tumbling chunks in the prop's colours, client-only,
-- plus splinters, dust and a thud. Chunks bounce off the street, then sink and fade.
local debrisLive, DEBRIS_MAX = 0, 150
local debrisPhys = PhysicalProperties.new(0.35, 0.7, 0.15)
handlers.Break = function(model, cf, size, vel)
	if typeof(cf) ~= "CFrame" or typeof(size) ~= "Vector3" then return end
	local pos = cf.Position
	if not Kit.near(pos, 260) then return end
	local c1 = (model and model:GetAttribute("DebrisColor")) or Color3.fromRGB(150, 140, 130)
	local c2 = (model and model:GetAttribute("DebrisColor2")) or c1
	vel = typeof(vel) == "Vector3" and vel or Vector3.zero
	local span = math.max(size.X, size.Z)
	local n = math.clamp(math.floor((size.X * size.Y * size.Z) ^ (1 / 3) * 2.4), 6, 16)
	n = math.floor(n * Fx.quality + 0.5)
	for i = 1, n do
		if debrisLive >= DEBRIS_MAX then break end
		local p = Instance.new(i % 3 == 0 and "WedgePart" or "Part")
		local s = math.clamp(span * (0.1 + math.random() * 0.14), 0.45, 3)
		p.Size = Vector3.new(s, s * (0.35 + math.random() * 0.5), s * (0.6 + math.random() * 0.7))
		p.Color = (i % 2 == 0) and c2 or c1
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CFrame = cf * CFrame.new((math.random() - 0.5) * size.X * 0.8, (math.random() - 0.35) * size.Y * 0.6, (math.random() - 0.5) * size.Z * 0.8)
			* CFrame.Angles(math.random() * 6.3, math.random() * 6.3, math.random() * 6.3)
		p.CanTouch, p.CanQuery = false, false
		p.CustomPhysicalProperties = debrisPhys
		p.Parent = Fx.folder
		local out = p.Position - pos
		out = Vector3.new(out.X, 0, out.Z)
		out = out.Magnitude > 0.05 and out.Unit or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		p.AssemblyLinearVelocity = out * (10 + math.random() * 16) + Vector3.new(0, 16 + math.random() * 22, 0) + vel * 0.35
		p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
		debrisLive += 1
		task.delay(3 + math.random() * 1.5, function()
			if not p.Parent then debrisLive -= 1 return end
			p.Anchored = true
			local start = p.CFrame
			Fx.run(0.7, function(a)
				p.Transparency = a
				p.CFrame = start - Vector3.new(0, a * s * 0.6, 0)
			end, function()
				p:Destroy()
				debrisLive -= 1
			end)
		end)
	end
	local flyDir = vel.Magnitude > 1 and vel.Unit or nil
	Fx.burst(pos, c1, 16, { tex = "chip", speed = 34, size = 1.2, life = 0.8, toward = flyDir, spread = flyDir and 70 or 180, drag = 1.2, up = -55, emission = 0.1 })
	Fx.burst(pos, c2, 8, { tex = "chip", speed = 24, size = 0.9, life = 0.7, spread = 180, drag = 1.2, up = -55, emission = 0.1 })
	Fx.burst(pos - Vector3.new(0, size.Y * 0.3, 0), Color3.fromRGB(205, 196, 182), 10, { tex = "dust", speed = 11, size = 6, life = 1.2, spread = 180, drag = 3, emission = 0.05, startScale = 0.5, endScale = 1.8, alpha = 0.35 })
	Fx.pop(pos + Vector3.new(0, size.Y * 0.2, 0), "impact", WHITE, 2, 10, 0.13, { emission = 1 })
	Kit.sfx({ "slam", "hit_heavy", "punch" }, pos, 0.85, 0.7 + math.random() * 0.15)
	if Kit.near(pos, 45) then Fx.shake(0.5, 0.18, pos) end
end

-- the prop stands up again: a soft sparkle so it does not just pop in
handlers.Restore = function(_model, cf, size)
	if typeof(cf) ~= "CFrame" or typeof(size) ~= "Vector3" or not Kit.near(cf.Position, 200) then return end
	Fx.burst(cf.Position, Color3.fromRGB(220, 235, 255), 10, { tex = "spark", speed = 5, size = 1, life = 0.6, spread = 180, emission = 1 })
	Fx.burst(cf.Position - Vector3.new(0, size.Y * 0.4, 0), Color3.fromRGB(210, 205, 195), 6, { tex = "dust", speed = 4, size = 4, life = 0.8, spread = 180, emission = 0.05, alpha = 0.5 })
end

