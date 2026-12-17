local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

----------------------------------------------------------------------
-- SETTINGS
----------------------------------------------------------------------
local KEYS = {
	Aimbot = Enum.KeyCode.E,                       -- toggles the aimbot (single letter, not W A S D)
	ESP = Enum.KeyCode.H,                          -- toggles the ESP
	Menu = Enum.KeyCode.Return,                    -- shows / hides the whole UI (the numpad Enter works too)
	Settings = Enum.KeyCode.K,                     -- opens / closes the aimbot settings panel
	AimHold = Enum.UserInputType.MouseButton2,     -- hold to aim (any key, or MouseButton1 / 2 / 3)
}
local Aim = {
	On = false,
	FOV = 90,       -- radius of the circle around the cursor (pixels)
	Smooth = 0.40,   -- 1 = snap, lower = softer
	Hold = true,     -- true: aim only while the aim key is held. false: always aim while the aimbot is on
	Team = true,     -- ignore your teammates
	Wall = true,     -- only aim at players you can see (not through walls)
	ShowFOV = true,  -- draw the FOV circle
	Head = true,     -- aim at the head (false = torso)
}
local ESPOpt = { On = false, Highlight = true, Text = true }

local ACCENT = Color3.fromRGB(100, 210, 255)
local IDLE = Color3.fromRGB(20, 20, 28)
local TEXT = Color3.fromRGB(236, 238, 248)
local LIT_TEXT = Color3.fromRGB(8, 18, 28)

----------------------------------------------------------------------
-- SETUP
----------------------------------------------------------------------
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	warn("[Keystrokes/ESP/Aimbot] This must be a LocalScript.")
	return
end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
for _, n in ipairs({ "KSAKeystrokes", "KSAOverlay" }) do
	local o = PlayerGui:FindFirstChild(n)
	if o then
		o:Destroy()
	end
end
pcall(function()
	RunService:UnbindFromRenderStep("KSAAimbot")
end)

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

local function tween(inst, props, t)
	TweenService:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local baseScale = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.X < 760) and 0.65 or 1

local Gui = new("ScreenGui", {
	Name = "KSAKeystrokes", ResetOnSpawn = false, DisplayOrder = 100,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
})
-- the FOV circle lives on a gui that ignores the top bar inset, so it lines up with GetMouseLocation()
local Overlay = new("ScreenGui", {
	Name = "KSAOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 99, Parent = PlayerGui,
})

-- the small box on a window: dragging it moves THAT window only
local function makeDraggable(win, handle)
	local drag
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			local c = win.AbsolutePosition + win.AbsoluteSize / 2 - Gui.AbsolutePosition
			drag = { sx = i.Position.X, sy = i.Position.Y, cx = c.X, cy = c.Y }
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local gs = Gui.AbsoluteSize
			win.Position = UDim2.fromOffset(
				math.clamp(drag.cx + i.Position.X - drag.sx, 0, gs.X),
				math.clamp(drag.cy + i.Position.Y - drag.sy, 0, gs.Y)
			)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = nil
		end
	end)
end

local setAimbot, setESP

----------------------------------------------------------------------
-- ROLES (the aimbot prefers a murderer when your game has that role)
----------------------------------------------------------------------
local ROLE_TOOLS = { Murderer = "Knife", Sheriff = "Gun" }
local ROLE_COLORS = { Murderer = true, Sheriff = true, Innocent = true }

local function hasTool(plr, toolName)
	local char = plr.Character
	if char and char:FindFirstChild(toolName) then
		return true
	end
	local backpack = plr:FindFirstChildOfClass("Backpack")
	return backpack ~= nil and backpack:FindFirstChild(toolName) ~= nil
end

local function getRole(plr)
	local attr = plr:GetAttribute("Role")
	if type(attr) == "string" and ROLE_COLORS[attr] then
		return attr
	end
	if hasTool(plr, ROLE_TOOLS.Murderer) then
		return "Murderer"
	end
	if hasTool(plr, ROLE_TOOLS.Sheriff) then
		return "Sheriff"
	end
	return "Innocent"
end

----------------------------------------------------------------------
-- ESP (Highlight + name / distance / health billboard). Roblox draws ~31 Highlights at once.
----------------------------------------------------------------------
do
	local ESPData, espOn, espTimer = {}, false, 0
	local ESP_MAX_HIGHLIGHTS = 28

	local function clearESP(plr)
		local d = ESPData[plr]
		if d then
			for _, o in ipairs(d.objs) do
				pcall(function()
					o:Destroy()
				end)
			end
			ESPData[plr] = nil
		end
	end

	local function clearAllESP()
		for plr in pairs(ESPData) do
			clearESP(plr)
		end
	end

	local function destroyOldESP(char)
		for _, d in ipairs(char:GetDescendants()) do
			if d.Name == "OwnerESP" or d.Name == "OwnerESPTag" then
				d:Destroy()
			end
		end
		local hl = char:FindFirstChild("OwnerESP")
		if hl then
			hl:Destroy()
		end
	end

	local function buildESP(plr, char)
		local head = char:FindFirstChild("Head")
		if not head then
			return
		end
		destroyOldESP(char)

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
		bb.Active = false
		bb.ClipsDescendants = false
		bb.LightInfluence = 0
		bb.Size = UDim2.fromOffset(320, 40)
		bb.StudsOffset = Vector3.new(0, 2.6, 0)
		bb.MaxDistance = math.huge
		bb.Parent = head

		local function label(y, size)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Size = UDim2.new(1, 0, 0.5, 0)
			l.Position = UDim2.fromScale(0, y)
			l.Font = Enum.Font.Code
			l.TextSize = size
			l.TextWrapped = false
			l.TextColor3 = Color3.new(1, 1, 1)
			l.TextStrokeTransparency = 0.4
			l.Parent = bb
			return l
		end

		ESPData[plr] = {
			char = char, hl = hl, bb = bb,
			name = label(0, 14), info = label(0.5, 12),
			objs = { hl, bb },
		}
	end

	local function updateESP(e, withHighlight)
		local plr, char, hum = e.plr, e.char, e.hum
		local d = ESPData[plr]
		if not d or d.char ~= char or not d.hl.Parent or not d.bb.Parent then
			clearESP(plr)
			buildESP(plr, char)
			d = ESPData[plr]
		end
		if not d then
			return
		end

		local team = plr.Team
		local col = team and plr.TeamColor.Color or Color3.fromRGB(255, 255, 255)
		local teamName = team and team.Name or "No team"

		d.hl.Enabled = withHighlight and ESPOpt.Highlight
		d.bb.Enabled = ESPOpt.Text
		if d.col ~= col then -- only touch the colors when they changed (no flicker)
			d.col = col
			d.hl.FillColor = col
			d.hl.OutlineColor = col
			d.name.TextColor3 = col
		end

		local nameText = (plr.DisplayName == plr.Name) and plr.Name or (plr.DisplayName .. " (@" .. plr.Name .. ")")
		if d.name.Text ~= nameText then
			d.name.Text = nameText
		end
		local info = string.format("[%s]  |  %d studs  |  %d HP", teamName, math.floor(e.dist), math.floor(hum.Health))
		if d.info.Text ~= info then
			d.info.Text = info
		end
	end

	RunService.Heartbeat:Connect(function(dt)
		if not espOn then
			return
		end
		espTimer += dt
		if espTimer < 0.1 then
			return
		end
		espTimer = 0

		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local shown = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if char ~= nil and char.Parent ~= nil and hum ~= nil and root ~= nil and hum.Health > 0 then
					table.insert(shown, {
						plr = plr, char = char, hum = hum,
						dist = myRoot and (myRoot.Position - root.Position).Magnitude or 0,
					})
				else
					clearESP(plr)
				end
			end
		end
		table.sort(shown, function(x, y)
			return x.dist < y.dist
		end)
		for i, e in ipairs(shown) do
			local ok = pcall(updateESP, e, i <= ESP_MAX_HIGHLIGHTS)
			if not ok then
				clearESP(e.plr) -- rebuilt cleanly on the next tick
			end
		end
	end)

	Players.PlayerRemoving:Connect(clearESP)

	function setESP(v)
		if v == nil then
			v = not espOn
		end
		espOn = v
		ESPOpt.On = v
		if not v then
			clearAllESP()
		end
	end
end

----------------------------------------------------------------------
-- AIMBOT (camera assist, FOV circle around the cursor)
----------------------------------------------------------------------
do
	local FOVCircle = new("Frame", {
		Name = "FOV", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
		Size = UDim2.fromOffset(300, 300), Visible = false, Parent = Overlay,
	}, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
		new("UIStroke", { Color = ACCENT, Thickness = 1.5 }),
	})

	local function isBindDown(bind)
		if bind.EnumType == Enum.KeyCode then
			if UIS:GetFocusedTextBox() then
				return false
			end
			return UIS:IsKeyDown(bind)
		end
		return UIS:IsMouseButtonPressed(bind)
	end

	local function getAimTarget(cam)
		local mouse = UIS:GetMouseLocation()
		local best, bestScore = nil, Aim.FOV
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { LocalPlayer.Character }

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				local char = plr.Character
				local hum = char:FindFirstChildOfClass("Humanoid")
				local part = (Aim.Head and char:FindFirstChild("Head")) or char:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and part then
					if not (Aim.Team and plr.Team ~= nil and plr.Team == LocalPlayer.Team) then
						local sp, onScreen = cam:WorldToViewportPoint(part.Position)
						if onScreen then
							local dist = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
							if dist < Aim.FOV then
								local score = dist
								if getRole(plr) == "Murderer" then
									score = score * 0.6 -- prefer the murderer
								end
								if score < bestScore then
									local visible = true
									if Aim.Wall then
										local origin = cam.CFrame.Position
										local res = Workspace:Raycast(origin, part.Position - origin, rp)
										visible = (res == nil) or res.Instance:IsDescendantOf(char)
									end
									if visible then
										best, bestScore = part, score
									end
								end
							end
						end
					end
				end
			end
		end
		return best
	end

	RunService:BindToRenderStep("KSAAimbot", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = Workspace.CurrentCamera
		local show = Aim.On and Aim.ShowFOV
		FOVCircle.Visible = show
		if show then
			local m = UIS:GetMouseLocation()
			FOVCircle.Position = UDim2.fromOffset(m.X, m.Y)
			FOVCircle.Size = UDim2.fromOffset(Aim.FOV * 2, Aim.FOV * 2)
		end
		if not (Aim.On and cam) then
			return
		end
		if Aim.Hold and not isBindDown(KEYS.AimHold) then
			return
		end
		local part = getAimTarget(cam)
		if not part then
			return
		end
		local goal = CFrame.lookAt(cam.CFrame.Position, part.Position)
		local alpha = 1 - (1 - math.clamp(Aim.Smooth, 0.01, 1)) ^ (dt * 60)
		cam.CFrame = cam.CFrame:Lerp(goal, alpha)
	end)

	function setAimbot(v)
		if v == nil then
			v = not Aim.On
		end
		Aim.On = v
	end
end

----------------------------------------------------------------------
-- KEYSTROKES OVERLAY (transparent)
----------------------------------------------------------------------
local Root = new("Frame", {
	Name = "Keystrokes", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 169, 1, -110),
	Size = UDim2.fromOffset(284, 150), BackgroundTransparency = 1, Visible = false, ZIndex = 20, Parent = Gui,
})
local RootScale = new("UIScale", { Scale = baseScale, Parent = Root })

do
	local typing = false
	local cells = {}

	local function cell(text, x, y, w, h, get, textSize, class)
		local f = new(class or "Frame", {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, ZIndex = 21,
			BackgroundColor3 = IDLE, BackgroundTransparency = 0.78, Parent = Root,
		}, {
			new("UICorner", { CornerRadius = UDim.new(0, 6) }),
			new("UIStroke", { Color = TEXT, Transparency = 0.55, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		})
		if class == "TextButton" then
			f.Text, f.AutoButtonColor = "", false
		end
		local l = new("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code,
			TextSize = textSize or 18, TextColor3 = TEXT, ZIndex = 22, Parent = f,
		})
		local c = { f = f, l = l, get = get }
		table.insert(cells, c)
		return c
	end
	local function down(k)
		return function()
			return not typing and UIS:IsKeyDown(k)
		end
	end

	-- keys: Q W E / A S D
	cell("Q", 0, 0, 52, 52, down(Enum.KeyCode.Q))
	cell("W", 56, 0, 52, 52, down(Enum.KeyCode.W))
	cell("E", 112, 0, 52, 52, down(Enum.KeyCode.E))
	cell("A", 0, 56, 52, 52, down(Enum.KeyCode.A))
	cell("S", 56, 56, 52, 52, down(Enum.KeyCode.S))
	cell("D", 112, 56, 52, 52, down(Enum.KeyCode.D))

	-- mouse: LMB, wheel / middle, RMB, and a palm with the clicks per second
	local scrollUntil, scrollDir = 0, 1
	local clicks = { {}, {} }
	cell("L", 186, 0, 38, 52, function() return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end, 16)
	local mid = cell("o", 228, 0, 14, 52, function()
		return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton3) or os.clock() < scrollUntil
	end, 12)
	mid.text = function()
		if os.clock() < scrollUntil then
			return scrollDir > 0 and "^" or "v"
		end
		return "o"
	end
	cell("R", 246, 0, 38, 52, function() return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end, 16)
	local palm = cell("", 186, 56, 98, 52, nil)
	new("TextLabel", {
		Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "CPS",
		Font = Enum.Font.Code, TextSize = 10, TextColor3 = TEXT, TextTransparency = 0.4, ZIndex = 22, Parent = palm.f,
	})
	palm.l.Position = UDim2.fromOffset(0, 14)
	palm.l.Size = UDim2.new(1, 0, 1, -14)
	palm.l.TextSize = 15
	palm.text = function()
		local now = os.clock()
		for i = 1, 2 do
			local list = clicks[i]
			while #list > 0 and now - list[1] > 1 do
				table.remove(list, 1)
			end
		end
		return ("L %d  R %d"):format(#clicks[1], #clicks[2])
	end

	UIS.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			table.insert(clicks[1], os.clock())
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
			table.insert(clicks[2], os.clock())
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseWheel then
			scrollUntil, scrollDir = os.clock() + 0.3, (i.Position.Z >= 0) and 1 or -1
		end
	end)

	-- AIMBOT / ESP switches (click to switch, lit while on)
	local aim = cell("", 0, 116, 138, 30, function() return Aim.On end, 13, "TextButton")
	aim.text = function() return "AIMBOT [" .. KEYS.Aimbot.Name .. "]" end
	aim.f.Activated:Connect(function()
		setAimbot()
	end)
	local esp = cell("", 146, 116, 138, 30, function() return ESPOpt.On end, 13, "TextButton")
	esp.text = function() return "ESP [" .. KEYS.ESP.Name .. "]" end
	esp.f.Activated:Connect(function()
		setESP()
	end)

	-- move box above the overlay (ENTER shows / hides it)
	local handle = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0, -14), Size = UDim2.fromOffset(32, 18), Text = "",
		AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = IDLE, BackgroundTransparency = 0.5, ZIndex = 22,
		Parent = Root,
	}, {
		new("UIStroke", { Color = TEXT, Transparency = 0.5 }),
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 8),
			BackgroundColor3 = ACCENT, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 23,
		}),
	})
	makeDraggable(Root, handle)

	RunService.Heartbeat:Connect(function()
		if not Root.Visible then
			return
		end
		typing = UIS:GetFocusedTextBox() ~= nil
		for _, c in ipairs(cells) do
			local on = c.get and c.get() or false
			if on ~= c.lit then
				c.lit = on
				c.f.BackgroundColor3 = on and ACCENT or IDLE
				c.f.BackgroundTransparency = on and 0.2 or 0.78
				c.l.TextColor3 = on and LIT_TEXT or TEXT
			end
			if c.text then
				local t = c.text()
				if c.l.Text ~= t then
					c.l.Text = t
				end
			end
		end
	end)
end

----------------------------------------------------------------------
-- AIMBOT SETTINGS PANEL (K)
----------------------------------------------------------------------
local Panel = new("Frame", {
	Name = "AimbotSettings", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 466, 1, -203),
	Size = UDim2.fromOffset(270, 346), BackgroundColor3 = IDLE, BackgroundTransparency = 0.25, BorderSizePixel = 0,
	Visible = false, ZIndex = 20, Parent = Gui,
}, {
	new("UICorner", { CornerRadius = UDim.new(0, 8) }),
	new("UIStroke", { Color = TEXT, Transparency = 0.5, Thickness = 1 }),
})
local PanelScale = new("UIScale", { Scale = baseScale, Parent = Panel })
local panelWant = false
local refreshUI -- defined below

do
	local items = {} -- functions that redraw one row from the live values

	new("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 0, 34), BackgroundTransparency = 1,
		Text = "> AIMBOT", Font = Enum.Font.Code, TextSize = 14, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 21, Parent = Panel,
	})
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0, 17), Size = UDim2.fromOffset(24, 24),
		Text = "X", Font = Enum.Font.Code, TextSize = 13, TextColor3 = TEXT, AutoButtonColor = false,
		BackgroundColor3 = IDLE, BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 22, Parent = Panel,
	}, { new("UICorner", { CornerRadius = UDim.new(0, 5) }), new("UIStroke", { Color = TEXT, Transparency = 0.6 }) })
	close.Activated:Connect(function()
		panelWant = false
		refreshUI()
	end)
	local handle = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0, 17), Size = UDim2.fromOffset(32, 18), Text = "",
		AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = IDLE, BackgroundTransparency = 0.4, ZIndex = 22,
		Parent = Panel,
	}, {
		new("UIStroke", { Color = TEXT, Transparency = 0.5 }),
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 8),
			BackgroundColor3 = ACCENT, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 23,
		}),
	})
	makeDraggable(Panel, handle)

	local function rowFrame(y, h)
		return new("Frame", {
			Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, h), BackgroundColor3 = IDLE,
			BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 21, Parent = Panel,
		}, {
			new("UICorner", { CornerRadius = UDim.new(0, 6) }),
			new("UIStroke", { Color = TEXT, Transparency = 0.7, Thickness = 1 }),
		})
	end
	local function toggleRow(y, label, get, set, onT, offT)
		local row = rowFrame(y, 28)
		new("TextLabel", {
			Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -84, 1, 0), BackgroundTransparency = 1, Text = label,
			Font = Enum.Font.Code, TextSize = 12, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 22, Parent = row,
		})
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(64, 20),
			Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 22, Parent = row,
		}, { new("UICorner", { CornerRadius = UDim.new(0, 5) }) })
		btn.Activated:Connect(function()
			set(not get())
		end)
		table.insert(items, function()
			local on = get() and true or false
			btn.Text = on and (onT or "ON") or (offT or "OFF")
			btn.BackgroundColor3 = on and ACCENT or IDLE
			btn.BackgroundTransparency = on and 0.15 or 0.35
			btn.TextColor3 = on and LIT_TEXT or TEXT
		end)
	end

	local function sliderRow(y, label, min, max, step, get, set, fmt)
		local row = rowFrame(y, 38)
		new("TextLabel", {
			Position = UDim2.fromOffset(10, 2), Size = UDim2.new(1, -90, 0, 16), BackgroundTransparency = 1, Text = label,
			Font = Enum.Font.Code, TextSize = 12, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 22, Parent = row,
		})
		local val = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 2), Size = UDim2.fromOffset(70, 16),
			BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 12, TextColor3 = ACCENT,
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 22, Parent = row,
		})
		local track = new("Frame", {
			Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 6), BackgroundColor3 = IDLE,
			BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 22, Parent = row,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local fill = new("Frame", {
			Size = UDim2.fromScale(0, 1), BackgroundColor3 = ACCENT, BorderSizePixel = 0, ZIndex = 23, Parent = track,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local hit = new("TextButton", {
			Position = UDim2.fromOffset(6, 16), Size = UDim2.new(1, -12, 0, 22), BackgroundTransparency = 1, Text = "",
			ZIndex = 24, Parent = row,
		})
		local function setFromX(x)
			local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local v = min + f * (max - min)
			v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
			set(v)
		end
		local dragging = false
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
		table.insert(items, function()
			local v = get()
			fill.Size = UDim2.fromScale(math.clamp((v - min) / (max - min), 0, 1), 1)
			val.Text = fmt(v)
		end)
	end

	toggleRow(40, "Aimbot  (key " .. KEYS.Aimbot.Name .. ")", function() return Aim.On end, function(v) setAimbot(v) end)
	sliderRow(76, "FOV radius", 30, 500, 5, function() return Aim.FOV end, function(v) Aim.FOV = v end,
		function(v) return ("%d px"):format(v) end)
	sliderRow(118, "Strength  (1 = snap)", 0.05, 1, 0.01, function() return Aim.Smooth end, function(v) Aim.Smooth = v end,
		function(v) return ("%.2f"):format(v) end)
	toggleRow(164, "Hold the aim key", function() return Aim.Hold end, function(v) Aim.Hold = v end, "HOLD", "ALWAYS")
	toggleRow(196, "Aim at", function() return Aim.Head end, function(v) Aim.Head = v end, "HEAD", "BODY")
	toggleRow(228, "Ignore teammates", function() return Aim.Team end, function(v) Aim.Team = v end)
	toggleRow(260, "Only visible (no walls)", function() return Aim.Wall end, function(v) Aim.Wall = v end)
	toggleRow(292, "Show FOV circle", function() return Aim.ShowFOV end, function(v) Aim.ShowFOV = v end)
	new("TextLabel", {
		Position = UDim2.fromOffset(12, 324), Size = UDim2.new(1, -24, 0, 16), BackgroundTransparency = 1,
		Text = "aim key: " .. KEYS.AimHold.Name .. "   |   K closes", Font = Enum.Font.Code, TextSize = 10,
		TextColor3 = TEXT, TextTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22, Parent = Panel,
	})

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not Panel.Visible then
			return
		end
		acc += dt
		if acc > 0.08 then
			acc = 0
			for _, f in ipairs(items) do
				f()
			end
		end
	end)
	for _, f in ipairs(items) do
		f()
	end
end

----------------------------------------------------------------------
-- SHOW / HIDE (same pop animation as the terminal script: 0.92 -> 1 in 0.18s, back in 0.12s)
----------------------------------------------------------------------
local shownNow = {}
local function applyWin(win, sc, visible)
	shownNow[win] = visible
	if visible then
		if not win.Visible then
			win.Visible = true
			sc.Scale = baseScale * 0.92
			tween(sc, { Scale = baseScale }, 0.18)
		end
	elseif win.Visible then
		tween(sc, { Scale = baseScale * 0.92 }, 0.12)
		task.delay(0.12, function()
			if not shownNow[win] then
				win.Visible = false
			end
		end)
	end
end

local UIHidden = false
function refreshUI()
	applyWin(Root, RootScale, not UIHidden)
	applyWin(Panel, PanelScale, panelWant and not UIHidden)
end
refreshUI()

----------------------------------------------------------------------
-- OLDEN DAYS THEME (send "0" in the chat to switch it on / off)
----------------------------------------------------------------------
do
	local TextChatService = game:GetService("TextChatService")

	local NORMAL = { accent = ACCENT, idle = IDLE, text = TEXT, lit = LIT_TEXT, font = Enum.Font.Code }
	local OLDEN = {
		accent = Color3.fromRGB(198, 156, 74), -- aged brass
		idle = Color3.fromRGB(52, 34, 20),     -- dark leather
		text = Color3.fromRGB(240, 222, 180),  -- parchment
		lit = Color3.fromRGB(40, 24, 10),      -- brown ink
		font = Enum.Font.Antique,
	}
	local current = NORMAL
	local borders = {}

	-- decorative double border with a diamond on each corner (see-through in the middle)
	local function addBorder(win, x, y, w, h)
		local outer = new("Frame", {
			Name = "OldenBorder", Position = UDim2.fromOffset(x, y), Size = UDim2.new(1, w, 1, h),
			BackgroundTransparency = 1, Visible = false, ZIndex = 20, Parent = win,
		}, {
			new("UICorner", { CornerRadius = UDim.new(0, 4) }),
			new("UIStroke", { Color = OLDEN.accent, Thickness = 2, Transparency = 0.15 }),
		})
		new("Frame", {
			Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1,
			ZIndex = 20, Parent = outer,
		}, {
			new("UIStroke", { Color = OLDEN.accent, Thickness = 1, Transparency = 0.45 }),
		})
		for _, corner in ipairs({ Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) }) do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(corner.X, corner.Y),
				Size = UDim2.fromOffset(8, 8), Rotation = 45, BackgroundColor3 = OLDEN.accent,
				BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 24, Parent = outer,
			})
		end
		table.insert(borders, outer)
	end

	addBorder(Root, -10, -30, 20, 40) -- keystrokes (also wraps the move box)
	addBorder(Panel, -7, -7, 14, 14)  -- aimbot settings

	local function setTheme(theme)
		-- old color -> new color
		local swap = {}
		for _, key in ipairs({ "accent", "idle", "text", "lit" }) do
			swap[current[key]:ToHex()] = theme[key]
		end
		local function recolor(obj, prop)
			local color = swap[obj[prop]:ToHex()]
			if color then
				obj[prop] = color
			end
		end

		for _, gui in ipairs({ Gui, Overlay }) do
			for _, obj in ipairs(gui:GetDescendants()) do
				if obj:IsA("GuiObject") then
					recolor(obj, "BackgroundColor3")
				end
				if obj:IsA("TextLabel") or obj:IsA("TextButton") then
					recolor(obj, "TextColor3")
					obj.Font = theme.font
				elseif obj:IsA("UIStroke") then
					recolor(obj, "Color")
				end
			end
		end

		-- the live updates (lit keys, toggles) read these, so change them too
		ACCENT, IDLE, TEXT, LIT_TEXT = theme.accent, theme.idle, theme.text, theme.lit
		current = theme
		for _, border in ipairs(borders) do
			border.Visible = theme == OLDEN
		end
	end

	local lastToggle = 0
	local function onChat(message)
		if message:match("^%s*0%s*$") and os.clock() - lastToggle > 0.5 then
			lastToggle = os.clock() -- both chat events can fire for one message
			setTheme(current == NORMAL and OLDEN or NORMAL)
		end
	end

	TextChatService.SendingMessage:Connect(function(msg) -- current Roblox chat
		onChat(msg.Text)
	end)
	LocalPlayer.Chatted:Connect(onChat) -- legacy chat
end

----------------------------------------------------------------------
-- KEYS
----------------------------------------------------------------------
UIS.InputBegan:Connect(function(input, gpe)
	if gpe or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return -- typing in chat / a text box, or not a key
	end
	local k = input.KeyCode
	if k == KEYS.Menu or (KEYS.Menu == Enum.KeyCode.Return and k == Enum.KeyCode.KeypadEnter) then
		UIHidden = not UIHidden
		refreshUI()
	elseif k == KEYS.Settings then
		if UIHidden then
			UIHidden, panelWant = false, true
		else
			panelWant = not panelWant
		end
		refreshUI()
	elseif k == KEYS.Aimbot then
		setAimbot()
	elseif k == KEYS.ESP then
		setESP()
	end
end)
