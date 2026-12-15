local PREFIX = ">_"
local ACCESS_CODES = {
	PREFIX .. "ConsolePermission=True",
	PREFIX .. "ImportBackup=True",
	PREFIX .. "root@owner:~$ panel",
}
----------------------------------------------------------------------
-- KEYBINDS: change these to whatever you like.
--   Aimbot / ESP / Freecam / Noclip / Hijack are single letters (A-Z, not W A S D).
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
	Hijack  = Enum.KeyCode.J, -- WeaponHijack (owner / admin)
	AimHold = Enum.UserInputType.MouseButton2,
}

local KeyUtil = {
	defaults = {
		UI = Enum.KeyCode.Return, Aimbot = Enum.KeyCode.E, ESP = Enum.KeyCode.H, Freecam = Enum.KeyCode.M,
		Noclip = Enum.KeyCode.N, Hijack = Enum.KeyCode.J, AimHold = Enum.UserInputType.MouseButton2,
	},
	letterOnly = { Aimbot = true, ESP = true, Freecam = true, Noclip = true, Hijack = true },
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
	["Abyss"] = { -- deep ocean: navy water, cyan glow, coral accents
		colors = {
			Bg = Color3.fromRGB(3, 16, 32), Panel = Color3.fromRGB(6, 30, 54), Elem = Color3.fromRGB(10, 44, 74),
			Stroke = Color3.fromRGB(30, 100, 140), StrokeOn = Color3.fromRGB(120, 230, 255),
			Text = Color3.fromRGB(222, 246, 255), Sub = Color3.fromRGB(140, 190, 215),
			Accent = Color3.fromRGB(255, 120, 150), AccentText = Color3.fromRGB(28, 6, 14),
			Off = Color3.fromRGB(8, 34, 58), KnobOff = Color3.fromRGB(70, 130, 170),
		},
		grad = {
			Main = { Color3.fromRGB(12, 92, 132), Color3.fromRGB(2, 10, 26) },
			Rail = { Color3.fromRGB(14, 60, 96), Color3.fromRGB(3, 14, 30) },
			Card = { Color3.fromRGB(10, 52, 86), Color3.fromRGB(4, 20, 40) },
			Toast = { Color3.fromRGB(16, 70, 108), Color3.fromRGB(4, 20, 40) },
			Border = { Color3.fromRGB(120, 230, 255), Color3.fromRGB(255, 120, 150) },
		},
		preview = { Color3.fromRGB(8, 50, 84), Color3.fromRGB(255, 120, 150) },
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
	["Pixel"] = { -- evening pixel sky: dusk gradient, stars, utility pole
		colors = {
			Bg = Color3.fromRGB(24, 18, 50), Panel = Color3.fromRGB(36, 26, 70), Elem = Color3.fromRGB(50, 34, 90),
			Stroke = Color3.fromRGB(120, 84, 160), StrokeOn = Color3.fromRGB(255, 200, 120),
			Text = Color3.fromRGB(250, 238, 224), Sub = Color3.fromRGB(190, 168, 214),
			Accent = Color3.fromRGB(255, 168, 80), AccentText = Color3.fromRGB(30, 14, 40),
			Off = Color3.fromRGB(34, 24, 64), KnobOff = Color3.fromRGB(120, 96, 160),
		},
		grad = {
			Main = { Color3.fromRGB(14, 12, 44), Color3.fromRGB(150, 66, 98) },
			Rail = { Color3.fromRGB(52, 32, 96), Color3.fromRGB(20, 16, 46) },
			Card = { Color3.fromRGB(44, 30, 84), Color3.fromRGB(24, 18, 52) },
			Toast = { Color3.fromRGB(60, 36, 100), Color3.fromRGB(24, 18, 52) },
			Border = { Color3.fromRGB(255, 200, 120), Color3.fromRGB(110, 60, 150) },
		},
		preview = { Color3.fromRGB(36, 26, 70), Color3.fromRGB(255, 168, 80) },
	},
	["Steampunk"] = { -- Olden Days parchment + brass / copper steampunk
		colors = {
			Bg = Color3.fromRGB(206, 176, 128), Panel = Color3.fromRGB(188, 154, 106), Elem = Color3.fromRGB(172, 138, 92),
			Stroke = Color3.fromRGB(104, 66, 32), StrokeOn = Color3.fromRGB(150, 86, 36),
			Text = Color3.fromRGB(40, 24, 12), Sub = Color3.fromRGB(92, 62, 34),
			Accent = Color3.fromRGB(150, 84, 40), AccentText = Color3.fromRGB(246, 232, 200),
			Off = Color3.fromRGB(160, 128, 86), KnobOff = Color3.fromRGB(104, 74, 44),
		},
		grad = {
			Main = { Color3.fromRGB(120, 80, 46), Color3.fromRGB(226, 204, 160) },
			Rail = { Color3.fromRGB(96, 62, 34), Color3.fromRGB(196, 166, 118) },
			Card = { Color3.fromRGB(224, 202, 158), Color3.fromRGB(176, 142, 96) },
			Toast = { Color3.fromRGB(190, 150, 96), Color3.fromRGB(232, 214, 176) },
			Border = { Color3.fromRGB(74, 48, 28), Color3.fromRGB(196, 150, 70) },
		},
		preview = { Color3.fromRGB(196, 166, 118), Color3.fromRGB(150, 84, 40) },
	},
	["Blueprint"] = {
		colors = {
			Bg = Color3.fromRGB(8, 30, 76), Panel = Color3.fromRGB(12, 42, 98), Elem = Color3.fromRGB(18, 56, 124),
			Stroke = Color3.fromRGB(86, 150, 225), StrokeOn = Color3.fromRGB(190, 232, 255),
			Text = Color3.fromRGB(220, 242, 255), Sub = Color3.fromRGB(126, 178, 232),
			Accent = Color3.fromRGB(120, 220, 255), AccentText = Color3.fromRGB(4, 22, 60),
			Off = Color3.fromRGB(10, 36, 86), KnobOff = Color3.fromRGB(70, 120, 190),
		},
		grad = {
			Main = { Color3.fromRGB(6, 24, 64), Color3.fromRGB(18, 64, 140) },
			Rail = { Color3.fromRGB(24, 80, 160), Color3.fromRGB(6, 22, 60) },
			Card = { Color3.fromRGB(14, 50, 112), Color3.fromRGB(6, 24, 64) },
			Toast = { Color3.fromRGB(22, 70, 140), Color3.fromRGB(6, 24, 64) },
			Border = { Color3.fromRGB(160, 215, 255), Color3.fromRGB(40, 90, 170) },
		},
		preview = { Color3.fromRGB(12, 42, 98), Color3.fromRGB(120, 220, 255) },
	},
}

local ThemeOrder = { "Terminal" }
local SecretOrder = { "Sakura Tree", "Abyss", "Synthwave", "Eclipse", "Steampunk", "Blueprint", "Pixel" }
local SecretThemes = { ["Sakura Tree"] = true, ["Abyss"] = true, ["Synthwave"] = true, ["Eclipse"] = true, ["Steampunk"] = true, ["Blueprint"] = true, ["Pixel"] = true }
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
local CombatBorderHook = function() end -- replaced by the combat panel later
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
-- THEME ART (frames, abyss, synthwave, olden days, japan)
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

-- ABYSS (deep ocean: sunlight rays, rising bubbles, pulsing jellyfish, fish, swaying kelp, submarine hull frame) ----
local AB = {
	DEEP = Color3.fromRGB(4, 18, 40), CYAN = Color3.fromRGB(110, 232, 255), CORAL = Color3.fromRGB(255, 120, 150),
	PEARL = Color3.fromRGB(232, 250, 255), KELP = Color3.fromRGB(46, 176, 126), SAND = Color3.fromRGB(26, 52, 72),
	STEEL = Color3.fromRGB(24, 54, 80), STEELHI = Color3.fromRGB(78, 130, 170), RIVET = Color3.fromRGB(170, 214, 236),
	RAY = Color3.fromRGB(160, 232, 255), ROCK = Color3.fromRGB(16, 38, 56), CORAL2 = Color3.fromRGB(255, 176, 120),
}
local AU_W_PX, AU_H_PX = 772, 532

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

function FXExtra.abyss(fxItems, FX)
	local function put(f)
		table.insert(fxItems, { kind = "static", lbl = f })
		return f
	end
	local function disc(x, y, size, col, tr, z)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = col, BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = z, Parent = FX,
		})
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
		return f
	end

	-- sunlight rays slanting down from the surface
	for i = 1, 5 do
		local x = i * 130 - 40
		local ray = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, -30), Size = UDim2.fromOffset(math.random(40, 80), 620),
			Rotation = 12, BackgroundColor3 = AB.RAY, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
		}, {
			new("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(1, 1) }),
			}),
		})
		table.insert(fxItems, { kind = "abray", lbl = ray, x = x, phase = i * 1.3 })
	end

	-- sea floor: sand, rocks, coral
	put(new("Frame", {
		Position = UDim2.fromOffset(0, 456), Size = UDim2.fromOffset(720, 24), BackgroundColor3 = AB.SAND,
		BorderSizePixel = 0, ZIndex = 32, Parent = FX,
	}))
	for _, rk in ipairs({ { 150, 26, 20 }, { 290, 18, 14 }, { 450, 30, 22 }, { 610, 22, 16 } }) do
		local r = put(new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(rk[1], 462), Size = UDim2.fromOffset(rk[2], rk[3]),
			BackgroundColor3 = AB.ROCK, BorderSizePixel = 0, ZIndex = 32, Parent = FX,
		}))
		new("UICorner", { CornerRadius = UDim.new(0.45, 0), Parent = r })
	end
	for _, cx in ipairs({ 100, 520 }) do
		put(disc(cx, 452, 16, AB.CORAL, 0.15, 32))
		put(disc(cx + 10, 446, 11, AB.CORAL2, 0.15, 32))
		put(disc(cx - 9, 448, 10, AB.CORAL2, 0.2, 32))
		put(disc(cx + 2, 440, 8, AB.CORAL, 0.1, 32))
	end

	-- swaying kelp
	for i, x in ipairs({ 24, 50, 330, 372, 668, 696 }) do
		local n = math.random(8, 12)
		local rows = {}
		for r = 1, n do
			rows[r] = (r % 2 == 0) and "(" or ")"
		end
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 466),
			Size = UDim2.fromOffset(14, n * 13), Text = table.concat(rows, "\n"), Font = Enum.Font.Code, TextSize = 13,
			TextColor3 = AB.KELP, TextTransparency = 0.2, ZIndex = 32, Parent = FX,
		})
		table.insert(fxItems, { kind = "abkelp", lbl = lbl, phase = i * 1.1, rate = 0.8 + math.random() * 0.5 })
	end

	-- fish, swimming both ways
	for i = 1, 6 do
		local dir = (i % 2 == 0) and 1 or -1
		local lbl = new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(60, 14), Text = dir == 1 and "><(((o>" or "<o)))><",
			Font = Enum.Font.Code, TextSize = 13, TextColor3 = (i % 3 == 0) and AB.CORAL or AB.CYAN,
			TextTransparency = 0.25, ZIndex = 31, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "abfish", lbl = lbl, x = math.random(0, 720), y = math.random(60, 380), dir = dir,
			speed = math.random(14, 40), phase = math.random() * 6.28,
		})
	end

	-- jellyfish: a bell that pulses, tentacles that wave
	for i, def in ipairs({ { 90, 150, 1 }, { 330, 90, 0.8 }, { 560, 220, 1.1 } }) do
		local sc = def[3]
		local root = new("Frame", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(def[1], def[2]), Size = UDim2.fromOffset(44 * sc, 70 * sc),
			ZIndex = 31, Parent = FX,
		})
		local bell = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(22 * sc, 0), Size = UDim2.fromOffset(44 * sc, 26 * sc),
			BackgroundColor3 = AB.CORAL, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 31, Parent = root,
		})
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = bell })
		new("UIStroke", { Color = AB.PEARL, Thickness = 1, Transparency = 0.6, Parent = bell })
		local glow = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.5, 0.4),
			BackgroundColor3 = AB.PEARL, BackgroundTransparency = 0.7, BorderSizePixel = 0, ZIndex = 31, Parent = bell,
		})
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = glow })
		local tents = {}
		for k = 1, 5 do
			tents[k] = new("Frame", {
				Position = UDim2.fromOffset((8 + (k - 1) * 7) * sc, 24 * sc),
				Size = UDim2.fromOffset(2, (22 + (k % 2) * 12 + math.random(0, 6)) * sc),
				BackgroundColor3 = AB.CORAL, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 30, Parent = root,
			})
		end
		table.insert(fxItems, {
			kind = "abjelly", lbl = root, bell = bell, tents = tents, bx = def[1], by = def[2], sc = sc, phase = i * 2.1,
		})
	end

	-- bubbles
	for _ = 1, 28 do
		local s = math.random(4, 12)
		local b = disc(0, 0, s, AB.PEARL, 0.88, 31)
		new("UIStroke", { Color = AB.CYAN, Thickness = 1, Transparency = 0.45, Parent = b })
		table.insert(fxItems, {
			kind = "abbubble", lbl = b, x = math.random(0, 720), y = math.random(0, 480), speed = math.random(14, 48),
			phase = math.random() * 6.28, amp = math.random(3, 10),
		})
	end

	local _, aitem = FXExtra.abyssFrame(Main, 720, 480)
	table.insert(fxItems, aitem)
end

-- Abyss frame: a riveted submarine hull with a porthole in each corner. Reusable on any window (pw/ph = window size)
function FXExtra.abyssFrame(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, AB.CYAN)
	A.root.Parent = parent
	local box, round, outline, line = A.box, A.round, A.outline, A.line

	-- steel hull band, lit from the top-left
	box(W / 2, 13, W, 26, 0, AB.STEEL, 0)
	box(W / 2, H - 13, W, 26, 0, AB.STEEL, 0)
	box(13, H / 2, 26, H, 0, AB.STEEL, 0)
	box(W - 13, H / 2, 26, H, 0, AB.STEEL, 0)
	line(2, 2, W - 2, 2, 2, AB.STEELHI, 0.2)
	line(2, 2, 2, H - 2, 2, AB.STEELHI, 0.2)
	line(W - 2, 2, W - 2, H - 2, 2, AB.DEEP, 0.3)
	line(2, H - 2, W - 2, H - 2, 2, AB.DEEP, 0.3)
	-- glowing inner lip
	local m = 24
	for _, ln in ipairs({
		{ W / 2, m, W - m * 2, 3 }, { W / 2, H - m, W - m * 2, 3 }, { m, H / 2, 3, H - m * 2 }, { W - m, H / 2, 3, H - m * 2 },
	}) do
		box(ln[1], ln[2], ln[3], ln[4], 0, AB.CYAN, 0.35)
	end
	-- rivets
	local function rivet(x, y)
		local r = box(x, y, 6, 6, 0, AB.RIVET, 0)
		round(r)
		outline(r, 1, AB.DEEP)
	end
	for x = 52, W - 52, 26 do
		rivet(x, 13)
		rivet(x, H - 13)
	end
	for y = 52, H - 52, 26 do
		rivet(13, y)
		rivet(W - 13, y)
	end
	-- portholes in the corners
	for _, c in ipairs({ { 25, 25 }, { W - 25, 25 }, { 25, H - 25 }, { W - 25, H - 25 } }) do
		local ring = box(c[1], c[2], 38, 38, 0, AB.STEELHI, 0)
		round(ring)
		outline(ring, 2, AB.DEEP)
		local glass = box(c[1], c[2], 28, 28, 0, AB.DEEP, 0)
		round(glass)
		outline(glass, 1, AB.CYAN)
		round(box(c[1] - 5, c[2] - 6, 8, 4, -35, AB.PEARL, 0.35))
	end
	-- name plates, top and bottom
	local function plate(tx, ty, text)
		local p = box(tx, ty, 164, 20, 0, AB.STEEL, 0)
		outline(p, 2, AB.CYAN)
		p.ZIndex = 47
		for _, dx in ipairs({ -74, 74 }) do
			local r = box(tx + dx, ty, 5, 5, 0, AB.RIVET, 0)
			round(r)
			r.ZIndex = 48
		end
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(tx, ty), Size = UDim2.fromOffset(140, 18),
			BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 11, TextColor3 = AB.CYAN,
			ZIndex = 49, Parent = A.root,
		})
	end
	plate(W / 2, 13, topText or "~ ABYSS ~")
	plate(W / 2, H - 13, botText or "-- DEPTH 3000 M --")

	-- sonar blips travelling round the hull
	local outer = chamferPts(13, 18, W, H)
	local cum, total = { 0 }, 0
	for i = 1, #outer do
		local a, b = outer[i], outer[i % #outer + 1]
		total += math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		cum[i + 1] = total
	end
	local dots = {}
	for k = 0, 2 do
		local d = box(0, 0, 7, 7, 0, AB.PEARL, 0)
		round(d)
		outline(d, 2, AB.CYAN)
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
	if kind == "Abyss" then
		c1, c2, c3 = AB.CYAN, AB.CORAL, AB.PEARL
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

-- SAKURA FRAME: a blossoming branch wreath (soft rounded look, its own design) ------------
local SK_BARK = Color3.fromRGB(150, 90, 70)
local SK_GOLD = Color3.fromRGB(255, 225, 120)
function FXExtra.sakuraFrame(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, SK_PINK)
	A.root.Parent = parent
	local box, round, outline, line = A.box, A.round, A.outline, A.line

	local function blossom(x, y, s)
		for k = 0, 4 do
			local a = math.rad(k * 72 - 90)
			local p = box(x + math.cos(a) * s * 0.9, y + math.sin(a) * s * 0.9, s * 1.1, s * 1.1, 0,
				(k % 2 == 0) and SK_PINK or SK_WHITE, 0.05)
			round(p)
			outline(p, 1, SK_ROSE)
		end
		local c = box(x, y, s * 0.6, s * 0.6, 0, SK_GOLD, 0)
		round(c)
	end
	local function branch(x1, y1, x2, y2, nx, ny)
		local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		local n = math.max(math.floor(len / 22), 2)
		local px, py = x1, y1
		for i = 1, n do
			local f = i / n
			local w = math.sin(f * math.pi * 5) * 3
			local qx, qy = x1 + (x2 - x1) * f + nx * w, y1 + (y2 - y1) * f + ny * w
			line(px, py, qx, qy, 2, SK_BARK, 0.05)
			if i % 3 == 1 then
				line(qx, qy, qx + nx * 6 + (x2 - x1) / len * 5, qy + ny * 6 + (y2 - y1) / len * 5, 1, SK_BARK, 0.2)
			end
			if i % 3 == 2 then
				blossom(qx, qy, 4 + (i % 2))
			end
			px, py = qx, qy
		end
	end
	-- two thin inset lines (rounded feel), the branch wreath sits between them and the edge
	local function rect(m, th, color, tr)
		line(m, m, W - m, m, th, color, tr)
		line(W - m, m, W - m, H - m, th, color, tr)
		line(W - m, H - m, m, H - m, th, color, tr)
		line(m, H - m, m, m, th, color, tr)
	end
	rect(22, 1, SK_ROSE, 0.35)
	rect(25, 1, SK_PINK, 0.6)
	branch(46, 12, W - 46, 12, 0, 1)
	branch(46, H - 12, W - 46, H - 12, 0, -1)
	branch(12, 46, 12, H - 46, 1, 0)
	branch(W - 12, 46, W - 12, H - 46, -1, 0)
	for _, c in ipairs({ { 20, 20 }, { W - 20, 20 }, { 20, H - 20 }, { W - 20, H - 20 } }) do
		blossom(c[1], c[2], 8)
	end
	local function tab(tx, ty, text)
		local t = box(tx, ty, 130, 16, 0, Color3.fromRGB(40, 12, 32), 0.05)
		round(t)
		outline(t, 1, SK_PINK)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(tx, ty), Size = UDim2.fromOffset(130, 16),
			BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 11, TextColor3 = SK_PINK,
			ZIndex = 47, Parent = A.root,
		})
	end
	tab(W / 2, 12, topText or "~ SAKURA ~")
	tab(W / 2, H - 12, botText or "-=* HANAMI *=-")
	return A.root, { kind = "sframe", lbl = A.root }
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
	local _, sk = FXExtra.sakuraFrame(Main, 720, 480)
	table.insert(fxItems, sk)
end

-- per-frame animation ---------------------------------------------------------
function FXExtra.step(it, t, dt, reshape)
	local k = it.kind
	if k == "sgrid" then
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
	elseif k == "gear" then
		it.lbl.Rotation = it.phase + t * it.speed * it.dir
	elseif k == "scan" then
		it.lbl.Position = UDim2.fromOffset(0, (t * it.speed) % 480)
	elseif k == "dim" then
		it.acc += dt
		if it.acc > 0.35 then
			it.acc = 0
			it.lbl.Text = string.format(it.fmt, it.base + math.random(-8, 8) / 100)
		end
	elseif k == "wire" then
		local a, b = t * 0.8, t * 0.5
		local ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
		local pts = {}
		for i, v in ipairs(it.verts) do
			local x = v[1] * ca + v[3] * sa
			local z = -v[1] * sa + v[3] * ca
			local y = v[2] * cb - z * sb
			z = v[2] * sb + z * cb
			local pk = 1 / (1 - z * 0.12)
			pts[i] = { it.cx + x * it.s * pk, it.cy + y * it.s * pk }
		end
		for i, e in ipairs(it.edges) do
			local p1, p2 = pts[e[1]], pts[e[2]]
			local dx, dy = p2[1] - p1[1], p2[2] - p1[2]
			local f = it.lines[i]
			f.Position = UDim2.fromOffset((p1[1] + p2[1]) / 2, (p1[2] + p2[2]) / 2)
			f.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 2)
			f.Rotation = math.deg(math.atan2(dy, dx))
		end
	elseif k == "steam" then
		it.y -= it.rise * dt
		local f = (it.y0 - it.y) / it.travel
		if f >= 1 then
			it.y, f = it.y0, 0
		end
		it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * 1.5 + it.phase) * 8 * f + f * 12, it.y)
		it.lbl.TextTransparency = 0.35 + 0.65 * f
		it.lbl.TextSize = math.floor(12 + f * 16)
	elseif k == "sframe" then
		it.lbl.GroupTransparency = 0.02 + 0.05 * math.sin(t * 1.1)
	elseif k == "abray" then
		it.lbl.Rotation = 12 + math.sin(t * 0.35 + it.phase) * 3
		it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * 0.25 + it.phase) * 14, -30)
	elseif k == "abbubble" then
		it.y -= it.speed * dt
		if it.y < -14 then
			it.y = 494
			it.x = math.random(0, 720)
		end
		it.lbl.Position = UDim2.fromOffset(it.x + math.sin(t * 1.3 + it.phase) * it.amp, it.y)
	elseif k == "abjelly" then
		local pulse = math.sin(t * 2.2 + it.phase)
		it.bell.Size = UDim2.fromOffset(44 * it.sc * (1 - 0.06 * pulse), 26 * it.sc * (1 + 0.14 * pulse))
		it.lbl.Position = UDim2.fromOffset(
			it.bx + math.sin(t * 0.35 + it.phase) * 26, it.by - (math.sin(t * 0.5 + it.phase) + pulse * 0.4) * 14
		)
		for i, tn in ipairs(it.tents) do
			tn.Rotation = math.sin(t * 2.2 + it.phase - i * 0.6) * 7
		end
	elseif k == "abfish" then
		it.x += it.dir * it.speed * dt
		if it.dir == 1 and it.x > 790 then
			it.x, it.y = -70, math.random(60, 380)
		elseif it.dir == -1 and it.x < -70 then
			it.x, it.y = 790, math.random(60, 380)
		end
		it.lbl.Position = UDim2.fromOffset(it.x, it.y + math.sin(t * 1.5 + it.phase) * 5)
	elseif k == "abkelp" then
		it.lbl.Rotation = math.sin(t * it.rate + it.phase) * 3
	elseif k == "pixelcat" then
		local seq = { 1, 2, 3, 2 }
		local idx = seq[math.floor(t * 5) % 4 + 1]
		for i, pose in ipairs(it.poses) do
			pose.Visible = (i == idx)
		end
		it.blink.Visible = (math.floor(t * 2) % 9 == 0) and (t * 2 % 1 < 0.3)
	elseif k == "pixelchase" then
		local st = math.floor(t * 10)
		for i, b in ipairs(it.blocks) do
			local m = (st - i) % 6
			b.BackgroundTransparency = (m == 0 and 0) or (m == 1 and 0.3) or (m == 2 and 0.55) or 0.82
		end
	elseif k == "pixelstar" then
		local st = math.floor(t * it.rate + it.phase) % 8
		if it.arms then
			local on = st <= 1
			for _, a in ipairs(it.arms) do
				a.Visible = on
			end
		end
		it.dot.Visible = not (st == 7 and not it.arms)
		it.dot.BackgroundTransparency = (st == 5 or st == 6) and 0.65 or 0
	elseif k == "pixelshoot" then
		if not it.age then
			it.wait -= dt
			if it.wait <= 0 then
				it.age = 0
				it.sx, it.sy = math.random(260, 700), math.random(10, 90)
			end
		else
			it.age += dt
			local f = it.age / 1.1
			if f >= 1 then
				it.age = nil
				it.wait = 5 + math.random() * 8
				for _, p in ipairs(it.trail) do
					p.Visible = false
				end
			else
				for i, p in ipairs(it.trail) do
					local lag = f - (i - 1) * 0.025
					p.Visible = lag >= 0
					p.Position = UDim2.fromOffset(math.floor((it.sx - lag * 260) / 4) * 4, math.floor((it.sy + lag * 130) / 4) * 4)
					p.BackgroundTransparency = math.min(0.85, (i - 1) * 0.11 + (f > 0.7 and (f - 0.7) * 3 or 0))
				end
			end
		end
	elseif k == "pixellamp" then
		local fl = math.floor(t * 8) % 23
		local dim = (fl == 4 or fl == 5 or fl == 11)
		for i, g in ipairs(it.glows) do
			g.BackgroundTransparency = math.min(0.97, it.base[i] + (dim and 0.1 or 0))
		end
		it.bulb.BackgroundColor3 = dim and it.offCol or it.onCol
	elseif k == "pixelbird" then
		local st = math.floor(t * 4) % 12
		local flick = (st == 3 or st == 4 or st == 9)
		it.lbl.Visible = not flick
		it.alt.Visible = flick
	elseif k == "pixelflock" then
		it.x += it.speed * dt
		if it.x > 800 then
			it.x = -90
			it.y = math.random(60, 190)
		end
		it.lbl.Position = UDim2.fromOffset(it.x, it.y + math.floor(math.sin(t * 0.8) * 2) * 2)
		for i, b in ipairs(it.birds) do
			local up = (math.floor(t * 4 + i * 0.5) % 2 == 0)
			b.up.Visible = up
			b.dn.Visible = not up
		end
	elseif k == "pixelcloud" then
		it.x += it.speed * dt
		if it.x > 760 then
			it.x = -it.w - 10
		end
		it.lbl.Position = UDim2.fromOffset(it.x, it.y + math.sin(t * 0.6 + it.phase) * 3)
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
-- PIXEL (evening pixel sky: banded dusk sky, twinkling stars, shooting star, crescent moon, drifting clouds,
-- a utility pole with sagging power lines, a bird on the wire, a flickering lamp, a flock of birds, blocky frame) ----
local PX = {
	INK = Color3.fromRGB(16, 12, 32), WIRE = Color3.fromRGB(22, 16, 40),
	BAND = Color3.fromRGB(20, 14, 44), RED = Color3.fromRGB(176, 72, 120), YEL = Color3.fromRGB(255, 200, 100),
	MOON = Color3.fromRGB(255, 240, 190), CLOUD = Color3.fromRGB(178, 98, 134), CLOUDSH = Color3.fromRGB(104, 58, 118),
	LAMP = Color3.fromRGB(255, 214, 120), LAMPDIM = Color3.fromRGB(196, 140, 80),
	CAN = Color3.fromRGB(38, 30, 62), CANHI = Color3.fromRGB(74, 58, 108),
	FUR = Color3.fromRGB(240, 160, 80), STRIPE = Color3.fromRGB(200, 116, 44), WHITE = Color3.fromRGB(255, 244, 230),
	EYE = Color3.fromRGB(24, 24, 36), PINK = Color3.fromRGB(255, 140, 160),
	HILL1 = Color3.fromRGB(78, 42, 104), HILL2 = Color3.fromRGB(46, 26, 78), GROUND = Color3.fromRGB(24, 18, 44),
}
local PX_PAL = {
	o = PX.INK, y = PX.YEL, m = PX.MOON, x = PX.CLOUD, s = PX.CLOUDSH,
	f = PX.FUR, d = PX.STRIPE, w = PX.WHITE, e = PX.EYE, p = PX.PINK,
}
local PX_SKY = { -- dusk, top of the window to the horizon
	Color3.fromRGB(12, 12, 40), Color3.fromRGB(20, 16, 58), Color3.fromRGB(32, 22, 74), Color3.fromRGB(48, 28, 88),
	Color3.fromRGB(68, 34, 98), Color3.fromRGB(92, 42, 106), Color3.fromRGB(120, 50, 108), Color3.fromRGB(150, 62, 104),
	Color3.fromRGB(180, 78, 96), Color3.fromRGB(204, 98, 88),
}
local PX_STARCOL = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 236, 170), Color3.fromRGB(170, 205, 255) }

-- builds a sprite from rows of characters; horizontal runs of one colour are merged into one frame
local function pxSprite(parent, rows, px, x, y, z)
	local root = new("Frame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(0, 0),
		ZIndex = z or 30, Parent = parent,
	})
	for r, row in ipairs(rows) do
		local c = 1
		while c <= #row do
			local ch = row:sub(c, c)
			local e = c
			while e < #row and row:sub(e + 1, e + 1) == ch do
				e += 1
			end
			if PX_PAL[ch] then
				new("Frame", {
					Position = UDim2.fromOffset((c - 1) * px, (r - 1) * px), Size = UDim2.fromOffset((e - c + 1) * px, px),
					BackgroundColor3 = PX_PAL[ch], BorderSizePixel = 0, ZIndex = z or 30, Parent = root,
				})
			end
			c = e + 1
		end
	end
	return root
end

local PX_MOON = {
	"....mmmm....",
	"..mmmmm.....",
	".mmmmm......",
	".mmmm.......",
	"mmmmm.......",
	"mmmmm.......",
	"mmmmm.......",
	".mmmm.......",
	".mmmmm......",
	"..mmmmm.....",
	"....mmmm....",
}
local PX_CLOUDS = {
	{ "....xxxx....", "..xxxxxxxx..", "xxxxxxxxxxxx", "ssssssssssss" },
	{ "...xxx......", ".xxxxxxx.xx.", "xxxxxxxxxxxx", "ssssssssssss" },
	{ "..xxxxx.....", "xxxxxxxxxx..", "xxxxxxxxxxxx", ".ssssssssss." },
}
local PX_BIRD_A = { "yoo.....", ".oooo...", "..oooooo", "...o.o.." } -- perched, tail down
local PX_BIRD_B = { "yoo...oo", ".oooooo.", "..oooo..", "...o.o.." } -- perched, tail flicked up
local PX_FLOCK_UP = { "o...o", "oo.oo", ".ooo." }
local PX_FLOCK_DN = { ".ooo.", "oo.oo", "o...o" }
local PX_CAT_BODY = {
	".....o....o.",
	".....oo..oo.",
	".....offffo.",
	".....ofefeo.",
	".....offpfo.",
	"..oooooooo..",
	".offfffffwo.",
	".offdfdffwwo",
	".offfffffwwo",
	".oooooooooo.",
	".oo.oo..oo.o",
}
local PX_CAT_BLINK = { ".....offffo." } -- closes the eyes (drawn over row 4)
local PX_CAT_TAIL = {
	{ "oo...", "of...", ".f...", ".f...", ".ff..", "..fff", ".....", "....." },
	{ ".....", ".....", "oo...", "off..", "..ff.", "...ff", ".....", "....." },
	{ ".....", ".....", ".....", ".....", ".....", "..fff", ".ff..", "oo..." },
}
-- border colours run like the sky: purple at the top to amber at the bottom
local PX_RAMP = {
	Color3.fromRGB(130, 90, 220), Color3.fromRGB(176, 90, 200), Color3.fromRGB(226, 100, 160),
	Color3.fromRGB(255, 138, 100), Color3.fromRGB(255, 180, 90), Color3.fromRGB(255, 220, 130),
}
local function pxRamp(f)
	return PX_RAMP[math.clamp(math.floor(f * #PX_RAMP) + 1, 1, #PX_RAMP)]
end


function FXExtra.pixel(fxItems, FX)
	local function put(f)
		table.insert(fxItems, { kind = "static", lbl = f })
		return f
	end
	local function rect(parent, x, y, w, h, col, z, tr)
		return new("Frame", {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col,
			BackgroundTransparency = tr or 0, BorderSizePixel = 0, ZIndex = z, Parent = parent,
		})
	end
	local function group(z)
		return put(new("Frame", { Size = UDim2.fromOffset(720, 480), BackgroundTransparency = 1, ZIndex = z, Parent = FX }))
	end

	-- dusk sky: flat bands with a row of dither blocks between them
	local sky = group(30)
	local BH = 44
	for i, col in ipairs(PX_SKY) do
		rect(sky, 0, (i - 1) * BH, 720, BH, col, 30)
		local nxt = PX_SKY[i + 1]
		if nxt then
			for x = 0, 704, 16 do
				rect(sky, x + (i % 2) * 8, i * BH - 4, 8, 4, nxt, 30)
			end
		end
	end

	-- crescent moon
	put(pxSprite(FX, PX_MOON, 5, 612, 30, 31))

	-- twinkling stars (the first few are the bigger plus-shaped ones); they step through frames like sprites
	for i = 1, 56 do
		local big = i <= 9
		local cell = big and 3 or 2
		local x = math.random(1, 358) * 2
		local y = math.floor(math.random() ^ 1.5 * 135) * 2
		local col = PX_STARCOL[math.random(#PX_STARCOL)]
		local root = new("Frame", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(cell * 3, cell * 3),
			ZIndex = 31, Parent = FX,
		})
		local function cellAt(cx, cy)
			return new("Frame", {
				Position = UDim2.fromOffset(cx * cell, cy * cell), Size = UDim2.fromOffset(cell, cell),
				BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = 31, Parent = root,
			})
		end
		local dot = cellAt(1, 1)
		local arms
		if big then
			arms = { cellAt(0, 1), cellAt(2, 1), cellAt(1, 0), cellAt(1, 2) }
		end
		table.insert(fxItems, {
			kind = "pixelstar", lbl = root, dot = dot, arms = arms, rate = 1.2 + math.random() * 1.6, phase = math.random() * 8,
		})
	end

	-- shooting star (hidden until its timer runs out)
	local sroot = new("Frame", { Size = UDim2.fromOffset(720, 480), BackgroundTransparency = 1, ZIndex = 31, Parent = FX })
	local trail = {}
	for i = 1, 8 do
		trail[i] = rect(sroot, 0, 0, 4, 4, i == 1 and PX_STARCOL[1] or PX_STARCOL[2], 31)
		trail[i].Visible = false
	end
	table.insert(fxItems, { kind = "pixelshoot", lbl = sroot, trail = trail, wait = 3 + math.random() * 3 })

	-- drifting dusk clouds
	for i, def in ipairs({ { 1, 60, 70 }, { 2, 270, 132 }, { 3, 470, 92 }, { 1, 640, 200 } }) do
		local px = (i % 2 == 0) and 6 or 8
		local rows = PX_CLOUDS[def[1]]
		local c = pxSprite(FX, rows, px, def[2], def[3], 32)
		table.insert(fxItems, {
			kind = "pixelcloud", lbl = c, x = def[2], y = def[3], w = #rows[1] * px,
			speed = 5 + i * 3, phase = i * 1.7,
		})
	end

	-- a V of birds crossing the sky, flapping
	local flock = new("Frame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(-90, 110), Size = UDim2.fromOffset(1, 1), ZIndex = 32, Parent = FX,
	})
	local birds = {}
	for i, off in ipairs({ { 0, 0 }, { -20, -10 }, { -20, 10 }, { -40, -20 }, { -40, 20 } }) do
		birds[i] = {
			up = pxSprite(flock, PX_FLOCK_UP, 2, off[1], off[2], 32),
			dn = pxSprite(flock, PX_FLOCK_DN, 2, off[1], off[2], 32),
		}
	end
	table.insert(fxItems, { kind = "pixelflock", lbl = flock, birds = birds, x = -90, y = 110, speed = 26 })

	-- far hills, near hills, ground with grass tufts
	local hills = group(32)
	for x = 0, 716, 12 do
		local h = 40 + math.floor((math.sin(x / 83) * 14 + math.sin(x / 31) * 5) / 4) * 4
		rect(hills, x, 440 - h, 12, h, PX.HILL1, 32)
	end
	for x = 0, 716, 8 do
		local h = 20 + math.floor((math.sin(x / 61 + 2) * 10 + math.sin(x / 19) * 3) / 4) * 4
		rect(hills, x, 440 - h, 8, h, PX.HILL2, 32)
	end
	local ground = group(33)
	rect(ground, 0, 440, 720, 40, PX.GROUND, 33)
	local tufts = { 4, 8, 4, 12, 8, 4, 4, 8 }
	for i = 0, 59 do
		local h = tufts[i % 8 + 1]
		rect(ground, i * 12, 440 - h, 6, h, PX.GROUND, 33)
	end

	-- the utility pole (big, right side) and a smaller one far away on the left, joined by sagging wires
	local pole = group(34)
	local function r(x, y, w, h, col)
		return rect(pole, x, y, w, h, col or PX.INK, 34)
	end
	-- far pole
	r(238, 258, 4, 182)
	r(226, 262, 28, 4)
	r(228, 256, 4, 6)
	r(250, 256, 4, 6)
	-- main pole
	r(586, 434, 28, 8)
	r(594, 112, 12, 328)
	r(597, 104, 6, 8)
	r(598, 98, 4, 6)
	r(556, 134, 88, 8)
	r(570, 176, 60, 6)
	for i = 0, 3 do
		r(578 + i * 4, 142 + i * 4, 4, 4)
		r(618 - i * 4, 142 + i * 4, 4, 4)
	end
	for _, x in ipairs({ 558, 586, 610, 638 }) do
		r(x, 124, 4, 10)
	end
	for i, y in ipairs({ 252, 288, 324, 360, 396 }) do
		r(i % 2 == 0 and 586 or 606, y, 8, 4)
	end
	-- transformer can on the right of the pole
	r(612, 182, 2, 14)
	r(608, 192, 16, 4)
	r(606, 196, 20, 32, PX.CAN)
	r(609, 199, 3, 26, PX.CANHI)
	-- street lamp on the left of the pole, with a glow that flickers
	r(566, 218, 30, 4)
	r(562, 218, 4, 10)
	r(554, 226, 20, 6)
	local glows = {
		rect(pole, 556, 234, 16, 10, PX.LAMP, 33, 0.78),
		rect(pole, 550, 244, 28, 12, PX.LAMP, 33, 0.86),
		rect(pole, 544, 256, 40, 14, PX.LAMP, 33, 0.91),
	}
	local bulb = r(558, 232, 12, 3, PX.LAMP)
	table.insert(fxItems, { kind = "pixellamp", lbl = glows[1], glows = glows, base = { 0.78, 0.86, 0.91 }, bulb = bulb, onCol = PX.LAMP, offCol = PX.LAMPDIM })

	-- wires (chunky pixel catenaries)
	local function wireY(x1, y1, x2, y2, sag, x)
		local u = (x - x1) / (x2 - x1)
		return y1 + (y2 - y1) * u + sag * 4 * u * (1 - u)
	end
	local function wire(x1, y1, x2, y2, sag)
		local n = math.max(1, math.floor(math.abs(x2 - x1) / 4))
		local dir = (x2 > x1) and 1 or -1
		for i = 0, n do
			local x = x1 + dir * i * 4
			local y = wireY(x1, y1, x2, y2, sag, x)
			r(math.floor(x / 4) * 4, math.floor(y / 4) * 4, 4, 4, PX.WIRE)
		end
	end
	wire(560, 120, 230, 252, 18)
	wire(588, 120, 252, 252, 14)
	wire(612, 120, 724, 142, 6)
	wire(640, 120, 724, 136, 5)
	wire(230, 252, -4, 296, 10)
	wire(252, 252, -4, 288, 9)

	-- a bird perched on the first wire, flicking its tail
	local bx = 356
	local by = math.floor(wireY(560, 120, 230, 252, 18, bx) / 4) * 4
	local birdA = pxSprite(FX, PX_BIRD_A, 3, bx, by - 12, 34)
	local birdB = pxSprite(FX, PX_BIRD_B, 3, bx, by - 12, 34)
	birdB.Visible = false
	table.insert(fxItems, { kind = "pixelbird", lbl = birdA, alt = birdB })

	-- the cat, sitting in the grass; tail poses swap to swing it, and it blinks now and then
	local CP = 6
	local cat = pxSprite(FX, PX_CAT_BODY, CP, 468, 442 - #PX_CAT_BODY * CP, 34)
	local poses = {}
	for i, rows in ipairs(PX_CAT_TAIL) do
		local tl = pxSprite(cat, rows, CP, -4 * CP, 3 * CP, 34)
		tl.Visible = (i == 1)
		poses[i] = tl
	end
	local blink = pxSprite(cat, PX_CAT_BLINK, CP, 0, 3 * CP, 34)
	blink.Visible = false
	table.insert(fxItems, { kind = "pixelcat", lbl = cat, poses = poses, blink = blink })

	local _, chase = FXExtra.pixelFrame(Main, 720, 480, "> PIXEL <", "[ EVENING ]")
	table.insert(fxItems, chase)
end

-- Pixel frame: a dark band ringed with sunset-coloured light blocks that chase round it, pixel stars in the
-- corners and cross-shaped name tabs. Reusable on any window (pw/ph = window size). Returns root, animation item.
function FXExtra.pixelFrame(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, PX.YEL)
	A.root.Parent = parent
	local box = A.box

	box(W / 2, 13, W, 26, 0, PX.BAND, 0)
	box(W / 2, H - 13, W, 26, 0, PX.BAND, 0)
	box(13, H / 2, 26, H, 0, PX.BAND, 0)
	box(W - 13, H / 2, 26, H, 0, PX.BAND, 0)

	-- light blocks, listed clockwise so the chase runs round the frame
	local blocks = {}
	local G = 14
	local function block(cx, cy)
		table.insert(blocks, box(cx, cy, 10, 10, 0, pxRamp(cy / H), 0))
	end
	local x = 13
	while x <= W - 13 do
		block(x, 13)
		x += G
	end
	local y = 13 + G
	while y <= H - 13 do
		block(W - 13, y)
		y += G
	end
	x = W - 13 - G
	while x >= 13 do
		block(x, H - 13)
		x -= G
	end
	y = H - 13 - G
	while y > 13 do
		block(13, y)
		y -= G
	end

	-- double inner border with a lamp-yellow joint in each corner
	local m = 22
	for _, ln in ipairs({
		{ W / 2, m, W - m * 2, 3 }, { W / 2, H - m, W - m * 2, 3 }, { m, H / 2, 3, H - m * 2 }, { W - m, H / 2, 3, H - m * 2 },
	}) do
		box(ln[1], ln[2], ln[3], ln[4], 0, PX.BAND, 0)
	end
	for _, c in ipairs({ { m, m }, { W - m, m }, { m, H - m }, { W - m, H - m } }) do
		box(c[1], c[2], 7, 7, 0, PX.YEL, 0)
	end

	-- pixel stars on the corners
	for _, c in ipairs({ { 13, 13 }, { W - 13, 13 }, { 13, H - 13 }, { W - 13, H - 13 } }) do
		for _, off in ipairs({ { 0, 0 }, { 4, 0 }, { -4, 0 }, { 0, 4 }, { 0, -4 } }) do
			local s = box(c[1] + off[1], c[2] + off[2], 4, 4, 0, PX.MOON, 0)
			s.ZIndex = 47
		end
	end

	-- cross-shaped name tabs (two overlapping rectangles, lamp-yellow rim)
	local function tab(tx, ty, text)
		for i, d in ipairs({ { 154, 22, PX.YEL }, { 162, 14, PX.YEL }, { 150, 18, PX.BAND }, { 158, 10, PX.BAND } }) do
			local r = box(tx, ty, d[1], d[2], 0, d[3], 0)
			r.ZIndex = 46 + i
		end
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(tx, ty), Size = UDim2.fromOffset(140, 18),
			BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 11, TextColor3 = PX.YEL,
			ZIndex = 52, Parent = A.root,
		})
	end
	tab(W / 2, 13, topText or "> PIXEL <")
	tab(W / 2, H - 13, botText or "[ 8-BIT ]")
	return A.root, { kind = "pixelchase", lbl = A.root, blocks = blocks }
end

-- STEAMPUNK = OLDEN DAYS x STEAMPUNK (parchment manuscript frame with text rows, wax seal and candle,
-- plus brass gears, a steam pipe loop, a pressure gauge and venting steam) ----------------------
local SP = {
	BAND = OD_BROWN, BRASS = OD_BRASS, COPPER = Color3.fromRGB(160, 92, 52), DARK = Color3.fromRGB(38, 24, 14),
	CREAM = Color3.fromRGB(240, 224, 186), STEAM = Color3.fromRGB(96, 72, 48),
}

-- a gear made of frames (circle body, teeth, spokes, hub). Rotate the returned Frame to spin it.
local function spGear(parent, cx, cy, r, teeth, color, z, tr)
	local tl = math.max(math.floor(r * 0.22), 3)
	local R = r + tl
	local root = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(R * 2, R * 2),
		BackgroundTransparency = 1, ZIndex = z, Parent = parent,
	})
	local function part(x, y, w, h, rot, col, t, round)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			Rotation = rot, BackgroundColor3 = col, BackgroundTransparency = t, BorderSizePixel = 0, ZIndex = z, Parent = root,
		})
		if round then
			new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
		end
		return f
	end
	local tw = math.max(2 * math.pi * r / teeth * 0.55, 3)
	for k = 0, teeth - 1 do
		local a = k / teeth * math.pi * 2
		part(R + math.cos(a) * (r + tl * 0.4), R + math.sin(a) * (r + tl * 0.4), tw, tl * 1.4, math.deg(a) + 90, color, tr)
	end
	part(R, R, r * 2, r * 2, 0, color, tr, true)
	part(R, R, r * 1.25, r * 1.25, 0, SP.DARK, math.min(tr + 0.2, 0.9), true)
	for k = 0, 2 do
		part(R, R, r * 1.4, math.max(r * 0.14, 2), k * 60, color, tr)
	end
	part(R, R, r * 0.4, r * 0.4, 0, color, tr, true)
	part(R, R, math.max(r * 0.16, 2), math.max(r * 0.16, 2), 0, SP.DARK, tr, true)
	return root
end

-- frame, reusable on any window (pw/ph = window size)
function FXExtra.steampunkFrame(parent, pw, ph, topText, botText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, SP.BRASS)
	A.root.Parent = parent
	local box, line = A.box, A.line

	box(W / 2, 13, W, 26, 0, SP.BAND, 0.02)
	box(W / 2, H - 13, W, 26, 0, SP.BAND, 0.02)
	box(13, H / 2, 26, H, 0, SP.BAND, 0.02)
	box(W - 13, H / 2, 26, H, 0, SP.BAND, 0.02)

	local function rect(m, th, color, tr)
		line(m, m, W - m, m, th, color, tr)
		line(W - m, m, W - m, H - m, th, color, tr)
		line(W - m, H - m, m, H - m, th, color, tr)
		line(m, H - m, m, m, th, color, tr)
	end
	rect(4, 1, SP.BRASS, 0.3)
	rect(22, 1, SP.BRASS, 0.2)
	-- steam pipe loop around the window, with flanges
	rect(29, 4, SP.COPPER, 0)
	rect(28, 1, SP.CREAM, 0.55)
	local function flange(x, y, vertical)
		local f = box(x, y, vertical and 8 or 5, vertical and 5 or 8, 0, SP.BRASS, 0)
		A.outline(f, 1, SP.DARK)
	end
	for x = 80, W - 80, 110 do
		flange(x, 29, false)
		flange(x, H - 29, false)
	end
	for y = 80, H - 80, 110 do
		flange(29, y, true)
		flange(W - 29, y, true)
	end

	-- manuscript text rows in the bands (the Olden Days part)
	local function row(text, x, y, rot, w)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 20),
			Rotation = rot, BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = 13,
			TextColor3 = SP.BRASS, ZIndex = 46, Parent = A.root,
		})
	end
	local nH, nV = math.floor((W - 60) / 9), math.floor((H - 60) / 9)
	row(odRow(topText or "~ OLDEN STEAMWORKS ~", nH, "*-=-"), W / 2, 13, 0, W - 60)
	row(odRow(botText or "-=* EST. 1851 *=-", nH, "*-=-"), W / 2, H - 13, 0, W - 60)
	row(odRow("", nV, ".:o:"), 13, H / 2, 90, H - 60)
	row(odRow("", nV, ".:o:"), W - 13, H / 2, -90, H - 60)

	local function top(f, z)
		f.ZIndex = z or 48
		return f
	end
	-- corner gears instead of the plain brass bosses
	for _, c in ipairs({ { 13, 13 }, { W - 13, 13 }, { 13, H - 13 }, { W - 13, H - 13 } }) do
		local boss = box(c[1], c[2], 22, 22, 0, SP.DARK, 0.05)
		A.round(boss)
		top(boss, 47)
		spGear(A.root, c[1], c[2], 8, 8, SP.BRASS, 48, 0)
	end

	-- wax seal bottom left, with a gear pressed into it
	line(86, H - 14, 78, H - 2, 3, OD_WAX, 0.1)
	line(94, H - 14, 102, H - 2, 3, OD_WAX, 0.1)
	local seal = box(90, H - 14, 30, 30, 0, OD_WAX, 0)
	A.round(seal)
	A.outline(seal, 2, Color3.fromRGB(96, 18, 18))
	top(seal, 47)
	spGear(A.root, 90, H - 14, 8, 8, Color3.fromRGB(230, 120, 110), 49, 0)

	-- pressure gauge bottom right
	local gx, gy = W - 90, H - 13
	local disc = box(gx, gy, 30, 30, 0, SP.DARK, 0)
	A.round(disc)
	A.outline(disc, 2, SP.BRASS)
	top(disc, 47)
	for a = -150, -30, 30 do
		local ra = math.rad(a)
		top(line(gx + math.cos(ra) * 9, gy + math.sin(ra) * 9, gx + math.cos(ra) * 12, gy + math.sin(ra) * 12, 1, SP.CREAM, 0))
	end
	local na = math.rad(-62)
	top(line(gx, gy, gx + math.cos(na) * 10, gy + math.sin(na) * 10, 2, SP.COPPER, 0), 49)
	local hub = box(gx, gy, 5, 5, 0, SP.BRASS, 0)
	A.round(hub)
	top(hub, 50)
	return A.root
end

-- main-window effect: aged paper (stains, fold lines, drifting specks), slowly turning gears, a brass pipe along
-- the bottom venting steam with a candle burning on it, and the frame
function FXExtra.steampunk(fxItems, FX)
	local function put(f)
		table.insert(fxItems, { kind = "static", lbl = f })
		return f
	end
	for _ = 1, 6 do
		local sz = math.random(50, 130)
		local f = put(new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.random(60, 660), math.random(80, 440)),
			Size = UDim2.fromOffset(sz, sz), BackgroundColor3 = OD_STAIN, BackgroundTransparency = 0.9,
			BorderSizePixel = 0, ZIndex = 30, Parent = FX,
		}))
		new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
		new("UIStroke", { Color = OD_STAIN, Thickness = 2, Transparency = 0.82, Parent = f })
	end
	put(new("Frame", { Position = UDim2.fromOffset(360, 0), Size = UDim2.fromOffset(1, 480), BackgroundColor3 = OD_INK, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 30, Parent = FX }))
	put(new("Frame", { Position = UDim2.fromOffset(0, 240), Size = UDim2.fromOffset(720, 1), BackgroundColor3 = OD_INK, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 30, Parent = FX }))
	for _ = 1, 18 do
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

	for i, g in ipairs({
		{ 70, 410, 62, 14, 1, 14 }, { 172, 462, 34, 9, -1, 25 }, { 650, 62, 52, 12, -1, 12 },
		{ 590, 114, 30, 8, 1, 22 }, { 692, 300, 24, 8, 1, 28 }, { 330, 40, 26, 8, -1, 24 },
	}) do
		local gear = spGear(FX, g[1], g[2], g[3], g[4], (i % 2 == 0) and SP.COPPER or SP.BRASS, 30, 0.5)
		table.insert(fxItems, { kind = "gear", lbl = gear, dir = g[5], speed = g[6], phase = i * 11 })
	end

	put(new("Frame", {
		Position = UDim2.fromOffset(0, 448), Size = UDim2.fromOffset(720, 14), BackgroundColor3 = SP.BRASS,
		BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 31, Parent = FX,
	}))
	put(new("Frame", {
		Position = UDim2.fromOffset(0, 451), Size = UDim2.fromOffset(720, 2), BackgroundColor3 = SP.CREAM,
		BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 31, Parent = FX,
	}))
	for x = 60, 700, 120 do
		put(new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, 444), Size = UDim2.fromOffset(10, 22),
			BackgroundColor3 = SP.COPPER, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 31, Parent = FX,
		}))
	end
	for _, vx in ipairs({ 250, 420, 560 }) do
		put(new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(vx, 448), Size = UDim2.fromOffset(16, 10),
			BackgroundColor3 = SP.COPPER, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 31, Parent = FX,
		}))
		for _ = 1, 4 do
			local travel = math.random(110, 170)
			local lbl = new("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20),
				Text = rndc("oO0"), Font = Enum.Font.Code, TextSize = 14, TextColor3 = SP.STEAM, TextTransparency = 0.5,
				ZIndex = 32, Parent = FX,
			})
			table.insert(fxItems, {
				kind = "steam", lbl = lbl, x = vx, y0 = 438, y = 438 - math.random() * travel, travel = travel,
				rise = math.random(22, 34), phase = math.random() * 6.28,
			})
		end
	end

	-- candle standing on the pipe
	local candle = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(660, 449), BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.fromOffset(0, 0), RichText = true,
		Text = candleText(OD_FLAMES[1]), Font = Enum.Font.Code, TextSize = 14, LineHeight = 0.9,
		TextColor3 = OD_INK, TextTransparency = 0.1, ZIndex = 33, Parent = FX,
	})
	table.insert(fxItems, { kind = "flame", lbl = candle, acc = 0 })

	table.insert(fxItems, { kind = "static", lbl = FXExtra.steampunkFrame(Main, 720, 480, "~ OLDEN STEAMWORKS ~", "-=* EST. 1851 *=-") })
end
-- BLUEPRINT (engineering drawing sheet: ruler-tick frame, registration marks, title block, wireframe cube) ----
local BP = {
	INK = Color3.fromRGB(160, 215, 255), DIM = Color3.fromRGB(86, 150, 225), BAND = Color3.fromRGB(8, 30, 76),
	DARK = Color3.fromRGB(4, 18, 50), WHITE = Color3.fromRGB(232, 246, 255),
}

function FXExtra.blueprintFrame(parent, pw, ph, topText)
	local pad = 26
	local W, H = pw + pad * 2, ph + pad * 2
	local A = newArt(-pad, -pad, W, H, BP.INK)
	A.root.Parent = parent
	local box, line = A.box, A.line

	box(W / 2, 13, W, 26, 0, BP.BAND, 0.08)
	box(W / 2, H - 13, W, 26, 0, BP.BAND, 0.08)
	box(13, H / 2, 26, H, 0, BP.BAND, 0.08)
	box(W - 13, H / 2, 26, H, 0, BP.BAND, 0.08)
	local function rect(m, color, tr)
		line(m, m, W - m, m, 1, color, tr)
		line(W - m, m, W - m, H - m, 1, color, tr)
		line(W - m, H - m, m, H - m, 1, color, tr)
		line(m, H - m, m, m, 1, color, tr)
	end
	rect(1, BP.INK, 0.25)
	rect(25, BP.INK, 0.05)

	-- ruler ticks along the inner edge of every band (long tick every 50 px)
	for x = 30, W - 30, 10 do
		local len = (((x - 30) / 10) % 5 == 0) and 9 or 5
		line(x, 25 - len, x, 25, 1, BP.INK, 0.25)
		line(x, H - 25, x, H - 25 + len, 1, BP.INK, 0.25)
	end
	for y = 30, H - 30, 10 do
		local len = (((y - 30) / 10) % 5 == 0) and 9 or 5
		line(25 - len, y, 25, y, 1, BP.INK, 0.25)
		line(W - 25, y, W - 25 + len, y, 1, BP.INK, 0.25)
	end
	-- ruler numbers on the top band
	for x = 80, W - 80, 50 do
		if math.abs(x - W / 2) > 90 then
			new("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 7), Size = UDim2.fromOffset(30, 10),
				BackgroundTransparency = 1, Text = tostring(x - 30), Font = Enum.Font.Code, TextSize = 8,
				TextColor3 = BP.DIM, ZIndex = 46, Parent = A.root,
			})
		end
	end

	local function top(f, z)
		f.ZIndex = z or 48
		return f
	end
	-- registration marks in the corners: ring + cross hair
	for _, c in ipairs({ { 13, 13 }, { W - 13, 13 }, { 13, H - 13 }, { W - 13, H - 13 } }) do
		local x, y = c[1], c[2]
		local ring = box(x, y, 14, 14, 0, BP.DARK, 1)
		A.round(ring)
		A.outline(ring, 1, BP.INK)
		top(ring, 47)
		top(line(x - 12, y, x + 12, y, 1, BP.INK, 0.1))
		top(line(x, y - 12, x, y + 12, 1, BP.INK, 0.1))
		local dot = box(x, y, 3, 3, 0, BP.WHITE, 0)
		A.round(dot)
		top(dot, 49)
	end

	-- drawing title on the top band
	local tb = box(W / 2, 13, 150, 16, 0, BP.DARK, 0)
	A.outline(tb, 1, BP.INK)
	top(tb, 47)
	new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W / 2, 13), Size = UDim2.fromOffset(150, 16),
		BackgroundTransparency = 1, Text = topText or "~ BLUEPRINT ~", Font = Enum.Font.Code, TextSize = 11,
		TextColor3 = BP.INK, ZIndex = 48, Parent = A.root,
	})

	-- title block on the bottom right (two cells)
	local bx = W - 110
	local blk = box(bx, H - 13, 190, 20, 0, BP.DARK, 0)
	A.outline(blk, 1, BP.INK)
	top(blk, 47)
	top(line(bx, H - 22, bx, H - 4, 1, BP.INK, 0.1))
	for i, txt in ipairs({ "SCALE 1:1", "SHEET 1/1" }) do
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bx + (i == 1 and -47 or 47), H - 13),
			Size = UDim2.fromOffset(90, 16), BackgroundTransparency = 1, Text = txt, Font = Enum.Font.Code,
			TextSize = 10, TextColor3 = BP.INK, ZIndex = 48, Parent = A.root,
		})
	end

	-- revision marker (triangle with a letter) on the bottom left
	local rx, ry = 90, H - 13
	local back = box(rx, ry, 30, 22, 0, BP.DARK, 0)
	A.outline(back, 1, BP.INK)
	top(back, 47)
	top(line(rx, ry - 8, rx - 8, ry + 6, 1, BP.INK, 0))
	top(line(rx, ry - 8, rx + 8, ry + 6, 1, BP.INK, 0))
	top(line(rx - 8, ry + 6, rx + 8, ry + 6, 1, BP.INK, 0))
	new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(rx, ry + 1), Size = UDim2.fromOffset(12, 12),
		BackgroundTransparency = 1, Text = "A", Font = Enum.Font.Code, TextSize = 9, TextColor3 = BP.WHITE,
		ZIndex = 50, Parent = A.root,
	})
	return A.root
end

local CUBE_VERTS, CUBE_EDGES = {}, {}
for i = 0, 7 do
	CUBE_VERTS[i + 1] = { (i % 2 == 0) and -1 or 1, (math.floor(i / 2) % 2 == 0) and -1 or 1, (math.floor(i / 4) % 2 == 0) and -1 or 1 }
end
for i = 0, 7 do
	for _, bit in ipairs({ 1, 2, 4 }) do
		if math.floor(i / bit) % 2 == 0 then
			table.insert(CUBE_EDGES, { i + 1, i + bit + 1 })
		end
	end
end

-- main-window effect: grid paper, a compass drawing a circle, a rotating wireframe cube, live dimension numbers,
-- plotted points, a scan line and the drawing-sheet frame
function FXExtra.blueprint(fxItems, FX)
	local function put(f)
		table.insert(fxItems, { kind = "static", lbl = f })
		return f
	end
	local function bar(x, y, w, h, color, tr)
		return put(new("Frame", {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
			BackgroundTransparency = tr, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
		}))
	end
	for x = 0, 720, 36 do
		bar(x, 0, 1, 480, BP.DIM, (x % 144 == 0) and 0.78 or 0.9)
	end
	for y = 0, 480, 36 do
		bar(0, y, 720, 1, BP.DIM, (y % 144 == 0) and 0.78 or 0.9)
	end

	-- circle + cross hair + compass arm
	local ccx, ccy, R = 560, 170, 78
	local circ = put(new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ccx, ccy), Size = UDim2.fromOffset(R * 2, R * 2),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
	}))
	new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = circ })
	new("UIStroke", { Color = BP.INK, Thickness = 1, Transparency = 0.3, Parent = circ })
	local inner = put(new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ccx, ccy), Size = UDim2.fromOffset(R, R),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 30, Parent = FX,
	}))
	new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = inner })
	new("UIStroke", { Color = BP.DIM, Thickness = 1, Transparency = 0.5, Parent = inner })
	bar(ccx - R - 14, ccy, R * 2 + 28, 1, BP.INK, 0.6)
	bar(ccx, ccy - R - 14, 1, R * 2 + 28, BP.INK, 0.6)
	local arm = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ccx, ccy), Size = UDim2.fromOffset(R * 2, R * 2),
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 31, Parent = FX,
	})
	new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(R, R), Size = UDim2.fromOffset(R, 1),
		BackgroundColor3 = BP.WHITE, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 31, Parent = arm,
	})
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(R * 2, R), Size = UDim2.fromOffset(6, 6),
		BackgroundColor3 = BP.WHITE, BorderSizePixel = 0, ZIndex = 32, Parent = arm,
	}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	table.insert(fxItems, { kind = "gear", lbl = arm, dir = 1, speed = 45, phase = 0 })

	local function caption(x, y, text, size)
		return put(new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(240, 14),
			BackgroundTransparency = 1, Text = text, Font = Enum.Font.Code, TextSize = size or 11, TextColor3 = BP.DIM,
			TextTransparency = 0.1, ZIndex = 31, Parent = FX,
		}))
	end
	caption(ccx, ccy + R + 28, "FIG. 2   SECTION A-A")
	local rl = caption(ccx + R - 6, ccy - R - 12, "R78.00", 11)
	rl.TextColor3 = BP.INK
	rl.Size = UDim2.fromOffset(70, 14)
	table.insert(fxItems, { kind = "dim", lbl = rl, acc = 0, fmt = "R%.2f", base = 78 })

	-- wireframe cube
	local cube = new("Frame", {
		Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 31, Parent = FX,
	})
	local lines = {}
	for i = 1, #CUBE_EDGES do
		lines[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 2), BackgroundColor3 = BP.INK,
			BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 31, Parent = cube,
		})
	end
	table.insert(fxItems, { kind = "wire", lbl = cube, lines = lines, verts = CUBE_VERTS, edges = CUBE_EDGES, cx = 140, cy = 160, s = 44 })
	caption(140, 250, "FIG. 1   ISOMETRIC VIEW")

	-- dimension line with live number
	put(new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(250, 340), Size = UDim2.fromOffset(420, 14),
		BackgroundTransparency = 1, Text = "|<-------------------------------------->|", Font = Enum.Font.Code,
		TextSize = 12, TextColor3 = BP.INK, TextTransparency = 0.25, ZIndex = 31, Parent = FX,
	}))
	local dl = put(new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(250, 326), Size = UDim2.fromOffset(120, 14),
		BackgroundTransparency = 1, Text = "280.00", Font = Enum.Font.Code, TextSize = 11, TextColor3 = BP.WHITE,
		ZIndex = 31, Parent = FX,
	}))
	table.insert(fxItems, { kind = "dim", lbl = dl, acc = 0, fmt = "%.2f mm", base = 280 })

	-- plotted points drifting about
	for _ = 1, 20 do
		local lbl = new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(14, 14),
			Text = rndc("+x.:'"), Font = Enum.Font.Code, TextSize = math.random(11, 16),
			TextColor3 = (math.random() < 0.5) and BP.INK or BP.DIM, TextTransparency = 0.4, ZIndex = 30, Parent = FX,
		})
		table.insert(fxItems, {
			kind = "ember", lbl = lbl, x = math.random(0, 720), y = math.random(0, 480),
			speed = math.random(4, 12), phase = math.random() * 6.28, rate = 0.6 + math.random() * 1.4,
		})
	end

	-- scan line
	local sl = new("Frame", {
		Size = UDim2.fromOffset(720, 2), BackgroundColor3 = BP.INK, BackgroundTransparency = 0.6, BorderSizePixel = 0,
		ZIndex = 31, Parent = FX,
	})
	table.insert(fxItems, { kind = "scan", lbl = sl, speed = 70 })

	table.insert(fxItems, { kind = "static", lbl = FXExtra.blueprintFrame(Main, 720, 480, "~ BLUEPRINT ~") })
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
	aframe = true, abray = true, abbubble = true, abjelly = true, abfish = true, abkelp = true, pixelcat = true, pixelchase = true, sframe = true, gear = true, steam = true, scan = true, wire = true, dim = true, pixelstar = true, pixelshoot = true, pixellamp = true, pixelbird = true, pixelflock = true, pixelcloud = true, sgrid = true, nframe = true,
	ember = true, flame = true, lantern = true, oakcanopy = true, leaf = true, corona = true, snow = true,
}

function setThemeFX(name)
	clearFX()
	if not State.FX then
		return
	end
	if name == "Sakura Tree" then
		buildSakura()
	elseif name == "Abyss" then
		FXExtra.abyss(fxItems, FX)
	elseif name == "Synthwave" then
		FXExtra.synth(fxItems, FX)
	elseif name == "Olden Days" then
		FXExtra.olden(fxItems, FX)
	elseif name == "Eclipse" then
		FXExtra.eclipse(fxItems, FX)
	elseif name == "Steampunk" then
		FXExtra.steampunk(fxItems, FX)
	elseif name == "Blueprint" then
		FXExtra.blueprint(fxItems, FX)
	elseif name == "Pixel" then
		FXExtra.pixel(fxItems, FX)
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
	CombatBorderHook(name)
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
	elseif l:find("steam") or l:find("brass") or l:find("gear") or l:find("cog") then
		return "Steampunk"
	elseif l:find("blue") or l:find("draft") or l:find("technical") or l:find("schematic") then
		return "Blueprint"
	elseif l:find("pixel") or l:find("cat") then
		return "Pixel"
	elseif l:find("abyss") or l:find("ocean") or l:find("deep") then
		return "Abyss"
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
local HIJACK_KEY = KeyUtil.make("Hijack")
local Hijack = { On = false, AutoFire = true, AutoReload = true, NoRecoil = true, Rate = 0.03 }
local setHijack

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
		"{A}>_CombatPanel=True{/}  hack buttons + TP list (close it with its X)",
		"{A}>_WeaponHijack=True{/} (key J)  auto reload, auto fire (hold LMB), zero recoil, fast fire (owner / admin)",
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
	{ ">_WeaponHijack=True / False", "owner / admin gun mod: keeps ammo full (auto reload), fires automatically while LMB is held even on semi-auto guns, zero recoil / spread, much faster fire rate. Key J toggles it (rebind with >_Keybind=Hijack <key>). >_WeaponHijack=Scan lists the values it found on your equipped gun. Tune it in the settings tab (WEAPON HIJACK)" },
	{ ">_CombatPanel=True", "opens the combat panel: an ON / OFF button for every hack (aimbot, ESP, freecam, noclip, weapon hijack; nothing adjustable) plus a TP button for every player and a name box (type a name, press ENTER to teleport). Its border follows your theme. It only closes with its X button" },
	{ ">_Keybind=<command> <key>", "rebind a key, e.g. >_Keybind=Noclip C (aimbot / esp / freecam / noclip / hijack need a single letter; ui and aimhold can use any key, aimhold also rmb). Commands: aimbot, esp, freecam, noclip, hijack, ui, aimhold. >_Keybind alone lists them" },
	{ h = "THEMES" },
	{ ">_ThemeMenu=True / False", "adds (or removes) a THEMES tab. Secret themes only show up in it after the reveal code (last line of this list). Click a theme to apply it" },
	{ ">_Themes", "list every theme and show which is active. Alias: >_Ls" },
	{ ">_Theme=<name>", "Terminal (default). Secret themes work once revealed" },
	{ ">_Palette", "print the colors of the current theme" },
	{ ">_FX=True / False", "theme effects on or off" },
	{ h = "SECRET" },
	{ ">_Theme=SakuraTree", "secret theme (locked until the reveal code is sent). Also: sakura" },
	{ ">_Theme=Pixel", "secret theme (evening pixel sky: twinkling stars, shooting star, moon, utility pole with power lines, a cat swinging its tail, bird on the wire, flickering lamp, chasing-lights pixel frame). Also: pixel, cat" },
	{ ">_Theme=Abyss", "secret theme (deep ocean: sunlight rays, bubbles, pulsing jellyfish, fish, swaying kelp, riveted submarine-hull frame with portholes). Also: ocean, deep" },
	{ ">_Theme=Synthwave", "secret theme. Also: synth, neon, retro" },
	{ ">_Theme=Blueprint", "secret theme (engineering drawing: ruler-tick frame with registration marks and a title block, a rotating wireframe cube, a compass drawing a circle, live dimension numbers). Also: blue, draft, technical" },
	{ ">_Theme=Steampunk", "secret theme (Olden Days parchment manuscript frame + brass gears, steam pipes and a candle). Also: steam, brass, gear, cog" },
	{ ">_Theme=Eclipse", "secret theme (midnight + corona, aged chart frame). Also: lunar, moon" },
	{ ">_ImportBackup=True", "startup password only" },
	{ ">_ConsolePermission=True", "startup password only" },
	{ ">_root@owner:~$ panel", "startup password only" },
	{ ">_root@owner:~$ commands", "SECRET COMMAND: opens this command list" },
	{ "[o] button (terminal)", "tiny button in the bottom right corner of the terminal: applies Olden Days (not a listed theme) AND runs the consoletheme command (unlocks the secret themes)" },
	{ "[o] button (startup)", "VERY tiny button in the top right corner of the password screen: turns the Olden Days look on / off for the password area" },
	{ "[auto] button", "on the startup screen: types the third access code for you" },
	{ h = "KEYS" },
	{ "E / H / M / N / J", "aimbot / ESP / freecam / noclip / weapon hijack (rebind with >_Keybind=<command> <key> or in the settings tab). Right mouse = aim. Enter = show / hide the UI. Up / Down in the box = command history. Windows are moved by dragging the small minimap box on their title bar" },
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
	-- per-theme border: Abyss / Synthwave use the SAME full frames as the main window,
	-- Olden Days its full frame, Sakura Tree a mini border, nothing on the default Terminal theme
	local abRoot, abItem = FXExtra.abyssFrame(Frame, 470, 400, "~ COMMANDS ~", "-- DEPTH 3000 M --")
	local pxRoot, pxItem = FXExtra.pixelFrame(Frame, 470, 400, "> COMMANDS <", "[ PIXEL ]")
	local swRoot, swItem = FXExtra.synthFrame(Frame, 470, 400, ">> COMMANDS <<", "[ SYNTH_OS ]")
	local spRoot = FXExtra.steampunkFrame(Frame, 470, 400, "~ COMMANDS ~", "-=* EST. 1851 *=-")
	local ecRoot = FXExtra.eclipseBorder(Frame, 470, 400, "~ COMMANDS ~", "-=* TOTALITY *=-")
	local bpRoot = FXExtra.blueprintFrame(Frame, 470, 400, "~ COMMANDS ~")
	local cmdAnim = { ["Abyss"] = abItem, ["Synthwave"] = swItem, ["Pixel"] = pxItem }
	local cmdBorders = {
		["Olden Days"] = FXExtra.oldenBorder(Frame, 470, 400, "~ COMMANDS ~", "-=* EST. 1884 *=-"),
		["Abyss"] = abRoot,
		["Synthwave"] = swRoot,
		["Steampunk"] = spRoot,
		["Blueprint"] = bpRoot,
		["Eclipse"] = ecRoot,
		["Sakura Tree"] = (FXExtra.sakuraFrame(Frame, 470, 400, "~ COMMANDS ~", "-=* HANAMI *=-")),
		["Pixel"] = pxRoot,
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

	-- WEAPON HIJACK ---------------------------------------------------------
	section("WEAPON HIJACK", ColR)
	toggleRow("Weapon hijack", function() return Hijack.On end, function(v) setHijack(v) end)
	keyRow("Weapon hijack key", function() return HIJACK_KEY end, function(v) HIJACK_KEY = v end)
	toggleRow("Auto fire (hold LMB)", function() return Hijack.AutoFire end, function(v) Hijack.AutoFire = v end)
	toggleRow("Auto reload (ammo full)", function() return Hijack.AutoReload end, function(v) Hijack.AutoReload = v end)
	toggleRow("Zero recoil / spread", function() return Hijack.NoRecoil end, function(v) Hijack.NoRecoil = v end)
	sliderRow("Shot delay", 0.01, 0.3, 0.01, function() return Hijack.Rate end, function(v) Hijack.Rate = v end,
		function(v) return string.format("%.2f s", v) end)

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
-- WEAPON HIJACK (>_WeaponHijack=True) - OWNER / ADMIN tool for your own game.
-- Client-side: patches the equipped gun's settings (attributes + any settings ModuleScript inside the tool),
-- keeps the ammo full, forces full-auto while LMB is held and fires faster than the gun's own delay.
-- If your game checks ammo / fire rate on the SERVER, whitelist admins there too (client edits can't override that).
----------------------------------------------------------------------
-- put your owner / admin check in here (returns true when this player may use it)
local function canUseWeaponHijack()
	return true
end

do
	-- Every frame the equipped gun's values are re-applied, so a gun script that resets them can't win.
	-- A "slot" is one value found on the tool: an attribute, a key of a settings ModuleScript, or a Number/Int/BoolValue.
	local slots, slotTool, lastScan = {}, nil, 0
	local saved = {}   -- [container] = { [key] = { original value, kind } }  (to restore when switched off)
	local peaks = {}   -- [container] = { [key] = highest ammo seen }
	local lastFire, lastReload, lastRemoteScan, reloadRemotes = 0, 0, 0, {}

	local function has(list, k)
		for _, n in ipairs(list) do
			if k == n then
				return true
			end
		end
		return false
	end
	local MAX_KEYS = { "maxammo", "magsize", "magazinesize", "clipsize", "maxclip", "ammocapacity", "magcapacity", "maxmag", "maxbullets", "capacity", "maxcurrentammo" }
	local AMMO_KEYS = { "currentammo", "ammo", "bullets", "magammo", "ammoinclip", "clipammo", "loadedammo", "currentclip", "currentmag", "mag", "clip", "magazine", "ammocount" }
	local RESERVE_KEYS = { "storedammo", "reserveammo", "totalammo", "extraammo", "spareammo", "reserve", "stored", "maxstoredammo" }
	local RELOADING_KEYS = { "reloading", "isreloading" }
	local RELOADTIME_KEYS = { "reloadtime", "reloaddelay", "reloadduration", "reloadspeed" }
	local RATE_KEYS = { "firerate", "firedelay", "cooldown", "shotdelay", "shootdelay", "firecooldown", "timebetweenshots", "rateoffire" }
	local AUTO_KEYS = { "autofire", "auto", "automatic", "isautomatic", "isauto", "fullauto" }

	-- what a key is for (nil = leave it alone)
	local function classify(key, value)
		if type(key) ~= "string" then
			return nil
		end
		local k = key:lower()
		local tv = type(value)
		if tv == "number" then
			if k:find("recoil") or k:find("spread") or k:find("kick") or k:find("bloom") then
				return "zero"
			elseif has(RATE_KEYS, k) then
				return "rate"
			elseif has(MAX_KEYS, k) then
				return "max"
			elseif has(AMMO_KEYS, k) then
				return "cur"
			elseif has(RESERVE_KEYS, k) then
				return "reserve"
			elseif has(RELOADTIME_KEYS, k) then
				return "rtime"
			end
		elseif tv == "boolean" then
			if has(AUTO_KEYS, k) then
				return "auto"
			elseif has(RELOADING_KEYS, k) then
				return "reloading"
			end
		end
		return nil
	end

	local function sget(sl)
		if sl.kind == "attr" then
			return sl.c:GetAttribute(sl.key)
		elseif sl.kind == "val" then
			return sl.c.Value
		end
		return sl.c[sl.key]
	end
	local function sraw(sl, v)
		if sl.kind == "attr" then
			sl.c:SetAttribute(sl.key, v)
		elseif sl.kind == "val" then
			sl.c.Value = v
		else
			sl.c[sl.key] = v
		end
	end
	local function sset(sl, v)
		local cur = sget(sl)
		if cur == v then
			return
		end
		saved[sl.c] = saved[sl.c] or {}
		if saved[sl.c][sl.key] == nil then
			saved[sl.c][sl.key] = { cur, sl.kind }
		end
		sraw(sl, v)
	end

	local function scanTool(tool)
		slots = {}
		local function add(c, key, value, kind)
			local role = classify(key, value)
			if role then
				table.insert(slots, { c = c, key = key, kind = kind, role = role })
			end
		end
		for key, value in pairs(tool:GetAttributes()) do
			add(tool, key, value, "attr")
		end
		for _, d in ipairs(tool:GetDescendants()) do
			if d:IsA("ModuleScript") then
				local ok, t = pcall(require, d)
				if ok and type(t) == "table" then
					for key, value in pairs(t) do
						add(t, key, value, "tbl")
					end
				end
			elseif d:IsA("NumberValue") or d:IsA("IntValue") or d:IsA("BoolValue") then
				add(d, d.Name, d.Value, "val")
			end
			for key, value in pairs(d:GetAttributes()) do
				add(d, key, value, "attr")
			end
		end
	end

	-- RemoteEvents / RemoteFunctions with "reload" in the name (used when the gun is empty and can't be refilled directly)
	local function findReloadRemotes(tool)
		table.clear(reloadRemotes)
		local function look(root)
			for _, d in ipairs(root:GetDescendants()) do
				if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) and d.Name:lower():find("reload") then
					table.insert(reloadRemotes, d)
				end
			end
		end
		pcall(look, game:GetService("ReplicatedStorage"))
		pcall(look, tool)
	end

	local function fireReload(tool)
		for _, r in ipairs(reloadRemotes) do
			task.spawn(function()
				pcall(function()
					if r:IsA("RemoteEvent") then
						r:FireServer(tool)
					else
						r:InvokeServer(tool)
					end
				end)
			end)
		end
	end

	local function applyAll(tool, now)
		local mx
		for _, sl in ipairs(slots) do
			if sl.role == "max" and not sl.dead then
				local ok, v = pcall(sget, sl)
				if ok and type(v) == "number" and v > 0 then
					mx = math.max(mx or 0, v)
				end
			end
		end
		local empty = false
		for _, sl in ipairs(slots) do
			if not sl.dead then
				local ok = pcall(function()
					local v, r = sget(sl), sl.role
					if r == "zero" then
						if Hijack.NoRecoil then
							sset(sl, 0)
						end
					elseif r == "auto" then
						if Hijack.AutoFire then
							sset(sl, true)
						end
					elseif r == "rate" then
						sset(sl, Hijack.Rate)
					elseif r == "cur" and Hijack.AutoReload and type(v) == "number" then
						peaks[sl.c] = peaks[sl.c] or {}
						local pk = math.max(peaks[sl.c][sl.key] or 0, v)
						peaks[sl.c][sl.key] = pk
						local target = mx or pk
						if v < target then
							if v <= 0 then
								empty = true
							end
							sset(sl, target)
						end
					elseif r == "reserve" and Hijack.AutoReload and type(v) == "number" and v < 999 then
						sset(sl, 999)
					elseif r == "reloading" and Hijack.AutoReload and v == true then
						sset(sl, false)
					elseif r == "rtime" and Hijack.AutoReload then
						sset(sl, 0)
					end
				end)
				if not ok then
					sl.dead = true -- read-only / gone: stop touching it
					if sl.role == "cur" then
						empty = true
					end
				end
			end
		end
		-- couldn't refill it ourselves: ask the game to reload (throttled)
		if empty and Hijack.AutoReload and now - lastReload > 0.5 then
			lastReload = now
			fireReload(tool)
		end
	end

	local function restoreAll()
		for c, keys in pairs(saved) do
			for key, pair in pairs(keys) do
				pcall(sraw, { c = c, key = key, kind = pair[2] }, pair[1])
			end
		end
		table.clear(saved)
		table.clear(peaks)
		slots, slotTool = {}, nil
	end

	-- is the mouse over one of our own windows? (so clicking their buttons doesn't auto fire)
	local function mouseOverUI()
		local m = UIS:GetMouseLocation() - Vector2.new(0, 36) -- GetMouseLocation includes the top bar inset
		for _, o in ipairs(PlayerGui:GetGuiObjectsAtPosition(m.X, m.Y)) do
			local top = o
			while top.Parent and top.Parent ~= Gui do
				top = top.Parent
			end
			if top.Parent == Gui and (top.Name == "Main" or top.Name == "CommandList" or top.Name == "CombatPanel") then
				return true
			end
		end
		return false
	end

	-- >_WeaponHijack=Scan : lists what was found on the equipped gun (to tune the key names for your game)
	function Hijack.scan()
		local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
		if not tool then
			return addLine("{S}[ XX ] equip a gun first.{/}")
		end
		scanTool(tool)
		addLine("{A}weapon scan{/}  tool: " .. esc(tool.Name) .. "  {S}(" .. #slots .. " values){/}")
		for _, sl in ipairs(slots) do
			local ok, v = pcall(sget, sl)
			addLine(("  %-9s %s = %s"):format(sl.role, esc(sl.key), ok and esc(tostring(v)) or "?"))
		end
		findReloadRemotes(tool)
		addLine("{S}reload remotes: " .. #reloadRemotes .. "{/}")
		for _, r in ipairs(reloadRemotes) do
			addLine("  " .. esc(r:GetFullName()))
		end
		if #slots == 0 then
			addLine("{S}nothing recognised. the gun keeps its values somewhere else (a local variable?).{/}")
		end
	end

	RunService.Heartbeat:Connect(function()
		if not Hijack.On then
			return
		end
		local char = LocalPlayer.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if not tool then
			slotTool = nil
			return
		end
		local now = os.clock()
		if tool ~= slotTool or now - lastScan > 1 then
			if tool ~= slotTool then
				lastRemoteScan = 0
			end
			slotTool, lastScan = tool, now
			pcall(scanTool, tool)
		end
		if now - lastRemoteScan > 5 then
			lastRemoteScan = now
			pcall(findReloadRemotes, tool)
		end
		applyAll(tool, now)
		if Hijack.AutoFire and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			and not UIS:GetFocusedTextBox() and not mouseOverUI() and now - lastFire >= Hijack.Rate then
			lastFire = now
			pcall(function()
				tool:Activate()
			end)
		end
	end)

	function setHijack(v)
		if v == nil then
			v = not Hijack.On
		end
		if v and not canUseWeaponHijack() then
			return addLine("{S}[ XX ] weapon hijack: owner / admin only.{/}")
		end
		Hijack.On = v
		if not v then
			restoreAll()
		end
		RefreshSettings()
		addLine("{A}[ OK ]{/} weapon hijack: " .. (v and "on" or "off")
			.. (v and "  {S}(auto reload, auto fire on LMB hold, zero recoil, fast fire){/}" or ""))
		Notify("Weapon hijack", v and "enabled" or "disabled", 2)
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
	hijack = { kind = "letter", get = function() return HIJACK_KEY end, set = function(k) HIJACK_KEY = k end },
	ui = { kind = "key", get = function() return TOGGLE_KEY end, set = function(k) TOGGLE_KEY = k end },
	aimhold = { kind = "aim", get = function() return AIM_HOLD end, set = function(k) AIM_HOLD = k end },
}
local BindOrder = { "aimbot", "esp", "freecam", "noclip", "hijack", "ui", "aimhold" }
local BindAlias = { menu = "ui", toggle = "ui", hold = "aimhold", aimkey = "aimhold", fc = "freecam", nc = "noclip", weaponhijack = "hijack", wh = "hijack", gun = "hijack" }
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
	addLine("{A}keybinds{/}  {S}usage: >_Keybind=<command> <key>   e.g. >_Keybind=Freecam P  (aimbot / esp / freecam / noclip / hijack = one letter){/}")
	for _, n in ipairs(BindOrder) do
		addLine(("  %-8s %s"):format(n, Binds[n].get().Name))
	end
end

local function setBind(c, k)
	c = c:lower()
	c = BindAlias[c] or c
	local b = Binds[c]
	if not b then
		return addLine("{S}unknown command '" .. esc(c) .. "'. bindable: aimbot, esp, freecam, noclip, hijack, ui, aimhold{/}")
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

----------------------------------------------------------------------
-- COMBAT PANEL (>_CombatPanel=True)
-- ON / OFF buttons for every hack (nothing adjustable here) and a teleport list. The teleport only exists in this panel.
-- Its border follows the current theme. It is NOT closed by hide / the UI key / commands, only by its own X button.
----------------------------------------------------------------------
local CombatUI, CombatUIOpen
do
	local PW, PH = 340, 440
	local Frame = new("Frame", {
		Name = "CombatPanel", Size = UDim2.fromOffset(PW, PH), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 215, 0.5, 0), BorderSizePixel = 0, Active = true, Visible = false,
		ZIndex = 10, Parent = Gui,
	}, { stroke("Stroke", 1) })
	fade(Frame, "Card", 90, 0)
	local sc = new("UIScale", { Scale = baseScale, Parent = Frame })

	-- per-theme borders, built the first time the panel opens
	local borders, anim
	local function buildBorders()
		local abRoot, abItem = FXExtra.abyssFrame(Frame, PW, PH, "~ COMBAT ~", "-- DEPTH 3000 M --")
		local pxRoot, pxItem = FXExtra.pixelFrame(Frame, PW, PH, "> COMBAT <", "[ PIXEL ]")
		local swRoot, swItem = FXExtra.synthFrame(Frame, PW, PH, ">> COMBAT <<", "[ SYNTH_OS ]")
		borders = {
			["Olden Days"] = FXExtra.oldenBorder(Frame, PW, PH, "~ COMBAT ~", "-=* EST. 1884 *=-"),
			["Abyss"] = abRoot,
			["Synthwave"] = swRoot,
			["Steampunk"] = FXExtra.steampunkFrame(Frame, PW, PH, "~ COMBAT ~", "-=* EST. 1851 *=-"),
			["Eclipse"] = FXExtra.eclipseBorder(Frame, PW, PH, "~ COMBAT ~", "-=* TOTALITY *=-"),
			["Sakura Tree"] = (FXExtra.sakuraFrame(Frame, PW, PH, "~ COMBAT ~", "-=* HANAMI *=-")),
			["Pixel"] = pxRoot,
			["Blueprint"] = FXExtra.blueprintFrame(Frame, PW, PH, "~ COMBAT ~"),
		}
		anim = { ["Abyss"] = abItem, ["Synthwave"] = swItem, ["Pixel"] = pxItem }
	end
	CombatBorderHook = function(name)
		if borders then
			for n, root in pairs(borders) do
				root.Visible = (n == name)
			end
		end
	end
	local animT = 0
	RunService.RenderStepped:Connect(function(dt)
		if not Frame.Visible or not anim then
			return
		end
		local it = anim[CurrentThemeName]
		if it then
			animT += dt
			FXExtra.step(it, animT, dt, false)
		end
	end)

	-- header ------------------------------------------------------------
	local header = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, ZIndex = 10, Parent = Frame })
	local title = new("TextLabel", {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1,
		Text = "> COMBAT PANEL", Font = Enum.Font.Code, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 10, Parent = header,
	})
	bind(title, "TextColor3", "Text")
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(24, 24),
		Text = "X", Font = Enum.Font.Code, TextSize = 13, AutoButtonColor = false, ZIndex = 11, Parent = header,
	}, { stroke("Stroke") })
	bind(close, "BackgroundColor3", "Elem")
	bind(close, "TextColor3", "Sub")
	close.Activated:Connect(function()
		Frame.Visible = false
	end)
	dragHandle(Frame, header, UDim2.new(1, -40, 0.5, 0), 12)

	local function sectionLabel(text, y)
		local l = new("TextLabel", {
			Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, 18), BackgroundTransparency = 1,
			Text = "-- " .. text .. " --", Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 10, Parent = Frame,
		})
		bind(l, "TextColor3", "Sub")
	end

	-- hacks: on / off only ---------------------------------------------
	sectionLabel("HACKS (on / off)", 38)
	local HACKS = {
		{ "Aimbot", function() return Aim.On end, function(v) setAimbot(v) end },
		{ "ESP", function() return ESPOpt.On end, function(v) setESP(v) end },
		{ "Freecam", function() return Freecam.On end, function(v) setFreecam(v) end },
		{ "Noclip", function() return Noclip.On end, function(v) setNoclip(v) end },
		{ "Weapon Hijack", function() return Hijack.On end, function(v) setHijack(v) end },
	}
	local hackBtns = {}
	for i, h in ipairs(HACKS) do
		local row = new("Frame", {
			Position = UDim2.fromOffset(10, 58 + (i - 1) * 32), Size = UDim2.new(1, -20, 0, 28), BorderSizePixel = 0,
			ZIndex = 10, Parent = Frame,
		}, { stroke("Stroke") })
		bind(row, "BackgroundColor3", "Elem")
		local nameLbl = new("TextLabel", {
			Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1, Text = h[1],
			Font = Enum.Font.Code, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 11, Parent = row,
		})
		bind(nameLbl, "TextColor3", "Text")
		local btn = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(60, 20),
			Text = "OFF", Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0,
			ZIndex = 11, Parent = row,
		}, { stroke("StrokeOn") })
		btn.Activated:Connect(function()
			h[3](not h[2]())
		end)
		hackBtns[i] = { btn = btn, get = h[2] }
	end
	local function refreshHacks()
		for _, hb in ipairs(hackBtns) do
			local on = hb.get() and true or false
			hb.btn.Text = on and "ON" or "OFF"
			hb.btn.BackgroundColor3 = on and Theme.Accent or Theme.Off
			hb.btn.TextColor3 = on and Theme.AccentText or Theme.Sub
		end
	end

	-- teleport list ----------------------------------------------------
	sectionLabel("TELEPORT  (type a name, press ENTER)", 226)
	local tpBox = new("TextBox", {
		Position = UDim2.fromOffset(10, 246), Size = UDim2.new(1, -66, 0, 24), Text = "",
		PlaceholderText = "player name, ENTER to teleport", ClearTextOnFocus = false, Font = Enum.Font.Code,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, ZIndex = 11, Parent = Frame,
	}, { stroke("StrokeOn"), new("UIPadding", { PaddingLeft = UDim.new(0, 6) }) })
	bind(tpBox, "BackgroundColor3", "Elem")
	bind(tpBox, "TextColor3", "Text")
	bind(tpBox, "PlaceholderColor3", "Sub")
	local goBtn = new("TextButton", {
		Position = UDim2.new(1, -52, 0, 246), Size = UDim2.fromOffset(42, 24), Text = "GO", Font = Enum.Font.Code,
		TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 11, Parent = Frame,
	}, { stroke("StrokeOn") })
	bind(goBtn, "BackgroundColor3", "Accent")
	bind(goBtn, "TextColor3", "AccentText")
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 278), Size = UDim2.new(1, -20, 1, -288), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 10, Parent = Frame,
	}, { new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	bind(list, "ScrollBarImageColor3", "Accent")

	local function teleportTo(plr)
		local mine = LocalPlayer.Character
		local hrp = mine and mine:FindFirstChild("HumanoidRootPart")
		local theirs = plr.Character
		local thrp = theirs and theirs:FindFirstChild("HumanoidRootPart")
		if hrp and thrp then
			hrp.CFrame = thrp.CFrame * CFrame.new(0, 0, 3)
			addLine("{A}[ OK ]{/} teleport: " .. esc(plr.Name))
			Notify("Teleport", plr.Name, 2)
		else
			Notify("Teleport", plr.Name .. " has no character right now", 2)
		end
	end

	-- names: partial / display names work, several can be separated with commas (the first one found is used)
	local function tokens(text)
		local out = {}
		for tok in text:gmatch("[^,]+") do
			tok = trim(tok):lower()
			if tok ~= "" then
				table.insert(out, tok)
			end
		end
		return out
	end
	local function nameMatch(plr, tok, mode)
		local n, d = plr.Name:lower(), plr.DisplayName:lower()
		if mode == 1 then
			return n == tok or d == tok
		elseif mode == 2 then
			return n:sub(1, #tok) == tok or d:sub(1, #tok) == tok
		end
		return n:find(tok, 1, true) ~= nil or d:find(tok, 1, true) ~= nil
	end
	local function passesFilter(plr)
		local toks = tokens(tpBox.Text)
		if #toks == 0 then
			return true
		end
		for _, tok in ipairs(toks) do
			if nameMatch(plr, tok, 3) then
				return true
			end
		end
		return false
	end
	local function findTarget(text)
		for _, tok in ipairs(tokens(text)) do
			for mode = 1, 3 do -- exact, then starts-with, then contains
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= LocalPlayer and nameMatch(plr, tok, mode) then
						return plr
					end
				end
			end
		end
	end
	local function goTP()
		local text = tpBox.Text
		if trim(text) == "" then
			return Notify("Teleport", "type a player name first", 2)
		end
		local plr = findTarget(text)
		if plr then
			teleportTo(plr)
		else
			addLine("{S}[ XX ] teleport: no player matching '" .. esc(trim(text)) .. "'{/}")
			Notify("Teleport", "no player matching '" .. trim(text) .. "'", 2)
		end
	end

	local function refreshPlayers()
		for _, c in ipairs(list:GetChildren()) do
			if not c:IsA("UIListLayout") then
				c:Destroy()
			end
		end
		local n = 0
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer and passesFilter(plr) then
				n += 1
				local row = new("Frame", {
					Size = UDim2.new(1, -8, 0, 26), BorderSizePixel = 0, LayoutOrder = n, ZIndex = 10, Parent = list,
				}, { stroke("Stroke") })
				bind(row, "BackgroundColor3", "Elem")
				local nm = new("TextLabel", {
					Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -62, 1, 0), BackgroundTransparency = 1,
					Text = plr.Name, Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 11, Parent = row,
				})
				bind(nm, "TextColor3", "Text")
				local tp = new("TextButton", {
					AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(44, 18),
					Text = "TP", Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0,
					ZIndex = 11, Parent = row,
				}, { stroke("StrokeOn") })
				bind(tp, "BackgroundColor3", "Accent")
				bind(tp, "TextColor3", "AccentText")
				tp.Activated:Connect(function()
					teleportTo(plr)
				end)
			end
		end
		if n == 0 then
			local e = new("TextLabel", {
				Size = UDim2.new(1, -8, 0, 20), BackgroundTransparency = 1, Text = (tpBox.Text ~= "") and "no player matches" or "no other players", Font = Enum.Font.Code,
				TextSize = 12, ZIndex = 10, Parent = list,
			})
			bind(e, "TextColor3", "Sub")
		end
	end
	tpBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			goTP()
		end
	end)
	goBtn.Activated:Connect(goTP)
	tpBox:GetPropertyChangedSignal("Text"):Connect(function()
		if Frame.Visible then
			refreshPlayers()
		end
	end)
	Players.PlayerAdded:Connect(function()
		if Frame.Visible then
			refreshPlayers()
		end
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if Frame.Visible then
				refreshPlayers()
			end
		end)
	end)

	-- keep the ON / OFF buttons in sync with commands and keybinds
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not Frame.Visible then
			return
		end
		acc += dt
		if acc > 0.15 then
			acc = 0
			refreshHacks()
		end
	end)

	function CombatUI(v)
		if v == nil then
			v = not Frame.Visible
		end
		if v then
			if not borders then
				buildBorders()
			end
			CombatBorderHook(CurrentThemeName)
			refreshHacks()
			refreshPlayers()
			if not Frame.Visible then
				Frame.Visible = true
				sc.Scale = baseScale * 0.92
				tween(sc, { Scale = baseScale }, 0.18)
			end
		else
			Frame.Visible = false
		end
	end
	function CombatUIOpen()
		return Frame.Visible
	end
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
	elseif name == "combatpanel" or name == "combat" then
		if parseBool(arg) == false then
			addLine("{S}the combat panel only closes with its X button.{/}")
		else
			CombatUI(true)
			addLine("{A}[ OK ]{/} combat panel: open  {S}(close it with the X){/}")
		end
	elseif name == "freecam" then
		setFreecam(parseBool(arg))
	elseif name == "weaponhijack" then
		if arg:lower() == "scan" then
			Hijack.scan()
		else
			setHijack(parseBool(arg))
		end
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
		-- the same button also runs  >_root@owner:~$ consoletheme
		addLine("{A}user@terminal:~${/} " .. esc(REVEAL_CODE:sub(#PREFIX + 1)))
		unlockSecret()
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
	elseif input.KeyCode == HIJACK_KEY then
		setHijack()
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
	add("{A}[ OK ]{/} keybinds: E = aimbot, H = esp, M = freecam, N = noclip, J = weapon hijack")
	add("{A}[ OK ]{/} secret themes: locked")
	add("")
	add("send {A}>_TerminalCommand=True{/} in chat for the full command list, {A}>_TerminalSettings=True{/} for the settings tab.", 0.1)
end)
