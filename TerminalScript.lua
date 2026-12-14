local PREFIX = ">_"
local ACCESS_CODES = {
	PREFIX .. "ConsolePermission=True",
	PREFIX .. "ImportBackup=True",
	PREFIX .. "root@owner:~$ panel",
}
----------------------------------------------------------------------
-- KEYBINDS: change these to whatever you like.
--   Aimbot / ESP / Freecam / Noclip are single letters (A-Z, not W A S D).
--   UI can be any keyboard key. Roblox has no separate "RightEnter": Return is the Enter key and
--   KeypadEnter is the numpad Enter. Leave UI on Return and BOTH Enter keys open / close the window.
--   AimHold can be any keyboard key or MouseButton1 / MouseButton2 / MouseButton3.
----------------------------------------------------------------------
local KEYBINDS = {
	UI      = Enum.KeyCode.Return,
	Aimbot  = Enum.KeyCode.E,
	ESP     = Enum.KeyCode.H,
	Freecam = Enum.KeyCode.M,
	Noclip  = Enum.KeyCode.N,
	AimHold = Enum.UserInputType.MouseButton2,
}

local KeyUtil = {
	defaults = {
		UI = Enum.KeyCode.Return, Aimbot = Enum.KeyCode.E, ESP = Enum.KeyCode.H, Freecam = Enum.KeyCode.M,
		Noclip = Enum.KeyCode.N, AimHold = Enum.UserInputType.MouseButton2,
	},
	letterOnly = { Aimbot = true, ESP = true, Freecam = true, Noclip = true },
	reserved = { W = true, A = true, S = true, D = true },
}
function KeyUtil.isMouseAim(v)
	return v == Enum.UserInputType.MouseButton1 or v == Enum.UserInputType.MouseButton2 or v == Enum.UserInputType.MouseButton3
end
-- returns the KeyCode if it is a single letter that is allowed, otherwise nil + the reason
function KeyUtil.valid(k)
	local n = k and k.Name
	if not (typeof(k) == "EnumItem" and k.EnumType == Enum.KeyCode and n and #n == 1 and n:match("^%a$")) then
		return nil, "this bind needs a single letter (A-Z)"
	end
	if KeyUtil.reserved[n] then
		return nil, n .. " is used for movement, pick another letter"
	end
	return k
end
-- KEYBINDS entry -> key (falls back to the default if the entry isn't allowed for that bind)
function KeyUtil.make(name)
	local v = KEYBINDS[name]
	if type(v) == "string" then
		local ok, kc = pcall(function()
			return Enum.KeyCode[v]
		end)
		v = ok and kc or nil
	end
	local good = false
	if typeof(v) == "EnumItem" then
		if KeyUtil.letterOnly[name] then
			good = KeyUtil.valid(v) ~= nil
		elseif name == "AimHold" then
			good = v.EnumType == Enum.KeyCode or KeyUtil.isMouseAim(v)
		else
			good = v.EnumType == Enum.KeyCode
		end
	end
	if good then
		return v
	end
	warn(("[TerminalThemes] KEYBINDS.%s is not valid for that bind, using %s"):format(name, KeyUtil.defaults[name].Name))
	return KeyUtil.defaults[name]
end
local TOGGLE_KEY = KeyUtil.make("UI")
local CONSOLE_CODE = PREFIX .. "root@owner:~$ commands" -- secret: opens the command list
local REVEAL_CODE = PREFIX .. "root@owner:~$ consoletheme" -- secret: reveals the secret themes in the THEMES tab (prefix optional in the terminal box)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	warn("[TerminalThemes] This must be a LocalScript.")
	return
end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local old = PlayerGui:FindFirstChild("TerminalThemesUI")
if old then
	old:Destroy()
end

----------------------------------------------------------------------
-- THEMES (only the default Terminal theme + the secret themes remain)
----------------------------------------------------------------------
local Themes = {
	["Terminal"] = {
		colors = {
			Bg = Color3.fromRGB(12, 12, 12), Panel = Color3.fromRGB(32, 32, 32), Elem = Color3.fromRGB(44, 44, 44),
			Stroke = Color3.fromRGB(64, 64, 64), StrokeOn = Color3.fromRGB(118, 118, 118),
			Text = Color3.fromRGB(204, 204, 204), Sub = Color3.fromRGB(118, 118, 118),
			Accent = Color3.fromRGB(22, 198, 12), AccentText = Color3.fromRGB(12, 12, 12),
			Off = Color3.fromRGB(38, 38, 38), KnobOff = Color3.fromRGB(150, 150, 150),
		},
		grad = {
			Main = { Color3.fromRGB(12, 12, 12), Color3.fromRGB(12, 12, 12) },
			Rail = { Color3.fromRGB(32, 32, 32), Color3.fromRGB(32, 32, 32) },
			Card = { Color3.fromRGB(20, 20, 20), Color3.fromRGB(20, 20, 20) },
			Toast = { Color3.fromRGB(32, 32, 32), Color3.fromRGB(32, 32, 32) },
			Border = { Color3.fromRGB(64, 64, 64), Color3.fromRGB(64, 64, 64) },
		},
		preview = { Color3.fromRGB(12, 12, 12), Color3.fromRGB(204, 204, 204) },
	},
	["Olden Days"] = {
		colors = {
			Bg = Color3.fromRGB(222, 200, 158), Panel = Color3.fromRGB(205, 178, 132), Elem = Color3.fromRGB(190, 160, 114),
			Stroke = Color3.fromRGB(110, 76, 40), StrokeOn = Color3.fromRGB(90, 40, 20),
			Text = Color3.fromRGB(44, 28, 14), Sub = Color3.fromRGB(96, 66, 38),
			Accent = Color3.fromRGB(112, 32, 24), AccentText = Color3.fromRGB(240, 224, 190),
			Off = Color3.fromRGB(176, 148, 104), KnobOff = Color3.fromRGB(112, 84, 52),
		},
		grad = {
			Main = { Color3.fromRGB(150, 112, 66), Color3.fromRGB(236, 220, 182) },
			Rail = { Color3.fromRGB(120, 84, 48), Color3.fromRGB(206, 184, 140) },
			Card = { Color3.fromRGB(232, 214, 172), Color3.fromRGB(190, 160, 112) },
			Toast = { Color3.fromRGB(208, 182, 134), Color3.fromRGB(238, 224, 188) },
			Border = { Color3.fromRGB(90, 56, 26), Color3.fromRGB(198, 158, 82) },
		},
		preview = { Color3.fromRGB(206, 178, 128), Color3.fromRGB(112, 32, 24) },
	},
	["Sakura Tree"] = {
		colors = {
			Bg = Color3.fromRGB(20, 8, 18), Panel = Color3.fromRGB(36, 14, 30), Elem = Color3.fromRGB(52, 20, 42),
			Stroke = Color3.fromRGB(150, 70, 110), StrokeOn = Color3.fromRGB(255, 170, 205),
			Text = Color3.fromRGB(255, 240, 247), Sub = Color3.fromRGB(240, 190, 212),
			Accent = Color3.fromRGB(255, 150, 190), AccentText = Color3.fromRGB(40, 8, 24),
			Off = Color3.fromRGB(80, 34, 64), KnobOff = Color3.fromRGB(190, 120, 155),
		},
		grad = {
			Main = { Color3.fromRGB(30, 8, 28), Color3.fromRGB(235, 120, 160) },
			Rail = { Color3.fromRGB(150, 50, 100), Color3.fromRGB(18, 6, 16) },
			Card = { Color3.fromRGB(100, 32, 76), Color3.fromRGB(34, 12, 30) },
			Toast = { Color3.fromRGB(120, 40, 90), Color3.fromRGB(24, 8, 22) },
			Border = { Color3.fromRGB(255, 170, 205), Color3.fromRGB(80, 20, 60) },
		},
		preview = { Color3.fromRGB(60, 16, 50), Color3.fromRGB(255, 150, 190) },
	},
	["Aurora"] = {
		colors = {
			Bg = Color3.fromRGB(4, 14, 20), Panel = Color3.fromRGB(8, 26, 34), Elem = Color3.fromRGB(12, 38, 48),
			Stroke = Color3.fromRGB(30, 110, 120), StrokeOn = Color3.fromRGB(110, 255, 210),
			Text = Color3.fromRGB(226, 255, 246), Sub = Color3.fromRGB(150, 215, 200),
			Accent = Color3.fromRGB(70, 235, 180), AccentText = Color3.fromRGB(2, 20, 18),
			Off = Color3.fromRGB(16, 52, 60), KnobOff = Color3.fromRGB(70, 150, 145),
		},
		grad = {
			Main = { Color3.fromRGB(6, 8, 30), Color3.fromRGB(14, 110, 104) },
			Rail = { Color3.fromRGB(70, 34, 120), Color3.fromRGB(2, 10, 14) },
			Card = { Color3.fromRGB(14, 74, 84), Color3.fromRGB(6, 18, 28) },
			Toast = { Color3.fromRGB(26, 84, 104), Color3.fromRGB(4, 14, 22) },
			Border = { Color3.fromRGB(110, 255, 210), Color3.fromRGB(130, 70, 220) },
		},
		preview = { Color3.fromRGB(40, 20, 90), Color3.fromRGB(70, 235, 180) },
	},
	["Synthwave"] = {
		colors = {
			Bg = Color3.fromRGB(10, 4, 24), Panel = Color3.fromRGB(20, 8, 44), Elem = Color3.fromRGB(32, 12, 64),
			Stroke = Color3.fromRGB(120, 40, 160), StrokeOn = Color3.fromRGB(255, 70, 200),
			Text = Color3.fromRGB(250, 235, 255), Sub = Color3.fromRGB(200, 160, 240),
			Accent = Color3.fromRGB(255, 60, 190), AccentText = Color3.fromRGB(16, 2, 24),
			Off = Color3.fromRGB(48, 18, 86), KnobOff = Color3.fromRGB(140, 90, 190),
		},
		grad = {
			Main = { Color3.fromRGB(10, 2, 30), Color3.fromRGB(150, 28, 120) },
			Rail = { Color3.fromRGB(130, 20, 110), Color3.fromRGB(6, 2, 16) },
			Card = { Color3.fromRGB(72, 18, 112), Color3.fromRGB(16, 6, 34) },
			Toast = { Color3.fromRGB(92, 20, 122), Color3.fromRGB(10, 4, 24) },
			Border = { Color3.fromRGB(0, 240, 255), Color3.fromRGB(255, 60, 190) },
		},
		preview = { Color3.fromRGB(20, 6, 60), Color3.fromRGB(255, 60, 190) },
	},
	["Eclipse"] = {
		colors = {
			Bg = Color3.fromRGB(8, 8, 18), Panel = Color3.fromRGB(18, 16, 34), Elem = Color3.fromRGB(28, 24, 50),
			Stroke = Color3.fromRGB(96, 80, 140), StrokeOn = Color3.fromRGB(255, 150, 60),
			Text = Color3.fromRGB(236, 232, 248), Sub = Color3.fromRGB(160, 150, 200),
			Accent = Color3.fromRGB(255, 140, 50), AccentText = Color3.fromRGB(14, 6, 2),
			Off = Color3.fromRGB(24, 20, 44), KnobOff = Color3.fromRGB(110, 98, 160),
		},
		grad = {
			Main = { Color3.fromRGB(6, 6, 16), Color3.fromRGB(60, 26, 70) },
			Rail = { Color3.fromRGB(70, 30, 80), Color3.fromRGB(8, 8, 18) },
			Card = { Color3.fromRGB(34, 24, 60), Color3.fromRGB(10, 8, 22) },
			Toast = { Color3.fromRGB(50, 26, 76), Color3.fromRGB(10, 8, 22) },
			Border = { Color3.fromRGB(255, 150, 60), Color3.fromRGB(90, 50, 150) },
		},
		preview = { Color3.fromRGB(18, 16, 34), Color3.fromRGB(255, 140, 50) },
	},
	["Anchor"] = {
		colors = {
			Bg = Color3.fromRGB(6, 14, 34), Panel = Color3.fromRGB(12, 26, 56), Elem = Color3.fromRGB(18, 38, 78),
			Stroke = Color3.fromRGB(128, 104, 48), StrokeOn = Color3.fromRGB(255, 208, 96),
			Text = Color3.fromRGB(246, 240, 222), Sub = Color3.fromRGB(170, 184, 216),
			Accent = Color3.fromRGB(240, 190, 70), AccentText = Color3.fromRGB(6, 12, 28),
			Off = Color3.fromRGB(14, 30, 62), KnobOff = Color3.fromRGB(100, 118, 166),
		},
		grad = {
			Main = { Color3.fromRGB(4, 10, 26), Color3.fromRGB(24, 58, 112) },
			Rail = { Color3.fromRGB(32, 72, 132), Color3.fromRGB(6, 12, 30) },
			Card = { Color3.fromRGB(16, 38, 80), Color3.fromRGB(6, 14, 34) },
			Toast = { Color3.fromRGB(26, 58, 110), Color3.fromRGB(6, 14, 34) },
			Border = { Color3.fromRGB(240, 190, 70), Color3.fromRGB(40, 80, 150) },
		},
		preview = { Color3.fromRGB(12, 26, 56), Color3.fromRGB(240, 190, 70) },
	},
}

local ThemeOrder = { "Terminal" }
local SecretOrder = { "Sakura Tree", "Olden Days", "Aurora", "Synthwave", "Eclipse", "Anchor" }
local SecretThemes = { ["Sakura Tree"] = true, ["Olden Days"] = true, ["Aurora"] = true, ["Synthwave"] = true, ["Eclipse"] = true, ["Anchor"] = true }
local SecretUnlocked = false
local CurrentThemeName = ThemeOrder[1]

local Theme, Grad = {}, {}
for k, v in pairs(Themes[CurrentThemeName].colors) do
	Theme[k] = v
end
for k, v in pairs(Themes[CurrentThemeName].grad) do
	Grad[k] = v
end

local State = { FX = true, Notifications = true }
local RefreshSettings = function() end -- replaced by the settings tab later
local CmdBorderHook = function() end -- replaced by the command list later (per-theme border)
State.RevealSecrets = function() end -- replaced by the themes tab later (shows the secret theme rows)

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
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

local function tween(inst, props, t, style)
	TweenService:Create(inst, TweenInfo.new(t or 0.15, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function rndc(set)
	local i = math.random(1, #set)
	return set:sub(i, i)
end
local rndChar = rndc

-- elements bound to a theme color key; re-colored on every theme change
local Bound = {}
local function bind(inst, prop, key)
	inst[prop] = Theme[key]
	table.insert(Bound, { inst = inst, prop = prop, key = key })
	return inst
end

local function stroke(key, thickness)
	local s = new("UIStroke", { Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	bind(s, "Color", key or "Stroke")
	return s
end

local Fades = {}
local function fade(frame, key, rotation, endTransparency)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	local g = new("UIGradient", {
		Color = ColorSequence.new(Grad[key][1], Grad[key][2]),
		Rotation = rotation or 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, endTransparency or 0),
		}),
		Parent = frame,
	})
	table.insert(Fades, { g = g, key = key })
	return g
end

local function trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function normalizeCode(t)
	return (tostring(t):lower():gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s*=%s*", "="):gsub("%s+", " "))
end

local function esc(s)
	return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function hex(c)
	return "#" .. c:ToHex()
end

-- ACCESS CODES: the terminal stays locked until ONE of these is entered at startup (or sent in chat)
local Unlocked = false
local function tryUnlock(text)
	if Unlocked then
		return true
	end
	local given = normalizeCode(text)
	for _, code in ipairs(ACCESS_CODES) do
		if given == normalizeCode(code) then
			Unlocked = true
			return true
		end
	end
	return false
end

-- {A} accent, {S} sub, {T} text, {/} close
local TOKEN = { A = "Accent", S = "Sub", T = "Text" }
local function render(tpl)
	tpl = tpl:gsub("{/}", "</font>")
	return (tpl:gsub("{(%u)}", function(k)
		local key = TOKEN[k]
		return key and ("<font color='" .. hex(Theme[key]) .. "'>") or nil
	end))
end

----------------------------------------------------------------------
-- WINDOW
----------------------------------------------------------------------
local Gui = new("ScreenGui", {
	Name = "TerminalThemesUI", ResetOnSpawn = false, DisplayOrder = 100,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
})

local baseScale = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize.X < 760) and 0.65 or 1

local Main = new("Frame", {
	Name = "Main", Active = true, Size = UDim2.fromOffset(720, 480), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Parent = Gui,
}, { stroke("Stroke", 1) })
fade(Main, "Main", 60, 0.02)
table.insert(Fades, {
	key = "Border",
	g = new("UIGradient", {
		Color = ColorSequence.new(Grad.Border[1], Grad.Border[2]), Rotation = 60,
		Parent = Main:FindFirstChildOfClass("UIStroke"),
	}),
})
local Scale = new("UIScale", { Scale = baseScale, Parent = Main })

-- title bar ------------------------------------------------------------
local TitleBar = new("Frame", {
	Size = UDim2.new(1, 0, 0, 30), BorderSizePixel = 0, BackgroundTransparency = 0.25, ZIndex = 35, Parent = Main,
})
bind(TitleBar, "BackgroundColor3", "Panel")
new("Frame", { -- hairline
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1),
	BorderSizePixel = 0, Parent = TitleBar,
}):SetAttribute("x", true)
bind(TitleBar:FindFirstChildOfClass("Frame"), "BackgroundColor3", "Stroke")

local TitleLabel = new("TextLabel", {
	Position = UDim2.fromOffset(74, 0), Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1,
	Text = "", Font = Enum.Font.Code, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = TitleBar,
})
bind(TitleLabel, "TextColor3", "Text")

local function dot(x, color, name)
	return new("TextButton", {
		Name = name, Position = UDim2.fromOffset(x, 9), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = color,
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, Parent = TitleBar,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
end
local CloseDot = dot(12, Color3.fromRGB(255, 95, 86), "Close")
local MinDot = dot(32, Color3.fromRGB(255, 189, 46), "Min")
local ClearDot = dot(52, Color3.fromRGB(39, 201, 63), "Clear")

task.spawn(function()
	local on = true
	while Gui.Parent do
		TitleLabel.Text = "user@terminal:~$ " .. (on and "_" or " ")
		on = not on
		task.wait(0.5)
	end
end)

-- DRAG BOX: a tiny minimap-style box ON each window. Dragging it moves THAT window only
-- (nothing else drags, so windows never grab each other).
local function dragHandle(win, parent, pos, z)
	local box = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = pos, Size = UDim2.fromOffset(32, 18), Text = "",
		AutoButtonColor = false, BorderSizePixel = 0, ZIndex = z, Parent = parent,
	}, { stroke("StrokeOn") })
	bind(box, "BackgroundColor3", "Elem")
	local inner = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(14, 8),
		BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = z + 1, Parent = box,
	}, { stroke("Accent") })
	bind(inner, "BackgroundColor3", "Accent")
	local drag
	box.InputBegan:Connect(function(i)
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
	return box
end
dragHandle(Main, TitleBar, UDim2.new(1, -8, 0.5, 0), 38)

-- log ------------------------------------------------------------------
local Log = new("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 58), Size = UDim2.fromOffset(696, 370), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 35, Parent = Main,
}, { new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })
bind(Log, "ScrollBarImageColor3", "Accent")

local lines, lineN = {}, 0
local function addLine(tpl)
	lineN += 1
	local l = new("TextLabel", {
		Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		RichText = true, Text = render(tpl), Font = Enum.Font.Code, TextSize = 13, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = lineN, ZIndex = 35, Parent = Log,
	})
	bind(l, "TextColor3", "Text")
	table.insert(lines, { lbl = l, tpl = tpl })
	if #lines > 250 then
		table.remove(lines, 1).lbl:Destroy()
	end
	task.delay(0.05, function()
		Log.CanvasPosition = Vector2.new(0, 1e5)
	end)
	return l
end

local function clearLog()
	for _, x in ipairs(lines) do
		x.lbl:Destroy()
	end
	table.clear(lines)
end

----------------------------------------------------------------------
-- NOTIFICATIONS: terminal-style toasts (bottom right) when you switch things on / off.
-- Settings tab > WINDOW > Notifications, or >_Notifications=True / False. Default: on.
-- They live in the main ScreenGui, so they still show while the terminal window is hidden.
----------------------------------------------------------------------
local Notify
do
	local holder = new("Frame", {
		Name = "Notifications", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.fromOffset(270, 420), BackgroundTransparency = 1, ZIndex = 90, Parent = Gui,
	}, {
		new("UIListLayout", {
			Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom,
			HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local n, live = 0, {}

	-- force = show even when notifications are switched off (not used right now, kept for flexibility)
	function Notify(title, text, dur, force)
		if not State.Notifications and not force then
			return
		end
		dur = dur or 2.5
		n += 1
		if n % 15 == 0 then -- drop theme bindings of toasts that are gone
			for i = #Bound, 1, -1 do
				if not Bound[i].inst.Parent then
					table.remove(Bound, i)
				end
			end
		end
		if #live >= 6 then
			local oldest = table.remove(live, 1)
			if oldest.Parent then
				oldest:Destroy()
			end
		end

		local wrap = new("Frame", {
			Size = UDim2.fromOffset(260, 54), BackgroundTransparency = 1, LayoutOrder = n, ZIndex = 90, Parent = holder,
		})
		table.insert(live, wrap)
		local card = new("Frame", {
			Position = UDim2.fromOffset(290, 0), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 91, Parent = wrap,
		}, { stroke("StrokeOn") })
		fade(card, "Toast", 0, 0)

		local edge = new("Frame", {
			Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0, ZIndex = 92, Parent = card,
		})
		bind(edge, "BackgroundColor3", "Accent")
		local head = new("TextLabel", {
			Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -20, 0, 16), BackgroundTransparency = 1,
			Text = "[ " .. tostring(title):upper() .. " ]", Font = Enum.Font.Code, TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 92, Parent = card,
		})
		bind(head, "TextColor3", "Accent")
		local body = new("TextLabel", {
			Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -20, 0, 26), BackgroundTransparency = 1,
			Text = "> " .. tostring(text), Font = Enum.Font.Code, TextSize = 11, TextWrapped = true,
			TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, MaxVisibleGraphemes = 0, ZIndex = 92, Parent = card,
		})
		bind(body, "TextColor3", "Sub")
		local bar = new("Frame", {
			Position = UDim2.new(0, 12, 1, -4), Size = UDim2.new(1, -20, 0, 2), BorderSizePixel = 0, ZIndex = 92, Parent = card,
		})
		bind(bar, "BackgroundColor3", "Accent")

		tween(card, { Position = UDim2.fromOffset(0, 0) }, 0.22)
		tween(bar, { Size = UDim2.new(0, 0, 0, 2) }, dur, Enum.EasingStyle.Linear)
		task.spawn(function() -- typewriter
			local len = #body.Text
			for i = 1, len, 2 do
				if not body.Parent then
					return
				end
				body.MaxVisibleGraphemes = i
				task.wait(0.014)
			end
			body.MaxVisibleGraphemes = -1
		end)
		task.delay(dur, function()
			if not card.Parent then
				return
			end
			tween(card, { Position = UDim2.fromOffset(290, 0) }, 0.22)
			task.wait(0.26)
			local at = table.find(live, wrap)
			if at then
				table.remove(live, at)
			end
			wrap:Destroy()
		end)
	end
end

-- input row (bottom) -----------------------------------------------------
local InputRow = new("Frame", {
	Position = UDim2.fromOffset(12, 436), Size = UDim2.fromOffset(696, 32), BackgroundTransparency = 0.3,
	BorderSizePixel = 0, ZIndex = 35, Parent = Main,
}, { stroke("Stroke") })
bind(InputRow, "BackgroundColor3", "Bg")
local Prompt = new("TextLabel", {
	Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(130, 32), BackgroundTransparency = 1,
	Text = "user@terminal:~$", Font = Enum.Font.Code, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 36, Parent = InputRow,
})
bind(Prompt, "TextColor3", "Accent")
local Input = new("TextBox", {
	Position = UDim2.fromOffset(146, 0), Size = UDim2.new(1, -156, 1, 0), BackgroundTransparency = 1, Text = "",
	PlaceholderText = "type a command, e.g. >_TerminalCommand=True", Font = Enum.Font.Code, TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 36, Parent = InputRow,
})
bind(Input, "TextColor3", "Text")
bind(Input, "PlaceholderColor3", "Sub")

-- open button (when minimized) ------------------------------------------
local OpenBtn = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(170, 34),
	Text = "[ TERMINAL ]", Font = Enum.Font.Code, TextSize = 13, AutoButtonColor = false, Visible = false, Parent = Gui,
}, { stroke("StrokeOn") })
bind(OpenBtn, "BackgroundColor3", "Panel")
bind(OpenBtn, "TextColor3", "Text")

local OnMainHidden = function() end -- replaced once the command list exists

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
		OnMainHidden()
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
CloseDot.Activated:Connect(function()
	setMenu(false)
end)
MinDot.Activated:Connect(function()
	setMenu(false)
end)
ClearDot.Activated:Connect(clearLog)

----------------------------------------------------------------------
-- THEME ART (frames, aurora, synthwave, olden days, japan)
----------------------------------------------------------------------
local FXExtra = {}
do
local function newArt(px, py, w, h, ink)
	local root = new("CanvasGroup", {
		Name = "ThemeFrame", BackgroundTransparency = 1, Active = false,
		Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(w, h), ZIndex = 45, Parent = Main,
	})
	local A = { root = root, ink = ink }
	function A.box(cx, cy, bw, bh, rot, color, transp)
		return new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(bw, bh),
			Rotation = rot, BackgroundColor3 = color, BackgroundTransparency = transp, BorderSizePixel = 0,
			ZIndex = 45, Parent = root,
		})
	end
	function A.round(f)
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
	end
	function A.outline(f, th, color)
		new("UIStroke", { Color = color or ink, Thickness = th or 1, Parent = f })
	end
	function A.line(x1, y1, x2, y2, th, color, tr)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)
		return A.box((x1 + x2) / 2, (y1 + y2) / 2, len + 1, th, math.deg(math.atan2(dy, dx)), color or ink, tr or 0)
	end
	return A
end

-- AURORA --------------------------------------------------------------------
local AU_G = Color3.fromRGB(70, 235, 180)
local AU_V = Color3.fromRGB(175, 120, 255)
local AU_W = Color3.fromRGB(226, 255, 246)
local CURTAIN_COLORS = {
	Color3.fromRGB(70, 235, 180), Color3.fromRGB(110, 255, 210),
	Color3.fromRGB(175, 120, 255), Color3.fromRGB(90, 200, 255),
}
local AU_STARS = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 255, 235), Color3.fromRGB(215, 195, 255) }
local AU_W_PX, AU_H_PX = 772, 532

local function curtainText(n)
	local t = table.create(n)
	for i = 1, n do
		t[i] = rndc("|!:;'")
	end
	return table.concat(t, "\n")
end
local function chamferPts(inset, c, w, h)
	local W, H, i = w or AU_W_PX, h or AU_H_PX, inset
	return {
		{ i + c, i }, { W - i - c, i }, { W - i, i + c }, { W - i, H - i - c },
		{ W - i - c, H - i }, { i + c, H - i }, { i, H - i - c }, { i, i + c },
	}
end
local function polyAt(pts, cum, total, d)
	d = d % total
	for i = 1, #pts do
		if d <= cum[i + 1] then
			local a, b = pts[i], pts[i % #pts + 1]
			local f = (d - cum[i]) / math.max(cum[i + 1] - cum[i], 1e-4)
			return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f
		end
	end
	return pts[1][1], pts[1][2]
end

function FXExtra.aurora(fxItems, FX)
	for i = 1, 17 do
		local n = math.random(12, 22)
		local lbl = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(14, n * 13), Position = UDim2.fromOffset(i * 42 - 30, 0),
			Font = Enum.Font.Code, TextSize = 13, TextColor3 = CURTAIN_COLORS[math.random(#CURTAIN_COLORS)],
			TextTransparency = 0.55, Text = curtainText(n), ZIndex = 30, Parent = FX,
		}, { new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }) })
		table.insert(fxItems, {
			kind = "curtain", lbl = lbl, n = n, x = i * 42 - 30,
			phase = math.random() * 6.28, rate = 0.5 + math.random() * 0.8,
		})
	end
	for _ = 1, 24 do
		local big = math.random() < 0.25
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 14),
			Text = rndc("*+.'`"), Font = Enum.Font.Code, TextSize = big and 18 or 12,
			TextColor3 = AU_STARS[math.random(#AU_STARS)], TextTransparency = 0.5, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "star", lbl = lbl, x = math.random(0, 720), y = math.random(0, 480),
			speed = big and math.random(14, 24) or math.random(4, 10),
			phase = math.random() * 6.28, rate = 1 + math.random() * 2,
		})
	end

	local _, aitem = FXExtra.auroraFrame(Main, 720, 480)
	table.insert(fxItems, aitem)
end

-- Aurora frame, reusable on any window (pw/ph = window size)
function FXExtra.auroraFrame(parent, pw, ph)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, AU_G)
	A.root.Parent = parent
	local box, round, outline, line = A.box, A.round, A.outline, A.line
	local cos, sin, rad = math.cos, math.sin, math.rad

	local outer = chamferPts(12, 26, W, H)
	local inner = chamferPts(22, 16, W, H)
	local function poly(pts, th, color, tr)
		for k = 1, #pts do
			local a, b = pts[k], pts[k % #pts + 1]
			line(a[1], a[2], b[1], b[2], th, color, tr)
		end
	end
	poly(outer, 2, AU_G, 0)
	poly(inner, 1, AU_V, 0.2)

	local function diamond(x, y, s, color, tr)
		local d = box(x, y, s, s, 45, color, tr)
		outline(d, 1, color)
		return d
	end
	local function rays(x, y, dirDeg, len, spread)
		for _, off in ipairs({ -spread, 0, spread }) do
			local r = rad(dirDeg + off)
			line(x, y, x + cos(r) * len, y + sin(r) * len, 1, AU_G, 0.15)
		end
	end
	local function edgeDetail(x1, y1, x2, y2, nx, ny)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)
		local ux, uy = dx / len, dy / len
		local k = 0
		for d = 0, len, 13 do
			local x, y = x1 + ux * d, y1 + uy * d
			line(x, y, x - nx * 10, y - ny * 10, 1, AU_V, 0.5)
			local sl = (k % 2 == 0) and 10 or 5
			line(x, y, x + nx * sl, y + ny * sl, 1, AU_G, 0.2)
			k += 1
		end
	end
	edgeDetail(60, 12, W - 60, 12, 0, -1)
	edgeDetail(60, H - 12, W - 60, H - 12, 0, 1)
	edgeDetail(12, 60, 12, H - 60, -1, 0)
	edgeDetail(W - 12, 60, W - 12, H - 60, 1, 0)

	for _, c in ipairs({ { 25, 25, -135 }, { W - 25, 25, -45 }, { 25, H - 25, 135 }, { W - 25, H - 25, 45 } }) do
		diamond(c[1], c[2], 13, AU_G, 0.55)
		diamond(c[1], c[2], 5, AU_W, 0.05)
		rays(c[1], c[2], c[3], 12, 28)
	end
	for _, m in ipairs({
		{ W / 2, 12, -90, 1, 0 }, { W / 2, H - 12, 90, 1, 0 }, { 12, H / 2, 180, 0, 1 }, { W - 12, H / 2, 0, 0, 1 },
	}) do
		diamond(m[1], m[2], 16, AU_G, 0.5)
		diamond(m[1], m[2], 6, AU_W, 0.05)
		diamond(m[1] + m[4] * 36, m[2] + m[5] * 36, 8, AU_V, 0.4)
		diamond(m[1] - m[4] * 36, m[2] - m[5] * 36, 8, AU_V, 0.4)
		rays(m[1], m[2], m[3], 10, 26)
	end

	local cum, total = { 0 }, 0
	for i = 1, #outer do
		local a, b = outer[i], outer[i % #outer + 1]
		total += math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		cum[i + 1] = total
	end
	local dots = {}
	for k = 0, 2 do
		local d = box(0, 0, 7, 7, 0, AU_W, 0)
		round(d)
		outline(d, 2, AU_G)
		dots[k + 1] = { f = d, off = total * k / 3 }
	end
	return A.root, { kind = "aframe", lbl = A.root, dots = dots, pts = outer, cum = cum, total = total }
end

-- SYNTHWAVE -----------------------------------------------------------------
local SW_PINK = Color3.fromRGB(255, 60, 190)
local SW_CYAN = Color3.fromRGB(0, 240, 255)
local SW_YEL = Color3.fromRGB(255, 220, 90)
local SW_WHITE = Color3.fromRGB(255, 235, 255)
local SW_BG = Color3.fromRGB(10, 4, 24)
local SW_STARS = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 240, 255), Color3.fromRGB(255, 120, 210) }
local SW_HOR = 290

function FXExtra.synth(fxItems, FX)
	local function put(f)
		table.insert(fxItems, { kind = "static", lbl = f })
		return f
	end
	local cx, cyS, R = 360, SW_HOR - 10, 78
	local y = cyS - R
	while y < SW_HOR do
		local mid = y + 2.5
		local half = math.sqrt(math.max(R * R - (mid - cyS) ^ 2, 0))
		if half > 2 then
			local f = math.clamp((y - (cyS - R)) / R, 0, 1)
			put(new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(cx, y), Size = UDim2.fromOffset(half * 2, 5),
				BackgroundColor3 = SW_YEL:Lerp(SW_PINK, f), BackgroundTransparency = 0.55, BorderSizePixel = 0,
				ZIndex = 30, Parent = FX,
			}))
		end
		y += 5 + 1 + (y - (cyS - R)) / R * 5
	end
	put(new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(360, SW_HOR), Size = UDim2.fromOffset(720, 2),
		BackgroundColor3 = SW_CYAN, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
	}))
	for i = -7, 7 do
		local dx, dy = i * 110, 480 - SW_HOR
		local len = math.sqrt(dx * dx + dy * dy)
		put(new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(360 + dx / 2, SW_HOR + dy / 2),
			Size = UDim2.fromOffset(len, 1), Rotation = math.deg(math.atan2(dy, dx)),
			BackgroundColor3 = SW_PINK, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
		}))
	end
	for i = 0, 7 do
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(360, SW_HOR), Size = UDim2.fromOffset(720, 1),
			BackgroundColor3 = SW_PINK, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, { kind = "sgrid", lbl = f, f = i / 8 })
	end
	for _ = 1, 22 do
		local big = math.random() < 0.25
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 14),
			Text = rndc("*+.'`"), Font = Enum.Font.Code, TextSize = big and 18 or 12,
			TextColor3 = SW_STARS[math.random(#SW_STARS)], TextTransparency = 0.5, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "star", lbl = lbl, x = math.random(0, 720), y = math.random(0, 230),
			speed = big and math.random(10, 18) or math.random(3, 8),
			phase = math.random() * 6.28, rate = 1 + math.random() * 2,
		})
	end

	local _, sitem = FXExtra.synthFrame(Main, 720, 480)
	table.insert(fxItems, sitem)
end

-- Synthwave frame, reusable on any window (pw/ph = window size)
function FXExtra.synthFrame(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, SW_PINK)
	A.root.Parent = parent
	local box, round, outline, line = A.box, A.round, A.outline, A.line
	local function neonPoly(pts, th, color)
		for k = 1, #pts do
			local a, b = pts[k], pts[k % #pts + 1]
			line(a[1], a[2], b[1], b[2], th + 5, color, 0.8)
		end
		for k = 1, #pts do
			local a, b = pts[k], pts[k % #pts + 1]
			line(a[1], a[2], b[1], b[2], th, color, 0)
		end
		for k = 1, #pts do
			local a, b = pts[k], pts[k % #pts + 1]
			line(a[1], a[2], b[1], b[2], 1, SW_WHITE, 0.4)
		end
	end
	local outer = chamferPts(14, 22, W, H)
	neonPoly(outer, 2, SW_PINK)
	neonPoly(chamferPts(24, 14, W, H), 1, SW_CYAN)
	for _, p in ipairs(outer) do
		box(p[1], p[2], 5, 5, 0, SW_WHITE, 0.1)
	end
	for _, f in ipairs({ 0.25, 0.5, 0.75 }) do
		for _, d in ipairs({ -1, 0, 1 }) do
			local ty = H * f + d * 5
			line(24, ty, 17, ty, 1, SW_CYAN, 0.2)
			line(W - 24, ty, W - 17, ty, 1, SW_CYAN, 0.2)
		end
	end
	local function tab(tx, ty, text)
		outline(box(tx, ty, 150, 18, 0, SW_BG, 0), 1, SW_CYAN)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(tx, ty), Size = UDim2.fromOffset(150, 18),
			BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 11, TextColor3 = SW_CYAN,
			ZIndex = 46, Parent = A.root,
		})
	end
	tab(W / 2, 14, topText or ">> NEON GRID <<")
	tab(W / 2, H - 14, botText or "[ SYNTH_OS ]")

	local cum, total = { 0 }, 0
	for i = 1, #outer do
		local a, b = outer[i], outer[i % #outer + 1]
		total += math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		cum[i + 1] = total
	end
	local dots = {}
	for k = 0, 3 do
		local d = box(0, 0, 8, 8, 0, SW_WHITE, 0)
		round(d)
		outline(d, 2, (k % 2 == 0) and SW_PINK or SW_CYAN)
		dots[k + 1] = { f = d, off = total * k / 4, dir = (k % 2 == 0) and 1 or -1 }
	end
	return A.root, { kind = "nframe", lbl = A.root, dots = dots, pts = outer, cum = cum, total = total }
end

-- OLDEN DAYS ------------------------------------------------------------------
local OD_BROWN = Color3.fromRGB(74, 48, 28)
local OD_BRASS = Color3.fromRGB(196, 150, 70)
local OD_INK = Color3.fromRGB(96, 62, 34)
local OD_STAIN = Color3.fromRGB(120, 80, 36)
local OD_WAX = Color3.fromRGB(140, 28, 26)
local OD_SPECKS = { Color3.fromRGB(120, 88, 56), Color3.fromRGB(150, 112, 70), Color3.fromRGB(92, 64, 40) }
local OD_FLAMES = { "  )  \n ( ) ", "  (  \n ) ( ", "  '  \n ( ) ", " ) ) \n ( ( " }

local function candleText(flame)
	return "<font color='#d86a24'>" .. flame .. "</font>\n<font color='#5a3a1e'>  |  \n [#] \n [#] \n=====</font>"
end
local function odRow(title, n, pat)
	local mid = (title ~= "") and (" " .. title .. " ") or ""
	local side = math.max(math.floor((n - #mid) / 2), 0)
	local function fill(len, rev)
		local out = table.create(len)
		for i = 1, len do
			local j = rev and (len - i) or (i - 1)
			local k = j % #pat + 1
			out[i] = pat:sub(k, k)
		end
		return table.concat(out)
	end
	return fill(side, true) .. mid .. fill(side, false)
end

local OAK_SYMBOLS = "%#@8oO"
local LEAF_SYMBOLS = "%o~,'"
local OAK_GREENS = { Color3.fromRGB(74, 104, 40), Color3.fromRGB(96, 128, 52), Color3.fromRGB(128, 150, 62) }
local OAK_BARK = Color3.fromRGB(86, 56, 30)
local OAK_FALL = {
	Color3.fromRGB(176, 122, 44), Color3.fromRGB(150, 78, 34),
	Color3.fromRGB(120, 140, 56), Color3.fromRGB(110, 70, 36),
}
local OAK_TRUNK_TEXT = table.concat({
	" \\  \\_\\ || /_/  / ",
	"  \\_  \\\\||//  _/  ",
	"     \\\\||||//     ",
	"      ||||||      ",
	"      ||||||      ",
	"     /||||||\\     ",
	"    / |||||| \\    ",
	"  _/__||||||__\\_  ",
}, "\n")

local function oakCrown(R, density)
	local lobes = {
		{ 0, -0.1 * R, 0.85 * R }, { -0.85 * R, 0.25 * R, 0.55 * R }, { 0.85 * R, 0.25 * R, 0.55 * R },
		{ -0.45 * R, -0.55 * R, 0.5 * R }, { 0.5 * R, -0.55 * R, 0.5 * R }, { 0, 0.4 * R, 0.6 * R },
	}
	local W = math.ceil(2.8 * R)
	local rows = {}
	for r = -R, R do
		local cols = {}
		for c = -W, W do
			local x, y = c / 2, r
			local inside = false
			for _, l in ipairs(lobes) do
				if (x - l[1]) ^ 2 + (y - l[2]) ^ 2 <= l[3] ^ 2 then
					inside = true
					break
				end
			end
			cols[c + W + 1] = (inside and math.random() < density) and rndc(OAK_SYMBOLS) or " "
		end
		rows[r + R + 1] = table.concat(cols)
	end
	return table.concat(rows, "\n")
end

function FXExtra.olden(fxItems, FX)
	local function put(f)
		table.insert(fxItems, { kind = "static", lbl = f })
		return f
	end
	for _ = 1, 6 do
		local s = math.random(50, 130)
		local f = put(new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.random(60, 660), math.random(80, 440)),
			Size = UDim2.fromOffset(s, s), BackgroundColor3 = OD_STAIN, BackgroundTransparency = 0.9,
			BorderSizePixel = 0, ZIndex = 30, Parent = FX,
		}))
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
		new("UIStroke", { Color = OD_STAIN, Thickness = 2, Transparency = 0.82, Parent = f })
	end
	put(new("Frame", { Position = UDim2.fromOffset(360, 0), Size = UDim2.fromOffset(1, 480), BackgroundColor3 = OD_INK, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 30, Parent = FX }))
	put(new("Frame", { Position = UDim2.fromOffset(0, 240), Size = UDim2.fromOffset(720, 1), BackgroundColor3 = OD_INK, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 30, Parent = FX }))

	for _ = 1, 22 do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 14),
			Text = rndc("'.`,"), Font = Enum.Font.Code, TextSize = math.random(12, 18),
			TextColor3 = OD_SPECKS[math.random(#OD_SPECKS)], TextTransparency = 0.45, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "ember", lbl = lbl, x = math.random(0, 720), y = math.random(0, 480),
			speed = math.random(5, 16), phase = math.random() * 6.28, rate = 0.6 + math.random() * 1.4,
		})
	end

	local candle = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(690, 474), BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), RichText = true,
		Text = candleText(OD_FLAMES[1]), Font = Enum.Font.Code, TextSize = 14, LineHeight = 0.9,
		TextColor3 = OD_INK, TextTransparency = 0.1, ZIndex = 30, Parent = FX,
	})
	table.insert(fxItems, { kind = "flame", lbl = candle, acc = 0 })

	local OAKX = 520
	local trunk = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(OAKX, 482), BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), Text = OAK_TRUNK_TEXT,
		Font = Enum.Font.Code, TextSize = 17, LineHeight = 0.9, TextColor3 = OAK_BARK,
		TextTransparency = 0.1, ZIndex = 30, Parent = FX,
	})
	table.insert(fxItems, { kind = "trunk", lbl = trunk })

	for _, ly in ipairs({
		{ R = 7, dens = 0.85, col = 2, dx = 0, dy = -80 },
		{ R = 6, dens = 0.6, col = 1, dx = -26, dy = -100 },
		{ R = 5, dens = 0.55, col = 3, dx = 34, dy = -74 },
	}) do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(OAKX + ly.dx, 480 + ly.dy),
			BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0),
			Text = oakCrown(ly.R, ly.dens), Font = Enum.Font.Code, TextSize = 14, LineHeight = 0.9,
			TextColor3 = OAK_GREENS[ly.col], TextTransparency = 0.12, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, { kind = "oakcanopy", lbl = lbl, R = ly.R, dens = ly.dens, phase = math.random() * 6.28 })
	end
	for _ = 1, 30 do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 14),
			Text = rndc(LEAF_SYMBOLS), Font = Enum.Font.Code, TextSize = math.random(12, 17),
			TextColor3 = OAK_FALL[math.random(#OAK_FALL)], TextTransparency = 0.25, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "leaf", lbl = lbl, ox = OAKX, x = OAKX + math.random(-120, 120), y = math.random(200, 480),
			speed = math.random(16, 38), drift = math.random(6, 16), phase = math.random() * 6.28,
		})
	end

	local W, H = AU_W_PX, AU_H_PX
	local A = newArt(-26, -26, W, H, OD_BRASS)
	local box, line = A.box, A.line
	box(W / 2, 13, W, 26, 0, OD_BROWN, 0.02)
	box(W / 2, H - 13, W, 26, 0, OD_BROWN, 0.02)
	box(13, H / 2, 26, H, 0, OD_BROWN, 0.02)
	box(W - 13, H / 2, 26, H, 0, OD_BROWN, 0.02)
	local function rect(m, th, tr)
		line(m, m, W - m, m, th, OD_BRASS, tr)
		line(W - m, m, W - m, H - m, th, OD_BRASS, tr)
		line(W - m, H - m, m, H - m, th, OD_BRASS, tr)
		line(m, H - m, m, m, th, OD_BRASS, tr)
	end
	rect(4, 1, 0.3)
	rect(22, 1, 0.2)
	rect(30, 1, 0.45)
	local function row(text, x, y, rot, w)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 20),
			Rotation = rot, BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 13,
			TextColor3 = OD_BRASS, ZIndex = 46, Parent = A.root,
		})
	end
	row(odRow("~ OLDEN DAYS ~", 80, "*-=-"), W / 2, 13, 0, W - 60)
	row(odRow("-=* EST. 1884 *=-", 80, "*-=-"), W / 2, H - 13, 0, W - 60)
	row(odRow("", 54, ".:o:"), 13, H / 2, 90, H - 60)
	row(odRow("", 54, ".:o:"), W - 13, H / 2, -90, H - 60)
	for _, c in ipairs({ { 13, 13 }, { W - 13, 13 }, { 13, H - 13 }, { W - 13, H - 13 } }) do
		local boss = box(c[1], c[2], 22, 22, 0, OD_BRASS, 0.05)
		A.round(boss)
		A.outline(boss, 1, OD_BROWN)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1, Text = "@", Font = Enum.Font.Code, TextSize = 16,
			TextColor3 = OD_BROWN, ZIndex = 47, Parent = A.root,
		})
	end
	line(86, H - 14, 78, H - 2, 3, OD_WAX, 0.1)
	line(94, H - 14, 102, H - 2, 3, OD_WAX, 0.1)
	local seal = box(90, H - 14, 30, 30, 0, OD_WAX, 0)
	A.round(seal)
	A.outline(seal, 2, Color3.fromRGB(96, 18, 18))
	new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(90, H - 14), Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1, Text = "O", Font = Enum.Font.Code, TextSize = 16,
		TextColor3 = Color3.fromRGB(230, 120, 110), ZIndex = 47, Parent = A.root,
	})
	table.insert(fxItems, { kind = "static", lbl = A.root })
end

-- Olden Days frame, reusable on any window (pw/ph = window size)
function FXExtra.oldenBorder(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, OD_BRASS)
	A.root.Parent = parent
	local box, line = A.box, A.line

	box(W / 2, 13, W, 26, 0, OD_BROWN, 0.02)
	box(W / 2, H - 13, W, 26, 0, OD_BROWN, 0.02)
	box(13, H / 2, 26, H, 0, OD_BROWN, 0.02)
	box(W - 13, H / 2, 26, H, 0, OD_BROWN, 0.02)

	local function rect(m, th, tr)
		line(m, m, W - m, m, th, OD_BRASS, tr)
		line(W - m, m, W - m, H - m, th, OD_BRASS, tr)
		line(W - m, H - m, m, H - m, th, OD_BRASS, tr)
		line(m, H - m, m, m, th, OD_BRASS, tr)
	end
	rect(4, 1, 0.3)
	rect(22, 1, 0.2)
	rect(30, 1, 0.45)

	local function row(text, x, y, rot, w)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 20),
			Rotation = rot, BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 13,
			TextColor3 = OD_BRASS, ZIndex = 46, Parent = A.root,
		})
	end
	local nH, nV = math.floor((W - 60) / 9), math.floor((H - 60) / 9)
	row(odRow(topText or "", nH, "*-=-"), W / 2, 13, 0, W - 60)
	row(odRow(botText or "", nH, "*-=-"), W / 2, H - 13, 0, W - 60)
	row(odRow("", nV, ".:o:"), 13, H / 2, 90, H - 60)
	row(odRow("", nV, ".:o:"), W - 13, H / 2, -90, H - 60)

	for _, c in ipairs({ { 13, 13 }, { W - 13, 13 }, { 13, H - 13 }, { W - 13, H - 13 } }) do
		local boss = box(c[1], c[2], 22, 22, 0, OD_BRASS, 0.05)
		A.round(boss)
		A.outline(boss, 1, OD_BROWN)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c[1], c[2]), Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1, Text = "@", Font = Enum.Font.Code, TextSize = 16,
			TextColor3 = OD_BROWN, ZIndex = 47, Parent = A.root,
		})
	end

	line(86, H - 14, 78, H - 2, 3, OD_WAX, 0.1)
	line(94, H - 14, 102, H - 2, 3, OD_WAX, 0.1)
	local seal = box(90, H - 14, 30, 30, 0, OD_WAX, 0)
	A.round(seal)
	A.outline(seal, 2, Color3.fromRGB(96, 18, 18))
	new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(90, H - 14), Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1, Text = "O", Font = Enum.Font.Code, TextSize = 16,
		TextColor3 = Color3.fromRGB(230, 120, 110), ZIndex = 47, Parent = A.root,
	})
	return A.root
end

-- MINI border for the command list (Sakura Tree)
local SK_PINK = Color3.fromRGB(255, 170, 205)
local SK_ROSE = Color3.fromRGB(235, 120, 160)
local SK_WHITE = Color3.fromRGB(255, 240, 247)
function FXExtra.miniBorder(parent, pw, ph, kind)
	local pad = 8
	local W, H = pw + pad * 2, ph + pad * 2
	local c1, c2, c3
	if kind == "Aurora" then
		c1, c2, c3 = AU_G, AU_V, AU_W
	elseif kind == "Synthwave" then
		c1, c2, c3 = SW_PINK, SW_CYAN, SW_WHITE
	else
		c1, c2, c3 = SK_PINK, SK_ROSE, SK_WHITE
	end
	local A = newArt(-pad, -pad, W, H, c1)
	A.root.Parent = parent
	local box, line = A.box, A.line

	local function rect(m, th, color, tr)
		line(m, m, W - m, m, th, color, tr)
		line(W - m, m, W - m, H - m, th, color, tr)
		line(W - m, H - m, m, H - m, th, color, tr)
		line(m, H - m, m, m, th, color, tr)
	end
	if kind == "Synthwave" then
		rect(4, 5, c1, 0.8) -- neon glow
	end
	rect(4, 2, c1, 0)
	rect(9, 1, c2, 0.45)

	local function stud(x, y, s)
		local d
		if kind == "Synthwave" then
			d = box(x, y, s, s, 0, c3, 0.05)
			A.outline(d, 1, c1)
		elseif kind == "Sakura Tree" then
			d = box(x, y, s, s, 0, c3, 0.05)
			A.round(d)
			A.outline(d, 1, c1)
		else
			d = box(x, y, s, s, 45, c3, 0.05)
			A.outline(d, 1, c1)
		end
	end
	for _, c in ipairs({ { 4, 4 }, { W - 4, 4 }, { 4, H - 4 }, { W - 4, H - 4 } }) do
		stud(c[1], c[2], 9)
	end
	for _, c in ipairs({ { W / 2, 4 }, { W / 2, H - 4 }, { 4, H / 2 }, { W - 4, H / 2 } }) do
		stud(c[1], c[2], 6)
	end
	A.root.Visible = false
	return A.root
end

-- JAPAN (Sakura Tree) -----------------------------------------------------------
local JP_BEAM, JP_POST, JP_GOLD, JP_RED, JP_CREAM = "#ff6a4d", "#d6402a", "#ffc85a", "#f0463c", "#fff0dc"
local function jpc(col, s)
	return "<font color='" .. col .. "'>" .. s .. "</font>"
end
local function jpTorii()
	local sp = string.rep
	return table.concat({
		jpc(JP_BEAM, "_/" .. sp("=", 13) .. "\\_"),
		jpc(JP_BEAM, "  \\" .. sp("_", 11) .. "/  "),
		jpc(JP_POST, sp(" ", 5) .. "||" .. sp(" ", 3) .. "||" .. sp(" ", 5)),
		jpc(JP_GOLD, " ====") .. jpc(JP_POST, "||") .. jpc(JP_GOLD, "===") .. jpc(JP_POST, "||") .. jpc(JP_GOLD, "==== "),
		jpc(JP_POST, sp(" ", 5) .. "||" .. sp(" ", 3) .. "||" .. sp(" ", 5)),
		jpc(JP_POST, sp(" ", 5) .. "||" .. sp(" ", 3) .. "||" .. sp(" ", 5)),
		jpc(JP_POST, sp(" ", 4) .. "_||_ _||_" .. sp(" ", 4)),
	}, "\n")
end
local function jpBanner()
	local ls = { jpc(JP_POST, "+---+") }
	for _, ch in ipairs({ "S", "A", "K", "U", "R", "A" }) do
		table.insert(ls, jpc(JP_POST, "|") .. jpc(JP_CREAM, " " .. ch .. " ") .. jpc(JP_POST, "|"))
	end
	table.insert(ls, jpc(JP_POST, "+---+"))
	table.insert(ls, jpc(JP_GOLD, "  v  "))
	return table.concat(ls, "\n")
end
local function jpLantern(n)
	local ls = {}
	for _ = 1, n do
		ls[#ls + 1] = jpc(JP_CREAM, "  |  ")
	end
	ls[#ls + 1] = jpc(JP_GOLD, " [=] ")
	ls[#ls + 1] = jpc(JP_RED, "(|||)")
	ls[#ls + 1] = jpc(JP_RED, "(|") .. jpc(JP_CREAM, "@") .. jpc(JP_RED, "|)")
	ls[#ls + 1] = jpc(JP_RED, "(|||)")
	ls[#ls + 1] = jpc(JP_GOLD, " [=] ")
	ls[#ls + 1] = jpc(JP_GOLD, "  v  ")
	return table.concat(ls, "\n")
end
function FXExtra.japan(fxItems, FX)
	local function label(parent, text, x, y, anchor, size, tr)
		return new("TextLabel", {
			AnchorPoint = anchor, Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), RichText = true, Text = text,
			Font = Enum.Font.Code, TextSize = size, LineHeight = 0.9, TextColor3 = Color3.new(1, 1, 1),
			TextTransparency = tr, ZIndex = 30, Parent = parent,
		})
	end
	table.insert(fxItems, { kind = "static", lbl = label(FX, jpTorii(), 100, 482, Vector2.new(0.5, 1), 14, 0.15) })
	table.insert(fxItems, { kind = "static", lbl = label(FX, jpBanner(), 214, 480, Vector2.new(0.5, 1), 13, 0.2) })
	for i, sp in ipairs({ { 330, 1 }, { 366, 3 }, { 402, 2 } }) do
		local hh = (sp[2] + 8) * 14
		local c = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(sp[1], 0), Size = UDim2.fromOffset(60, hh * 2),
			BackgroundTransparency = 1, ZIndex = 30, Parent = FX,
		})
		label(c, jpLantern(sp[2]), 30, hh, Vector2.new(0.5, 0), 13, 0.1)
		table.insert(fxItems, { kind = "lantern", lbl = c, phase = i * 1.3 })
	end
end

-- per-frame animation ---------------------------------------------------------
function FXExtra.step(it, t, dt, reshape)
	local k = it.kind
	if k == "curtain" then
		it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * it.rate + it.phase) * 12, 0)
		it.lbl.TextTransparency = 0.5 + 0.2 * math.sin(t * it.rate * 1.7 + it.phase)
		if reshape and math.random() < 0.25 then
			it.lbl.Text = curtainText(it.n)
		end
	elseif k == "sgrid" then
		local f = (it.f + t * 0.18) % 1
		it.lbl.Position = UDim2.fromOffset(360, SW_HOR + (480 - SW_HOR) * f ^ 2)
		it.lbl.BackgroundTransparency = 0.85 - 0.5 * f
	elseif k == "nframe" then
		local flick = (math.sin(t * 23) * math.sin(t * 7.3) > 0.94) and 0.4 or 0
		it.lbl.GroupTransparency = 0.03 + flick
		for _, d in ipairs(it.dots) do
			local x, y = polyAt(it.pts, it.cum, it.total, d.off + d.dir * t * 110)
			d.f.Position = UDim2.fromOffset(x, y)
		end
	elseif k == "ember" then
		it.y -= it.speed * dt
		if it.y < -10 then
			it.y = 490
			it.x = math.random(0, 720)
		end
		it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * 0.9 + it.phase) * 10, it.y)
		it.lbl.TextTransparency = 0.35 + 0.4 * math.sin(t * it.rate + it.phase) ^ 2
	elseif k == "flame" then
		it.acc += dt
		if it.acc > 0.12 then
			it.acc = 0
			it.lbl.Text = candleText(OD_FLAMES[math.random(#OD_FLAMES)])
		end
	elseif k == "lantern" then
		it.lbl.Rotation = math.sin(t * 0.9 + it.phase) * 7
	elseif k == "oakcanopy" then
		it.lbl.Rotation = math.sin(t * 0.8 + it.phase) * 1.5
		it.lbl.TextTransparency = 0.12 + 0.08 * math.sin(t * 1.3 + it.phase)
		if reshape and math.random() < 0.25 then
			it.lbl.Text = oakCrown(it.R, it.dens)
		end
	elseif k == "leaf" then
		it.y += it.speed * dt
		it.x -= it.drift * dt
		if it.y > 490 or it.x < -10 then
			it.y = math.random(200, 300)
			it.x = it.ox + math.random(-120, 120)
			it.lbl.Text = rndc(LEAF_SYMBOLS)
		end
		it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * 1.4 + it.phase) * 10, it.y)
		it.lbl.Rotation = (t * 60 + it.phase * 40) % 360
	elseif k == "snow" then
		it.y += it.speed * dt
		if it.y > 490 then
			it.y = -10
			it.x = math.random(0, 720)
		end
		it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * 1.1 + it.phase) * 9, it.y)
		it.lbl.Rotation = (t * 30 + it.phase * 40) % 360
	elseif k == "corona" then
		it.st.Transparency = math.clamp(it.base + 0.18 * math.sin(t * 0.9 + it.phase), 0, 1)
	elseif k == "aframe" then
		it.lbl.GroupTransparency = 0.04 + 0.05 * math.sin(t * 1.3)
		for _, d in ipairs(it.dots) do
			local x, y = polyAt(it.pts, it.cum, it.total, d.off + t * 70)
			d.f.Position = UDim2.fromOffset(x, y)
		end
	end
end

-- ECLIPSE (banded manuscript frame like Olden Days, but a midnight star chart) ---------
local EC = {
	BAND = Color3.fromRGB(30, 20, 52), SILVER = Color3.fromRGB(200, 196, 224), CORONA = Color3.fromRGB(255, 150, 60),
	EMBER = Color3.fromRGB(255, 210, 140), VOID = Color3.fromRGB(4, 4, 10),
}

function FXExtra.eclipseBorder(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, EC.SILVER)
	A.root.Parent = parent
	local box, line = A.box, A.line

	box(W / 2, 13, W, 26, 0, EC.BAND, 0.02)
	box(W / 2, H - 13, W, 26, 0, EC.BAND, 0.02)
	box(13, H / 2, 26, H, 0, EC.BAND, 0.02)
	box(W - 13, H / 2, 26, H, 0, EC.BAND, 0.02)

	local function rect(m, th, color, tr)
		line(m, m, W - m, m, th, color, tr)
		line(W - m, m, W - m, H - m, th, color, tr)
		line(W - m, H - m, m, H - m, th, color, tr)
		line(m, H - m, m, m, th, color, tr)
	end
	rect(4, 1, EC.SILVER, 0.3)
	rect(22, 1, EC.CORONA, 0.25)
	rect(30, 1, EC.SILVER, 0.5)

	-- star-chart degree ticks between the two inner lines
	for x = 44, W - 44, 18 do
		line(x, 23, x, 29, 1, EC.SILVER, 0.55)
		line(x, H - 23, x, H - 29, 1, EC.SILVER, 0.55)
	end
	for y = 44, H - 44, 18 do
		line(23, y, 29, y, 1, EC.SILVER, 0.55)
		line(W - 23, y, W - 29, y, 1, EC.SILVER, 0.55)
	end

	local function row(text, x, y, rot, w)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 20),
			Rotation = rot, BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 12,
			TextColor3 = EC.SILVER, TextTransparency = 0.15, ZIndex = 46, Parent = A.root,
		})
	end
	local nH, nV = math.floor((W - 60) / 9), math.floor((H - 60) / 9)
	row(odRow(topText or "", nH, ". * "), W / 2, 13, 0, W - 60)
	row(odRow(botText or "", nH, "o. "), W / 2, H - 13, 0, W - 60)
	row(odRow("", nV, ". : "), 13, H / 2, 90, H - 60)
	row(odRow("", nV, ". : "), W - 13, H / 2, -90, H - 60)

	-- an eclipse in every corner: black disc, glowing corona ring
	for _, c in ipairs({ { 13, 13 }, { W - 13, 13 }, { 13, H - 13 }, { W - 13, H - 13 } }) do
		local halo = box(c[1], c[2], 28, 28, 0, EC.CORONA, 1)
		A.round(halo)
		A.outline(halo, 1, EC.CORONA)
		halo.ZIndex = 47
		local disc = box(c[1], c[2], 20, 20, 0, EC.VOID, 0)
		A.round(disc)
		A.outline(disc, 2, EC.CORONA)
		disc.ZIndex = 48
	end

	-- moon phases on the top band (new, crescent, full, crescent, new)
	local phases = { 0, 7, false, -7, 0 }
	for i, off in ipairs(phases) do
		local x = W - 150 + (i - 1) * 20
		local moon = box(x, 13, 16, 16, 0, EC.SILVER, 0)
		A.round(moon)
		A.outline(moon, 1, EC.CORONA)
		moon.ZIndex = 47
		if off then
			local shade = box(x + off, 13, 16, 16, 0, EC.BAND, 0)
			A.round(shade)
			shade.ZIndex = 48
		end
	end

	-- total-eclipse emblem on the bottom band (where Olden Days has its wax seal)
	local ring = box(90, H - 13, 34, 34, 0, EC.CORONA, 1)
	A.round(ring)
	A.outline(ring, 2, EC.CORONA)
	ring.ZIndex = 47
	local core = box(90, H - 13, 26, 26, 0, EC.VOID, 0)
	A.round(core)
	A.outline(core, 1, EC.EMBER)
	core.ZIndex = 48
	return A.root
end

-- main-window effect: twinkling stars, a big eclipse with a pulsing corona, and the chart frame
function FXExtra.eclipse(fxItems, FX)
	local starCols = { EC.SILVER, EC.EMBER, Color3.fromRGB(255, 255, 255) }
	for _ = 1, 40 do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12),
			Text = rndc(".'`*+"), Font = Enum.Font.Code, TextSize = math.random(10, 15),
			TextColor3 = starCols[math.random(#starCols)], TextTransparency = 0.5, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "star", lbl = lbl, x = math.random(0, 720), y = math.random(0, 480),
			speed = math.random(2, 7), phase = math.random() * 6.28, rate = 0.8 + math.random() * 1.6,
		})
	end
	local cx, cy = 590, 130
	local function circle(size, fill, ftr)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = fill, BackgroundTransparency = ftr, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
		})
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
		return f
	end
	for i, r in ipairs({ { 205, 1, 0.9, 3 }, { 180, 1, 0.78, 2 }, { 156, 1, 0.55, 3 } }) do
		local ring = circle(r[1], EC.CORONA, r[2])
		local st = new("UIStroke", { Color = EC.CORONA, Thickness = r[4], Transparency = r[3], Parent = ring })
		table.insert(fxItems, { kind = "corona", lbl = ring, st = st, base = r[3], phase = i * 1.3 })
	end
	local disc = circle(140, EC.VOID, 0.12)
	new("UIStroke", { Color = EC.EMBER, Thickness = 1, Transparency = 0.35, Parent = disc })
	table.insert(fxItems, { kind = "static", lbl = disc })
	table.insert(fxItems, { kind = "static", lbl = FXExtra.eclipseBorder(Main, 720, 480, "~ ECLIPSE ~", "-=* TOTALITY *=-") })
end
-- ANCHOR (gold + navy: nautical banded frame, snowy mountain made of symbols) ---------
local AN = {
	BAND = Color3.fromRGB(10, 24, 52), GOLD = Color3.fromRGB(240, 190, 70), CREAM = Color3.fromRGB(255, 232, 170),
	DEEP = Color3.fromRGB(4, 10, 26), SNOW = "#f4f8ff", ROCK = "#7f92c4", ROCK2 = "#4f66a8", EDGE = "#f0be46",
}

function FXExtra.anchorBorder(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, AN.GOLD)
	A.root.Parent = parent
	local box, line = A.box, A.line

	box(W / 2, 13, W, 26, 0, AN.BAND, 0.02)
	box(W / 2, H - 13, W, 26, 0, AN.BAND, 0.02)
	box(13, H / 2, 26, H, 0, AN.BAND, 0.02)
	box(W - 13, H / 2, 26, H, 0, AN.BAND, 0.02)

	local function rect(m, th, color, tr)
		line(m, m, W - m, m, th, color, tr)
		line(W - m, m, W - m, H - m, th, color, tr)
		line(W - m, H - m, m, H - m, th, color, tr)
		line(m, H - m, m, m, th, color, tr)
	end
	rect(4, 1, AN.GOLD, 0.3)
	rect(22, 2, AN.GOLD, 0.2)
	rect(30, 1, AN.GOLD, 0.5)

	-- rope: slanted strands between the two inner lines
	for x = 46, W - 46, 14 do
		line(x, 24, x + 5, 28, 1, AN.CREAM, 0.5)
		line(x, H - 24, x + 5, H - 28, 1, AN.CREAM, 0.5)
	end
	for y = 46, H - 46, 14 do
		line(24, y, 28, y + 5, 1, AN.CREAM, 0.5)
		line(W - 24, y, W - 28, y + 5, 1, AN.CREAM, 0.5)
	end

	local function row(text, x, y, rot, w)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 20),
			Rotation = rot, BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 12,
			TextColor3 = AN.GOLD, TextTransparency = 0.12, ZIndex = 46, Parent = A.root,
		})
	end
	local nH, nV = math.floor((W - 60) / 9), math.floor((H - 60) / 9)
	row(odRow(topText or "", nH, "^ ~ "), W / 2, 13, 0, W - 60)
	row(odRow(botText or "", nH, "~ - "), W / 2, H - 13, 0, W - 60)
	row(odRow("", nV, ". ~ "), 13, H / 2, 90, H - 60)
	row(odRow("", nV, ". ~ "), W - 13, H / 2, -90, H - 60)

	local function top(f, z)
		f.ZIndex = z or 48
		return f
	end
	-- ship's wheels in the corners
	for _, c in ipairs({ { 13, 13 }, { W - 13, 13 }, { 13, H - 13 }, { W - 13, H - 13 } }) do
		local x, y = c[1], c[2]
		local ring = box(x, y, 24, 24, 0, AN.DEEP, 0)
		A.round(ring)
		A.outline(ring, 2, AN.GOLD)
		top(ring, 47)
		top(line(x - 10, y, x + 10, y, 1, AN.GOLD, 0))
		top(line(x, y - 10, x, y + 10, 1, AN.GOLD, 0))
		top(line(x - 7, y - 7, x + 7, y + 7, 1, AN.GOLD, 0))
		top(line(x - 7, y + 7, x + 7, y - 7, 1, AN.GOLD, 0))
		local hub = box(x, y, 6, 6, 0, AN.CREAM, 0)
		A.round(hub)
		top(hub, 49)
	end

	-- anchor emblem on the bottom band (where Olden Days has its wax seal)
	local ex, ey = 90, H - 13
	local seal = box(ex, ey, 30, 30, 0, AN.DEEP, 0)
	A.round(seal)
	A.outline(seal, 2, AN.GOLD)
	top(seal, 47)
	local ringTop = box(ex, ey - 9, 6, 6, 0, AN.DEEP, 1)
	A.round(ringTop)
	A.outline(ringTop, 1, AN.CREAM)
	top(ringTop)
	top(line(ex, ey - 6, ex, ey + 9, 2, AN.CREAM, 0))
	top(line(ex - 5, ey - 2, ex + 5, ey - 2, 2, AN.CREAM, 0))
	top(line(ex, ey + 9, ex - 8, ey + 3, 2, AN.CREAM, 0))
	top(line(ex, ey + 9, ex + 8, ey + 3, 2, AN.CREAM, 0))
	top(line(ex - 8, ey + 3, ex - 8, ey + 0, 2, AN.CREAM, 0))
	top(line(ex + 8, ey + 3, ex + 8, ey + 0, 2, AN.CREAM, 0))

	-- compass on the bottom right
	local cx, cy = W - 90, H - 13
	local disc = box(cx, cy, 30, 30, 0, AN.DEEP, 0)
	A.round(disc)
	A.outline(disc, 2, AN.GOLD)
	top(disc, 47)
	local dia = box(cx, cy, 14, 14, 45, AN.DEEP, 1)
	A.outline(dia, 1, AN.CREAM)
	top(dia)
	top(line(cx - 12, cy, cx + 12, cy, 1, AN.GOLD, 0))
	top(line(cx, cy - 12, cx, cy + 12, 1, AN.GOLD, 0))
	local needle = box(cx, cy, 4, 4, 45, AN.CREAM, 0)
	top(needle, 49)
	return A.root
end

-- a mountain drawn only with symbols: gold outline, jagged snow cap, rocky slopes
local function mountainText(h, snow)
	local noise = {}
	for c = -h * 2, h * 2 do
		noise[c] = math.random(-1, 1)
	end
	local rows = {}
	for r = 0, h - 1 do
		local hw = math.floor(r * 1.4) + 1
		local runs, curCol, cur = {}, nil, {}
		local function put(col, ch)
			if col ~= curCol then
				if curCol then
					table.insert(runs, "<font color='" .. curCol .. "'>" .. table.concat(cur) .. "</font>")
				end
				curCol, cur = col, {}
			end
			table.insert(cur, ch)
		end
		for c = -hw, hw do
			if c == -hw then
				put(AN.EDGE, "/")
			elseif c == hw then
				put(AN.EDGE, "\\")
			elseif r <= snow + noise[c] then
				put(AN.SNOW, rndc("*.o'+*"))
			elseif math.abs(c) <= 1 and r > snow then
				put(AN.EDGE, "^")
			else
				put((c + r) % 5 == 0 and AN.ROCK2 or AN.ROCK, rndc("#%^:;#"))
			end
		end
		table.insert(runs, "<font color='" .. curCol .. "'>" .. table.concat(cur) .. "</font>")
		rows[r + 1] = table.concat(runs)
	end
	return table.concat(rows, "\n")
end

-- main-window effect: gold stars, a snowy symbol mountain range, falling snow, and the nautical frame
function FXExtra.anchor(fxItems, FX)
	local starCols = { AN.GOLD, AN.CREAM, Color3.fromRGB(255, 255, 255) }
	for _ = 1, 16 do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12),
			Text = rndc(".'`*+"), Font = Enum.Font.Code, TextSize = math.random(10, 15),
			TextColor3 = starCols[math.random(#starCols)], TextTransparency = 0.5, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "star", lbl = lbl, x = math.random(0, 720), y = math.random(10, 220),
			speed = math.random(2, 6), phase = math.random() * 6.28, rate = 0.8 + math.random() * 1.6,
		})
	end
	for _, m in ipairs({ { x = 395, h = 11, snow = 3 }, { x = 545, h = 17, snow = 5 } }) do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(m.x, 484), BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), RichText = true,
			Text = mountainText(m.h, m.snow), Font = Enum.Font.Code, TextSize = 12, LineHeight = 0.9,
			TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.35, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, { kind = "static", lbl = lbl })
	end
	for _ = 1, 40 do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(12, 12),
			Text = rndc("*.o'"), Font = Enum.Font.Code, TextSize = math.random(10, 16),
			TextColor3 = Color3.fromRGB(240, 246, 255), TextTransparency = 0.35, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "snow", lbl = lbl, x = math.random(0, 720), y = math.random(0, 480),
			speed = math.random(14, 34), phase = math.random() * 6.28,
		})
	end
	table.insert(fxItems, { kind = "static", lbl = FXExtra.anchorBorder(Main, 720, 480, "~ ANCHOR ~", "-=* HOLD FAST *=-") })
end
end -- extra theme art

----------------------------------------------------------------------
-- THEME EFFECTS (Sakura Tree + the extras above)
----------------------------------------------------------------------
local setThemeFX
do
local FX_W, FX_H = 720, 480

local FX = new("Frame", {
	Name = "FX", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	ClipsDescendants = true, ZIndex = 30, Parent = Main,
})
local fxItems, fxConn = {}, nil

local function clearFX()
	if fxConn then
		fxConn:Disconnect()
		fxConn = nil
	end
	for _, it in ipairs(fxItems) do
		it.lbl:Destroy()
	end
	table.clear(fxItems)
end

local SAKURA_SYMBOLS = "@%&*8o"
local PETAL_SYMBOLS = "*o,~'"
local SAKURA_PAL = {
	pinks = { Color3.fromRGB(255, 192, 214), Color3.fromRGB(255, 150, 190), Color3.fromRGB(255, 225, 236) },
	trunk = Color3.fromRGB(150, 90, 70),
}
local TRUNK_TEXT = table.concat({
	" \\  ||  / ",
	"  \\ || /  ",
	"   \\||/   ",
	"    ||    ",
	"    ||    ",
	"   /||    ",
	"   ||\\   ",
	"  _/||\\_  ",
}, "\n")

local function sakuraText(R, density)
	local lobes = {
		{ 0, 0, 0.8 * R }, { -0.55 * R, 0.2 * R, 0.55 * R },
		{ 0.55 * R, 0.2 * R, 0.6 * R }, { 0, -0.4 * R, 0.55 * R },
	}
	local W = math.ceil(2.4 * R)
	local rows = {}
	for r = -R, R do
		local cols = {}
		for c = -W, W do
			local x, y = c / 2, r
			local inside = false
			for _, l in ipairs(lobes) do
				if (x - l[1]) ^ 2 + (y - l[2]) ^ 2 <= l[3] ^ 2 then
					inside = true
					break
				end
			end
			cols[c + W + 1] = (inside and math.random() < density) and rndChar(SAKURA_SYMBOLS) or " "
		end
		rows[r + R + 1] = table.concat(cols)
	end
	return table.concat(rows, "\n")
end

local function buildSakura()
	local pal = SAKURA_PAL
	local cx = FX_W - 150
	local trunk = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(cx, FX_H + 2),
		BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0),
		Text = TRUNK_TEXT, Font = Enum.Font.Code, TextSize = 17, LineHeight = 0.9,
		TextColor3 = pal.trunk, TextTransparency = 0.3, ZIndex = 30, Parent = FX,
	})
	table.insert(fxItems, { kind = "trunk", lbl = trunk })
	for _, ly in ipairs({
		{ R = 7, dens = 0.8, col = 2, dx = 0, dy = -80 },
		{ R = 6, dens = 0.5, col = 1, dx = -18, dy = -105 },
		{ R = 5, dens = 0.45, col = 3, dx = 30, dy = -72 },
	}) do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(cx + ly.dx, FX_H + ly.dy),
			BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0),
			Text = sakuraText(ly.R, ly.dens), Font = Enum.Font.Code, TextSize = 14, LineHeight = 0.9,
			TextColor3 = pal.pinks[ly.col], TextTransparency = 0.3, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, { kind = "canopy", lbl = lbl, R = ly.R, dens = ly.dens, phase = math.random() * 6.28 })
	end
	for _ = 1, 45 do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 14),
			Text = rndChar(PETAL_SYMBOLS), Font = Enum.Font.Code, TextSize = math.random(12, 18),
			TextColor3 = pal.pinks[math.random(#pal.pinks)], TextTransparency = 0.35, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "petal", lbl = lbl, x = math.random(0, FX_W), y = math.random(0, FX_H),
			speed = math.random(18, 45), drift = math.random(6, 16), phase = math.random() * 6.28,
		})
	end
	FXExtra.japan(fxItems, FX)
end

local EXTRA_KINDS = {
	curtain = true, aframe = true, sgrid = true, nframe = true,
	ember = true, flame = true, lantern = true, oakcanopy = true, leaf = true, corona = true, snow = true,
}

function setThemeFX(name)
	clearFX()
	if not State.FX then
		return
	end
	if name == "Sakura Tree" then
		buildSakura()
	elseif name == "Aurora" then
		FXExtra.aurora(fxItems, FX)
	elseif name == "Synthwave" then
		FXExtra.synth(fxItems, FX)
	elseif name == "Olden Days" then
		FXExtra.olden(fxItems, FX)
	elseif name == "Eclipse" then
		FXExtra.eclipse(fxItems, FX)
	elseif name == "Anchor" then
		FXExtra.anchor(fxItems, FX)
	else
		return
	end
	local t, shimmer = 0, 0
	fxConn = RunService.RenderStepped:Connect(function(dt)
		if not Main.Visible then
			return
		end
		t += dt
		shimmer += dt
		local reshape = shimmer > 0.4
		if reshape then
			shimmer = 0
		end
		for _, it in ipairs(fxItems) do
			local k = it.kind
			if k == "canopy" then
				it.lbl.Rotation = math.sin(t * 0.8 + it.phase) * 1.5
				it.lbl.TextTransparency = 0.3 + 0.08 * math.sin(t * 1.3 + it.phase)
				if reshape and math.random() < 0.25 then
					it.lbl.Text = sakuraText(it.R, it.dens)
				end
			elseif k == "trunk" then
				it.lbl.Rotation = math.sin(t * 0.8) * 0.4
			elseif k == "petal" then
				it.y += it.speed * dt
				it.x -= it.drift * dt
				if it.y > FX_H + 10 or it.x < -10 then
					it.y = -10
					it.x = math.random(FX_W // 3, FX_W + 40)
					it.lbl.Text = rndChar(PETAL_SYMBOLS)
				end
				it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * 1.4 + it.phase) * 10, it.y)
				it.lbl.Rotation = (t * 60 + it.phase * 40) % 360
			elseif k == "star" then
				it.x -= it.speed * dt
				if it.x < -10 then
					it.x = FX_W + 10
					it.y = math.random(0, FX_H)
				end
				it.lbl.Position = UDim2.fromOffset(it.x, it.y)
				it.lbl.TextTransparency = 0.5 + 0.35 * math.sin(t * it.rate + it.phase)
			elseif EXTRA_KINDS[k] then
				FXExtra.step(it, t, dt, reshape)
			end
		end
	end)
end
end -- fx block

-- scanlines (over the effects, under the frame art)
do
	local sl = new("Frame", {
		Name = "Scanlines", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 40, Parent = Main,
	}, { new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for i = 1, 120 do
		new("Frame", {
			Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.9,
			BorderSizePixel = 0, ZIndex = 40, LayoutOrder = i, Parent = sl,
		})
	end
end

----------------------------------------------------------------------
-- THEME SWITCHING
----------------------------------------------------------------------
local function applyTheme(name, force) -- force = skip the secret lock (used by the tiny owner buttons)
	local def = Themes[name]
	if not def then
		return false
	end
	if SecretThemes[name] and not SecretUnlocked and not force then
		return false
	end
	for k, c in pairs(def.colors) do
		Theme[k] = c
	end
	for k, pair in pairs(def.grad) do
		Grad[k] = pair
	end
	CurrentThemeName = name

	for i = #Bound, 1, -1 do
		local b = Bound[i]
		if b.inst.Parent then
			b.inst[b.prop] = Theme[b.key]
		else
			table.remove(Bound, i)
		end
	end
	for i = #Fades, 1, -1 do
		local f = Fades[i]
		if f.g.Parent then
			f.g.Color = ColorSequence.new(Grad[f.key][1], Grad[f.key][2])
		else
			table.remove(Fades, i)
		end
	end
	for _, x in ipairs(lines) do
		x.lbl.Text = render(x.tpl)
	end
	local scan = Main:FindFirstChild("Scanlines")
	if scan then
		scan.Visible = (name ~= "Terminal")
	end
	CmdBorderHook(name)
	RefreshSettings()
	setThemeFX(name)
	return true
end

----------------------------------------------------------------------
-- COMMANDS
----------------------------------------------------------------------
local function resolveTheme(arg)
	local l = arg:lower()
	if l:find("eclipse") or l:find("lunar") or l:find("moon") then
		return "Eclipse"
	elseif l:find("anchor") or l:find("navy") or l:find("snow") or l:find("mountain") then
		return "Anchor"
	elseif l:find("olden") or l:find("vintage") or l:find("sepia") then
		return "Olden Days"
	elseif l:find("aurora") then
		return "Aurora"
	elseif l:find("synth") or l:find("neon") or l:find("retro") then
		return "Synthwave"
	elseif l:find("terminal") or l:find("default") or l:find("black") or l:find("cmd") then
		return "Terminal"
	elseif l:find("sakura") then
		return "Sakura Tree"
	end
end

local function unlockSecret()
	if SecretUnlocked then
		addLine("{S}secret themes already unlocked.{/}")
		return
	end
	SecretUnlocked = true
	State.RevealSecrets()
	addLine("{A}[ OK ]{/} ACCESS GRANTED - secret themes unlocked:")
	addLine("{S}  " .. table.concat(SecretOrder, ", ") .. "{/}")
end

local function listThemes()
	addLine("{A}available themes{/}")
	local function row(name, secret)
		local locked = secret and not SecretUnlocked
		local mark = (name == CurrentThemeName) and "{A}[*]{/}" or "[ ]"
		local pv = Themes[name].preview
		local swatch = ("<font color='%s'>##</font><font color='%s'>##</font>"):format(hex(pv[1]), hex(pv[2]))
		addLine(("  %s %s %s%s"):format(mark, swatch, esc(name), locked and "  {S}(locked){/}" or ""))
	end
	for _, n in ipairs(ThemeOrder) do
		row(n, false)
	end
	if SecretUnlocked then
		for _, n in ipairs(SecretOrder) do
			row(n, true)
		end
	end
end

local function palette()
	addLine("{A}palette: " .. esc(CurrentThemeName) .. "{/}")
	for _, key in ipairs({ "Bg", "Panel", "Elem", "Stroke", "StrokeOn", "Text", "Sub", "Accent" }) do
		local c = Theme[key]
		addLine(("  <font color='%s'>[####]</font> %-9s %s"):format(hex(c), key, hex(c)))
	end
end

-- AIMBOT + ESP ------------------------------------------------------------------
local AIMBOT_KEY, ESP_KEY = KeyUtil.make("Aimbot"), KeyUtil.make("ESP")
local AIM_HOLD = KeyUtil.make("AimHold") -- hold to aim (while AimHold is on)
local Aim = { On = false, FOV = 150, Smooth = 0.35, Hold = true, Team = true, Wall = true, ShowFOV = true, Head = true }
local setAimbot, setESP
local ESPOpt = { On = false, Highlight = true, Text = true }
local FREECAM_KEY = KeyUtil.make("Freecam")
local Freecam = { On = false, Speed = 48 }
local setFreecam
local NOCLIP_KEY = KeyUtil.make("Noclip")
local Noclip = { On = false, Full = false }
local setNoclip

local function parseBool(arg)
	local l = tostring(arg):lower()
	if l == "true" or l == "on" or l == "1" or l == "yes" then
		return true
	elseif l == "false" or l == "off" or l == "0" or l == "no" then
		return false
	end
	return nil -- toggle
end

do
	local ROLE_TOOLS = { Murderer = "Knife", Sheriff = "Gun" }
	local ROLE_COLORS = {
		Murderer = Color3.fromRGB(255, 70, 70),
		Sheriff = Color3.fromRGB(80, 150, 255),
		Innocent = Color3.fromRGB(90, 220, 130),
	}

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

	-- ESP (Highlight + name / distance / health billboard). Roblox draws ~31 Highlights at once. -----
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
		RefreshSettings()
		addLine("{A}[ OK ]{/} esp: " .. (v and "on" or "off") .. "  {S}(key " .. ESP_KEY.Name .. "){/}")
		Notify("ESP", v and ("enabled  (key " .. ESP_KEY.Name .. ")") or "disabled", 2)
	end

	-- Aimbot (camera assist, FOV circle around the cursor) ------------------------------------------
	pcall(function()
		local oldOverlay = PlayerGui:FindFirstChild("TerminalThemesOverlay")
		if oldOverlay then
			oldOverlay:Destroy()
		end
	end)
	local Overlay = new("ScreenGui", {
		Name = "TerminalThemesOverlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 99, Parent = PlayerGui,
	})
	local FOVCircle = new("Frame", {
		Name = "FOV", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
		Size = UDim2.fromOffset(300, 300), Visible = false, Parent = Overlay,
	}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke("Accent", 1.5) })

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

	pcall(function()
		RunService:UnbindFromRenderStep("TerminalAimbot")
	end)
	RunService:BindToRenderStep("TerminalAimbot", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = Workspace.CurrentCamera
		local show = Aim.On and Aim.ShowFOV
		FOVCircle.Visible = show
		if show then
			local m = UIS:GetMouseLocation()
			FOVCircle.Position = UDim2.fromOffset(m.X, m.Y)
			FOVCircle.Size = UDim2.fromOffset(Aim.FOV * 2, Aim.FOV * 2)
		end
		if not (Aim.On and cam) or Freecam.On then
			return
		end
		if Aim.Hold and not isBindDown(AIM_HOLD) then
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
		RefreshSettings()
		addLine("{A}[ OK ]{/} aimbot: " .. (v and "on" or "off") .. "  {S}(key " .. AIMBOT_KEY.Name
			.. ((v and Aim.Hold) and ", hold aim key" or "") .. "){/}")
		Notify("Aimbot", v and ("enabled  (key " .. AIMBOT_KEY.Name .. ((Aim.Hold) and ", hold aim key" or "") .. ")") or "disabled", 2)
	end
end

local function help()
	for _, s in ipairs({
		"{S}type commands in the box below, or in the Roblox chat starting with >_{/}",
		"{A}>_TerminalCommand=True{/}  full command list window",
		"{A}>_TerminalSettings=True{/}  adds a settings TAB inside this window (aimbot / ESP / freecam options)",
		"{A}>_Theme=<name>{/}  {A}>_Themes{/}  {A}>_Palette{/}",
		"{A}>_Aimbot=True{/} (key E)  {A}>_ESP=True{/} (key H)  {A}>_AimHold=True/False{/}",
		"{A}>_Freecam=True{/} (key M)  {A}>_Noclip=True{/} (key N)  {A}>_Keybind=<command> <key>{/}",
		"{A}>_FX=True/False{/}  {A}>_Clear{/}  {A}>_Hide{/}  {A}>_Show{/}",
	}) do
		addLine(s)
	end
end

local UIHidden, miniWasOpen = false, false

local CMD_LIST = {
	{ h = "GENERAL" },
	{ ">_TerminalCommand=True / False", "open (or close) this command list. Alias: >_Commands" },
	{ ">_TerminalSettings=True / False", "adds (or removes) a SETTINGS tab inside the terminal window: aimbot FOV, strength, toggles, ESP, freecam and key binds. Alias: >_Settings" },
	{ ">_Notifications=True / False", "pop-up notifications (bottom right) when you switch aimbot, ESP, freecam, noclip, aim hold or effects on / off. Also a switch in the settings tab (WINDOW). Default: on. Aliases: >_Notify, >_Toasts" },
	{ ">_Help", "short help in the terminal log" },
	{ ">_Hide", "hides ALL windows (terminal, command list). Aliases: >_Exit, >_Close" },
	{ ">_Show", "brings the windows back. Alias: >_Open. The UI key (Enter by default) does the same" },
	{ ">_Menu", "show / hide the terminal window only (leaves the [ TERMINAL ] button)" },
	{ ">_Clear", "wipe the terminal log. Alias: >_Cls" },
	{ h = "COMBAT" },
	{ ">_Aimbot=True / False", "aimbot on or off. Key E toggles it. Hold right mouse to aim" },
	{ ">_AimHold=True / False", "True: aim only while the aim key is held. False: always aim while on" },
	{ ">_ESP=True / False", "player ESP in each player's TEAM COLOR with the team name. Key H toggles it" },
	{ ">_Freecam=True / False", "free camera. Key M. WASD + Space/Ctrl to fly, Shift = fast, hold right mouse to look, scroll = speed" },
	{ ">_Noclip=True / False", "walk through walls (R6 and R15) but still stand on floors. Key N. >_Noclip=Full also drops you through floors" },
	{ ">_Keybind=<command> <key>", "rebind a key, e.g. >_Keybind=Noclip C (aimbot / esp / freecam / noclip need a single letter; ui and aimhold can use any key, aimhold also rmb). Commands: aimbot, esp, freecam, noclip, ui, aimhold. >_Keybind alone lists them" },
	{ h = "THEMES" },
	{ ">_ThemeMenu=True / False", "adds (or removes) a THEMES tab. Secret themes only show up in it after the reveal code (last line of this list). Click a theme to apply it" },
	{ ">_Themes", "list every theme and show which is active. Alias: >_Ls" },
	{ ">_Theme=<name>", "Terminal (default). Secret themes work once revealed" },
	{ ">_Palette", "print the colors of the current theme" },
	{ ">_FX=True / False", "theme effects on or off" },
	{ h = "SECRET" },
	{ ">_Theme=SakuraTree", "secret theme (locked until the reveal code is sent). Also: sakura" },
	{ ">_Theme=OldenDays", "secret theme. Also: olden, vintage, sepia" },
	{ ">_Theme=Aurora", "secret theme" },
	{ ">_Theme=Synthwave", "secret theme. Also: synth, neon, retro" },
	{ ">_Theme=Anchor", "secret theme (gold + navy, snowy mountain made of symbols, nautical frame). Also: navy, snow, mountain" },
	{ ">_Theme=Eclipse", "secret theme (midnight + corona, aged chart frame). Also: lunar, moon" },
	{ ">_ImportBackup=True", "startup password only" },
	{ ">_ConsolePermission=True", "startup password only" },
	{ ">_root@owner:~$ panel", "startup password only" },
	{ ">_root@owner:~$ commands", "SECRET COMMAND: opens this command list" },
	{ "[o] button (terminal)", "tiny button in the bottom right corner of the terminal: applies Olden Days" },
	{ "[o] button (startup)", "VERY tiny button in the top right corner of the password screen: turns the Olden Days look on / off for the password area" },
	{ "[auto] button", "on the startup screen: types the third access code for you" },
	{ h = "KEYS" },
	{ "E / H / M / N", "aimbot / ESP / freecam / noclip (rebind with >_Keybind=<command> <key> or in the settings tab). Right mouse = aim. Enter = show / hide the UI. Up / Down in the box = command history. Windows are moved by dragging the small minimap box on their title bar" },
	{ "chat", "every command also works in the Roblox chat when it starts with >_" },
	{ tiny = true, ">_root@owner:~$ consoletheme", "reveals the secret themes in the THEMES tab and unlocks the theme commands" },
}

local CmdUI, CmdUIOpen, CmdFrame
do
	local fs = stroke("Stroke", 1)
	local Frame = new("Frame", {
		Name = "CommandList", Size = UDim2.fromOffset(470, 400), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 70, 0.5, 40), BorderSizePixel = 0, Active = true, Visible = false,
		ZIndex = 10, Parent = Gui,
	}, { fs })
	fade(Frame, "Card", 90, 0)
	CmdFrame = Frame
	-- per-theme border: Aurora / Synthwave use the SAME full frames as the main window,
	-- Olden Days its full frame, Sakura Tree a mini border, nothing on the default Terminal theme
	local auRoot, auItem = FXExtra.auroraFrame(Frame, 470, 400)
	local swRoot, swItem = FXExtra.synthFrame(Frame, 470, 400, ">> COMMANDS <<", "[ SYNTH_OS ]")
	local anRoot = FXExtra.anchorBorder(Frame, 470, 400, "~ COMMANDS ~", "-=* HOLD FAST *=-")
	local ecRoot = FXExtra.eclipseBorder(Frame, 470, 400, "~ COMMANDS ~", "-=* TOTALITY *=-")
	local cmdAnim = { ["Aurora"] = auItem, ["Synthwave"] = swItem }
	local cmdBorders = {
		["Olden Days"] = FXExtra.oldenBorder(Frame, 470, 400, "~ COMMANDS ~", "-=* EST. 1884 *=-"),
		["Aurora"] = auRoot,
		["Synthwave"] = swRoot,
		["Anchor"] = anRoot,
		["Eclipse"] = ecRoot,
		["Sakura Tree"] = FXExtra.miniBorder(Frame, 470, 400, "Sakura Tree"),
	}
	cmdBorders["Olden Days"].Visible = false
	CmdBorderHook = function(name)
		for n, root in pairs(cmdBorders) do
			root.Visible = (n == name)
		end
	end
	CmdBorderHook(CurrentThemeName)
	local cmdT = 0
	RunService.RenderStepped:Connect(function(dt)
		if not Frame.Visible then
			return
		end
		local it = cmdAnim[CurrentThemeName]
		if it then
			cmdT += dt
			FXExtra.step(it, cmdT, dt, false)
		end
	end)
	local sc = new("UIScale", { Scale = baseScale, Parent = Frame })

	local header = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, ZIndex = 10, Parent = Frame })
	local title = new("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -50, 1, 0), BackgroundTransparency = 1,
		Text = "> ALL COMMANDS", Font = Enum.Font.Code, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 10, Parent = header,
	})
	bind(title, "TextColor3", "Text")
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(24, 24),
		Text = "X", Font = Enum.Font.Code, TextSize = 13, AutoButtonColor = false, ZIndex = 11, Parent = header,
	}, { stroke("Stroke") })
	bind(close, "BackgroundColor3", "Elem")
	bind(close, "TextColor3", "Sub")

	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 38), Size = UDim2.new(1, -20, 1, -48), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 10, Parent = Frame,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	bind(list, "ScrollBarImageColor3", "Accent")

	for i, e in ipairs(CMD_LIST) do
		if e.tiny then
			local row = new("Frame", {
				Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				LayoutOrder = i, ZIndex = 10, Parent = list,
			}, { new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
			local c = new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 13), BackgroundTransparency = 1, Text = e[1], Font = Enum.Font.Code,
				TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, ZIndex = 10, Parent = row,
			})
			bind(c, "TextColor3", "Sub")
			local d = new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				Text = "  " .. e[2], Font = Enum.Font.Code, TextSize = 9, TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
				LayoutOrder = 2, ZIndex = 10, Parent = row,
			})
			bind(d, "TextColor3", "Sub")
		elseif e.h then
			local hl = new("TextLabel", {
				Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Text = "-- " .. e.h .. " --",
				Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = i, ZIndex = 10, Parent = list,
			})
			bind(hl, "TextColor3", "Text")
		else
			local row = new("Frame", {
				Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				LayoutOrder = i, ZIndex = 10, Parent = list,
			}, { new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
			local c = new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = e[1], Font = Enum.Font.Code,
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, ZIndex = 10, Parent = row,
			})
			bind(c, "TextColor3", "Accent")
			local d = new("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				Text = "  " .. e[2], Font = Enum.Font.Code, TextSize = 12, TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
				LayoutOrder = 2, ZIndex = 10, Parent = row,
			})
			bind(d, "TextColor3", "Sub")
		end
	end

	close.Activated:Connect(function()
		Frame.Visible = false
	end)
	dragHandle(Frame, header, UDim2.new(1, -40, 0.5, 0), 12)
	function CmdUI(v)
		if v == nil then
			v = not Frame.Visible
		end
		Frame.Visible = v
		if v then
			sc.Scale = baseScale * 0.92
			tween(sc, { Scale = baseScale }, 0.18)
		end
	end
	function CmdUIOpen()
		return Frame.Visible
	end
	OnMainHidden = function()
		Frame.Visible = false
	end
end

----------------------------------------------------------------------
-- SETTINGS TAB (>_TerminalSettings=True adds a tab INSIDE the main window)
-- one compact card per hack: AIMBOT, ESP, FREECAM, NOCLIP, WINDOW
----------------------------------------------------------------------
local SettingsUI, SettingsUIOpen, ThemeUI, ThemeUIOpen
do
	local Tabs = new("Frame", {
		Name = "Tabs", Position = UDim2.fromOffset(12, 32), Size = UDim2.fromOffset(696, 22),
		BackgroundTransparency = 1, ZIndex = 36, Parent = Main,
	})
	local function tabBtn(text, x, w)
		return new("TextButton", {
			Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, 20), Text = text, Font = Enum.Font.Code,
			TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 37, Parent = Tabs,
		}, { stroke("Stroke") })
	end
	local TermTab = tabBtn("terminal", 0, 90)
	local SetTab = tabBtn("settings", 94, 90)
	local SetClose = tabBtn("x", 188, 20)
	SetTab.Visible, SetClose.Visible = false, false

	local ThemeTab = tabBtn("themes", 212, 90)
	local ThemeClose = tabBtn("x", 306, 20)
	ThemeTab.Visible, ThemeClose.Visible = false, false

	local ThemePage = new("Frame", {
		Name = "ThemePage", Position = UDim2.fromOffset(12, 58), Size = UDim2.fromOffset(696, 370),
		BackgroundTransparency = 1, Visible = false, ZIndex = 35, Parent = Main,
	})
	local ThemeList = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 35, Parent = ThemePage,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	bind(ThemeList, "ScrollBarImageColor3", "Accent")

	local Page = new("Frame", {
		Name = "SettingsPage", Position = UDim2.fromOffset(12, 58), Size = UDim2.fromOffset(696, 370),
		BackgroundTransparency = 1, Visible = false, ZIndex = 35, Parent = Main,
	})
	local list = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 35, Parent = Page,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	bind(list, "ScrollBarImageColor3", "Accent")

	local current = "terminal"
	local function paint(b, active)
		b.BackgroundColor3 = active and Theme.Accent or Theme.Elem
		b.TextColor3 = active and Theme.AccentText or Theme.Sub
	end
	local function TabRefresh()
		paint(TermTab, current == "terminal")
		paint(SetTab, current == "settings")
		paint(ThemeTab, current == "themes")
		paint(SetClose, false)
		paint(ThemeClose, false)
	end
	local function showTab(name)
		current = name
		Log.Visible = (name == "terminal")
		Page.Visible = (name == "settings")
		ThemePage.Visible = (name == "themes")
		TabRefresh()
	end
	TermTab.Activated:Connect(function()
		showTab("terminal")
	end)
	SetTab.Activated:Connect(function()
		showTab("settings")
	end)
	ThemeTab.Activated:Connect(function()
		showTab("themes")
	end)

	local refreshers, order = {}, 0
	local function nextOrder()
		order += 1
		return order
	end
	local function addRefresh(f)
		table.insert(refreshers, f)
		f()
	end

	-- theme rows for the THEMES tab (every theme, secret ones included)
	do
		local all = {}
		for _, n in ipairs(ThemeOrder) do table.insert(all, n) end
		for _, n in ipairs(SecretOrder) do table.insert(all, n) end

		for i, name in ipairs(all) do
			local pv = Themes[name].preview
			local btn = new("TextButton", {
				Size = UDim2.new(1, -6, 0, 34), BorderSizePixel = 0, AutoButtonColor = false, Text = "",
				LayoutOrder = i, ZIndex = 36, Parent = ThemeList,
			}, { stroke("Stroke") })
			bind(btn, "BackgroundColor3", "Panel")
			new("Frame", {
				Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = pv[1],
				BorderSizePixel = 0, ZIndex = 37, Parent = btn,
			})
			new("Frame", {
				Position = UDim2.fromOffset(28, 8), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = pv[2],
				BorderSizePixel = 0, ZIndex = 37, Parent = btn,
			})
			local lb = new("TextLabel", {
				Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -66, 1, 0), BackgroundTransparency = 1,
				Font = Enum.Font.Code, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
				Text = name, ZIndex = 37, Parent = btn,
			})
			if SecretThemes[name] then
				btn.Visible = SecretUnlocked
				local prev = State.RevealSecrets
				State.RevealSecrets = function()
					prev()
					btn.Visible = true
				end
			end
			btn.Activated:Connect(function()
				applyTheme(name)
			end)
			addRefresh(function()
				local active = (name == CurrentThemeName)
				lb.Text = (active and "[*] " or "[ ] ") .. name
				lb.TextColor3 = active and Theme.Accent or Theme.Text
			end)
		end
	end

	-- two columns of cards ---------------------------------------------------
	local Cols = new("Frame", {
		Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		ZIndex = 21, Parent = list,
	}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local function column(o)
		return new("Frame", {
			Size = UDim2.new(0.5, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			LayoutOrder = o, ZIndex = 21, Parent = Cols,
		}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local ColL, ColR = column(1), column(2)
	local cur = ColL

	local function section(text, col)
		local card = new("Frame", {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
			BackgroundTransparency = 0.35, LayoutOrder = nextOrder(), ZIndex = 21, Parent = col,
		}, {
			stroke("Stroke"),
			new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }),
			new("UIPadding", {
				PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 6),
				PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
			}),
		})
		bind(card, "BackgroundColor3", "Panel")
		local hd = new("TextLabel", {
			Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "[ " .. text .. " ]",
			Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = 0, ZIndex = 22, Parent = card,
		})
		bind(hd, "TextColor3", "Accent")
		cur = card
	end

	local function rowLabel(row, text)
		local lb = new("TextLabel", {
			Size = UDim2.new(1, -96, 0, 18), BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code,
			TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22, Parent = row,
		})
		bind(lb, "TextColor3", "Text")
		return lb
	end

	local function toggleRow(label, get, set)
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = nextOrder(), ZIndex = 22, Parent = cur })
		rowLabel(row, label)
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(34, 16),
			Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 23, Parent = row,
		}, { stroke("Stroke"), new("UICorner", { CornerRadius = UDim.new(0, 3) }) })
		local knob = new("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(12, 12),
			BorderSizePixel = 0, ZIndex = 24, Parent = btn,
		}, { new("UICorner", { CornerRadius = UDim.new(0, 2) }) })
		local function refresh()
			local on = get()
			btn.BackgroundColor3 = on and Theme.Accent or Theme.Off
			knob.BackgroundColor3 = on and Theme.AccentText or Theme.KnobOff
			tween(knob, { Position = on and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) }, 0.12)
		end
		btn.Activated:Connect(function()
			set(not get())
			refresh()
		end)
		addRefresh(refresh)
	end

	local function sliderRow(label, min, max, step, get, set, fmt)
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = nextOrder(), ZIndex = 22, Parent = cur })
		rowLabel(row, label)
		local vl = new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(90, 18),
			BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 22, Parent = row,
		})
		bind(vl, "TextColor3", "Accent")
		local hit = new("Frame", {
			Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 12), BackgroundTransparency = 1,
			Active = true, ZIndex = 23, Parent = row,
		})
		local bar = new("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 4),
			BorderSizePixel = 0, ZIndex = 23, Parent = hit,
		}, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		bind(bar, "BackgroundColor3", "Off")
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, ZIndex = 24, Parent = bar },
			{ new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		bind(fill, "BackgroundColor3", "Accent")

		local function refresh()
			local a = math.clamp((get() - min) / (max - min), 0, 1)
			fill.Size = UDim2.fromScale(a, 1)
			vl.Text = fmt(get())
		end
		local dragging = false
		local function setFromX(x)
			local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
			local v = math.floor((min + a * (max - min)) / step + 0.5) * step
			set(tonumber(string.format("%.3f", math.clamp(v, min, max))))
			refresh()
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
		addRefresh(refresh)
	end

	local KEY_SHORT = {
		MouseButton1 = "LMB", MouseButton2 = "RMB", MouseButton3 = "MMB", Return = "Enter",
		KeypadEnter = "NumEnter", RightShift = "RShift", LeftShift = "LShift",
		RightControl = "RCtrl", LeftControl = "LCtrl",
	}
	-- mode: nil = single letter, "key" = any keyboard key, "aim" = keyboard key or mouse button
	local function keyRow(label, get, set, mode)
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = nextOrder(), ZIndex = 22, Parent = cur })
		rowLabel(row, label)
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(mode and 66 or 40, 16),
			Font = Enum.Font.Code, TextSize = 11, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 23, Parent = row,
		}, { stroke("Stroke") })
		bind(btn, "BackgroundColor3", "Elem")
		bind(btn, "TextColor3", "Accent")
		local function refresh()
			local n = get().Name
			btn.Text = KEY_SHORT[n] or n
		end
		-- click, then press the key (letters only unless this row allows more). Esc cancels.
		btn.Activated:Connect(function()
			btn.Text = "..."
			State.BindListen = function(key)
				if key ~= Enum.KeyCode.Escape then
					if mode == nil then
						local k, why = KeyUtil.valid(key)
						if k then
							set(k)
						else
							addLine("{S}[ XX ] " .. why .. "{/}")
						end
					elseif key.EnumType == Enum.KeyCode or (mode == "aim" and KeyUtil.isMouseAim(key)) then
						set(key)
					else
						addLine("{S}[ XX ] pick a keyboard key{/}")
					end
				end
				refresh()
				RefreshSettings()
			end
		end)
		addRefresh(refresh)
	end

	-- AIMBOT (left column) ----------------------------------------------
	section("AIMBOT", ColL)
	toggleRow("Aimbot", function() return Aim.On end, function(v) setAimbot(v) end)
	toggleRow("Hold key to aim", function() return Aim.Hold end, function(v) Aim.Hold = v end)
	toggleRow("Show FOV circle", function() return Aim.ShowFOV end, function(v) Aim.ShowFOV = v end)
	toggleRow("Target head", function() return Aim.Head end, function(v) Aim.Head = v end)
	toggleRow("Wall check", function() return Aim.Wall end, function(v) Aim.Wall = v end)
	sliderRow("FOV radius", 20, 500, 5, function() return Aim.FOV end, function(v) Aim.FOV = v end,
		function(v) return v .. " px" end)
	sliderRow("Strength (1 = snap)", 0.05, 1, 0.05, function() return Aim.Smooth end, function(v) Aim.Smooth = v end,
		function(v) return string.format("%.2f", v) end)
	keyRow("Aim hold key", function() return AIM_HOLD end, function(v) AIM_HOLD = v end, "aim")
	keyRow("Aimbot key", function() return AIMBOT_KEY end, function(v) AIMBOT_KEY = v end)

	-- ESP (right column) --------------------------------------------------
	section("ESP", ColR)
	toggleRow("ESP", function() return ESPOpt.On end, function(v) setESP(v) end)
	toggleRow("Highlight fill", function() return ESPOpt.Highlight end, function(v) ESPOpt.Highlight = v end)
	toggleRow("Name / HP tag", function() return ESPOpt.Text end, function(v) ESPOpt.Text = v end)
	keyRow("ESP key", function() return ESP_KEY end, function(v) ESP_KEY = v end)

	-- FREECAM ---------------------------------------------------------------
	section("FREECAM", ColR)
	toggleRow("Freecam", function() return Freecam.On end, function(v) setFreecam(v) end)
	sliderRow("Speed", 8, 300, 4, function() return Freecam.Speed end, function(v) Freecam.Speed = v end,
		function(v) return v .. " st/s" end)
	keyRow("Freecam key", function() return FREECAM_KEY end, function(v) FREECAM_KEY = v end)

	-- NOCLIP ----------------------------------------------------------------
	section("NOCLIP", ColR)
	toggleRow("Noclip (walk through walls)", function() return Noclip.On end, function(v) setNoclip(v) end)
	toggleRow("Full noclip (floors too)", function() return Noclip.Full end, function(v) Noclip.Full = v end)
	keyRow("Noclip key", function() return NOCLIP_KEY end, function(v) NOCLIP_KEY = v end)

	-- WINDOW ----------------------------------------------------------------
	section("WINDOW", ColR)
	toggleRow("Notifications (toasts)", function() return State.Notifications end, function(v)
		State.Notifications = v
		addLine("{A}[ OK ]{/} notifications: " .. (v and "on" or "off"))
		if v then
			Notify("Notifications", "enabled", 2)
		end
	end)
	keyRow("UI toggle key", function() return TOGGLE_KEY end, function(v) TOGGLE_KEY = v end, "key")

	RefreshSettings = function()
		for _, f in ipairs(refreshers) do
			f()
		end
		TabRefresh()
	end

	function SettingsUI(v)
		if v == nil then
			v = not SetTab.Visible
		end
		SetTab.Visible, SetClose.Visible = v, v
		showTab(v and "settings" or "terminal")
		if v then
			RefreshSettings()
		end
	end
	function SettingsUIOpen()
		return SetTab.Visible
	end
	function ThemeUI(v)
		if v == nil then
			v = not ThemeTab.Visible
		end
		ThemeTab.Visible, ThemeClose.Visible = v, v
		showTab(v and "themes" or "terminal")
		if v then
			RefreshSettings()
		end
	end
	function ThemeUIOpen()
		return ThemeTab.Visible
	end
	SetClose.Activated:Connect(function()
		SettingsUI(false)
	end)
	ThemeClose.Activated:Connect(function()
		ThemeUI(false)
	end)
	TabRefresh()
end

----------------------------------------------------------------------
-- FREECAM (>_Freecam=True, key M): WASD, Space / Ctrl = up / down, Shift = fast,
-- hold right mouse to look, scroll wheel = speed
----------------------------------------------------------------------
do
	local CAS = game:GetService("ContextActionService")
	local yaw, pitch, pos = 0, 0, Vector3.zero
	local savedType, savedSubject
	local SINK_KEYS = {
		Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
		Enum.KeyCode.Space, Enum.KeyCode.LeftControl, Enum.KeyCode.LeftShift,
	}
	local function sink()
		return Enum.ContextActionResult.Sink
	end

	local function step(dt)
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local typing = UIS:GetFocusedTextBox() ~= nil
		if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and not typing then
			UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
			local d = UIS:GetMouseDelta()
			yaw -= math.rad(d.X * 0.25)
			pitch = math.clamp(pitch - math.rad(d.Y * 0.25), -1.5, 1.5)
		else
			UIS.MouseBehavior = Enum.MouseBehavior.Default
		end
		local rot = CFrame.fromOrientation(pitch, yaw, 0)
		local dir = Vector3.zero
		if not typing then
			if UIS:IsKeyDown(Enum.KeyCode.W) then dir += rot.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= rot.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.D) then dir += rot.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= rot.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
			if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
		end
		if dir.Magnitude > 0 then
			pos += dir.Unit * Freecam.Speed * (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 3 or 1) * dt
		end
		cam.CFrame = CFrame.new(pos) * rot
	end

	function setFreecam(v)
		if v == nil then
			v = not Freecam.On
		end
		local cam = Workspace.CurrentCamera
		if v and not Freecam.On then
			if not cam then
				return addLine("{S}[ XX ] no camera.{/}")
			end
			savedType, savedSubject = cam.CameraType, cam.CameraSubject
			local rx, ry = cam.CFrame:ToOrientation()
			pitch, yaw, pos = rx, ry, cam.CFrame.Position
			Freecam.On = true
			CAS:BindActionAtPriority("TerminalFreecamSink", sink, false, Enum.ContextActionPriority.High.Value, table.unpack(SINK_KEYS))
			RunService:BindToRenderStep("TerminalFreecam", Enum.RenderPriority.Camera.Value + 2, step)
		elseif not v and Freecam.On then
			Freecam.On = false
			pcall(function()
				RunService:UnbindFromRenderStep("TerminalFreecam")
			end)
			CAS:UnbindAction("TerminalFreecamSink")
			UIS.MouseBehavior = Enum.MouseBehavior.Default
			if cam then
				cam.CameraType = (savedType and savedType ~= Enum.CameraType.Scriptable) and savedType or Enum.CameraType.Custom
				local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
				cam.CameraSubject = savedSubject or hum
			end
		end
		RefreshSettings()
		addLine("{A}[ OK ]{/} freecam: " .. (Freecam.On and "on" or "off") .. "  {S}(key " .. FREECAM_KEY.Name
			.. (Freecam.On and ", WASD / Space / Ctrl, hold right mouse to look, scroll = speed" or "") .. "){/}")
		Notify("Freecam", Freecam.On and ("enabled  (key " .. FREECAM_KEY.Name .. ")") or "disabled", 2)
	end

	UIS.InputChanged:Connect(function(i)
		if Freecam.On and i.UserInputType == Enum.UserInputType.MouseWheel then
			Freecam.Speed = math.clamp(math.floor(Freecam.Speed * (1 + 0.12 * i.Position.Z)), 4, 400)
			RefreshSettings()
		end
	end)
end

----------------------------------------------------------------------
-- NOCLIP (>_Noclip=True, key N) - works on R6 and R15.
-- Wall mode (default): your own body is untouched, so R6 and R15 behave the same. Every anchored part
-- touching you from the knees up gets CanCollide off on YOUR client only, so you walk through walls
-- but still stand on floors. Full mode (Noclip.Full) also disables your own parts (you fall through floors).
----------------------------------------------------------------------
do
	local noclipTouched = {} -- character parts made non-solid (full mode)
	local noclipWorld = {}   -- walls made passable (wall mode)
	local NOCLIP_OP = OverlapParams.new()
	NOCLIP_OP.FilterType = Enum.RaycastFilterType.Exclude

	local function restoreNoclipChar()
		if next(noclipTouched) then
			for part in pairs(noclipTouched) do
				if part and part.Parent then
					part.CanCollide = true
				end
			end
			table.clear(noclipTouched)
		end
	end

	local function restoreNoclipWorld(keep)
		for part in pairs(noclipWorld) do
			if not (keep and keep[part]) then
				if part.Parent then
					part.CanCollide = true
				end
				noclipWorld[part] = nil
			end
		end
	end

	RunService.Stepped:Connect(function()
		local char = LocalPlayer.Character
		if Noclip.On and char then
			if Noclip.Full then
				restoreNoclipWorld()
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") and part.CanCollide then
						noclipTouched[part] = true
						part.CanCollide = false
					end
				end
			else
				restoreNoclipChar()
				local cf, size = char:GetBoundingBox()
				local width = math.max(size.X, size.Z) + 3
				local bottom = cf.Position.Y - size.Y / 2 + 1.2 -- skip the feet so the floor stays solid
				local top = cf.Position.Y + size.Y / 2 + 0.5
				local boxCF = CFrame.new(cf.Position.X, (bottom + top) / 2, cf.Position.Z)
				NOCLIP_OP.FilterDescendantsInstances = { char }
				local seen = {}
				for _, part in ipairs(Workspace:GetPartBoundsInBox(boxCF, Vector3.new(width, top - bottom, width), NOCLIP_OP)) do
					if part.Anchored and (part.CanCollide or noclipWorld[part]) then
						seen[part] = true
						noclipWorld[part] = true
						part.CanCollide = false
					end
				end
				restoreNoclipWorld(seen)
			end
		else
			restoreNoclipChar()
			restoreNoclipWorld()
		end
	end)

	function setNoclip(v)
		if v == nil then
			v = not Noclip.On
		end
		Noclip.On = v
		RefreshSettings()
		addLine("{A}[ OK ]{/} noclip: " .. (v and (Noclip.Full and "on (full)" or "on") or "off") .. "  {S}(key " .. NOCLIP_KEY.Name .. "){/}")
		Notify("Noclip", v and ((Noclip.Full and "enabled (full)" or "enabled") .. "  (key " .. NOCLIP_KEY.Name .. ")") or "disabled", 2)
	end
end

----------------------------------------------------------------------
-- KEYBIND COMMAND (>_Keybind=<command> <key>)
----------------------------------------------------------------------
local Binds = {
	aimbot = { kind = "letter", get = function() return AIMBOT_KEY end, set = function(k) AIMBOT_KEY = k end },
	esp = { kind = "letter", get = function() return ESP_KEY end, set = function(k) ESP_KEY = k end },
	freecam = { kind = "letter", get = function() return FREECAM_KEY end, set = function(k) FREECAM_KEY = k end },
	noclip = { kind = "letter", get = function() return NOCLIP_KEY end, set = function(k) NOCLIP_KEY = k end },
	ui = { kind = "key", get = function() return TOGGLE_KEY end, set = function(k) TOGGLE_KEY = k end },
	aimhold = { kind = "aim", get = function() return AIM_HOLD end, set = function(k) AIM_HOLD = k end },
}
local BindOrder = { "aimbot", "esp", "freecam", "noclip", "ui", "aimhold" }
local BindAlias = { menu = "ui", toggle = "ui", hold = "aimhold", aimkey = "aimhold", fc = "freecam", nc = "noclip" }
local KeyAlias = {
	rmb = Enum.UserInputType.MouseButton2, rightmouse = Enum.UserInputType.MouseButton2, mouse2 = Enum.UserInputType.MouseButton2,
	lmb = Enum.UserInputType.MouseButton1, leftmouse = Enum.UserInputType.MouseButton1, mouse1 = Enum.UserInputType.MouseButton1,
	mmb = Enum.UserInputType.MouseButton3, mouse3 = Enum.UserInputType.MouseButton3,
	enter = Enum.KeyCode.Return, rightenter = Enum.KeyCode.Return, ["return"] = Enum.KeyCode.Return,
	keypadenter = Enum.KeyCode.KeypadEnter, numenter = Enum.KeyCode.KeypadEnter,
	shift = Enum.KeyCode.LeftShift, ctrl = Enum.KeyCode.LeftControl, alt = Enum.KeyCode.LeftAlt,
}

local function resolveKey(s)
	local l = (s:gsub("[%s_]", "")):lower()
	if KeyAlias[l] then
		return KeyAlias[l]
	end
	if #l == 1 and l:match("^%a$") then
		return Enum.KeyCode[l:upper()]
	end
	for _, k in ipairs(Enum.KeyCode:GetEnumItems()) do
		if k.Name:lower() == l then
			return k
		end
	end
end

local function listBinds()
	addLine("{A}keybinds{/}  {S}usage: >_Keybind=<command> <key>   e.g. >_Keybind=Freecam P  (aimbot / esp / freecam / noclip = one letter){/}")
	for _, n in ipairs(BindOrder) do
		addLine(("  %-8s %s"):format(n, Binds[n].get().Name))
	end
end

local function setBind(c, k)
	c = c:lower()
	c = BindAlias[c] or c
	local b = Binds[c]
	if not b then
		return addLine("{S}unknown command '" .. esc(c) .. "'. bindable: aimbot, esp, freecam, noclip, ui, aimhold{/}")
	end
	local key = resolveKey(k)
	if not key then
		return addLine("{S}[ XX ] unknown key '" .. esc(k) .. "'{/}")
	end
	if b.kind == "letter" then
		local ok, why = KeyUtil.valid(key)
		if not ok then
			return addLine("{S}[ XX ] " .. c .. ": " .. why .. "{/}")
		end
	elseif key.EnumType ~= Enum.KeyCode and not (b.kind == "aim" and KeyUtil.isMouseAim(key)) then
		return addLine("{S}[ XX ] " .. c .. " needs a keyboard key{/}")
	end
	b.set(key)
	RefreshSettings()
	addLine("{A}[ OK ]{/} keybind: " .. c .. " = " .. key.Name)
end

-- hide / show ALL windows (terminal + command list)
local function hideAll()
	miniWasOpen = CmdUIOpen()
	CmdUI(false)
	OpenBtn.Visible = false
	Main.Visible = false
	UIHidden = true
end

local function showAll()
	UIHidden = false
	setMenu(true)
	if miniWasOpen then
		CmdUI(true)
	end
end

local function runCommand(raw)
	raw = trim(raw)
	if raw == "" then
		return
	end
	if not Unlocked then
		if not tryUnlock(raw) then
			addLine("{S}[ !! ] locked. enter an access code first.{/}")
		end
		return
	end
	addLine("{A}user@terminal:~${/} " .. esc(raw))

	local given = normalizeCode(raw)
	if given == normalizeCode(REVEAL_CODE) or given == normalizeCode(REVEAL_CODE:sub(#PREFIX + 1)) then
		return unlockSecret()
	end
	for _, code in ipairs(ACCESS_CODES) do
		if given == normalizeCode(code) then
			return addLine("{S}already granted.{/}")
		end
	end

	if given == normalizeCode(CONSOLE_CODE) then
		CmdUI(true)
		return addLine("{A}[ OK ]{/} command list")
	end

	local cmd = raw
	if cmd:sub(1, #PREFIX) == PREFIX then
		cmd = trim(cmd:sub(#PREFIX + 1))
	end
	local name, arg = cmd:match("^([%w_]+)[%s=]*(.*)$")
	if not name then
		return addLine("{S}unknown command. type help{/}")
	end
	name, arg = name:lower(), trim(arg)

	if name == "terminalcommand" or name == "commands" then
		CmdUI(parseBool(arg))
		addLine("{A}[ OK ]{/} command list")
	elseif name == "terminalsettings" or name == "settings" then
		local v = parseBool(arg)
		if v ~= false then
			if UIHidden then
				showAll()
			elseif not Main.Visible then
				setMenu(true)
			end
		end
		SettingsUI(v)
		addLine("{A}[ OK ]{/} settings tab: " .. (SettingsUIOpen() and "open" or "closed"))
	elseif name == "thememenu" then
		local v = parseBool(arg)
		if v ~= false then
			if UIHidden then
				showAll()
			elseif not Main.Visible then
				setMenu(true)
			end
		end
		ThemeUI(v)
		addLine("{A}[ OK ]{/} theme menu: " .. (ThemeUIOpen() and "open" or "closed"))
	elseif name == "freecam" then
		setFreecam(parseBool(arg))
	elseif name == "noclip" then
		if arg:lower() == "full" then
			Noclip.Full = true
			RefreshSettings()
			setNoclip(true)
		else
			setNoclip(parseBool(arg))
		end
	elseif name == "keybind" or name == "keybinds" or name == "bind" then
		local c, k = (arg:gsub("[()]", "")):match("^%s*([%w_]+)[%s=,]+(%S+)")
		if c then
			setBind(c, k)
		else
			listBinds()
		end
	elseif name == "aimbot" then
		setAimbot(parseBool(arg))
	elseif name == "aimhold" then
		local v = parseBool(arg)
		if v == nil then
			v = not Aim.Hold
		end
		Aim.Hold = v
		RefreshSettings()
		addLine("{A}[ OK ]{/} aim hold: " .. (v and "on (hold the aim key)" or "off (always aims while on)"))
		Notify("Aim hold", v and "on  (hold the aim key)" or "off  (always aims while on)", 2)
	elseif name == "esp" then
		setESP(parseBool(arg))
	elseif name == "help" or name == "?" then
		help()
	elseif name == "themes" or name == "ls" then
		listThemes()
	elseif name == "theme" then
		local target = resolveTheme(arg)
		if not target then
			return addLine("{S}usage: theme <name>   (see: themes){/}")
		end
		if applyTheme(target) then
			addLine("{A}[ OK ]{/} theme: " .. esc(target))
		else
			addLine("{S}[ XX ] locked.{/}")
		end
	elseif name == "notifications" or name == "notify" or name == "toasts" then
		local v = parseBool(arg)
		if v == nil then
			v = not State.Notifications
		end
		State.Notifications = v
		RefreshSettings()
		addLine("{A}[ OK ]{/} notifications: " .. (v and "on" or "off"))
		if v then
			Notify("Notifications", "enabled", 2)
		end
	elseif name == "fx" then
		local l = arg:lower()
		State.FX = not (l == "off" or l == "false" or l == "0")
		setThemeFX(CurrentThemeName)
		addLine("{A}[ OK ]{/} effects: " .. (State.FX and "on" or "off"))
		Notify("Effects", State.FX and "enabled" or "disabled", 2)
	elseif name == "palette" then
		palette()
	elseif name == "clear" or name == "cls" then
		clearLog()
	elseif name == "hide" or name == "exit" or name == "close" then
		hideAll()
	elseif name == "show" or name == "open" then
		showAll()
	elseif name == "menu" then
		if UIHidden then
			showAll()
		else
			setMenu()
		end
	elseif name == "importbackup" or name == "consolepermission" then
		addLine("{S}already granted.{/}")
	else
		addLine("{S}unknown command '" .. esc(name) .. "'. type help{/}")
	end
end

-- tiny Olden Days button (bottom right corner of the window) ------------------
do
	local tiny = new("TextButton", {
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -6), Size = UDim2.fromOffset(14, 14),
		Text = "o", Font = Enum.Font.Code, TextSize = 10, AutoButtonColor = false, ZIndex = 60, Parent = Main,
	}, { stroke("Stroke") })
	bind(tiny, "BackgroundColor3", "Elem")
	bind(tiny, "TextColor3", "Sub")
	tiny.Activated:Connect(function()
		if applyTheme("Olden Days", true) then
			addLine("{A}[ OK ]{/} theme: Olden Days")
		end
	end)
end

-- chat commands (type them in the Roblox chat, starting with >_) -------------
local TextChatService = game:GetService("TextChatService")
local lastCmd, lastT = "", 0

-- TextChatService escapes special characters (">" becomes "&gt;"), so undo that first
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
	msg = trim(unescape(msg))
	if msg:sub(1, #PREFIX) ~= PREFIX then
		return
	end
	-- several detection paths can fire for one message; run it once
	if msg == lastCmd and os.clock() - lastT < 0.4 then
		return
	end
	lastCmd, lastT = msg, os.clock()
	runCommand(msg)
end

LocalPlayer.Chatted:Connect(handleChat)
pcall(function()
	TextChatService.SendingMessage:Connect(function(m)
		handleChat(m.Text)
	end)
end)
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
	-- hide your own command messages from your chat window
	pcall(function()
		local general = channels:FindFirstChild("RBXGeneral")
		if general then
			general.ShouldDeliverCallback = function(message)
				local mine = message.TextSource and message.TextSource.UserId == LocalPlayer.UserId
				if mine and unescape(message.Text):sub(1, #PREFIX) == PREFIX then
					return false
				end
				return true
			end
		end
	end)
end)

-- bottom command box: Enter runs the command (the ">_" prefix is optional). Up / Down = history.
local history, histIdx = {}, 0
Input.FocusLost:Connect(function(enter)
	if not enter then
		return
	end
	local text = Input.Text
	Input.Text = ""
	if trim(text) == "" then
		return
	end
	table.insert(history, text)
	histIdx = #history + 1
	runCommand(text)
end)

UIS.InputBegan:Connect(function(input, gpe)
	if not Unlocked then
		return
	end
	-- a settings-tab key button is waiting for a letter
	if State.BindListen then
		local cb = State.BindListen
		if input.UserInputType == Enum.UserInputType.Keyboard then
			State.BindListen = nil
			cb(input.KeyCode)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
			State.BindListen = nil
			cb(input.UserInputType)
		end
		return
	end
	if Input:IsFocused() then
		if input.KeyCode == Enum.KeyCode.Up and #history > 0 then
			histIdx = math.max(histIdx - 1, 1)
			Input.Text = history[histIdx]
			Input.CursorPosition = #Input.Text + 1
		elseif input.KeyCode == Enum.KeyCode.Down and #history > 0 then
			histIdx = math.min(histIdx + 1, #history + 1)
			Input.Text = history[histIdx] or ""
			Input.CursorPosition = #Input.Text + 1
		end
		return
	end
	if gpe then
		return
	end
	if input.KeyCode == TOGGLE_KEY or (TOGGLE_KEY == Enum.KeyCode.Return and input.KeyCode == Enum.KeyCode.KeypadEnter) then
		if UIHidden then
			showAll()
		else
			setMenu()
		end
	elseif input.KeyCode == AIMBOT_KEY then
		setAimbot()
	elseif input.KeyCode == ESP_KEY then
		setESP()
	elseif input.KeyCode == FREECAM_KEY then
		setFreecam()
	elseif input.KeyCode == NOCLIP_KEY then
		setNoclip()
	end
end)

----------------------------------------------------------------------
-- BOOT
----------------------------------------------------------------------
setThemeFX(CurrentThemeName)
do
	local scan = Main:FindFirstChild("Scanlines")
	if scan then
		scan.Visible = (CurrentThemeName ~= "Terminal")
	end
end
task.spawn(function()
	local function add(t, w)
		addLine(t)
		task.wait(w or 0.08)
	end

	-- PASSWORD STARTUP: nothing works until one of the access codes is entered (or sent in chat)
	if not Unlocked then
		local cover = new("Frame", {
			Name = "StartupGate", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0, Active = true, ZIndex = 70, Parent = Main,
		})
		local glog = new("TextLabel", {
			Position = UDim2.fromOffset(20, 18), Size = UDim2.new(1, -40, 0, 90), BackgroundTransparency = 1, Text = "",
			RichText = true, Font = Enum.Font.Code, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 71, Parent = cover,
		})
		bind(glog, "TextColor3", "Text")
		local glines = {}
		local function gadd(t, w)
			table.insert(glines, t)
			glog.Text = render(table.concat(glines, "\n"))
			task.wait(w or 0.09)
		end
		local function header()
			table.clear(glines)
			gadd("{S}[ .. ] terminal_themes v1.0{/}", 0.1)
			gadd("{A}[ !! ]{/} console locked", 0.1)
			gadd("> enter access code and press enter", 0.1)
		end
		header()

		local gateBox = new("TextBox", {
			Position = UDim2.fromOffset(20, 120), Size = UDim2.new(1, -40, 0, 32),
			BackgroundColor3 = Color3.new(0.04, 0.04, 0.04), Text = "", PlaceholderText = "access code...",
			Font = Enum.Font.Code, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false, ZIndex = 72, Parent = cover,
		}, { stroke("Stroke"), new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
		bind(gateBox, "TextColor3", "Accent")
		bind(gateBox, "PlaceholderColor3", "Sub")
		pcall(function()
			gateBox:CaptureFocus()
		end)

		-- VERY tiny button (top right): Olden Days look for the password screen only
		local gateOlden = false
		local gateBorder = FXExtra.oldenBorder(cover, 668, 428, "~ ACCESS ~", "-=* EST. 1884 *=-")
		gateBorder.Position = UDim2.fromOffset(0, 0)
		gateBorder.Visible = false
		local function skinGate(on)
			gateOlden = on
			gateBorder.Visible = on
			cover.BackgroundColor3 = on and Theme.Bg or Color3.new(0, 0, 0)
			gateBox.BackgroundColor3 = on and Theme.Elem or Color3.new(0.04, 0.04, 0.04)
			glog.Position = on and UDim2.fromOffset(46, 44) or UDim2.fromOffset(20, 18)
			glog.Size = on and UDim2.new(1, -92, 0, 90) or UDim2.new(1, -40, 0, 90)
			gateBox.Position = on and UDim2.fromOffset(46, 140) or UDim2.fromOffset(20, 120)
			gateBox.Size = on and UDim2.new(1, -92, 0, 32) or UDim2.new(1, -40, 0, 32)
		end
		local tinyGate = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(10, 10),
			BackgroundColor3 = Color3.new(0.04, 0.04, 0.04), BackgroundTransparency = 0.35, Text = "o",
			Font = Enum.Font.Code, TextSize = 8, AutoButtonColor = false, ZIndex = 80, Parent = cover,
		}, { stroke("Stroke") })
		bind(tinyGate, "TextColor3", "Sub")
		tinyGate.Activated:Connect(function()
			if Unlocked then
				return
			end
			if gateOlden then
				applyTheme(ThemeOrder[1], true)
				skinGate(false)
			else
				applyTheme("Olden Days", true)
				skinGate(true)
			end
			header()
			pcall(function()
				gateBox:CaptureFocus()
			end)
		end)

		-- small button: types the third access code into the box and submits it
		local autoBtn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.fromOffset(46, 22),
			BackgroundColor3 = Color3.new(0.04, 0.04, 0.04), Text = "auto", Font = Enum.Font.Code, TextSize = 12,
			AutoButtonColor = false, ZIndex = 72, Parent = cover,
		}, { stroke("Stroke") })
		bind(autoBtn, "TextColor3", "Sub")
		local filling = false
		autoBtn.Activated:Connect(function()
			if Unlocked or filling then
				return
			end
			filling = true
			local code = ACCESS_CODES[3]
			gateBox.Text = ""
			for i = 1, #code do
				if Unlocked or not gateBox.Parent then
					break
				end
				gateBox.Text = code:sub(1, i)
				task.wait(0.025)
			end
			tryUnlock(code)
			filling = false
		end)

		gateBox.FocusLost:Connect(function(enter)
			if Unlocked or not enter then
				return
			end
			tryUnlock(gateBox.Text)
			gateBox.Text = ""
			if Unlocked then
				return
			end
			header()
			gadd("{A}[ XX ]{/} access denied", 0.05)
			pcall(function()
				gateBox:CaptureFocus()
			end)
		end)

		repeat
			task.wait(0.1)
		until Unlocked or not cover.Parent
		if gateOlden then
			applyTheme(ThemeOrder[1], true) -- the Olden look was for the password screen only
			skinGate(false)
		end
		tinyGate:Destroy()
		gateBorder:Destroy()
		gateBox:Destroy()
		autoBtn:Destroy()
		table.clear(glines)
		gadd("{A}[ OK ]{/} console: granted", 0.35)
		tween(cover, { BackgroundTransparency = 1 }, 0.3)
		tween(glog, { TextTransparency = 1 }, 0.3)
		task.wait(0.35)
		cover:Destroy()
	end
	add("{S}[ .. ] booting terminal_themes v1.0{/}", 0.2)
	add("{A}[ OK ]{/} user: " .. esc(LocalPlayer.Name:lower()))
	add("{A}[ OK ]{/} theme loaded: " .. esc(CurrentThemeName))
	add("{A}[ OK ]{/} effects engine ready")
	add("{A}[ OK ]{/} keybinds: E = aimbot, H = esp, M = freecam, N = noclip")
	add("{A}[ OK ]{/} secret themes: locked")
	add("")
	add("send {A}>_TerminalCommand=True{/} in chat for the full command list, {A}>_TerminalSettings=True{/} for the settings tab.", 0.1)
end)
