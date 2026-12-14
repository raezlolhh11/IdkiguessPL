-- Raez.Club
-- One script. The Blossom UI is loaded from your GitHub link (TogButtonBlossom/message-2_r.lua).
-- Premium gold: players, ESP and glows. White-gold: guns and kill flash. Rose gold: surroundings and UI accent.
-- Guard is per server (JobId): a rejoin into a new server runs normally.

local genv = (type(getgenv) == "function" and getgenv()) or _G
if genv.RaezClubJob == game.JobId then
	warn("[Raez.Club] already running in this server. Rejoin to reopen.")
	return
end

-- ============ UI LIBRARY (Blossom, loaded from GitHub) ============
local BLOSSOM_URL = "https://raw.githubusercontent.com/raezlolhh11/TogButtonBlossom/refs/heads/main/message-2_r.lua"
local Blossom = loadstring(game:HttpGet(BLOSSOM_URL))()
assert(Blossom and Blossom.new, "[Raez.Club] Blossom UI failed to load from " .. BLOSSOM_URL)

local function buildRaezClub()

-- ============ RAEZ.CLUB FEATURES ============
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

-- Premium gold: players, ESP, character
local GOLD = Color3.fromRGB(212, 175, 55)
local GOLD_LIGHT = Color3.fromRGB(245, 215, 130)
local GOLD_DEEP = Color3.fromRGB(150, 110, 30)
-- White-gold: guns and kill flash (bright, not yellow)
local WHITE_GOLD = Color3.fromRGB(245, 225, 185)
-- Rose gold: surroundings (FOV ring, aim line, target dot, hit log, damage numbers, UI accent)
local ROSE = Color3.fromRGB(232, 180, 170)
local ROSE_LIGHT = Color3.fromRGB(248, 216, 208)

local hasDrawing = Drawing ~= nil and type(Drawing.new) == "function"

local Settings = {
	-- Combat
	SilentAim = false,
	UseFOV = true,
	ShowFOV = true,
	SilentAimFOV = 120,
	WallCheck = true,
	TeamCheck = true,
	AimBody = false,
	Ragebot = false,
	RagebotWallbang = true,
	RagebotTeamCheck = true,
	RagebotFire = true,
	-- Visuals
	ESP = false,
	ESPNames = true,
	ESPChams = true,
	ESPBox = true,
	ESPSkeleton = true,
	ESPTracers = true,
	ESPTeamCheck = true,
	ESPColor = GOLD,
	CameraFOVEnabled = false,
	CameraFOV = 70,
	-- Style
	ChinaHat = false,
	HatColor = GOLD,
	CharacterGlow = false,
	-- Gun
	GunGlow = false,
	GunFastFire = false,
	GunAutoFire = false,
	GunNoSpread = false,
	GunAutoReload = false,
	-- Misc
	InfiniteJump = false,
	Noclip = false,
	InfiniteStamina = false,
	Invisible = false,
	HitboxExpander = false,
	HitboxTeamCheck = true,
	HitboxSize = 1,
	HitboxTransparency = 0.5,
	HitboxShape = "Box",
	-- Kill aura / speed / glow / logs / aim drawings
	KillAura = false,
	KillAuraRange = 25,
	Speed = false,
	SpeedValue = 30,
	GlowIntensity = 100,
	HitLog = false,
	DamageNumbers = false,
	AimLine = true,
	TargetDot = true,
	-- Kill features (ported from raw.txt kill feed logic)
	KillNotify = true,
	KillLogs = false,
	KillFlash = true,
	KillSoundOn = false,
}

local HAT_NAME = "RaezHat"
local HAT_MESH_ID = "rbxassetid://1033714"
local HAT_SCALE = Vector3.new(1.7, 1.1, 1.7)

-- Shared state
local currentAimPart = nil
local currentAimPlayer = nil
local insideInternalRaycast = false

-- ============ TARGETING ============
local function isEnemy(plr, teamCheck)
	if plr == LocalPlayer then return false end
	if teamCheck and plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then
		return false
	end
	return true
end

local function getAimPart(char, body)
	if body then
		return char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
	end
	return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end

local function isVisible(origin, part, targetChar)
	local prev = insideInternalRaycast
	insideInternalRaycast = true
	local ok, visible = pcall(function()
		local ignore = { targetChar }
		if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
		if Workspace.CurrentCamera then table.insert(ignore, Workspace.CurrentCamera) end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.CollisionGroup = "ClientBullet"
		params.IgnoreWater = true

		local from = origin
		local to = part.Position
		for _ = 1, 5 do
			params.FilterDescendantsInstances = ignore
			local dir = to - from
			if dir.Magnitude < 0.01 then return true end
			local hit = Workspace:Raycast(from, dir, params)
			if not hit then return true end
			local inst = hit.Instance
			if inst.Transparency >= 0.9 or not inst.CanCollide then
				table.insert(ignore, inst)
				from = hit.Position + dir.Unit * 0.05
			else
				return false
			end
		end
		return false
	end)
	insideInternalRaycast = prev
	return (ok and visible) or false
end

-- useFOV: screen-radius limit (silent aim). Otherwise nearest in world (ragebot).
local function pickTarget(useFOV, radius, wallCheck, teamCheck, body, maxRange)
	local cam = Workspace.CurrentCamera
	local myChar = LocalPlayer.Character
	if not cam or not myChar then return nil, nil end

	local myHead = myChar:FindFirstChild("Head")
	local origin = myHead and myHead.Position or cam.CFrame.Position
	local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)

	local bestPart, bestPlr, bestDist = nil, nil, useFOV and radius or math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if isEnemy(plr, teamCheck) then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local part = char and getAimPart(char, body)
			if hum and hum.Health > 0 and part and not char:FindFirstChildOfClass("ForceField") then
				local d
				if useFOV then
					local sp, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen and sp.Z > 0 then
						d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
					end
				else
					d = (part.Position - origin).Magnitude
				end
				if d and maxRange and (part.Position - origin).Magnitude > maxRange then d = nil end
				if d and d < bestDist and (not wallCheck or isVisible(origin, part, char)) then
					bestDist = d
					bestPart = part
					bestPlr = plr
				end
			end
		end
	end
	return bestPart, bestPlr
end

local function getEquippedGun(char)
	if not char then return nil end
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") and child:GetAttribute("ToolType") == "Gun" then
			return child
		end
	end
	return nil
end

-- ============ GUN REMOTES ============
local shootRemote = nil
local function getShootRemote()
	if shootRemote and shootRemote.Parent then return shootRemote end
	local folder = ReplicatedStorage:FindFirstChild("GunRemotes")
	shootRemote = folder and folder:FindFirstChild("ShootEvent") or nil
	return shootRemote
end

local funcReloadRemote = nil
local function getFuncReload()
	if funcReloadRemote and funcReloadRemote.Parent then return funcReloadRemote end
	local folder = ReplicatedStorage:FindFirstChild("GunRemotes")
	funcReloadRemote = folder and folder:FindFirstChild("FuncReload") or nil
	return funcReloadRemote
end

-- ============ SILENT AIM / RAGEBOT HOOK (StarCrow method) ============
if hookmetamethod and newcclosure and getnamecallmethod then
	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
		local method = getnamecallmethod()
		local callerIsExecutor = checkcaller and checkcaller()

		local target = currentAimPart
		if callerIsExecutor or insideInternalRaycast or not target or not target.Parent then
			return oldNamecall(self, ...)
		end

		if method == "Raycast" and self == Workspace then
			local origin, dir, params = ...
			if typeof(origin) == "Vector3" and typeof(dir) == "Vector3"
				and typeof(params) == "RaycastParams" and params.CollisionGroup == "ClientBullet" then
				local offset = target.Position - origin
				if offset.Magnitude > 0.01 then
					return oldNamecall(self, origin, offset.Unit * dir.Magnitude, params)
				end
			end
		elseif method == "FireServer" and self == getShootRemote() then
			local args = table.pack(...)
			local bullets = args[1]
			if type(bullets) == "table" then
				for i = 1, #bullets do
					if type(bullets[i]) == "table" then
						bullets[i][2] = target.Position
						bullets[i][3] = target
					end
				end
			end
			return oldNamecall(self, table.unpack(args, 1, args.n))
		end

		return oldNamecall(self, ...)
	end))
end

-- ============ FOV RING (gold, no glow) ============
local fovGui = Instance.new("ScreenGui")
fovGui.Name = "RaezFOV"
fovGui.IgnoreGuiInset = true
fovGui.ResetOnSpawn = false
fovGui.DisplayOrder = 9999
pcall(function() fovGui.Parent = CoreGui end)
if not fovGui.Parent then fovGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local fovRing = Instance.new("Frame")
fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
fovRing.Position = UDim2.fromScale(0.5, 0.5)
fovRing.BackgroundTransparency = 1
fovRing.BorderSizePixel = 0
fovRing.Visible = false
fovRing.Parent = fovGui
Instance.new("UICorner", fovRing).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", fovRing)
fovStroke.Color = ROSE
fovStroke.Thickness = 1

-- ============ CHINA HAT ============
local function removeHat(character)
	local old = character and character:FindFirstChild(HAT_NAME)
	if old then old:Destroy() end
end

local function createHat(character)
	removeHat(character)
	if not Settings.ChinaHat or not character then return end

	local head = character:WaitForChild("Head", 5)
	if not head then return end

	local cone = Instance.new("Part")
	cone.Name = HAT_NAME
	cone.Size = Vector3.new(1, 1, 1)
	cone.Material = Enum.Material.Neon
	cone.Color = Settings.HatColor
	cone.Transparency = 0.15
	cone.Anchored = false
	cone.CanCollide = false
	cone.CanQuery = false
	cone.CanTouch = false
	cone.Massless = true
	cone.CastShadow = false
	cone.CFrame = head.CFrame * CFrame.new(0, 0.9, 0)

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = HAT_MESH_ID
	mesh.Scale = HAT_SCALE
	mesh.Parent = cone

	local light = Instance.new("PointLight")
	light.Color = Settings.HatColor
	light.Brightness = 1.5
	light.Range = 10
	light.Shadows = false
	light.Parent = cone

	cone.Parent = character

	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = cone
	weld.C0 = CFrame.new(0, 0.9, 0)
	weld.Parent = cone
end

local function recolorHat()
	local char = LocalPlayer.Character
	local hat = char and char:FindFirstChild(HAT_NAME)
	if hat then
		hat.Color = Settings.HatColor
		local light = hat:FindFirstChildOfClass("PointLight")
		if light then light.Color = Settings.HatColor end
	end
end

-- ============ CHARACTER GLOW ============
local CHAR_GLOW = "RaezCharGlow"

local function refreshCharacterGlow()
	local char = LocalPlayer.Character
	if not char then return end
	local hl = char:FindFirstChild(CHAR_GLOW)
	local root = char:FindFirstChild("HumanoidRootPart")
	local light = root and root:FindFirstChild("RaezCharLight")
	if not Settings.CharacterGlow then
		if hl then hl:Destroy() end
		if light then light:Destroy() end
		return
	end
	local k = math.clamp(Settings.GlowIntensity / 100, 0, 1)
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = CHAR_GLOW
		hl.Parent = char
	end
	hl.FillColor = GOLD
	hl.OutlineColor = GOLD_LIGHT
	hl.FillTransparency = 1 - k
	hl.OutlineTransparency = 1 - k
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	if root then
		if not light then
			light = Instance.new("PointLight")
			light.Name = "RaezCharLight"
			light.Parent = root
		end
		light.Color = GOLD
		light.Brightness = 8 * k
		light.Range = 6 + 12 * k
		light.Shadows = false
	end
end

-- ============ GUN GLOW + GUN MODS ============
local GUN_GLOW = "RaezGunGlow"

local function stripGunGlow(container, keep)
	if not container then return end
	for _, tool in ipairs(container:GetChildren()) do
		if tool:IsA("Tool") and tool ~= keep then
			for _, part in ipairs(tool:GetChildren()) do
				if part:IsA("BasePart") then
					local hl = part:FindFirstChild(GUN_GLOW)
					if hl then hl:Destroy() end
				end
			end
			local handle = tool:FindFirstChild("Handle")
			local light = handle and handle:FindFirstChild(GUN_GLOW)
			if light then light:Destroy() end
		end
	end
end

local function refreshGunGlow()
	local char = LocalPlayer.Character
	local gun = Settings.GunGlow and getEquippedGun(char) or nil
	stripGunGlow(char, gun)
	stripGunGlow(LocalPlayer:FindFirstChildOfClass("Backpack"), gun)
	if not gun then return end

	local count = 0
	for _, part in ipairs(gun:GetChildren()) do
		if part:IsA("BasePart") then
			count = count + 1
			if count > 30 then break end
			local hl = part:FindFirstChild(GUN_GLOW)
			if not hl then
				hl = Instance.new("Highlight")
				hl.Name = GUN_GLOW
				hl.Parent = part
			end
			hl.FillColor = WHITE_GOLD
			hl.OutlineColor = ROSE_LIGHT
			hl.FillTransparency = 0
			hl.OutlineTransparency = 0
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		end
	end

	local handle = gun:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		local light = handle:FindFirstChild(GUN_GLOW)
		if not light then
			light = Instance.new("PointLight")
			light.Name = GUN_GLOW
			light.Range = 8
			light.Parent = handle
		end
		light.Color = WHITE_GOLD
		light.Brightness = 5
		light.Range = 12
	end
end

-- Gun mod attributes (same names as the hubs). Originals are saved on first sight and restored when a mod is off.
local originalGunAttrs = setmetatable({}, { __mode = "k" })

local function applyGunMods(tool)
	if not (tool:IsA("Tool") and tool:GetAttribute("ToolType") == "Gun") then return end
	local orig = originalGunAttrs[tool]
	if not orig then
		orig = {
			FireRate = tool:GetAttribute("FireRate"),
			AutoFire = tool:GetAttribute("AutoFire"),
			SpreadRadius = tool:GetAttribute("SpreadRadius"),
		}
		originalGunAttrs[tool] = orig
	end
	if orig.FireRate ~= nil then
		tool:SetAttribute("FireRate", Settings.GunFastFire and 0 or orig.FireRate)
	end
	if orig.AutoFire ~= nil then
		tool:SetAttribute("AutoFire", Settings.GunAutoFire and true or orig.AutoFire)
	end
	if orig.SpreadRadius ~= nil then
		tool:SetAttribute("SpreadRadius", Settings.GunNoSpread and 0 or orig.SpreadRadius)
	end
end

local function applyAllGunMods()
	local char = LocalPlayer.Character
	if char then
		for _, child in ipairs(char:GetChildren()) do applyGunMods(child) end
	end
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do applyGunMods(child) end
	end
end

local lastReloadAttempt = 0
local function tryAutoReload()
	if not Settings.GunAutoReload then return end
	local gun = getEquippedGun(LocalPlayer.Character)
	if not gun then return end
	local cur = gun:GetAttribute("CurrentAmmo")
	local stored = gun:GetAttribute("StoredAmmo") or 0
	local session = gun:GetAttribute("Local_ReloadSession") or 0
	if cur == nil or cur > 0 or stored <= 0 or session > 0 then return end
	if tick() - lastReloadAttempt < 1 then return end
	lastReloadAttempt = tick()
	local remote = getFuncReload()
	if remote then
		task.spawn(function()
			pcall(function() remote:InvokeServer() end)
		end)
	end
end

-- ============ ESP: chams + name tag (Instances) ============
local ESP_HL = "RaezESP"
local ESP_TAG = "RaezESPTag"

local function clearESPInstances(char)
	if not char then return end
	local hl = char:FindFirstChild(ESP_HL)
	if hl then hl:Destroy() end
	local head = char:FindFirstChild("Head")
	local tag = head and head:FindFirstChild(ESP_TAG)
	if tag then tag:Destroy() end
end

local function ensureESPInstances(plr, char)
	local color = Settings.ESPColor
	local isTarget = (plr == currentAimPlayer)

	if Settings.ESPChams then
		local hl = char:FindFirstChild(ESP_HL)
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = ESP_HL
			hl.Parent = char
		end
		hl.FillColor = color
		hl.OutlineColor = color
		hl.FillTransparency = 0
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	else
		local hl = char:FindFirstChild(ESP_HL)
		if hl then hl:Destroy() end
	end

	local head = char:FindFirstChild("Head")
	if not head then return end
	local tag = head:FindFirstChild(ESP_TAG)
	if not Settings.ESPNames then
		if tag then tag:Destroy() end
		return
	end
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = ESP_TAG
		tag.Adornee = head
		tag.Size = UDim2.fromOffset(200, 36)
		tag.StudsOffset = Vector3.new(0, 2.2, 0)
		tag.AlwaysOnTop = true
		tag.Parent = head

		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.TextStrokeTransparency = 0.5
		label.TextColor3 = GOLD_LIGHT
		label.Parent = tag

		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, GOLD_LIGHT),
			ColorSequenceKeypoint.new(1, GOLD_DEEP),
		})
		grad.Rotation = 90
		grad.Parent = label
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local dist = myRoot and math.floor((myRoot.Position - head.Position).Magnitude) or 0
	local weapon = "none"
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") then weapon = c.Name break end
	end
	local hp = hum and math.floor(hum.Health) or 0
	tag.Label.Text = plr.Name .. "\n" .. hp .. " HP | " .. dist .. "st | " .. weapon
end

local function refreshESPInstances()
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char and plr ~= LocalPlayer then
			if Settings.ESP and isEnemy(plr, Settings.ESPTeamCheck) then
				ensureESPInstances(plr, char)
			else
				clearESPInstances(char)
			end
		end
	end
end

-- ============ ESP: box, skeleton, tracers (Drawing, gold) ============
local R15_BONES = {
	{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}
local R6_BONES = {
	{"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
	{"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

local espDraw = {}

local function newLine()
	local l = Drawing.new("Line")
	l.Visible = false
	l.Thickness = 1.5
	l.Transparency = 1
	l.Color = GOLD
	return l
end

local function getDraw(plr)
	local d = espDraw[plr]
	if not d then
		d = { box = {}, tracer = newLine(), bones = {} }
		for i = 1, 4 do d.box[i] = newLine() end
		espDraw[plr] = d
	end
	return d
end

local function hideDraw(d)
	for _, l in ipairs(d.box) do l.Visible = false end
	d.tracer.Visible = false
	for _, l in ipairs(d.bones) do l.Visible = false end
end

local function setLine(l, a, b, color)
	l.From = a
	l.To = b
	l.Color = color
	l.Visible = true
end

local function destroyDraw(plr)
	local d = espDraw[plr]
	if not d then return end
	for _, l in ipairs(d.box) do l:Remove() end
	d.tracer:Remove()
	for _, l in ipairs(d.bones) do l:Remove() end
	espDraw[plr] = nil
end

Players.PlayerRemoving:Connect(destroyDraw)

local function updateESPDrawings()
	if not hasDrawing then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vs = cam.ViewportSize
	local color = Settings.ESPColor

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local active = Settings.ESP and root and hum and hum.Health > 0 and isEnemy(plr, Settings.ESPTeamCheck)

			if not active then
				local d = espDraw[plr]
				if d then hideDraw(d) end
			else
				local d = getDraw(plr)

				-- Box
				if Settings.ESPBox then
					local cf, size = char:GetBoundingBox()
					local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
					local any = false
					for _, sx in ipairs({ -1, 1 }) do
						for _, sy in ipairs({ -1, 1 }) do
							for _, sz in ipairs({ -1, 1 }) do
								local corner = cf * Vector3.new(sx * size.X / 2, sy * size.Y / 2, sz * size.Z / 2)
								local sp, on = cam:WorldToViewportPoint(corner)
								if on and sp.Z > 0 then
									any = true
									minX = math.min(minX, sp.X)
									minY = math.min(minY, sp.Y)
									maxX = math.max(maxX, sp.X)
									maxY = math.max(maxY, sp.Y)
								end
							end
						end
					end
					if any then
						local tl = Vector2.new(minX, minY)
						local tr = Vector2.new(maxX, minY)
						local bl = Vector2.new(minX, maxY)
						local br = Vector2.new(maxX, maxY)
						setLine(d.box[1], tl, tr, color)
						setLine(d.box[2], tr, br, color)
						setLine(d.box[3], br, bl, color)
						setLine(d.box[4], bl, tl, color)
					else
						for _, l in ipairs(d.box) do l.Visible = false end
					end
				else
					for _, l in ipairs(d.box) do l.Visible = false end
				end

				-- Tracer (bottom centre to root)
				local rp, ron = cam:WorldToViewportPoint(root.Position)
				if Settings.ESPTracers and ron and rp.Z > 0 then
					setLine(d.tracer, Vector2.new(vs.X / 2, vs.Y), Vector2.new(rp.X, rp.Y), color)
				else
					d.tracer.Visible = false
				end

				-- Skeleton
				local bones = Settings.ESPSkeleton and (char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES) or nil
				if bones then
					while #d.bones < #bones do
						table.insert(d.bones, newLine())
					end
					for i, pair in ipairs(bones) do
						local a = char:FindFirstChild(pair[1])
						local b = char:FindFirstChild(pair[2])
						local line = d.bones[i]
						if a and b then
							local pa, oa = cam:WorldToViewportPoint(a.Position)
							local pb, ob = cam:WorldToViewportPoint(b.Position)
							if oa and ob and pa.Z > 0 and pb.Z > 0 then
								setLine(line, Vector2.new(pa.X, pa.Y), Vector2.new(pb.X, pb.Y), color)
							else
								line.Visible = false
							end
						else
							line.Visible = false
						end
					end
					for i = #bones + 1, #d.bones do
						d.bones[i].Visible = false
					end
				else
					for _, l in ipairs(d.bones) do l.Visible = false end
				end
			end
		end
	end
end

-- ============ NOCLIP ============
local noclipChanged = setmetatable({}, { __mode = "k" })
RunService.Stepped:Connect(function()
	local char = LocalPlayer.Character
	if Settings.Noclip and char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				part.CanCollide = false
				noclipChanged[part] = true
			end
		end
	elseif next(noclipChanged) ~= nil then
		for part in pairs(noclipChanged) do
			if part.Parent then part.CanCollide = true end
		end
		table.clear(noclipChanged)
	end
end)

-- ============ HITBOX EXPANDER (Precision Hub logic) ============
local hitboxModified = setmetatable({}, { __mode = "k" })

local function resetHitbox(hrp)
	if not hrp or not hrp.Parent then return end
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.Material = Enum.Material.Plastic
	hrp.Shape = Enum.PartType.Block
end

local function applyHitbox(plr)
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local seated = hum ~= nil and (hum.Sit or hum.SeatPart ~= nil)
	local sameTeam = Settings.HitboxTeamCheck and LocalPlayer.Team ~= nil and plr.Team == LocalPlayer.Team
	if seated or sameTeam then
		if hitboxModified[hrp] then
			resetHitbox(hrp)
			hitboxModified[hrp] = nil
		end
		return
	end
	local size = Settings.HitboxSize
	hrp.Size = Vector3.new(size, size, size)
	hrp.Transparency = Settings.HitboxTransparency
	hrp.CanCollide = false
	hrp.Material = Enum.Material.ForceField
	hrp.Shape = (Settings.HitboxShape == "Ball") and Enum.PartType.Ball or Enum.PartType.Block
	hitboxModified[hrp] = true
end

-- ============ CAMERA FOV ============
local defaultCameraFOV = nil
RunService.RenderStepped:Connect(function()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if not defaultCameraFOV then defaultCameraFOV = cam.FieldOfView end
	if Settings.CameraFOVEnabled then
		cam.FieldOfView = Settings.CameraFOV
	else
		cam.FieldOfView = defaultCameraFOV
	end
end)

-- ============ INVISIBLE (Precision Hub, method by A2Flacko) ============
local invisRealCF = nil
local invisTrack = nil
local invisRenderKey = "RaezInvisibleRender"
local invisOrigTransparency = {}
local invisOrigCanCollide = {}

local function loadInvisibleAnimation(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local animation = Instance.new("Animation")
	animation.AnimationId = isR15 and "rbxassetid://18665825805" or "rbxassetid://215384594"
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action4
	track:Play(0, 0.001, 0)
	animation:Destroy()
	task.delay(0, function()
		track.TimePosition = isR15 and 1.95 or 0.4
	end)
	return track
end

local function stopInvisible()
	pcall(function() RunService:UnbindFromRenderStep(invisRenderKey) end)
	if invisTrack then
		invisTrack:Stop()
		invisTrack:Destroy()
		invisTrack = nil
	end
	local character = LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if rootPart and invisRealCF then
		rootPart.CFrame = invisRealCF
		local v = rootPart.AssemblyLinearVelocity
		rootPart.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
	end
	invisRealCF = nil
	if character then
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") and part ~= rootPart then
				if invisOrigTransparency[part] ~= nil then
					part.Transparency = invisOrigTransparency[part]
				end
				if invisOrigCanCollide[part] ~= nil then
					part.CanCollide = invisOrigCanCollide[part]
				end
			end
		end
		if rootPart then rootPart.Transparency = 1 end
	end
	table.clear(invisOrigTransparency)
	table.clear(invisOrigCanCollide)
end

local function startInvisible()
	local character = LocalPlayer.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then return end

	invisTrack = loadInvisibleAnimation(character)
	invisRealCF = nil
	table.clear(invisOrigTransparency)
	table.clear(invisOrigCanCollide)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and part ~= rootPart then
			invisOrigTransparency[part] = part.Transparency
			invisOrigCanCollide[part] = part.CanCollide
			part.Transparency = 0.5
			part.CanCollide = false
		end
	end
	rootPart.Transparency = 1

	pcall(function() RunService:UnbindFromRenderStep(invisRenderKey) end)
	RunService:BindToRenderStep(invisRenderKey, Enum.RenderPriority.Camera.Value - 1, function()
		if Settings.Invisible and invisRealCF and rootPart.Parent then
			rootPart.CFrame = invisRealCF
			if invisTrack then invisTrack:AdjustWeight(0.001) end
		end
	end)
end

RunService.Heartbeat:Connect(function()
	if not Settings.Invisible then return end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then return end

	-- Moving: give control back to the game (no pinning, no drop) so movement works.
	if humanoid.MoveDirection.Magnitude > 0.05 then
		if invisRealCF then
			rootPart.CFrame = invisRealCF
			invisRealCF = nil
		end
		return
	end

	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local dropOffset = humanoid.HipHeight + (rootPart.Size.Y / 2) - 1
	invisRealCF = rootPart.CFrame
	rootPart.CFrame = (rootPart.CFrame - Vector3.new(0, dropOffset, 0)) * CFrame.Angles(math.rad(isR15 and 180 or 90), 0, 0)
	local v = rootPart.AssemblyLinearVelocity
	rootPart.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
	if invisTrack then invisTrack:AdjustWeight(100) end
end)

LocalPlayer.CharacterAdded:Connect(function()
	if Settings.Invisible then
		task.wait(0.5)
		startInvisible()
	end
end)

-- ============ INFINITE JUMP ============
UserInputService.JumpRequest:Connect(function()
	if not Settings.InfiniteJump then return end
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- ============ INFINITE STAMINA (disables the AntiJump script, as in Precision Hub) ============
RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	local antiJump = char and char:FindFirstChild("AntiJump")
	if antiJump then antiJump.Disabled = Settings.InfiniteStamina end
end)

-- ============ MAIN HEARTBEAT: target selection, hitboxes, FOV ring ============
RunService.Heartbeat:Connect(function()
	local ok, part, plr = pcall(function()
		if Settings.KillAura then
			return pickTarget(false, 0, true, Settings.RagebotTeamCheck, false, Settings.KillAuraRange)
		elseif Settings.Ragebot then
			return pickTarget(false, 0, not Settings.RagebotWallbang, Settings.RagebotTeamCheck, false)
		elseif Settings.SilentAim then
			return pickTarget(Settings.UseFOV, Settings.SilentAimFOV, Settings.WallCheck, Settings.TeamCheck, Settings.AimBody)
		end
		return nil, nil
	end)
	if ok then
		currentAimPart = part
		currentAimPlayer = plr
	else
		currentAimPart = nil
		currentAimPlayer = nil
	end

	local showRing = Settings.SilentAim and Settings.ShowFOV and Settings.UseFOV
	fovRing.Visible = showRing
	if showRing then
		local r = Settings.SilentAimFOV
		fovRing.Size = UDim2.fromOffset(r * 2, r * 2)
	end

	if not Settings.HitboxExpander then
		for hrp in pairs(hitboxModified) do resetHitbox(hrp) end
		table.clear(hitboxModified)
	else
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character then pcall(applyHitbox, p) end
		end
	end
end)

-- ============ AUTO FIRE (Ragebot / Kill Aura) ============
-- Clicks at most once per gun fire rate, only with a live target, and never while Invisible.
local lastAutoShot = 0
task.spawn(function()
	while true do
		local gun = getEquippedGun(LocalPlayer.Character)
		local wantFire = (Settings.Ragebot or Settings.KillAura) and Settings.RagebotFire
		if wantFire and currentAimPart and gun and mouse1click and not Settings.Invisible then
			local rate = Settings.GunFastFire and 0.05 or math.max(0.05, gun:GetAttribute("FireRate") or 0.1)
			if tick() - lastAutoShot >= rate then
				lastAutoShot = tick()
				pcall(mouse1click)
			end
		end
		task.wait(0.02)
	end
end)

-- ============ MAINTENANCE LOOP ============
task.spawn(function()
	while true do
		pcall(refreshESPInstances)
		pcall(refreshCharacterGlow)
		pcall(refreshGunGlow)
		pcall(applyAllGunMods)
		pcall(tryAutoReload)
		task.wait(0.25)
	end
end)

-- ============ SPEED + MOVEMENT WATCHDOG ============
-- Nothing in this script sets PlatformStand, so a lingering true is a stuck lock: clear it.
local speedApplied = false
RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if hum.PlatformStand then hum.PlatformStand = false end
	if Settings.Speed then
		hum.WalkSpeed = Settings.SpeedValue
		speedApplied = true
	elseif speedApplied then
		hum.WalkSpeed = 16
		speedApplied = false
	end
end)

-- ============ HIT LOG + DAMAGE NUMBERS ============
-- Logs any health drop on enemies. It cannot tell who dealt the damage or which body part was hit.
local hitGui = Instance.new("ScreenGui")
hitGui.Name = "RaezHitLog"
hitGui.IgnoreGuiInset = true
hitGui.ResetOnSpawn = false
hitGui.DisplayOrder = 9998
pcall(function() hitGui.Parent = CoreGui end)
if not hitGui.Parent then hitGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local hitList = Instance.new("Frame")
hitList.Name = "List"
hitList.Position = UDim2.fromOffset(12, 12)
hitList.Size = UDim2.fromOffset(340, 200)
hitList.BackgroundTransparency = 1
hitList.Parent = hitGui
local hitLayout = Instance.new("UIListLayout")
hitLayout.Padding = UDim.new(0, 2)
hitLayout.SortOrder = Enum.SortOrder.LayoutOrder
hitLayout.Parent = hitList

local hitOrder = 0
local function logHit(text)
	if not Settings.HitLog then return end
	hitOrder = hitOrder + 1
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, 0, 0, 16)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = ROSE_LIGHT
	lbl.TextStrokeTransparency = 0.5
	lbl.Text = text
	lbl.LayoutOrder = hitOrder
	lbl.Parent = hitList
	task.delay(4, function()
		if lbl.Parent then lbl:Destroy() end
	end)
	local labels = {}
	for _, c in ipairs(hitList:GetChildren()) do
		if c:IsA("TextLabel") then table.insert(labels, c) end
	end
	while #labels > 6 do
		local old = table.remove(labels, 1)
		old:Destroy()
	end
end

local function floatDamage(char, amount)
	if not Settings.DamageNumbers then return end
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	local bb = Instance.new("BillboardGui")
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(80, 30)
	bb.StudsOffset = Vector3.new(0, 2, 0)
	bb.AlwaysOnTop = true
	bb.Parent = head
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextSize = 16
	t.TextColor3 = ROSE
	t.TextStrokeTransparency = 0.4
	t.Text = "-" .. tostring(amount)
	t.Parent = bb
	task.spawn(function()
		for i = 1, 20 do
			bb.StudsOffset = Vector3.new(0, 2 + i * 0.08, 0)
			t.TextTransparency = i / 20
			task.wait(0.03)
		end
		bb:Destroy()
	end)
end

local lastHealth = setmetatable({}, { __mode = "k" })
local watchedHum = setmetatable({}, { __mode = "k" })

local function watchHumanoid(plr, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum or watchedHum[hum] then return end
	watchedHum[hum] = true
	lastHealth[hum] = hum.Health
	hum.HealthChanged:Connect(function(new)
		local old = lastHealth[hum] or new
		lastHealth[hum] = new
		if new < old and plr ~= LocalPlayer then
			local dmg = math.floor(old - new + 0.5)
			logHit("Hit " .. plr.Name .. " for " .. dmg)
			floatDamage(char, dmg)
		end
	end)
end

local function watchPlayer(plr)
	if plr.Character then task.spawn(watchHumanoid, plr, plr.Character) end
	plr.CharacterAdded:Connect(function(c) task.spawn(watchHumanoid, plr, c) end)
end
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
Players.PlayerAdded:Connect(watchPlayer)

-- ============ AIM LINE + TARGET DOT (Drawing) ============
local aimLine = nil
local targetDot = nil

local function updateAimDrawings()
	if not hasDrawing then return end
	if not aimLine then
		aimLine = Drawing.new("Line")
		aimLine.Thickness = 1
		aimLine.Transparency = 1
		aimLine.Color = ROSE
		aimLine.Visible = false
	end
	if not targetDot then
		targetDot = Drawing.new("Circle")
		targetDot.Thickness = 1.5
		targetDot.NumSides = 24
		targetDot.Radius = 5
		targetDot.Filled = false
		targetDot.Color = ROSE
		targetDot.Visible = false
	end
	local cam = Workspace.CurrentCamera
	local part = currentAimPart
	local live = cam and part and part.Parent and (Settings.SilentAim or Settings.Ragebot or Settings.KillAura)
	local sp, on = nil, false
	if live then sp, on = cam:WorldToViewportPoint(part.Position) end
	if not (live and on and sp.Z > 0) then
		aimLine.Visible = false
		targetDot.Visible = false
		return
	end
	local vs = cam.ViewportSize
	if Settings.AimLine then
		aimLine.From = Vector2.new(vs.X / 2, vs.Y / 2)
		aimLine.To = Vector2.new(sp.X, sp.Y)
		aimLine.Visible = true
	else
		aimLine.Visible = false
	end
	targetDot.Position = Vector2.new(sp.X, sp.Y)
	targetDot.Visible = Settings.TargetDot
end

-- ============ KILL NOTIFY + FLASH + SOUND (ported from raw.txt kill feed) ============
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local KillState = { Window = nil }
local killSoundId = ""

local function notifyUI(text)
	local w = KillState.Window
	if w then
		pcall(function() w:Notify({ Text = text, Icon = "check" }) end)
	end
end

local killGui = Instance.new("ScreenGui")
killGui.Name = "RaezKillFlash"
killGui.IgnoreGuiInset = true
killGui.ResetOnSpawn = false
killGui.DisplayOrder = 9999
pcall(function() killGui.Parent = CoreGui end)
if not killGui.Parent then killGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local killFrame = Instance.new("Frame")
killFrame.Size = UDim2.fromScale(1, 1)
killFrame.BackgroundColor3 = WHITE_GOLD
killFrame.BackgroundTransparency = 1
killFrame.BorderSizePixel = 0
killFrame.Parent = killGui

local killFlashing = false
local function playKillFlash()
	if not Settings.KillFlash or killFlashing then return end
	killFlashing = true
	killFrame.BackgroundTransparency = 1
	local tIn = TweenService:Create(killFrame, TweenInfo.new(0.08), { BackgroundTransparency = 0.7 })
	tIn:Play()
	tIn.Completed:Wait()
	local tOut = TweenService:Create(killFrame, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
	tOut:Play()
	tOut.Completed:Wait()
	killFlashing = false
end

local function playKillSound()
	if not Settings.KillSoundOn or killSoundId == "" then return end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. killSoundId
	s.Volume = 1
	s.Parent = Workspace.CurrentCamera
	s:Play()
	Debris:AddItem(s, 5)
end

-- Kill feed entry name format: "<killer display> (@<user>) killed <victim> with <weapon>"
local function parseKillFeedEntry(name)
	return name:match("^(.-)%s*%(@(.-)%)%s*killed%s+(.-)%s+with%s+(.+)$")
end

local function onKillFeedEntry(entry)
	if not entry:IsA("IntValue") then return end
	local killerDisplay, killerUser, victimDisplay, weapon = parseKillFeedEntry(entry.Name)
	if not killerDisplay then return end

	if Settings.KillLogs then
		notifyUI(killerDisplay .. " killed " .. victimDisplay .. " with " .. weapon)
	end

	if killerUser == LocalPlayer.Name then
		if Settings.KillNotify then
			notifyUI("You killed " .. victimDisplay .. " with " .. weapon)
		end
		task.spawn(playKillFlash)
		playKillSound()
	end
end

task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("Killfeed", 10)
	if folder then
		folder.ChildAdded:Connect(function(entry)
			pcall(onKillFeedEntry, entry)
		end)
	end
end)

-- Drawing ESP updates every frame (lightweight line updates)
RunService.RenderStepped:Connect(function()
	pcall(updateESPDrawings)
	pcall(updateAimDrawings)
end)

LocalPlayer.CharacterAdded:Connect(function(char)
	if Settings.ChinaHat then
		task.spawn(createHat, char)
	end
end)
if LocalPlayer.Character and Settings.ChinaHat then
	task.spawn(createHat, LocalPlayer.Character)
end

-- ============ UI (Blossom) ============
local Window = Blossom.new({
	Title = "Raez.Club",
	MenuKey = Enum.KeyCode.RightControl,
	Size = Vector2.new(660, 480),
	Theme = "Blossom",
})
KillState.Window = Window
genv.RaezClubJob = game.JobId

-- Theme (your palette)
local Theme = {
	Window   = Color3.fromRGB(22, 24, 29),
	Sidebar  = Color3.fromRGB(28, 30, 36),
	Card     = Color3.fromRGB(32, 35, 42),
	Input    = Color3.fromRGB(38, 41, 50),
	Selected = Color3.fromRGB(52, 56, 70),
	Off      = Color3.fromRGB(68, 64, 58),
	Accent   = Color3.fromRGB(224, 184, 96),
	Text     = Color3.fromRGB(234, 229, 218),
	Dim      = Color3.fromRGB(140, 136, 126),
}
Window:SetThemeColor("Background", Theme.Window)
Window:SetThemeColor("Tab", Theme.Sidebar)
Window:SetThemeColor("Element", Theme.Card)
Window:SetThemeColor("Inline", Theme.Input)
Window:SetThemeColor("HoveredElement", Theme.Selected)
Window:SetThemeColor("Accent", Theme.Accent)
Window:SetThemeColor("Gradient", Theme.Accent)
Window:SetThemeColor("Text", Theme.Text)
Window:SetThemeColor("InactiveText", Theme.Dim)
-- Rose gold surroundings (outlines around panels)
Window:SetThemeColor("Outline", ROSE)

-- Floating toggle button: Blossom's "R" button, renamed to Raez and rose gold
local rToggle = Window.Screen and Window.Screen:FindFirstChild("RToggle")
if rToggle then
	rToggle.Text = "Raez"
	rToggle.Size = UDim2.fromOffset(72, 40)
	rToggle.BackgroundColor3 = Theme.Accent
	rToggle.TextColor3 = Theme.Window
end

-- Combat
Window:Category("Combat")
local Rage = Window:Tab({ Name = "Rage", Icon = "target" })
local SilentSec = Rage:Section({ Name = "Silent Aim", Icon = "target", Side = 1 })
SilentSec:Toggle({ Name = "Silent Aim", Default = false, Callback = function(v) Settings.SilentAim = v end })
SilentSec:Toggle({ Name = "Use FOV", Default = true, Callback = function(v) Settings.UseFOV = v end })
SilentSec:Toggle({ Name = "Show FOV Ring", Default = true, Callback = function(v) Settings.ShowFOV = v end })
SilentSec:Slider({ Name = "FOV Radius", Min = 20, Max = 400, Default = 120, Suffix = "px", Callback = function(v) Settings.SilentAimFOV = v end })
SilentSec:Toggle({ Name = "Wall Check", Default = true, Callback = function(v) Settings.WallCheck = v end })
SilentSec:Toggle({ Name = "Team Check", Default = true, Callback = function(v) Settings.TeamCheck = v end })
SilentSec:Toggle({ Name = "Aim Body", Default = false, Callback = function(v) Settings.AimBody = v end })

local RageSec = Rage:Section({ Name = "Ragebot", Icon = "robot", Side = 2 })
RageSec:Toggle({ Name = "Ragebot", Default = false, Callback = function(v) Settings.Ragebot = v end })
RageSec:Toggle({ Name = "Auto Fire", Default = true, Callback = function(v) Settings.RagebotFire = v end })
RageSec:Toggle({ Name = "Wallbang (ignore walls)", Default = true, Callback = function(v) Settings.RagebotWallbang = v end })
RageSec:Toggle({ Name = "Team Check", Default = true, Callback = function(v) Settings.RagebotTeamCheck = v end })

local KillAuraSec = Rage:Section({ Name = "Kill Aura", Icon = "target", Side = 1 })
KillAuraSec:Toggle({ Name = "Kill Aura", Default = false, Callback = function(v) Settings.KillAura = v end })
KillAuraSec:Slider({ Name = "Range", Min = 5, Max = 100, Default = 25, Suffix = "st", Callback = function(v) Settings.KillAuraRange = v end })

local HitSec = Rage:Section({ Name = "Hitbox Expander", Icon = "target", Side = 2 })
HitSec:Toggle({ Name = "Hitbox Expander", Default = false, Callback = function(v) Settings.HitboxExpander = v end })
HitSec:Toggle({ Name = "Hitbox Team Check", Default = true, Callback = function(v) Settings.HitboxTeamCheck = v end })
HitSec:Slider({ Name = "Hitbox Size", Min = 1, Max = 20, Default = 1, Callback = function(v) Settings.HitboxSize = v end })
HitSec:Slider({ Name = "Hitbox Transparency", Min = 0, Max = 1, Default = 0.5, Decimals = 2, Callback = function(v) Settings.HitboxTransparency = v end })
HitSec:Toggle({ Name = "Ball Shape", Default = false, Callback = function(v) Settings.HitboxShape = v and "Ball" or "Box" end })

-- Visuals
Window:Category("Visuals")
local ESPTab = Window:Tab({ Name = "ESP", Icon = "eye" })
local ESPSec = ESPTab:Section({ Name = "Player ESP", Icon = "eye", Side = 1 })
ESPSec:Toggle({ Name = "ESP", Default = false, Callback = function(v) Settings.ESP = v end })
ESPSec:Colorpicker({ Name = "ESP Color", Default = GOLD, Callback = function(c) Settings.ESPColor = c end })
ESPSec:Toggle({ Name = "Glow (chams)", Default = true, Callback = function(v) Settings.ESPChams = v end })
ESPSec:Toggle({ Name = "Name / HP / Dist / Weapon", Default = true, Callback = function(v) Settings.ESPNames = v end })
ESPSec:Toggle({ Name = "Box", Default = true, Callback = function(v) Settings.ESPBox = v end })
ESPSec:Toggle({ Name = "Skeleton", Default = true, Callback = function(v) Settings.ESPSkeleton = v end })
ESPSec:Toggle({ Name = "Tracers", Default = true, Callback = function(v) Settings.ESPTracers = v end })
ESPSec:Toggle({ Name = "ESP Team Check", Default = true, Callback = function(v) Settings.ESPTeamCheck = v end })

local AimSec = ESPTab:Section({ Name = "Aim Visuals", Icon = "eye", Side = 2 })
AimSec:Toggle({ Name = "Aim Line", Default = true, Callback = function(v) Settings.AimLine = v end })
AimSec:Toggle({ Name = "Target Dot", Default = true, Callback = function(v) Settings.TargetDot = v end })
AimSec:Toggle({ Name = "Hit Log", Default = false, Callback = function(v) Settings.HitLog = v end })
AimSec:Toggle({ Name = "Damage Numbers", Default = false, Callback = function(v) Settings.DamageNumbers = v end })

local CamSec = ESPTab:Section({ Name = "Camera", Icon = "eye", Side = 1 })
CamSec:Toggle({ Name = "Camera FOV", Default = false, Callback = function(v) Settings.CameraFOVEnabled = v end })
CamSec:Slider({ Name = "Camera FOV Value", Min = 30, Max = 120, Default = 70, Callback = function(v) Settings.CameraFOV = v end })

local KillTab = Window:Tab({ Name = "Kill Feed", Icon = "check" })
local KillSec = KillTab:Section({ Name = "Kill Notifications", Icon = "check", Side = 1 })
KillSec:Toggle({ Name = "Notify on my kills", Default = true, Callback = function(v) Settings.KillNotify = v end })
KillSec:Toggle({ Name = "Log every kill", Default = false, Callback = function(v) Settings.KillLogs = v end })
KillSec:Toggle({ Name = "Kill flash", Default = true, Callback = function(v) Settings.KillFlash = v end })
KillSec:Button({ Name = "Test kill notification", Callback = function() notifyUI("Test: You killed Player with Gun") task.spawn(playKillFlash) end })

local KillSoundSec = KillTab:Section({ Name = "Kill Sound", Icon = "check", Side = 2 })
KillSoundSec:Toggle({ Name = "Kill sound", Default = false, Callback = function(v) Settings.KillSoundOn = v end })
KillSoundSec:Textbox({
	Name = "Sound asset ID",
	Placeholder = "numbers only",
	Default = "",
	Callback = function(t) killSoundId = (tostring(t):gsub("%D", "")) end,
})

-- Style
Window:Category("Style")
local StyleTab = Window:Tab({ Name = "Style", Icon = "layout" })
local HatSec = StyleTab:Section({ Name = "China Hat", Icon = "layout", Side = 1 })
HatSec:Toggle({
	Name = "China Hat",
	Default = false,
	Callback = function(v)
		Settings.ChinaHat = v
		if v then
			task.spawn(createHat, LocalPlayer.Character)
		else
			removeHat(LocalPlayer.Character)
		end
	end,
})
HatSec:Colorpicker({
	Name = "Hat Color",
	Default = GOLD,
	Callback = function(c)
		Settings.HatColor = c
		recolorHat()
	end,
})

local GlowSec = StyleTab:Section({ Name = "Character Glow", Icon = "layout", Side = 2 })
GlowSec:Toggle({ Name = "Character Glow", Default = false, Callback = function(v) Settings.CharacterGlow = v end })
GlowSec:Slider({ Name = "Glow Intensity", Min = 0, Max = 100, Default = 100, Suffix = "%", Callback = function(v) Settings.GlowIntensity = v end })

-- Gun
local GunTab = Window:Tab({ Name = "Gun", Icon = "reset" })
local GunGlowSec = GunTab:Section({ Name = "Gun Glow", Icon = "reset", Side = 1 })
GunGlowSec:Toggle({ Name = "Gun Glow", Default = false, Callback = function(v) Settings.GunGlow = v end })

local GunModSec = GunTab:Section({ Name = "Gun Mods", Icon = "reset", Side = 2 })
GunModSec:Toggle({ Name = "Fast Fire", Default = false, Callback = function(v) Settings.GunFastFire = v end })
GunModSec:Toggle({ Name = "Auto Fire", Default = false, Callback = function(v) Settings.GunAutoFire = v end })
GunModSec:Toggle({ Name = "No Spread", Default = false, Callback = function(v) Settings.GunNoSpread = v end })
GunModSec:Toggle({ Name = "Auto Reload", Default = false, Callback = function(v) Settings.GunAutoReload = v end })

-- Misc
Window:Category("Misc")
local MoveTab = Window:Tab({ Name = "Movement", Icon = "robot" })
local MoveSec = MoveTab:Section({ Name = "Movement", Icon = "robot", Side = 1 })
MoveSec:Toggle({ Name = "Infinite Jump", Default = false, Callback = function(v) Settings.InfiniteJump = v end })
MoveSec:Toggle({ Name = "Noclip", Default = false, Callback = function(v) Settings.Noclip = v end })
MoveSec:Toggle({ Name = "Infinite Stamina", Default = false, Callback = function(v) Settings.InfiniteStamina = v end })
MoveSec:Toggle({ Name = "Speed", Default = false, Callback = function(v) Settings.Speed = v end })
MoveSec:Slider({ Name = "Speed Value", Min = 16, Max = 100, Default = 30, Callback = function(v) Settings.SpeedValue = v end })

local InvSec = MoveTab:Section({ Name = "Invisible", Icon = "robot", Side = 2 })
InvSec:Toggle({
	Name = "Invisible",
	Default = false,
	Callback = function(v)
		Settings.Invisible = v
		if v then
			startInvisible()
		else
			stopInvisible()
		end
	end,
})

notifyUI("Raez.Club loaded. Press the Raez button to open.")
end

local okBuild, buildErr = xpcall(buildRaezClub, debug.traceback)
if not okBuild then
	warn("[Raez.Club] failed: " .. tostring(buildErr))
end
