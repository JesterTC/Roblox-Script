----------------------------------------------------------------------
-- OWNER SETTINGS  (edit these) --
----------------------------------------------------------------------
local OWNER_USER_IDS = {
	11407166455,12182894043 -- <- REPLACE with your UserId (add more IDs separated by commas)
}
local ALLOW_GAME_CREATOR = true       -- the place's creator is also treated as owner
local STUDIO_TESTER_IS_OWNER = true   -- in Roblox Studio test sessions you are always the owner

----------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")
local Workspace = game:GetService("Workspace")
local CAS = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	warn("[OwnerAdmin] This must be a LocalScript inside StarterPlayer > StarterPlayerScripts (it is running on the server, so it stopped).")
	return
end

local function isOwner()
	if table.find(OWNER_USER_IDS, LocalPlayer.UserId) then
		return true
	end
	if STUDIO_TESTER_IS_OWNER and RunService:IsStudio() then
		return true
	end
	if ALLOW_GAME_CREATOR and game.CreatorType == Enum.CreatorType.User and game.CreatorId == LocalPlayer.UserId then
		return true
	end
	return false
end

if not isOwner() then
	warn(("[OwnerAdmin] Not started: your UserId is %d and it is not in OWNER_USER_IDS."):format(LocalPlayer.UserId))
	return -- not the owner: nothing runs, nothing is created
end

if #OWNER_USER_IDS == 1 and OWNER_USER_IDS[1] == 123456789 then
	warn("[OwnerAdmin] OWNER_USER_IDS still has the placeholder 123456789. Put your own UserId there (it only works in Studio / as game creator until you do).")
end
print(("[OwnerAdmin] Owner recognised (UserId %d). Building panel..."):format(LocalPlayer.UserId))

-- Shows a red box with the error text so problems are visible without opening Output
local function showFatal(err)
	warn("[OwnerAdmin] ERROR: " .. tostring(err))
	pcall(function()
		local pg = LocalPlayer:WaitForChild("PlayerGui", 5)
		if not pg then
			return
		end
		local old = pg:FindFirstChild("OwnerAdminError")
		if old then
			old:Destroy()
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "OwnerAdminError"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 1000
		gui.Parent = pg
		local box = Instance.new("TextBox")
		box.AnchorPoint = Vector2.new(0.5, 0)
		box.Position = UDim2.new(0.5, 0, 0.05, 0)
		box.Size = UDim2.new(0.7, 0, 0, 220)
		box.BackgroundColor3 = Color3.fromRGB(40, 10, 10)
		box.TextColor3 = Color3.fromRGB(255, 200, 200)
		box.Font = Enum.Font.Code
		box.TextSize = 14
		box.TextWrapped = true
		box.MultiLine = true
		box.TextEditable = false
		box.ClearTextOnFocus = false
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.TextYAlignment = Enum.TextYAlignment.Top
		box.Text = "Owner Panel failed to start.\nCopy this message and send it to Claude:\n\n" .. tostring(err)
		box.Parent = gui
	end)
end

local function main()
-- (everything from here down runs inside main(); errors are caught and shown on screen)

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

for _, n in ipairs({ "OwnerAdminUI", "OwnerAdminOverlay", "OwnerBroadcastUI", "OwnerAdminError" }) do
	local old = PlayerGui:FindFirstChild(n)
	if old then
		old:Destroy()
	end
end

----------------------------------------------------------------------
-- STATE / SETTINGS
----------------------------------------------------------------------
local State = {
	Fly = false, FlySpeed = 60,
	Speed = false, WalkSpeed = 32,
	Noclip = false, NoclipMode = "Normal", -- "Normal" or "Ghost"
	InfJump = false,
	ESP = false,
	Aimbot = false, AimFOV = 70, AimSmooth = 1, AimHold = true,
	AimTeam = true, AimWall = true, AimShowFOV = true, AimHead = true,
	OrbitTarget = nil, OrbitLast = nil,
	TpLoopTarget = nil,
	OrbitSpeed = 2, OrbitRadius = 12, OrbitHeight = 4, OrbitNoclip = true,
	SitTarget = nil, SitLast = nil, SitHeight = 1.6,
	BackTarget = nil, BackLast = nil, BackDistance = 1.1, BackHeight = 0.4, BackFaceAway = false,
	Invis = false,
	Freecam = false, FreecamSpeed = 40, FreecamSens = 0.25, FreecamLock = true,
	GunMods = false, GunNoCooldown = true, GunDelay = 0, GunNoSpread = true, GunNoReload = true, GunAuto = true,
}

-- false = unbound
local Binds = {
	Menu = Enum.KeyCode.RightShift,
	Fly = Enum.KeyCode.Q,
	Speed = Enum.KeyCode.Z,
	Noclip = Enum.KeyCode.N,
	ESP = Enum.KeyCode.H,
	Orbit = Enum.KeyCode.P,
	HeadSit = Enum.KeyCode.J,
	Backpack = Enum.KeyCode.K,
	Aimbot = Enum.KeyCode.G,
	GunMods = Enum.KeyCode.L,
	Invis = Enum.KeyCode.V,
	Freecam = Enum.KeyCode.M,
	InfJump = Enum.KeyCode.B, -- unbound until you set one
	Teleport = false, -- unbound until you set one
	Bring = false,    -- unbound until you set one
	Shotgun = Enum.KeyCode.U,  -- unbound until you set one
	AimHold = Enum.UserInputType.MouseButton2,
	FlyUp = Enum.KeyCode.E,
	FlyDown = Enum.KeyCode.Q,
}

local Sync = {}      -- key -> function(value) that updates UI visuals only
local Notify         -- assigned after UI is built
local runCommand     -- assigned after UI is built
local OrbitBox       -- orbit player textbox (assigned in UI)
local SitBox         -- headsit player textbox (assigned in UI)
local BackBox        -- backpack player textbox (assigned in UI)
local TeleportBox    -- teleport player textbox (assigned in UI)
local BringBox       -- bring player textbox (assigned in UI)
local TpLoopBox      -- teleport loop player textbox (assigned in UI)
local setInvis       -- assigned in the Invisibility section
local stopHeadsit    -- assigned in the Headsit section
local stopBackpack   -- assigned in the Backpack section
local freecamActive = false

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
local function getHum()
	local c = LocalPlayer.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local c = LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

-- true while you are riding a player (headsit or backpack)
local function attached()
	return State.SitTarget ~= nil or State.BackTarget ~= nil
end

local function isBindDown(bind)
	if not bind then
		return false
	end
	if bind.EnumType == Enum.KeyCode then
		if UIS:GetFocusedTextBox() then
			return false
		end
		return UIS:IsKeyDown(bind)
	end
	return UIS:IsMouseButtonPressed(bind)
end

local function findPlayer(query)
	query = query:lower()
	if query == "" then
		return nil
	end
	local partial
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local n, d = p.Name:lower(), p.DisplayName:lower()
			if n == query or d == query then
				return p
			end
			if not partial and (n:sub(1, #query) == query or d:sub(1, #query) == query) then
				partial = p
			end
		end
	end
	if partial then
		return partial
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and (p.Name:lower():find(query, 1, true) or p.DisplayName:lower():find(query, 1, true)) then
			return p
		end
	end
	return nil
end

local function nearestPlayer()
	local myRoot = getRoot()
	local best, bestDist = nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and p.Character then
			local r = p.Character:FindFirstChild("HumanoidRootPart")
			if r and myRoot then
				local d = (r.Position - myRoot.Position).Magnitude
				if d < bestDist then
					best, bestDist = p, d
				end
			end
		end
	end
	return best
end

-- Camera-relative movement vector (magnitude <= 1) used by Fly and Ghost noclip.
local function getMoveDir(cam, hum)
	local cf = cam.CFrame
	local look, right = cf.LookVector, cf.RightVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local flatRight = Vector3.new(right.X, 0, right.Z)
	flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.zero
	flatRight = flatRight.Magnitude > 0.01 and flatRight.Unit or Vector3.zero

	-- while the freecam is flying the camera, the character stays put
	if freecamActive and State.FreecamLock then
		return Vector3.zero, flatLook
	end

	local md = hum.MoveDirection
	local f, r = md:Dot(flatLook), md:Dot(flatRight)
	if md.Magnitude < 0.01 and not UIS:GetFocusedTextBox() then
		if UIS:IsKeyDown(Enum.KeyCode.W) then f += 1 end
		if UIS:IsKeyDown(Enum.KeyCode.S) then f -= 1 end
		if UIS:IsKeyDown(Enum.KeyCode.D) then r += 1 end
		if UIS:IsKeyDown(Enum.KeyCode.A) then r -= 1 end
	end

	local vert = 0
	if isBindDown(Binds.FlyUp) or (not UIS:GetFocusedTextBox() and UIS:IsKeyDown(Enum.KeyCode.Space)) then
		vert += 1
	end
	if isBindDown(Binds.FlyDown) then
		vert -= 1
	end

	local v = look * f + flatRight * r + Vector3.yAxis * vert
	if v.Magnitude > 1 then
		v = v.Unit
	end
	return v, flatLook
end

----------------------------------------------------------------------
-- PLATFORM STAND (shared by Fly + Orbit + Ghost)
----------------------------------------------------------------------
local flyObjs
local ghostActive = false

local function refreshStand()
	local hum = getHum()
	if hum then
		hum.PlatformStand = (flyObjs ~= nil) or (State.OrbitTarget ~= nil) or ghostActive
	end
end

----------------------------------------------------------------------
-- FLY
----------------------------------------------------------------------
local flyVel = Vector3.zero

local function stopFly()
	if flyObjs then
		for _, o in pairs(flyObjs) do
			o:Destroy()
		end
		flyObjs = nil
	end
	local hum = getHum()
	if hum then
		hum.AutoRotate = true
	end
	flyVel = Vector3.zero
	refreshStand()
end

local function startFly()
	local hrp, hum = getRoot(), getHum()
	if not (hrp and hum) then
		return
	end
	stopFly()

	local att = Instance.new("Attachment")
	att.Name = "OwnerFlyAttachment"
	att.Parent = hrp

	local lv = Instance.new("LinearVelocity")
	lv.Name = "OwnerFlyVelocity"
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = math.huge
	lv.VectorVelocity = Vector3.zero
	lv.Parent = hrp

	local ao = Instance.new("AlignOrientation")
	ao.Name = "OwnerFlyAlign"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = att
	ao.MaxTorque = math.huge
	ao.MaxAngularVelocity = math.huge
	ao.Responsiveness = 60
	ao.Parent = hrp

	flyObjs = { att = att, lv = lv, ao = ao }
	hum.AutoRotate = false
	refreshStand()
end

local function setFly(v)
	if v == nil then
		v = not State.Fly
	end
	State.Fly = v
	if v then
		startFly()
	else
		stopFly()
	end
	if Sync.Fly then
		Sync.Fly(v)
	end
	Notify("Fly", v and ("Enabled  |  speed " .. State.FlySpeed) or "Disabled", 2)
end

RunService.RenderStepped:Connect(function(dt)
	if not State.Fly then
		return
	end
	local hrp, hum, cam = getRoot(), getHum(), Workspace.CurrentCamera
	if not (hrp and hum and cam) then
		return
	end
	if not flyObjs or flyObjs.lv.Parent ~= hrp then
		startFly() -- (re)build after respawn / character swap
		if not flyObjs then
			return
		end
	end
	if State.OrbitTarget or attached() or ghostActive then
		flyObjs.lv.VectorVelocity = Vector3.zero
		return
	end

	local dir, flatLook = getMoveDir(cam, hum)
	flyVel = flyVel:Lerp(dir * State.FlySpeed, math.clamp(dt * 12, 0, 1))
	flyObjs.lv.VectorVelocity = flyVel
	if flatLook.Magnitude > 0 then
		flyObjs.ao.CFrame = CFrame.lookAt(Vector3.zero, flatLook)
	end
end)

----------------------------------------------------------------------
-- SPEED
----------------------------------------------------------------------
local origWalk

local function setSpeed(v)
	if v == nil then
		v = not State.Speed
	end
	if v and not State.Speed then
		origWalk = nil -- captured by the loop below before we override it
	end
	State.Speed = v
	if not v then
		local hum = getHum()
		if hum and origWalk then
			hum.WalkSpeed = origWalk
		end
	end
	if Sync.Speed then
		Sync.Speed(v)
	end
	Notify("Speed", v and ("Enabled  |  " .. State.WalkSpeed) or "Disabled", 2)
end

RunService.Heartbeat:Connect(function()
	if State.Speed then
		local hum = getHum()
		if hum then
			if not origWalk then
				origWalk = hum.WalkSpeed
			end
			if hum.WalkSpeed ~= State.WalkSpeed then
				hum.WalkSpeed = State.WalkSpeed
			end
		end
	end
end)

----------------------------------------------------------------------
-- INVISIBILITY
--   MAIN MODE (server-backed): needs the OwnerInvisServer script in
--   ServerScriptService. Your REAL character stays where it is and keeps its
--   tools, so you can shoot normally. The server makes every part of your
--   character transparent for everyone else; on your own screen you see
--   yourself at 50% (INVIS_SEE_SELF). It survives respawning.
--
--   FALLBACK (only if the server script is missing): the same method as
--   Infinite Yield's  invisible / visible)
--   1. Your character is cloned (the clone is 50% see-through, its root part
--      is fully hidden) and the clone waits in Lighting.
--   2. Your REAL character is moved to y = pi * 1,000,000 (far out of sight)
--      while the camera is frozen for 0.2 s, then it is parked in Lighting.
--   3. The clone is placed where you were standing and becomes YOUR
--      character (the camera is repaired like IY's "fixcam").
--   Turning it off puts the real character back where the clone is standing
--   and deletes the clone.
--   If the clone dies (or falls below FallenPartsDestroyHeight) you are put
--   back on your real character, which is killed so you respawn normally.
--   NOTE: in this fallback the server still sees your real body far away, so
--   guns that validate the shooter on the server may not register shots.
----------------------------------------------------------------------
local invisData -- { real = Model, clone = Model, fix = Connection, died = Connection }
local invisSwapping = false
local invisBusy = false
local invisServer = false -- true while the server-backed mode is on
local INVIS_REMOTE_NAME = "OwnerInvisRemote"
local INVIS_SEE_SELF = true -- show yourself at 50% on your own screen (server mode)

local function getInvisRemote()
	local r = ReplicatedStorage:FindFirstChild(INVIS_REMOTE_NAME)
	if r and r:IsA("RemoteEvent") then
		return r
	end
	return nil
end

local function setCamSubject(model)
	local cam = Workspace.CurrentCamera
	local h = model and model:FindFirstChildOfClass("Humanoid")
	if cam and h then
		cam.CameraSubject = h
	end
end

local function rootOf(model)
	if not model then
		return nil
	end
	local h = model:FindFirstChildOfClass("Humanoid")
	return (h and h.RootPart) or model:FindFirstChild("HumanoidRootPart")
end

-- IY's "fixcam": recreate the camera and point it at your current character
local function fixCam()
	task.spawn(function()
		local old = Workspace.CurrentCamera
		if old then
			pcall(function()
				old:Destroy()
			end)
		end
		task.wait(0.1)
		local char = LocalPlayer.Character
		local cam = Workspace.CurrentCamera
		if cam and char then
			cam.CameraSubject = char:FindFirstChildWhichIsA("Humanoid")
			cam.CameraType = Enum.CameraType.Custom
		end
		LocalPlayer.CameraMinZoomDistance = 0.5
		LocalPlayer.CameraMaxZoomDistance = 400
		LocalPlayer.CameraMode = Enum.CameraMode.Classic
		local head = char and char:FindFirstChild("Head")
		if head then
			head.Anchored = false
		end
	end)
end

-- restarts the character's Animate script (IY does this after every swap)
local function resetAnimate(char)
	local a = char and char:FindFirstChild("Animate")
	if a then
		a.Disabled = true
		a.Disabled = false
	end
end

local function dropInvisConnections(d)
	if d.fix then
		d.fix:Disconnect()
		d.fix = nil
	end
	if d.died then
		d.died:Disconnect()
		d.died = nil
	end
end

-- IY's TurnVisible: real character returns to where the clone is, clone is deleted
local function turnVisible()
	local d = invisData
	if not d then
		return
	end
	invisData = nil
	dropInvisConnections(d)
	invisSwapping = true
	local real, clone = d.real, d.clone
	local cloneRoot, realRoot = rootOf(clone), rootOf(real)
	if cloneRoot and realRoot then
		realRoot.CFrame = cloneRoot.CFrame
	end
	if clone then
		clone:Destroy()
	end
	pcall(function()
		LocalPlayer.Character = real
	end)
	real.Parent = Workspace
	resetAnimate(real)
	setCamSubject(real)
	task.delay(0.5, function()
		invisSwapping = false
	end)
end

-- IY's Respawn: the clone died / fell into the void, go back to the real character and
-- destroy its Humanoid so it dies and you respawn normally
local function invisRespawn()
	local d = invisData
	if not d then
		return
	end
	invisData = nil
	dropInvisConnections(d)
	invisSwapping = true
	pcall(function()
		LocalPlayer.Character = d.real
		task.wait()
		d.real.Parent = Workspace
		local h = d.real:FindFirstChildWhichIsA("Humanoid")
		if h then
			h:Destroy()
		end
	end)
	if d.clone then
		d.clone.Parent = nil
	end
	State.Invis = false
	if Sync.Invis then
		Sync.Invis(false)
	end
	Notify("Invisibility", "Ended (your copy died). You will respawn.", 3)
	task.delay(0.5, function()
		invisSwapping = false
	end)
end

-- IY's invisible command. Yields for about 0.2 s (camera freeze), like IY.
local function startInvis()
	local real = LocalPlayer.Character
	local realRoot, hum = rootOf(real), getHum()
	if not (real and realRoot and hum) then
		return false, "Your character isn't loaded yet."
	end
	real.Archivable = true
	local okc, clone = pcall(function()
		return real:Clone()
	end)
	if not okc or not clone then
		return false, "Could not copy your character."
	end
	clone.Parent = Lighting
	clone.Name = ""

	-- clone look: root part fully hidden, everything else 50% see-through
	for _, v in ipairs(clone:GetDescendants()) do
		if v:IsA("BasePart") then
			if v.Name == "HumanoidRootPart" then
				v.Transparency = 1
			else
				v.Transparency = 0.5
			end
		end
	end

	invisSwapping = true
	local cam = Workspace.CurrentCamera
	local startCF = realRoot.CFrame
	real:MoveTo(Vector3.new(0, math.pi * 1000000, 0))
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	task.wait(0.2)
	cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
	end

	real.Parent = Lighting
	clone.Parent = Workspace
	local cloneRoot = rootOf(clone)
	if cloneRoot then
		cloneRoot.CFrame = startCF
	end

	local okset = pcall(function()
		LocalPlayer.Character = clone
	end)
	if not okset or LocalPlayer.Character ~= clone then
		-- the game refused the swap: undo everything
		real.Parent = Workspace
		realRoot.CFrame = startCF
		clone:Destroy()
		task.delay(0.5, function()
			invisSwapping = false
		end)
		return false, "Roblox blocked swapping the character in this game."
	end

	local d = { real = real, clone = clone }
	invisData = d
	fixCam()
	resetAnimate(clone)

	-- clone died -> respawn
	local ch = clone:FindFirstChildOfClass("Humanoid")
	if ch then
		d.died = ch.Died:Connect(function()
			invisRespawn()
		end)
	end
	-- clone fell below FallenPartsDestroyHeight -> respawn (IY's invisFix)
	local void = Workspace.FallenPartsDestroyHeight
	d.fix = RunService.Stepped:Connect(function()
		local root = rootOf(LocalPlayer.Character)
		if not root then
			return
		end
		local y = root.Position.Y
		if void < 0 then
			if y <= void then
				invisRespawn()
			end
		elseif y >= void then
			invisRespawn()
		end
	end)

	task.delay(0.5, function()
		invisSwapping = false
	end)
	return true
end

setInvis = function(v)
	if invisBusy then
		return
	end
	if v == nil then
		v = not State.Invis
	end

	-- MAIN MODE: ask the server to hide your real character from everyone else
	local remote = getInvisRemote()
	if remote and not invisData and (v or invisServer) then
		invisServer = v
		State.Invis = v
		remote:FireServer(v)
		if Sync.Invis then
			Sync.Invis(v)
		end
		if v then
			Notify("Invisible", "Other players can't see you. You can still shoot.", 3.5)
		else
			Notify("Invisibility", "You are visible again.", 2.5)
		end
		return
	end

	-- FALLBACK: Infinite Yield's clone swap (no server script found)
	if v == (invisData ~= nil) then
		State.Invis = (invisData ~= nil)
		if Sync.Invis then
			Sync.Invis(State.Invis)
		end
		return
	end
	invisBusy = true
	local okRun, errRun = pcall(function()
		if v then
			local ok, err = startInvis()
			if not ok then
				State.Invis = false
				if Sync.Invis then
					Sync.Invis(false)
				end
				Notify("Invisibility", tostring(err), 5)
				return
			end
			State.Invis = true
			Notify("Invisible", "Clone method (no OwnerInvisServer script found). Shots may not register.", 5)
		else
			turnVisible()
			State.Invis = false
			Notify("Invisibility", "You are visible again.", 2.5)
		end
		if Sync.Invis then
			Sync.Invis(State.Invis)
		end
	end)
	invisBusy = false
	if not okRun then
		warn("[OwnerAdmin] Invisibility error: " .. tostring(errRun))
	end
end

-- Safety: if the real or the copy gets removed by the game, go back to normal
RunService.Heartbeat:Connect(function()
	local d = invisData
	if not d or invisBusy then
		return
	end
	if not (d.real and d.real.Parent) or not (d.clone and d.clone.Parent) then
		invisRespawn()
	end
end)

-- Server mode: the server makes you fully transparent, so show yourself at 50% on YOUR screen only
do
	local selfTimer = 0
	RunService.Heartbeat:Connect(function(dt)
		if not (INVIS_SEE_SELF and invisServer and State.Invis) then
			return
		end
		selfTimer += dt
		if selfTimer < 0.25 then
			return
		end
		selfTimer = 0
		local c = LocalPlayer.Character
		if not c then
			return
		end
		for _, d in ipairs(c:GetDescendants()) do
			if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
				if d.Transparency > 0.5 then
					d.Transparency = 0.5
				end
			end
		end
	end)
end

----------------------------------------------------------------------
-- FREECAM  (detached camera, like Infinite Yield's freecam)
--   Right mouse = look  |  W A S D = move  |  E / Space = up  |  Q = down
--   Shift = 3x speed  |  Mouse wheel = change speed
----------------------------------------------------------------------
local FC_STEP, FC_SINK = "OwnerFreecamStep", "OwnerFreecamSink"
local fcOrig
local fcPos, fcYaw, fcPitch = Vector3.zero, 0, 0
local fcVel = Vector3.zero
local fcSinkBound = false

-- Swallows the movement keys so the character doesn't walk while the camera flies
local function fcSetSink(on)
	if on == fcSinkBound then
		return
	end
	fcSinkBound = on
	if on then
		CAS:BindActionAtPriority(FC_SINK, function()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value,
			Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Space,
			Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right)
	else
		CAS:UnbindAction(FC_SINK)
	end
end

local function fcStep(dt)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	fcSetSink(State.FreecamLock)

	-- look (hold right mouse)
	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		local d = UIS:GetMouseDelta()
		local s = math.rad(State.FreecamSens)
		fcYaw -= d.X * s
		fcPitch = math.clamp(fcPitch - d.Y * s, -math.rad(89), math.rad(89))
	else
		UIS.MouseBehavior = Enum.MouseBehavior.Default
	end

	local rot = CFrame.fromEulerAnglesYXZ(fcPitch, fcYaw, 0)

	-- move
	local move = Vector3.zero
	if not UIS:GetFocusedTextBox() then
		if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then move += rot.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then move -= rot.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then move += rot.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then move -= rot.RightVector end
		if isBindDown(Binds.FlyUp) or UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.yAxis end
		if isBindDown(Binds.FlyDown) then move -= Vector3.yAxis end
	end
	local speed = State.FreecamSpeed * (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 3 or 1)
	local target = move.Magnitude > 0 and move.Unit * speed or Vector3.zero
	fcVel = fcVel:Lerp(target, math.clamp(dt * 12, 0, 1))
	fcPos += fcVel * dt

	local cf = CFrame.new(fcPos) * rot
	cam.CFrame = cf
	cam.Focus = cf
end

local function startFreecam()
	local cam = Workspace.CurrentCamera
	if not cam then
		return false
	end
	fcOrig = { subject = cam.CameraSubject, fov = cam.FieldOfView }
	fcPos = cam.CFrame.Position
	fcPitch, fcYaw = cam.CFrame:ToEulerAnglesYXZ()
	fcVel = Vector3.zero
	RunService:BindToRenderStep(FC_STEP, Enum.RenderPriority.Camera.Value + 2, fcStep)
	return true
end

local function stopFreecam()
	RunService:UnbindFromRenderStep(FC_STEP)
	fcSetSink(false)
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = getHum() or (fcOrig and fcOrig.subject)
		if fcOrig then
			cam.FieldOfView = fcOrig.fov
		end
	end
	fcOrig = nil
end

local function setFreecam(v)
	if v == nil then
		v = not State.Freecam
	end
	if v and not freecamActive then
		if not startFreecam() then
			return
		end
	elseif not v and freecamActive then
		stopFreecam()
	end
	freecamActive = v
	State.Freecam = v
	if Sync.Freecam then
		Sync.Freecam(v)
	end
	Notify("Freecam", v and "On  |  RMB look, WASD move, scroll = speed" or "Off", v and 3.5 or 2)
end

-- Mouse wheel adjusts freecam speed
UIS.InputChanged:Connect(function(input, gpe)
	if freecamActive and not gpe and input.UserInputType == Enum.UserInputType.MouseWheel then
		State.FreecamSpeed = math.clamp(State.FreecamSpeed * (1.15 ^ input.Position.Z), 2, 300)
		if Sync.FreecamSpeed then
			Sync.FreecamSpeed(State.FreecamSpeed)
		end
	end
end)

----------------------------------------------------------------------
-- NOCLIP (R6 + R15)
--   Layer 1 (WORLD PHASING): nearby walls are made non-solid on YOUR client
--            only (CanCollide off, local to you). Floors and low steps stay
--            solid so you keep standing. This does not depend on the
--            Humanoid, so R6 can't "turn collisions back on".
--   Layer 2: every character part also has CanCollide forced off.
--   Layer 3: wall assist - if you hold a move key but something (e.g. Terrain)
--            still stops you, the character is nudged through with CFrame.
--   Ghost mode: character is anchored and moved directly (nothing can block).
-- Roblox Terrain can't be made non-solid locally; use Ghost mode for that.
----------------------------------------------------------------------
local noclipTouched = setmetatable({}, { __mode = "k" }) -- character part -> original CanCollide
local noclipWasActive = false
local noclipWarned = false

local phased = {}            -- world part -> true (CanCollide turned off by us)
local PHASE_RADIUS = 18      -- studs around you that are phased
local FLOOR_TOLERANCE = 2.5  -- parts whose top is within this of your feet stay solid

local phaseOP = OverlapParams.new()
phaseOP.FilterType = Enum.RaycastFilterType.Exclude

local function noclipActive()
	return State.Noclip or ((State.OrbitTarget ~= nil or attached()) and State.OrbitNoclip)
end

local function applyNoclip(char)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			if noclipTouched[p] == nil then
				noclipTouched[p] = p.CanCollide
			end
			if p.CanCollide then
				p.CanCollide = false
			end
		end
	end
end

-- World-space top of a part's bounding box (handles rotated parts).
local function partTopY(p)
	local cf, s = p.CFrame, p.Size
	local ext = (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
	return cf.Position.Y + ext
end

local function isCharacterPart(p)
	local model = p:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

-- Makes walls near the character non-solid (active) or restores them (inactive).
-- Parts overlapping the character are only restored once you're clear of them.
-- Returns true while some parts are still held non-solid.
local function phaseWorld(char, active)
	local ok, bcf, bsize = pcall(char.GetBoundingBox, char)
	if not ok then
		return next(phased) ~= nil
	end
	phaseOP.FilterDescendantsInstances = { char }
	local feetY = bcf.Position.Y - bsize.Y / 2

	local overlapSet = {}
	for _, p in ipairs(Workspace:GetPartBoundsInBox(bcf, bsize + Vector3.new(1, 1, 1), phaseOP)) do
		overlapSet[p] = true
	end

	local near = {}
	if active then
		for _, p in ipairs(Workspace:GetPartBoundsInRadius(bcf.Position, PHASE_RADIUS, phaseOP)) do
			near[p] = true
			if not isCharacterPart(p) then
				local isWall = partTopY(p) > feetY + FLOOR_TOLERANCE
				if isWall then
					if p.CanCollide then
						phased[p] = true
						p.CanCollide = false
					end
				elseif phased[p] and not overlapSet[p] then
					p.CanCollide = true
					phased[p] = nil
				end
			end
		end
	end

	for p in pairs(phased) do
		if not p.Parent then
			phased[p] = nil
		elseif not overlapSet[p] and (not active or not near[p]) then
			p.CanCollide = true
			phased[p] = nil
		end
	end
	return next(phased) ~= nil
end

local function stepNoclip()
	local char = LocalPlayer.Character
	if not char then
		return
	end
	if noclipActive() then
		noclipWasActive = true
		noclipWarned = false
		applyNoclip(char)
		phaseWorld(char, true)
	elseif noclipWasActive then
		local holding = phaseWorld(char, false)
		if holding then
			-- still inside a wall: keep everything non-solid until you're clear
			applyNoclip(char)
			if not noclipWarned then
				noclipWarned = true
				Notify("Noclip", "Still inside a wall. Move out and collisions will restore.", 3)
			end
		else
			noclipWasActive = false
			noclipWarned = false
			for p, original in pairs(noclipTouched) do
				if p.Parent then
					p.CanCollide = original
				end
			end
			table.clear(noclipTouched)
		end
	end
end

RunService.Stepped:Connect(stepNoclip)

-- Keep character parts non-solid at other points in the frame too
RunService.Heartbeat:Connect(function()
	if noclipActive() then
		local char = LocalPlayer.Character
		if char then
			applyNoclip(char)
		end
	end
end)
pcall(function()
	RunService.PreSimulation:Connect(function()
		if noclipActive() then
			local char = LocalPlayer.Character
			if char then
				applyNoclip(char)
			end
		end
	end)
end)

-- Layer 3: wall assist (Normal mode only)
local stuckFrames = 0
RunService.Heartbeat:Connect(function(dt)
	if not State.Noclip or State.NoclipMode == "Ghost" or State.Fly or State.OrbitTarget or attached() or ghostActive then
		stuckFrames = 0
		return
	end
	local hrp, hum = getRoot(), getHum()
	if not (hrp and hum) or hum.Sit then
		stuckFrames = 0
		return
	end
	local md = hum.MoveDirection
	if md.Magnitude < 0.1 then
		stuckFrames = 0
		return
	end
	local wish = md.Unit
	local v = hrp.AssemblyLinearVelocity
	local actual = Vector3.new(v.X, 0, v.Z):Dot(wish)
	if actual < hum.WalkSpeed * 0.35 then
		stuckFrames += 1
	else
		stuckFrames = 0
	end
	if stuckFrames >= 3 then
		hrp.CFrame = hrp.CFrame + wish * hum.WalkSpeed * dt
	end
end)

-- Ghost mode (anchored, moved directly)
RunService.RenderStepped:Connect(function(dt)
	local want = State.Noclip and State.NoclipMode == "Ghost" and State.OrbitTarget == nil and not attached()
	local hrp, hum, cam = getRoot(), getHum(), Workspace.CurrentCamera
	if want ~= ghostActive then
		ghostActive = want
		if not want and hrp then
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		refreshStand()
	end
	if not ghostActive or not (hrp and hum and cam) then
		return
	end
	hrp.Anchored = true
	local dir, flatLook = getMoveDir(cam, hum)
	local newPos = hrp.Position + dir * State.FlySpeed * dt
	if flatLook.Magnitude > 0 then
		hrp.CFrame = CFrame.lookAt(newPos, newPos + flatLook)
	else
		hrp.CFrame = hrp.CFrame.Rotation + newPos
	end
end)

local function setNoclip(v)
	if v == nil then
		v = not State.Noclip
	end
	State.Noclip = v
	if Sync.Noclip then
		Sync.Noclip(v)
	end
	Notify("Noclip", v and ("Enabled  |  " .. State.NoclipMode .. " mode") or "Disabled", 2)
end

----------------------------------------------------------------------
-- INFINITE JUMP  (Infinite Yield style: jump again while in mid-air)
----------------------------------------------------------------------
local function setInfJump(v)
	if v == nil then
		v = not State.InfJump
	end
	State.InfJump = v
	if Sync.InfJump then
		Sync.InfJump(v)
	end
	Notify("Inf Jump", v and "Enabled  |  jump in mid-air" or "Disabled", 2)
end

UIS.JumpRequest:Connect(function()
	if not State.InfJump then
		return
	end
	-- don't interfere while flying / ghost / frozen in freecam
	if flyObjs or ghostActive or (freecamActive and State.FreecamLock) then
		return
	end
	local hum = getHum()
	if hum and hum.Health > 0 then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

----------------------------------------------------------------------
-- ESP  (Highlight + name/distance/health billboard)
-- Note: Roblox renders at most ~31 Highlights at once per client.
----------------------------------------------------------------------
local ESPData = {}
local espTimer = 0

local function clearESP(plr)
	local d = ESPData[plr]
	if d then
		for _, o in ipairs(d.objs) do
			o:Destroy()
		end
		ESPData[plr] = nil
	end
end

local function clearAllESP()
	for plr in pairs(ESPData) do
		clearESP(plr)
	end
end

local function espColor(plr)
	if plr.Team then
		return plr.TeamColor.Color
	end
	return Color3.fromRGB(255, 255, 255)
end

local function buildESP(plr, char)
	local head = char:FindFirstChild("Head")
	if not head then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "OwnerESP"
	hl.Adornee = char
	hl.FillTransparency = 0.75
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = char

	local bb = Instance.new("BillboardGui")
	bb.Name = "OwnerESPTag"
	bb.Adornee = head
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(200, 40)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.MaxDistance = math.huge
	bb.Parent = head

	local function label(y, size, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0.5, 0)
		l.Position = UDim2.fromScale(0, y)
		l.Font = font
		l.TextSize = size
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.4
		l.Parent = bb
		return l
	end

	ESPData[plr] = {
		char = char,
		hl = hl,
		hum = char:FindFirstChildOfClass("Humanoid"),
		name = label(0, 14, Enum.Font.GothamBold),
		info = label(0.5, 12, Enum.Font.Gotham),
		objs = { hl, bb },
	}
end

RunService.Heartbeat:Connect(function(dt)
	if not State.ESP then
		return
	end
	espTimer += dt
	if espTimer < 0.1 then
		return
	end
	espTimer = 0

	local myRoot = getRoot()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = plr.Character
			if char and char.Parent then
				local d = ESPData[plr]
				if not d or d.char ~= char or not d.hl.Parent then
					clearESP(plr)
					buildESP(plr, char)
					d = ESPData[plr]
				end
				if d then
					local col = espColor(plr)
					d.hl.FillColor = col
					d.hl.OutlineColor = col
					d.name.TextColor3 = col
					d.name.Text = (plr.DisplayName == plr.Name) and plr.Name or (plr.DisplayName .. " (@" .. plr.Name .. ")")
					local root = char:FindFirstChild("HumanoidRootPart")
					local dist = (myRoot and root) and math.floor((myRoot.Position - root.Position).Magnitude) or 0
					local hp = d.hum and math.floor(d.hum.Health) or 0
					d.info.Text = string.format("%d studs  |  %d HP", dist, hp)
				end
			else
				clearESP(plr)
			end
		end
	end
end)

local function setESP(v)
	if v == nil then
		v = not State.ESP
	end
	State.ESP = v
	if not v then
		clearAllESP()
	end
	if Sync.ESP then
		Sync.ESP(v)
	end
	Notify("ESP", v and "Enabled" or "Disabled", 2)
end

----------------------------------------------------------------------
-- ORBIT
----------------------------------------------------------------------
local orbitAngle = 0

local function stopOrbit(silent)
	if State.OrbitTarget then
		State.OrbitTarget = nil
		local hrp = getRoot()
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end
		refreshStand()
		if Sync.Orbit then
			Sync.Orbit(false)
		end
		if not silent then
			Notify("Orbit", "Stopped", 2)
		end
	end
end

local function startOrbit(plr)
	if not plr or plr == LocalPlayer then
		Notify("Orbit", "Invalid player.", 3)
		return
	end
	if stopHeadsit then
		stopHeadsit(true)
	end
	if stopBackpack then
		stopBackpack(true)
	end
	State.OrbitTarget = plr
	State.OrbitLast = plr.Name
	orbitAngle = 0
	refreshStand()
	if Sync.Orbit then
		Sync.Orbit(true)
	end
	Notify("Orbit", "Orbiting " .. plr.DisplayName .. " (@" .. plr.Name .. ")", 2.5)
end

local function orbitDefaultTarget()
	if OrbitBox and OrbitBox.Text ~= "" then
		local p = findPlayer(OrbitBox.Text)
		if p then
			return p
		end
	end
	if State.OrbitLast then
		local p = Players:FindFirstChild(State.OrbitLast)
		if p and p ~= LocalPlayer then
			return p
		end
	end
	return nearestPlayer()
end

local function toggleOrbit(v)
	if v == nil then
		v = (State.OrbitTarget == nil)
	end
	if v then
		local t = orbitDefaultTarget()
		if t then
			startOrbit(t)
		else
			Notify("Orbit", "No target. Type a player name first.", 3)
			if Sync.Orbit then
				Sync.Orbit(false)
			end
		end
	else
		stopOrbit()
	end
end

RunService.Heartbeat:Connect(function(dt)
	local target = State.OrbitTarget
	if not target then
		return
	end
	if not target.Parent then
		stopOrbit()
		return
	end
	local tchar = target.Character
	local troot = tchar and tchar:FindFirstChild("HumanoidRootPart")
	local hrp = getRoot()
	if not (troot and hrp) then
		return
	end
	orbitAngle += dt * State.OrbitSpeed
	local c = troot.Position
	local pos = c + Vector3.new(math.cos(orbitAngle) * State.OrbitRadius, State.OrbitHeight, math.sin(orbitAngle) * State.OrbitRadius)
	hrp.CFrame = CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z))
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end)

----------------------------------------------------------------------
-- HEADSIT  (sit on a player's head, like Infinite Yield's headsit)
----------------------------------------------------------------------
stopHeadsit = function(silent)
	if State.SitTarget then
		State.SitTarget = nil
		local hum = getHum()
		if hum then
			hum.Sit = false
		end
		local hrp = getRoot()
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		if Sync.HeadSit then
			Sync.HeadSit(false)
		end
		if not silent then
			Notify("Headsit", "Stopped", 2)
		end
	end
end

local function startHeadsit(plr)
	if not plr or plr == LocalPlayer then
		Notify("Headsit", "Invalid player.", 3)
		return
	end
	stopOrbit(true)
	stopBackpack(true)
	State.SitTarget = plr
	State.SitLast = plr.Name
	if Sync.HeadSit then
		Sync.HeadSit(true)
	end
	Notify("Headsit", "Sitting on " .. plr.DisplayName .. " (jump to get off)", 3)
end

local function sitDefaultTarget()
	if SitBox and SitBox.Text ~= "" then
		local p = findPlayer(SitBox.Text)
		if p then
			return p
		end
	end
	if State.SitLast then
		local p = Players:FindFirstChild(State.SitLast)
		if p and p ~= LocalPlayer then
			return p
		end
	end
	return nearestPlayer()
end

local function toggleHeadsit(v)
	if v == nil then
		v = (State.SitTarget == nil)
	end
	if v then
		local t = sitDefaultTarget()
		if t then
			startHeadsit(t)
		else
			Notify("Headsit", "No target. Type a player name first.", 3)
			if Sync.HeadSit then
				Sync.HeadSit(false)
			end
		end
	else
		stopHeadsit()
	end
end

RunService.Heartbeat:Connect(function()
	local target = State.SitTarget
	if not target then
		return
	end
	if not target.Parent then
		stopHeadsit()
		return
	end
	local troot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	local hrp, hum = getRoot(), getHum()
	if not (troot and hrp and hum) then
		return
	end
	hum.Sit = true
	hrp.CFrame = troot.CFrame * CFrame.new(0, State.SitHeight, 0.4)
	hrp.AssemblyLinearVelocity = Vector3.zero
end)

----------------------------------------------------------------------
-- BACKPACK  (ride on a player's back, like Infinite Yield's backpack)
----------------------------------------------------------------------
stopBackpack = function(silent)
	if State.BackTarget then
		State.BackTarget = nil
		local hum = getHum()
		if hum then
			hum.Sit = false
		end
		local hrp = getRoot()
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		if Sync.Backpack then
			Sync.Backpack(false)
		end
		if not silent then
			Notify("Backpack", "Stopped", 2)
		end
	end
end

local function startBackpack(plr)
	if not plr or plr == LocalPlayer then
		Notify("Backpack", "Invalid player.", 3)
		return
	end
	stopOrbit(true)
	stopHeadsit(true)
	State.BackTarget = plr
	State.BackLast = plr.Name
	if Sync.Backpack then
		Sync.Backpack(true)
	end
	Notify("Backpack", "Riding " .. plr.DisplayName .. "'s back (jump to get off)", 3)
end

local function backDefaultTarget()
	if BackBox and BackBox.Text ~= "" then
		local p = findPlayer(BackBox.Text)
		if p then
			return p
		end
	end
	if State.BackLast then
		local p = Players:FindFirstChild(State.BackLast)
		if p and p ~= LocalPlayer then
			return p
		end
	end
	return nearestPlayer()
end

local function toggleBackpack(v)
	if v == nil then
		v = (State.BackTarget == nil)
	end
	if v then
		local t = backDefaultTarget()
		if t then
			startBackpack(t)
		else
			Notify("Backpack", "No target. Type a player name first.", 3)
			if Sync.Backpack then
				Sync.Backpack(false)
			end
		end
	else
		stopBackpack()
	end
end

RunService.Heartbeat:Connect(function()
	local target = State.BackTarget
	if not target then
		return
	end
	if not target.Parent then
		stopBackpack()
		return
	end
	local troot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	local hrp, hum = getRoot(), getHum()
	if not (troot and hrp and hum) then
		return
	end
	hum.Sit = true
	local cf = troot.CFrame * CFrame.new(0, State.BackHeight, State.BackDistance)
	if State.BackFaceAway then
		cf = cf * CFrame.Angles(0, math.pi, 0)
	end
	hrp.CFrame = cf
	hrp.AssemblyLinearVelocity = Vector3.zero
end)

-- Jumping gets you off (headsit or backpack)
UIS.JumpRequest:Connect(function()
	if State.SitTarget then
		stopHeadsit()
	end
	if State.BackTarget then
		stopBackpack()
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	clearESP(plr)
	if State.OrbitTarget == plr then
		stopOrbit()
	end
	if State.SitTarget == plr then
		stopHeadsit()
	end
	if State.BackTarget == plr then
		stopBackpack()
	end
end)

----------------------------------------------------------------------
-- TELEPORT + BRING  (like Infinite Yield's goto / bring)
--   Teleport: moves YOU next to the target player (works fully on the client).
--   Bring:    moves the TARGET in front of you. A LocalScript can't move other
--             players for everyone, so this fires a RemoteEvent that a small
--             server Script handles (it checks that you are the owner).
--             Without that server script, Bring only moves them on YOUR screen.
----------------------------------------------------------------------
local BRING_REMOTE_NAME = "OwnerBringRemote"

local function teleportTo(plr)
	if not plr or plr == LocalPlayer then
		Notify("Teleport", "Invalid player.", 3)
		return
	end
	local troot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local hrp = getRoot()
	if not troot then
		Notify("Teleport", plr.DisplayName .. " has no character right now.", 3)
		return
	end
	if not hrp then
		Notify("Teleport", "Your character isn't loaded yet.", 3)
		return
	end
	-- let go of anything that is holding you to someone else first
	stopOrbit(true)
	stopHeadsit(true)
	stopBackpack(true)
	hrp.CFrame = troot.CFrame * CFrame.new(0, 0, 3)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	Notify("Teleport", "Teleported to " .. plr.DisplayName .. " (@" .. plr.Name .. ")", 2.5)
end

local function bringPlayer(plr)
	if not plr or plr == LocalPlayer then
		Notify("Bring", "Invalid player.", 3)
		return
	end
	local troot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local hrp = getRoot()
	if not troot then
		Notify("Bring", plr.DisplayName .. " has no character right now.", 3)
		return
	end
	if not hrp then
		Notify("Bring", "Your character isn't loaded yet.", 3)
		return
	end
	-- spot 4 studs in front of you, facing you
	local dest = CFrame.lookAt((hrp.CFrame * CFrame.new(0, 0, -4)).Position, hrp.Position)
	local remote = ReplicatedStorage:FindFirstChild(BRING_REMOTE_NAME)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(plr, dest)
		Notify("Bring", "Bringing " .. plr.DisplayName .. " (@" .. plr.Name .. ")", 2.5)
	else
		troot.CFrame = dest -- local only: nobody else sees this
		Notify("Bring", "Moved on your screen only. Add the server script so everyone sees it.", 5)
	end
end

local lastTp, lastBring

local function bringAll()
	local hrp = getRoot()
	if not hrp then
		Notify("Bring", "Your character isn't loaded yet.", 3)
		return
	end
	local others = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
			table.insert(others, p)
		end
	end
	if #others == 0 then
		Notify("Bring", "No other players to bring.", 3)
		return
	end
	local remote = ReplicatedStorage:FindFirstChild(BRING_REMOTE_NAME)
	local hasRemote = remote and remote:IsA("RemoteEvent")
	for i, p in ipairs(others) do
		local a = (i / #others) * math.pi * 2
		local pos = hrp.Position + Vector3.new(math.cos(a) * 6, 0, math.sin(a) * 6)
		local dest = CFrame.lookAt(pos, hrp.Position)
		if hasRemote then
			remote:FireServer(p, dest)
		else
			p.Character.HumanoidRootPart.CFrame = dest -- local only
		end
	end
	if hasRemote then
		Notify("Bring", "Brought " .. #others .. " player(s) to you.", 2.5)
	else
		Notify("Bring", "Moved on your screen only. Add the server script so everyone sees it.", 5)
	end
end

local function pickTarget(box, last)
	local p
	if box and box.Text ~= "" then
		p = findPlayer(box.Text)
	end
	if not p and last then
		local found = Players:FindFirstChild(last)
		if found and found ~= LocalPlayer then
			p = found
		end
	end
	return p or nearestPlayer()
end

local function tpHotkey()
	local p = pickTarget(TeleportBox, lastTp)
	if p then
		lastTp = p.Name
		teleportTo(p)
	else
		Notify("Teleport", "No target. Type a player name first.", 3)
	end
end

local function bringHotkey()
	local p = pickTarget(BringBox, lastBring)
	if p then
		lastBring = p.Name
		bringPlayer(p)
	else
		Notify("Bring", "No target. Type a player name first.", 3)
	end
end

----------------------------------------------------------------------
-- TELEPORT LOOP  (keeps teleporting you to a player until you stop it)
--   >_TeleportLoop=Name   starts   |   >_TeleportLoop=False   stops
----------------------------------------------------------------------
local function stopTpLoop(silent)
	if State.TpLoopTarget then
		State.TpLoopTarget = nil
		if Sync.TpLoop then
			Sync.TpLoop(false)
		end
		local hrp = getRoot()
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
		if not silent then
			Notify("Teleport loop", "Stopped", 2)
		end
	end
end

local function startTpLoop(plr)
	if not plr or plr == LocalPlayer then
		Notify("Teleport loop", "Invalid player.", 3)
		return
	end
	stopOrbit(true)
	stopHeadsit(true)
	stopBackpack(true)
	State.TpLoopTarget = plr
	if Sync.TpLoop then
		Sync.TpLoop(true)
	end
	Notify("Teleport loop", "Following " .. plr.DisplayName .. " (@" .. plr.Name .. ")  |  >_TeleportLoop=False to stop", 3)
end

RunService.Heartbeat:Connect(function()
	local target = State.TpLoopTarget
	if not target then
		return
	end
	if not target.Parent then
		stopTpLoop(true)
		Notify("Teleport loop", "Stopped (that player left).", 3)
		return
	end
	-- orbit / headsit / backpack take over the character while they are active
	if State.OrbitTarget or attached() then
		return
	end
	local troot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	local hrp = getRoot()
	if not (troot and hrp) then
		return -- target or you is respawning; keep trying
	end
	hrp.CFrame = troot.CFrame * CFrame.new(0, 0, 3)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end)

----------------------------------------------------------------------
-- SHOTGUN  (teleport to the closest shotgun pickup, Prison Life map)
--   Scans the Workspace for anything named like a shotgun (Remington 870,
--   Shotgun, ...) that is NOT being held / carried by a player, picks the
--   closest one to you and teleports you next to it.
----------------------------------------------------------------------
local SHOTGUN_WORDS = { "remington", "shotgun", "870" }

local function isShotgunName(name)
	local l = name:lower()
	for _, w in ipairs(SHOTGUN_WORDS) do
		if l:find(w, 1, true) then
			return true
		end
	end
	return false
end

-- true if the object belongs to a player (character, backpack) rather than the map
local function ownedByPlayer(inst)
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character and inst:IsDescendantOf(plr.Character) then
			return true
		end
		if inst:IsDescendantOf(plr) then
			return true
		end
	end
	return false
end

local function shotgunPosition(inst)
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Tool") then
		local h = inst:FindFirstChild("Handle")
		if h and h:IsA("BasePart") then
			return h.Position
		end
		local p = inst:FindFirstChildWhichIsA("BasePart", true)
		return p and p.Position
	elseif inst:IsA("Model") then
		local ok, cf = pcall(inst.GetPivot, inst)
		if ok then
			return cf.Position
		end
	end
	return nil
end

local function findClosestShotgun()
	local hrp = getRoot()
	if not hrp then
		return nil
	end
	local matched = {}
	local best, bestDist, bestPos = nil, math.huge, nil
	for _, d in ipairs(Workspace:GetDescendants()) do
		if (d:IsA("Model") or d:IsA("Tool") or d:IsA("BasePart")) and isShotgunName(d.Name) then
			-- skip pieces of an object we already matched (e.g. parts inside the shotgun model)
			local skip = false
			local a = d.Parent
			while a and a ~= Workspace do
				if matched[a] then
					skip = true
					break
				end
				a = a.Parent
			end
			if not skip then
				matched[d] = true
				if not ownedByPlayer(d) then
					local pos = shotgunPosition(d)
					if pos then
						local dist = (pos - hrp.Position).Magnitude
						if dist < bestDist then
							best, bestDist, bestPos = d, dist, pos
						end
					end
				end
			end
		end
	end
	return best, bestPos, bestDist
end

local function gotoShotgun()
	local hrp = getRoot()
	if not hrp then
		Notify("Shotgun", "Your character isn't loaded yet.", 3)
		return
	end
	local inst, pos, dist = findClosestShotgun()
	if not inst then
		Notify("Shotgun", "No shotgun found on the map right now.", 3)
		return
	end
	-- let go of anything that is holding you to someone else first
	stopOrbit(true)
	stopHeadsit(true)
	stopBackpack(true)
	hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	Notify("Shotgun", ("Teleported to %s (%d studs away)"):format(inst.Name, math.floor(dist)), 3)
end

----------------------------------------------------------------------
-- GUN MODS  (Prison Life style guns: no cooldown / no spread)
--   Looks through the Tools you are holding / carrying and edits their
--   settings ON YOUR CLIENT: ModuleScripts named GunStates / Settings /
--   Config..., Number/Int/Bool values, and attributes. Anything whose name
--   looks like fire rate / cooldown / spread / reload is changed, and put
--   back exactly as it was when you turn the option off.
--   If your server checks fire rate or applies spread itself, add an owner
--   bypass there too (see the note I gave you with this script).
----------------------------------------------------------------------
local gunSaved = setmetatable({}, { __mode = "k" }) -- container -> { [key] = { orig, kind, set } }
local gunBusy = false

local GUN_MODULES = {
	gunstates = true, gunsettings = true, weaponstats = true, weaponsettings = true,
	settings = true, config = true, configuration = true, stats = true,
}
local GUN_CD_WORDS = { "firerate", "fire_rate", "firedelay", "fire_delay", "shotdelay", "shootdelay", "cooldown", "firecooldown" }

local function gunKindOn(kind)
	if not State.GunMods then
		return false
	end
	if kind == "spread" then
		return State.GunNoSpread
	elseif kind == "cooldown" then
		return State.GunNoCooldown
	elseif kind == "reload" then
		return State.GunNoReload
	elseif kind == "auto" then
		return State.GunAuto
	end
	return false
end

-- Decides what (if anything) a setting called `name` with value `v` is
local function gunKind(name, v)
	local l = name:lower()
	if type(v) == "boolean" then
		if (l == "autofire" or l == "auto_fire") and gunKindOn("auto") then
			return "auto"
		end
		return nil
	end
	if type(v) ~= "number" then
		return nil
	end
	if l:find("spread", 1, true) and gunKindOn("spread") then
		return "spread"
	end
	if gunKindOn("cooldown") then
		for _, w in ipairs(GUN_CD_WORDS) do
			if l:find(w, 1, true) then
				return "cooldown"
			end
		end
	end
	if gunKindOn("reload") and l:find("reload", 1, true) and not l:find("ammo", 1, true) then
		return "reload"
	end
	return nil
end

local function gunWanted(kind)
	if kind == "cooldown" then
		return State.GunDelay
	elseif kind == "auto" then
		return true
	end
	return 0 -- spread / reload
end

local function gunPatch(container, key, value, kind, setFn)
	local saved = gunSaved[container]
	if not saved then
		saved = {}
		gunSaved[container] = saved
	end
	if saved[key] == nil then
		saved[key] = { orig = value, kind = kind, set = setFn }
	end
	local want = gunWanted(kind)
	if value ~= want then
		pcall(setFn, want)
	end
end

local function gunScanTable(t, depth)
	for k, v in pairs(t) do
		if type(k) == "string" then
			local tv = type(v)
			if tv == "number" or tv == "boolean" then
				local kind = gunKind(k, v)
				if kind then
					gunPatch(t, k, v, kind, function(x)
						t[k] = x
					end)
				end
			elseif tv == "table" and depth < 2 then
				gunScanTable(v, depth + 1)
			end
		end
	end
end

local function gunScanTool(tool)
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("ModuleScript") then
			if GUN_MODULES[d.Name:lower()] then
				local ok, res = pcall(require, d)
				if ok and type(res) == "table" then
					gunScanTable(res, 0)
				end
			end
		elseif d:IsA("NumberValue") or d:IsA("IntValue") or d:IsA("BoolValue") then
			local kind = gunKind(d.Name, d.Value)
			if kind then
				gunPatch(d, "Value", d.Value, kind, function(x)
					d.Value = x
				end)
			end
		end
	end
	for name, v in pairs(tool:GetAttributes()) do
		local kind = gunKind(name, v)
		if kind then
			gunPatch(tool, "@" .. name, v, kind, function(x)
				tool:SetAttribute(name, x)
			end)
		end
	end
end

local function gunScanAll()
	if gunBusy then
		return
	end
	gunBusy = true
	pcall(function()
		local char = LocalPlayer.Character
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		if char then
			for _, t in ipairs(char:GetChildren()) do
				if t:IsA("Tool") then
					gunScanTool(t)
				end
			end
		end
		if bp then
			for _, t in ipairs(bp:GetChildren()) do
				if t:IsA("Tool") then
					gunScanTool(t)
				end
			end
		end
	end)
	gunBusy = false
end

-- Puts settings back. onlyDisabled = only the kinds you have switched off.
local function gunRestore(onlyDisabled)
	for _, saved in pairs(gunSaved) do
		for key, e in pairs(saved) do
			if not onlyDisabled or not gunKindOn(e.kind) then
				pcall(e.set, e.orig)
				saved[key] = nil
			end
		end
	end
end

local gunTimer = 0
RunService.Heartbeat:Connect(function(dt)
	gunTimer += dt
	if gunTimer < 0.25 then
		return
	end
	gunTimer = 0
	if State.GunMods then
		gunRestore(true) -- undo any option you just switched off
		task.spawn(gunScanAll)
	end
end)

local function setGunMods(v)
	if v == nil then
		v = not State.GunMods
	end
	State.GunMods = v
	if not v then
		gunRestore(false)
	end
	if Sync.GunMods then
		Sync.GunMods(v)
	end
	Notify("Gun Mods", v and "Enabled (hold or carry a gun)" or "Disabled (guns restored)", 2.5)
end

----------------------------------------------------------------------
-- AIMBOT (hold-to-aim camera assist; FOV circle around the cursor)
----------------------------------------------------------------------
local function setAimbot(v)
	if v == nil then
		v = not State.Aimbot
	end
	State.Aimbot = v
	if Sync.Aimbot then
		Sync.Aimbot(v)
	end
	Notify("Aimbot", v and (State.AimHold and "Enabled (hold your aim key)" or "Enabled (always on)") or "Disabled", 2.5)
end

local function getAimTarget(cam)
	local mouse = UIS:GetMouseLocation()
	local best, bestDist = nil, State.AimFOV
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { LocalPlayer.Character }

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local char = plr.Character
			local hum = char:FindFirstChildOfClass("Humanoid")
			local part = (State.AimHead and char:FindFirstChild("Head")) or char:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and part then
				if not (State.AimTeam and plr.Team ~= nil and plr.Team == LocalPlayer.Team) then
					local sp, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen then
						local dist = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
						if dist < bestDist then
							local visible = true
							if State.AimWall then
								local res = Workspace:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, rp)
								visible = (res == nil) or res.Instance:IsDescendantOf(char)
							end
							if visible then
								best, bestDist = part, dist
							end
						end
					end
				end
			end
		end
	end
	return best
end

----------------------------------------------------------------------
-- UI  (module cards + icon rail, dark navy with coral accents)
----------------------------------------------------------------------
-- LIGHTER TEXT: Text is pure white, Sub (descriptions, captions, placeholders,
-- unselected options) is a bright soft white instead of the old muted gray.
local Theme = {
	Bg = Color3.fromRGB(11, 12, 21),
	Panel = Color3.fromRGB(16, 17, 29),
	Elem = Color3.fromRGB(22, 23, 38),
	Stroke = Color3.fromRGB(46, 47, 68),
	StrokeOn = Color3.fromRGB(150, 84, 70),
	Text = Color3.fromRGB(255, 255, 255),
	Sub = Color3.fromRGB(255, 255, 255),
	Accent = Color3.fromRGB(255, 122, 89),
	AccentText = Color3.fromRGB(255, 255, 255),
	Off = Color3.fromRGB(48, 49, 70),
	KnobOff = Color3.fromRGB(190, 192, 210),
}

local function new(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function stroke(color, thickness)
	return new("UIStroke", { Color = color or Theme.Stroke, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- Faded gradient fill (frame colour becomes white so the gradient shows true).
local function fade(frame, c0, c1, rotation, endTransparency)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	return new("UIGradient", {
		Color = ColorSequence.new(c0, c1),
		Rotation = rotation or 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, endTransparency or 0),
		}),
		Parent = frame,
	})
end

local function tween(inst, props, t, style)
	TweenService:Create(inst, TweenInfo.new(t or 0.15, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local order = 0
local function nextOrder()
	order += 1
	return order
end

local Gui = new("ScreenGui", {
	Name = "OwnerAdminUI", ResetOnSpawn = false, DisplayOrder = 100,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
})

local Overlay = new("ScreenGui", {
	Name = "OwnerAdminOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 99, Parent = PlayerGui,
})

local FOVCircle = new("Frame", {
	Name = "FOV", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
	Size = UDim2.fromOffset(300, 300), Visible = false, Parent = Overlay,
}, { corner(1000), stroke(Theme.Accent, 1.5) })
FOVCircle:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)

local baseScale = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X < 760) and 0.65 or 1

local Main = new("Frame", {
	Name = "Main", Size = UDim2.fromOffset(720, 480), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.Bg, BorderSizePixel = 0, Parent = Gui,
}, { corner(16), stroke(Theme.Stroke, 1) })
fade(Main, Color3.fromRGB(24, 25, 42), Color3.fromRGB(8, 9, 16), 60, 0.02)
local Scale = new("UIScale", { Scale = baseScale, Parent = Main })

-- Icon rail (left) ---------------------------------------------------------
local Rail = new("Frame", {
	Position = UDim2.fromOffset(10, 10), Size = UDim2.new(0, 68, 1, -20),
	BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = Main,
}, { corner(14), stroke(Theme.Stroke) })
fade(Rail, Color3.fromRGB(28, 28, 46), Color3.fromRGB(12, 13, 22), 90, 0.05)

new("Frame", { -- logo
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Parent = Rail,
}, {
	corner(11),
	new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "O", Font = Enum.Font.GothamBlack,
		TextSize = 20, TextColor3 = Theme.AccentText,
	}),
})

local TabList = new("Frame", {
	Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 1, -128), BackgroundTransparency = 1, Parent = Rail,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

local Avatar = new("ImageLabel", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(36, 36),
	BackgroundColor3 = Theme.Elem, BorderSizePixel = 0, Image = "", Parent = Rail,
}, { corner(18), stroke(Theme.Accent, 1.5) })
task.spawn(function()
	local ok, img = pcall(Players.GetUserThumbnailAsync, Players, LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	if ok and img then
		Avatar.Image = img
	end
end)

-- Top bar -----------------------------------------------------------------
local Top = new("Frame", {
	Position = UDim2.fromOffset(88, 10), Size = UDim2.new(1, -98, 0, 40), BackgroundTransparency = 1, Parent = Main,
})
new("TextLabel", {
	Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0.6, 0, 0, 22), BackgroundTransparency = 1,
	Text = "Owner Panel", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Theme.Text,
	TextXAlignment = Enum.TextXAlignment.Left, Parent = Top,
})
new("TextLabel", {
	Position = UDim2.fromOffset(4, 22), Size = UDim2.new(0.6, 0, 0, 16), BackgroundTransparency = 1,
	Text = "by " .. LocalPlayer.DisplayName, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Sub,
	TextXAlignment = Enum.TextXAlignment.Left, Parent = Top,
})

local function topButton(text, xOff)
	return new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0), Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Theme.Elem, Text = text, Font = Enum.Font.GothamBold, TextSize = 13,
		TextColor3 = Theme.Sub, AutoButtonColor = false, Parent = Top,
	}, { corner(8), stroke(Theme.Stroke) })
end
local CloseBtn = topButton("X", 0)
local MinBtn = topButton("-", -36)

-- Dragging (by top bar)
do
	local dragging, dragStart, startPos
	Top.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, Main.Position
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local Content = new("Frame", {
	Position = UDim2.fromOffset(88, 58), Size = UDim2.new(1, -98, 1, -68), BackgroundTransparency = 1, Parent = Main,
})

-- Pages (two-column module layout) + rail tabs ----------------------------------
local Pages, TabButtons, PageCols = {}, {}, {}

local function createPage(name)
	local page = new("ScrollingFrame", {
		Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false, Parent = Content,
	})
	new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = page })
	local cols = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = page,
	}, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local function column(orderIdx)
		return new("Frame", {
			Size = UDim2.new(0.5, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			LayoutOrder = orderIdx, Parent = cols,
		}, {
			new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
		})
	end
	PageCols[page] = { left = column(1), right = column(2), n = 0 }
	Pages[name] = page
	return page
end

local function selectTab(name)
	for n, p in pairs(Pages) do
		p.Visible = (n == name)
	end
	for n, t in pairs(TabButtons) do
		local on = (n == name)
		tween(t.btn, { BackgroundTransparency = on and 0.15 or 1 })
		tween(t.bar, { BackgroundTransparency = on and 0 or 1 })
		t.glyph.TextColor3 = on and Theme.Accent or Theme.Sub
		t.caption.TextColor3 = on and Theme.Text or Theme.Sub
	end
end

local function createTab(name, glyph)
	local b = new("TextButton", {
		Size = UDim2.new(1, -12, 0, 50), BackgroundColor3 = Theme.Elem, BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false, LayoutOrder = nextOrder(), Parent = TabList,
	}, { corner(10) })
	local bar = new("Frame", {
		Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(3, 26), BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 1, BorderSizePixel = 0, Parent = b,
	}, { corner(2) })
	local g = new("TextLabel", {
		Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = glyph,
		Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = Theme.Sub, Parent = b,
	})
	local cap = new("TextLabel", {
		Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = name,
		Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.Sub, Parent = b,
	})
	TabButtons[name] = { btn = b, bar = bar, glyph = g, caption = cap }
	b.Activated:Connect(function()
		selectTab(name)
	end)
	return createPage(name)
end

-- Keybind badges -----------------------------------------------------------------------
local listening -- { key = "Fly" }
local BindUpdaters = {}

local function bindShort(b)
	if not b then
		return "-"
	end
	local n = b.Name
	local map = {
		RightControl = "RCtrl", LeftControl = "LCtrl", RightShift = "RShift", LeftShift = "LShift",
		MouseButton2 = "M2", MouseButton3 = "M3", RightAlt = "RAlt", LeftAlt = "LAlt", Space = "Space",
	}
	if map[n] then
		return map[n]
	end
	if #n > 5 then
		return n:sub(1, 5)
	end
	return n
end

local function bindName(b)
	return bindShort(b)
end

local function refreshBind(key)
	for _, fn in ipairs(BindUpdaters[key] or {}) do
		fn()
	end
end

local function BindBadge(parent, key)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.Bg,
		Text = bindShort(Binds[key]), Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.Accent,
		AutoButtonColor = false, LayoutOrder = 1, Parent = parent,
	}, {
		corner(6), stroke(Theme.Stroke),
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	BindUpdaters[key] = BindUpdaters[key] or {}
	table.insert(BindUpdaters[key], function()
		b.Text = bindShort(Binds[key])
		b.BackgroundColor3 = Theme.Bg
		b.TextColor3 = Theme.Accent
	end)
	b.Activated:Connect(function()
		if listening then
			refreshBind(listening.key)
		end
		listening = { key = key }
		b.Text = "..."
		b.BackgroundColor3 = Theme.Accent
		b.TextColor3 = Theme.AccentText
	end)
	return b
end

-- Row widgets (parented to a module body) -----------------------------------------------
local function fmt(v)
	return tostring(math.floor(v * 100 + 0.5) / 100)
end

local function Switch(parent, key, onChange)
	local sw = new("Frame", {
		Size = UDim2.fromOffset(38, 20), BackgroundColor3 = Theme.Off, LayoutOrder = 2, Parent = parent,
	}, { corner(10) })
	local knob = new("Frame", {
		Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Theme.KnobOff, Parent = sw,
	}, { corner(7) })
	local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = sw })
	local value = false
	Sync[key] = function(v)
		value = v and true or false
		tween(sw, { BackgroundColor3 = value and Theme.Accent or Theme.Off })
		tween(knob, {
			Position = value and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
			BackgroundColor3 = value and Theme.AccentText or Theme.KnobOff,
		})
	end
	Sync[key](State[key] == true)
	btn.Activated:Connect(function()
		onChange(not value)
	end)
end

local function AddCheck(body, name, key, onChange)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = body })
	new("TextLabel", {
		Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = name, Font = Enum.Font.GothamMedium,
		TextSize = 12, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
	})
	local box = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(20, 20),
		BackgroundColor3 = Theme.Bg, Parent = row,
	}, { corner(6) })
	local st = stroke(Theme.Stroke)
	st.Parent = box
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = Theme.Accent, BackgroundTransparency = 1, Parent = box,
	}, { corner(4) })
	local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", Parent = row })
	local value = false
	Sync[key] = function(v)
		value = v and true or false
		tween(dot, { BackgroundTransparency = value and 0 or 1 })
		tween(st, { Color = value and Theme.Accent or Theme.Stroke })
	end
	Sync[key](State[key] == true)
	btn.Activated:Connect(function()
		onChange(not value)
	end)
end

local function AddSlider(body, name, key, min, max, step, onChange)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = body })
	new("TextLabel", {
		Size = UDim2.new(1, -64, 0, 18), BackgroundTransparency = 1, Text = name, Font = Enum.Font.GothamMedium,
		TextSize = 12, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
	})
	local box = new("TextBox", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(60, 18),
		BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = false, Parent = row,
	})
	local track = new("Frame", {
		Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Theme.Off,
		BorderSizePixel = 0, Parent = row,
	}, { corner(2) })
	local fill = new("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Parent = track,
	}, { corner(2) })
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Color3.new(1, 1, 1), Parent = track,
	}, { corner(6) })
	local hit = new("TextButton", {
		Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "", Parent = row,
	})

	local function visual(v)
		local rel = math.clamp((v - min) / (max - min), 0, 1)
		fill.Size = UDim2.fromScale(rel, 1)
		knob.Position = UDim2.fromScale(rel, 0.5)
		if not box:IsFocused() then
			box.Text = fmt(v)
		end
	end
	Sync[key] = visual
	visual(State[key])

	local function commit(v)
		v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
		visual(v)
		onChange(v)
	end

	local dragging = false
	local function setFromX(x)
		local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		commit(min + (max - min) * rel)
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(i.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFromX(i.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n then
			commit(n)
		end
		box.Text = fmt(State[key])
	end)
end

local function AddDropdown(body, name, key, options, onChange)
	local wrap = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		LayoutOrder = nextOrder(), Parent = body,
	}, { new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = name, Font = Enum.Font.GothamMedium,
		TextSize = 12, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = wrap,
	})
	local chip = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Theme.Bg, Text = "", AutoButtonColor = false,
		LayoutOrder = 2, Parent = wrap,
	}, { corner(8), stroke(Theme.Stroke) })
	local chipText = new("TextLabel", {
		Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = "",
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, Parent = chip,
	})
	local caret = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(14, 30),
		BackgroundTransparency = 1, Text = "v", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.Sub, Parent = chip,
	})
	local list = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.Bg,
		Visible = false, LayoutOrder = 3, Parent = wrap,
	}, { corner(8), stroke(Theme.Stroke), new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local optBtns = {}
	for i, opt in ipairs(options) do
		local b = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
			LayoutOrder = i, Parent = list,
		})
		local lbl = new("TextLabel", {
			Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = opt,
			Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Sub, TextXAlignment = Enum.TextXAlignment.Left, Parent = b,
		})
		local dot = new("Frame", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(6, 6),
			BackgroundColor3 = Theme.Accent, BackgroundTransparency = 1, Parent = b,
		}, { corner(3) })
		optBtns[opt] = { label = lbl, dot = dot }
		b.Activated:Connect(function()
			onChange(opt)
			list.Visible = false
			caret.Text = "v"
		end)
	end
	Sync[key] = function(v)
		chipText.Text = tostring(v)
		for opt, o in pairs(optBtns) do
			local sel = (opt == v)
			o.label.TextColor3 = sel and Theme.Accent or Theme.Sub
			o.dot.BackgroundTransparency = sel and 0 or 1
		end
	end
	Sync[key](State[key])
	chip.Activated:Connect(function()
		list.Visible = not list.Visible
		caret.Text = list.Visible and "^" or "v"
	end)
end

local function AddInput(body, name, placeholder)
	local wrap = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		LayoutOrder = nextOrder(), Parent = body,
	}, { new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }) })
	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = name, Font = Enum.Font.GothamMedium,
		TextSize = 12, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Parent = wrap,
	})
	return new("TextBox", {
		Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Theme.Bg, Text = "", PlaceholderText = placeholder,
		PlaceholderColor3 = Theme.Sub, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, LayoutOrder = 2, Parent = wrap,
	}, { corner(8), stroke(Theme.Stroke), new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

local function AddButton(body, text, callback)
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Theme.Accent, Text = text, Font = Enum.Font.GothamBold,
		TextSize = 12, TextColor3 = Theme.AccentText, AutoButtonColor = false, LayoutOrder = nextOrder(), Parent = body,
	}, { corner(8) })
	b.Activated:Connect(callback)
	return b
end

local function AddText(body, text, richText, font)
	return new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text,
		RichText = richText or false, Font = font or Enum.Font.Gotham, TextSize = 13, TextColor3 = Theme.Sub,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = nextOrder(), Parent = body,
	})
end

local function AddKeybind(body, name, key)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = body })
	new("TextLabel", {
		Size = UDim2.new(1, -70, 1, 0), BackgroundTransparency = 1, Text = name, Font = Enum.Font.GothamMedium,
		TextSize = 12, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = row,
	})
	local b = BindBadge(row, key)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, 0, 0.5, 0)
end

-- Module card: header (title + keybind badge + toggle) with its settings underneath ---------
local function Module(page, title, opts)
	opts = opts or {}
	local cols = PageCols[page]
	cols.n += 1
	local col = (cols.n % 2 == 1) and cols.left or cols.right

	local card = new("CanvasGroup", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.Elem,
		BorderSizePixel = 0, LayoutOrder = cols.n, Parent = col,
	}, { corner(12), new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local st = stroke(Theme.Stroke, 1)
	st.Parent = card
	card.BackgroundColor3 = Color3.fromRGB(26, 25, 40) -- solid: a UIGradient on a CanvasGroup tints all the text inside it

	local header = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card })
	new("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.5, 0, 1, 0), BackgroundTransparency = 1, Text = title,
		Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, Parent = header,
	})
	local right = new("Frame", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = header,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		}),
	})
	if opts.bind then
		BindBadge(right, opts.bind)
	end
	if opts.toggle then
		Switch(right, opts.toggle, opts.onToggle)
		local base = Sync[opts.toggle]
		local function applyOn(on)
			-- keep text readable even when the module is off (was 0.4 = very faded)
			card.GroupTransparency = 0 -- never dim the text
			tween(st, { Color = on and Theme.StrokeOn or Theme.Stroke }, 0.2)
		end
		Sync[opts.toggle] = function(v)
			base(v)
			applyOn(v and true or false)
		end
		applyOn(State[opts.toggle] == true)
	end

	local body = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		LayoutOrder = 2, Parent = card,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingTop = UDim.new(0, 2) }),
	})

	local m = {}
	m.Check = function(name, key, onChange)
		AddCheck(body, name, key, onChange or function(v)
			State[key] = v
			Sync[key](v)
		end)
	end
	m.Slider = function(name, key, min, max, step, onChange)
		AddSlider(body, name, key, min, max, step, onChange or function(v)
			State[key] = v
		end)
	end
	m.Dropdown = function(name, key, options, onChange)
		AddDropdown(body, name, key, options, onChange)
	end
	m.Input = function(name, placeholder)
		return AddInput(body, name, placeholder)
	end
	m.Button = function(text, callback)
		return AddButton(body, text, callback)
	end
	m.Text = function(text, richText, font)
		return AddText(body, text, richText, font)
	end
	m.Keybind = function(name, key)
		AddKeybind(body, name, key)
	end
	return m
end

-- Notifications (toasts with progress bar) ---------------------------------------------------
local NotifHolder = new("Frame", {
	AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(290, 420),
	BackgroundTransparency = 1, Parent = Gui,
})
new("UIListLayout", {
	Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom,
	HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder, Parent = NotifHolder,
})

Notify = function(title, text, dur)
	dur = dur or 2.5
	local wrap = new("Frame", {
		Size = UDim2.fromOffset(272, 68), BackgroundTransparency = 1, LayoutOrder = nextOrder(), Parent = NotifHolder,
	})
	local card = new("Frame", {
		Position = UDim2.fromOffset(310, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0, Parent = wrap,
	}, { corner(12), stroke(Theme.StrokeOn) })
	fade(card, Color3.fromRGB(34, 28, 38), Color3.fromRGB(14, 15, 26), 0, 0)
	new("Frame", {
		Position = UDim2.fromOffset(12, 16), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = card,
	}, {
		corner(15),
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
		}, { corner(4) }),
	})
	new("TextLabel", {
		Position = UDim2.fromOffset(52, 8), Size = UDim2.new(1, -62, 0, 18), BackgroundTransparency = 1,
		Text = title, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Parent = card,
	})
	new("TextLabel", {
		Position = UDim2.fromOffset(52, 26), Size = UDim2.new(1, -62, 0, 32), BackgroundTransparency = 1,
		Text = text, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Sub, TextWrapped = true,
		TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Parent = card,
	})
	local bar = new("Frame", {
		Position = UDim2.new(0, 12, 1, -5), Size = UDim2.new(1, -24, 0, 2), BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0, Parent = card,
	}, { corner(1) })
	tween(card, { Position = UDim2.fromOffset(0, 0) }, 0.25)
	tween(bar, { Size = UDim2.new(0, 0, 0, 2) }, dur, Enum.EasingStyle.Linear)
	task.delay(dur, function()
		tween(card, { Position = UDim2.fromOffset(310, 0) }, 0.25)
		task.wait(0.3)
		wrap:Destroy()
	end)
end

-- Open button (shown when the window is hidden) + menu show/hide -----------------------------
local OpenBtn = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(160, 36),
	BackgroundColor3 = Theme.Panel, Text = "=  Owner Panel", Font = Enum.Font.GothamMedium, TextSize = 13,
	TextColor3 = Theme.Text, AutoButtonColor = false, Visible = false, Parent = Gui,
}, { corner(18), stroke(Theme.StrokeOn) })

local function setMenu(v)
	if v == nil then
		v = not Main.Visible
	end
	if v then
		OpenBtn.Visible = false
		Main.Visible = true
		Scale.Scale = baseScale * 0.92
		tween(Scale, { Scale = baseScale }, 0.18)
	else
		tween(Scale, { Scale = baseScale * 0.92 }, 0.12)
		task.delay(0.12, function()
			Main.Visible = false
			OpenBtn.Visible = true
		end)
	end
end
OpenBtn.Activated:Connect(function()
	setMenu(true)
end)

-- Dialog (confirmation) ---------------------------------------------------------------------
local function Dialog(title, content, buttons)
	local shade = new("TextButton", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 50, Parent = Main,
	}, { corner(16) })
	local box = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(350, 160),
		BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, ZIndex = 51, Parent = shade,
	}, { corner(12), stroke(Theme.StrokeOn) })
	fade(box, Color3.fromRGB(34, 28, 38), Color3.fromRGB(14, 15, 26), 90, 0)
	new("TextLabel", {
		Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 22), BackgroundTransparency = 1, Text = title,
		Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 52, Parent = box,
	})
	new("TextLabel", {
		Position = UDim2.fromOffset(18, 42), Size = UDim2.new(1, -36, 0, 62), BackgroundTransparency = 1, Text = content,
		Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Sub, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 52, Parent = box,
	})
	for i, b in ipairs(buttons) do
		local primary = b[3]
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16 - (#buttons - i) * 100, 1, -14),
			Size = UDim2.fromOffset(90, 32), BackgroundColor3 = primary and Theme.Accent or Theme.Elem,
			Text = b[1], Font = Enum.Font.GothamBold, TextSize = 12,
			TextColor3 = primary and Theme.AccentText or Theme.Text, AutoButtonColor = false, ZIndex = 52, Parent = box,
		}, { corner(8) })
		btn.Activated:Connect(function()
			shade:Destroy()
			if b[2] then
				b[2]()
			end
		end)
	end
end

MinBtn.Activated:Connect(function()
	setMenu(false)
end)
CloseBtn.Activated:Connect(function()
	Dialog("Hide panel?", "The panel will be hidden. Reopen it with the Open button at the top of the screen or your Menu keybind (Right Shift by default).", {
		{ "Cancel" },
		{ "Hide", function() setMenu(false) end, true },
	})
end)

-- Pages ------------------------------------------------------------------------------------------
local PageMain = createTab("Main", "*")
local PageCombat = createTab("Combat", "%")
local PageUtil = createTab("Utility", "+")
local PagePlayers = createTab("Players", "@")
local PageConfig = createTab("Config", "#")
local PageCmds = createTab("Cmds", ">")

-- MAIN ---------------------------------------------------------------
do
	local m = Module(PageMain, "Fly", { toggle = "Fly", onToggle = setFly, bind = "Fly" })
	m.Slider("Fly speed", "FlySpeed", 5, 1000, 0.1)

	m = Module(PageMain, "Speed", { toggle = "Speed", onToggle = setSpeed, bind = "Speed" })
	m.Slider("Walk speed", "WalkSpeed", 1, 500, 0.1)

	m = Module(PageMain, "Noclip", { toggle = "Noclip", onToggle = setNoclip, bind = "Noclip" })
	m.Dropdown("Mode", "NoclipMode", { "Normal", "Ghost" }, function(v)
		State.NoclipMode = v
		Sync.NoclipMode(v)
		Notify("Noclip mode", v, 2)
	end)
	m.Text("Normal phases through walls. Ghost anchors you and free-moves (uses Fly speed).")

	m = Module(PageMain, "Inf Jump", { toggle = "InfJump", onToggle = setInfJump, bind = "InfJump" })
	m.Text("Jump again in mid-air as many times as you want.")

	m = Module(PageMain, "Gun Mods", { toggle = "GunMods", onToggle = setGunMods, bind = "GunMods" })
	m.Check("No cooldown (fire rate)", "GunNoCooldown")
	m.Slider("Shot delay (0 = none)", "GunDelay", 0, 0.3, 0.01)
	m.Check("No spread", "GunNoSpread")
	m.Check("Instant reload", "GunNoReload")
	m.Check("Force auto-fire", "GunAuto")
	m.Text("Edits the settings of guns you hold or carry (your client). Turn it off to restore them.")
end

-- COMBAT  (ESP + Aimbot) ---------------------------------------------
do
	local m = Module(PageCombat, "ESP", { toggle = "ESP", onToggle = setESP, bind = "ESP" })
	m.Text("Highlights players with name, distance and health.")

	m = Module(PageCombat, "Aimbot", { toggle = "Aimbot", onToggle = setAimbot, bind = "Aimbot" })
	m.Slider("FOV radius", "AimFOV", 30, 600, 5)
	m.Slider("Smoothness (lower = smoother)", "AimSmooth", 0.02, 2, 0.01)
	m.Check("Hold key to aim", "AimHold")
	m.Check("Target head", "AimHead")
	m.Check("Team check", "AimTeam")
	m.Check("Wall check", "AimWall")
	m.Check("Show FOV circle", "AimShowFOV")
	m.Keybind("Aim key (hold)", "AimHold")

	m = Module(PageCombat, "Shotgun", { bind = "Shotgun" })
	m.Button("Go to closest shotgun", gotoShotgun)
	m.Text("Teleports you to the closest shotgun pickup on the map. Command: >_Shotgun")
end

-- UTILITY  (Invisibility, Orbit, Freecam) --------------------------
do
	local m = Module(PageUtil, "Invisibility", { toggle = "Invis", onToggle = setInvis, bind = "Invis" })
	m.Text("Other players can't see you, but you keep your real character, so you can still shoot. Needs the OwnerInvisServer script in ServerScriptService (without it, it falls back to Infinite Yield's clone method). You see yourself at 50%.")

	m = Module(PageUtil, "Orbit", { toggle = "Orbit", onToggle = toggleOrbit, bind = "Orbit" })
	OrbitBox = m.Input("Target player", "Name, press Enter")
	OrbitBox.FocusLost:Connect(function(enter)
		if enter and OrbitBox.Text ~= "" then
			startOrbit(findPlayer(OrbitBox.Text))
		end
	end)
	m.Slider("Orbit speed", "OrbitSpeed", 0.2, 60, 0.1)
	m.Slider("Orbit radius", "OrbitRadius", 1, 80, 1)
	m.Slider("Orbit height", "OrbitHeight", -10, 40, 1)
	m.Check("Pass through walls", "OrbitNoclip")

	m = Module(PageUtil, "Freecam", { toggle = "Freecam", onToggle = setFreecam, bind = "Freecam" })
	m.Slider("Freecam speed", "FreecamSpeed", 2, 500, 1)
	m.Slider("Look sensitivity", "FreecamSens", 0.05, 1, 0.01)
	m.Check("Freeze character", "FreecamLock")
	m.Text("RMB look, WASD move, E/Space up, Q down, Shift = 3x, scroll = speed.")
end

-- PLAYERS  (Headsit + Backpack + Teleport + Bring) -------------------------------------------
do
	local m = Module(PagePlayers, "Headsit", { toggle = "HeadSit", onToggle = toggleHeadsit, bind = "HeadSit" })
	SitBox = m.Input("Target player", "Name, press Enter")
	SitBox.FocusLost:Connect(function(enter)
		if enter and SitBox.Text ~= "" then
			startHeadsit(findPlayer(SitBox.Text))
		end
	end)
	m.Slider("Sit height", "SitHeight", -2, 6, 0.1)
	m.Text("Sit on a player's head. Jump to get off.")

	m = Module(PagePlayers, "Backpack", { toggle = "Backpack", onToggle = toggleBackpack, bind = "Backpack" })
	BackBox = m.Input("Target player", "Name, press Enter")
	BackBox.FocusLost:Connect(function(enter)
		if enter and BackBox.Text ~= "" then
			startBackpack(findPlayer(BackBox.Text))
		end
	end)
	m.Slider("Distance behind", "BackDistance", 0.2, 4, 0.1)
	m.Slider("Height", "BackHeight", -2, 4, 0.1)
	m.Check("Face away from them", "BackFaceAway")
	m.Text("Ride on a player's back. Jump to get off.")

	m = Module(PagePlayers, "Teleport", { bind = "Teleport" })
	TeleportBox = m.Input("Target player", "Name, press Enter")
	TeleportBox.FocusLost:Connect(function(enter)
		if enter and TeleportBox.Text ~= "" then
			local p = findPlayer(TeleportBox.Text)
			if p then
				lastTp = p.Name
				teleportTo(p)
			else
				Notify("Teleport", "No player matching '" .. TeleportBox.Text .. "'", 3)
			end
		end
	end)
	m.Button("Teleport to player", function()
		local p = findPlayer(TeleportBox.Text)
		if p then
			lastTp = p.Name
			teleportTo(p)
		else
			Notify("Teleport", "Type a player name first.", 3)
		end
	end)
	m.Text("Moves you next to that player. Command: >_Teleport=Name")

	local function toggleTpLoop(v)
		if v == nil then
			v = (State.TpLoopTarget == nil)
		end
		if v then
			local p = TpLoopBox and TpLoopBox.Text ~= "" and findPlayer(TpLoopBox.Text) or nil
			if p then
				startTpLoop(p)
			else
				Notify("Teleport loop", "Type a player name first.", 3)
				if Sync.TpLoop then
					Sync.TpLoop(false)
				end
			end
		else
			stopTpLoop()
		end
	end

	m = Module(PagePlayers, "Teleport Loop", { toggle = "TpLoop", onToggle = toggleTpLoop })
	TpLoopBox = m.Input("Target player", "Name, press Enter")
	TpLoopBox.FocusLost:Connect(function(enter)
		if enter and TpLoopBox.Text ~= "" then
			local p = findPlayer(TpLoopBox.Text)
			if p then
				startTpLoop(p)
			else
				Notify("Teleport loop", "No player matching '" .. TpLoopBox.Text .. "'", 3)
			end
		end
	end)
	m.Text("Keeps teleporting you to that player until you switch it off. Command: >_TeleportLoop=Name (=False stops)")

	m = Module(PagePlayers, "Bring", { bind = "Bring" })
	BringBox = m.Input("Target player", "Name, press Enter")
	BringBox.FocusLost:Connect(function(enter)
		if enter and BringBox.Text ~= "" then
			local p = findPlayer(BringBox.Text)
			if p then
				lastBring = p.Name
				bringPlayer(p)
			else
				Notify("Bring", "No player matching '" .. BringBox.Text .. "'", 3)
			end
		end
	end)
	m.Button("Bring player to me", function()
		local p = findPlayer(BringBox.Text)
		if p then
			lastBring = p.Name
			bringPlayer(p)
		else
			Notify("Bring", "Type a player name first.", 3)
		end
	end)
	m.Button("Bring everyone", bringAll)
	m.Text("Moves that player in front of you (needs the server script). Command: >_Bring=Name or >_Bring=all")
end

-- CONFIG -------------------------------------------------------------------
do
	local m = Module(PageConfig, "Keybinds")
	m.Text("Click any badge on a module to rebind it. Esc cancels, Backspace unbinds.")
	m.Keybind("Toggle menu", "Menu")
	m.Keybind("Fly / Freecam up", "FlyUp")
	m.Keybind("Fly / Freecam down", "FlyDown")

	m = Module(PageConfig, "Safety")
	m.Text("Turns every feature off at once.")
	m.Button("Disable everything", function()
		setFly(false)
		setSpeed(false)
		setNoclip(false)
		setInfJump(false)
		setESP(false)
		setAimbot(false)
		setGunMods(false)
		setFreecam(false)
		setInvis(false)
		stopOrbit(true)
		stopHeadsit(true)
		stopBackpack(true)
		stopTpLoop(true)
		Notify("Panic", "All features disabled.", 2.5)
	end)
end

-- COMMANDS -----------------------------------------------------------------
do
	local m = Module(PageCmds, "Command bar")
	local box = m.Input("Run a command", ">_Fly=True")
	box.FocusLost:Connect(function(enter)
		if enter and box.Text ~= "" then
			local t = box.Text
			if t:sub(1, 2) ~= ">_" then
				t = ">_" .. t
			end
			box.Text = ""
			runCommand(t)
		end
	end)
	m.Text("Works with or without the >_ prefix. Chat works too.")

	m = Module(PageCmds, "Reference")
	local c = "#ff7a59"
	local lines = {
		("<font color='%s'>&gt;_Fly=True</font> / False / &lt;speed&gt;"):format(c),
		("<font color='%s'>&gt;_Speed=True</font> / False / &lt;speed&gt;"):format(c),
		("<font color='%s'>&gt;_Noclip=True</font> / False / Ghost / Normal"):format(c),
		("<font color='%s'>&gt;_InfJump=True</font> / False"):format(c),
		("<font color='%s'>&gt;_ESP=True</font> / False"):format(c),
		("<font color='%s'>&gt;_Aimbot=True</font> / False"):format(c),
		("<font color='%s'>&gt;_Guns=True</font> / False"):format(c),
		("<font color='%s'>&gt;_NoSpread=True</font> / False   <font color='%s'>&gt;_NoCooldown=True</font> / False"):format(c, c),
		("<font color='%s'>&gt;_Orbit</font> Name   (<font color='%s'>&gt;_Orbit=False</font>)"):format(c, c),
		("<font color='%s'>&gt;_Headsit</font> Name   (<font color='%s'>&gt;_Unheadsit</font>)"):format(c, c),
		("<font color='%s'>&gt;_Backpack</font> Name   (<font color='%s'>&gt;_Unbackpack</font>)"):format(c, c),
		("<font color='%s'>&gt;_Teleport=Name</font>   (also <font color='%s'>&gt;_TP</font> / <font color='%s'>&gt;_Goto</font>)"):format(c, c, c),
		("<font color='%s'>&gt;_TeleportLoop=Name</font>   (<font color='%s'>&gt;_TeleportLoop=False</font>)"):format(c, c),
		("<font color='%s'>&gt;_Bring=Name</font> / all"):format(c),
		("<font color='%s'>&gt;_Shotgun</font>   (also <font color='%s'>&gt;_SG</font>)"):format(c, c),
		("<font color='%s'>&gt;_Invis=True</font> / False   (<font color='%s'>&gt;_Visible</font>)"):format(c, c),
		("<font color='%s'>&gt;_Freecam=True</font> / False / &lt;speed&gt;"):format(c),
		("<font color='%s'>&gt;_Menu</font>   <font color='%s'>&gt;_Help</font>"):format(c, c),
	}
	m.Text(table.concat(lines, "\n"), true, Enum.Font.Code)
end

selectTab("Main")

----------------------------------------------------------------------
-- COMMAND PARSER
----------------------------------------------------------------------
local function parseValue(arg)
	local l = arg:lower()
	if l == "" then
		return nil -- toggle
	end
	local n = tonumber(l)
	if n then
		return nil, n
	end
	if l == "true" or l == "on" or l == "yes" or l == "enable" then
		return true
	end
	if l == "false" or l == "off" or l == "no" or l == "disable" then
		return false
	end
	return "bad"
end

local Commands = {}

Commands.fly = function(arg)
	local m, n = parseValue(arg)
	if m == "bad" then
		return Notify("Fly", "Use >_Fly=True / False / <speed>", 3)
	end
	if n then
		if n <= 0 then
			setFly(false)
		else
			State.FlySpeed = math.clamp(n, 1, 500)
			Sync.FlySpeed(State.FlySpeed)
			setFly(true)
		end
	else
		setFly(m)
	end
end

Commands.speed = function(arg)
	local m, n = parseValue(arg)
	if m == "bad" then
		return Notify("Speed", "Use >_Speed=True / False / <speed>", 3)
	end
	if n then
		if n <= 0 then
			setSpeed(false)
		else
			State.WalkSpeed = math.clamp(n, 1, 500)
			Sync.WalkSpeed(State.WalkSpeed)
			setSpeed(true)
		end
	else
		setSpeed(m)
	end
end

Commands.noclip = function(arg)
	local l = arg:lower()
	if l == "ghost" or l == "normal" then
		State.NoclipMode = (l == "ghost") and "Ghost" or "Normal"
		Sync.NoclipMode(State.NoclipMode)
		return setNoclip(true)
	end
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("Noclip", "Use >_Noclip=True / False / Ghost / Normal", 3)
	end
	setNoclip(m)
end

Commands.infjump = function(arg)
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("Inf Jump", "Use >_InfJump=True / False", 3)
	end
	setInfJump(m)
end
Commands.ij = Commands.infjump
Commands.infinitejump = Commands.infjump

Commands.esp = function(arg)
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("ESP", "Use >_ESP=True / False", 3)
	end
	setESP(m)
end

Commands.aimbot = function(arg)
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("Aimbot", "Use >_Aimbot=True / False", 3)
	end
	setAimbot(m)
end

Commands.guns = function(arg)
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("Gun Mods", "Use >_Guns=True / False", 3)
	end
	setGunMods(m)
end
Commands.gunmods = Commands.guns
Commands.gun = Commands.guns

Commands.nospread = function(arg)
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("Gun Mods", "Use >_NoSpread=True / False", 3)
	end
	if m == nil then
		m = not State.GunNoSpread
	end
	State.GunNoSpread = m
	Sync.GunNoSpread(m)
	if m and not State.GunMods then
		setGunMods(true)
	else
		Notify("Gun Mods", "No spread " .. (m and "on" or "off"), 2)
	end
end

Commands.nocooldown = function(arg)
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("Gun Mods", "Use >_NoCooldown=True / False", 3)
	end
	if m == nil then
		m = not State.GunNoCooldown
	end
	State.GunNoCooldown = m
	Sync.GunNoCooldown(m)
	if m and not State.GunMods then
		setGunMods(true)
	else
		Notify("Gun Mods", "No cooldown " .. (m and "on" or "off"), 2)
	end
end

Commands.invis = function(arg)
	local m = parseValue(arg)
	if m == "bad" then
		return Notify("Invisibility", "Use >_Invis=True / False", 3)
	end
	setInvis(m)
end
Commands.invisible = Commands.invis

Commands.vis = function()
	setInvis(false)
end
Commands.visible = Commands.vis

Commands.freecam = function(arg)
	local m, n = parseValue(arg)
	if m == "bad" then
		return Notify("Freecam", "Use >_Freecam=True / False / <speed>", 3)
	end
	if n then
		if n <= 0 then
			setFreecam(false)
		else
			State.FreecamSpeed = math.clamp(n, 1, 500)
			Sync.FreecamSpeed(State.FreecamSpeed)
			setFreecam(true)
		end
	else
		setFreecam(m)
	end
end
Commands.fc = Commands.freecam

Commands.orbit = function(arg)
	local l = arg:lower()
	if l == "false" or l == "off" or l == "stop" or l == "no" then
		return stopOrbit()
	end
	if l == "" then
		return toggleOrbit()
	end
	if l == "true" or l == "on" then
		return toggleOrbit(true)
	end
	local plr = findPlayer(arg)
	if plr then
		OrbitBox.Text = plr.Name
		startOrbit(plr)
	else
		Notify("Orbit", "No player matching '" .. arg .. "'", 3)
	end
end

Commands.headsit = function(arg)
	local l = arg:lower()
	if l == "false" or l == "off" or l == "stop" or l == "no" then
		return stopHeadsit()
	end
	if l == "" then
		return toggleHeadsit()
	end
	if l == "true" or l == "on" then
		return toggleHeadsit(true)
	end
	local plr = findPlayer(arg)
	if plr then
		SitBox.Text = plr.Name
		startHeadsit(plr)
	else
		Notify("Headsit", "No player matching '" .. arg .. "'", 3)
	end
end
Commands.hs = Commands.headsit

Commands.unheadsit = function()
	stopHeadsit()
end
Commands.unsit = Commands.unheadsit
Commands.unhs = Commands.unheadsit

Commands.backpack = function(arg)
	local l = arg:lower()
	if l == "false" or l == "off" or l == "stop" or l == "no" then
		return stopBackpack()
	end
	if l == "" then
		return toggleBackpack()
	end
	if l == "true" or l == "on" then
		return toggleBackpack(true)
	end
	local plr = findPlayer(arg)
	if plr then
		BackBox.Text = plr.Name
		startBackpack(plr)
	else
		Notify("Backpack", "No player matching '" .. arg .. "'", 3)
	end
end
Commands.bp = Commands.backpack

Commands.unbackpack = function()
	stopBackpack()
end
Commands.unbp = Commands.unbackpack

-- >_Teleport=Name  (also >_TP=Name, >_Goto=Name)
Commands.teleport = function(arg)
	if arg == "" then
		return Notify("Teleport", "Use >_Teleport=Username", 3)
	end
	local plr = findPlayer(arg)
	if plr then
		TeleportBox.Text = plr.Name
		lastTp = plr.Name
		teleportTo(plr)
	else
		Notify("Teleport", "No player matching '" .. arg .. "'", 3)
	end
end
Commands.tp = Commands.teleport
Commands.goto = Commands.teleport

-- >_Bring=Name   (also >_Bring=all / >_Bring=others)
Commands.bring = function(arg)
	if arg == "" then
		return Notify("Bring", "Use >_Bring=Username (or all)", 3)
	end
	local l = arg:lower()
	if l == "all" or l == "others" then
		return bringAll()
	end
	local plr = findPlayer(arg)
	if plr then
		BringBox.Text = plr.Name
		lastBring = plr.Name
		bringPlayer(plr)
	else
		Notify("Bring", "No player matching '" .. arg .. "'", 3)
	end
end

-- >_TeleportLoop=Name   (also >_TPLoop)   /   >_TeleportLoop=False to stop
Commands.teleportloop = function(arg)
	local l = arg:lower()
	if l == "false" or l == "off" or l == "stop" or l == "no" then
		return stopTpLoop()
	end
	if arg == "" then
		if State.TpLoopTarget then
			return stopTpLoop()
		end
		return Notify("Teleport loop", "Use >_TeleportLoop=Username (or =False to stop)", 3)
	end
	local plr = findPlayer(arg)
	if plr then
		TpLoopBox.Text = plr.Name
		startTpLoop(plr)
	else
		Notify("Teleport loop", "No player matching '" .. arg .. "'", 3)
	end
end
Commands.tploop = Commands.teleportloop
Commands.loopteleport = Commands.teleportloop
Commands.unteleportloop = function()
	stopTpLoop()
end
Commands.untploop = Commands.unteleportloop

-- >_Shotgun  (also >_SG)
Commands.shotgun = function()
	gotoShotgun()
end
Commands.sg = Commands.shotgun

Commands.menu = function()
	setMenu()
end

Commands.help = function()
	setMenu(true)
	selectTab("Cmds")
end

runCommand = function(raw, fromChat)
	local body = raw:gsub("^%s*>_%s*", "")
	local name = body:match("^(%w+)")
	if not name then
		return Notify("Command", "Unknown command. Try >_Help", 3)
	end
	local arg = body:sub(#name + 1)
	arg = arg:gsub("^%s*=?%s*", "")
	arg = arg:gsub("^[%(%[<]+", "")
	arg = arg:gsub("[%)%]>]+$", "")
	arg = arg:gsub("%s+$", "")

	local handler = Commands[name:lower()]
	if handler then
		handler(arg, fromChat)
	else
		Notify("Command", "Unknown command '" .. name .. "'. Try >_Help", 3)
	end
end

----------------------------------------------------------------------
-- INPUT (keybinds + chat)
----------------------------------------------------------------------
local Actions = {
	Menu = function() setMenu() end,
	Fly = function() setFly() end,
	Speed = function() setSpeed() end,
	Noclip = function() setNoclip() end,
	InfJump = function() setInfJump() end,
	ESP = function() setESP() end,
	Orbit = function() toggleOrbit() end,
	HeadSit = function() toggleHeadsit() end,
	Backpack = function() toggleBackpack() end,
	Aimbot = function() setAimbot() end,
	GunMods = function() setGunMods() end,
	Invis = function() setInvis() end,
	Freecam = function() setFreecam() end,
	Teleport = function() tpHotkey() end,
	Bring = function() bringHotkey() end,
	Shotgun = function() gotoShotgun() end,
}

UIS.InputBegan:Connect(function(input, gpe)
	if listening then
		local key = listening.key
		local done = false
		if input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.Escape then
				done = true
			elseif input.KeyCode == Enum.KeyCode.Backspace then
				Binds[key] = false
				done = true
			else
				Binds[key] = input.KeyCode
				done = true
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
			Binds[key] = input.UserInputType
			done = true
		end
		if done then
			listening = nil
			refreshBind(key)
		end
		return
	end

	if gpe or UIS:GetFocusedTextBox() then
		return
	end
	for key, bind in pairs(Binds) do
		local action = Actions[key]
		if action and bind and (input.KeyCode == bind or input.UserInputType == bind) then
			action()
		end
	end
end)

local lastCmd, lastT = "", 0

-- TextChatService escapes special characters in message text (">" becomes "&gt;"),
-- so undo that before checking for the ">_" prefix.
local function unescape(s)
	s = s:gsub("&lt;", "<")
	s = s:gsub("&gt;", ">")
	s = s:gsub("&quot;", '"')
	s = s:gsub("&apos;", "'")
	s = s:gsub("&amp;", "&")
	return s
end

local function handleChat(msg)
	if type(msg) ~= "string" then
		return
	end
	msg = unescape(msg):gsub("^%s+", "")
	if msg:sub(1, 2) ~= ">_" then
		return
	end
	-- several detection paths below can all fire for one message; run it once
	if msg == lastCmd and os.clock() - lastT < 0.4 then
		return
	end
	lastCmd, lastT = msg, os.clock()
	runCommand(msg, true)
end

-- Path 1: legacy chat / Player.Chatted
LocalPlayer.Chatted:Connect(handleChat)

-- Path 2: TextChatService, message being sent by the local user
pcall(function()
	TextChatService.SendingMessage:Connect(function(m)
		handleChat(m.Text)
	end)
end)

-- Path 3: TextChatService, our own message arriving in a channel
task.spawn(function()
	local channels = TextChatService:WaitForChild("TextChannels", 15)
	if not channels then
		return
	end
	local function hook(ch)
		if ch:IsA("TextChannel") then
			ch.MessageReceived:Connect(function(m)
				if m.TextSource and m.TextSource.UserId == LocalPlayer.UserId then
					handleChat(m.Text)
				end
			end)
		end
	end
	for _, ch in ipairs(channels:GetChildren()) do
		hook(ch)
	end
	channels.ChildAdded:Connect(hook)
end)

----------------------------------------------------------------------
-- AIMBOT RENDER STEP
----------------------------------------------------------------------
RunService:BindToRenderStep("OwnerAimbot", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = Workspace.CurrentCamera
	local show = State.Aimbot and State.AimShowFOV
	FOVCircle.Visible = show
	if show then
		local m = UIS:GetMouseLocation()
		FOVCircle.Position = UDim2.fromOffset(m.X, m.Y)
		FOVCircle.Size = UDim2.fromOffset(State.AimFOV * 2, State.AimFOV * 2)
	end
	if not (State.Aimbot and cam) or freecamActive then
		return
	end
	if State.AimHold and not isBindDown(Binds.AimHold) then
		return
	end
	local part = getAimTarget(cam)
	if not part then
		return
	end
	local goal = CFrame.lookAt(cam.CFrame.Position, part.Position)
	local alpha = 1 - (1 - math.clamp(State.AimSmooth, 0.01, 1)) ^ (dt * 60)
	cam.CFrame = cam.CFrame:Lerp(goal, alpha)
end)

----------------------------------------------------------------------
-- RESPAWN HANDLING
----------------------------------------------------------------------
LocalPlayer.CharacterAdded:Connect(function(char)
	if invisSwapping then
		return -- we swapped the character ourselves (invisibility on/off)
	end
	char:WaitForChild("Humanoid")
	char:WaitForChild("HumanoidRootPart")
	origWalk = nil
	flyObjs = nil -- old objects were destroyed with the old character
	flyVel = Vector3.zero
	stuckFrames = 0
	task.wait(0.1)
	if State.Fly then
		startFly()
	end
	refreshStand()
end)

Notify("Owner Panel", "Loaded. " .. bindName(Binds.Menu) .. " toggles the menu.", 3)
print("[OwnerAdmin] Panel ready. Press " .. bindName(Binds.Menu) .. " to hide/show it.")

end -- end of main()

local ok, err = xpcall(main, function(e)
	return tostring(e) .. "\n" .. debug.traceback("", 2)
end)
if not ok then
	showFatal(err)
end
