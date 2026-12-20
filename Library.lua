if not game or not game.GetService or not game:GetService("RunService") then
	return
end

local Library, UISettings, Modules = {}, {}, {}
Library.Notification = {}
Modules.Notify = Library.Notification

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	pcall(function()
		LocalPlayer = Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	end)
	LocalPlayer = LocalPlayer or Players.LocalPlayer
end

local Mouse = (LocalPlayer and LocalPlayer:GetMouse()) or { X = 0, Y = 0 }
local CoreGui = (gethui and gethui()) or game:GetService("CoreGui")

Modules.Services = {
	Players = Players,
	UIS = UIS,
	Tween = TweenService,
	Text = TextService,
	Http = HttpService,
	Run = RunService,
	LocalPlayer = LocalPlayer,
	Mouse = Mouse,
}
Modules.ENV = (getgenv and getgenv()) or _G
Modules.CoreGui = CoreGui

local Notification = Modules.Notify
local _TweenInfo, _ENV = TweenInfo.new, Modules.ENV
Library._CurrentGui = nil

-- ============================================================================
-- SAVE SYSTEM (100% compatible with existing scripts & profiles)
-- ============================================================================
Modules.Save = {
	FolderName = "FluentHubConfig",
	Settings = {},
	_Keys = {},
	RegisteredControls = {},
	ActiveProfile = "[Auto]",
}
local SaveSystem = Modules.Save

local function JsonEncode(t)
	return HttpService:JSONEncode(t)
end

local function JsonDecode(s)
	return HttpService:JSONDecode(s)
end

local _fileName = nil

function SaveSystem:RegisterKey(key)
	if key then
		self._Keys[key] = true
	end
end

function SaveSystem:RegisterControl(key, controlData)
	if not key then
		return
	end
	self._Keys[key] = true
	self.RegisteredControls[key] = controlData
end

function SaveSystem:PruneStaleKeys()
	if not next(self._Keys) then
		return
	end
	local changed = false
	for k in pairs(self.Settings) do
		if tostring(k):sub(1, 1) ~= "_" and not self._Keys[k] then
			self.Settings[k] = nil
			changed = true
		end
	end
	local slots = self:Get("_saveSlots", {})
	local slotChanged = false
	for _, v in ipairs(slots) do
		if type(v) == "table" and type(v.data) == "table" then
			for k in pairs(v.data) do
				if not self._Keys[k] then
					v.data[k] = nil
					slotChanged = true
				end
			end
		end
	end
	if changed then
		self:Save()
	end
	if slotChanged then
		self:Save("_saveSlots", slots)
	end
end

function SaveSystem:GetPlayerName()
	local lp = LocalPlayer or (Players and Players.LocalPlayer)
	if not lp then
		pcall(function()
			lp = game:GetService("Players").LocalPlayer
		end)
	end
	local name = lp and lp.Name
	if not name or name == "" then
		name = "User_" .. tostring(lp and lp.UserId or "0")
	end
	return name:gsub("[^%w]", "")
end

function SaveSystem:GetGameId()
	local gid = 0
	pcall(function()
		gid = game.GameId
	end)
	if not gid or gid == 0 then
		pcall(function()
			gid = game.PlaceId
		end)
	end
	return tostring(gid or 0)
end

function SaveSystem:GetFileName(customName)
	local playerName = self:GetPlayerName()
	local gameId = self:GetGameId()
	if customName and type(customName) == "string" and customName ~= "" then
		local baseClean = customName:gsub("[^%w%s]", ""):gsub("%s+", "_")
		return playerName .. "-" .. baseClean .. "-" .. gameId .. ".json"
	end
	if not _fileName then
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(game.PlaceId)
		end)
		local rawName = (ok and type(info) == "table" and info.Name) or nil
		local gameName = rawName and rawName:gsub("[^%w%s]", ""):gsub("%s+", "_") or gameId
		_fileName = playerName .. "-" .. gameName .. "-" .. gameId .. ".json"
	end
	return _fileName
end

function SaveSystem:Save(key, value)
	if key ~= nil then
		self.Settings[key] = value
	end
	if isfolder and makefolder and writefile then
		if not isfolder(self.FolderName) then
			pcall(makefolder, self.FolderName)
		end
		pcall(writefile, self.FolderName .. "/" .. self:GetFileName(), JsonEncode(self.Settings))
	end
end

function SaveSystem:Load()
	if not (isfolder and readfile) then
		return {}
	end
	if not isfolder(self.FolderName) then
		if makefolder then
			pcall(makefolder, self.FolderName)
		end
	end
	local primaryPath = self.FolderName .. "/" .. self:GetFileName()
	local ok, content = pcall(readfile, primaryPath)
	if not ok or not content then
		local pName = self:GetPlayerName()
		local gId = self:GetGameId()
		local legacyPaths = {
			self.FolderName .. "/" .. pName .. "-" .. gId .. ".json",
			self.FolderName .. "/" .. pName .. ".json",
		}
		for _, leg in ipairs(legacyPaths) do
			local legOk, legContent = pcall(readfile, leg)
			if legOk and legContent then
				content = legContent
				ok = true
				break
			end
		end
	end
	if ok and content then
		local decoded = nil
		pcall(function()
			decoded = JsonDecode(content)
		end)
		if type(decoded) == "table" then
			self.Settings = decoded
			return decoded
		end
	end
	self:Save()
	return {}
end

function SaveSystem:Get(key, default)
	local val = self.Settings[key]
	if val ~= nil then
		return val
	end
	return default
end

function SaveSystem:GetSnapshot()
	local snapshot = {}
	for k, v in pairs(self.Settings) do
		if tostring(k):sub(1, 1) ~= "_" and self._Keys[k] then
			snapshot[k] = v
		end
	end
	for k, control in pairs(self.RegisteredControls) do
		if snapshot[k] == nil then
			if control.Get then
				local ok, val = pcall(control.Get)
				if ok and val ~= nil then
					snapshot[k] = val
				end
			elseif control.Save then
				local ok, val = pcall(control.Save)
				if ok and val ~= nil then
					snapshot[k] = val
				end
			end
		end
	end
	return snapshot
end

function SaveSystem:ApplySnapshot(data, fireCallbacks)
	if type(data) ~= "table" then
		return false
	end
	fireCallbacks = fireCallbacks ~= false
	for k, v in pairs(data) do
		if tostring(k):sub(1, 1) ~= "_" then
			self.Settings[k] = v
			local control = self.RegisteredControls[k]
			if control then
				if control.Set then
					pcall(control.Set, v, fireCallbacks)
				elseif control.Load then
					pcall(control.Load, v)
				end
			end
		end
	end
	self:Save()
	return true
end

function SaveSystem:ResetToDefaults(fireCallbacks)
	fireCallbacks = fireCallbacks ~= false
	for k, control in pairs(self.RegisteredControls) do
		if control then
			if control.Default ~= nil and control.Set then
				self.Settings[k] = control.Default
				pcall(control.Set, control.Default, fireCallbacks)
			elseif control.Reset then
				pcall(control.Reset)
			end
		end
	end
	self:Save()
end

function SaveSystem:ElementSave(key, value)
	local auto = true
	if self.IsAutoSave then
		auto = self:IsAutoSave()
	else
		auto = self:Get("_opt_AutoSave", true)
	end
	if not auto then
		return
	end
	self:Save(key, value)
end

function SaveSystem:ClearAll()
	self.Settings = {}
	if isfolder and writefile and isfolder(self.FolderName) then
		pcall(writefile, self.FolderName .. "/" .. self:GetFileName(), "{}")
	end
end

SaveSystem.Set = SaveSystem.ElementSave
SaveSystem.set = SaveSystem.ElementSave
Library.SaveSystem = SaveSystem
Library.Modules = Modules

-- ============================================================================
-- UTILITIES, TWEEN & MEDIA
-- ============================================================================
Modules.Util, Modules.Tween, Modules.Media, Modules.Theme, Modules.UI = {}, {}, {}, {}, {}
local Util, Tw, Media, ThemeMod = Modules.Util, Modules.Tween, Modules.Media, Modules.Theme

function Util.Set(inst, k, v)
	inst[k] = v
end

function Util.Protect(GUI)
	if _ENV.HIDEUI then
		GUI.Parent = _ENV.HIDEUI
	elseif gethui then
		GUI.Parent = gethui()
	elseif syn and syn.protect_gui then
		pcall(syn.protect_gui, GUI)
		GUI.Parent = CoreGui
	else
		GUI.Parent = CoreGui
	end
end

local _charAlphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
function Util.RandomName()
	local output = {}
	for i = 1, 16 do
		local r = math.random(1, #_charAlphabet)
		output[i] = _charAlphabet:sub(r, r)
	end
	return table.concat(output)
end

function Util.Create(class, properties, parent)
	local instance = Instance.new(class)
	if properties then
		for key, value in pairs(properties) do
			if key ~= "Children" and key ~= "Parent" then
				pcall(Util.Set, instance, key, value)
			end
		end
		local children = properties["Children"]
		if children then
			for i = 1, #children do
				local child = children[i]
				if child then
					child.Parent = instance
				end
			end
		end
		if properties.Parent then
			instance.Parent = properties.Parent
		elseif parent then
			instance.Parent = parent
		end
	elseif parent then
		instance.Parent = parent
	end
	return instance
end

function Util.MakeDraggable(topBar, body)
	local isDragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil
	local moved = false
	local changedConn = nil
	local isMobile = (UIS.TouchEnabled and not UIS.KeyboardEnabled)
	local dragThreshold = isMobile and 8 or 4

	local function StopDrag()
		isDragging = false
		dragInput = nil
		dragStart = nil
		startPos = nil
		moved = false
		if changedConn then
			changedConn:Disconnect()
			changedConn = nil
		end
	end

	local function StartDrag(input)
		if isDragging then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if not body or not body.Parent then
			return
		end
		isDragging = true
		dragInput = input
		dragStart = Vector2.new(input.Position.X, input.Position.Y)
		startPos = body.Position
		moved = false

		if changedConn then
			changedConn:Disconnect()
			changedConn = nil
		end
		changedConn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				StopDrag()
			end
		end)
	end

	local function BindElement(elem)
		if not elem or not elem:IsA("GuiObject") then
			return
		end
		if elem:IsA("TextButton") or elem:IsA("ImageButton") or elem:IsA("TextBox") then
			return
		end
		elem.InputBegan:Connect(StartDrag)
	end

	if topBar then
		BindElement(topBar)
		for _, child in ipairs(topBar:GetChildren()) do
			BindElement(child)
		end
		topBar.ChildAdded:Connect(BindElement)
	end

	UIS.InputChanged:Connect(function(input)
		if not isDragging or not body or not body.Parent or not dragStart or not startPos then
			return
		end
		if dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1 then
			local ok, isPressed = pcall(function()
				return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			end)
			if ok and isPressed == false then
				StopDrag()
				return
			end
		end
		if input == dragInput
			or (dragInput and dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
			or input.UserInputType == Enum.UserInputType.Touch then
			local curPos = Vector2.new(input.Position.X, input.Position.Y)
			local delta = curPos - dragStart
			if not moved and delta.Magnitude >= dragThreshold then
				moved = true
			end
			if moved then
				body.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end)

	UIS.InputEnded:Connect(function(input)
		if not isDragging then
			return
		end
		if input == dragInput
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			StopDrag()
		end
	end)
end

function Util.Trim(text)
	if type(text) ~= "string" then
		return ""
	end
	return text:gsub("^%s+", ""):gsub("%s+$", "")
end

local _TextSizeCache = {}
function Util.TextHeight(text, font, size, width)
	if not text or text == "" then
		return 0
	end
	font = font or Enum.Font.Gotham
	size = size or 11
	width = width or 250
	local fontName = (typeof(font) == "EnumItem" and font.Name) or tostring(font)
	local cacheKey = tostring(text) .. "\0" .. fontName .. "\0" .. tostring(size) .. "\0" .. tostring(width)
	local cached = _TextSizeCache[cacheKey]
	if cached then
		return cached
	end
	local clean = tostring(text):gsub("<[^>]->", "")
	local count = 0
	for _ in clean:gmatch("\n") do
		count = count + 1
	end
	local h = TextService:GetTextSize(clean, size, font, Vector2.new(width, 1e4)).Y
	local result = h + (count * 3) + 2
	_TextSizeCache[cacheKey] = result
	return result
end

function Util.DescMetrics(description, font, size, width)
	if typeof(description) ~= "string" or description == "" then
		return "", 0
	end
	local h = Util.TextHeight(description, font or Enum.Font.Gotham, size or 11, width or 260)
	return description, math.max(h, 14)
end

local ActiveTweens = setmetatable({}, { __mode = "k" })

function Tw.Info(duration, style, direction, repeatCount, reverses, delayTime)
	return _TweenInfo(
		duration or 0.2,
		style or Enum.EasingStyle.Quart,
		direction or Enum.EasingDirection.Out,
		repeatCount or 0,
		reverses or false,
		delayTime or 0
	)
end

function Tw.Play(target, properties, durationOrInfo, style, direction, complete)
	if not target then
		return nil
	end
	local targetMap = ActiveTweens[target]
	if not targetMap then
		targetMap = {}
		ActiveTweens[target] = targetMap
	end
	for propName in pairs(properties) do
		local running = targetMap[propName]
		if running then
			pcall(function()
				running:Cancel()
			end)
			targetMap[propName] = nil
		end
	end
	if typeof(durationOrInfo) == "number" and durationOrInfo == 0 then
		for k, v in pairs(properties) do
			pcall(Util.Set, target, k, v)
		end
		if typeof(complete) == "function" then
			complete()
		end
		return nil
	end
	local info = typeof(durationOrInfo) == "TweenInfo" and durationOrInfo or Tw.Info(durationOrInfo or 0.2, style, direction)
	local tween = TweenService:Create(target, info, properties)
	for propName in pairs(properties) do
		targetMap[propName] = tween
	end
	local conn
	conn = tween.Completed:Connect(function(state)
		if conn then
			conn:Disconnect()
			conn = nil
		end
		if targetMap then
			for propName, activeTw in pairs(targetMap) do
				if activeTw == tween then
					targetMap[propName] = nil
				end
			end
		end
		if state == Enum.PlaybackState.Completed and typeof(complete) == "function" then
			complete()
		end
	end)
	tween:Play()
	return tween
end

function Media.PathToAsset(path)
	if type(path) ~= "string" or path == "" then
		return nil
	end
	local trimmed = Util.Trim(path)
	if trimmed == "" then
		return nil
	end
	if trimmed:match("^%d+$") then
		return "rbxassetid://" .. trimmed
	end
	if trimmed:find("^rbxassetid://") or trimmed:find("^rbxasset://") or trimmed:find("^http://") or trimmed:find("^https://") then
		return trimmed
	end
	local customAssetFn = getcustomasset or (getgenv and getgenv().getcustomasset) or getsynasset
	if customAssetFn then
		local ok, asset = pcall(customAssetFn, trimmed)
		if ok and type(asset) == "string" and asset ~= "" then
			return asset
		end
	end
	return trimmed
end

local Creator = Util.Create
local Protect_UI, GetRandomString = Util.Protect, Util.RandomName

function UISettings:Tween(target, properties, duration, style, direction, complete)
	return Tw.Play(target, properties, duration, style, direction, complete)
end

function Library:DestroyGui()
	if self._CurrentGui and self._CurrentGui.Parent then
		self._CurrentGui:Destroy()
		self._CurrentGui = nil
	end
end

local function CircleClick(Button, X, Y)
	if not Button or not Button.Parent then
		return
	end
	task.spawn(function()
		pcall(function()
			local absPos = Button.AbsolutePosition
			local absSize = Button.AbsoluteSize
			if absSize.X <= 0 or absSize.Y <= 0 then
				return
			end
			local effScale = 1
			local cur = Button
			while cur and cur ~= workspace do
				local s = cur:FindFirstChildOfClass("UIScale")
				if s and s.Scale > 0 then
					effScale = effScale * s.Scale
				end
				cur = cur.Parent
			end
			local clickX, clickY = tonumber(X) or 0, tonumber(Y) or 0
			local isInside = (clickX >= absPos.X and clickX <= absPos.X + absSize.X)
				and (clickY >= absPos.Y and clickY <= absPos.Y + absSize.Y)
			local localX = isInside and ((clickX - absPos.X) / effScale) or ((absSize.X * 0.5) / effScale)
			local localY = isInside and ((clickY - absPos.Y) / effScale) or ((absSize.Y * 0.5) / effScale)

			local prevClips = Button.ClipsDescendants
			Button.ClipsDescendants = true
			local MaxRadius = (math.max(absSize.X, absSize.Y) / effScale) * 2.1

			local Circle = Creator("ImageLabel", {
				Name = "Circle",
				Image = "rbxassetid://266543268",
				ImageColor3 = Color3.fromRGB(255, 255, 255),
				ImageTransparency = 0.86,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = (Button.ZIndex or 1) + 4,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.new(0, 4, 0, 4),
				Position = UDim2.new(0, localX, 0, localY),
			}, Button)

			Tw.Play(Circle, {
				Size = UDim2.new(0, MaxRadius, 0, MaxRadius),
				ImageTransparency = 1,
			}, 0.34, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, function()
				pcall(function()
					Circle:Destroy()
					if not prevClips and not Button:FindFirstChild("Circle") then
						Button.ClipsDescendants = false
					end
				end)
			end)
		end)
	end)
end

-- ============================================================================
-- FLUENT WINUI 3 THEMES
-- ============================================================================
local function MakeFluentTheme(displayName, accent, accentLight, accentDark)
	return {
		DisplayName = displayName,
		Body = Color3.fromRGB(24, 24, 26),
		Primary = Color3.fromRGB(45, 45, 50),
		Secondary = Color3.fromRGB(58, 58, 65),
		Stroke = Color3.fromRGB(86, 86, 94),
		Accent = accent,
		AccentLight = accentLight,
		AccentDark = accentDark,
		Lit = ColorSequence.new({
			ColorSequenceKeypoint.new(0, accentLight),
			ColorSequenceKeypoint.new(1, accentDark),
		}),
		Text = Color3.fromRGB(242, 242, 246),
		SubText = Color3.fromRGB(158, 158, 168),
		PreviewColors = { Color3.fromRGB(24, 24, 26), Color3.fromRGB(45, 45, 50), accent },
	}
end

local BuiltInThemes = {
	Fluent = MakeFluentTheme("Fluent Cyan", Color3.fromRGB(96, 205, 255), Color3.fromRGB(135, 220, 255), Color3.fromRGB(0, 155, 225)),
	Dark = MakeFluentTheme("Fluent Cyan", Color3.fromRGB(96, 205, 255), Color3.fromRGB(135, 220, 255), Color3.fromRGB(0, 155, 225)),
	Ocean = MakeFluentTheme("Aqua Blue", Color3.fromRGB(56, 189, 248), Color3.fromRGB(125, 211, 252), Color3.fromRGB(2, 132, 199)),
	Purple = MakeFluentTheme("Amethyst", Color3.fromRGB(168, 130, 255), Color3.fromRGB(196, 168, 255), Color3.fromRGB(124, 82, 230)),
	Emerald = MakeFluentTheme("Emerald", Color3.fromRGB(52, 211, 153), Color3.fromRGB(110, 231, 183), Color3.fromRGB(16, 163, 115)),
	Crimson = MakeFluentTheme("Rose Red", Color3.fromRGB(248, 113, 113), Color3.fromRGB(252, 165, 165), Color3.fromRGB(220, 58, 58)),
	Sunset = MakeFluentTheme("Amber", Color3.fromRGB(251, 191, 36), Color3.fromRGB(253, 215, 105), Color3.fromRGB(217, 135, 12)),
}

local ThemeManager = {
	Current = BuiltInThemes.Fluent,
	Themes = BuiltInThemes,
}
ThemeMod.Manager = ThemeManager

function ThemeMod.Color(name)
	if ThemeManager.Current and ThemeManager.Current[name] then
		return ThemeManager.Current[name]
	end
	return Color3.fromRGB(96, 205, 255)
end

local function ThemeColor(name)
	return ThemeMod.Color(name)
end

-- ============================================================================
-- FLUENT NOTIFICATIONS (WinUI 3 Toast Style)
-- ============================================================================
function Notification:Init()
	if not self.GUI or not self.GUI.Parent then
		local screenGui = Instance.new("ScreenGui")
		screenGui.Name = GetRandomString()
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
		screenGui.ResetOnSpawn = false
		screenGui.IgnoreGuiInset = true
		Protect_UI(screenGui)
		self.GUI = Creator("Frame", {
			Name = "Fluent_NotificationHost",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 290, 1, -32),
			Position = UDim2.new(1, -16, 1, -16),
			AnchorPoint = Vector2.new(1, 1),
			ZIndex = 999,
			Parent = screenGui,
			["Children"] = {
				Creator("UIListLayout", {
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Bottom,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 8),
				}),
			},
		})
	end
end

Notification.ActiveMessages = Notification.ActiveMessages or {}
Notification.ActiveById = Notification.ActiveById or {}

function Notification:Notify(NofDebug, MiddleDebug)
	if not self.GUI or not self.GUI.Parent then
		self:Init()
	end
	NofDebug = NofDebug or {}
	MiddleDebug = MiddleDebug or {}
	local Title = tostring(NofDebug.Title or "Notification")
	local SubContent = tostring(NofDebug.SubContent or "")
	local Description = tostring(NofDebug.Description or NofDebug.Content or "")
	if SubContent ~= "" and Description ~= "" then
		Description = SubContent .. "\n" .. Description
	elseif SubContent ~= "" then
		Description = SubContent
	end
	local DisplayTime = tonumber(MiddleDebug.Time or NofDebug.Duration) or 3.5
	local MaxWidth = 242

	if NofDebug.Id then
		local existing = Notification.ActiveById[NofDebug.Id]
		if existing and existing.Host and existing.Host.Parent and not existing.isDismissed then
			if existing.TitleLabel then
				existing.TitleLabel.Text = Title
			end
			if existing.DescLabel then
				existing.DescLabel.Text = Description
			end
			if existing.ResetTimer then
				existing.ResetTimer(DisplayTime)
			end
			return existing
		end
	end

	local MessageKey = Title .. "||" .. Description
	if Notification.ActiveMessages[MessageKey] then
		return
	end
	Notification.ActiveMessages[MessageKey] = true

	local RawButtons = NofDebug.Buttons or NofDebug.Button or NofDebug.Actions or (MiddleDebug and MiddleDebug.Buttons)
	local ButtonsList = {}
	if type(RawButtons) == "string" then
		table.insert(ButtonsList, { Text = RawButtons, Callback = NofDebug.Callback })
	elseif type(RawButtons) == "table" then
		if RawButtons.Text or RawButtons.Name or RawButtons.Title then
			table.insert(ButtonsList, {
				Text = RawButtons.Text or RawButtons.Name or RawButtons.Title or "OK",
				Callback = RawButtons.Callback or RawButtons.OnClick or RawButtons.Function,
			})
		elseif #RawButtons > 0 then
			for _, btn in ipairs(RawButtons) do
				if type(btn) == "string" then
					table.insert(ButtonsList, { Text = btn })
				elseif type(btn) == "table" then
					table.insert(ButtonsList, {
						Text = btn.Text or btn.Name or btn.Title or "OK",
						Callback = btn.Callback or btn.OnClick or btn.Function,
					})
				end
			end
		else
			for name, cb in pairs(RawButtons) do
				table.insert(ButtonsList, {
					Text = tostring(name),
					Callback = type(cb) == "function" and cb or (type(cb) == "table" and cb.Callback),
				})
			end
		end
	end

	local HasButtons = #ButtonsList > 0
	local descH = Description ~= "" and Util.TextHeight(Description, Enum.Font.Gotham, 12, MaxWidth) or 0
	local btnAreaH = HasButtons and 32 or 0
	local totalH = 38 + (descH > 0 and (descH + 6) or 0) + btnAreaH

	local Host = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 276, 0, totalH),
		ZIndex = 1000,
	}, self.GUI)

	local Card = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(32, 32, 36),
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Position = UDim2.new(1, 36, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		ClipsDescendants = true,
		ZIndex = 1001,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(84, 84, 92),
				Transparency = 0.42,
				Thickness = 1,
			}),
		},
	}, Host)

	local TitleLabel = Creator("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 14, 0, 9),
		Size = UDim2.new(1, -44, 0, 16),
		Font = Enum.Font.GothamSemibold,
		Text = Title,
		TextColor3 = Color3.fromRGB(244, 244, 248),
		TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 1002,
	}, Card)

	local CloseNotif = Creator("TextButton", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 7),
		Size = UDim2.new(0, 22, 0, 22),
		Font = Enum.Font.Gotham,
		Text = "×",
		TextColor3 = Color3.fromRGB(165, 165, 175),
		TextSize = 16,
		ZIndex = 1003,
	}, Card)

	local DescLabel = Creator("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 14, 0, 28),
		Size = UDim2.new(0, MaxWidth, 0, descH),
		Font = Enum.Font.Gotham,
		Text = Description,
		TextColor3 = Color3.fromRGB(172, 172, 182),
		TextSize = 12,
		TextWrapped = true,
		Visible = descH > 0,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 1002,
	}, Card)

	local BarFill = Creator("Frame", {
		BackgroundColor3 = ThemeColor("Accent"),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 2),
		ZIndex = 1003,
	}, Card)

	local isDismissed = false
	local function Dismiss()
		if isDismissed then
			return
		end
		isDismissed = true
		Notification.ActiveMessages[MessageKey] = nil
		if NofDebug.Id then
			Notification.ActiveById[NofDebug.Id] = nil
		end
		Tw.Play(Card, { Position = UDim2.new(1, 42, 0, 0), BackgroundTransparency = 1 }, 0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.In, function()
			if Host and Host.Parent then
				Host:Destroy()
			end
		end)
	end

	if HasButtons then
		local BtnRow = Creator("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 1, -32),
			Size = UDim2.new(1, -28, 0, 24),
			ZIndex = 1002,
			["Children"] = {
				Creator("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
			},
		}, Card)

		local count = #ButtonsList
		for idx, bData in ipairs(ButtonsList) do
			local b = Creator("TextButton", {
				BackgroundColor3 = idx == 1 and ThemeColor("Accent") or Color3.fromRGB(54, 54, 62),
				LayoutOrder = idx,
				Size = UDim2.new(1 / count, -math.floor(((count - 1) * 6) / count), 1, 0),
				Font = Enum.Font.GothamMedium,
				Text = tostring(bData.Text or "OK"),
				TextColor3 = idx == 1 and Color3.fromRGB(18, 20, 24) or Color3.fromRGB(232, 232, 238),
				TextSize = 11,
				AutoButtonColor = false,
				ZIndex = 1003,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
				},
			}, BtnRow)
			b.MouseButton1Click:Connect(function()
				if type(bData.Callback) == "function" then
					task.spawn(pcall, bData.Callback)
				end
				Dismiss()
			end)
		end
	end

	CloseNotif.MouseButton1Click:Connect(Dismiss)

	Tw.Play(Card, { Position = UDim2.new(0, 0, 0, 0) }, 0.24, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	Tw.Play(BarFill, { Size = UDim2.new(0, 0, 0, 2) }, DisplayTime, Enum.EasingStyle.Linear)

	local remaining = DisplayTime
	task.spawn(function()
		while remaining > 0 and not isDismissed do
			task.wait(0.25)
			remaining = remaining - 0.25
		end
		Dismiss()
	end)

	local handle = {
		Host = Host,
		TitleLabel = TitleLabel,
		DescLabel = DescLabel,
		ResetTimer = function(newTime)
			remaining = tonumber(newTime) or DisplayTime
			BarFill.Size = UDim2.new(1, 0, 0, 2)
			Tw.Play(BarFill, { Size = UDim2.new(0, 0, 0, 2) }, remaining, Enum.EasingStyle.Linear)
		end,
		Dismiss = Dismiss,
		isDismissed = false,
	}
	if NofDebug.Id then
		Notification.ActiveById[NofDebug.Id] = handle
	end
	return handle
end

-- ============================================================================
-- FLUENT WINDOW BUILDER (W-azure / WinUI 3 Style)
-- ============================================================================
function Library:CreateWindow(config)
	config = type(config) == "table" and config or {}
	if config.FolderName and type(config.FolderName) == "string" and config.FolderName ~= "" then
		SaveSystem.FolderName = config.FolderName
	end
	if config.SaveFile and type(config.SaveFile) == "string" and config.SaveFile ~= "" then
		_fileName = SaveSystem:GetFileName(config.SaveFile)
		SaveSystem.Settings = {}
		SaveSystem:Load()
	else
		if not _fileName then
			_fileName = SaveSystem:GetFileName()
			SaveSystem:Load()
		end
	end

	local WindowTitle = tostring(config.Title or config.Name or "Fluent UI")
	local Subtitle = tostring(config.Subtitle or config.SubTitle or "")
	local Version = tostring(config.Version or "")
	local TabWidth = tonumber(config.TabWidth) or 150
	local BaseSize = (typeof(config.Size) == "UDim2" and config.Size) or UDim2.fromOffset(560, 365)
	local MaxSize = UDim2.fromOffset(math.max(BaseSize.X.Offset + 115, 675), math.max(BaseSize.Y.Offset + 75, 440))

	local savedTheme = SaveSystem:Get("_activeTheme", nil)
	local initTheme = savedTheme or config.Theme or "Fluent"
	-- Default old "Purple" configs to authentic Fluent Cyan unless user explicitly picked Purple in Settings
	if savedTheme == nil and config.Theme == "Purple" then
		initTheme = "Fluent"
	end
	if not ThemeManager.Themes[initTheme] then
		initTheme = "Fluent"
	end
	ThemeManager.Current = ThemeManager.Themes[initTheme]

	local F = {}

	function F.ColorToHex(c)
		local r = math.clamp(math.floor(c.R * 255 + 0.5), 0, 255)
		local g = math.clamp(math.floor(c.G * 255 + 0.5), 0, 255)
		local b = math.clamp(math.floor(c.B * 255 + 0.5), 0, 255)
		return string.format("#%02X%02X%02X", r, g, b)
	end

	function F.HexToColor(hex, fallback)
		fallback = fallback or ThemeColor("Accent")
		if typeof(hex) == "Color3" then
			return hex
		end
		if type(hex) ~= "string" then
			return fallback
		end
		hex = hex:gsub("#", ""):gsub("%s+", "")
		if #hex == 6 then
			local r = tonumber(hex:sub(1, 2), 16)
			local g = tonumber(hex:sub(3, 4), 16)
			local b = tonumber(hex:sub(5, 6), 16)
			if r and g and b then
				return Color3.fromRGB(r, g, b)
			end
		end
		return fallback
	end

	function F.IsDeveloperBuild()
		local v = string.lower(Version)
		return v == "developer" or v == "v.developer" or string.find(v, "developer", 1, true) ~= nil
	end

	local function ParseKeySetting(key)
		if key == true then
			return true, nil
		end
		if type(key) ~= "table" then
			return false, nil
		end
		local enabled, mode = false, nil
		for _, v in ipairs(key) do
			if v == true then
				enabled = true
			elseif type(v) == "string" then
				mode = v
			end
		end
		return enabled, mode
	end

	local KeyConfig, KeyMode = ParseKeySetting(config.Key)
	local FullLock = (KeyMode == "Full")
	local FreemiumAccepted = false
	local KeyLockedElements = {}
	local ToggleRegistry = {}

	local function LoadKeyValid()
		if not (isfolder and isfile and readfile) then
			return false
		end
		local keyPath = SaveSystem.FolderName .. "/Key.json"
		if not isfolder(SaveSystem.FolderName) or not isfile(keyPath) then
			return false
		end
		local ok, v = pcall(function()
			return JsonDecode(readfile(keyPath))
		end)
		if not ok or type(v) ~= "table" then
			return false
		end
		return type(v.key) == "string" and v.key ~= "" and v.verified == true
	end

	local KeyValid = KeyConfig and LoadKeyValid() or false

	function F.HasKeyAccess()
		if not KeyConfig then
			return true
		end
		return KeyValid
	end

	local function IsFullLocked()
		return KeyConfig and FullLock and not KeyValid and not FreemiumAccepted
	end

	local dummyObj
	dummyObj = setmetatable({}, {
		__index = function()
			return function()
				return dummyObj
			end
		end,
	})

	local function checkCondition(cond)
		if cond == nil then
			return true
		end
		if type(cond) == "function" then
			local ok, res = pcall(cond)
			return ok and res
		end
		if type(cond) == "table" and type(cond.fn) == "function" then
			local ok, res = pcall(cond.fn)
			return ok and res
		end
		return not not cond
	end

	local function RegisterKeyLocked(frame, locked)
		if not KeyConfig or not locked or F.HasKeyAccess() then
			return
		end
		frame.BackgroundTransparency = 0.62
		local lockIcon = Creator("ImageLabel", {
			Name = "_LockIcon",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.new(0, 11, 0, 11),
			Image = "rbxassetid://7733992528",
			ImageColor3 = Color3.fromRGB(165, 165, 175),
			ImageTransparency = 0.25,
			ZIndex = 22,
		}, frame)
		local blocker = Creator("TextButton", {
			Name = "_KeyBlocker",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			ZIndex = 23,
			AutoButtonColor = false,
		}, frame)
		blocker.Activated:Connect(function()
			Library.Notification:Notify({
				Title = "Key Required",
				Description = "Verify your key in the Key System panel to unlock this feature.",
			}, { Time = 3 })
		end)
		table.insert(KeyLockedElements, { frame = frame, blocker = blocker, icon = lockIcon })
	end

	local AccentListeners = {}
	local function OnAccentChanged(fn)
		table.insert(AccentListeners, fn)
	end

	local function ApplyTheme(themeName)
		local t = ThemeManager.Themes[themeName]
		if not t then
			return
		end
		ThemeManager.Current = t
		SaveSystem:Save("_activeTheme", themeName)
		for _, fn in ipairs(AccentListeners) do
			pcall(fn, t)
		end
	end

	-- Root ScreenGui
	local ScreenGui = Creator("ScreenGui", {
		Name = GetRandomString(),
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
	})
	Protect_UI(ScreenGui)
	self:DestroyGui()
	self._CurrentGui = ScreenGui
	Library.Notification:Init()

	local IsMobileDevice = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local UIScaleMin = IsMobileDevice and 0.50 or 0.60
	local UIScaleMax = 1.50
	local UIScaleDefault = tonumber(SaveSystem:Get("_opt_UIScale", nil)) or (IsMobileDevice and 0.84 or 1.0)
	UIScaleDefault = math.clamp(UIScaleDefault, UIScaleMin, UIScaleMax)

	local MainUIScale = Creator("UIScale", {
		Name = "FluentUIScale",
		Scale = UIScaleDefault,
	})

	local defaultTransparency = tonumber(SaveSystem:Get("_opt_UITransparency", nil))
	if defaultTransparency == nil then
		defaultTransparency = (config.Acrylic == false) and 0.04 or 0.12
	end

	-- ========================================================================
	-- MAIN FLUENT WINDOW FRAME
	-- ========================================================================
	local Body = Creator("Frame", {
		Name = "FluentWindow",
		BackgroundColor3 = ThemeColor("Body"),
		BackgroundTransparency = defaultTransparency,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = BaseSize,
		Active = true,
		ClipsDescendants = true,
		ZIndex = 10,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(78, 78, 86),
				Transparency = 0.42,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		},
	}, ScreenGui)
	MainUIScale.Parent = Body

	-- Optional Full Key Lock Overlay
	local FullLockOverlay = Creator("Frame", {
		Name = "FullLockOverlay",
		BackgroundColor3 = Color3.fromRGB(18, 18, 20),
		BackgroundTransparency = 0.06,
		Size = UDim2.new(1, 0, 1, -42),
		Position = UDim2.new(0, 0, 0, 42),
		Visible = IsFullLocked(),
		Active = true,
		ZIndex = 190,
		["Children"] = {
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.40, 0),
				Size = UDim2.new(0.8, 0, 0, 24),
				Font = Enum.Font.GothamBold,
				Text = "Premium Access Required",
				TextColor3 = Color3.fromRGB(242, 242, 246),
				TextSize = 16,
				ZIndex = 191,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.52, 0),
				Size = UDim2.new(0.8, 0, 0, 32),
				Font = Enum.Font.Gotham,
				Text = "Verify your key to unlock premium features, or continue in Freemium mode.",
				TextColor3 = Color3.fromRGB(165, 165, 175),
				TextSize = 12,
				TextWrapped = true,
				ZIndex = 191,
			}),
		},
	}, Body)

	local FreemiumBtn = Creator("TextButton", {
		BackgroundColor3 = ThemeColor("Accent"),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.68, 0),
		Size = UDim2.new(0, 165, 0, 30),
		Font = Enum.Font.GothamSemibold,
		Text = "Continue Freemium",
		TextColor3 = Color3.fromRGB(18, 20, 24),
		TextSize = 12,
		AutoButtonColor = false,
		ZIndex = 192,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
		},
	}, FullLockOverlay)
	OnAccentChanged(function(t)
		FreemiumBtn.BackgroundColor3 = t.Accent
	end)
	FreemiumBtn.MouseButton1Click:Connect(function()
		FreemiumAccepted = true
		FullLockOverlay.Visible = false
	end)

	function F.SyncKeyAccess()
		if KeyConfig then
			KeyValid = LoadKeyValid()
		end
		if KeyValid then
			FullLockOverlay.Visible = false
			for _, item in ipairs(KeyLockedElements) do
				if item.blocker and item.blocker.Parent then
					item.blocker:Destroy()
				end
				if item.icon and item.icon.Parent then
					item.icon:Destroy()
				end
				if item.frame and item.frame.Parent then
					item.frame.BackgroundTransparency = 0.30
				end
			end
			for _, v in ipairs(ToggleRegistry) do
				if v.UpdateFn then
					pcall(v.UpdateFn)
				end
			end
		end
	end

	-- ========================================================================
	-- TOP TITLE BAR (Win11 Title + Subtitle + Controls: Search, Settings, —, □, ✕)
	-- ========================================================================
	local TopFrame = Creator("Frame", {
		Name = "TopBar",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 42),
		Active = true,
		ZIndex = 25,
	}, Body)

	Creator("Frame", {
		Name = "TopDivider",
		BackgroundColor3 = Color3.fromRGB(76, 76, 84),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 26,
	}, TopFrame)

	local function EscapeRichText(s)
		return tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	end

	local subDisplay = Subtitle
	if subDisplay == "" and Version ~= "" then
		subDisplay = Version
	elseif subDisplay ~= "" and Version ~= "" and not string.find(subDisplay, Version, 1, true) then
		subDisplay = subDisplay .. " " .. Version
	end

	local TitleLabel = Creator("TextLabel", {
		Name = "WindowTitle",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 16, 0, 0),
		Size = UDim2.new(1, -195, 1, 0),
		Font = Enum.Font.GothamMedium,
		RichText = true,
		Text = subDisplay ~= ""
			and string.format('<font color="#F2F2F7">%s</font>  <font color="#9696A3">%s</font>', EscapeRichText(WindowTitle), EscapeRichText(subDisplay))
			or string.format('<font color="#F2F2F7">%s</font>', EscapeRichText(WindowTitle)),
		TextColor3 = Color3.fromRGB(242, 242, 247),
		TextSize = 12,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 27,
	}, TopFrame)

	Util.MakeDraggable(TopFrame, Body)

	local ControlsHolder = Creator("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.new(0, 174, 0, 28),
		ZIndex = 28,
		["Children"] = {
			Creator("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 2),
			}),
		},
	}, TopFrame)

	local function MakeWinButton(name, order, width, hoverColor, hoverTrans)
		local btn = Creator("TextButton", {
			Name = name,
			BackgroundColor3 = hoverColor or Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = order,
			Size = UDim2.new(0, width or 32, 0, 26),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 29,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
			},
		}, ControlsHolder)
		btn.MouseEnter:Connect(function()
			Tw.Play(btn, { BackgroundTransparency = hoverTrans or 0.90 }, 0.14)
		end)
		btn.MouseLeave:Connect(function()
			Tw.Play(btn, { BackgroundTransparency = 1 }, 0.16)
		end)
		return btn
	end

	local SearchToggleBtn = MakeWinButton("SearchBtn", 1, 28)
	Creator("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 14, 0, 14),
		Image = "rbxassetid://3926305904",
		ImageRectOffset = Vector2.new(964, 324),
		ImageRectSize = Vector2.new(36, 36),
		ImageColor3 = Color3.fromRGB(190, 190, 200),
		ZIndex = 30,
	}, SearchToggleBtn)

	local SettingsBtn = MakeWinButton("SettingsBtn", 2, 28)
	Creator("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 14, 0, 14),
		Image = "rbxassetid://81151604784579",
		ImageColor3 = Color3.fromRGB(190, 190, 200),
		ZIndex = 30,
	}, SettingsBtn)

	-- Minimize (—)
	local MinimizeBtn = MakeWinButton("MinimizeBtn", 3, 34)
	Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(215, 215, 222),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 10, 0, 1),
		ZIndex = 30,
	}, MinimizeBtn)

	-- Maximize / Restore (□)
	local MaximizeBtn = MakeWinButton("MaximizeBtn", 4, 34)
	Creator("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 9, 0, 9),
		ZIndex = 30,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 1) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(215, 215, 222),
				Thickness = 1.2,
			}),
		},
	}, MaximizeBtn)

	-- Close (✕)
	local CloseBtn = MakeWinButton("CloseBtn", 5, 34, Color3.fromRGB(196, 43, 28), 0.12)
	Creator("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Font = Enum.Font.Gotham,
		Text = "✕",
		TextColor3 = Color3.fromRGB(225, 225, 232),
		TextSize = 12,
		ZIndex = 30,
	}, CloseBtn)

	-- ========================================================================
	-- FLOATING OPEN/CLOSE BUTTON (Mobile & PC Quick Toggle)
	-- ========================================================================
	local ToggleClose = Creator("Frame", {
		Name = "FluentToggleFloating",
		BackgroundColor3 = Color3.fromRGB(26, 26, 30),
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Position = UDim2.new(0.016, 0, 0.22, 0),
		Size = UDim2.new(0, 46, 0, 46),
		Active = true,
		ZIndex = 60,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(88, 88, 98),
				Transparency = 0.35,
				Thickness = 1,
			}),
		},
	}, ScreenGui)

	local ToggleUIScale = Creator("UIScale", {
		Scale = UIScaleDefault,
	}, ToggleClose)

	local customLogo = config.Icon or config.Logo
	local resolvedLogo = customLogo and Media.PathToAsset(tostring(customLogo)) or "rbxassetid://10723407389"
	local ToggleLogo = Creator("ImageButton", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = customLogo and UDim2.new(1, -6, 1, -6) or UDim2.new(0, 22, 0, 22),
		Image = resolvedLogo,
		ImageColor3 = customLogo and Color3.fromRGB(255, 255, 255) or ThemeColor("Accent"),
		AutoButtonColor = false,
		ZIndex = 61,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
		},
	}, ToggleClose)

	if not customLogo then
		OnAccentChanged(function(t)
			ToggleLogo.ImageColor3 = t.Accent
		end)
	end

	local uiVisible = true
	local function ToggleUIVisible(forceState)
		local target = forceState
		if target == nil then
			target = not uiVisible
		end
		uiVisible = target
		Body.Visible = uiVisible
	end

	do
		local dragging, moved, dragStart, startOrigin, dragInput
		local threshold = IsMobileDevice and 12 or 6

		local function ClampFloating()
			local cam = workspace.CurrentCamera
			local vp = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
			if vp.X < 50 or vp.Y < 50 then
				return
			end
			local s = ToggleUIScale.Scale > 0 and ToggleUIScale.Scale or 1
			local sz = 46 * s
			local nx = math.clamp(ToggleClose.Position.X.Offset, 4, math.max(4, vp.X - sz - 4))
			local ny = math.clamp(ToggleClose.Position.Y.Offset, 4, math.max(4, vp.Y - sz - 4))
			ToggleClose.Position = UDim2.fromOffset(nx, ny)
		end

		local function OnBegin(inp)
			if dragging then
				return
			end
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				moved = false
				dragInput = inp
				dragStart = Vector2.new(inp.Position.X, inp.Position.Y)
				local abs = ToggleClose.AbsolutePosition
				ToggleClose.Position = UDim2.fromOffset(abs.X, abs.Y)
				startOrigin = ToggleClose.Position
			end
		end

		ToggleClose.InputBegan:Connect(OnBegin)
		ToggleLogo.InputBegan:Connect(OnBegin)

		UIS.InputChanged:Connect(function(inp)
			if not dragging or not dragStart or not startOrigin then
				return
			end
			if inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
				local delta = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
				if not moved and delta.Magnitude > threshold then
					moved = true
				end
				if moved then
					ToggleClose.Position = UDim2.fromOffset(startOrigin.X.Offset + delta.X, startOrigin.Y.Offset + delta.Y)
					ClampFloating()
				end
			end
		end)

		UIS.InputEnded:Connect(function(inp)
			if not dragging then
				return
			end
			if inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				local wasMoved = moved
				dragging = false
				dragInput = nil
				ClampFloating()
				if not wasMoved then
					ToggleUIVisible()
				end
			end
		end)
	end

	local isMaximized = false
	MaximizeBtn.MouseButton1Click:Connect(function()
		isMaximized = not isMaximized
		Tw.Play(Body, { Size = isMaximized and MaxSize or BaseSize }, 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	end)

	MinimizeBtn.MouseButton1Click:Connect(function()
		ToggleUIVisible(false)
	end)

	local UIKeybindCode = config.MinimizeKey or Enum.KeyCode.RightControl
	SaveSystem:RegisterKey("_opt_UIKeybind")
	do
		local savedKey = SaveSystem:Get("_opt_UIKeybind", nil)
		if savedKey and Enum.KeyCode[savedKey] then
			UIKeybindCode = Enum.KeyCode[savedKey]
		end
	end
	local uiKeybindListening = false
	local KeybindValueBtn = nil

	UIS.InputBegan:Connect(function(input, gp)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Enum.KeyCode.Unknown then
			return
		end
		if uiKeybindListening then
			UIKeybindCode = input.KeyCode
			SaveSystem:Save("_opt_UIKeybind", input.KeyCode.Name)
			uiKeybindListening = false
			if KeybindValueBtn then
				KeybindValueBtn.Text = input.KeyCode.Name
			end
			return
		end
		if gp or UIS:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == UIKeybindCode then
			ToggleUIVisible()
		end
	end)

	-- ========================================================================
	-- CLOSE CONFIRMATION DIALOG (Fluent WinUI 3 ContentDialog)
	-- ========================================================================
	local CloseOverlay = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		Size = UDim2.new(1, 0, 1, 0),
		Visible = false,
		Active = true,
		ZIndex = 200,
	}, Body)

	local CloseDialog = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(34, 34, 38),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 270, 0, 130),
		ZIndex = 201,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Creator("UIStroke", { Color = Color3.fromRGB(85, 85, 95), Transparency = 0.40, Thickness = 1 }),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 18, 0, 16),
				Size = UDim2.new(1, -36, 0, 20),
				Font = Enum.Font.GothamSemibold,
				Text = "Close Window",
				TextColor3 = Color3.fromRGB(244, 244, 248),
				TextSize = 15,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 202,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 18, 0, 40),
				Size = UDim2.new(1, -36, 0, 32),
				Font = Enum.Font.Gotham,
				Text = "Do you want to close and destroy the interface?",
				TextColor3 = Color3.fromRGB(168, 168, 178),
				TextSize = 12,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 202,
			}),
		},
	}, CloseOverlay)

	local ConfirmCloseBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(196, 43, 28),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -14),
		Size = UDim2.new(0.5, -22, 0, 30),
		Font = Enum.Font.GothamMedium,
		Text = "Yes",
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 12,
		AutoButtonColor = false,
		ZIndex = 202,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
		},
	}, CloseDialog)

	local CancelCloseBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(54, 54, 60),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -18, 1, -14),
		Size = UDim2.new(0.5, -22, 0, 30),
		Font = Enum.Font.GothamMedium,
		Text = "No",
		TextColor3 = Color3.fromRGB(232, 232, 238),
		TextSize = 12,
		AutoButtonColor = false,
		ZIndex = 202,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Creator("UIStroke", { Color = Color3.fromRGB(88, 88, 96), Transparency = 0.50, Thickness = 1 }),
		},
	}, CloseDialog)

	CloseBtn.MouseButton1Click:Connect(function()
		CloseOverlay.Visible = true
	end)
	CancelCloseBtn.MouseButton1Click:Connect(function()
		CloseOverlay.Visible = false
	end)
	ConfirmCloseBtn.MouseButton1Click:Connect(function()
		CloseOverlay.Visible = false
		self:DestroyGui()
	end)

	-- ========================================================================
	-- FLUENT INTERFACE SETTINGS MODAL
	-- ========================================================================
	local SettingsOverlay = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		Size = UDim2.new(1, 0, 1, 0),
		Visible = false,
		Active = true,
		ZIndex = 180,
	}, Body)

	local SettingsModal = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(32, 32, 36),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 316, 0, 286),
		ZIndex = 181,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Creator("UIStroke", { Color = Color3.fromRGB(85, 85, 95), Transparency = 0.40, Thickness = 1 }),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 16, 0, 12),
				Size = UDim2.new(1, -50, 0, 22),
				Font = Enum.Font.GothamSemibold,
				Text = "Interface Settings",
				TextColor3 = Color3.fromRGB(245, 245, 250),
				TextSize = 15,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 182,
			}),
		},
	}, SettingsOverlay)

	local CloseSettingsBtn = Creator("TextButton", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.new(0, 24, 0, 24),
		Font = Enum.Font.Gotham,
		Text = "✕",
		TextColor3 = Color3.fromRGB(185, 185, 195),
		TextSize = 13,
		ZIndex = 183,
	}, SettingsModal)

	local SettingsList = Creator("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 14, 0, 42),
		Size = UDim2.new(1, -28, 1, -54),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(120, 120, 130),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ZIndex = 182,
		["Children"] = {
			Creator("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
		},
	}, SettingsModal)

	-- Auto Save Toggle in Settings
	do
		local autoState = SaveSystem:Get("_opt_AutoSave", true) ~= false
		SaveSystem.IsAutoSave = function()
			return autoState
		end
		local row = Creator("TextButton", {
			BackgroundColor3 = Color3.fromRGB(45, 45, 50),
			Size = UDim2.new(1, -4, 0, 36),
			LayoutOrder = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 183,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 12, 0, 0),
					Size = UDim2.new(1, -70, 1, 0),
					Font = Enum.Font.GothamMedium,
					Text = "Auto Save Config",
					TextColor3 = Color3.fromRGB(235, 235, 240),
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 184,
				}),
			},
		}, SettingsList)

		local trk = Creator("Frame", {
			BackgroundColor3 = autoState and ThemeColor("Accent") or Color3.fromRGB(34, 34, 38),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 38, 0, 18),
			ZIndex = 184,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIStroke", {
					Color = autoState and ThemeColor("Accent") or Color3.fromRGB(145, 145, 155),
					Thickness = 1,
				}),
			},
		}, row)

		local knb = Creator("Frame", {
			BackgroundColor3 = autoState and Color3.fromRGB(20, 22, 26) or Color3.fromRGB(195, 195, 205),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = autoState and UDim2.new(0, 22, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
			Size = UDim2.new(0, 11, 0, 11),
			ZIndex = 185,
			["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) },
		}, trk)

		local trkStroke = trk:FindFirstChildOfClass("UIStroke")
		OnAccentChanged(function(t)
			if autoState then
				trk.BackgroundColor3 = t.Accent
				if trkStroke then
					trkStroke.Color = t.Accent
				end
			end
		end)

		row.MouseButton1Click:Connect(function()
			autoState = not autoState
			SaveSystem:Save("_opt_AutoSave", autoState)
			Tw.Play(trk, { BackgroundColor3 = autoState and ThemeColor("Accent") or Color3.fromRGB(34, 34, 38) }, 0.16)
			if trkStroke then
				Tw.Play(trkStroke, { Color = autoState and ThemeColor("Accent") or Color3.fromRGB(145, 145, 155) }, 0.16)
			end
			Tw.Play(knb, {
				Position = autoState and UDim2.new(0, 22, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
				BackgroundColor3 = autoState and Color3.fromRGB(20, 22, 26) or Color3.fromRGB(195, 195, 205),
			}, 0.16)
		end)
	end

	-- Minimize Keybind in Settings
	do
		local row = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(45, 45, 50),
			Size = UDim2.new(1, -4, 0, 36),
			LayoutOrder = 2,
			ZIndex = 183,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 12, 0, 0),
					Size = UDim2.new(1, -110, 1, 0),
					Font = Enum.Font.GothamMedium,
					Text = "Minimize Key",
					TextColor3 = Color3.fromRGB(235, 235, 240),
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 184,
				}),
			},
		}, SettingsList)

		KeybindValueBtn = Creator("TextButton", {
			BackgroundColor3 = Color3.fromRGB(58, 58, 65),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.new(0, 92, 0, 24),
			Font = Enum.Font.Gotham,
			Text = UIKeybindCode.Name,
			TextColor3 = Color3.fromRGB(232, 232, 238),
			TextSize = 11,
			AutoButtonColor = false,
			ZIndex = 184,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
				Creator("UIStroke", { Color = Color3.fromRGB(92, 92, 100), Transparency = 0.50, Thickness = 1 }),
			},
		}, row)

		KeybindValueBtn.MouseButton1Click:Connect(function()
			uiKeybindListening = true
			KeybindValueBtn.Text = "Press key..."
		end)
	end

	local function MakeSettingSlider(label, order, minV, maxV, initV, fmtFn, onChange)
		local row = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(45, 45, 50),
			Size = UDim2.new(1, -4, 0, 46),
			LayoutOrder = order,
			ZIndex = 183,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			},
		}, SettingsList)

		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 12, 0, 6),
			Size = UDim2.new(1, -70, 0, 16),
			Font = Enum.Font.GothamMedium,
			Text = label,
			TextColor3 = Color3.fromRGB(235, 235, 240),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 184,
		}, row)

		local valLbl = Creator("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 6),
			Size = UDim2.new(0, 54, 0, 16),
			Font = Enum.Font.Gotham,
			Text = fmtFn(initV),
			TextColor3 = Color3.fromRGB(180, 180, 190),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 184,
		}, row)

		local track = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(72, 72, 80),
			Position = UDim2.new(0, 12, 0, 31),
			Size = UDim2.new(1, -24, 0, 4),
			ZIndex = 184,
			["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) },
		}, row)

		local ratio0 = math.clamp((initV - minV) / (maxV - minV), 0, 1)
		local fill = Creator("Frame", {
			BackgroundColor3 = ThemeColor("Accent"),
			Size = UDim2.new(ratio0, 0, 1, 0),
			ZIndex = 185,
			["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) },
		}, track)
		OnAccentChanged(function(t)
			fill.BackgroundColor3 = t.Accent
		end)

		local dragging = false
		local function updateFromX(x)
			local r = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local v = minV + (maxV - minV) * r
			fill.Size = UDim2.new(r, 0, 1, 0)
			valLbl.Text = fmtFn(v)
			onChange(v)
		end

		row.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				SettingsList.ScrollingEnabled = false
				updateFromX(inp.Position.X)
			end
		end)
		UIS.InputChanged:Connect(function(inp)
			if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
				updateFromX(inp.Position.X)
			end
		end)
		UIS.InputEnded:Connect(function(inp)
			if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				SettingsList.ScrollingEnabled = true
			end
		end)
	end

	MakeSettingSlider("UI Scale", 3, UIScaleMin, UIScaleMax, UIScaleDefault, function(v)
		return math.floor(v * 100 + 0.5) .. "%"
	end, function(v)
		local stepped = math.clamp(math.floor(v / 0.05 + 0.5) * 0.05, UIScaleMin, UIScaleMax)
		MainUIScale.Scale = stepped
		ToggleUIScale.Scale = stepped
		SaveSystem:Save("_opt_UIScale", stepped)
	end)

	MakeSettingSlider("Acrylic Transparency", 4, 0, 0.45, defaultTransparency, function(v)
		return math.floor(v * 100 + 0.5) .. "%"
	end, function(v)
		Body.BackgroundTransparency = v
		SaveSystem:Save("_opt_UITransparency", v)
	end)

	-- Accent Color Swatches
	do
		local themeBox = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(45, 45, 50),
			Size = UDim2.new(1, -4, 0, 58),
			LayoutOrder = 5,
			ZIndex = 183,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 12, 0, 6),
					Size = UDim2.new(1, -24, 0, 16),
					Font = Enum.Font.GothamMedium,
					Text = "Accent Color",
					TextColor3 = Color3.fromRGB(235, 235, 240),
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 184,
				}),
			},
		}, SettingsList)

		local swatchRow = Creator("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 12, 0, 28),
			Size = UDim2.new(1, -24, 0, 22),
			ZIndex = 184,
			["Children"] = {
				Creator("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 8),
				}),
			},
		}, themeBox)

		for idx, tName in ipairs({ "Fluent", "Ocean", "Purple", "Emerald", "Crimson", "Sunset" }) do
			local tData = ThemeManager.Themes[tName]
			local sw = Creator("TextButton", {
				BackgroundColor3 = tData.Accent,
				LayoutOrder = idx,
				Size = UDim2.new(0, 22, 0, 22),
				Text = "",
				AutoButtonColor = false,
				ZIndex = 185,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Creator("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.65, Thickness = 1 }),
				},
			}, swatchRow)
			sw.MouseButton1Click:Connect(function()
				ApplyTheme(tName)
			end)
		end
	end

	-- Reset Config Button
	do
		local resetBtn = Creator("TextButton", {
			BackgroundColor3 = Color3.fromRGB(54, 54, 60),
			Size = UDim2.new(1, -4, 0, 32),
			LayoutOrder = 6,
			Font = Enum.Font.GothamMedium,
			Text = "Reset Saved Config",
			TextColor3 = Color3.fromRGB(235, 235, 240),
			TextSize = 12,
			AutoButtonColor = false,
			ZIndex = 183,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("UIStroke", { Color = Color3.fromRGB(88, 88, 96), Transparency = 0.55, Thickness = 1 }),
			},
		}, SettingsList)
		resetBtn.MouseButton1Click:Connect(function()
			SaveSystem:ResetToDefaults(true)
			Library.Notification:Notify({
				Title = "Settings",
				Description = "All controls have been reset to defaults.",
			}, { Time = 2.5 })
		end)
	end

	SettingsBtn.MouseButton1Click:Connect(function()
		SettingsOverlay.Visible = not SettingsOverlay.Visible
	end)
	CloseSettingsBtn.MouseButton1Click:Connect(function()
		SettingsOverlay.Visible = false
	end)

	-- ========================================================================
	-- SEARCH BAR (Toggleable from TopBar)
	-- ========================================================================
	local SearchBarFrame = Creator("Frame", {
		Name = "SearchBar",
		BackgroundColor3 = Color3.fromRGB(38, 38, 43),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -184, 0.5, 0),
		Size = UDim2.new(0, 172, 0, 26),
		Visible = false,
		ZIndex = 28,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Creator("UIStroke", { Color = Color3.fromRGB(88, 88, 96), Transparency = 0.45, Thickness = 1 }),
		},
	}, TopFrame)

	local SearchBox = Creator("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -20, 1, 0),
		Font = Enum.Font.Gotham,
		PlaceholderText = "Search features...",
		PlaceholderColor3 = Color3.fromRGB(142, 142, 152),
		Text = "",
		TextColor3 = Color3.fromRGB(240, 240, 246),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 29,
	}, SearchBarFrame)

	SearchToggleBtn.MouseButton1Click:Connect(function()
		SearchBarFrame.Visible = not SearchBarFrame.Visible
		TitleLabel.Size = SearchBarFrame.Visible and UDim2.new(1, -372, 1, 0) or UDim2.new(1, -195, 1, 0)
		if SearchBarFrame.Visible then
			SearchBox:CaptureFocus()
		else
			SearchBox.Text = ""
		end
	end)

	-- ========================================================================
	-- FLUENT 2-COLUMN NAVIGATION: LEFT SIDEBAR + RIGHT CONTENT PANE
	-- ========================================================================
	local Sidebar = Creator("Frame", {
		Name = "FluentSidebar",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 48),
		Size = UDim2.new(0, TabWidth, 1, -56),
		ZIndex = 12,
	}, Body)

	local TabScroll = Creator("ScrollingFrame", {
		Name = "TabList",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ZIndex = 13,
		["Children"] = {
			Creator("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
			Creator("UIPadding", {
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 6),
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 2),
			}),
		},
	}, Sidebar)

	local MainContainer = Creator("Frame", {
		Name = "FluentContentPane",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, TabWidth + 20, 0, 48),
		Size = UDim2.new(1, -(TabWidth + 30), 1, -56),
		ZIndex = 12,
	}, Body)

	local ActiveTabHeader = Creator("TextLabel", {
		Name = "ActiveTabHeader",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 2, 0, 0),
		Size = UDim2.new(1, -8, 0, 32),
		Font = Enum.Font.GothamBold,
		Text = "",
		TextColor3 = Color3.fromRGB(245, 245, 250),
		TextSize = 22,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
	}, MainContainer)

	local Container = Creator("Frame", {
		Name = "PagesContainer",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 38),
		Size = UDim2.new(1, 0, 1, -38),
		ClipsDescendants = true,
		ZIndex = 13,
	}, MainContainer)

	local TabRegistry = {}
	local SearchRegistry = {}
	local FavoritesAPI = {
		List = SaveSystem:Get("_favorites", {}),
		Entries = {},
		Refresh = function() end,
	}
	local ActiveTabEntry = nil
	local PreSearchTabEntry = nil

	function F.ActivateTab(entry, skipAnim)
		if not entry then
			return
		end
		for _, item in ipairs(TabRegistry) do
			local isTarget = (item == entry)
			if item.scrollFrame then
				item.scrollFrame.Visible = isTarget
			end
			if isTarget then
				ActiveTabHeader.Text = item.title
				if skipAnim then
					item.tabButton.BackgroundTransparency = 0.89
					item.titleLabel.TextColor3 = Color3.fromRGB(248, 248, 252)
					if item.iconLabel then
						item.iconLabel.ImageColor3 = Color3.fromRGB(248, 248, 252)
					end
					item.indicator.Visible = true
					item.indicator.Size = UDim2.new(0, 3, 0, 16)
				else
					Tw.Play(item.tabButton, { BackgroundTransparency = 0.89 }, 0.16)
					Tw.Play(item.titleLabel, { TextColor3 = Color3.fromRGB(248, 248, 252) }, 0.16)
					if item.iconLabel then
						Tw.Play(item.iconLabel, { ImageColor3 = Color3.fromRGB(248, 248, 252) }, 0.16)
					end
					item.indicator.Visible = true
					Tw.Play(item.indicator, { Size = UDim2.new(0, 3, 0, 16) }, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				end
			else
				if skipAnim then
					item.tabButton.BackgroundTransparency = 1
					item.titleLabel.TextColor3 = Color3.fromRGB(172, 172, 182)
					if item.iconLabel then
						item.iconLabel.ImageColor3 = Color3.fromRGB(172, 172, 182)
					end
					item.indicator.Size = UDim2.new(0, 3, 0, 0)
					item.indicator.Visible = false
				else
					Tw.Play(item.tabButton, { BackgroundTransparency = 1 }, 0.16)
					Tw.Play(item.titleLabel, { TextColor3 = Color3.fromRGB(172, 172, 182) }, 0.16)
					if item.iconLabel then
						Tw.Play(item.iconLabel, { ImageColor3 = Color3.fromRGB(172, 172, 182) }, 0.16)
					end
					Tw.Play(item.indicator, { Size = UDim2.new(0, 3, 0, 0) }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, function()
						if ActiveTabEntry ~= item then
							item.indicator.Visible = false
						end
					end)
				end
			end
		end
		ActiveTabEntry = entry
	end

	-- Live Search Filtering across Tabs & Sections
	SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local q = string.lower(Util.Trim(SearchBox.Text))
		if q == "" then
			for _, t in ipairs(TabRegistry) do
				t.tabButton.Visible = true
			end
			for _, e in ipairs(SearchRegistry) do
				e.elementFrame.Visible = true
				e.sectionFrame.Visible = true
			end
			if PreSearchTabEntry then
				F.ActivateTab(PreSearchTabEntry, true)
				PreSearchTabEntry = nil
			end
			return
		end

		if not PreSearchTabEntry then
			PreSearchTabEntry = ActiveTabEntry
		end

		local matchedTabs = {}
		local matchedSections = {}
		local firstMatchedTab = nil

		for _, e in ipairs(SearchRegistry) do
			local hit = string.find(string.lower(e.title), q, 1, true) ~= nil
				or string.find(string.lower(e.menuTitle), q, 1, true) ~= nil
				or string.find(string.lower(e.tabTitle), q, 1, true) ~= nil
			e.elementFrame.Visible = hit
			if hit then
				matchedTabs[e.tabEntry] = true
				matchedSections[e.sectionFrame] = true
				if not firstMatchedTab then
					firstMatchedTab = e.tabEntry
				end
			end
		end

		for _, e in ipairs(SearchRegistry) do
			e.sectionFrame.Visible = matchedSections[e.sectionFrame] == true
		end

		for _, t in ipairs(TabRegistry) do
			t.tabButton.Visible = matchedTabs[t] == true
		end

		if firstMatchedTab and not matchedTabs[ActiveTabEntry] then
			F.ActivateTab(firstMatchedTab, true)
		end
	end)

	-- ========================================================================
	-- TABS & FLUENT ELEMENTS IMPLEMENTATION
	-- ========================================================================
	local Tabs = {}
	local FirstTab = true
	local TabOrderCounter = 0

	local IconMapping = {
		-- Legacy Quantum icon names
		["cat-quantum"] = "rbxassetid://82115431450716",
		["home-quantum"] = "rbxassetid://130439434919073",
		["swords-quantum"] = "rbxassetid://88173691221304",
		["rabbit-quantum"] = "rbxassetid://138575837887336",
		["ship-quantum"] = "rbxassetid://115481449706054",
		["visual-quantum"] = "rbxassetid://102173201308116",
		["info-quantum"] = "rbxassetid://88050097561287",
		["misc-quantum"] = "rbxassetid://137985950260873",
		["cart-quantum"] = "rbxassetid://137995400175306",
		["cherry-quantum"] = "rbxassetid://122029349593217",
		["map-quantum"] = "rbxassetid://125480398387209",
		["raid-quantum"] = "rbxassetid://104575804564229",
		["user-quantum"] = "rbxassetid://83474083071373",
		["settings-quantum"] = "rbxassetid://81151604784579",
		["bio-quantum"] = "rbxassetid://132316362727024",
		["craft-quantum"] = "rbxassetid://118197342073112",
		-- Common Fluent / Lucide icon aliases
		["home"] = "rbxassetid://10723407389",
		["settings"] = "rbxassetid://10734950309",
		["user"] = "rbxassetid://10747373176",
		["swords"] = "rbxassetid://10734975692",
		["sword"] = "rbxassetid://10734975486",
		["shield"] = "rbxassetid://10734951847",
		["eye"] = "rbxassetid://10723346959",
		["zap"] = "rbxassetid://10747384394",
		["bell"] = "rbxassetid://10709775704",
		["folder"] = "rbxassetid://10723387563",
		["star"] = "rbxassetid://10734966248",
		["search"] = "rbxassetid://10734943674",
		["map"] = "rbxassetid://10723426886",
		["shopping-cart"] = "rbxassetid://10734952479",
		["info"] = "rbxassetid://10723415903",
		["list"] = "rbxassetid://10723423881",
		["sliders"] = "rbxassetid://10734963400",
	}

	local function ResolveIcon(icon)
		if type(icon) ~= "string" or icon == "" then
			return ""
		end
		if IconMapping[icon] then
			return IconMapping[icon]
		end
		if icon:match("^%d+$") then
			return "rbxassetid://" .. icon
		end
		if icon:find("^rbxassetid://") or icon:find("^rbxasset://") or icon:find("^http") then
			return icon
		end
		return ""
	end

	local function CreateFluentCard(parent, height, isButton)
		local className = isButton and "TextButton" or "Frame"
		local props = {
			BackgroundColor3 = ThemeColor("Primary"),
			BackgroundTransparency = 0.30,
			BorderSizePixel = 0,
			Size = UDim2.new(1, -6, 0, height or 42),
			ZIndex = 14,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(86, 86, 94),
					Transparency = 0.58,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
			},
		}
		if isButton then
			props.Text = ""
			props.AutoButtonColor = false
		end
		local card = Creator(className, props, parent)
		card.MouseEnter:Connect(function()
			if not card:FindFirstChild("_KeyBlocker") then
				Tw.Play(card, { BackgroundColor3 = Color3.fromRGB(54, 54, 60), BackgroundTransparency = 0.22 }, 0.14)
			end
		end)
		card.MouseLeave:Connect(function()
			if not card:FindFirstChild("_KeyBlocker") then
				Tw.Play(card, { BackgroundColor3 = ThemeColor("Primary"), BackgroundTransparency = 0.30 }, 0.18)
			end
		end)
		return card
	end

	function Tabs:AddTab(Tab_Title, Tab_Icon, condition)
		if type(Tab_Title) == "table" then
			local tCfg = Tab_Title
			Tab_Title = tCfg.Title or tCfg.Name or tCfg[1] or "Tab"
			Tab_Icon = tCfg.Icon or tCfg[2] or Tab_Icon
			condition = tCfg.Condition or condition
		end
		if not checkCondition(condition) then
			return dummyObj
		end
		TabOrderCounter = TabOrderCounter + 1

		local resolvedIcon = ResolveIcon(Tab_Icon)
		local hasIcon = (resolvedIcon ~= "")

		local TabBtn = Creator("TextButton", {
			Name = "Tab_" .. tostring(Tab_Title),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = TabOrderCounter,
			Size = UDim2.new(1, 0, 0, 32),
			AutoButtonColor = false,
			Text = "",
			ZIndex = 14,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			},
		}, TabScroll)

		-- Vertical Fluent Cyan Pill Indicator (| Main Farm)
		local Indicator = Creator("Frame", {
			Name = "Indicator",
			BackgroundColor3 = ThemeColor("Accent"),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 2, 0.5, 0),
			Size = UDim2.new(0, 3, 0, 0),
			Visible = false,
			ZIndex = 16,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
			},
		}, TabBtn)
		OnAccentChanged(function(t)
			Indicator.BackgroundColor3 = t.Accent
		end)

		local IconLbl = nil
		if hasIcon then
			IconLbl = Creator("ImageLabel", {
				Name = "TabIcon",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 11, 0.5, 0),
				Size = UDim2.new(0, 15, 0, 15),
				Image = resolvedIcon,
				ImageColor3 = Color3.fromRGB(172, 172, 182),
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 15,
			}, TabBtn)
		end

		local TitleLbl = Creator("TextLabel", {
			Name = "TabTitle",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, hasIcon and 32 or 12, 0, 0),
			Size = UDim2.new(1, hasIcon and -38 or -18, 1, 0),
			Font = Enum.Font.GothamMedium,
			Text = tostring(Tab_Title),
			TextColor3 = Color3.fromRGB(172, 172, 182),
			TextSize = 12,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 15,
		}, TabBtn)

		local PageScroll = Creator("ScrollingFrame", {
			Name = "FluentPage_" .. tostring(Tab_Title),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 0),
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Color3.fromRGB(130, 130, 140),
			ScrollBarImageTransparency = 0.45,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			Visible = false,
			ZIndex = 14,
			["Children"] = {
				Creator("UIListLayout", {
					FillDirection = Enum.FillDirection.Vertical,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
				Creator("UIPadding", {
					PaddingTop = UDim.new(0, 2),
					PaddingBottom = UDim.new(0, 12),
					PaddingLeft = UDim.new(0, 2),
					PaddingRight = UDim.new(0, 4),
				}),
			},
		}, Container)

		local tabEntry = {
			title = tostring(Tab_Title),
			tabButton = TabBtn,
			titleLabel = TitleLbl,
			iconLabel = IconLbl,
			indicator = Indicator,
			scrollFrame = PageScroll,
		}
		table.insert(TabRegistry, tabEntry)

		TabBtn.MouseEnter:Connect(function()
			if ActiveTabEntry ~= tabEntry then
				Tw.Play(TabBtn, { BackgroundTransparency = 0.94 }, 0.12)
				Tw.Play(TitleLbl, { TextColor3 = Color3.fromRGB(222, 222, 230) }, 0.12)
			end
		end)
		TabBtn.MouseLeave:Connect(function()
			if ActiveTabEntry ~= tabEntry then
				Tw.Play(TabBtn, { BackgroundTransparency = 1 }, 0.14)
				Tw.Play(TitleLbl, { TextColor3 = Color3.fromRGB(172, 172, 182) }, 0.14)
			end
		end)
		TabBtn.MouseButton1Click:Connect(function()
			F.ActivateTab(tabEntry, false)
		end)

		if FirstTab then
			FirstTab = false
			F.ActivateTab(tabEntry, true)
		end

		local Section = {}

		function Section:addSection(secCondition)
			-- Also supports Section:AddSection("Section Name") directly like Fluent
			local directMenuName = nil
			if type(secCondition) == "string" then
				directMenuName = secCondition
				secCondition = nil
			end
			if not checkCondition(secCondition) then
				return dummyObj
			end

			local SectionLayout = Creator("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			})

			local SectionHolder = Creator("Frame", {
				Name = "SectionGroup",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 14,
				["Children"] = { SectionLayout },
			}, PageScroll)

			local Menus = {}
			Menus.Scroll = PageScroll
			Menus.Layout = SectionLayout

			function Menus:addMenu(Menu_Title, menuCondition)
				if not checkCondition(menuCondition) then
					return dummyObj
				end

				local SectionBox = Creator("Frame", {
					Name = "Section",
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					ZIndex = 14,
				}, SectionHolder)

				local InnerSection = Creator("Frame", {
					Name = "InnerSection",
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					ZIndex = 14,
					["Children"] = {
						Creator("UIListLayout", {
							FillDirection = Enum.FillDirection.Vertical,
							SortOrder = Enum.SortOrder.LayoutOrder,
							Padding = UDim.new(0, 6),
						}),
					},
				}, SectionBox)

				if type(Menu_Title) == "string" and Menu_Title ~= "" and Menu_Title ~= "_default" and Menu_Title ~= tostring(Tab_Title) then
					Creator("TextLabel", {
						Name = "FluentSectionHeader",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -8, 0, 22),
						Font = Enum.Font.GothamSemibold,
						Text = Menu_Title,
						TextColor3 = Color3.fromRGB(232, 232, 240),
						TextSize = 13,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, InnerSection)
				end

				local function RegisterElement(elementFrame, titleText)
					local entry = {
						tabEntry = tabEntry,
						tabButton = TabBtn,
						scrollFrame = PageScroll,
						sectionScroll = SectionHolder,
						sectionFrame = SectionBox,
						elementFrame = elementFrame,
						tabTitle = tostring(Tab_Title),
						menuTitle = tostring(Menu_Title or ""),
						title = tostring(titleText or ""),
					}
					table.insert(SearchRegistry, entry)
				end

				local Funcs = {}

				-- ============================================================
				-- 1. BUTTON ("Fps Boost   >")
				-- ============================================================
				function Funcs:addButton(Title_Button, callback, locked, cond, liteAllowed)
					local description = nil
					if type(Title_Button) == "table" then
						local cfg = Title_Button
						Title_Button = cfg.Title or cfg.Name or cfg.Text or "Button"
						description = cfg.Description or cfg.Desc
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						cond = cfg.Condition or cond
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(cond) then
						return dummyObj
					end
					callback = callback or function() end

					local descText, descH = Util.DescMetrics(description, Enum.Font.Gotham, 11, 290)
					local cardH = descH > 0 and math.max(52, 32 + descH) or 42

					local Card = CreateFluentCard(InnerSection, cardH, true)
					RegisterElement(Card, Title_Button)

					Creator("TextLabel", {
						Name = "ButtonLabel",
						BackgroundTransparency = 1,
						Position = descH > 0 and UDim2.new(0, 14, 0, 9) or UDim2.new(0, 14, 0, 0),
						Size = descH > 0 and UDim2.new(1, -48, 0, 16) or UDim2.new(1, -48, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(Title_Button),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					if descH > 0 then
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 14, 0, 27),
							Size = UDim2.new(1, -48, 0, descH),
							Font = Enum.Font.Gotham,
							Text = descText,
							TextColor3 = Color3.fromRGB(158, 158, 168),
							TextSize = 11,
							TextWrapped = true,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							ZIndex = 15,
						}, Card)
					end

					local Chevron = Creator("TextLabel", {
						Name = "Chevron",
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -14, 0.5, 0),
						Size = UDim2.new(0, 16, 0, 18),
						Font = Enum.Font.GothamMedium,
						Text = "›",
						TextColor3 = Color3.fromRGB(205, 205, 215),
						TextSize = 20,
						ZIndex = 15,
					}, Card)

					Card.MouseButton1Click:Connect(function()
						CircleClick(Card, Mouse.X, Mouse.Y)
						Tw.Play(Chevron, { Position = UDim2.new(1, -10, 0.5, 0) }, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, function()
							Tw.Play(Chevron, { Position = UDim2.new(1, -14, 0.5, 0) }, 0.16)
						end)
						task.spawn(pcall, callback)
					end)

					RegisterKeyLocked(Card, locked)
					return Card
				end

				-- ============================================================
				-- 2. TOGGLE (WinUI 3 Pill Switch)
				-- ============================================================
				function Funcs:addToggle(Title, default, callback, locked, description, savekey, cond, subtoggles, liteAllowed)
					if type(Title) == "table" then
						local cfg = Title
						Title = cfg.Title or cfg.Name or cfg.Text or "Toggle"
						default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						description = cfg.Description or cfg.Desc or description
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						cond = cfg.Condition or cond
						subtoggles = cfg.SubToggles or cfg.subtoggles or subtoggles
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(cond) then
						return dummyObj
					end
					callback = callback or function() end
					default = (default == true)

					if savekey then
						SaveSystem:RegisterKey(savekey)
						if (not locked or F.HasKeyAccess()) and not IsFullLocked() then
							local saved = SaveSystem:Get(savekey, nil)
							if saved ~= nil then
								default = (saved == true)
							end
						end
					end

					local descText, descH = Util.DescMetrics(description, Enum.Font.Gotham, 11, 275)
					local cardH = descH > 0 and math.max(52, 34 + descH) or 42

					local Card = CreateFluentCard(InnerSection, cardH, true)
					RegisterElement(Card, Title)

					Creator("TextLabel", {
						Name = "ToggleTitle",
						BackgroundTransparency = 1,
						Position = descH > 0 and UDim2.new(0, 14, 0, 9) or UDim2.new(0, 14, 0, 0),
						Size = descH > 0 and UDim2.new(1, -78, 0, 16) or UDim2.new(1, -78, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(Title),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					if descH > 0 then
						Creator("TextLabel", {
							Name = "DescLabel",
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 14, 0, 27),
							Size = UDim2.new(1, -78, 0, descH),
							Font = Enum.Font.Gotham,
							Text = descText,
							TextColor3 = Color3.fromRGB(158, 158, 168),
							TextSize = 11,
							TextWrapped = true,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							ZIndex = 15,
						}, Card)
					end

					local SwitchTrack = Creator("Frame", {
						BackgroundColor3 = Color3.fromRGB(32, 32, 36),
						BackgroundTransparency = 0.20,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -14, 0.5, 0),
						Size = UDim2.new(0, 40, 0, 20),
						ZIndex = 15,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
						},
					}, Card)

					local SwitchStroke = Creator("UIStroke", {
						Color = Color3.fromRGB(150, 150, 160),
						Transparency = 0.28,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}, SwitchTrack)

					local SwitchKnob = Creator("Frame", {
						AnchorPoint = Vector2.new(0, 0.5),
						BackgroundColor3 = Color3.fromRGB(195, 195, 205),
						Position = UDim2.new(0, 4, 0.5, 0),
						Size = UDim2.new(0, 12, 0, 12),
						ZIndex = 16,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
						},
					}, SwitchTrack)

					local ToggleState = (locked and not F.HasKeyAccess()) and false or default
					local SubFrames = {}

					local function RefreshVisual(animate)
						local dur = animate and 0.18 or 0
						local acc = ThemeColor("Accent")
						if ToggleState then
							Tw.Play(SwitchTrack, { BackgroundColor3 = acc, BackgroundTransparency = 0 }, dur)
							Tw.Play(SwitchStroke, { Color = acc, Transparency = 0 }, dur)
							Tw.Play(SwitchKnob, {
								Position = UDim2.new(0, 24, 0.5, 0),
								BackgroundColor3 = Color3.fromRGB(20, 22, 26),
							}, dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
						else
							Tw.Play(SwitchTrack, { BackgroundColor3 = Color3.fromRGB(32, 32, 36), BackgroundTransparency = 0.20 }, dur)
							Tw.Play(SwitchStroke, { Color = Color3.fromRGB(150, 150, 160), Transparency = 0.28 }, dur)
							Tw.Play(SwitchKnob, {
								Position = UDim2.new(0, 4, 0.5, 0),
								BackgroundColor3 = Color3.fromRGB(195, 195, 205),
							}, dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
						end
						for _, sub in ipairs(SubFrames) do
							if sub.Optional then
								sub.Frame.Visible = ToggleState
							end
						end
					end

					OnAccentChanged(function()
						if ToggleState then
							RefreshVisual(false)
						end
					end)

					local function SetState(newState, fireCb, animate)
						ToggleState = (newState == true)
						RefreshVisual(animate ~= false)
						if savekey and (not locked or F.HasKeyAccess()) then
							SaveSystem:ElementSave(savekey, ToggleState)
						end
						if fireCb ~= false then
							task.spawn(pcall, callback, ToggleState)
						end
					end

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Toggle",
							Default = default,
							Set = function(val, fireCb)
								SetState(val == true, fireCb, true)
							end,
							Get = function()
								return ToggleState
							end,
						})
					end

					if locked and savekey then
						table.insert(ToggleRegistry, {
							saveKey = savekey,
							UpdateFn = function()
								if F.HasKeyAccess() then
									local saved = SaveSystem:Get(savekey, nil)
									SetState(saved ~= nil and (saved == true) or default, true, false)
								end
							end,
						})
					end

					Card.Activated:Connect(function()
						SetState(not ToggleState, true, true)
					end)

					SetState(ToggleState, true, false)
					RegisterKeyLocked(Card, locked)

					if type(subtoggles) == "table" then
						local originName = savekey or tostring(Title):lower():gsub("%s+", "")
						for idx, subCfg in ipairs(subtoggles) do
							local subTitle = subCfg.Title or subCfg[1] or "Sub Option"
							local subDef = subCfg.Default or subCfg[2] or false
							local subCb = subCfg.Callback or subCfg[3] or function() end
							local subKey = subCfg.SaveKey or subCfg.savekey or (originName .. "_sub" .. idx)
							local subObj = Funcs:addToggle("   ↳ " .. tostring(subTitle), subDef, subCb, locked, nil, subKey)
							if subObj and subObj.Frame then
								if subCfg.Optional then
									subObj.Frame.Visible = ToggleState
								end
								table.insert(SubFrames, { Frame = subObj.Frame, Optional = subCfg.Optional == true })
							end
						end
					end

					return {
						Update = function(val)
							SetState(val, true, true)
						end,
						Set = function(_, val)
							SetState(val, true, true)
						end,
						SetValue = function(_, val)
							SetState(val, true, true)
						end,
						Get = function()
							return ToggleState
						end,
						Frame = Card,
					}
				end

				-- ============================================================
				-- 3. DROPDOWN & MULTIDROPDOWN ("Matery Health   [ 20      ⌄ ]")
				-- ============================================================
				function Funcs:addDropdown(title, default, options, callback, locked, multimode, savekey, cond, liteAllowed)
					local description = nil
					if type(title) == "table" then
						local cfg = title
						title = cfg.Title or cfg.Name or cfg.Text or "Dropdown"
						description = cfg.Description or cfg.Desc
						default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
						options = cfg.Options or cfg.Values or options
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						multimode = cfg.Multi or cfg.Multimode or cfg.multimode or multimode
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						cond = cfg.Condition or cond
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(cond) then
						return dummyObj
					end
					options = type(options) == "table" and options or {}
					callback = callback or function() end
					default = default ~= nil and default or 1

					if savekey then
						SaveSystem:RegisterKey(savekey)
						if not locked or F.HasKeyAccess() then
							local saved = SaveSystem:Get(savekey, nil)
							if saved ~= nil then
								default = saved
							end
						end
					end

					local SelectedIndices = {}
					local function AddIndex(i)
						if not table.find(SelectedIndices, i) then
							table.insert(SelectedIndices, i)
						end
					end
					local function RemoveIndex(i)
						local pos = table.find(SelectedIndices, i)
						if pos then
							table.remove(SelectedIndices, pos)
						end
					end
					local function SelectedValues()
						local out = {}
						for _, i in ipairs(SelectedIndices) do
							if options[i] ~= nil then
								table.insert(out, options[i])
							end
						end
						return out
					end
					local function FormatSelection(vals)
						if #vals == 0 then
							return "--"
						end
						local strs = {}
						for _, v in ipairs(vals) do
							table.insert(strs, tostring(v))
						end
						return table.concat(strs, ", ")
					end

					local function InitSelect(val)
						if #options == 0 or val == nil then
							return
						end
						if type(val) == "number" and options[val] ~= nil then
							AddIndex(val)
						else
							for idx, item in ipairs(options) do
								if tostring(item) == tostring(val) then
									AddIndex(idx)
									break
								end
							end
						end
					end

					if multimode then
						if type(default) == "table" then
							for k, v in pairs(default) do
								if type(k) == "string" and v == true then
									InitSelect(k)
								else
									InitSelect(v)
								end
							end
						else
							InitSelect(default)
						end
					else
						InitSelect(default)
						if #SelectedIndices == 0 and #options > 0 then
							AddIndex(1)
						end
					end

					local descText, descH = Util.DescMetrics(description, Enum.Font.Gotham, 11, 200)
					local cardH = descH > 0 and math.max(54, 34 + descH) or 44

					local Card = CreateFluentCard(InnerSection, cardH, false)
					RegisterElement(Card, title)

					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = descH > 0 and UDim2.new(0, 14, 0, 9) or UDim2.new(0, 14, 0, 0),
						Size = descH > 0 and UDim2.new(1, -185, 0, 16) or UDim2.new(1, -185, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(title),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					if descH > 0 then
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 14, 0, 27),
							Size = UDim2.new(1, -185, 0, descH),
							Font = Enum.Font.Gotham,
							Text = descText,
							TextColor3 = Color3.fromRGB(158, 158, 168),
							TextSize = 11,
							TextWrapped = true,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							ZIndex = 15,
						}, Card)
					end

					local SelectBtn = Creator("TextButton", {
						Name = "FluentComboBox",
						BackgroundColor3 = Color3.fromRGB(58, 58, 65),
						BackgroundTransparency = 0.18,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.new(0, 156, 0, 28),
						AutoButtonColor = false,
						Text = "",
						ZIndex = 15,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIStroke", {
								Color = Color3.fromRGB(95, 95, 105),
								Transparency = 0.50,
								Thickness = 1,
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							}),
						},
					}, Card)

					local SelectedText = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 10, 0, 0),
						Size = UDim2.new(1, -30, 1, 0),
						Font = Enum.Font.Gotham,
						Text = multimode and FormatSelection(SelectedValues()) or tostring(options[SelectedIndices[1]] or "--"),
						TextColor3 = Color3.fromRGB(228, 228, 235),
						TextSize = 12,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 16,
					}, SelectBtn)

					Creator("TextLabel", {
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -8, 0.5, -1),
						Size = UDim2.new(0, 14, 0, 14),
						Font = Enum.Font.GothamMedium,
						Text = "⌄",
						TextColor3 = Color3.fromRGB(185, 185, 195),
						TextSize = 14,
						ZIndex = 16,
					}, SelectBtn)

					local PopupOverlay = Creator("TextButton", {
						BackgroundColor3 = Color3.fromRGB(0, 0, 0),
						BackgroundTransparency = 0.52,
						Size = UDim2.new(1, 0, 1, 0),
						Text = "",
						AutoButtonColor = false,
						Visible = false,
						ZIndex = 150,
					}, Body)

					local PopupBox = Creator("Frame", {
						BackgroundColor3 = Color3.fromRGB(34, 34, 38),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0.5, 0, 0.5, 0),
						Size = UDim2.new(0, 265, 0, 230),
						Active = true,
						ZIndex = 151,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
							Creator("UIStroke", { Color = Color3.fromRGB(88, 88, 96), Transparency = 0.40, Thickness = 1 }),
							Creator("TextLabel", {
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 12, 0, 8),
								Size = UDim2.new(1, -40, 0, 20),
								Font = Enum.Font.GothamSemibold,
								Text = tostring(title),
								TextColor3 = Color3.fromRGB(242, 242, 248),
								TextSize = 13,
								TextTruncate = Enum.TextTruncate.AtEnd,
								TextXAlignment = Enum.TextXAlignment.Left,
								ZIndex = 152,
							}),
						},
					}, PopupOverlay)

					local PopupClose = Creator("TextButton", {
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -8, 0, 6),
						Size = UDim2.new(0, 22, 0, 22),
						Font = Enum.Font.Gotham,
						Text = "✕",
						TextColor3 = Color3.fromRGB(175, 175, 185),
						TextSize = 12,
						ZIndex = 153,
					}, PopupBox)

					local DDSearch = Creator("TextBox", {
						BackgroundColor3 = Color3.fromRGB(46, 46, 52),
						Position = UDim2.new(0, 10, 0, 34),
						Size = UDim2.new(1, -20, 0, 26),
						Font = Enum.Font.Gotham,
						PlaceholderText = "Search options...",
						PlaceholderColor3 = Color3.fromRGB(145, 145, 155),
						Text = "",
						TextColor3 = Color3.fromRGB(238, 238, 245),
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						ClearTextOnFocus = false,
						ZIndex = 152,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
						},
					}, PopupBox)

					local DDList = Creator("ScrollingFrame", {
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Position = UDim2.new(0, 8, 0, 66),
						Size = UDim2.new(1, -16, 1, -74),
						ScrollBarThickness = 2,
						ScrollBarImageColor3 = Color3.fromRGB(125, 125, 135),
						AutomaticCanvasSize = Enum.AutomaticSize.Y,
						CanvasSize = UDim2.new(0, 0, 0, 0),
						ZIndex = 152,
						["Children"] = {
							Creator("UIListLayout", {
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(0, 4),
							}),
							Creator("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 4) }),
						},
					}, PopupBox)

					local function RefreshItems(filter)
						for _, ch in ipairs(DDList:GetChildren()) do
							if ch:IsA("TextButton") then
								ch:Destroy()
							end
						end
						local q = filter and string.lower(filter) or ""
						for idx, opt in ipairs(options) do
							local optStr = tostring(opt)
							if q == "" or string.find(string.lower(optStr), q, 1, true) then
								local isSel = table.find(SelectedIndices, idx) ~= nil
								local ItemBtn = Creator("TextButton", {
									BackgroundColor3 = isSel and Color3.fromRGB(58, 58, 66) or Color3.fromRGB(44, 44, 49),
									BackgroundTransparency = isSel and 0.08 or 0.42,
									LayoutOrder = idx,
									Size = UDim2.new(1, 0, 0, 28),
									AutoButtonColor = false,
									Text = "",
									ZIndex = 153,
									["Children"] = {
										Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
									},
								}, DDList)

								Creator("Frame", {
									BackgroundColor3 = ThemeColor("Accent"),
									BackgroundTransparency = isSel and 0 or 1,
									AnchorPoint = Vector2.new(0, 0.5),
									Position = UDim2.new(0, 3, 0.5, 0),
									Size = UDim2.new(0, 3, 0, 14),
									ZIndex = 154,
									["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) },
								}, ItemBtn)

								Creator("TextLabel", {
									BackgroundTransparency = 1,
									Position = UDim2.new(0, 12, 0, 0),
									Size = UDim2.new(1, -20, 1, 0),
									Font = isSel and Enum.Font.GothamMedium or Enum.Font.Gotham,
									Text = optStr,
									TextColor3 = isSel and Color3.fromRGB(245, 245, 250) or Color3.fromRGB(195, 195, 205),
									TextSize = 12,
									TextTruncate = Enum.TextTruncate.AtEnd,
									TextXAlignment = Enum.TextXAlignment.Left,
									ZIndex = 154,
								}, ItemBtn)

								ItemBtn.MouseButton1Click:Connect(function()
									if multimode then
										if table.find(SelectedIndices, idx) then
											RemoveIndex(idx)
										else
											AddIndex(idx)
										end
										local vals = SelectedValues()
										SelectedText.Text = FormatSelection(vals)
										if savekey and (not locked or F.HasKeyAccess()) then
											SaveSystem:ElementSave(savekey, vals)
										end
										RefreshItems(DDSearch.Text)
										task.spawn(pcall, callback, vals)
									else
										table.clear(SelectedIndices)
										table.insert(SelectedIndices, idx)
										SelectedText.Text = optStr
										if savekey and (not locked or F.HasKeyAccess()) then
											SaveSystem:ElementSave(savekey, options[idx])
										end
										PopupOverlay.Visible = false
										task.spawn(pcall, callback, options[idx])
									end
								end)
							end
						end
					end

					DDSearch:GetPropertyChangedSignal("Text"):Connect(function()
						RefreshItems(DDSearch.Text)
					end)

					SelectBtn.MouseButton1Click:Connect(function()
						DDSearch.Text = ""
						RefreshItems("")
						PopupOverlay.Visible = true
					end)

					PopupClose.MouseButton1Click:Connect(function()
						PopupOverlay.Visible = false
					end)
					PopupOverlay.MouseButton1Click:Connect(function()
						PopupOverlay.Visible = false
					end)

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Dropdown",
							Default = default,
							Set = function(val, fireCb)
								table.clear(SelectedIndices)
								if multimode and type(val) == "table" then
									for _, v in ipairs(val) do
										InitSelect(v)
									end
									SelectedText.Text = FormatSelection(SelectedValues())
									if fireCb ~= false then
										pcall(callback, SelectedValues())
									end
								else
									InitSelect(val)
									local chosen = options[SelectedIndices[1]]
									SelectedText.Text = tostring(chosen or "--")
									if fireCb ~= false and chosen ~= nil then
										pcall(callback, chosen)
									end
								end
							end,
							Get = function()
								return multimode and SelectedValues() or (options[SelectedIndices[1]] or "None")
							end,
						})
					end

					task.spawn(function()
						if multimode then
							pcall(callback, SelectedValues())
						elseif SelectedIndices[1] and options[SelectedIndices[1]] ~= nil then
							pcall(callback, options[SelectedIndices[1]])
						end
					end)

					RegisterKeyLocked(Card, locked)

					return {
						Clear = function()
							table.clear(SelectedIndices)
							options = {}
							SelectedText.Text = "--"
							RefreshItems("")
							pcall(callback, multimode and {} or "None")
						end,
						Refresh = function(_, NewOptions)
							options = type(NewOptions) == "table" and NewOptions or {}
							local prev = SelectedValues()
							table.clear(SelectedIndices)
							for _, v in ipairs(prev) do
								InitSelect(v)
							end
							if #SelectedIndices == 0 and #options > 0 and not multimode then
								AddIndex(1)
							end
							SelectedText.Text = multimode and FormatSelection(SelectedValues()) or tostring(options[SelectedIndices[1]] or "--")
							RefreshItems(DDSearch.Text)
						end,
						Set = function(_, val)
							table.clear(SelectedIndices)
							if multimode and type(val) == "table" then
								for _, v in ipairs(val) do
									InitSelect(v)
								end
							else
								InitSelect(val)
							end
							SelectedText.Text = multimode and FormatSelection(SelectedValues()) or tostring(options[SelectedIndices[1]] or "--")
						end,
						SetValue = function(_, val)
							table.clear(SelectedIndices)
							InitSelect(val)
							SelectedText.Text = multimode and FormatSelection(SelectedValues()) or tostring(options[SelectedIndices[1]] or "--")
						end,
						Get = function()
							return multimode and SelectedValues() or options[SelectedIndices[1]]
						end,
						Frame = Card,
					}
				end

				function Funcs:addMultiDropdown(title, default, options, callback, locked, savekey, cond, liteAllowed)
					if type(title) == "table" then
						title.Multi = true
						title.Multimode = true
						title.multimode = true
						return Funcs:addDropdown(title)
					end
					return Funcs:addDropdown(title, default, options, callback, locked, true, savekey, cond, liteAllowed)
				end

				-- ============================================================
				-- 4. SLIDER (WinUI 3 Track + Ringed Thumb + Value Box)
				-- ============================================================
				function Funcs:addSlider(slider_title, min, max, default, callback, locked, step, savekey, cond, liteAllowed)
					local description = nil
					if type(slider_title) == "table" then
						local cfg = slider_title
						slider_title = cfg.Title or cfg.Name or cfg.Text or "Slider"
						description = cfg.Description or cfg.Desc
						min = cfg.Min or cfg.Minimum or min
						max = cfg.Max or cfg.Maximum or max
						default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						step = cfg.Step or cfg.Increment or cfg.Precise or cfg.Rounding or step
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						cond = cfg.Condition or cond
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(cond) then
						return dummyObj
					end
					callback = callback or function() end
					min = tonumber(min) or 0
					max = tonumber(max) or 100
					if max <= min then
						max = min + 1
					end
					step = tonumber(step) or 1

					if savekey then
						SaveSystem:RegisterKey(savekey)
						if not locked or F.HasKeyAccess() then
							local saved = SaveSystem:Get(savekey, nil)
							if tonumber(saved) then
								default = tonumber(saved)
							end
						end
					end

					default = math.clamp(tonumber(default) or min, min, max)
					local dotPos = tostring(step):find("%.")
					local decimals = dotPos and (#tostring(step) - dotPos) or 0
					local fmt = "%." .. tostring(decimals) .. "f"
					local function roundVal(v)
						return math.floor(v / step + 0.5) * step
					end

					local descText, descH = Util.DescMetrics(description, Enum.Font.Gotham, 11, 210)
					local cardH = descH > 0 and (48 + descH) or 52

					local Card = CreateFluentCard(InnerSection, cardH, false)
					RegisterElement(Card, slider_title)

					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 14, 0, 8),
						Size = UDim2.new(1, -84, 0, 16),
						Font = Enum.Font.GothamMedium,
						Text = tostring(slider_title),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					if descH > 0 then
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 14, 0, 25),
							Size = UDim2.new(1, -84, 0, descH),
							Font = Enum.Font.Gotham,
							Text = descText,
							TextColor3 = Color3.fromRGB(158, 158, 168),
							TextSize = 11,
							TextWrapped = true,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 15,
						}, Card)
					end

					local ValueBox = Creator("TextBox", {
						BackgroundColor3 = Color3.fromRGB(58, 58, 65),
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -12, 0, 7),
						Size = UDim2.new(0, 56, 0, 20),
						Font = Enum.Font.Gotham,
						Text = string.format(fmt, default),
						TextColor3 = Color3.fromRGB(232, 232, 240),
						TextSize = 11,
						ClearTextOnFocus = false,
						ZIndex = 15,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 4) }),
							Creator("UIStroke", { Color = Color3.fromRGB(92, 92, 100), Transparency = 0.55, Thickness = 1 }),
						},
					}, Card)

					local Track = Creator("Frame", {
						BackgroundColor3 = Color3.fromRGB(76, 76, 84),
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 14, 1, -12),
						Size = UDim2.new(1, -28, 0, 4),
						ZIndex = 15,
						["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) },
					}, Card)

					local initRatio = (default - min) / (max - min)
					local Fill = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Accent"),
						Size = UDim2.new(initRatio, 0, 1, 0),
						ZIndex = 16,
						["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) },
					}, Track)

					local Thumb = Creator("Frame", {
						BackgroundColor3 = Color3.fromRGB(45, 45, 50),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(initRatio, 0, 0.5, 0),
						Size = UDim2.new(0, 14, 0, 14),
						ZIndex = 17,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
							Creator("UIStroke", { Color = Color3.fromRGB(98, 98, 108), Thickness = 1 }),
							Creator("Frame", {
								Name = "InnerDot",
								BackgroundColor3 = ThemeColor("Accent"),
								AnchorPoint = Vector2.new(0.5, 0.5),
								Position = UDim2.new(0.5, 0, 0.5, 0),
								Size = UDim2.new(0, 8, 0, 8),
								ZIndex = 18,
								["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) },
							}),
						},
					}, Track)

					OnAccentChanged(function(t)
						Fill.BackgroundColor3 = t.Accent
						local dot = Thumb:FindFirstChild("InnerDot")
						if dot then
							dot.BackgroundColor3 = t.Accent
						end
					end)

					local curVal = default
					local dragging = false
					local dragInput = nil

					local function SetValue(val, fireCb, animate)
						val = roundVal(math.clamp(tonumber(val) or min, min, max))
						curVal = val
						local r = (val - min) / (max - min)
						if animate then
							Tw.Play(Fill, { Size = UDim2.new(r, 0, 1, 0) }, 0.12)
							Tw.Play(Thumb, { Position = UDim2.new(r, 0, 0.5, 0) }, 0.12)
						else
							Fill.Size = UDim2.new(r, 0, 1, 0)
							Thumb.Position = UDim2.new(r, 0, 0.5, 0)
						end
						ValueBox.Text = string.format(fmt, val)
						if savekey and (not locked or F.HasKeyAccess()) then
							SaveSystem:ElementSave(savekey, val)
						end
						if fireCb ~= false then
							task.spawn(pcall, callback, val)
						end
					end

					local function SlideAt(x)
						local r = math.clamp((x - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1), 0, 1)
						SetValue(min + (max - min) * r, true, false)
					end

					local function StartSlide(inp)
						if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
							dragging = true
							dragInput = inp
							PageScroll.ScrollingEnabled = false
							SlideAt(inp.Position.X)
						end
					end

					Track.InputBegan:Connect(StartSlide)
					Thumb.InputBegan:Connect(StartSlide)
					Card.InputBegan:Connect(function(inp)
						if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
							if (inp.Position.Y - Card.AbsolutePosition.Y) >= (cardH - 24) then
								StartSlide(inp)
							end
						end
					end)

					UIS.InputChanged:Connect(function(inp)
						if not dragging then
							return
						end
						if inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
							SlideAt(inp.Position.X)
						end
					end)

					UIS.InputEnded:Connect(function(inp)
						if dragging and (inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
							dragging = false
							dragInput = nil
							PageScroll.ScrollingEnabled = true
						end
					end)

					ValueBox.FocusLost:Connect(function()
						local n = tonumber(ValueBox.Text)
						SetValue(n or curVal, true, true)
					end)

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Slider",
							Default = default,
							Set = function(v, fireCb)
								SetValue(v, fireCb, true)
							end,
							Get = function()
								return curVal
							end,
						})
					end

					SetValue(default, true, false)
					RegisterKeyLocked(Card, locked)

					return {
						Set = function(_, v)
							SetValue(v, true, true)
						end,
						SetValue = function(_, v)
							SetValue(v, true, true)
						end,
						Update = function(v)
							SetValue(v, true, true)
						end,
						Get = function()
							return curVal
						end,
						Frame = Card,
					}
				end

				-- ============================================================
				-- 5. TEXTBOX / INPUT (WinUI 3 Input Field with Focus Underline)
				-- ============================================================
				function Funcs:addTextbox(titleText, callback, adjustableTitle, savekey, cond, liteAllowed)
					local placeholder = nil
					local description = nil
					if type(titleText) == "table" then
						local cfg = titleText
						titleText = cfg.Title or cfg.Name or cfg.Text or "Input"
						placeholder = cfg.Placeholder or cfg.PlaceholderText
						description = cfg.Description or cfg.Desc
						callback = cfg.Callback or cfg.Function or callback
						adjustableTitle = cfg.Adjustable or cfg.AdjustableTitle or adjustableTitle
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						cond = cfg.Condition or cond
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(cond) then
						return dummyObj
					end
					callback = callback or function() end
					if savekey then
						SaveSystem:RegisterKey(savekey)
					end
					local savedText = savekey and SaveSystem:Get(savekey, "") or ""

					local descText, descH = Util.DescMetrics(description, Enum.Font.Gotham, 11, 195)
					local cardH = descH > 0 and math.max(54, 34 + descH) or 44

					local Card = CreateFluentCard(InnerSection, cardH, false)
					RegisterElement(Card, titleText)

					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = descH > 0 and UDim2.new(0, 14, 0, 9) or UDim2.new(0, 14, 0, 0),
						Size = descH > 0 and UDim2.new(1, -195, 0, 16) or UDim2.new(1, -195, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(titleText or "Input"),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					if descH > 0 then
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 14, 0, 27),
							Size = UDim2.new(1, -195, 0, descH),
							Font = Enum.Font.Gotham,
							Text = descText,
							TextColor3 = Color3.fromRGB(158, 158, 168),
							TextSize = 11,
							TextWrapped = true,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 15,
						}, Card)
					end

					local InputHolder = Creator("Frame", {
						BackgroundColor3 = Color3.fromRGB(58, 58, 65),
						BackgroundTransparency = 0.18,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.new(0, 162, 0, 28),
						ClipsDescendants = true,
						ZIndex = 15,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIStroke", {
								Color = Color3.fromRGB(95, 95, 105),
								Transparency = 0.50,
								Thickness = 1,
							}),
						},
					}, Card)

					local FocusLine = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Accent"),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, 0),
						Size = UDim2.new(1, 0, 0, 2),
						ZIndex = 17,
					}, InputHolder)
					OnAccentChanged(function(t)
						FocusLine.BackgroundColor3 = t.Accent
					end)

					local TextBox = Creator("TextBox", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 9, 0, 0),
						Size = UDim2.new(1, -18, 1, 0),
						Font = Enum.Font.Gotham,
						PlaceholderText = placeholder or "Type here...",
						PlaceholderColor3 = Color3.fromRGB(145, 145, 155),
						Text = tostring(savedText),
						TextColor3 = Color3.fromRGB(235, 235, 242),
						TextSize = 12,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ClearTextOnFocus = false,
						ZIndex = 16,
					}, InputHolder)

					TextBox.Focused:Connect(function()
						Tw.Play(FocusLine, { BackgroundTransparency = 0 }, 0.14)
					end)
					TextBox.FocusLost:Connect(function()
						Tw.Play(FocusLine, { BackgroundTransparency = 1 }, 0.18)
						if savekey then
							SaveSystem:ElementSave(savekey, TextBox.Text)
						end
						if TextBox.Text ~= "" then
							task.spawn(pcall, callback, TextBox.Text)
						end
					end)

					if savedText ~= "" then
						task.defer(function()
							pcall(callback, savedText)
						end)
					end

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Textbox",
							Default = "",
							Set = function(txt, fireCb)
								TextBox.Text = tostring(txt or "")
								if fireCb ~= false then
									pcall(callback, TextBox.Text)
								end
							end,
							Get = function()
								return TextBox.Text
							end,
						})
					end

					return {
						TextBox = TextBox,
						Frame = Card,
						SetText = function(_, txt)
							TextBox.Text = tostring(txt or "")
						end,
						SetValue = function(_, txt)
							TextBox.Text = tostring(txt or "")
						end,
						GetText = function()
							return TextBox.Text
						end,
					}
				end

				-- ============================================================
				-- 6. LABEL & PARAGRAPH (Fluent Content Cards)
				-- ============================================================
				function Funcs:addLabel(title_text, description_text, locked)
					if type(title_text) == "table" then
						local cfg = title_text
						title_text = cfg.Title or cfg.Name or cfg.Text or "Label"
						description_text = cfg.Description or cfg.Desc or cfg.Content or description_text
						locked = cfg.Locked or locked
					end

					local Card = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.32,
						Size = UDim2.new(1, -6, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						ZIndex = 14,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
							Creator("UIStroke", {
								Color = Color3.fromRGB(86, 86, 94),
								Transparency = 0.58,
								Thickness = 1,
							}),
							Creator("UIPadding", {
								PaddingTop = UDim.new(0, 10),
								PaddingBottom = UDim.new(0, 10),
								PaddingLeft = UDim.new(0, 14),
								PaddingRight = UDim.new(0, 14),
							}),
							Creator("UIListLayout", {
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(0, 4),
							}),
						},
					}, InnerSection)

					RegisterElement(Card, title_text)
					RegisterKeyLocked(Card, locked)

					local TitleLbl = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 1,
						Font = Enum.Font.GothamMedium,
						RichText = true,
						Text = tostring(title_text or ""),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					local hasDesc = (type(description_text) == "string" and description_text ~= "")
					local DescLbl = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 2,
						Font = Enum.Font.Gotham,
						RichText = true,
						Text = tostring(description_text or ""),
						TextColor3 = Color3.fromRGB(162, 162, 172),
						TextSize = 11,
						TextWrapped = true,
						Visible = hasDesc,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					return {
						RefreshTitle = function(_, newTitle)
							TitleLbl.Text = tostring(newTitle or "")
						end,
						RefreshDesc = function(_, newDesc)
							local str = tostring(newDesc or "")
							DescLbl.Text = str
							DescLbl.Visible = (str ~= "")
						end,
						SetTitle = function(_, newTitle)
							TitleLbl.Text = tostring(newTitle or "")
						end,
						SetContent = function(_, newDesc)
							local str = tostring(newDesc or "")
							DescLbl.Text = str
							DescLbl.Visible = (str ~= "")
						end,
						SetDesc = function(_, newDesc)
							local str = tostring(newDesc or "")
							DescLbl.Text = str
							DescLbl.Visible = (str ~= "")
						end,
						Instance = Card,
						Frame = Card,
					}
				end

				function Funcs:addParagraph(title, content)
					if type(title) == "table" then
						local cfg = title
						title = cfg.Title or cfg.Name or "Paragraph"
						content = cfg.Content or cfg.Text or cfg.Description or ""
					end
					return Funcs:addLabel(title or "Paragraph", content or "")
				end

				-- ============================================================
				-- 7. BUTTON GRID (Fluent 3-Column Action Grid)
				-- ============================================================
				function Funcs:addButtonGrid(title, buttons)
					buttons = type(buttons) == "table" and buttons or {}
					local rows = math.max(1, math.ceil(#buttons / 3))
					local headerOffset = (title and title ~= "") and 26 or 0
					local totalH = 10 + headerOffset + (rows * 28 + math.max(rows - 1, 0) * 5) + 10

					local Card = CreateFluentCard(InnerSection, totalH, false)
					RegisterElement(Card, title or "ButtonGrid")

					if title and title ~= "" then
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 14, 0, 8),
							Size = UDim2.new(1, -28, 0, 18),
							Font = Enum.Font.GothamMedium,
							Text = tostring(title),
							TextColor3 = Color3.fromRGB(238, 238, 244),
							TextSize = 12,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 15,
						}, Card)
					end

					for idx, btnData in ipairs(buttons) do
						local col = (idx - 1) % 3
						local row = math.floor((idx - 1) / 3)
						local isLocked = btnData.Locked == true

						local Btn = Creator("TextButton", {
							BackgroundColor3 = isLocked and Color3.fromRGB(38, 38, 43) or Color3.fromRGB(58, 58, 66),
							BackgroundTransparency = isLocked and 0.45 or 0.15,
							Position = UDim2.new(col / 3, col == 0 and 12 or 4, 0, 10 + headerOffset + row * 33),
							Size = UDim2.new(1 / 3, (col == 0 or col == 2) and -14 or -8, 0, 28),
							AutoButtonColor = false,
							Font = Enum.Font.GothamMedium,
							Text = tostring(btnData.Label or ("Button " .. idx)),
							TextColor3 = isLocked and Color3.fromRGB(140, 140, 150) or Color3.fromRGB(236, 236, 242),
							TextSize = 11,
							TextTruncate = Enum.TextTruncate.AtEnd,
							ZIndex = 15,
							["Children"] = {
								Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
								Creator("UIStroke", {
									Color = Color3.fromRGB(95, 95, 105),
									Transparency = 0.55,
									Thickness = 1,
								}),
							},
						}, Card)

						if isLocked then
							Btn.MouseButton1Click:Connect(function()
								if typeof(btnData.LockedCallback) == "function" then
									pcall(btnData.LockedCallback)
								else
									Library.Notification:Notify({
										Title = "Locked",
										Description = tostring(btnData.Label or "Feature") .. " is currently locked.",
									}, { Time = 2 })
								end
							end)
						else
							Btn.MouseEnter:Connect(function()
								Tw.Play(Btn, { BackgroundColor3 = Color3.fromRGB(70, 70, 80) }, 0.14)
							end)
							Btn.MouseLeave:Connect(function()
								Tw.Play(Btn, { BackgroundColor3 = Color3.fromRGB(58, 58, 66) }, 0.16)
							end)
							Btn.MouseButton1Click:Connect(function()
								CircleClick(Btn, Mouse.X, Mouse.Y)
								if typeof(btnData.Callback) == "function" then
									task.spawn(pcall, btnData.Callback)
								end
							end)
						end
					end

					return Card
				end

				-- ============================================================
				-- 8. KEYBIND (Fluent Shortcut Pill)
				-- ============================================================
				function Funcs:addKeybind(title, default, callback, savekey, cond, liteAllowed)
					if type(title) == "table" then
						local cfg = title
						title = cfg.Title or cfg.Name or cfg.Text or "Keybind"
						default = cfg.Default or cfg.Key or Enum.KeyCode.RightControl
						callback = cfg.Callback or cfg.Function or callback
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						cond = cfg.Condition or cond
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(cond) then
						return dummyObj
					end
					callback = callback or function() end
					if typeof(default) == "string" then
						default = Enum.KeyCode[default] or Enum.KeyCode.RightControl
					end
					default = default or Enum.KeyCode.RightControl

					local CurrentKey = default
					if savekey then
						SaveSystem:RegisterKey(savekey)
						local saved = SaveSystem:Get(savekey, nil)
						if typeof(saved) == "string" and Enum.KeyCode[saved] then
							CurrentKey = Enum.KeyCode[saved]
						elseif typeof(saved) == "EnumItem" then
							CurrentKey = saved
						end
					end

					local listening = false
					local Card = CreateFluentCard(InnerSection, 42, false)
					RegisterElement(Card, title)

					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 14, 0, 0),
						Size = UDim2.new(1, -115, 1, 0),
						Font = Enum.Font.GothamMedium,
						Text = tostring(title),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					local KeyBtn = Creator("TextButton", {
						BackgroundColor3 = Color3.fromRGB(58, 58, 65),
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.new(0, 88, 0, 26),
						Font = Enum.Font.Gotham,
						Text = CurrentKey.Name,
						TextColor3 = Color3.fromRGB(232, 232, 240),
						TextSize = 11,
						TextTruncate = Enum.TextTruncate.AtEnd,
						AutoButtonColor = false,
						ZIndex = 15,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIStroke", { Color = Color3.fromRGB(95, 95, 105), Transparency = 0.50, Thickness = 1 }),
						},
					}, Card)

					local function FormatKey(k)
						return typeof(k) == "EnumItem" and k.Name or tostring(k or "None")
					end

					local function UpdateKey(newKey, fireCb)
						CurrentKey = newKey
						KeyBtn.Text = FormatKey(newKey)
						if savekey then
							SaveSystem:ElementSave(savekey, FormatKey(newKey))
						end
						if fireCb ~= false then
							task.spawn(pcall, callback, newKey)
						end
					end

					KeyBtn.MouseButton1Click:Connect(function()
						if listening then
							return
						end
						listening = true
						KeyBtn.Text = "..."
						local conn
						conn = UIS.InputBegan:Connect(function(inp)
							if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode ~= Enum.KeyCode.Unknown then
								if conn then
									conn:Disconnect()
									conn = nil
								end
								listening = false
								UpdateKey(inp.KeyCode, true)
							elseif inp.UserInputType == Enum.UserInputType.MouseButton2 or inp.UserInputType == Enum.UserInputType.MouseButton3 then
								if conn then
									conn:Disconnect()
									conn = nil
								end
								listening = false
								UpdateKey(inp.UserInputType, true)
							end
						end)
						task.delay(6, function()
							if listening then
								if conn then
									conn:Disconnect()
									conn = nil
								end
								listening = false
								KeyBtn.Text = FormatKey(CurrentKey)
							end
						end)
					end)

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Keybind",
							Default = default.Name,
							Set = function(val, fireCb)
								local k = (typeof(val) == "string" and Enum.KeyCode[val]) or (typeof(val) == "EnumItem" and val)
								if k then
									UpdateKey(k, fireCb)
								end
							end,
							Get = function()
								return FormatKey(CurrentKey)
							end,
						})
					end

					return {
						Set = function(_, key)
							local k = (typeof(key) == "string" and Enum.KeyCode[key]) or (typeof(key) == "EnumItem" and key)
							if k then
								UpdateKey(k, true)
							end
						end,
						Get = function()
							return CurrentKey
						end,
						Instance = Card,
						Frame = Card,
					}
				end

				-- ============================================================
				-- 9. LINE / DIVIDER
				-- ============================================================
				function Funcs:addLine()
					return Creator("Frame", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -6, 0, 8),
						ZIndex = 14,
						["Children"] = {
							Creator("Frame", {
								BackgroundColor3 = Color3.fromRGB(82, 82, 92),
								BackgroundTransparency = 0.55,
								BorderSizePixel = 0,
								AnchorPoint = Vector2.new(0.5, 0.5),
								Position = UDim2.new(0.5, 0, 0.5, 0),
								Size = UDim2.new(1, -8, 0, 1),
							}),
						},
					}, InnerSection)
				end

				-- ============================================================
				-- 10. COLOR PICKER (Expandable Fluent HSV Picker)
				-- ============================================================
				function Funcs:addColorPicker(title, default, callback, savekey, cond, liteAllowed)
					if type(title) == "table" then
						local cfg = title
						title = cfg.Title or cfg.Name or cfg.Text or "Color Picker"
						default = cfg.Default or cfg.Color or cfg.Value or ThemeColor("Accent")
						callback = cfg.Callback or cfg.Function or callback
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						cond = cfg.Condition or cond
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(cond) then
						return dummyObj
					end
					callback = callback or function() end
					default = F.HexToColor(default, ThemeColor("Accent"))

					local CurrentColor = default
					local CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
					local UpdateUI

					if savekey then
						SaveSystem:RegisterKey(savekey)
						SaveSystem:RegisterControl(savekey, {
							Save = function()
								return F.ColorToHex(CurrentColor)
							end,
							Load = function(val)
								CurrentColor = F.HexToColor(val, CurrentColor)
								CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
								if UpdateUI then
									UpdateUI(true)
								end
							end,
							Reset = function()
								CurrentColor = default
								CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
								if UpdateUI then
									UpdateUI(true)
								end
							end,
						})
						local saved = SaveSystem:Get(savekey, nil)
						if saved then
							CurrentColor = F.HexToColor(saved, CurrentColor)
							CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
						end
					end

					local isOpen = false
					local draggingSV = false
					local draggingHue = false

					local Card = CreateFluentCard(InnerSection, 42, false)
					Card.ClipsDescendants = true
					RegisterElement(Card, title)

					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 14, 0, 0),
						Size = UDim2.new(1, -110, 0, 42),
						Font = Enum.Font.GothamMedium,
						Text = tostring(title or "Color Picker"),
						TextColor3 = Color3.fromRGB(240, 240, 245),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 15,
					}, Card)

					local Chip = Creator("TextButton", {
						BackgroundColor3 = CurrentColor,
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -12, 0, 9),
						Size = UDim2.new(0, 76, 0, 24),
						AutoButtonColor = false,
						Text = "",
						ZIndex = 16,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIStroke", { Color = Color3.fromRGB(95, 95, 105), Transparency = 0.40, Thickness = 1 }),
						},
					}, Card)

					local HexBadge = Creator("TextLabel", {
						BackgroundColor3 = Color3.fromRGB(20, 20, 24),
						BackgroundTransparency = 0.42,
						Size = UDim2.new(1, 0, 1, 0),
						Font = Enum.Font.Code,
						Text = F.ColorToHex(CurrentColor),
						TextColor3 = Color3.fromRGB(245, 245, 250),
						TextSize = 10,
						ZIndex = 17,
						["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 5) }) },
					}, Chip)

					local Editor = Creator("Frame", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 14, 0, 46),
						Size = UDim2.new(1, -28, 0, 122),
						ZIndex = 15,
					}, Card)

					local SVBox = Creator("Frame", {
						BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1),
						Size = UDim2.new(1, -30, 0, 90),
						ClipsDescendants = true,
						ZIndex = 16,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("Frame", {
								BackgroundColor3 = Color3.fromRGB(255, 255, 255),
								Size = UDim2.new(1, 0, 1, 0),
								ZIndex = 17,
								["Children"] = {
									Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
									Creator("UIGradient", {
										Transparency = NumberSequence.new({
											NumberSequenceKeypoint.new(0, 0),
											NumberSequenceKeypoint.new(1, 1),
										}),
									}),
								},
							}),
							Creator("Frame", {
								BackgroundColor3 = Color3.fromRGB(0, 0, 0),
								Size = UDim2.new(1, 0, 1, 0),
								ZIndex = 18,
								["Children"] = {
									Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
									Creator("UIGradient", {
										Rotation = 90,
										Transparency = NumberSequence.new({
											NumberSequenceKeypoint.new(0, 1),
											NumberSequenceKeypoint.new(1, 0),
										}),
									}),
								},
							}),
						},
					}, Editor)

					local PickerDot = Creator("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0),
						Size = UDim2.new(0, 10, 0, 10),
						ZIndex = 19,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
							Creator("UIStroke", { Color = Color3.fromRGB(20, 20, 24), Thickness = 1.5 }),
						},
					}, SVBox)

					local HueBar = Creator("Frame", {
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, 0, 0, 0),
						Size = UDim2.new(0, 20, 0, 90),
						ClipsDescendants = true,
						ZIndex = 16,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIGradient", {
								Rotation = 90,
								Color = ColorSequence.new({
									ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
									ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
									ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
									ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
									ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
									ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
									ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
								}),
							}),
						},
					}, Editor)

					local HueCursor = Creator("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						BackgroundColor3 = Color3.fromRGB(255, 255, 255),
						Position = UDim2.new(0.5, 0, CurrentHue, 0),
						Size = UDim2.new(1, 0, 0, 3),
						ZIndex = 18,
					}, HueBar)

					local RgbLabel = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 0, 0, 98),
						Size = UDim2.new(1, -80, 0, 20),
						Font = Enum.Font.Code,
						Text = string.format("RGB: %d, %d, %d", math.floor(CurrentColor.R * 255), math.floor(CurrentColor.G * 255), math.floor(CurrentColor.B * 255)),
						TextColor3 = Color3.fromRGB(175, 175, 185),
						TextSize = 11,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 16,
					}, Editor)

					local CopyHexBtn = Creator("TextButton", {
						BackgroundColor3 = Color3.fromRGB(58, 58, 66),
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, 0, 0, 98),
						Size = UDim2.new(0, 72, 0, 20),
						Font = Enum.Font.GothamMedium,
						Text = "Copy Hex",
						TextColor3 = Color3.fromRGB(232, 232, 240),
						TextSize = 10,
						AutoButtonColor = false,
						ZIndex = 16,
						["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 4) }) },
					}, Editor)

					UpdateUI = function(doCallback)
						CurrentColor = Color3.fromHSV(CurrentHue, CurrentSat, CurrentVal)
						local hex = F.ColorToHex(CurrentColor)
						Chip.BackgroundColor3 = CurrentColor
						HexBadge.Text = hex
						SVBox.BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1)
						PickerDot.Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0)
						HueCursor.Position = UDim2.new(0.5, 0, CurrentHue, 0)
						RgbLabel.Text = string.format("RGB: %d, %d, %d", math.floor(CurrentColor.R * 255), math.floor(CurrentColor.G * 255), math.floor(CurrentColor.B * 255))
						if savekey then
							SaveSystem:ElementSave(savekey, hex)
						end
						if doCallback ~= false then
							task.spawn(pcall, callback, CurrentColor, hex, {
								R = math.floor(CurrentColor.R * 255),
								G = math.floor(CurrentColor.G * 255),
								B = math.floor(CurrentColor.B * 255),
							})
						end
					end

					Chip.MouseButton1Click:Connect(function()
						isOpen = not isOpen
						Tw.Play(Card, { Size = UDim2.new(1, -6, 0, isOpen and 176 or 42) }, 0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
					end)

					CopyHexBtn.MouseButton1Click:Connect(function()
						local hex = F.ColorToHex(CurrentColor)
						pcall(function()
							local clip = setclipboard or toclipboard
							if clip then
								clip(hex)
								Library.Notification:Notify({ Title = "Color Picker", Description = hex .. " copied to clipboard." }, { Time = 2 })
							end
						end)
					end)

					local function UpdateSV(inp)
						local pos = SVBox.AbsolutePosition
						local sz = SVBox.AbsoluteSize
						CurrentSat = math.clamp((inp.Position.X - pos.X) / math.max(sz.X, 1), 0, 1)
						CurrentVal = 1 - math.clamp((inp.Position.Y - pos.Y) / math.max(sz.Y, 1), 0, 1)
						UpdateUI(true)
					end

					local function UpdateH(inp)
						local pos = HueBar.AbsolutePosition
						local sz = HueBar.AbsoluteSize
						CurrentHue = math.clamp((inp.Position.Y - pos.Y) / math.max(sz.Y, 1), 0, 1)
						UpdateUI(true)
					end

					SVBox.InputBegan:Connect(function(inp)
						if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
							draggingSV = true
							PageScroll.ScrollingEnabled = false
							UpdateSV(inp)
						end
					end)
					HueBar.InputBegan:Connect(function(inp)
						if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
							draggingHue = true
							PageScroll.ScrollingEnabled = false
							UpdateH(inp)
						end
					end)
					UIS.InputChanged:Connect(function(inp)
						if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
							if draggingSV then
								UpdateSV(inp)
							elseif draggingHue then
								UpdateH(inp)
							end
						end
					end)
					UIS.InputEnded:Connect(function(inp)
						if (draggingSV or draggingHue) and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
							draggingSV = false
							draggingHue = false
							PageScroll.ScrollingEnabled = true
						end
					end)

					UpdateUI(false)

					return {
						Set = function(_, col)
							CurrentColor = F.HexToColor(col, ThemeColor("Accent"))
							CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
							UpdateUI(true)
						end,
						SetValueRGB = function(_, col)
							CurrentColor = F.HexToColor(col, ThemeColor("Accent"))
							CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
							UpdateUI(true)
						end,
						Get = function()
							return CurrentColor
						end,
						GetValue = function()
							return CurrentColor
						end,
						GetHex = function()
							return F.ColorToHex(CurrentColor)
						end,
						Instance = Card,
						Frame = Card,
					}
				end

				-- Full PascalCase & camelCase Method Aliases
				Funcs.AddButton = Funcs.addButton
				Funcs.AddToggle = Funcs.addToggle
				Funcs.AddSlider = Funcs.addSlider
				Funcs.AddDropdown = Funcs.addDropdown
				Funcs.AddMultiDropdown = Funcs.addMultiDropdown
				Funcs.AddTextBox = Funcs.addTextbox
				Funcs.AddTextbox = Funcs.addTextbox
				Funcs.AddInput = Funcs.addTextbox
				Funcs.addInput = Funcs.addTextbox
				Funcs.AddLabel = Funcs.addLabel
				Funcs.AddParagraph = Funcs.addParagraph
				Funcs.AddButtonGrid = Funcs.addButtonGrid
				Funcs.AddKeybind = Funcs.addKeybind
				Funcs.AddLine = Funcs.addLine
				Funcs.AddDivider = Funcs.addLine
				Funcs.addDivider = Funcs.addLine
				Funcs.AddColorPicker = Funcs.addColorPicker
				Funcs.AddColorpicker = Funcs.addColorPicker
				Funcs.InnerSection = InnerSection
				Funcs.Section = SectionBox

				return Funcs
			end

			Menus.AddMenu = Menus.addMenu

			if directMenuName then
				return Menus:addMenu(directMenuName)
			end
			return Menus
		end

		Section.AddSection = Section.addSection

		function Section:addSubTab(name, subCondition)
			if type(name) == "table" then
				name = name.Title or name.Name or "SubTab"
			end
			local sec = self:addSection(subCondition)
			return sec:addMenu(name or "", subCondition)
		end
		Section.AddSubTab = Section.addSubTab

		-- Direct Tab:AddToggle / Tab:addToggle shortcuts (Clean Fluent flat layout without extra header)
		local defaultMenu = nil
		local function GetDefaultMenu()
			if not defaultMenu then
				defaultMenu = Section:addSection():addMenu("_default")
			end
			return defaultMenu
		end

		function Section:addButton(...) return GetDefaultMenu():addButton(...) end
		function Section:addToggle(...) return GetDefaultMenu():addToggle(...) end
		function Section:addSlider(...) return GetDefaultMenu():addSlider(...) end
		function Section:addDropdown(...) return GetDefaultMenu():addDropdown(...) end
		function Section:addMultiDropdown(...) return GetDefaultMenu():addMultiDropdown(...) end
		function Section:addTextbox(...) return GetDefaultMenu():addTextbox(...) end
		function Section:addInput(...) return GetDefaultMenu():addTextbox(...) end
		function Section:addLabel(...) return GetDefaultMenu():addLabel(...) end
		function Section:addParagraph(...) return GetDefaultMenu():addParagraph(...) end
		function Section:addButtonGrid(...) return GetDefaultMenu():addButtonGrid(...) end
		function Section:addKeybind(...) return GetDefaultMenu():addKeybind(...) end
		function Section:addLine(...) return GetDefaultMenu():addLine(...) end
		function Section:addDivider(...) return GetDefaultMenu():addLine(...) end
		function Section:addColorPicker(...) return GetDefaultMenu():addColorPicker(...) end

		Section.AddButton = Section.addButton
		Section.AddToggle = Section.addToggle
		Section.AddSlider = Section.addSlider
		Section.AddDropdown = Section.addDropdown
		Section.AddMultiDropdown = Section.addMultiDropdown
		Section.AddTextBox = Section.addTextbox
		Section.AddTextbox = Section.addTextbox
		Section.AddInput = Section.addTextbox
		Section.AddLabel = Section.addLabel
		Section.AddParagraph = Section.addParagraph
		Section.AddButtonGrid = Section.addButtonGrid
		Section.AddKeybind = Section.addKeybind
		Section.AddLine = Section.addLine
		Section.AddDivider = Section.addLine
		Section.AddColorPicker = Section.addColorPicker
		Section.AddColorpicker = Section.addColorPicker

		return Section
	end

	Tabs.addTab = Tabs.AddTab

	-- Auto-close & smooth presentation
	local function ShouldAutoCloseUI()
		if typeof(getgenv) == "function" then
			local g = getgenv()
			if g and g.AutoCloseUI ~= nil then
				return g.AutoCloseUI == true
			end
		end
		if _G and _G.AutoCloseUI ~= nil then
			return _G.AutoCloseUI == true
		end
		if config and config.AutoCloseUI ~= nil then
			return config.AutoCloseUI == true
		end
		return false
	end

	if ShouldAutoCloseUI() then
		uiVisible = false
		Body.Visible = false
	else
		uiVisible = true
		Body.Visible = true
		MainUIScale.Scale = UIScaleDefault * 0.96
		Body.BackgroundTransparency = math.min(1, defaultTransparency + 0.25)
		Tw.Play(MainUIScale, { Scale = UIScaleDefault }, 0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		Tw.Play(Body, { BackgroundTransparency = defaultTransparency }, 0.20, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	end

	task.defer(function()
		pcall(F.SyncKeyAccess)
	end)

	Tabs.IsDeveloper = F.IsDeveloperBuild
	Tabs.IsPremium = F.HasKeyAccess
	Tabs.SyncKeyAccess = F.SyncKeyAccess
	Tabs.ToggleUI = ToggleUIVisible
	Tabs.Favorites = FavoritesAPI
	Tabs.SelectTab = function(_, idx)
		local entry = TabRegistry[idx or 1]
		if entry then
			F.ActivateTab(entry, false)
		end
	end
	Tabs.Destroy = function()
		Library:DestroyGui()
	end
	Tabs.Notify = function(_, notifCfg, extra)
		return Library.Notification:Notify(notifCfg, extra)
	end
	Tabs.notify = Tabs.Notify

	return Tabs
end

Library.CreateWindow = Library.CreateWindow
Library.createWindow = Library.CreateWindow
Library.DestroyGui = Library.DestroyGui
Library.destroyGui = Library.DestroyGui

return Library
