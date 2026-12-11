--!optimize 1
if not game and game.GetService and game:GetService("RunService") or game.ClassName ~= "DataModel" or (typeof and typeof(game.Players) ~= "Instance") or not (getmetatable and setmetatable and type and pcall and rawget and rawset) then
	repeat
		task.wait()
		warn("stop skidding - flazhy")
	until false
end
local Library, UISettings, Modules = {}, {}, {}
Library.Notification = {}; Modules.Notify = Library.Notification

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	pcall(function() LocalPlayer = Players:GetPropertyChangedSignal("LocalPlayer"):Wait() end)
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
	LocalPlayer = LocalPlayer,
	Mouse = Mouse,
}
Modules.ENV = (getgenv and getgenv()) or _G
Modules.CoreGui = CoreGui

local Notification = Modules.Notify
local TweenInfo, _ENV = TweenInfo.new, Modules.ENV
Library._CurrentGui = nil
Modules.Save = {
	FolderName = "Yellow Hub",
	LegacyFolderName = "Quantum Onyx Hub",
	Settings = {},
	_Keys = {},
	RegisteredControls = {},
	ActiveProfile = "[Auto]",
}
local SaveSystem = Modules.Save
function SaveSystem:RegisterKey(key) self._Keys[key] = true end

function SaveSystem:RegisterControl(key, controlData)
	if not key then return end
	self._Keys[key] = true
	self.RegisteredControls[key] = controlData
end

function SaveSystem:PruneStaleKeys()
	if not next(self._Keys) then return end
	local changed = false
	for k in pairs(self.Settings) do
		if k:sub(1, 1) ~= "_" and not self._Keys[k] then self.Settings[k] = nil; changed = true end
	end
	local slots = self:Get("_saveSlots", {}); local slotChanged = false
	for _, v in ipairs(slots) do
		if v.data then
			for k in pairs(v.data) do
				if not self._Keys[k] then v.data[k] = nil; slotChanged = true end
			end
		end
	end
	if changed then self:Save() end
	if slotChanged then self:Save("_saveSlots", slots) end
end

JsonEncode = function(t) return HttpService:JSONEncode(t) end
JsonDecode = function(s) return HttpService:JSONDecode(s) end
local _fileName = nil

function SaveSystem:GetPlayerName()
	local lp = LocalPlayer or (Players and Players.LocalPlayer)
	if not lp then pcall(function() lp = game:GetService("Players").LocalPlayer end) end
	local name = lp and lp.Name
	if not name or name == "" then
		name = "User_" .. tostring(lp and lp.UserId or "0")
	end
	return name:gsub("[^%w]", "")
end

function SaveSystem:GetGameId()
	local gid = 0
	pcall(function() gid = game.GameId end)
	if not gid or gid == 0 then
		pcall(function() gid = game.PlaceId end)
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
		local ok, name = pcall(function()
			return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
		end)
		local gameName = (ok and name) and name:gsub("[^%w%s]", ""):gsub("%s+", "_") or gameId
		_fileName = playerName .. "-" .. gameName .. "-" .. gameId .. ".json"
	end
	return _fileName
end

function SaveSystem:Save(key, value)
	if key ~= nil then self.Settings[key] = value end
	if not isfolder(self.FolderName) then pcall(makefolder, self.FolderName) end
	pcall(writefile, self.FolderName .. "/" .. self:GetFileName(), JsonEncode(self.Settings))
end

function SaveSystem:Load()
	if not isfolder(self.FolderName) then pcall(makefolder, self.FolderName) end
	local primaryPath = self.FolderName .. "/" .. self:GetFileName()
	local ok, content = pcall(readfile, primaryPath)
	if not ok or not content then
		local pName = self:GetPlayerName()
		local gId = self:GetGameId()
		local legacyPaths = {
			self.LegacyFolderName .. "/" .. self:GetFileName(),
			self.LegacyFolderName .. "/" .. pName .. "-" .. gId .. ".json",
			self.LegacyFolderName .. "/" .. pName .. ".json",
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
		pcall(function() decoded = JsonDecode(content) end)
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
	return val ~= nil and val or default
end

function SaveSystem:GetSnapshot()
	local snapshot = {}
	for k, v in pairs(self.Settings) do
		if k:sub(1, 1) ~= "_" and self._Keys[k] then
			snapshot[k] = v
		end
	end
	for k, control in pairs(self.RegisteredControls) do
		if snapshot[k] == nil and control.Get then
			local ok, val = pcall(control.Get)
			if ok and val ~= nil then snapshot[k] = val end
		end
	end
	return snapshot
end

function SaveSystem:ApplySnapshot(data, fireCallbacks)
	if type(data) ~= "table" then return false end
	fireCallbacks = fireCallbacks ~= false
	for k, v in pairs(data) do
		if k:sub(1, 1) ~= "_" then
			self.Settings[k] = v
			local control = self.RegisteredControls[k]
			if control and control.Set then
				pcall(control.Set, v, fireCallbacks)
			end
		end
	end
	self:Save()
	return true
end

function SaveSystem:ResetToDefaults(fireCallbacks)
	fireCallbacks = fireCallbacks ~= false
	for k, control in pairs(self.RegisteredControls) do
		if control and control.Default ~= nil and control.Set then
			self.Settings[k] = control.Default
			pcall(control.Set, control.Default, fireCallbacks)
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
	if not auto then return end
	self:Save(key, value)
	local slots = self:Get("_saveSlots", {})
	local autoIdx = nil
	for i, s in ipairs(slots) do
		if s.name == "[Auto]" then autoIdx = i; break end
	end
	local snapshot = self:GetSnapshot()
	if autoIdx then
		slots[autoIdx].data = snapshot
		slots[autoIdx].updated = os.date("%Y-%m-%d %H:%M")
	else
		table.insert(slots, 1, { name = "[Auto]", data = snapshot, created = os.date("%Y-%m-%d %H:%M"), updated = os.date("%Y-%m-%d %H:%M") })
	end
	self:Save("_saveSlots", slots)
end

function SaveSystem:ClearAll()
	self.Settings = {}
	if isfolder(self.FolderName) then
		pcall(writefile, self.FolderName .. "/" .. self:GetFileName(), "{}")
	end
end
SaveSystem.Set = SaveSystem.ElementSave
SaveSystem.set = SaveSystem.ElementSave
Library.SaveSystem = SaveSystem
Library.Modules = Modules

Modules.Util, Modules.Tween, Modules.Media, Modules.Theme, Modules.UI = {}, {}, {}, {}, {}
local Util, Tw, Media, ThemeMod = Modules.Util, Modules.Tween, Modules.Media, Modules.Theme

function Util.Set(inst, k, v) inst[k] = v end
function Util.Protect(GUI)
	if _ENV.HIDEUI then GUI.Parent = _ENV.HIDEUI
	elseif gethui then GUI.Parent = gethui()
	elseif syn and syn.protect_gui then pcall(syn.protect_gui, GUI); GUI.Parent = CoreGui
	else GUI.Parent = CoreGui end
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
				if child then child.Parent = instance end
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
	-- Include visible Frame controls as well as visible buttons in the menu borders.
	local isMenuRow = instance:IsA("GuiObject") and instance.Parent
		and instance.Parent.Name == "InnerSection" and instance.BackgroundTransparency < 1
	local isVisibleButton = instance:IsA("GuiButton") and instance.BackgroundTransparency < 1
		and instance.Name ~= "ColorPreviewChip" and not instance.Name:match("^Preset_")
	if (isVisibleButton or isMenuRow) and not instance:FindFirstChildOfClass("UIStroke") then
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(245, 220, 48)
		stroke.Name = "SurfaceBorder"
		stroke.Thickness = 1
		stroke.Transparency = 0.15
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = instance
	end
	return instance
end
function Util.GuiCenterLocal(gui, root, scale)
	scale = (scale and scale ~= 0) and scale or 1
	local parentAbs = (root and root.AbsolutePosition) or Vector2.zero
	local center = gui.AbsolutePosition + (gui.AbsoluteSize * 0.5)
	return (center.X - parentAbs.X) / scale, (center.Y - parentAbs.Y) / scale
end
function Util.PinAbsToOffset(gui, root, scale)
	scale = (scale and scale ~= 0) and scale or 1
	local pAbs = (root and root.AbsolutePosition) or Vector2.zero
	local abs = gui.AbsolutePosition
	gui.Position = UDim2.fromOffset((abs.X - pAbs.X) / scale, (abs.Y - pAbs.Y) / scale)
	return gui.Position
end
Util._SmoothDragStop = setmetatable({}, { __mode = "k" })
function Util.StopSmoothDrag(body)
	local stopFn = body and Util._SmoothDragStop[body]
	if stopFn then stopFn() end
end
function Util.MakeDraggable(topBar, body)
	local isDragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil
	local targetPos = nil
	local moved = false
	local changedConn = nil
	local stepConn = nil
	local isMobile = (UIS.TouchEnabled and not UIS.KeyboardEnabled)
	local dragThreshold = isMobile and 8 or 4

	local function StopSmoothLoop()
		targetPos = nil
		if stepConn then
			stepConn:Disconnect()
			stepConn = nil
		end
	end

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

	if body then
		Util._SmoothDragStop[body] = function()
			StopDrag()
			StopSmoothLoop()
		end
	end

	local function EnsureSmoothLoop()
		if stepConn then return end
		stepConn = RunService.RenderStepped:Connect(function(dt)
			if not body or not body.Parent or not targetPos then
				StopSmoothLoop()
				return
			end
			local cur = body.Position
			local alpha = 1 - math.exp(-26 * math.min(dt, 0.05))
			local nx = cur.X.Offset + (targetPos.X.Offset - cur.X.Offset) * alpha
			local ny = cur.Y.Offset + (targetPos.Y.Offset - cur.Y.Offset) * alpha
			if math.abs(targetPos.X.Offset - nx) < 0.25 and math.abs(targetPos.Y.Offset - ny) < 0.25 then
				body.Position = targetPos
				if not isDragging then
					StopSmoothLoop()
				end
			else
				body.Position = UDim2.new(targetPos.X.Scale, nx, targetPos.Y.Scale, ny)
			end
		end)
	end

	local function StartDrag(input)
		if isDragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if not body or not body.Parent then return end

		isDragging = true
		dragInput = input
		dragStart = Vector2.new(input.Position.X, input.Position.Y)
		startPos = targetPos or body.Position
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
		if not elem or not elem:IsA("GuiObject") then return end
		if elem:IsA("TextButton") or elem:IsA("ImageButton") or elem:IsA("TextBox") then return end
		elem.InputBegan:Connect(StartDrag)
	end

	if topBar then
		BindElement(topBar)
		for _, child in ipairs(topBar:GetChildren()) do
			BindElement(child)
		end
		topBar.ChildAdded:Connect(BindElement)
	elseif body then
		body.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local scale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1
				local relY = input.Position.Y - body.AbsolutePosition.Y
				if relY >= 0 and relY <= (34 * scale) then
					StartDrag(input)
				end
			end
		end)
	end

	UIS.InputChanged:Connect(function(input)
		if not isDragging or not body or not body.Parent or not dragStart or not startPos then return end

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
				dragStart = curPos
				startPos = body.Position
				delta = Vector2.zero
			end
			if moved then
				targetPos = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
				EnsureSmoothLoop()
			end
		end
	end)

	UIS.InputEnded:Connect(function(input)
		if not isDragging then return end
		if input == dragInput
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			StopDrag()
		end
	end)

	if UIS.WindowFocusReleased then
		pcall(function()
			UIS.WindowFocusReleased:Connect(function()
				StopDrag()
				StopSmoothLoop()
			end)
		end)
	end
end
function Util.BindHover(btn, enterProps, leaveProps, enterStroke, leaveStroke, stroke)
	btn.MouseEnter:Connect(function()
		Tw.Play(btn, enterProps, 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		if stroke and enterStroke then Tw.Play(stroke, enterStroke, 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out) end
	end)
	btn.MouseLeave:Connect(function()
		Tw.Play(btn, leaveProps, 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		if stroke and leaveStroke then Tw.Play(stroke, leaveStroke, 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out) end
	end)
end
function Util.Trim(text)
	if type(text) ~= "string" then return "" end
	return text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("[ \t]+", " "):gsub("\n[ \t]+", "\n"):gsub("[ \t]+\n", "\n")
end
local _TextSizeCache = {}
function Util.TextHeight(text, font, size, width)
	if not text or text == "" then return 0 end
	font = font or Enum.Font.Gotham
	size = size or 11
	width = width or 150
	local fontName = (typeof(font) == "EnumItem" and font.Name) or tostring(font)
	local cacheKey = tostring(text) .. "\0" .. fontName .. "\0" .. tostring(size) .. "\0" .. tostring(width)
	local cached = _TextSizeCache[cacheKey]
	if cached then return cached end

	local clean = tostring(text):gsub("<[^>]->", "")
	local count = 0
	for _ in clean:gmatch("\n") do count = count + 1 end
	local h = TextService:GetTextSize(clean, size, font, Vector2.new(width, 1e4)).Y
	local result = h + (count * 4) + 2
	_TextSizeCache[cacheKey] = result
	return result
end
function Util.WrapText(text, font, size, width)
	if type(text) ~= "string" or text == "" then return "" end
	return text
end
function Util.DescMetrics(description, font, size, width)
	font = font or Enum.Font.Gotham
	size = size or 11
	width = width or 150
	if typeof(description) ~= "string" or description == "" then return "", 0 end
	local h = Util.TextHeight(description, font, size, width)
	return description, math.max(h, 14)
end

local ActiveTweens = setmetatable({}, { __mode = "k" })

function Tw.Info(duration, style, direction, repeatCount, reverses, delayTime)
	return TweenInfo(duration, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out, repeatCount or 0, reverses or false, delayTime or 0)
end

function Tw.Play(target, properties, durationOrInfo, style, direction, complete)
	if not target then return nil end
	local targetMap = ActiveTweens[target]
	if not targetMap then
		targetMap = {}
		ActiveTweens[target] = targetMap
	end
	for propName in pairs(properties) do
		local running = targetMap[propName]
		if running then
			pcall(function() running:Cancel() end)
			targetMap[propName] = nil
		end
	end
	if typeof(durationOrInfo) == "number" and durationOrInfo == 0 then
		for k, v in pairs(properties) do pcall(Util.Set, target, k, v) end
		if typeof(complete) == "function" then complete() end
		return nil
	end
	local info = typeof(durationOrInfo) == "TweenInfo" and durationOrInfo or Tw.Info(durationOrInfo or 0.25, style, direction)
	local tween = TweenService:Create(target, info, properties)
	for propName in pairs(properties) do
		targetMap[propName] = tween
	end
	local conn
	conn = tween.Completed:Connect(function(state)
		if conn then conn:Disconnect() conn = nil end
		if targetMap then
			for propName, activeTw in pairs(targetMap) do
				if activeTw == tween then targetMap[propName] = nil end
			end
		end
		if state == Enum.PlaybackState.Completed and typeof(complete) == "function" then
			complete()
		end
	end)
	tween:Play()
	return tween
end
function Tw.Group()
	local list = {}
	return {
		Play = function(_, target, properties, durationOrInfo, style, direction, complete)
			local tw = Tw.Play(target, properties, durationOrInfo, style, direction, complete)
			if tw then list[#list + 1] = tw end
			return tw
		end,
		Cancel = function()
			for i = 1, #list do local tw = list[i]; if tw then pcall(function() tw:Cancel() end) end end
			table.clear(list)
		end,
	}
end

function Media.PathToAsset(path)
	if type(path) ~= "string" or path == "" then return nil end
	local trimmed = path:gsub("^%s+", ""):gsub("%s+$", "")
	if trimmed == "" then return nil end
	if trimmed:match("^%d+$") then
		return "rbxassetid://" .. trimmed
	end
	if trimmed:find("^rbxassetid://") or trimmed:find("^rbxasset://") or trimmed:find("^http://") or trimmed:find("^https://") then
		return trimmed
	end
	local customAssetFn = getcustomasset or (getgenv and getgenv().getcustomasset) or getsynasset or (getgenv and getgenv().getsynasset)
	if customAssetFn then
		local ok, asset = pcall(customAssetFn, trimmed)
		if ok and type(asset) == "string" and asset ~= "" then return asset end
		if SaveSystem and SaveSystem.FolderName then
			local folderPath1 = SaveSystem.FolderName .. "/" .. trimmed
			ok, asset = pcall(customAssetFn, folderPath1)
			if ok and type(asset) == "string" and asset ~= "" then return asset end

			local folderPath2 = SaveSystem.FolderName .. "\\" .. trimmed
			ok, asset = pcall(customAssetFn, folderPath2)
			if ok and type(asset) == "string" and asset ~= "" then return asset end
			if SaveSystem.LegacyFolderName then
				ok, asset = pcall(customAssetFn, SaveSystem.LegacyFolderName .. "/" .. trimmed)
				if ok and type(asset) == "string" and asset ~= "" then return asset end
			end
		end
		ok, asset = pcall(function() return customAssetFn(trimmed, true) end)
		if ok and type(asset) == "string" and asset ~= "" then return asset end
	end

	return trimmed
end

function Media.ListImages(folder)
	local images = {}
	if not (isfolder and listfiles and isfolder(folder)) then return images end
	local ok, files = pcall(listfiles, folder)
	if not ok or not files then return images end
	for _, path in ipairs(files) do
		local lower = string.lower(path)
		if lower:find("%.png") or lower:find("%.jpe?g") or lower:find("%.webp") or lower:find("%.gif") or lower:find("%.bmp") then
			table.insert(images, path)
		end
	end
	if folder == SaveSystem.FolderName and SaveSystem.LegacyFolderName then
		for _, path in ipairs(Media.ListImages(SaveSystem.LegacyFolderName)) do images[#images + 1] = path end
	end
	table.sort(images)
	return images
end

function Media.ListVideos(folder)
	local videos = {}
	if not (isfolder and listfiles and isfolder(folder)) then return videos end
	local ok, files = pcall(listfiles, folder)
	if not ok or not files then return videos end
	for _, path in ipairs(files) do
		local lower = string.lower(path)
		if lower:find("%.webm") or lower:find("%.mp4") or lower:find("%.mov") or lower:find("%.mkv") or lower:find("%.avi") then
			table.insert(videos, path)
		end
	end
	if folder == SaveSystem.FolderName and SaveSystem.LegacyFolderName then
		for _, path in ipairs(Media.ListVideos(SaveSystem.LegacyFolderName)) do videos[#videos + 1] = path end
	end
	table.sort(videos)
	return videos
end

function Media.IsVideo(path)
	if type(path) ~= "string" then return false end
	local lower = string.lower(path):gsub("%s+$", "")
	return lower:find("%.webm") ~= nil or lower:find("%.mp4") ~= nil or lower:find("%.mov") ~= nil or lower:find("%.mkv") ~= nil or lower:find("%.avi") ~= nil or lower:find("%[vid%]") ~= nil
end

local Creator = Util.Create
local Protect_UI, GetRandomString, setProperty = Util.Protect, Util.RandomName, Util.Set
local TrimText, GetWrappedTextHeight, WrapText, GetDescriptionMetrics = Util.Trim, Util.TextHeight, Util.WrapText, Util.DescMetrics
local PathToAsset, ListFolderImages, ListFolderVideos, IsVideoPath = Media.PathToAsset, Media.ListImages, Media.ListVideos, Media.IsVideo

function UISettings:Tween(target, properties, duration, style, direction, complete)
	return Tw.Play(target, properties, duration, style, direction, complete)
end
function Library:DestroyGui()
	if self._CurrentGui and self._CurrentGui.Parent then self._CurrentGui:Destroy(); self._CurrentGui = nil end
end
function CircleClick(Button, X, Y)
	if not Button or not Button.Parent then return end
	task.spawn(function()
		pcall(function()
			local absPos = Button.AbsolutePosition
			local absSize = Button.AbsoluteSize
			if absSize.X <= 0 or absSize.Y <= 0 then return end

			local effScale = 1
			local cur = Button
			while cur and cur ~= workspace do
				local s = cur:FindFirstChildOfClass("UIScale")
				if s and s.Scale > 0 then
					effScale = effScale * s.Scale
				end
				cur = cur.Parent
			end
			if effScale <= 0 then
				effScale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1
			end

			local clickX = tonumber(X) or 0
			local clickY = tonumber(Y) or 0
			local localX, localY

			local isInside = (clickX >= absPos.X and clickX <= absPos.X + absSize.X)
				and (clickY >= absPos.Y and clickY <= absPos.Y + absSize.Y)

			if isInside and (clickX > 0 or clickY > 0) then
				localX = (clickX - absPos.X) / effScale
				localY = (clickY - absPos.Y) / effScale
			else
				localX = (absSize.X * 0.5) / effScale
				localY = (absSize.Y * 0.5) / effScale
			end

			local prevClips = Button.ClipsDescendants
			Button.ClipsDescendants = true

			local maxDim = math.max(absSize.X, absSize.Y) / effScale
			local MaxRadius = maxDim * 2.3

			local Circle = Creator("ImageLabel", {
				Name = "Circle",
				Image = "rbxassetid://266543268",
				ImageColor3 = Color3.fromRGB(240, 230, 255),
				ImageTransparency = 0.70,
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
			}, 0.38, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out, function()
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

local ThemeManager = _ENV.YellowHubThemeManager
if not ThemeManager then
	local ok, res = pcall(function()
		return game:HttpGet("https://raw.githubusercontent.com/flazhy/QuantumOnyx/refs/heads/main/Util/LibraryModule/Themes.lua")
	end)
	if ok and type(res) == "string" and res ~= "" then
		local fnOk, fn = pcall(loadstring, res)
		if fnOk and type(fn) == "function" then
			local runOk, loaded = pcall(fn)
			if runOk and type(loaded) == "table" then
				ThemeManager = loaded
			end
		end
	end
	if not ThemeManager then
		ThemeManager = {
			Current = {
				Primary = Color3.fromRGB(20, 15, 30),
				Secondary = Color3.fromRGB(30, 22, 45),
				Body = Color3.fromRGB(15, 12, 22),
				Lit = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
				}),
				Text = Color3.fromRGB(240, 235, 255),
				SubText = Color3.fromRGB(245, 220, 48),
			},
			Themes = {},
		}
	end
	_ENV.YellowHubThemeManager = ThemeManager
end
ThemeManager.Themes = ThemeManager.Themes or {}
ThemeManager.Themes.Yellow = {
	DisplayName = "Yellow Hub",
	Primary = Color3.fromRGB(237, 236, 231),
	Secondary = Color3.fromRGB(228, 227, 222),
	Body = Color3.fromRGB(218, 217, 212),
	Text = Color3.fromRGB(40, 39, 35),
	SubText = Color3.fromRGB(92, 89, 78),
	Accent = Color3.fromRGB(245, 220, 48),
	AccentLight = Color3.fromRGB(255, 238, 102),
	AccentDark = Color3.fromRGB(222, 198, 30),
	Lit = ColorSequence.new(Color3.fromRGB(255, 238, 102), Color3.fromRGB(245, 220, 48)),
	PreviewColors = { Color3.fromRGB(218, 217, 212), Color3.fromRGB(255, 238, 102), Color3.fromRGB(245, 220, 48) },
}
ThemeManager.Current = ThemeManager.Themes.Yellow
ThemeMod.Manager = ThemeManager
function ThemeMod.Color(name)
	if ThemeManager and ThemeManager.Current and ThemeManager.Current[name] then return ThemeManager.Current[name] end
	return Color3.fromRGB(245, 220, 48)
end
function ThemeColor(name) return ThemeMod.Color(name) end

function Notification:Init()
	if not self.GUI then
		local screenGui = Instance.new("ScreenGui", CoreGui)
		screenGui.Name = GetRandomString()
		screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
		screenGui.ResetOnSpawn = false
		screenGui.IgnoreGuiInset = true
		Protect_UI(screenGui)
		self.GUI = Creator("Frame", {
			Name = "STX_Notification",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -20, 1, -52),
			Position = UDim2.new(1, -10, 0, 10),
			AnchorPoint = Vector2.new(1, 0),
			ClipsDescendants = false,
			ZIndex = 999,
			Parent = screenGui,
			["Children"] = {
				Creator("UIListLayout", {
					Name = "STX_NotificationUIListLayout",
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					SortOrder = Enum.SortOrder.LayoutOrder,
					VerticalAlignment = Enum.VerticalAlignment.Top,
					Padding = UDim.new(0, 6)
				})
			}
		})
	end
end

Notification.ActiveMessages = Notification.ActiveMessages or {}
Notification.ActiveById = Notification.ActiveById or {}
function Notification:Notify(NofDebug, MiddleDebug)
	assert(self.GUI, "Notification GUI not initialized. Call :Init(parent) first.")
	NofDebug = NofDebug or {}
	MiddleDebug = MiddleDebug or {}
	local Title = NofDebug.Title or "Notification"
	local Description = NofDebug.Description or ""
	local DisplayTime = MiddleDebug.Time or 3
	local FontSize = 12
	local Font = Enum.Font.Gotham
	local MaxWidth = 176

	if NofDebug.Id then
		local existing = Notification.ActiveById[NofDebug.Id]
		if existing and existing.Host and existing.Host.Parent and not existing.isDismissed then
			if existing.TitleLabel and existing.TitleLabel.Parent then
				existing.TitleLabel.Text = Title
			end
			if existing.DescLabel and existing.DescLabel.Parent then
				local newWrapped = WrapText(Description, Font, FontSize, MaxWidth)
				existing.DescLabel.Text = newWrapped
			end
			if existing.ResetTimer then
				existing.ResetTimer(DisplayTime)
			end
			return existing
		end
	end

	local MessageKey = Title .. "||" .. Description
	if Notification.ActiveMessages[MessageKey] then return end
	Notification.ActiveMessages[MessageKey] = true

	local RawButtons = NofDebug.Buttons or NofDebug.Button or NofDebug.Actions or NofDebug.Options or (MiddleDebug and (MiddleDebug.Buttons or MiddleDebug.Actions))
	local ButtonsList = {}

	if type(RawButtons) == "string" then
		table.insert(ButtonsList, { Text = RawButtons, Callback = NofDebug.Callback })
	elseif type(RawButtons) == "table" then
		if RawButtons.Text or RawButtons.Name or RawButtons.Title then
			table.insert(ButtonsList, {
				Text = RawButtons.Text or RawButtons.Name or RawButtons.Title or "Okay",
				Callback = RawButtons.Callback or RawButtons.OnClick or RawButtons.Function,
				Primary = RawButtons.Primary or RawButtons.IsPrimary,
			})
		else
			local IsArray = #RawButtons > 0
			if IsArray then
				for _, btn in ipairs(RawButtons) do
					if type(btn) == "string" then
						table.insert(ButtonsList, { Text = btn })
					elseif type(btn) == "table" then
						table.insert(ButtonsList, {
							Text = btn.Text or btn.Name or btn.Title or "Button",
							Callback = btn.Callback or btn.OnClick or btn.Function,
							Primary = btn.Primary or btn.IsPrimary,
						})
					end
				end
			else
				for name, cb in pairs(RawButtons) do
					table.insert(ButtonsList, {
						Text = tostring(name),
						Callback = type(cb) == "function" and cb or (type(cb) == "table" and (cb.Callback or cb.OnClick or cb.Function)),
						Primary = type(cb) == "table" and (cb.Primary or cb.IsPrimary),
					})
				end
			end
		end
	end

	local HasButtons = #ButtonsList > 0
	local ButtonHeight = 22
	local ButtonAreaHeight = HasButtons and (ButtonHeight + 8) or 0

	local WrappedText = WrapText(Description, Font, FontSize, MaxWidth)
	local MeasuredTextHeight = GetWrappedTextHeight(WrappedText, Font, FontSize, MaxWidth)
	local TotalHeight = 28 + MeasuredTextHeight + ButtonAreaHeight + 14
	local FullWidth = 200
	local PillWidth = 46
	local PillHeight = 26

	local Host = Creator("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.new(0, PillWidth, 0, 0),
		ClipsDescendants = false,
		ZIndex = 1000
	}, self.GUI)

	local TitleLabel = Creator("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 2),
		Size = UDim2.new(1, -16, 0, 18),
		ZIndex = 1002,
		Font = Enum.Font.FredokaOne,
		Text = Title,
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = 12,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left
	})
	local CooldownLabel = Creator("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 2),
		Size = UDim2.new(0, 40, 0, 18),
		ZIndex = 1002,
		Font = Enum.Font.Gotham,
		Text = "(" .. DisplayTime .. "s)",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = 11,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Right
	})
	local DescLabel = Creator("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 22),
		Size = UDim2.new(0, 184, 0, MeasuredTextHeight),
		ZIndex = 1002,
		Font = Font,
		Text = WrappedText,
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = FontSize,
		TextTransparency = 1,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top
	})

	local PillLogo = Creator("ImageLabel", {
		Name = "PillLogo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 0, 0, 0),
		Image = "rbxassetid://81018292713952",
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 1002,
	})

	local DoneLabel = Creator("TextLabel", {
		Name = "DoneLabel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(1, -8, 1, 0),
		ZIndex = 1002,
		Font = Enum.Font.GothamBold,
		Text = "Done",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = 11,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center
	})

	local ProgressBarBackground = Creator("Frame", {
		Name = "ProgressBarBackground",
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 8, 1, -10),
		Size = UDim2.new(1, -16, 0, 4),
		ZIndex = 1002,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Creator("Frame", {
				Name = "ProgressBarFill",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 1003,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Creator("UIGradient", { Color = ThemeColor("Lit"), Rotation = 0 })
				}
			})
		}
	})

	local ButtonContainer = nil
	local createdButtons = {}
	if HasButtons then
		ButtonContainer = Creator("Frame", {
			Name = "ButtonContainer",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 0, 22 + MeasuredTextHeight + 6),
			Size = UDim2.new(1, -16, 0, ButtonHeight),
			ZIndex = 1002,
			["Children"] = {
				Creator("UIListLayout", {
					Name = "ButtonsLayout",
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6)
				})
			}
		})

		local numButtons = #ButtonsList
		local totalSpacing = (numButtons - 1) * 6
		local btnWidthScale = 1 / numButtons
		local btnWidthOffset = -math.floor(totalSpacing / numButtons)

		for idx, btnData in ipairs(ButtonsList) do
			local btnText = btnData.Text or "Button"
			local isPrimary = btnData.Primary
			if isPrimary == nil then
				local lower = string.lower(btnText)
				if numButtons == 1 or lower == "okay" or lower == "ok" or lower == "yes" or lower == "confirm" or lower == "accept" or lower == "apply" then
					isPrimary = true
				else
					isPrimary = false
				end
			end

			local btnBg = isPrimary and Color3.fromRGB(245, 240, 206) or Color3.fromRGB(237, 236, 231)
			local btnHoverBg = Color3.fromRGB(247, 241, 194)
			local btnTextColor = isPrimary and Color3.fromRGB(65, 52, 12) or Color3.fromRGB(92, 89, 78)

			local btnStroke = Creator("UIStroke", {
				Color = isPrimary and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48),
				Transparency = 1,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			})

			local ButtonObj = Creator("TextButton", {
				Name = "Button_" .. tostring(idx),
				BackgroundColor3 = btnBg,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(btnWidthScale, btnWidthOffset, 1, 0),
				LayoutOrder = idx,
				ZIndex = 1003,
				AutoButtonColor = false,
				Font = Enum.Font.GothamMedium,
				Text = btnText,
				TextColor3 = btnTextColor,
				TextSize = 11,
				TextTransparency = 1,
				Parent = ButtonContainer,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
					btnStroke
				}
			})

			table.insert(createdButtons, {
				Instance = ButtonObj,
				Stroke = btnStroke,
				DefaultBg = btnBg,
				HoverBg = btnHoverBg,
				IsPrimary = isPrimary,
				Data = btnData
			})
		end
	end

	local notifChildren = {
		Creator("UICorner", { CornerRadius = UDim.new(0, 13) }),
		Creator("UIStroke", {
			Color = Color3.fromRGB(245, 220, 48),
			Thickness = 1.2,
			Transparency = 0.12,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		PillLogo,
		DoneLabel,
		TitleLabel,
		CooldownLabel,
		DescLabel,
		ProgressBarBackground
	}
	if ButtonContainer then
		table.insert(notifChildren, ButtonContainer)
	end

	local NotificationFrame = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 1001,
		["Children"] = notifChildren
	}, Host)

	local fillBar = ProgressBarBackground.ProgressBarFill

	local isDismissed = false
	local function DismissNotification()
		if isDismissed then return end
		isDismissed = true

		UISettings:Tween(TitleLabel, { TextTransparency = 1 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		UISettings:Tween(CooldownLabel, { TextTransparency = 1 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		UISettings:Tween(DescLabel, { TextTransparency = 1 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		UISettings:Tween(ProgressBarBackground, { BackgroundTransparency = 1 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		UISettings:Tween(fillBar, { BackgroundTransparency = 1 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		for _, b in ipairs(createdButtons) do
			UISettings:Tween(b.Instance, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			if b.Stroke then UISettings:Tween(b.Stroke, { Transparency = 1 }, 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.In) end
		end
		task.wait(0.2)

		UISettings:Tween(Host, {
			Size = UDim2.new(0, PillWidth, 0, PillHeight)
		}, 0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		task.wait(0.28)

		UISettings:Tween(DoneLabel, { TextTransparency = 0 }, 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		task.wait(0.35)

		UISettings:Tween(Host, {
			Size = UDim2.new(0, 0, 0, 0)
		}, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		UISettings:Tween(DoneLabel, { TextTransparency = 1 }, 0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		task.wait(0.18)
		if Host and Host.Parent then
			Host:Destroy()
		end
		Notification.ActiveMessages[MessageKey] = nil
		if NofDebug.Id then
			Notification.ActiveById[NofDebug.Id] = nil
		end
	end
	for _, b in ipairs(createdButtons) do
		local btnInst = b.Instance
		local btnStrokeInst = b.Stroke
		local btnData = b.Data
		btnInst.MouseEnter:Connect(function()
			if not isDismissed then
				Tw.Play(btnInst, { BackgroundColor3 = b.HoverBg }, 0.15, Enum.EasingStyle.Quint)
				if btnStrokeInst then Tw.Play(btnStrokeInst, { Transparency = 0.5 }, 0.15) end
			end
		end)
		btnInst.MouseLeave:Connect(function()
			if not isDismissed then
				Tw.Play(btnInst, { BackgroundColor3 = b.DefaultBg }, 0.15, Enum.EasingStyle.Quint)
				if btnStrokeInst then Tw.Play(btnStrokeInst, { Transparency = 0.8 }, 0.15) end
			end
		end)
		btnInst.MouseButton1Click:Connect(function()
			if isDismissed then return end
			CircleClick(btnInst, Mouse.X, Mouse.Y)
			if type(btnData.Callback) == "function" then
				task.spawn(function()
					local ok, err = pcall(btnData.Callback)
					if not ok then warn("[Notification Callback Error]: " .. tostring(err)) end
				end)
			end
			task.spawn(DismissNotification)
		end)
	end

	Tw.Play(Host, {
		Size = UDim2.new(0, FullWidth, 0, TotalHeight)
	}, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	task.delay(0.12, function()
		Tw.Play(TitleLabel, { TextTransparency = 0 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		Tw.Play(CooldownLabel, { TextTransparency = 0 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		Tw.Play(DescLabel, { TextTransparency = 0 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		Tw.Play(ProgressBarBackground, { BackgroundTransparency = 0 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		Tw.Play(fillBar, { BackgroundTransparency = 0 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		for _, b in ipairs(createdButtons) do
			Tw.Play(b.Instance, { BackgroundTransparency = 0, TextTransparency = 0 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			if b.Stroke then Tw.Play(b.Stroke, { Transparency = 0.8 }, 0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out) end
		end
		Tw.Play(fillBar, { Size = UDim2.new(0, 0, 1, 0) }, DisplayTime, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
	end)

	local remaining = DisplayTime
	task.spawn(function()
		while remaining > 0 and not isDismissed do
			if CooldownLabel and CooldownLabel.Parent then CooldownLabel.Text = "(" .. remaining .. "s)" end
			task.wait(1)
			remaining = remaining - 1
		end
		if not isDismissed then
			DismissNotification()
		end
	end)

	local handle = {
		Host = Host,
		TitleLabel = TitleLabel,
		DescLabel = DescLabel,
		CooldownLabel = CooldownLabel,
		ResetTimer = function(newTime)
			remaining = newTime or DisplayTime
			if CooldownLabel and CooldownLabel.Parent then CooldownLabel.Text = "(" .. remaining .. "s)" end
		end,
		Dismiss = DismissNotification,
		isDismissed = false
	}
	if NofDebug.Id then
		Notification.ActiveById[NofDebug.Id] = handle
	end
	return handle
end
local TranslationData = {
	Languages = { English = "en", Vietnamese = "vi" },
	RegisteredElements = setmetatable({}, { __mode = "k" }),
	Vietnamese = {
		["Home"] = "Trang chủ",
		["Settings"] = "Cài đặt",
		["Language"] = "Ngôn ngữ",
		["Close"] = "Đóng",
		["Done"] = "Xong",
		["Credits"] = "Giới thiệu",
		["Player"] = "Người chơi",
		["Travel"] = "Di chuyển",
		["Misc"] = "Khác",
		["Sub Farm"] = "Cày phụ",
		["Sea Event"] = "Sự kiện biển",
		["Dragon Update"] = "Cập nhật Rồng",
		["Dungeon"] = "Hầm ngục",
		["Trials"] = "Thử thách",
		["Tiktok Shop"] = "Cửa hàng TikTok",
		["Webhook"] = "Webhook",
		["Auto Save changes"] = "Tự động lưu thay đổi",
		["UI Scale"] = "Tỷ lệ giao diện",
		["UI Keybind"] = "Phím tắt giao diện",
		["BG Image Fade"] = "Độ mờ ảnh nền",
		["UI Transparency"] = "Độ trong suốt giao diện",
		["UI Font"] = "Phông chữ giao diện",
		["Theme Manager"] = "Quản lý giao diện",
		["Background Media"] = "Ảnh và video nền",
		["None (theme default)"] = "Không (mặc định)",
		["Open Save Manager"] = "Mở trình quản lý cấu hình",
		["Save Manager"] = "Quản lý cấu hình",
		["Saves are stored per Roblox account"] = "Cấu hình được lưu theo tài khoản Roblox",
		["Quick Save"] = "Lưu nhanh",
		["Reset All"] = "Đặt lại tất cả",
		["Clear All"] = "Xóa tất cả",
		["Back to Profiles"] = "Quay lại danh sách cấu hình",
		["Enter profile name..."] = "Nhập tên cấu hình...",
		["Rename"] = "Đổi tên",
		["Auto Load this Profile on Game Start"] = "Tự tải cấu hình khi vào game",
		["Search saved keys..."] = "Tìm cài đặt đã lưu...",
		["Load & Apply"] = "Tải và áp dụng",
		["Overwrite Current"] = "Ghi đè cấu hình hiện tại",
		["Clone"] = "Nhân bản",
		["Export Code"] = "Xuất mã cấu hình",
		["Delete"] = "Xóa",
		["PROFILES & SLOTS"] = "CẤU HÌNH ĐÃ LƯU",
		["New profile name..."] = "Tên cấu hình mới...",
		["+ Create"] = "+ Tạo mới",
		["Paste share code..."] = "Dán mã chia sẻ...",
		["Import"] = "Nhập cấu hình",
		["(empty slot)"] = "(ô trống)",
		["No saved profiles. Create or Quick Save above!"] = "Chưa có cấu hình. Hãy tạo mới hoặc lưu nhanh!",
		["Load"] = "Tải",
		["Search..."] = "Tìm kiếm...",
		["Search options..."] = "Tìm tùy chọn...",
		["Search language..."] = "Tìm ngôn ngữ...",
		["Recent"] = "Gần đây",
		["None"] = "Không có",
		["Clear"] = "Xóa",
		["Yes"] = "Có",
		["No"] = "Không",
		["Are you sure?"] = "Bạn có chắc không?",
		["Close and destroy interface?"] = "Đóng và xóa giao diện?",
		["COPY HEX"] = "SAO CHÉP MÃ HEX",
		["USER INFO"] = "THÔNG TIN NGƯỜI DÙNG",
		["SYSTEM TELEMETRY"] = "THÔNG TIN HỆ THỐNG",
		["PINNED SHORTCUTS"] = "LỐI TẮT ĐÃ GHIM",
		["Right-Click / Double-Tap"] = "Nhấp phải / Chạm hai lần",
		["★  No Shortcuts Pinned Yet"] = "★  Chưa ghim lối tắt",
		["TEAM"] = "ĐỘI NGŨ",
		["COMMUNITY"] = "CỘNG ĐỒNG",
		["COPY LINK"] = "SAO CHÉP LIÊN KẾT",
		["COPY"] = "SAO CHÉP",
		["COPIED"] = "ĐÃ SAO CHÉP",
		["MENU"] = "MENU",
		["General"] = "Chung",
		["Select"] = "Chọn",
		["Enable"] = "Bật",
		["Disable"] = "Tắt",
		["Reset Settings"] = "Khôi phục cài đặt",
		["Save Config"] = "Lưu cấu hình",
		["Select Weapon"] = "Chọn vũ khí",
		["Select Quest"] = "Chọn nhiệm vụ",
		["Select Boss"] = "Chọn Boss",
		["Auto Farm"] = "Tự động cày",
		["Auto Fishing"] = "Tự động câu cá",
		["Auto Use Rod Skill"] = "Tự động dùng kỹ năng cần câu",
		["Server Hop"] = "Chuyển máy chủ",
		["Teleport"] = "Dịch chuyển",
		["Mirage Island"] = "Đảo Bí Ẩn",
		["Drop .png/.jpg/.webm/.mp4 into Yellow Hub folder"] = "Đặt tệp .png/.jpg/.webm/.mp4 vào thư mục Yellow Hub",
		["PC: right-click any toggle, button, or slider\nMobile: double-tap control to pin here"] = "PC: nhấp phải công tắc, nút hoặc thanh trượt\nĐiện thoại: chạm hai lần để ghim",
		["Premium Privilege Only"] = "Chỉ dành cho Premium",
		["Continue Freemium"] = "Tiếp tục bản miễn phí",
	}
}

function TranslateText(target, text)
	if target == "vi" then return TranslationData.Vietnamese[text] or text end
	return text
end

function RegisterTranslatable(instance, text)
	if not instance or type(text) ~= "string" or text == "" then return end
	TranslationData.RegisteredElements[instance] = { original = text, property = "Text" }
	local code = TranslationData.Languages[SaveSystem:Get("_opt_Language", "English")] or "en"
	instance.Text = TranslateText(code, text)
end

function ApplyTranslation(langCode)
	for instance, data in pairs(TranslationData.RegisteredElements) do
		pcall(function() instance[data.property] = TranslateText(langCode, data.original) end)
	end
end

-- Translate display strings only. Do not modify control IDs, values or callbacks.
do
	local OriginalCreator = Creator
	Creator = function(class, properties, parent)
		local instance = OriginalCreator(class, properties, parent)
		if properties then
			local code = TranslationData.Languages[SaveSystem:Get("_opt_Language", "English")] or "en"
			local property = class == "TextBox" and "PlaceholderText" or "Text"
			local original = properties[property]
			if (class == "TextLabel" or class == "TextButton" or class == "TextBox") and type(original) == "string" and TranslationData.Vietnamese[original] then
				TranslationData.RegisteredElements[instance] = { original = original, property = property }
				instance[property] = TranslateText(code, original)
			end
		end
		return instance
	end
end
function Library:CreateWindow(config)
	local NameHub = "Yellow Hub"
	if type(config) == "table" then
		config.Title = NameHub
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
	local Subtitle = config.Subtitle or "Untitled"
	local Version = config.Version or "v1.0"
	local ThemeName = config.Theme or "Yellow"
	local Credits = config.Credits or {}
	local F = {}

	function F.ColorToHex(c)
		local r = math.clamp(math.floor(c.R * 255 + 0.5), 0, 255)
		local g = math.clamp(math.floor(c.G * 255 + 0.5), 0, 255)
		local b = math.clamp(math.floor(c.B * 255 + 0.5), 0, 255)
		return string.format("#%02X%02X%02X", r, g, b)
	end

	function F.HexToColor(hex, fallback)
		fallback = fallback or Color3.fromRGB(245, 220, 48)
		if typeof(hex) == "Color3" then return hex end
		if type(hex) ~= "string" then return fallback end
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
		local v = string.lower(tostring(Version))
		return v == "developer" or v == "v.developer" or string.find(v, "developer", 1, true) ~= nil
	end

	local SelectedTheme = ThemeManager.Themes[ThemeName] or ThemeManager.Themes.Yellow
	ThemeManager.Current = SelectedTheme
	function ParseKeySetting(key)
		if key == true then return true, nil end
		if type(key) ~= "table" then return false, nil end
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
	local FullLock = KeyMode == "Full"
	local KeyLockedElements = {}
	local ToggleRegistry = {}
	local FullLockOverlay = nil
	local _locksCleared = false
	local FreemiumAccepted = false
	local HasIntro = config.Intro ~= false

	function LoadKeyValid()
		local keyPath = SaveSystem.FolderName .. "/Key.json"
		if not isfile(keyPath) then keyPath = SaveSystem.LegacyFolderName .. "/Key.json" end
		if not isfile(keyPath) then return false end
		local ok, v = pcall(function() return JsonDecode(readfile(keyPath)) end)
		if not ok or type(v) ~= "table" then return false end
		if type(v.key) ~= "string" or v.key == "" then return false end
		return v.verified == true
	end
	local KeyValid = KeyConfig and LoadKeyValid() or false

	function F.HasKeyAccess()
		if not KeyConfig then return true end
		return KeyValid
	end

	local dummyObj
	function F.CreateDummy()
		local dummy = {}
		setmetatable(dummy, {
			__index = function(t, k)
				return function()
					return dummy
				end
			end
		})
		return dummy
	end
	dummyObj = F.CreateDummy()

	function checkCondition(cond)
		if cond == nil then return true end
		if type(cond) == "function" then
			local ok, res = pcall(cond)
			return ok and res
		end
		if type(cond) == "table" and type(cond.fn) == "function" then
			local ok, res = pcall(cond.fn)
			if not (ok and res) then return false end
			return true
		end
		return not not cond
	end

	function IsFullLocked()
		return KeyConfig and FullLock and not KeyValid and not FreemiumAccepted
	end

	function RefreshKeyLock()
		if not KeyValid then
			_locksCleared = false
			return
		end
		if _locksCleared then return end
		_locksCleared = true

		if FullLock and FullLockOverlay then
			FullLockOverlay.Visible = false
		end
		for _, x in ipairs(KeyLockedElements) do
			local Frame = x.frame
			if Frame and Frame.Parent then
			local Blocker = x.blocker
			if Blocker and Blocker.Parent then Blocker:Destroy() end
			for _, v in ipairs(Frame:GetChildren()) do
				if v:IsA("ImageLabel") and v.Image == "rbxassetid://7733992528" then
					v:Destroy()
				end
			end
			Frame.BackgroundTransparency = 0.4
			local AccentBar = Frame:FindFirstChild("AccentBar")
			if AccentBar then AccentBar.BackgroundTransparency = 0 end
			end
		end
		task.defer(function()
			for i, v in ipairs(ToggleRegistry) do
				pcall(function()
					if v.saveKey then
						local saved = SaveSystem:Get(v.saveKey, nil)
						if saved ~= nil then
							SaveSystem.Settings[v.saveKey] = saved
						end
					end
					if v.UpdateFn then v.UpdateFn() end
				end)
				if i % 12 == 0 then task.wait() end
			end
		end)
	end
	function RegisterKeyLocked(frame, locked)
		if not KeyConfig or not locked then return end
		if F.HasKeyAccess() then return end
		frame.BackgroundTransparency = 0.55

		local AccentBar = frame:FindFirstChild("AccentBar")
		if AccentBar then AccentBar.BackgroundTransparency = 0.8 end
		for _, v in ipairs(frame:GetDescendants()) do
			if v:IsA("TextLabel") or v:IsA("TextButton") then
				if v.Name == "ButtonLabel" or v.Name == "ToggleTitle" or v.Name == "SliderTitle" then
					v.TextColor3 = Color3.fromRGB(92, 89, 78)
				end
			end
		end
		Creator("ImageLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.new(0, 11, 0, 11),
			Image = "rbxassetid://7733992528",
			ImageColor3 = Color3.fromRGB(245, 220, 48),
			ImageTransparency = 0.3,
			ZIndex = 10,
		}, frame)
		local blocker = Creator("TextButton", {
			Name = "_KeyBlocker",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			ZIndex = 10,
			AutoButtonColor = false,
		}, frame)

		blocker.Activated:Connect(function()
			Library.Notification:Notify({
				Title = "Key Required",
				Description = "Verify your key in the Key System panel to unlock this feature.",
			}, { Time = 3 })
		end)
		table.insert(KeyLockedElements, {
			frame = frame,
			blocker = blocker,
		})
	end
	local LiveThemeElements = {
		body = nil,
		accentElements = {},
		litGradients = {},
		buttonGradients = {},
	}
	local TabRegistry, SearchBarFrame, SearchRegistry, FavoritesAPI
	FavoritesAPI = {
		List = SaveSystem:Get("_favorites", {}),
		Entries = {},
		Refresh = nil,
	}
	function ApplyTheme(NewThemeName)
		local theme = ThemeManager.Themes[NewThemeName]
		if not theme then return end
		ThemeManager.Current = theme
		SaveSystem:Save("_activeTheme", NewThemeName)

		if LiveThemeElements.body then
			UISettings:Tween(LiveThemeElements.body, { BackgroundColor3 = theme.Body }, 0.28, Enum.EasingStyle.Quint)
			local menuBorder = LiveThemeElements.body:FindFirstChild("MenuBorder")
			if menuBorder and theme.Accent then
				UISettings:Tween(menuBorder, { Color = theme.Accent }, 0.28, Enum.EasingStyle.Quint)
			end
		end
		for _, v in ipairs(LiveThemeElements.accentElements) do
			local element, prop, role = v[1], v[2], v[3]
			local color = theme[role] or theme.Accent
			if element and element.Parent then
				UISettings:Tween(element, { [prop] = color }, 0.28, Enum.EasingStyle.Quint)
			end
		end
		for _, v in ipairs(LiveThemeElements.litGradients) do
			if v and v.Parent then v.Color = theme.Lit end
		end
		for _, v in ipairs(LiveThemeElements.buttonGradients) do
			if v and v.Parent then
				v.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, theme.AccentLight),
					ColorSequenceKeypoint.new(1, theme.AccentDark),
				})
			end
		end
		pcall(function()
			if SearchBarFrame then
				local stroke = SearchBarFrame:FindFirstChildOfClass("UIStroke")
				if stroke then stroke.Color = theme.Accent end
			end
			for _, entry in ipairs(TabRegistry or {}) do
				if entry.tabUnderline then
					entry.tabUnderline.BackgroundColor3 = theme.Accent
				end
			end
			if TopFrame then
			end
		end)
	end
	function RegisterThemeElement(element, prop, role)
		table.insert(LiveThemeElements.accentElements, { element, prop, role or "Accent" })
	end
	function RegisterLitGradient(grad)
		table.insert(LiveThemeElements.litGradients, grad)
	end
	function RegisterButtonGradient(grad)
		table.insert(LiveThemeElements.buttonGradients, grad)
	end

	function CreateAccentBar(parent, opts)
		opts = opts or {}
		local bar = Creator("Frame", {
			Name = "AccentBar",
			BackgroundColor3 = ThemeColor("Accent") or opts.Color or Color3.fromRGB(245, 240, 206),
			BackgroundTransparency = opts.Transparency or 0,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = opts.Size or UDim2.new(0, 2, 0, 14),
			ZIndex = 3,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
			}
		}, parent)
		if opts.Gradient then
			local grad = Creator("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, ThemeColor("AccentLight") or Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, ThemeColor("AccentDark") or Color3.fromRGB(245, 220, 48)),
				}),
				Rotation = (opts.Gradient and opts.Gradient.Rotation) or 90,
			}, bar)
			RegisterButtonGradient(grad)
		end
		RegisterThemeElement(bar, "BackgroundColor3", "Accent")
		return bar
	end

	local ScreenGui = Creator("ScreenGui", {
		Name = GetRandomString(),
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	}, CoreGui)

	local IsMobileDevice = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local UIScaleMin = IsMobileDevice and 0.45 or 0.50
	local UIScaleMax = 1.80
	local UIScaleDefault = IsMobileDevice and 0.70 or 1.0
	local UIScaleStep = 0.05

	local MainUIScale = Creator("UIScale", {
		Name = "LibraryUIScale",
		Scale = UIScaleDefault,
	})

	local LayoutRefreshRegistry = {}

	function UnscaledLayout(size)
		local scale = MainUIScale.Scale
		if scale == 0 then return size end
		return size / scale
	end

	function FitScrollCanvas(scroll, layout, axis, pad)
		if not scroll or not layout then return end
		pad = pad or 4
		axis = axis or "Y"
		local content = axis == "X" and layout.AbsoluteContentSize.X or layout.AbsoluteContentSize.Y
		local view = axis == "X" and scroll.AbsoluteSize.X or scroll.AbsoluteSize.Y
		if view < 2 then
			view = axis == "X" and scroll.Size.X.Offset or scroll.Size.Y.Offset
		end
		content = UnscaledLayout(content)
		view = UnscaledLayout(math.max(view, 0))
		if content > 0 then content = content + pad end
		local canvas = math.max(content, 0)
		local needsScroll = content > (view + 1)
		if axis == "X" then
			scroll.CanvasSize = UDim2.new(0, canvas, 0, 0)
			if not needsScroll then
				scroll.CanvasPosition = Vector2.new(0, scroll.CanvasPosition.Y)
			end
		else
			scroll.CanvasSize = UDim2.new(0, 0, 0, canvas)
			if not needsScroll then
				scroll.CanvasPosition = Vector2.new(scroll.CanvasPosition.X, 0)
			end
		end
		scroll.ScrollingEnabled = true
		pcall(function()
			scroll.ElasticBehavior = needsScroll and Enum.ElasticBehavior.WhenScrollable or Enum.ElasticBehavior.Never
		end)
	end

	local _PendingScrollUpdates = {}
	local _ScrollBatchScheduled = false
	function DebouncedFitScrollCanvas(scroll, layout, axis, pad)
		if not scroll or not layout then return end
		_PendingScrollUpdates[scroll] = { layout = layout, axis = axis or "Y", pad = pad or 2 }
		if not _ScrollBatchScheduled then
			_ScrollBatchScheduled = true
			task.defer(function()
				_ScrollBatchScheduled = false
				for s, data in pairs(_PendingScrollUpdates) do
					_PendingScrollUpdates[s] = nil
					FitScrollCanvas(s, data.layout, data.axis, data.pad)
				end
			end)
		end
	end

	F.TabLayoutMap = setmetatable({}, { __mode = "k" })
	function F.RegisterTabLayout(sf, fn)
		if not sf or not fn then return end
		local list = F.TabLayoutMap[sf]
		if not list then
			list = {}
			F.TabLayoutMap[sf] = list
		end
		table.insert(list, fn)
	end
	function F.RefreshTabLayout(sf)
		if not sf then return end
		local list = F.TabLayoutMap[sf]
		if not list then return end
		for i = 1, #list do
			pcall(list[i])
		end
	end
	function RegisterLayoutRefresh(fn)
		table.insert(LayoutRefreshRegistry, fn)
	end

	function ScaledFontSize(base, minBase)
		local s = MainUIScale.Scale
		if s <= 0 then s = 1 end
		if s < 1 then
			return math.max(math.floor(base * s), 4), 1
		end
		local boost = math.min(math.floor((s - 1) * 10 + 0.5), 6)
		return math.min(base + boost, 18), 1
	end

	function MakeTextConstraint(baseMax, baseMin)
		local maxS = select(1, ScaledFontSize(baseMax, baseMin))
		local constraint = Creator("UITextSizeConstraint", { MaxTextSize = maxS, MinTextSize = 1 })
		RegisterLayoutRefresh(function()
			local newMax = select(1, ScaledFontSize(baseMax, baseMin))
			constraint.MaxTextSize = newMax
			constraint.MinTextSize = 1
		end)
		return constraint
	end

	function BindScaledText(label, baseSize)
		RegisterLayoutRefresh(function()
			label.TextSize = select(1, ScaledFontSize(baseSize))
		end)
	end

	local layoutRefreshScheduled = false

	function RefreshAllLayouts()
		for _, fn in ipairs(LayoutRefreshRegistry) do
			pcall(fn)
		end
	end

	function ScheduleRefreshAllLayouts()
		if layoutRefreshScheduled then return end
		layoutRefreshScheduled = true
		task.defer(function()
			layoutRefreshScheduled = false
			RefreshAllLayouts()
		end)
	end

	function F.SetUIScalePreview(scale)
		scale = math.clamp(scale, UIScaleMin, UIScaleMax)
		MainUIScale.Scale = scale
		F.CurrentEffectiveScale = scale

		if F.ToggleClose then
			local togScale = F.ToggleClose:FindFirstChildOfClass("UIScale")
			if not togScale then
				togScale = Creator("UIScale", { Name = "ToggleUIScale" }, F.ToggleClose)
			end
			togScale.Scale = scale
			if F.ClampToggleClose then pcall(F.ClampToggleClose) end
		end

		local notifRoot = Library.Notification.GUI and Library.Notification.GUI.Parent
		if notifRoot then
			local notifScale = notifRoot:FindFirstChildOfClass("UIScale")
			if not notifScale then
				notifScale = Creator("UIScale", { Name = "LibraryUIScale" }, notifRoot)
			end
			notifScale.Scale = scale
		end
		return scale
	end

	function F.ApplyUIScale(scale)
		scale = F.SetUIScalePreview(scale)
		ScheduleRefreshAllLayouts()
		return scale
	end

	local AutoScaleEnabled = true
	local UserSetScale = UIScaleDefault

	local function UpdateAutoScale()
		if not AutoScaleEnabled then return end
		local Camera = workspace.CurrentCamera
		if not Camera then return end
		local size = Camera.ViewportSize
		if size.X < 50 or size.Y < 50 then return end

		local refWidth = IsMobileDevice and 800 or 1000
		local refHeight = IsMobileDevice and 460 or 600

		local scaleRatio = math.min(size.X / refWidth, size.Y / refHeight, 1.0)
		local targetScale = math.clamp(UserSetScale * scaleRatio, UIScaleMin, UIScaleMax)
		F.SetUIScalePreview(targetScale)
		ScheduleRefreshAllLayouts()
	end

	do
		local Camera = workspace.CurrentCamera
		if Camera then
			Camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateAutoScale)
			task.defer(UpdateAutoScale)
		end
	end

	local OriginalApplyUIScale = F.ApplyUIScale
	function F.ApplyUIScale(scale)
		UserSetScale = scale
		return OriginalApplyUIScale(scale)
	end

	SaveSystem:RegisterKey("_opt_WindowW")
	SaveSystem:RegisterKey("_opt_WindowH")
	F.MinWindowSize = Vector2.new(400, 250)
	F.WindowSize = Vector2.new(
		math.clamp(tonumber(SaveSystem:Get("_opt_WindowW", 510)) or 510, 400, 920),
		math.clamp(tonumber(SaveSystem:Get("_opt_WindowH", 330)) or 330, 250, 680)
	)

	local Body = Creator("Frame", {
		BackgroundColor3 = ThemeColor("Body"),
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, F.WindowSize.X, 0, F.WindowSize.Y),
		Visible = not HasIntro,
		Active = true,
		ClipsDescendants = false,
		ZIndex = 10,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Creator("UIStroke", {
				Name = "MenuBorder",
				Color = Color3.fromRGB(245, 220, 48),
				Thickness = 1.6,
				Transparency = 0,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, ScreenGui)
	MainUIScale.Parent = Body

	local BodyBackground = Creator("ImageLabel", {
		Name = "BodyBackground",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Image = "",
		ImageTransparency = 0.88,
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 0,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
		}
	}, Body)

	local BodyVideoHolder = Creator("Frame", {
		Name = "BodyVideoHolder",
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Visible = false,
		ClipsDescendants = true,
		ZIndex = 0,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
		}
	}, Body)

	local BodyVideo = nil
	pcall(function()
		BodyVideo = Instance.new("VideoFrame")
		BodyVideo.Name = "BodyVideo"
		BodyVideo.BackgroundTransparency = 1
		BodyVideo.BorderSizePixel = 0
		BodyVideo.Size = UDim2.new(1, 0, 1, 0)
		BodyVideo.Visible = true
		BodyVideo.Looped = true
		BodyVideo.Volume = 0
		BodyVideo.ZIndex = 0
		BodyVideo.Parent = BodyVideoHolder
	end)

	function ClearBackgroundMedia()
		BodyBackground.Image = ""
		BodyBackground.Visible = false
		if BodyVideoHolder then BodyVideoHolder.Visible = false end
		if BodyVideo then
			pcall(function() BodyVideo.Playing = false end)
			pcall(function() BodyVideo:Pause() end)
			pcall(function() BodyVideo.Video = "" end)
		end
	end

	local _videoLoopThread = nil

	function ApplyBackgroundImage(path, transparency)
		transparency = transparency or SaveSystem:Get("_opt_BgImageTransparency", 0.88)
		if type(path) ~= "string" or path == "" then
			ClearBackgroundMedia()
			SaveSystem:Save("_opt_BgImage", "")
			return
		end

		local isVid = IsVideoPath(path)

		if isVid then
			BodyBackground.Image = ""
			BodyBackground.Visible = false
			local asset = PathToAsset(path)
			if not asset then
				Library.Notification:Notify({ Title = "Video BG", Description = "Could not load video asset. File not found or unsupported." }, { Time = 3 })
				ClearBackgroundMedia()
				return
			end

			if not BodyVideo or not BodyVideo.Parent then
				pcall(function()
					if BodyVideo then BodyVideo:Destroy() end
					BodyVideo = Instance.new("VideoFrame")
					BodyVideo.Name = "BodyVideo"
					BodyVideo.BackgroundTransparency = 1
					BodyVideo.BorderSizePixel = 0
					BodyVideo.Size = UDim2.new(1, 0, 1, 0)
					BodyVideo.Visible = true
					BodyVideo.Looped = true
					BodyVideo.Volume = 0
					BodyVideo.ZIndex = 0
					BodyVideo.Parent = BodyVideoHolder
				end)
			end

			if BodyVideoHolder then BodyVideoHolder.Visible = true end

			if BodyVideo then
				pcall(function()
					BodyVideo.Visible = true
					BodyVideo.Looped = true
					BodyVideo.Volume = 0
					BodyVideo.Video = asset
					BodyVideo.Playing = true
					BodyVideo:Play()
				end)

				task.spawn(function()
					task.wait(0.08)
					pcall(function()
						BodyVideo.Playing = true
						BodyVideo:Play()
					end)
					local t0 = tick()
					while tick() - t0 < 5 do
						local isLoaded = false
						pcall(function() isLoaded = BodyVideo.IsLoaded end)
						if isLoaded then
							pcall(function()
								BodyVideo.Playing = true
								BodyVideo:Play()
							end)
							break
						end
						task.wait(0.2)
					end
				end)

				if not _videoLoopThread then
					_videoLoopThread = task.spawn(function()
						while true do
							task.wait(1.5)
							if BodyVideoHolder and BodyVideoHolder.Visible and BodyVideo and BodyVideo.Parent then
								local isPlaying = false
								pcall(function() isPlaying = BodyVideo.Playing end)
								if not isPlaying then
									pcall(function()
										BodyVideo.Playing = true
										BodyVideo:Play()
									end)
								end
							end
						end
					end)
				end
			end

			SaveSystem:Save("_opt_BgImage", path)
		else
			local asset = PathToAsset(path)
			if not asset then return end
			ClearBackgroundMedia()
			BodyBackground.Visible = true
			BodyBackground.Image = asset
			BodyBackground.ImageTransparency = transparency
			SaveSystem:Save("_opt_BgImage", path)
		end
	end

	local savedBg = SaveSystem:Get("_opt_BgImage", "")
	if savedBg ~= "" then
		task.defer(function() ApplyBackgroundImage(savedBg) end)
	end
	BodyBackground.ImageTransparency = SaveSystem:Get("_opt_BgImageTransparency", 0.88)
	do
		local uiT = SaveSystem:Get("_opt_UITransparency", 0)
		Body.BackgroundTransparency = uiT
	end

	LiveThemeElements.body = Body
	Protect_UI(ScreenGui)
	self:DestroyGui()
	self._CurrentGui = ScreenGui
	Library.Notification:Init(Body)

	FullLockOverlay = Creator("Frame", {
		Name = "FullLockOverlay",
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		Visible = false,
		ZIndex = 1003,
		Active = true,
		["Children"] = {
			Creator("TextButton", {
				Name = "ClickBlocker",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Position = UDim2.new(0, 0, 0, 0),
				Text = "",
				AutoButtonColor = false,
				ZIndex = 1004,
				Active = true,
			}),
			Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.55,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("ImageLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.38, 0),
				Size = UDim2.new(0, 28, 0, 28),
				Image = "rbxassetid://7733992528",
				ImageColor3 = Color3.fromRGB(245, 220, 48),
				ImageTransparency = 0.1,
				ZIndex = 1004,
			}),
			Creator("TextLabel", {
				Name = "LockTitle",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.52, 0),
				Size = UDim2.new(0.85, 0, 0, 22),
				Font = Enum.Font.FredokaOne,
				Text = "Premium Privilege Only",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 1004,
			}),
			Creator("TextLabel", {
				Name = "LockDesc",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.66, 0),
				Size = UDim2.new(0.88, 0, 0, 36),
				Font = Enum.Font.Gotham,
				RichText = true,
				Text =
				'Premium features require a valid key.\n<font color="#34D399">Freemium</font> is still available below.',
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 10,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 1004,
			}),
			Creator("TextButton", {
				Name = "FreemiumBtn",
				BackgroundColor3 = Color3.fromRGB(237, 236, 231),
				BackgroundTransparency = 0.15,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.82, 0),
				Size = UDim2.new(0.62, 0, 0, 26),
				Font = Enum.Font.GothamBold,
				Text = "Continue Freemium",
				TextColor3 = Color3.fromRGB(25, 115, 62),
				TextSize = 11,
				AutoButtonColor = false,
				ZIndex = 1005,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Creator("UIStroke", {
						Color = Color3.fromRGB(245, 220, 48),
						Transparency = 0.45,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}),
				}
			}),
			Creator("Frame", {
				BackgroundColor3 = Color3.fromRGB(245, 240, 206),
				BackgroundTransparency = 0.70,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.44, 0),
				Size = UDim2.new(0.55, 0, 0, 1),
				ZIndex = 1004,
				["Children"] = {
					Creator("UIGradient", {
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.2, 0),
							NumberSequenceKeypoint.new(0.8, 0),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				}
			}),
		}
	}, Body)
	if IsFullLocked() then
		FullLockOverlay.Visible = true
	end
	local TopFrame = Creator("Frame", {
		BackgroundColor3 = ThemeColor("Body"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 0, 34),
		ZIndex = 1005,
		Active = true,
		ClipsDescendants = true,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(1, 0) })
		}
	}, Body)

	local TitleHub = Creator("TextLabel", {
		Name = "TitleHub",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 2),
		Size = UDim2.new(1, -248, 0, 16),
		Font = Enum.Font.FredokaOne,
		RichText = true,
		Text = 'Yellow Hub',
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left
	}, TopFrame)

	local SubtitleLabel = Creator("TextLabel", {
		Name = "SubtitleHub",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 12, 0, 18),
		Size = UDim2.new(1, -248, 0, 12),
		Font = Enum.Font.Gotham,
		RichText = true,
		Text = string.format(
			'<font color="#C084FC">%s</font> • <font color="#FF9E9E">%s</font>',
			Subtitle, os.date("%A")),
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left
	}, TopFrame)

	function F.SetSubtitleTier()
		if F.IsDeveloperBuild() then
			SubtitleLabel.Text = string.format(
				'<font color="#C084FC">%s</font> • <font color="#7286FF">v.Developer</font> • <font color="#FF9E9E">%s</font>',
				Subtitle, os.date("%A"))
		elseif F.HasKeyAccess() then
			SubtitleLabel.Text = string.format(
				'<font color="#C084FC">%s</font> • <font color="#FFD700">v.Premium</font> • <font color="#FF9E9E">%s</font>',
				Subtitle, os.date("%A"))
		elseif KeyConfig then
			SubtitleLabel.Text = string.format(
				'<font color="#C084FC">%s</font> • <font color="#34D399">v.Freemium</font> • <font color="#FF9E9E">%s</font>',
				Subtitle, os.date("%A"))
		else
			SubtitleLabel.Text = string.format(
				'<font color="#C084FC">%s</font> • <font color="#34D399">%s</font> • <font color="#FF9E9E">%s</font>',
				Subtitle, Version, os.date("%A"))
		end
	end
	function SetSubtitlePremium()
		F.SetSubtitleTier()
	end

	F.SetSubtitleTier()

	local FreemiumBtn = FullLockOverlay and FullLockOverlay:FindFirstChild("FreemiumBtn", true)
	if FreemiumBtn then
		FreemiumBtn.MouseButton1Click:Connect(function()
			FreemiumAccepted = true
			FullLockOverlay.Visible = false
			F.SetSubtitleTier()
		end)
	end

	function F.SyncKeyAccess()
		if KeyConfig then
			KeyValid = LoadKeyValid()
		end
		if KeyValid then
			RefreshKeyLock()
		end
		F.SetSubtitleTier()
	end

	local UIKeybindCode = Enum.KeyCode.RightControl
	local uiKeybindListening = false
	local KeybindValueLabel = nil
	local uiVisible = true

	SaveSystem:RegisterKey("_opt_UIKeybind")
	do
		local saved = SaveSystem:Get("_opt_UIKeybind", "RightControl")
		local code = Enum.KeyCode[saved]
		if code then UIKeybindCode = code end
	end

	local ToggleUIVisible
	ToggleUIVisible = function()
		uiVisible = not uiVisible
		Body.Visible = uiVisible
	end

	local MinimizeButton = Creator("ImageButton", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0, 17),
		Size = UDim2.new(0, 20, 0, 20),
		ZIndex = 1005,
		Image = "rbxassetid://92966930061759",
		ImageTransparency = 0.12,
	}, Body)
	MinimizeButton.MouseEnter:Connect(function()
		Tw.Play(MinimizeButton, { ImageTransparency = 0, Size = UDim2.new(0, 22, 0, 22) }, 0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end)
	MinimizeButton.MouseLeave:Connect(function()
		Tw.Play(MinimizeButton, { ImageTransparency = 0.12, Size = UDim2.new(0, 20, 0, 20) }, 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end)

	local CloseButton = Creator("ImageButton", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0, 17),
		Size = UDim2.new(0, 20, 0, 20),
		ZIndex = 1005,
		Image = "rbxassetid://79324227570635",
		ImageTransparency = 0.12,
	}, Body)
	CloseButton.MouseEnter:Connect(function()
		Tw.Play(CloseButton, { ImageTransparency = 0, Size = UDim2.new(0, 22, 0, 22), Rotation = 90 }, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end)
	CloseButton.MouseLeave:Connect(function()
		Tw.Play(CloseButton, { ImageTransparency = 0.12, Size = UDim2.new(0, 20, 0, 20), Rotation = 0 }, 0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end)

	local CreditsBtn = Creator("TextButton", {
		Name = "CreditsBtn",
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -60, 0, 17),
		Size = UDim2.new(0, 82, 0, 23),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 1005,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.72,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			}),
			Creator("Frame", {
				BackgroundColor3 = Color3.fromRGB(245, 240, 206),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0.5, -7),
				Size = UDim2.new(0, 2, 0, 14),
				ZIndex = 1006,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Creator("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
							ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
						}),
						Rotation = 90,
					}),
				}
			}),
			Creator("ImageLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0.5, -7),
				Size = UDim2.new(0, 14, 0, 14),
				Image = "rbxassetid://83474083071373",
				ImageColor3 = Color3.fromRGB(245, 220, 48),
				ZIndex = 1006,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 27, 0, 0),
				Size = UDim2.new(1, -30, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "Credits",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 1006,
			}),
		}
	}, Body)

	local CreditsStroke = CreditsBtn:FindFirstChildOfClass("UIStroke")
	if CreditsStroke then CreditsStroke.Transparency = 0.22 end
	Util.BindHover(
		CreditsBtn,
		{ BackgroundColor3 = Color3.fromRGB(245, 240, 206) },
		{ BackgroundColor3 = Color3.fromRGB(237, 236, 231) },
		{ Transparency = 0.05 },
		{ Transparency = 0.22 },
		CreditsStroke
	)

	local SettingsBtn = Creator("TextButton", {
		Name = "SettingsBtn",
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -148, 0, 17),
		Size = UDim2.new(0, 82, 0, 23),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 1005,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.72,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			}),
			Creator("Frame", {
				BackgroundColor3 = Color3.fromRGB(245, 240, 206),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0.5, -7),
				Size = UDim2.new(0, 2, 0, 14),
				ZIndex = 1006,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Creator("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
							ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
						}),
						Rotation = 90,
					}),
				}
			}),
			Creator("ImageLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0.5, -7),
				Size = UDim2.new(0, 14, 0, 14),
				Image = "rbxassetid://81151604784579",
				ImageColor3 = Color3.fromRGB(245, 220, 48),
				ZIndex = 1006,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 27, 0, 0),
				Size = UDim2.new(1, -30, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "Settings",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 1006,
			}),
		}
	}, Body)

	local SettingsStroke = SettingsBtn:FindFirstChildOfClass("UIStroke")
	if SettingsStroke then SettingsStroke.Transparency = 0.22 end
	Util.BindHover(
		SettingsBtn,
		{ BackgroundColor3 = Color3.fromRGB(245, 240, 206) },
		{ BackgroundColor3 = Color3.fromRGB(237, 236, 231) },
		{ Transparency = 0.05 },
		{ Transparency = 0.22 },
		SettingsStroke
	)

	local OverlayDragLock = false

	function F.MakeOverlay(titleText, iconId, dialogW, dialogH, onClose)
		local Blocker = Creator("Frame", {
			Visible = false,
			Active = true,
			BackgroundTransparency = 0.55,
			BackgroundColor3 = Color3.fromRGB(26, 25, 22),
			Size = UDim2.new(1, 0, 1, 0),
			ZIndex = 20,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
			}
		}, Body)

		local Dialog = Creator("Frame", {
			Visible = false,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundColor3 = Color3.fromRGB(224, 223, 218),
			BackgroundTransparency = 0,
			Size = UDim2.new(0, dialogW, 0, dialogH),
			ZIndex = 2000,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 12) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Transparency = 0.10,
					Thickness = 1.4,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("Frame", {
					BackgroundColor3 = Color3.fromRGB(245, 240, 206),
					BackgroundTransparency = 0.92,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0.45, 0),
					Position = UDim2.new(0, 0, 0, 0),
					ZIndex = 21,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 12) }),
						Creator("UIGradient", {
							Transparency = NumberSequence.new({
								NumberSequenceKeypoint.new(0, 0),
								NumberSequenceKeypoint.new(1, 1),
							}),
							Rotation = 90,
						}),
					}
				}),
				Creator("ImageLabel", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 14),
					Size = UDim2.new(0, 20, 0, 20),
					Image = iconId,
					ImageColor3 = Color3.fromRGB(245, 220, 48),
					ZIndex = 22,
				}),
				Creator("TextLabel", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 38),
					Size = UDim2.new(1, -24, 0, 16),
					Font = Enum.Font.FredokaOne,
					Text = titleText,
					TextColor3 = Color3.fromRGB(92, 89, 78),
					TextSize = 15,
					TextXAlignment = Enum.TextXAlignment.Center,
					ZIndex = 22,
				}),
				Creator("Frame", {
					BackgroundColor3 = Color3.fromRGB(245, 240, 206),
					BackgroundTransparency = 0.72,
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 57),
					Size = UDim2.new(0.65, 0, 0, 1),
					ZIndex = 22,
					["Children"] = {
						Creator("UIGradient", {
							Transparency = NumberSequence.new({
								NumberSequenceKeypoint.new(0, 1),
								NumberSequenceKeypoint.new(0.2, 0),
								NumberSequenceKeypoint.new(0.8, 0),
								NumberSequenceKeypoint.new(1, 1),
							}),
						}),
					}
				}),
			}
		}, Body)

		local Scroll = Creator("ScrollingFrame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 64),
			Size = UDim2.new(1, -16, 1, -100),
			Active = true,
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			ZIndex = 22,
			["Children"] = {
				Creator("UIListLayout", {
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 4),
				}),
				Creator("UIPadding", {
					PaddingTop = UDim.new(0, 3),
					PaddingBottom = UDim.new(0, 3),
					PaddingLeft = UDim.new(0, 2),
					PaddingRight = UDim.new(0, 2),
				}),
			}
		}, Dialog)

		local CloseBtn = Creator("TextButton", {
			Name = "CloseBtn",
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0,
			AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.new(0.52, 0, 0, 24),
			Position = UDim2.new(0.5, 0, 1, -9),
			Text = "Close",
			TextColor3 = Color3.fromRGB(92, 89, 78),
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			AutoButtonColor = false,
			ZIndex = 22,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Transparency = 0.65,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
			}
		}, Dialog)

		local closeBtnStroke = CloseBtn:FindFirstChildOfClass("UIStroke")
		Util.BindHover(
			CloseBtn,
			{ BackgroundColor3 = Color3.fromRGB(245, 240, 206) },
			{ BackgroundColor3 = Color3.fromRGB(237, 236, 231) },
			{ Transparency = 0.15 },
			{ Transparency = 0.65 },
			closeBtnStroke
		)

		local isOpen = false

		local function GetClampedSize()
			local w = math.min(dialogW, math.max(220, Body.Size.X.Offset - 24))
			local h = math.min(dialogH, math.max(190, Body.Size.Y.Offset - 24))
			return w, h
		end

		local function Open()
			isOpen = true
			local w, h = GetClampedSize()
			Blocker.BackgroundTransparency = 1
			Blocker.Visible = true
			Dialog.Visible = true
			Dialog.Size = UDim2.new(0, w * 0.7, 0, h * 0.7)
			Dialog.BackgroundTransparency = 0.5
			UISettings:Tween(Blocker, { BackgroundTransparency = 0.5 }, 0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			UISettings:Tween(Dialog, { Size = UDim2.new(0, w, 0, h), BackgroundTransparency = 0 }, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end

		local function Close()
			if not isOpen then return end
			isOpen = false
			local w, h = GetClampedSize()
			UISettings:Tween(Blocker, { BackgroundTransparency = 1 }, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			UISettings:Tween(Dialog, {
				Size = UDim2.new(0, w * 0.7, 0, h * 0.7),
				BackgroundTransparency = 0.5,
			}, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In, function()
				if not isOpen then
					Dialog.Visible = false
					Blocker.Visible = false
					Dialog.Size = UDim2.new(0, w, 0, h)
					Dialog.BackgroundTransparency = 0
					if onClose then onClose() end
				end
			end)
		end

		local function IsOpen() return isOpen end

		CloseBtn.MouseButton1Click:Connect(Close)
		Blocker.InputBegan:Connect(function(i)
			if OverlayDragLock then return end
			if i.UserInputType == Enum.UserInputType.MouseButton1
				or i.UserInputType == Enum.UserInputType.Touch then
				Close()
			end
		end)

		return Dialog, Scroll, Blocker, Open, Close, IsOpen
	end

	local _, CreditsScroll, _, OpenCredits, CloseCredits, IsCreditsOpen = F.MakeOverlay("Credits",
		"rbxassetid://83474083071373", 270, 270, nil)

	local RoleColors = {
		ServerOwner = Color3.fromRGB(255, 200, 80),
		MainDeveloper = Color3.fromRGB(245, 220, 48),
		WebDesigner = Color3.fromRGB(100, 200, 255),
		Tester = Color3.fromRGB(80, 225, 160),
	}
	if #Credits > 0 then
		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 14),
			Font = Enum.Font.GothamBold,
			Text = "TEAM",
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = 9,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 23,
		}, CreditsScroll)
	end

	for _, v in ipairs(Credits) do
		local role       = v.Role or "Developer"
		local name       = v.Name or "Unknown"
		local socialUrl  = v.Url or ""
		local socialIcon = v.UrlIcon or "rbxassetid://83474083071373"
		local socialTag  = v.UrlTag or "View Profile"
		local col        = RoleColors[role] or Color3.fromRGB(245, 220, 48)
		local r, g, b    = col.R, col.G, col.B

		local cardH = (socialUrl ~= "") and 80 or 60

		local Card = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, cardH),
			ZIndex = 23,
			ClipsDescendants = true,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 12) }),
			}
		}, CreditsScroll)
		Creator("Frame", {
			BackgroundColor3 = col,
			BackgroundTransparency = 0.86,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 0),
			ZIndex = 23,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 12) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.new(r * 0.5, g * 0.5, b * 0.5)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
					}),
					Rotation = 135,
				}),
			}
		}, Card)

		local CardStroke = Creator("UIStroke", {
			Color = col,
			Transparency = 0.65,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, Card)
		Creator("Frame", {
			BackgroundColor3 = col,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, 8),
			Size = UDim2.new(0, 3, 1, -16),
			ZIndex = 25,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
						ColorSequenceKeypoint.new(1, col),
					}),
					Rotation = 90,
				}),
			}
		}, Card)
		local AvatarCircle = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BorderSizePixel = 0,
			Position = UDim2.new(0, 12, 0, 10),
			Size = UDim2.new(0, 36, 0, 36),
			ZIndex = 25,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIStroke", {
					Color = col,
					Transparency = 0.40,
					Thickness = 1.5,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 1, 0),
					Font = Enum.Font.FredokaOne,
					Text = string.upper(string.sub(tostring(name or "?"), 1, 1)),
					TextColor3 = col,
					TextSize = 18,
					TextXAlignment = Enum.TextXAlignment.Center,
					ZIndex = 26,
				}),
			}
		}, Card)

		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 58, 0, 10),
			Size = UDim2.new(1, -148, 0, 16),
			Font = Enum.Font.FredokaOne,
			Text = name,
			TextColor3 = Color3.fromRGB(40, 39, 35),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 25,
		}, Card)

		local RoleBadge = Creator("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -8, 0, 10),
			Size = UDim2.new(0, 76, 0, 20),
			ZIndex = 25,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("UIStroke", {
					Color = col,
					Transparency = 0.50,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.new(r * 0.24, g * 0.24, b * 0.24)),
						ColorSequenceKeypoint.new(1, Color3.new(r * 0.08, g * 0.08, b * 0.08)),
					}),
					Rotation = 90,
				}),
				Creator("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 1, 0),
					Font = Enum.Font.GothamBold,
					Text = role,
					TextColor3 = col,
					TextSize = 9,
					TextXAlignment = Enum.TextXAlignment.Center,
					ZIndex = 26,
				}),
			}
		}, Card)
		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 58, 0, 28),
			Size = UDim2.new(1, -148, 0, 12),
			Font = Enum.Font.Gotham,
			Text = string.lower(role),
			TextColor3 = Color3.new(r * 0.82, g * 0.82, b * 0.82),
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 25,
		}, Card)

		if socialUrl ~= "" then
			Creator("Frame", {
				BackgroundColor3 = col,
				BackgroundTransparency = 0.78,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 10, 0, 52),
				Size = UDim2.new(1, -20, 0, 1),
				ZIndex = 25,
				["Children"] = {
					Creator("UIGradient", {
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.15, 0),
							NumberSequenceKeypoint.new(0.85, 0),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				}
			}, Card)

			Creator("ImageLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 14, 0, 57),
				Size = UDim2.new(0, 13, 0, 13),
				Image = socialIcon,
				ImageColor3 = Color3.new(r * 0.80, g * 0.80, b * 0.80),
				ZIndex = 26,
			}, Card)
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 32, 0, 56),
				Size = UDim2.new(1, -140, 0, 14),
				Font = Enum.Font.Gotham,
				Text = socialTag,
				TextColor3 = Color3.new(r * 0.75, g * 0.75, b * 0.75),
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 26,
			}, Card)
			local SocialBtn = Creator("TextButton", {
				AnchorPoint = Vector2.new(1, 0),
				BackgroundColor3 = Color3.fromRGB(237, 236, 231),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -8, 0, 55),
				Size = UDim2.new(0, 68, 0, 20),
				AutoButtonColor = false,
				Text = "",
				ZIndex = 26,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Creator("UIStroke", {
						Color = col,
						Transparency = 0.50,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}),
					Creator("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.new(r * 0.26, g * 0.26, b * 0.26)),
							ColorSequenceKeypoint.new(1, Color3.new(r * 0.08, g * 0.08, b * 0.08)),
						}),
						Rotation = 90,
					}),
				}
			}, Card)

			local SocialBtnLabel = Creator("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "COPY LINK",
				TextColor3 = col,
				TextSize = 9,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 27,
			}, SocialBtn)

			local SocialBtnStroke = SocialBtn:FindFirstChildOfClass("UIStroke")

			SocialBtn.MouseEnter:Connect(function()
				UISettings:Tween(SocialBtn, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.12, Enum.EasingStyle.Quint)
				UISettings:Tween(SocialBtnStroke, { Transparency = 0.15 }, 0.12)
			end)
			SocialBtn.MouseLeave:Connect(function()
				UISettings:Tween(SocialBtn, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.18, Enum.EasingStyle.Quint)
				UISettings:Tween(SocialBtnStroke, { Transparency = 0.50 }, 0.18)
			end)

			local capturedUrl  = socialUrl
			local capturedName = name

			SocialBtn.MouseButton1Click:Connect(function()
				CircleClick(SocialBtn, Mouse.X, Mouse.Y)
				pcall(function() (setclipboard or toclipboard)(capturedUrl) end)
				SocialBtnLabel.Text = "COPIED"
				SocialBtnLabel.TextColor3 = Color3.fromRGB(25, 115, 62)
				UISettings:Tween(SocialBtn, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.12, Enum.EasingStyle.Quint)
				task.delay(1.4, function()
					SocialBtnLabel.Text = "COPY LINK"
					SocialBtnLabel.TextColor3 = col
					UISettings:Tween(SocialBtn, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.25, Enum.EasingStyle.Quint)
				end)
				Library.Notification:Notify({
					Title = capturedName,
					Description = "Profile link copied to clipboard!",
				}, { Time = 2 })
			end)
		end

		local CardHoverBtn = Creator("TextButton", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, socialUrl ~= "" and 54 or cardH),
			Text = "",
			ZIndex = 28,
			AutoButtonColor = false,
		}, Card)

		CardHoverBtn.MouseEnter:Connect(function()
			UISettings:Tween(Card, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.14, Enum.EasingStyle.Quint)
			UISettings:Tween(CardStroke, { Transparency = 0.28 }, 0.14)
			UISettings:Tween(AvatarCircle, {
				Size = UDim2.new(0, 39, 0, 39),
				Position = UDim2.new(0, 11, 0, 9),
			}, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end)
		CardHoverBtn.MouseLeave:Connect(function()
			UISettings:Tween(Card, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.20, Enum.EasingStyle.Quint)
			UISettings:Tween(CardStroke, { Transparency = 0.65 }, 0.20)
			UISettings:Tween(AvatarCircle, {
				Size = UDim2.new(0, 36, 0, 36),
				Position = UDim2.new(0, 12, 0, 10),
			}, 0.20, Enum.EasingStyle.Quint)
		end)
	end

		Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(245, 240, 206),
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 23,
		["Children"] = {
			Creator("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.12, 0),
					NumberSequenceKeypoint.new(0.88, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		}
	}, CreditsScroll)

	local CommHeader = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 22),
		ZIndex = 23,
	}, CreditsScroll)

	Creator("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 0, 4),
		Size = UDim2.new(1, 0, 0, 14),
		Font = Enum.Font.GothamBold,
		Text = "COMMUNITY",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 24,
	}, CommHeader)
	function F.MakePremiumSocialCard(parent, config)
		local ac   = config.AccentColor
		local r, g, b = ac.R, ac.G, ac.B

		local Card = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 72),
			ZIndex = 23,
			ClipsDescendants = true,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 12) }),
			}
		}, parent)
		Creator("Frame", {
			BackgroundColor3 = ac,
			BackgroundTransparency = 0.88,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 0),
			ZIndex = 23,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 12) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.new(r * 0.6, g * 0.6, b * 0.6)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
					}),
					Rotation = 135,
				}),
			}
		}, Card)
		Creator("UIStroke", {
			Color = ac,
			Transparency = 0.65,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, Card)
		Creator("Frame", {
			BackgroundColor3 = ac,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, 10),
			Size = UDim2.new(0, 3, 1, -20),
			ZIndex = 25,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
						ColorSequenceKeypoint.new(1, ac),
					}),
					Rotation = 90,
				}),
			}
		}, Card)
		local IconCircle = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BorderSizePixel = 0,
			Position = UDim2.new(0, 14, 0.5, -20),
			Size = UDim2.new(0, 40, 0, 40),
			ZIndex = 25,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIStroke", {
					Color = ac,
					Transparency = 0.40,
					Thickness = 1.5,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("ImageLabel", {
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, 0, 0.5, 0),
					Size = UDim2.new(0, 20, 0, 20),
					Image = config.IconImg,
					ImageColor3 = ac,
					ZIndex = 26,
				}),
			}
		}, Card)

		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 64, 0, 14),
			Size = UDim2.new(1, -160, 0, 18),
			Font = Enum.Font.FredokaOne,
			Text = config.Label,
			TextColor3 = Color3.fromRGB(40, 39, 35),
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 25,
		}, Card)
		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 64, 0, 34),
			Size = UDim2.new(1, -160, 0, 12),
			Font = Enum.Font.Gotham,
			Text = config.SubLabel,
			TextColor3 = Color3.new(r * 0.80, g * 0.80, b * 0.80),
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 25,
		}, Card)
		local Badge = Creator("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 68, 0, 28),
			AutoButtonColor = false,
			Text = "",
			ZIndex = 26,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Creator("UIStroke", {
					Color = ac,
					Transparency = 0.45,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.new(r * 0.28, g * 0.28, b * 0.28)),
						ColorSequenceKeypoint.new(1, Color3.new(r * 0.10, g * 0.10, b * 0.10)),
					}),
					Rotation = 90,
				}),
			}
		}, Card)

		local BadgeLabel = Creator("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Font = Enum.Font.GothamBold,
			Text = config.BadgeText or "COPY",
			TextColor3 = ac,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 27,
		}, Badge)

		local BadgeStroke = Badge:FindFirstChildOfClass("UIStroke")
		local CardStroke  = Card:FindFirstChildOfClass("UIStroke")
		local CardBtn = Creator("TextButton", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			ZIndex = 28,
			AutoButtonColor = false,
		}, Card)

		CardBtn.MouseEnter:Connect(function()
			UISettings:Tween(Card, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.14, Enum.EasingStyle.Quint)
			UISettings:Tween(CardStroke, { Transparency = 0.30 }, 0.14)
			UISettings:Tween(IconCircle, { Size = UDim2.new(0, 43, 0, 43), Position = UDim2.new(0, 12, 0.5, -21) }, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end)
		CardBtn.MouseLeave:Connect(function()
			UISettings:Tween(Card, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.20, Enum.EasingStyle.Quint)
			UISettings:Tween(CardStroke, { Transparency = 0.65 }, 0.20)
			UISettings:Tween(IconCircle, { Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 14, 0.5, -20) }, 0.20, Enum.EasingStyle.Quint)
		end)

		Badge.MouseEnter:Connect(function()
			UISettings:Tween(Badge, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.12, Enum.EasingStyle.Quint)
			UISettings:Tween(BadgeStroke, { Transparency = 0.15 }, 0.12)
		end)
		Badge.MouseLeave:Connect(function()
			UISettings:Tween(Badge, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.18, Enum.EasingStyle.Quint)
			UISettings:Tween(BadgeStroke, { Transparency = 0.45 }, 0.18)
		end)
		local function HandleClick()
			CircleClick(Badge, Mouse.X, Mouse.Y)
			pcall(function() (setclipboard or toclipboard)(config.CopyText) end)
			BadgeLabel.Text = "COPIED"
			BadgeLabel.TextColor3 = Color3.fromRGB(25, 115, 62)
			UISettings:Tween(Badge, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.12, Enum.EasingStyle.Quint)
			UISettings:Tween(BadgeStroke, { Transparency = 0.0 }, 0.12)
			UISettings:Tween(CardStroke, { Transparency = 0.15 }, 0.12)
			task.delay(1.4, function()
				BadgeLabel.Text = config.BadgeText or "COPY"
				BadgeLabel.TextColor3 = ac
				UISettings:Tween(Badge, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.35, Enum.EasingStyle.Quint)
				UISettings:Tween(BadgeStroke, { Transparency = 0.45 }, 0.35)
				UISettings:Tween(CardStroke, { Transparency = 0.65 }, 0.35)
			end)
			if config.OnClick then config.OnClick(config.CopyText) end
		end

		Badge.MouseButton1Click:Connect(HandleClick)
		CardBtn.MouseButton1Click:Connect(HandleClick)

		return Card
	end
	F.MakePremiumSocialCard(CreditsScroll, {
		Label = "TikTok",
		SubLabel = "@trustmenotcondom",
		IconImg = "http://www.roblox.com/asset/?id=14620084334",
		AccentColor= Color3.fromRGB(245, 220, 48),
		BadgeText  = "COPY",
		CopyText= "https://www.tiktok.com/@trustmenotcondom?_t=ZS-8syewdU3Bxq&_r=1",
		OnClick = function()
			Library.Notification:Notify({
				Title = "TikTok",
				Description = "TikTok link copied to clipboard.",
			}, { Time = 2 })
		end,
	})

	F.MakePremiumSocialCard(CreditsScroll, {
		Label = "Discord",
		SubLabel = "discord.gg/YEvpu5St2Z",
		IconImg = "rbxassetid://129297846250682",
		AccentColor= Color3.fromRGB(114, 137, 255),
		BadgeText = "COPY",
		CopyText = "https://discord.gg/YEvpu5St2Z",
		OnClick = function()
			Library.Notification:Notify({
				Title = "Discord",
				Description = "Discord invite copied to clipboard.",
			}, { Time = 3 })
		end,
	})

	local _, SettingsScroll, _, OpenSettings, CloseSettings, IsSettingsOpen = F.MakeOverlay("Settings",
		"rbxassetid://81151604784579", 270, 270, nil)
	local _, SaveScroll, _, OpenSave, CloseSave, IsSaveOpen = F.MakeOverlay("Save Manager",
		"rbxassetid://7733715400", 270, 270, nil)
	CreditsBtn.MouseButton1Click:Connect(function()
		CircleClick(CreditsBtn, Mouse.X, Mouse.Y)
		if IsSettingsOpen and IsSettingsOpen() then CloseSettings() end
		if IsSaveOpen and IsSaveOpen() then CloseSave() end
		OpenCredits()
	end)
	function CloseFullLock()
		if IsFullLocked() and FullLockOverlay then
			FullLockOverlay.Visible = true
		end
	end

	function F.MakeMiniToggle(parent, labelText, settingKey, defaultVal, zBase, locked, onChange)
		zBase = zBase or 23
		local isTogLocked = locked and not F.HasKeyAccess()
		if isTogLocked then
			SaveSystem:Save(settingKey, false)
		end
		local saved = SaveSystem:Get(settingKey, defaultVal)
		if isTogLocked then
			saved = false
		end

		local row = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0.20,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 34),
			ZIndex = zBase,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			}
		}, parent)

		local rowStroke = Creator("UIStroke", {
			Color = Color3.fromRGB(245, 220, 48),
			Transparency = (saved and not isTogLocked) and 0.45 or 0.82,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, row)

		local accentPill = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(245, 240, 206),
			BackgroundTransparency = (saved and not isTogLocked) and 0 or 0.8,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0.5, -10),
			Size = UDim2.new(0, 3, 0, 20),
			ZIndex = zBase + 1,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
					}),
					Rotation = 90,
				}),
			}
		}, row)

		local labelEl = Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 0, 0),
			Size = UDim2.new(1, -70, 1, 0),
			Font = Enum.Font.GothamBold,
			Text = labelText .. (isTogLocked and " (Premium)" or ""),
			TextColor3 = (saved and not isTogLocked) and Color3.fromRGB(92, 89, 78) or Color3.fromRGB(92, 89, 78),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = zBase + 1,
		}, row)

		if isTogLocked then
			Creator("ImageLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -54, 0.5, 0),
				Size = UDim2.new(0, 12, 0, 12),
				Image = "rbxassetid://7733992528",
				ImageColor3 = Color3.fromRGB(245, 220, 48),
				ZIndex = zBase + 3,
			}, row)
		end

		local TogBG = Creator("Frame", {
			BackgroundColor3 = (saved and not isTogLocked) and Color3.fromRGB(245, 240, 206) or Color3.fromRGB(237, 236, 231),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 38, 0, 20),
			BorderSizePixel = 0,
			ZIndex = zBase + 2,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
			}
		}, row)

		local trackStroke = Creator("UIStroke", {
			Color = Color3.fromRGB(245, 220, 48),
			Transparency = (saved and not isTogLocked) and 0.40 or 0.72,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, TogBG)

		local TogDot = Creator("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = (saved and not isTogLocked) and UDim2.new(0, 20, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.new(0, 14, 0, 14),
			BorderSizePixel = 0,
			ZIndex = zBase + 3,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0,
							(saved and not isTogLocked) and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
						ColorSequenceKeypoint.new(1,
							(saved and not isTogLocked) and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
					}),
					Rotation = 135,
				}),
			}
		}, TogBG)
		local dotGrad = TogDot:FindFirstChildOfClass("UIGradient")

		local TogBtn = Creator("TextButton", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			ZIndex = zBase + 4,
		}, row)

		local state = saved
		TogBtn.MouseButton1Click:Connect(function()
			if isTogLocked then
				Library.Notification:Notify({
					Title = "Premium Only",
					Description = "This feature requires a premium key.",
				}, { Time = 3 })
				return
			end
			state = not state
			UISettings:Tween(TogDot, { Position = state and UDim2.new(0, 20, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, 0.22,
				Enum.EasingStyle.Back)
			UISettings:Tween(TogBG,
				{ BackgroundColor3 = state and Color3.fromRGB(245, 240, 206) or Color3.fromRGB(237, 236, 231) }, 0.20,
				Enum.EasingStyle.Quint)
			UISettings:Tween(trackStroke, { Transparency = state and 0.40 or 0.72 }, 0.20)
			UISettings:Tween(rowStroke, { Transparency = state and 0.45 or 0.82 }, 0.20)
			UISettings:Tween(accentPill, { BackgroundTransparency = state and 0 or 0.8 }, 0.20)
			UISettings:Tween(labelEl,
				{ TextColor3 = state and Color3.fromRGB(92, 89, 78) or Color3.fromRGB(92, 89, 78) }, 0.20)
			if dotGrad then
				dotGrad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, state and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, state and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
				})
			end
			SaveSystem:Save(settingKey, state)
			if typeof(onChange) == "function" then
				pcall(onChange, state)
			end
		end)

		return function() return state end
	end

	function F.MakeMiniSlider(parent, labelText, settingKey, min, max, defaultVal, step, onChange, zBase, deferApply)
		zBase = zBase or 23
		step = step or 0.05
		deferApply = deferApply == true
		SaveSystem:RegisterKey(settingKey)

		local saved = SaveSystem:Get(settingKey, defaultVal)
		if saved ~= nil then defaultVal = saved end
		defaultVal = math.clamp(defaultVal, min, max)

		local thumbSize = IsMobileDevice and 16 or 12
		local thumbDragSize = IsMobileDevice and 20 or 14

		local function round(val)
			return math.floor(val / step + 0.5) * step
		end

		local function formatScale(val)
			return math.floor(val * 100 + 0.5) .. "%"
		end

		local parentScroll
		local scrollAncestor = parent
		while scrollAncestor do
			if scrollAncestor:IsA("ScrollingFrame") then
				parentScroll = scrollAncestor
				break
			end
			scrollAncestor = scrollAncestor.Parent
		end

		local row = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0.20,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, IsMobileDevice and 52 or 48),
			Active = true,
			ZIndex = zBase,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			}
		}, parent)

		Creator("UIStroke", {
			Color = Color3.fromRGB(245, 220, 48),
			Transparency = 0.70,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, row)

		Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(245, 240, 206),
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0.5, -12),
			Size = UDim2.new(0, 3, 0, 24),
			ZIndex = zBase + 1,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
					}),
					Rotation = 90,
				}),
			}
		}, row)

		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 0, 6),
			Size = UDim2.new(1, -70, 0, 14),
			Font = Enum.Font.GothamBold,
			Text = labelText,
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = zBase + 1,
		}, row)

		local ValueLabel = Creator("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 6),
			Size = UDim2.new(0, 44, 0, 14),
			Font = Enum.Font.GothamBold,
			Text = formatScale(defaultVal),
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = zBase + 1,
		}, row)

		local BGSlider = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0.10,
			Position = UDim2.new(0, 12, 0, IsMobileDevice and 30 or 28),
			Size = UDim2.new(1, -24, 0, IsMobileDevice and 14 or 10),
			Active = true,
			ZIndex = zBase + 2,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Transparency = 0.72,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
			}
		}, row)

		local SliderFill = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(245, 240, 206),
			BackgroundTransparency = 0,
			Size = UDim2.new((defaultVal - min) / (max - min), 0, 1, 0),
			ZIndex = zBase + 3,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
					}),
				}),
			}
		}, BGSlider)

		local Thumb = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new((defaultVal - min) / (max - min), 0, 0.5, 0),
			Size = UDim2.new(0, thumbSize, 0, thumbSize),
			Active = true,
			ZIndex = zBase + 4,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Transparency = 0.30,
					Thickness = 1.5,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
			}
		}, BGSlider)

		Creator("TextButton", {
			Name = "TouchHitbox",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, math.max(thumbSize + 14, 28), 0, math.max(thumbSize + 14, 28)),
			Text = "",
			ZIndex = zBase + 5,
		}, Thumb)

		local currentValue = defaultVal
		local dragging = false
		local activeInputType = nil

		local function NotifyChange(value, isFinal)
			if not onChange then return end
			if deferApply then
				onChange(value, isFinal)
			elseif isFinal then
				onChange(value, true)
			end
		end

		local function SetSlider(value, isFinal)
			isFinal = isFinal ~= false
			value = round(math.clamp(value, min, max))
			currentValue = value
			local ratio = (value - min) / (max - min)
			local fillSize = UDim2.new(ratio, 0, 1, 0)
			local thumbPos = UDim2.new(ratio, 0, 0.5, 0)
			if isFinal then
				UISettings:Tween(SliderFill, { Size = fillSize }, 0.12, Enum.EasingStyle.Quint)
				UISettings:Tween(Thumb, { Position = thumbPos }, 0.12, Enum.EasingStyle.Quint)
			else
				SliderFill.Size = fillSize
				Thumb.Position = thumbPos
			end
			ValueLabel.Text = formatScale(value)
			if isFinal then SaveSystem:Save(settingKey, value) end
			NotifyChange(value, isFinal)
		end

		local function LiveSlider(x)
			local rel = math.clamp((x - BGSlider.AbsolutePosition.X) / BGSlider.AbsoluteSize.X, 0, 1)
			SetSlider(min + (max - min) * rel, false)
		end

		local activeDragInput = nil

		local function EndDrag(input)
			if not dragging then return end
			if input ~= activeDragInput then return end
			dragging = false
			activeDragInput = nil
			activeInputType = nil
			OverlayDragLock = false
			if parentScroll then parentScroll.ScrollingEnabled = true end
			UISettings:Tween(Thumb, { Size = UDim2.new(0, thumbSize, 0, thumbSize) }, 0.15, Enum.EasingStyle.Quint)
			SaveSystem:Save(settingKey, currentValue)
			NotifyChange(currentValue, true)
		end

		local function BeginDrag(input)
			if activeDragInput ~= nil then return end
			if input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = true
				activeDragInput = input
				activeInputType = input.UserInputType
				OverlayDragLock = true
				if parentScroll then parentScroll.ScrollingEnabled = false end
				LiveSlider(input.Position.X)
				UISettings:Tween(Thumb, { Size = UDim2.new(0, thumbDragSize, 0, thumbDragSize) }, 0.12, Enum.EasingStyle.Back)
			end
		end

		BGSlider.InputBegan:Connect(BeginDrag)
		Thumb.InputBegan:Connect(BeginDrag)
		local touchHitbox = Thumb:FindFirstChild("TouchHitbox")
		if touchHitbox then touchHitbox.InputBegan:Connect(BeginDrag) end
		row.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch
				or input.UserInputType == Enum.UserInputType.MouseButton1 then
				local relY = input.Position.Y - row.AbsolutePosition.Y
				if relY >= (IsMobileDevice and 26 or 24) then BeginDrag(input) end
			end
		end)
		UIS.InputChanged:Connect(function(input)
			if not dragging or not activeDragInput then return end
			if input == activeDragInput
				or (activeDragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
				LiveSlider(input.Position.X)
			end
		end)
		UIS.InputEnded:Connect(function(input)
			if input == activeDragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				EndDrag(input)
			end
		end)

		SetSlider(defaultVal, true)

		return function() return currentValue end
	end

	function F.MakeKeybindRow(parent, labelText, settingKey, defaultKey)
		local row = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0.20,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 34),
			ZIndex = 23,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			}
		}, parent)

		Creator("UIStroke", {
			Color = Color3.fromRGB(245, 220, 48),
			Transparency = 0.70,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, row)

		Creator("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 14, 0, 0),
			Size = UDim2.new(1, -90, 1, 0),
			Font = Enum.Font.GothamBold,
			Text = labelText,
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 24,
		}, row)

		KeybindValueLabel = Creator("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0, 72, 0, 14),
			Font = Enum.Font.GothamBold,
			Text = UIKeybindCode.Name,
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = 10,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 24,
		}, row)

		local BindBtn = Creator("TextButton", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Text = "",
			ZIndex = 25,
		}, row)

		BindBtn.MouseButton1Click:Connect(function()
			uiKeybindListening = true
			KeybindValueLabel.Text = "..."
		end)
	end

	local GetAutoSave = F.MakeMiniToggle(SettingsScroll, "Auto Save changes", "_opt_AutoSave", true)
	F.MakeMiniSlider(
		SettingsScroll,
		"UI Scale",
		"_opt_UIScale",
		UIScaleMin,
		UIScaleMax,
		UIScaleDefault,
		UIScaleStep,
		function(value, isFinal)
			if isFinal then
				F.ApplyUIScale(value)
			else
				F.SetUIScalePreview(value)
			end
		end,
		nil,
		true
	)
	F.MakeKeybindRow(SettingsScroll, "UI Keybind", "_opt_UIKeybind", "RightControl")

	local LangOrder = { "English", "Vietnamese" }

	local ITEM_H = 26
	local PADDING = 3
	local LIST_PAD = 8
	local MAX_VISIBLE = 4
	local SEARCH_H = 0
	local SEARCH_GAP = 0
	local SIDE_PAD = 10

	local LangSearch = ""
	local listOpen = false

	local LangRow = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 34),
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.70,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 14, 0, 0),
				Size = UDim2.new(0.45, 0, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "Language",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}),
		}
	}, SettingsScroll)

	local savedLang = SaveSystem:Get("_opt_Language", "English")
	if not TranslationData.Languages[savedLang] then savedLang = "English" end
	LangRow.LayoutOrder = -20

	local LangSelectedText = Creator("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -30, 0.5, 0),
		Size = UDim2.new(0, 130, 0, 20),
		Font = Enum.Font.GothamBold,
		Text = savedLang == "Vietnamese" and "Tiếng Việt" or savedLang,
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 24,
	}, LangRow)

	Creator("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 14, 0, 14),
		Font = Enum.Font.GothamBold,
		Text = "›",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 14,
		ZIndex = 24,
	}, LangRow)

	local LangDropdownHolder = Creator("Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(1, -(SIDE_PAD * 2), 0, 0),
		ClipsDescendants = true,
		ZIndex = 24,
	}, SettingsScroll)
	LangDropdownHolder.LayoutOrder = -19

	local LangSearchBox = Creator("TextBox", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.10,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(1, 0, 0, SEARCH_H),
		Font = Enum.Font.GothamBold,
		PlaceholderText = "Search language...",
		Text = "",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		PlaceholderColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 11,
		ClearTextOnFocus = false,
		Visible = false,
		ZIndex = 30,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.20,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIPadding", {
				PaddingLeft  = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
			}),
		}
	}, LangDropdownHolder)

	local LangListFrame = Creator("ScrollingFrame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0, SEARCH_H + SEARCH_GAP),
		Size = UDim2.new(1, 0, 0, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ClipsDescendants = true,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.55,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, LangDropdownHolder)

	Creator("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, PADDING),
	}, LangListFrame)

	Creator("UIPadding", {
		PaddingTop    = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
		PaddingLeft   = UDim.new(0, 4),
		PaddingRight  = UDim.new(0, 4),
	}, LangListFrame)
	function F.GetFilteredLanguages()
		if LangSearch == "" then
			return table.clone(LangOrder)
		end
		local query = string.lower(LangSearch)
		local results = {}
		for _, name in ipairs(LangOrder) do
			if string.find(string.lower(name), query, 1, true) then
				table.insert(results, name)
			end
		end
		return results
	end
	function F.CalcListHeight(count)
		local visible = math.min(count, MAX_VISIBLE)
		if visible == 0 then return 0 end
		return LIST_PAD + visible * ITEM_H + (visible - 1) * PADDING
	end

	function F.SetCanvasHeight(count)
		local full = LIST_PAD + count * ITEM_H + math.max(count - 1, 0) * PADDING
		local viewH = UnscaledLayout(LangListFrame.AbsoluteSize.Y)
		local needsScroll = full > viewH + 1
		LangListFrame.CanvasSize = UDim2.new(0, 0, 0, needsScroll and full or 0)
		LangListFrame.ScrollingEnabled = needsScroll
		LangListFrame.ElasticBehavior = Enum.ElasticBehavior.Never
		if not needsScroll then
			LangListFrame.CanvasPosition = Vector2.new(0, 0)
		end
	end
	function F.BuildLangItems()
		for _, v in ipairs(LangListFrame:GetChildren()) do
			if v:IsA("TextButton") then v:Destroy() end
		end

		local currentLang = SaveSystem:Get("_opt_Language", "English")
		local filtered = F.GetFilteredLanguages()

		for order, name in ipairs(filtered) do
			local isSelected = (name == currentLang)

			local Item = Creator("TextButton", {
				BackgroundColor3    = isSelected and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231),
				BackgroundTransparency = isSelected and 0.20 or 0.50,
				BorderSizePixel = 0,
				Size = UDim2.new(1, -2, 0, ITEM_H),
				LayoutOrder = order,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 25,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
					Creator("UIStroke", {
						Color = Color3.fromRGB(245, 220, 48),
						Transparency = isSelected and 0.42 or 0.82,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}),
					Creator("Frame", {
						BackgroundColor3 = Color3.fromRGB(245, 240, 206),
						BackgroundTransparency = isSelected and 0 or 1,
						BorderSizePixel = 0,
						Position = UDim2.new(0, 0, 0.5, -9),
						Size = UDim2.new(0, 3, 0, 18),
						ZIndex = 26,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) })
						}
					}),
					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 12, 0, 0),
						Size = UDim2.new(1, -24, 1, 0),
						Font = Enum.Font.GothamBold,
						Text = name == "Vietnamese" and "Tiếng Việt" or name,
						TextColor3 = isSelected and Color3.fromRGB(92, 89, 78) or Color3.fromRGB(92, 89, 78),
						TextSize = 11,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 26,
					}),
				}
			}, LangListFrame)

			Item.MouseButton1Click:Connect(function()
				SaveSystem:Save("_opt_Language", name)
				LangSelectedText.Text = name == "Vietnamese" and "Tiếng Việt" or name
				listOpen = false
				LangSearch = ""
				LangSearchBox.Text = ""
				LangSearchBox.Visible = false
				F.BuildLangItems()

				local listH = F.CalcListHeight(#F.GetFilteredLanguages())
				LangListFrame.Size = UDim2.new(1, 0, 0, listH)

				UISettings:Tween(LangDropdownHolder, { Size = UDim2.new(1, -(SIDE_PAD * 2), 0, 0) }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				UISettings:Tween(LangListFrame, { Size = UDim2.new(1, 0, 0, 0) }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

				ApplyTranslation(TranslationData.Languages[name] or "en")
				ScheduleRefreshAllLayouts()
			end)
		end

		F.SetCanvasHeight(#filtered)
	end
	LangSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		LangSearch = LangSearchBox.Text
		F.BuildLangItems()

		if listOpen then
			local filtered = F.GetFilteredLanguages()
			local listH = F.CalcListHeight(#filtered)

			LangListFrame.Size = UDim2.new(1, 0, 0, listH)
			LangDropdownHolder.Size = UDim2.new(1, -(SIDE_PAD * 2), 0, SEARCH_H + SEARCH_GAP + listH)
		end
	end)

	F.BuildLangItems()

	local LangRowBtn = Creator("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Text = "",
		ZIndex = 25,
	}, LangRow)

	LangRowBtn.MouseButton1Click:Connect(function()
		listOpen = not listOpen
		LangSearch = ""
		LangSearchBox.Text = ""
		LangSearchBox.Visible = false

		F.BuildLangItems()

		local filtered = F.GetFilteredLanguages()
		local listH = F.CalcListHeight(#filtered)
		local targetH = listOpen and (SEARCH_H + SEARCH_GAP + listH) or 0
		local ease = listOpen and Enum.EasingDirection.Out or Enum.EasingDirection.In

		UISettings:Tween(LangDropdownHolder, { Size = UDim2.new(1, -(SIDE_PAD * 2), 0, targetH) }, 0.25, Enum.EasingStyle.Quint, ease)
		UISettings:Tween(LangListFrame, { Size = UDim2.new(1, 0, 0, listH) }, 0.25, Enum.EasingStyle.Quint, ease)
	end)


	Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(245, 240, 206),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 23,
		["Children"] = {
			Creator("UIGradient", {
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.15, 0),
					NumberSequenceKeypoint.new(0.85, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}),
		}
	}, SettingsScroll)

	SaveSystem.IsAutoSave = GetAutoSave

	local OpenSavePanelBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 36),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.55,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 12, 0, 0),
				Size = UDim2.new(1, -40, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "Open Save Manager",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				Size = UDim2.new(0, 16, 0, 16),
				Font = Enum.Font.GothamBold,
				Text = "›",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 14,
				ZIndex = 24,
			}),
		}
	}, SettingsScroll)

	Util.BindHover(
		OpenSavePanelBtn,
		{ BackgroundColor3 = Color3.fromRGB(245, 240, 206) },
		{ BackgroundColor3 = Color3.fromRGB(237, 236, 231) },
		{ Transparency = 0.12 },
		{ Transparency = 0.55 },
		OpenSavePanelBtn:FindFirstChildOfClass("UIStroke")
	)
	OpenSavePanelBtn.MouseButton1Click:Connect(function()
		CircleClick(OpenSavePanelBtn, Mouse.X, Mouse.Y)
		CloseSettings()
		OpenSave()
	end)

	Creator("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		Font = Enum.Font.Gotham,
		Text = "Saves are stored per Roblox account",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 9,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, SettingsScroll)

	local SaveSlots = SaveSystem:Get("_saveSlots", {})
	local SlotFrames = {}
	local OpenedSlotIndex = nil
	local PanelOpen = false
	local PreviewFilterText = ""

	local ProfileStatsCard = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 52),
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.65,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
				}),
				Rotation = 135,
			}),
		}
	}, SaveScroll)

	local AccountLabel = Creator("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 7),
		Size = UDim2.new(1, -20, 0, 16),
		Font = Enum.Font.GothamBold,
		RichText = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = string.format('Account: <font color="#C084FC"><b>%s</b></font>', SaveSystem:GetPlayerName()),
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
	}, ProfileStatsCard)

	local ActiveProfileLabel = Creator("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 26),
		Size = UDim2.new(1, -20, 0, 16),
		Font = Enum.Font.Gotham,
		RichText = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = string.format('Profile: <font color="#C084FC"><b>%s</b></font>  •  ID: <font color="#34D399">%s</font>', SaveSystem.ActiveProfile or "[Auto]", SaveSystem:GetGameId()),
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
	}, ProfileStatsCard)

	local QuickActionsRow = Creator("Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 28),
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
		}
	}, SaveScroll)

	local QuickSaveBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(245, 240, 206),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Size = UDim2.new(1 / 3, -3, 1, 0),
		Text = "Quick Save",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		LayoutOrder = 1,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.60,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, QuickActionsRow)

	local ResetDefaultsBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Size = UDim2.new(1 / 3, -3, 1, 0),
		Text = "Reset All",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		LayoutOrder = 2,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.65,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, QuickActionsRow)

	local ClearSavedBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Size = UDim2.new(1 / 3, -3, 1, 0),
		Text = "Clear All",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		LayoutOrder = 3,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.65,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, QuickActionsRow)

	QuickSaveBtn.MouseEnter:Connect(function() UISettings:Tween(QuickSaveBtn, { BackgroundTransparency = 0.15 }, 0.12) end)
	QuickSaveBtn.MouseLeave:Connect(function() UISettings:Tween(QuickSaveBtn, { BackgroundTransparency = 0.35 }, 0.18) end)
	ResetDefaultsBtn.MouseEnter:Connect(function() UISettings:Tween(ResetDefaultsBtn, { BackgroundTransparency = 0.20 }, 0.12) end)
	ResetDefaultsBtn.MouseLeave:Connect(function() UISettings:Tween(ResetDefaultsBtn, { BackgroundTransparency = 0.40 }, 0.18) end)
	ClearSavedBtn.MouseEnter:Connect(function() UISettings:Tween(ClearSavedBtn, { BackgroundTransparency = 0.20 }, 0.12) end)
	ClearSavedBtn.MouseLeave:Connect(function() UISettings:Tween(ClearSavedBtn, { BackgroundTransparency = 0.40 }, 0.18) end)

	QuickSaveBtn.MouseButton1Click:Connect(function()
		CircleClick(QuickSaveBtn, Mouse.X, Mouse.Y)
		local snapshot = SaveSystem:GetSnapshot()
		local slots = SaveSystem:Get("_saveSlots", {})
		local activeTarget = SaveSystem.ActiveProfile or "[Auto]"
		local found = false
		for _, s in ipairs(slots) do
			if s.name == activeTarget then
				s.data = snapshot
				s.updated = os.date("%Y-%m-%d %H:%M")
				found = true
				break
			end
		end
		if not found then
			table.insert(slots, {
				name = activeTarget,
				data = snapshot,
				created = os.date("%Y-%m-%d %H:%M"),
				updated = os.date("%Y-%m-%d %H:%M")
			})
		end
		SaveSystem:Save("_saveSlots", slots)
		Library.Notification:Notify({
			Title = "Save Manager",
			Description = 'Saved state to "' .. activeTarget .. '".',
		}, { Time = 2 })
		RefreshSlots()
	end)

	ResetDefaultsBtn.MouseButton1Click:Connect(function()
		CircleClick(ResetDefaultsBtn, Mouse.X, Mouse.Y)
		SaveSystem:ResetToDefaults(true)
		Library.Notification:Notify({
			Title = "Save Manager",
			Description = "All controls have been reset to default values.",
		}, { Time = 3 })
	end)

	ClearSavedBtn.MouseButton1Click:Connect(function()
		CircleClick(ClearSavedBtn, Mouse.X, Mouse.Y)
		SaveSystem:ClearAll()
		SaveSystem:Save("_saveSlots", {})
		SaveSystem:Save("_autoLoadTarget", nil)
		SaveSystem.ActiveProfile = "[Auto]"
		if ActiveProfileLabel then
			ActiveProfileLabel.Text = 'Active Profile: <font color="#C084FC"><b>[Auto]</b></font>'
		end
		RefreshSlots()
		Library.Notification:Notify({
			Title = "Save Manager",
			Description = "All saved profiles and data have been cleared.",
		}, { Time = 3 })
	end)

	local SettingsPage = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 22,
		["Children"] = {
			Creator("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
			Creator("UIPadding", {
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 4),
			}),
		}
	}, SaveScroll)

	local SlotPage = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		ZIndex = 22,
		["Children"] = {
			Creator("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
		}
	}, SaveScroll)

	local BackBar = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 26),
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 1,
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.60,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 8, 0, 0),
				Size = UDim2.new(0, 16, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "‹",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 24,
			}),
			Creator("TextLabel", {
				Name = "BackLabel",
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 28, 0, 0),
				Size = UDim2.new(1, -34, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "Back to Profiles",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}),
		}
	}, SlotPage)

	local DetailContent = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
			Creator("UIPadding", {
				PaddingTop = UDim.new(0, 4),
				PaddingBottom = UDim.new(0, 4),
			}),
		}
	}, SlotPage)

	function F.SectionLabel(text, layoutOrder)
		return Creator("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 13),
			LayoutOrder = layoutOrder,
			Font = Enum.Font.GothamBold,
			Text = text,
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = 9,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 24,
		}, DetailContent)
	end

	F.SectionLabel("PROFILE NAME", 1)

	local NameRow = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 2,
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.68,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, DetailContent)

	local NameInput = Creator("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 10, 0, 0),
		Size = UDim2.new(1, -70, 1, 0),
		Font = Enum.Font.GothamBold,
		Text = "",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		PlaceholderText = "Enter profile name...",
		PlaceholderColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 24,
	}, NameRow)

	local NameSaveBtn = Creator("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.fromRGB(245, 240, 206),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.new(0, 54, 0, 20),
		Text = "Rename",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 25,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.50,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, NameRow)

	F.SectionLabel("AUTO LOAD SETTING", 3)

	local AutoRow = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 30),
		LayoutOrder = 4,
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.68,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 10, 0, 0),
				Size = UDim2.new(1, -60, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = "Auto Load this Profile on Game Start",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}),
		}
	}, DetailContent)

	local AutoTogBG = Creator("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BorderSizePixel = 0,
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 36, 0, 18),
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.70,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, AutoRow)

	local AutoDot = Creator("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.new(0, 12, 0, 12),
		BorderSizePixel = 0,
		ZIndex = 25,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
			Creator("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
				}),
				Rotation = 135,
			}),
		}
	}, AutoTogBG)

	local AutoTogBtn = Creator("TextButton", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Text = "",
		ZIndex = 26,
	}, AutoRow)

	F.SectionLabel("DATA INSPECTOR & PREVIEW", 5)

	local PreviewSearchBox = Creator("TextBox", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 22),
		LayoutOrder = 6,
		Font = Enum.Font.Gotham,
		PlaceholderText = "Search saved keys...",
		PlaceholderColor3 = Color3.fromRGB(92, 89, 78),
		Text = "",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.75,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIPadding", { PaddingLeft = UDim.new(0, 8) }),
		}
	}, DetailContent)

	local PreviewScroll = Creator("ScrollingFrame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 74),
		LayoutOrder = 7,
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.72,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 2),
			}),
			Creator("UIPadding", {
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 6),
				PaddingTop = UDim.new(0, 5),
				PaddingBottom = UDim.new(0, 5),
			}),
		}
	}, DetailContent)

	F.SectionLabel("ACTIONS", 8)

	local ActionRow1 = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 26),
		LayoutOrder = 9,
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
		}
	}, DetailContent)

	local LoadPanelBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(245, 240, 206),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(0.5, -2, 1, 0),
		LayoutOrder = 1,
		Text = "Load & Apply",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.50,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, ActionRow1)

	local OverwriteBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(0.5, -2, 1, 0),
		LayoutOrder = 2,
		Text = "Overwrite Current",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.50,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, ActionRow1)

	local ActionRow2 = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 26),
		LayoutOrder = 10,
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
		}
	}, DetailContent)

	local DuplicateBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(1 / 3, -3, 1, 0),
		LayoutOrder = 1,
		Text = "Clone",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.65,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, ActionRow2)

	local ShareBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(1 / 3, -3, 1, 0),
		LayoutOrder = 2,
		Text = "Export Code",
		TextColor3 = Color3.fromRGB(25, 115, 62),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.60,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, ActionRow2)

	local DeletePanelBtn = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(1 / 3, -3, 1, 0),
		LayoutOrder = 3,
		Text = "Delete",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.60,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, ActionRow2)

	local SlotsHeader = Creator("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		LayoutOrder = 9,
		Font = Enum.Font.GothamBold,
		Text = "PROFILES & SLOTS",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 23,
	}, SettingsPage)

	local SlotsContainer = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 10,
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
		}
	}, SettingsPage)

	local NewSlotRow = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.20,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = 11,
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.70,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
				}),
				Rotation = 135,
			}),
		}
	}, SettingsPage)

	local NameBox = Creator("TextBox", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Position = UDim2.new(0, 8, 0.5, -10),
		Size = UDim2.new(1, -82, 0, 20),
		PlaceholderText = "New profile name...",
		PlaceholderColor3 = Color3.fromRGB(92, 89, 78),
		Text = "",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.72,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIPadding", { PaddingLeft = UDim.new(0, 6) }),
		}
	}, NewSlotRow)

	local SaveSlotBtn = Creator("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.fromRGB(245, 240, 206),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.new(0, 62, 0, 22),
		Text = "+ Create",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
				}),
				Rotation = 90,
			}),
		}
	}, NewSlotRow)

	local ImportRow = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = 12,
		ZIndex = 23,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.70,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
				}),
				Rotation = 135,
			}),
		}
	}, SettingsPage)

	local ImportBox = Creator("TextBox", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Position = UDim2.new(0, 8, 0.5, -10),
		Size = UDim2.new(1, -82, 0, 20),
		PlaceholderText = "Paste share code...",
		PlaceholderColor3 = Color3.fromRGB(25, 115, 62),
		Text = "",
		TextColor3 = Color3.fromRGB(25, 115, 62),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Transparency = 0.72,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIPadding", { PaddingLeft = UDim.new(0, 6) }),
		}
	}, ImportRow)

	local ImportBtn = Creator("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.new(0, 62, 0, 22),
		Text = "Import",
		TextColor3 = Color3.fromRGB(25, 115, 62),
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		AutoButtonColor = false,
		ZIndex = 24,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIGradient", {
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
				}),
				Rotation = 90,
			}),
		}
	}, ImportRow)

	function F.ShowSettingsPage()
		SlotPage.Visible = false
		SettingsPage.Visible = true
		SaveScroll.CanvasPosition = Vector2.new(0, 0)
	end

	function F.ShowSlotPage(Index)
		SettingsPage.Visible = false
		SlotPage.Visible = true
		SaveScroll.CanvasPosition = Vector2.new(0, 0)
		local slots = SaveSystem:Get("_saveSlots", {})
		local slot = slots[Index]
		local BackLabel = BackBar:FindFirstChild("BackLabel")
		if BackLabel and slot then
			BackLabel.Text = slot.name or ("Slot " .. Index)
		end
	end

	function F.EncodeShareCode(SlotData)
		local ok, json = pcall(function() return JsonEncode(SlotData) end)
		if ok and json then return "QH-SAVE:" .. json end
		return nil
	end

	function F.DecodeShareCode(code)
		if not code then return nil end
		code = code:gsub("^%s+", ""):gsub("%s+$", "")
		if code:match("^QH%-SAVE:") then
			code = code:sub(9)
		end
		local ok, data = pcall(function() return JsonDecode(code) end)
		if ok and type(data) == "table" then return data end
		return nil
	end

	function F.UpdatePreview(SlotData, filterQuery)
		for _, v in ipairs(PreviewScroll:GetChildren()) do
			if v:IsA("TextLabel") or v:IsA("Frame") then v:Destroy() end
		end
		if not SlotData or not SlotData.data then
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 16),
				Font = Enum.Font.Gotham,
				Text = "(empty slot)",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}, PreviewScroll)
			return
		end
		filterQuery = filterQuery and string.lower(filterQuery) or ""
		local Count = 0
		for k, v in pairs(SlotData.data) do
			if filterQuery == "" or string.find(string.lower(tostring(k)), filterQuery, 1, true) or string.find(string.lower(tostring(v)), filterQuery, 1, true) then
				Count = Count + 1
				if Count > 40 then
					Creator("TextLabel", {
						BackgroundTransparency = 1,
						LayoutOrder = Count,
						Size = UDim2.new(1, 0, 0, 14),
						Font = Enum.Font.Gotham,
						Text = "… + more items",
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextSize = 9,
						ZIndex = 24,
					}, PreviewScroll)
					break
				end
				local valStr = tostring(v)
				if type(v) == "table" then
					local ok, encoded = pcall(JsonEncode, v)
					valStr = ok and encoded or "[table]"
				end
				if #valStr > 32 then valStr = valStr:sub(1, 30) .. "…" end

				local valColor = "#88bb99"
				if type(v) == "boolean" then
					valColor = v and "#34D399" or "#F87171"
				elseif type(v) == "number" then
					valColor = "#60A5FA"
				elseif type(v) == "table" then
					valColor = "#FBBF24"
				end

				Creator("TextLabel", {
					BackgroundTransparency = 1,
					LayoutOrder = Count,
					Size = UDim2.new(1, 0, 0, 14),
					Font = Enum.Font.Gotham,
					RichText = true,
					Text = string.format('<font color="#C084FC">%s</font> <font color="#6B7280">=</font> <font color="%s">%s</font>', tostring(k), valColor, valStr),
					TextSize = 10,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 24,
				}, PreviewScroll)
			end
		end
		if Count == 0 then
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 16),
				Font = Enum.Font.Gotham,
				Text = filterQuery ~= "" and "(no matching keys)" or "(no data keys saved)",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}, PreviewScroll)
		end
	end

	PreviewSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		PreviewFilterText = PreviewSearchBox.Text
		if OpenedSlotIndex then
			local slots = SaveSystem:Get("_saveSlots", {})
			local slot = slots[OpenedSlotIndex]
			if slot then F.UpdatePreview(slot, PreviewFilterText) end
		end
	end)

	function F.OpenSlotPanel(Index)
		OpenedSlotIndex = Index
		PanelOpen = true
		local Slots = SaveSystem:Get("_saveSlots", {})
		local Slot = Slots[Index]
		if not Slot then return end

		NameInput.Text = Slot.name or ("Slot " .. Index)
		NameSaveBtn.Visible = false
		PreviewSearchBox.Text = ""
		PreviewFilterText = ""

		local Target = SaveSystem:Get("_autoLoadTarget", nil)
		local Auto = (Target == Slot.name)
		AutoTogBG.BackgroundColor3 = Auto and Color3.fromRGB(245, 240, 206) or Color3.fromRGB(237, 236, 231)
		AutoDot.Position = Auto and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		local UIGradient = AutoDot:FindFirstChildOfClass("UIGradient")
		if UIGradient then
			UIGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Auto and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
				ColorSequenceKeypoint.new(1, Auto and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
			})
		end
		F.UpdatePreview(Slot)
		F.ShowSlotPage(Index)
	end

	function F.CloseSlotPanel()
		PanelOpen = false
		OpenedSlotIndex = nil
		F.ShowSettingsPage()
		RefreshSlots()
	end

	BackBar.MouseButton1Click:Connect(function()
		CircleClick(BackBar, Mouse.X, Mouse.Y)
		F.CloseSlotPanel()
	end)

	SaveSlotBtn.MouseButton1Click:Connect(function()
		CircleClick(SaveSlotBtn, Mouse.X, Mouse.Y)
		local slots = SaveSystem:Get("_saveSlots", {})
		if #slots >= 10 then
			Library.Notification:Notify({ Title = "Save Manager", Description = "Maximum 10 profiles reached." }, { Time = 2 })
			return
		end
		local name = NameBox.Text ~= "" and NameBox.Text or ("Profile " .. (#slots + 1))
		local snapshot = SaveSystem:GetSnapshot()
		local newSlot = {
			name = name,
			data = snapshot,
			created = os.date("%Y-%m-%d %H:%M"),
			updated = os.date("%Y-%m-%d %H:%M"),
		}
		table.insert(slots, newSlot)
		SaveSystem:Save("_saveSlots", slots)
		NameBox.Text = ""
		Library.Notification:Notify({ Title = "Save Manager", Description = 'Created profile "' .. name .. '".' }, { Time = 2 })
		RefreshSlots()
	end)

	NameInput:GetPropertyChangedSignal("Text"):Connect(function()
		if not OpenedSlotIndex then return end
		local slots = SaveSystem:Get("_saveSlots", {})
		local slot  = slots[OpenedSlotIndex]
		if slot then
			NameSaveBtn.Visible = (NameInput.Text ~= slot.name and NameInput.Text ~= "")
		end
	end)

	NameSaveBtn.MouseButton1Click:Connect(function()
		if not OpenedSlotIndex then return end
		local slots = SaveSystem:Get("_saveSlots", {})
		local slot = slots[OpenedSlotIndex]
		if not slot then return end
		local oldName = slot.name
		local newName = NameInput.Text ~= "" and NameInput.Text or oldName
		slots[OpenedSlotIndex].name = newName
		if SaveSystem:Get("_autoLoadTarget", nil) == oldName then
			SaveSystem:Save("_autoLoadTarget", newName)
		end
		if SaveSystem.ActiveProfile == oldName then
			SaveSystem.ActiveProfile = newName
			if ActiveProfileLabel then
				ActiveProfileLabel.Text = string.format('Active Profile: <font color="#C084FC"><b>%s</b></font>', newName)
			end
		end
		SaveSystem:Save("_saveSlots", slots)
		NameSaveBtn.Visible = false
		local lbl = BackBar:FindFirstChild("BackLabel")
		if lbl then lbl.Text = newName end
		Library.Notification:Notify({ Title = "Save Manager", Description = 'Renamed to "' .. newName .. '".' }, { Time = 2 })
		RefreshSlots()
	end)

	AutoTogBtn.MouseButton1Click:Connect(function()
		if not OpenedSlotIndex then return end
		local slots = SaveSystem:Get("_saveSlots", {})
		local slot = slots[OpenedSlotIndex]
		if not slot then return end
		local cur = SaveSystem:Get("_autoLoadTarget", nil)
		local newAuto = not (cur == slot.name)
		SaveSystem:Save("_autoLoadTarget", newAuto and slot.name or nil)
		UISettings:Tween(AutoDot, { Position = newAuto and UDim2.new(0, 21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, 0.22, Enum.EasingStyle.Back)
		UISettings:Tween(AutoTogBG, { BackgroundColor3 = newAuto and Color3.fromRGB(245, 240, 206) or Color3.fromRGB(237, 236, 231) }, 0.20, Enum.EasingStyle.Quint)
		local dotGrad = AutoDot:FindFirstChildOfClass("UIGradient")
		if dotGrad then
			dotGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, newAuto and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
				ColorSequenceKeypoint.new(1, newAuto and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
			})
		end
		Library.Notification:Notify({
			Title = "Auto Load",
			Description = newAuto and ('"' .. slot.name .. '" set as default auto-load profile.') or "Auto Load disabled.",
		}, { Time = 2 })
		RefreshSlots()
	end)

	LoadPanelBtn.MouseButton1Click:Connect(function()
		if not OpenedSlotIndex then return end
		CircleClick(LoadPanelBtn, Mouse.X, Mouse.Y)
		local slots = SaveSystem:Get("_saveSlots", {})
		local slot  = slots[OpenedSlotIndex]
		if slot and slot.data then
			SaveSystem:ApplySnapshot(slot.data, true)
			SaveSystem.ActiveProfile = slot.name or ("Slot " .. OpenedSlotIndex)
			if ActiveProfileLabel then
				ActiveProfileLabel.Text = string.format('Active Profile: <font color="#C084FC"><b>%s</b></font>', SaveSystem.ActiveProfile)
			end
			Library.Notification:Notify({ Title = "Save Manager", Description = 'Applied profile "' .. (slot.name or "Slot") .. '" to all controls.' }, { Time = 3 })
			RefreshSlots()
		end
	end)

	OverwriteBtn.MouseButton1Click:Connect(function()
		if not OpenedSlotIndex then return end
		CircleClick(OverwriteBtn, Mouse.X, Mouse.Y)
		local slots = SaveSystem:Get("_saveSlots", {})
		local slot = slots[OpenedSlotIndex]
		if slot then
			slot.data = SaveSystem:GetSnapshot()
			slot.updated = os.date("%Y-%m-%d %H:%M")
			SaveSystem:Save("_saveSlots", slots)
			F.UpdatePreview(slot, PreviewFilterText)
			Library.Notification:Notify({ Title = "Save Manager", Description = 'Overwrote "' .. (slot.name or "profile") .. '" with current state.' }, { Time = 2 })
			RefreshSlots()
		end
	end)

	DuplicateBtn.MouseButton1Click:Connect(function()
		if not OpenedSlotIndex then return end
		CircleClick(DuplicateBtn, Mouse.X, Mouse.Y)
		local slots = SaveSystem:Get("_saveSlots", {})
		if #slots >= 10 then
			Library.Notification:Notify({ Title = "Save Manager", Description = "Maximum 10 profiles reached." }, { Time = 2 })
			return
		end
		local slot = slots[OpenedSlotIndex]
		if slot then
			local clonedData = {}
			for k, v in pairs(slot.data or {}) do clonedData[k] = v end
			table.insert(slots, {
				name = (slot.name or "Profile") .. " (Copy)",
				data = clonedData,
				created = os.date("%Y-%m-%d %H:%M"),
				updated = os.date("%Y-%m-%d %H:%M"),
			})
			SaveSystem:Save("_saveSlots", slots)
			Library.Notification:Notify({ Title = "Save Manager", Description = 'Cloned "' .. (slot.name or "profile") .. '".' }, { Time = 2 })
			RefreshSlots()
		end
	end)

	DeletePanelBtn.MouseButton1Click:Connect(function()
		if not OpenedSlotIndex then return end
		CircleClick(DeletePanelBtn, Mouse.X, Mouse.Y)
		local slots = SaveSystem:Get("_saveSlots", {})
		local removedName = slots[OpenedSlotIndex] and slots[OpenedSlotIndex].name
		table.remove(slots, OpenedSlotIndex)
		SaveSystem:Save("_saveSlots", slots)
		if removedName and SaveSystem:Get("_autoLoadTarget", nil) == removedName then
			SaveSystem:Save("_autoLoadTarget", nil)
		end
		if removedName and SaveSystem.ActiveProfile == removedName then
			SaveSystem.ActiveProfile = "[Auto]"
			if ActiveProfileLabel then
				ActiveProfileLabel.Text = 'Active Profile: <font color="#C084FC"><b>[Auto]</b></font>'
			end
		end
		Library.Notification:Notify({ Title = "Save Manager", Description = "Profile deleted." }, { Time = 2 })
		F.CloseSlotPanel()
	end)

	ShareBtn.MouseButton1Click:Connect(function()
		if not OpenedSlotIndex then return end
		CircleClick(ShareBtn, Mouse.X, Mouse.Y)
		local slots = SaveSystem:Get("_saveSlots", {})
		local slot  = slots[OpenedSlotIndex]
		if not slot then return end
		local code = F.EncodeShareCode({ name = slot.name, data = slot.data })
		if code then
			local setClip = setclipboard or toclipboard or (getgenv and getgenv().setclipboard)
			if setClip then pcall(setClip, code) end
			Library.Notification:Notify({ Title = "Share Saved", Description = "Share code copied to clipboard!" }, { Time = 3 })
		else
			Library.Notification:Notify({ Title = "Share Saved", Description = "Failed to encode save." }, { Time = 2 })
		end
	end)

	ImportBtn.MouseButton1Click:Connect(function()
		CircleClick(ImportBtn, Mouse.X, Mouse.Y)
		local code = ImportBox.Text:gsub("`", "")
		if code == "" then return end
		local data = F.DecodeShareCode(code)
		if not data then
			Library.Notification:Notify({ Title = "Import", Description = "Invalid share code format." }, { Time = 2 })
			return
		end
		local slots = SaveSystem:Get("_saveSlots", {})
		if #slots >= 10 then
			Library.Notification:Notify({ Title = "Import", Description = "Maximum 10 profiles reached." }, { Time = 2 })
			return
		end
		local newName = (data.name or "Imported") .. " (imported)"
		table.insert(slots, {
			name = newName,
			data = data.data or {},
			created = os.date("%Y-%m-%d %H:%M"),
			updated = os.date("%Y-%m-%d %H:%M")
		})
		SaveSystem:Save("_saveSlots", slots)
		ImportBox.Text = ""
		Library.Notification:Notify({ Title = "Import", Description = 'Imported profile "' .. newName .. '".' }, { Time = 3 })
		RefreshSlots()
	end)

	local _origCloseSettingsSlot = CloseSettings
	CloseSettings = function()
		if PanelOpen then
			PanelOpen = false
			OpenedSlotIndex = nil
			F.ShowSettingsPage()
		end
		_origCloseSettingsSlot()
	end

	local _origCloseSave = CloseSave
	CloseSave = function()
		if PanelOpen then
			PanelOpen = false
			OpenedSlotIndex = nil
			F.ShowSettingsPage()
		end
		_origCloseSave()
	end

	function RefreshSlots()
		for _, f in ipairs(SlotFrames) do f:Destroy() end
		SlotFrames = {}
		SaveSlots = SaveSystem:Get("_saveSlots", {})
		local autoLoadTarget = SaveSystem:Get("_autoLoadTarget", nil)

		if SlotsHeader then
			SlotsHeader.Text = string.format("PROFILES & SLOTS (%d/10)", #SaveSlots)
		end

		if #SaveSlots == 0 then
			local emptyLabel = Creator("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 24),
				Font = Enum.Font.Gotham,
				Text = "No saved profiles. Create or Quick Save above!",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 23,
			}, SlotsContainer)
			table.insert(SlotFrames, emptyLabel)
		end

		for i, slot in ipairs(SaveSlots) do
			local isAutoTarget = (autoLoadTarget == slot.name)
			local isActive = (SaveSystem.ActiveProfile == slot.name)
			local isOpen = (OpenedSlotIndex == i and PanelOpen)

			local slotRow = Creator("Frame", {
				BackgroundColor3 = isOpen and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 42),
				LayoutOrder = i,
				ZIndex = 23,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Creator("UIStroke", {
						Color = isOpen and Color3.fromRGB(245, 220, 48)
							or (isAutoTarget and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(245, 220, 48)),
						Transparency = isOpen and 0.20 or (isAutoTarget and 0.40 or 0.75),
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}),
				}
			}, SlotsContainer)

			Creator("Frame", {
				BackgroundColor3 = isAutoTarget and Color3.fromRGB(245, 240, 206) or Color3.fromRGB(245, 240, 206),
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 6),
				Size = UDim2.new(0, 3, 1, -12),
				ZIndex = 24,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				}
			}, slotRow)

			local NumberBadge = Creator("Frame", {
				BackgroundColor3 = Color3.fromRGB(237, 236, 231),
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 10, 0.5, -10),
				Size = UDim2.new(0, 20, 0, 20),
				ZIndex = 24,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 1, 0),
						Font = Enum.Font.GothamBold,
						Text = tostring(i),
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextSize = 10,
						TextXAlignment = Enum.TextXAlignment.Center,
						ZIndex = 25,
					}),
				}
			}, slotRow)

			local keyCount = 0
			if slot.data then for _ in pairs(slot.data) do keyCount = keyCount + 1 end end

			local TitleLabel = Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 36, 0, 6),
				Size = UDim2.new(1, -105, 0, 15),
				Font = Enum.Font.GothamBold,
				Text = slot.name or ("Profile " .. i),
				TextColor3 = isOpen and Color3.fromRGB(92, 89, 78)
					or (isActive and Color3.fromRGB(92, 89, 78) or Color3.fromRGB(92, 89, 78)),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 24,
			}, slotRow)

			local subMeta = string.format("%d keys", keyCount)
			if isAutoTarget then
				subMeta = subMeta .. "  •  auto load"
			elseif isActive then
				subMeta = subMeta .. "  •  active"
			end

			local SubLabel = Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 36, 0, 22),
				Size = UDim2.new(1, -105, 0, 13),
				Font = Enum.Font.Gotham,
				Text = subMeta,
				TextColor3 = isAutoTarget and Color3.fromRGB(92, 89, 78)
					or (isActive and Color3.fromRGB(25, 115, 62) or Color3.fromRGB(92, 89, 78)),
				TextSize = 9,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}, slotRow)

			local QuickLoadBtn = Creator("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Color3.fromRGB(245, 240, 206),
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.new(0, 48, 0, 22),
				Text = "Load",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				Font = Enum.Font.GothamBold,
				TextSize = 10,
				AutoButtonColor = false,
				ZIndex = 25,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
					Creator("UIStroke", {
						Color = Color3.fromRGB(245, 220, 48),
						Transparency = 0.60,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}),
				}
			}, slotRow)

			QuickLoadBtn.MouseEnter:Connect(function()
				UISettings:Tween(QuickLoadBtn, { BackgroundTransparency = 0.15 }, 0.12)
			end)
			QuickLoadBtn.MouseLeave:Connect(function()
				UISettings:Tween(QuickLoadBtn, { BackgroundTransparency = 0.35 }, 0.18)
			end)

			local capturedIndex = i
			local capturedSlot = slot

			QuickLoadBtn.MouseButton1Click:Connect(function()
				CircleClick(QuickLoadBtn, Mouse.X, Mouse.Y)
				if capturedSlot and capturedSlot.data then
					SaveSystem:ApplySnapshot(capturedSlot.data, true)
					SaveSystem.ActiveProfile = capturedSlot.name or ("Slot " .. capturedIndex)
					if ActiveProfileLabel then
						ActiveProfileLabel.Text = string.format('Active Profile: <font color="#C084FC"><b>%s</b></font>', SaveSystem.ActiveProfile)
					end
					Library.Notification:Notify({
						Title = "Save Manager",
						Description = 'Loaded profile "' .. (capturedSlot.name or "Slot") .. '".',
					}, { Time = 2 })
					RefreshSlots()
				end
			end)

			local RowHitbox = Creator("TextButton", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -62, 1, 0),
				Position = UDim2.new(0, 0, 0, 0),
				Text = "",
				ZIndex = 24,
			}, slotRow)

			RowHitbox.MouseEnter:Connect(function()
				if not isOpen then
					UISettings:Tween(slotRow, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.12)
				end
			end)
			RowHitbox.MouseLeave:Connect(function()
				UISettings:Tween(slotRow, { BackgroundColor3 = isOpen and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231) }, 0.18)
			end)

			RowHitbox.MouseButton1Click:Connect(function()
				CircleClick(RowHitbox, Mouse.X, Mouse.Y)
				if PanelOpen and OpenedSlotIndex == capturedIndex then
					F.CloseSlotPanel()
				else
					F.OpenSlotPanel(capturedIndex)
					RefreshSlots()
				end
			end)

			table.insert(SlotFrames, slotRow)
		end
	end

	RefreshSlots()

	task.defer(function()
		local autoTarget = SaveSystem:Get("_autoLoadTarget", nil)
		if autoTarget then
			local slots = SaveSystem:Get("_saveSlots", {})
			for _, slot in ipairs(slots) do
				if slot.name == autoTarget and slot.data then
					SaveSystem:ApplySnapshot(slot.data, true)
					SaveSystem.ActiveProfile = slot.name
					if ActiveProfileLabel then
						ActiveProfileLabel.Text = string.format('Active Profile: <font color="#C084FC"><b>%s</b></font>', slot.name)
					end
					break
				end
			end
		end
	end)

	Creator("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		Font = Enum.Font.GothamBold,
		Text = "Theme Manager",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, SettingsScroll)

	local ThemeCardsContainer = Creator("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 5),
			}),
		}
	}, SettingsScroll)

	local ThemeCardFrames = {}
	local ActiveThemeName = ThemeName

	if ThemeManager.Themes[ActiveThemeName] then
		ThemeManager.Current = ThemeManager.Themes[ActiveThemeName]
		Body.BackgroundColor3 = ThemeManager.Current.Body
	end

	function F.BuildThemeCards()
		for _, f in ipairs(ThemeCardFrames) do f:Destroy() end
		ThemeCardFrames = {}

		local themeOrder = { "Yellow" }
		for _, Name in ipairs({ "Purple", "Crimson", "Ocean", "Emerald", "Sunset" }) do
			if ThemeManager.Themes[Name] then table.insert(themeOrder, Name) end
		end

		for _, tName in ipairs(themeOrder) do
			local tData = ThemeManager.Themes[tName]

			local isActive = (ActiveThemeName == tName)
			local accent = tData.Accent
			local accentDark = tData.AccentDark
			local preview = tData.PreviewColors

			local card = Creator("TextButton", {
				BackgroundColor3 = isActive and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 44),
				Text = "",
				AutoButtonColor = false,
				ZIndex = 23,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 9) }),
				}
			}, ThemeCardsContainer)

			local cardStroke = Creator("UIStroke", {
				Color = isActive and accent or Color3.fromRGB(245, 220, 48),
				Transparency = isActive and 0.30 or 0.78,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, card)

			Creator("Frame", {
				BackgroundColor3 = accent,
				BackgroundTransparency = isActive and 0 or 0.5,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 0, 7),
				Size = UDim2.new(0, 3, 1, -14),
				ZIndex = 24,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
					Creator("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, tData.AccentLight),
							ColorSequenceKeypoint.new(1, accentDark),
						}),
						Rotation = 90,
					}),
				}
			}, card)

			local swatchX = 12
			for si, col in ipairs(preview) do
				Creator("Frame", {
					BackgroundColor3 = col,
					BorderSizePixel = 0,
					Position = UDim2.new(0, swatchX, 0.5, -10),
					Size = UDim2.new(0, 20, 0, 20),
					ZIndex = 24,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
						Creator("UIStroke", {
							Color = Color3.fromRGB(245, 220, 48),
							Transparency = 0.85,
							Thickness = 1,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						}),
					}
				}, card)
				swatchX = swatchX + 16
			end

			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.new(0, 72, 0, 0),
				Size = UDim2.new(1, -130, 1, 0),
				Font = Enum.Font.GothamBold,
				Text = tData.DisplayName,
				TextColor3 = isActive and tData.AccentLight or Color3.fromRGB(92, 89, 78),
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
			}, card)

			local badgeFrame = Creator("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = isActive
					and Color3.fromRGB(237, 236, 231)
					or Color3.fromRGB(237, 236, 231),
				BackgroundTransparency = 0,
				BorderSizePixel = 0,
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.new(0, 62, 0, 22),
				ZIndex = 24,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Creator("UIStroke", {
						Color = isActive and accent or Color3.fromRGB(245, 220, 48),
						Transparency = isActive and 0.35 or 0.72,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}),
					Creator("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 1, 0),
						Font = Enum.Font.GothamBold,
						Text = isActive and "Active" or "Apply",
						TextColor3 = isActive and tData.AccentLight or Color3.fromRGB(92, 89, 78),
						TextSize = 10,
						TextXAlignment = Enum.TextXAlignment.Center,
						ZIndex = 25,
					}),
				}
			}, card)

			table.insert(ThemeCardFrames, card)

			local capturedName = tName
			card.MouseEnter:Connect(function()
				if ActiveThemeName ~= capturedName then
					UISettings:Tween(card, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.15,
						Enum.EasingStyle.Quint)
					UISettings:Tween(cardStroke, { Transparency = 0.55 }, 0.15)
				end
			end)
			card.MouseLeave:Connect(function()
				if ActiveThemeName ~= capturedName then
					UISettings:Tween(card, { BackgroundColor3 = Color3.fromRGB(237, 236, 231) }, 0.2, Enum.EasingStyle
						.Quint)
					UISettings:Tween(cardStroke, { Transparency = 0.78 }, 0.2)
				end
			end)
			card.MouseButton1Click:Connect(function()
				if ActiveThemeName == capturedName then return end
				CircleClick(card, Mouse.X, Mouse.Y)
				ActiveThemeName = capturedName
				ApplyTheme(capturedName)
				F.BuildThemeCards()
				Library.Notification:Notify({
					Title = "Theme Manager",
					Description = capturedName .. " theme applied."
				}, { Time = 2 })
			end)
		end
	end

	F.BuildThemeCards()

	Creator("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		Font = Enum.Font.GothamBold,
		Text = "Background Media",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, SettingsScroll)

	Creator("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 28),
		Font = Enum.Font.Gotham,
		Text = "Drop .png/.jpg/.webm/.mp4 into Yellow Hub folder",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 9,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, SettingsScroll)

	local BgImageScroll = Creator("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 72),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ScrollingEnabled = true,
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
			Creator("UIPadding", {
				PaddingLeft = UDim.new(0, 4),
				PaddingRight = UDim.new(0, 4),
			}),
		}
	}, SettingsScroll)

	function F.BuildBgImageCards()
		for _, child in ipairs(BgImageScroll:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		local images = ListFolderImages(SaveSystem.FolderName)
		local videos = ListFolderVideos(SaveSystem.FolderName)
		local media = {}
		for _, p in ipairs(images) do table.insert(media, p) end
		for _, p in ipairs(videos) do table.insert(media, p) end
		local activeBg = SaveSystem:Get("_opt_BgImage", "")

		local noneBtn = Creator("TextButton", {
			BackgroundColor3 = activeBg == "" and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231),
			BorderSizePixel = 0,
			Size = UDim2.new(1, -8, 0, 28),
			Font = Enum.Font.GothamBold,
			Text = "None (theme default)",
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = 10,
			ZIndex = 24,
			LayoutOrder = 0,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			}
		}, BgImageScroll)
		noneBtn.MouseButton1Click:Connect(function()
			ApplyBackgroundImage("")
			SaveSystem:Save("_opt_BgImage", "")
			F.BuildBgImageCards()
		end)

		for i, path in ipairs(media) do
			local fname = path:match("([^/\\]+)$") or path
			local isVideo = IsVideoPath(path)
			local isActive = activeBg == path
			local card = Creator("TextButton", {
				BackgroundColor3 = isActive and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231),
				BorderSizePixel = 0,
				Size = UDim2.new(1, -8, 0, 28),
				Font = Enum.Font.GothamBold,
				Text = (isActive and "✓ " or "") .. (isVideo and "[VID] " or "") .. fname,
				TextColor3 = isActive and Color3.fromRGB(92, 89, 78) or Color3.fromRGB(92, 89, 78),
				TextSize = 10,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 24,
				LayoutOrder = i,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
					Creator("UIPadding", { PaddingLeft = UDim.new(0, 10) }),
				}
			}, BgImageScroll)
			local capturedPath = path
			card.MouseButton1Click:Connect(function()
				ApplyBackgroundImage(capturedPath)
				F.BuildBgImageCards()
				Library.Notification:Notify({
					Title = "Background",
					Description = "Applied " .. fname,
				}, { Time = 2 })
			end)
		end

		local layout = BgImageScroll:FindFirstChildOfClass("UIListLayout")
		if layout then
			FitScrollCanvas(BgImageScroll, layout, "Y", 4)
		end
	end

	F.BuildBgImageCards()

	F.MakeMiniSlider(
		SettingsScroll,
		"BG Image Fade",
		"_opt_BgImageTransparency",
		0.5,
		1,
		SaveSystem:Get("_opt_BgImageTransparency", 0.88),
		0.02,
		function(value, isFinal)
			if BodyBackground then BodyBackground.ImageTransparency = value end
			if isFinal then SaveSystem:Save("_opt_BgImageTransparency", value) end
		end,
		nil,
		true
	)

	local FontPresets = {
		{ Name = "Default", Regular = Enum.Font.Gotham, Bold = Enum.Font.GothamBold, Display = Enum.Font.FredokaOne },
		{ Name = "Gotham", Regular = Enum.Font.Gotham, Bold = Enum.Font.GothamBold, Display = Enum.Font.FredokaOne },
		{ Name = "Source Sans", Regular = Enum.Font.SourceSans, Bold = Enum.Font.SourceSansBold, Display = Enum.Font.SourceSansBold },
		{ Name = "Nunito", Regular = Enum.Font.Nunito, Bold = Enum.Font.Nunito, Display = Enum.Font.Nunito },
		{ Name = "Oswald", Regular = Enum.Font.Oswald, Bold = Enum.Font.Oswald, Display = Enum.Font.Oswald },
		{ Name = "Ubuntu", Regular = Enum.Font.Ubuntu, Bold = Enum.Font.Ubuntu, Display = Enum.Font.Ubuntu },
		{ Name = "Roboto", Regular = Enum.Font.Roboto, Bold = Enum.Font.Roboto, Display = Enum.Font.RobotoCondensed },
		{ Name = "Arcade", Regular = Enum.Font.Arcade, Bold = Enum.Font.Arcade, Display = Enum.Font.Arcade },
		{ Name = "Code", Regular = Enum.Font.Code, Bold = Enum.Font.Code, Display = Enum.Font.Code },
	}

	local FontRoleLookup = {
		[Enum.Font.Gotham] = "Regular",
		[Enum.Font.SourceSans] = "Regular",
		[Enum.Font.Nunito] = "Regular",
		[Enum.Font.Oswald] = "Regular",
		[Enum.Font.Ubuntu] = "Regular",
		[Enum.Font.Roboto] = "Regular",
		[Enum.Font.Arcade] = "Regular",
		[Enum.Font.Code] = "Regular",
		[Enum.Font.GothamBold] = "Bold",
		[Enum.Font.GothamSemibold] = "Bold",
		[Enum.Font.SourceSansBold] = "Bold",
		[Enum.Font.FredokaOne] = "Display",
		[Enum.Font.RobotoCondensed] = "Display",
	}

	function F.ResolveFontPreset(name)
		for _, p in ipairs(FontPresets) do
			if p.Name == name then return p end
		end
		return FontPresets[1]
	end

	function F.ApplyUIFont(presetName)
		local preset = F.ResolveFontPreset(presetName)
		SaveSystem:Save("_opt_UIFont", preset.Name)
		local map = {
			Regular = preset.Regular,
			Bold = preset.Bold,
			Display = preset.Display,
		}
		for _, desc in ipairs(Body:GetDescendants()) do
			if desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox") then
				local role = FontRoleLookup[desc.Font] or "Regular"
				pcall(function()
					desc.Font = map[role] or preset.Regular
				end)
			end
		end
	end

	Creator("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		Font = Enum.Font.GothamBold,
		Text = "UI Font",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, SettingsScroll)

	local FontScroll = Creator("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 90),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ScrollingEnabled = true,
		ZIndex = 23,
		["Children"] = {
			Creator("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			}),
			Creator("UIPadding", {
				PaddingLeft = UDim.new(0, 4),
				PaddingRight = UDim.new(0, 4),
			}),
		}
	}, SettingsScroll)

	function F.BuildFontCards()
		for _, child in ipairs(FontScroll:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		local activeFont = SaveSystem:Get("_opt_UIFont", "Gotham")
		for i, preset in ipairs(FontPresets) do
			local isActive = activeFont == preset.Name
			local card = Creator("TextButton", {
				BackgroundColor3 = isActive and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231),
				BorderSizePixel = 0,
				Size = UDim2.new(1, -8, 0, 26),
				Font = preset.Bold,
				Text = (isActive and "✓ " or "") .. preset.Name,
				TextColor3 = isActive and Color3.fromRGB(92, 89, 78) or Color3.fromRGB(92, 89, 78),
				TextSize = 11,
				ZIndex = 24,
				LayoutOrder = i,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
				}
			}, FontScroll)
			local captured = preset.Name
			card.MouseButton1Click:Connect(function()
				F.ApplyUIFont(captured)
				F.BuildFontCards()
				Library.Notification:Notify({
					Title = "Font",
					Description = "Applied " .. captured,
				}, { Time = 2 })
			end)
		end
		local layout = FontScroll:FindFirstChildOfClass("UIListLayout")
		if layout then
			FitScrollCanvas(FontScroll, layout, "Y", 4)
		end
	end
	F.BuildFontCards()
	task.defer(function()
		local savedFont = SaveSystem:Get("_opt_UIFont", "Default")
		if savedFont and savedFont ~= "Default" and savedFont ~= "Gotham" then
			F.ApplyUIFont(savedFont)
		end
	end)

	F.MakeMiniSlider(
		SettingsScroll,
		"UI Transparency",
		"_opt_UITransparency",
		0,
		0.55,
		SaveSystem:Get("_opt_UITransparency", 0),
		0.01,
		function(value, isFinal)
			if Body then Body.BackgroundTransparency = value end
			if isFinal then SaveSystem:Save("_opt_UITransparency", value) end
		end,
		nil,
		true
	)

	function F.OpenSettingsMenu()
		if IsCreditsOpen and IsCreditsOpen() then CloseCredits() end
		if IsSaveOpen and IsSaveOpen() then CloseSave() end
		if F.BuildBgImageCards then F.BuildBgImageCards() end
		OpenSettings()
	end
	SettingsBtn.MouseButton1Click:Connect(F.OpenSettingsMenu)

	local ToggleClose = Creator("Frame", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(0.0160791595, 0, 0.219451368, 0),
		Size = UDim2.new(0, 60, 0, 60),
		Visible = not HasIntro,
		Active = true,
		["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
	}, ScreenGui)
	F.ToggleClose = ToggleClose

	local ToggleUIScale = Creator("UIScale", {
		Name = "ToggleUIScale",
		Scale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1,
	}, ToggleClose)

	local ToggleLogo = Creator("ImageButton", {
		Name = "ToggleLogo",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 1, 0),
		Image = "rbxassetid://81018292713952",
		Active = true,
		["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
	}, ToggleClose)

	-- Keep the original logo; show a text fallback only while its image is unavailable.
	do
		local fallback = Creator("TextLabel", {
			Name = "ToggleLogoFallback",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = "MENU",
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextColor3 = ToggleClose.BackgroundColor3,
			TextStrokeTransparency = 0,
			ZIndex = ToggleLogo.ZIndex + 1,
			Active = false,
			Selectable = false,
			Visible = not ToggleLogo.IsLoaded,
		}, ToggleLogo)
		local function refreshFallback()
			fallback.Visible = ToggleLogo.Image == "" or not ToggleLogo.IsLoaded
		end
		ToggleLogo:GetPropertyChangedSignal("IsLoaded"):Connect(refreshFallback)
		ToggleLogo:GetPropertyChangedSignal("Image"):Connect(refreshFallback)
		refreshFallback()
	end

	local togDrag = { on = false, moved = false, start = nil, origin = nil, input = nil }

	function F.ClampToggleClose()
		if not ToggleClose then return end
		local cam = workspace.CurrentCamera
		local vp = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
		if vp.X < 50 or vp.Y < 50 then return end
		local curScale = (ToggleClose:FindFirstChildOfClass("UIScale") and ToggleClose:FindFirstChildOfClass("UIScale").Scale > 0)
			and ToggleClose:FindFirstChildOfClass("UIScale").Scale or 1
		local togSize = 60 * curScale
		local curX = ToggleClose.Position.X.Offset
		local curY = ToggleClose.Position.Y.Offset
		local clampedX = math.clamp(curX, 4, math.max(4, vp.X - togSize - 4))
		local clampedY = math.clamp(curY, 4, math.max(4, vp.Y - togSize - 4))
		if clampedX ~= curX or clampedY ~= curY then
			ToggleClose.Position = UDim2.fromOffset(clampedX, clampedY)
		end
	end

	function F.PinToggleToOffset()
		local abs = ToggleClose.AbsolutePosition
		ToggleClose.Position = UDim2.fromOffset(abs.X, abs.Y)
		F.ClampToggleClose()
	end

	do
		local dragThreshold = IsMobileDevice and 14 or 6
		local togTarget = nil
		local togStepConn = nil

		local function StopTogSmooth()
			togTarget = nil
			if togStepConn then
				togStepConn:Disconnect()
				togStepConn = nil
			end
		end

		local function EnsureTogSmooth()
			if togStepConn then return end
			togStepConn = RunService.RenderStepped:Connect(function(dt)
				if not ToggleClose or not ToggleClose.Parent or not togTarget then
					StopTogSmooth()
					return
				end
				local cur = ToggleClose.Position
				local alpha = 1 - math.exp(-26 * math.min(dt, 0.05))
				local nx = cur.X.Offset + (togTarget.X.Offset - cur.X.Offset) * alpha
				local ny = cur.Y.Offset + (togTarget.Y.Offset - cur.Y.Offset) * alpha
				if math.abs(togTarget.X.Offset - nx) < 0.25 and math.abs(togTarget.Y.Offset - ny) < 0.25 then
					ToggleClose.Position = togTarget
					if not togDrag.on then StopTogSmooth() end
				else
					ToggleClose.Position = UDim2.fromOffset(nx, ny)
				end
			end)
		end

		ToggleLogo.MouseEnter:Connect(function()
			Tw.Play(ToggleLogo, { Size = UDim2.new(1.06, 0, 1.06, 0) }, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end)
		ToggleLogo.MouseLeave:Connect(function()
			Tw.Play(ToggleLogo, { Size = UDim2.new(1, 0, 1, 0) }, 0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		end)

		local function OnDragBegin(input)
			if togDrag.on then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			togDrag.on = true
			togDrag.input = input
			togDrag.moved = false
			togDrag.start = Vector2.new(input.Position.X, input.Position.Y)
			F.PinToggleToOffset()
			togDrag.origin = togTarget or ToggleClose.Position
			Tw.Play(ToggleLogo, { Size = UDim2.new(0.92, 0, 0.92, 0) }, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
		ToggleClose.InputBegan:Connect(OnDragBegin)
		ToggleLogo.InputBegan:Connect(OnDragBegin)

		UIS.InputChanged:Connect(function(input)
			if not togDrag.on or not togDrag.start or not togDrag.origin or not togDrag.input then return end
			if input == togDrag.input or (togDrag.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
				local curPos = Vector2.new(input.Position.X, input.Position.Y)
				local delta = curPos - togDrag.start
				if not togDrag.moved and delta.Magnitude > dragThreshold then
					togDrag.moved = true
					togDrag.start = curPos
					togDrag.origin = ToggleClose.Position
					delta = Vector2.zero
				end
				if togDrag.moved then
					local cam = workspace.CurrentCamera
					local vp = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
					local curScale = (ToggleClose:FindFirstChildOfClass("UIScale") and ToggleClose:FindFirstChildOfClass("UIScale").Scale > 0)
						and ToggleClose:FindFirstChildOfClass("UIScale").Scale or 1
					local togSize = 60 * curScale
					local newX = math.clamp(togDrag.origin.X.Offset + delta.X, 4, math.max(4, vp.X - togSize - 4))
					local newY = math.clamp(togDrag.origin.Y.Offset + delta.Y, 4, math.max(4, vp.Y - togSize - 4))
					togTarget = UDim2.fromOffset(newX, newY)
					EnsureTogSmooth()
				end
			end
		end)

		UIS.InputEnded:Connect(function(input)
			if not togDrag.on then return end
			if input == togDrag.input or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				togDrag.on = false
				togDrag.input = nil
				togDrag.start = nil
				togDrag.origin = nil
				Tw.Play(ToggleLogo, { Size = UDim2.new(1, 0, 1, 0) }, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				F.ClampToggleClose()
				task.delay(0.12, function()
					togDrag.moved = false
				end)
			end
		end)
	end

	function F.ClampWindowPosition(targetPos, targetSize)
		local cam = workspace.CurrentCamera
		local vp = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
		local scale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1
		local halfW = (targetSize.X.Offset * scale) / 2
		local halfH = (targetSize.Y.Offset * scale) / 2
		local absX = (targetPos.X.Scale * vp.X) + targetPos.X.Offset
		local absY = (targetPos.Y.Scale * vp.Y) + targetPos.Y.Offset
		absX = math.clamp(absX, halfW + 6, math.max(halfW + 6, vp.X - halfW - 6))
		absY = math.clamp(absY, halfH + 6, math.max(halfH + 6, vp.Y - halfH - 6))
		return UDim2.new(0, math.floor(absX), 0, math.floor(absY))
	end

	local Minimized = false
	F._minTween = false

	local function SnapToOffset()
		local AP  = Body.AnchorPoint
		local Abs = Body.AbsolutePosition
		local Sz  = Body.AbsoluteSize
		Body.Position = UDim2.fromOffset(Abs.X + Sz.X * AP.X, Abs.Y + Sz.Y * AP.Y)
	end

	local function ExpandUI()
		if not Minimized or F._minTween then return end
		F._minTween = true
		Util.StopSmoothDrag(Body)
		SnapToOffset()

		local scale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1
		local px = Body.Position.X.Offset
		local py = Body.Position.Y.Offset
		local curW, curH = F.WindowSize.X, F.WindowSize.Y
		local expSize = UDim2.new(0, curW, 0, curH)
		local expTargetPos = UDim2.fromOffset(
			px + ((curW - 240) * 0.5) * scale,
			py + ((curH - 34) * 0.5) * scale
		)

		MinimizeButton.Image = "rbxassetid://92966930061759"
		Body.ClipsDescendants = true

		if F.TabContainer then F.TabContainer.Visible = true end
		if F.MainContainer then F.MainContainer.Visible = true end

		UISettings:Tween(Body, { Position = expTargetPos, Size = expSize }, 0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, function()
			Body.ClipsDescendants = false
			if CreditsBtn then CreditsBtn.Visible = true end
			if SettingsBtn then SettingsBtn.Visible = not F.SettingsTabAdded end
			if F.ResizeHandle then F.ResizeHandle.Visible = true end
			if BodyVideo and BodyVideoHolder and BodyVideoHolder.Visible then
				pcall(function() BodyVideo.Playing = true; BodyVideo:Play() end)
			end
			Minimized = false
			F._minTween = false
			if F.ActiveTabFrame then F.RefreshTabLayout(F.ActiveTabFrame) end
		end)

		task.delay(0.34, function()
			if F._minTween then
				if F.TabContainer then F.TabContainer.Visible = true end
				if F.MainContainer then F.MainContainer.Visible = true end
				if CreditsBtn then CreditsBtn.Visible = true end
				if SettingsBtn then SettingsBtn.Visible = not F.SettingsTabAdded end
				if F.ResizeHandle then F.ResizeHandle.Visible = true end
				Body.ClipsDescendants = false
				Minimized = false
				F._minTween = false
				if F.ActiveTabFrame then F.RefreshTabLayout(F.ActiveTabFrame) end
			end
		end)
	end

	local function MinimizeUI()
		if Minimized or F._minTween then return end
		F._minTween = true
		Util.StopSmoothDrag(Body)

		if IsCreditsOpen and IsCreditsOpen() then CloseCredits() end
		if IsSettingsOpen and IsSettingsOpen() then CloseSettings() end
		if IsSaveOpen and IsSaveOpen() then CloseSave() end
		if BodyVideo and BodyVideoHolder and BodyVideoHolder.Visible then
			pcall(function() BodyVideo.Playing = false; BodyVideo:Pause() end)
		end

		if CreditsBtn then CreditsBtn.Visible = false end
		if SettingsBtn then SettingsBtn.Visible = false end
		if F.ResizeHandle then F.ResizeHandle.Visible = false end

		MinimizeButton.Image = "rbxassetid://124967485209478"
		Body.ClipsDescendants = true

		SnapToOffset()

		local scale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1
		local px = Body.Position.X.Offset
		local py = Body.Position.Y.Offset
		local curW, curH = F.WindowSize.X, F.WindowSize.Y
		local minSize = UDim2.new(0, 240, 0, 34)
		local minTargetPos = UDim2.fromOffset(
			px - ((curW - 240) * 0.5) * scale,
			py - ((curH - 34) * 0.5) * scale
		)

		UISettings:Tween(Body, { Position = minTargetPos, Size = minSize }, 0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, function()
			if F.TabContainer then F.TabContainer.Visible = false end
			if F.MainContainer then F.MainContainer.Visible = false end
			Minimized = true
			F._minTween = false
		end)

		task.delay(0.30, function()
			if F._minTween then
				if F.TabContainer then F.TabContainer.Visible = false end
				if F.MainContainer then F.MainContainer.Visible = false end
				Minimized = true
				F._minTween = false
			end
		end)
	end

	MinimizeButton.MouseButton1Click:Connect(function()
		if Minimized then ExpandUI() else MinimizeUI() end
	end)

	-- Bottom-right menu resize grip (smooth damped follow + active-tab-only refresh)
	do
		local ResizeHandle = Creator("TextButton", {
			Name = "ResizeHandle",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -1, 1, -1),
			Size = UDim2.new(0, 22, 0, 22),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 1010,
		}, Body)
		F.ResizeHandle = ResizeHandle

		local gripLine1 = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(222, 198, 30),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -8, 1, -8),
			Size = UDim2.new(0, 11, 0, 2),
			Rotation = -45,
			ZIndex = 1011,
			["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
		}, ResizeHandle)

		local gripLine2 = Creator("Frame", {
			BackgroundColor3 = Color3.fromRGB(222, 198, 30),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -5, 1, -5),
			Size = UDim2.new(0, 6, 0, 2),
			Rotation = -45,
			ZIndex = 1011,
			["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
		}, ResizeHandle)

		local resizing = false
		local resizeInput = nil
		local startMouse = nil
		local startSize = nil
		local startCenter = nil
		local targetSize = nil
		local resizeStepConn = nil
		local lastLayoutTick = 0

		local function SetGripActive(active)
			local col = active and Color3.fromRGB(245, 220, 48) or Color3.fromRGB(222, 198, 30)
			local tr = active and 0 or 0.2
			Tw.Play(gripLine1, { BackgroundColor3 = col, BackgroundTransparency = tr }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			Tw.Play(gripLine2, { BackgroundColor3 = col, BackgroundTransparency = tr }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end

		local function StopResizeLoop()
			if resizeStepConn then
				resizeStepConn:Disconnect()
				resizeStepConn = nil
			end
		end

		local function EnsureResizeLoop()
			if resizeStepConn then return end
			resizeStepConn = RunService.RenderStepped:Connect(function(dt)
				if not Body or not Body.Parent or not targetSize or not startSize or not startCenter then
					StopResizeLoop()
					return
				end
				local scale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1
				local curW = Body.Size.X.Offset
				local curH = Body.Size.Y.Offset
				local alpha = 1 - math.exp(-26 * math.min(dt, 0.05))
				local nw = curW + (targetSize.X - curW) * alpha
				local nh = curH + (targetSize.Y - curH) * alpha
				local settled = math.abs(targetSize.X - nw) < 0.4 and math.abs(targetSize.Y - nh) < 0.4
				if settled then
					nw, nh = targetSize.X, targetSize.Y
				end
				local rw, rh = math.floor(nw + 0.5), math.floor(nh + 0.5)
				Body.Size = UDim2.new(0, rw, 0, rh)
				Body.Position = UDim2.fromOffset(
					startCenter.X + ((rw - startSize.X) * 0.5) * scale,
					startCenter.Y + ((rh - startSize.Y) * 0.5) * scale
				)
				F.WindowSize = Vector2.new(rw, rh)

				local now = os.clock()
				if settled or (now - lastLayoutTick >= 0.04) then
					lastLayoutTick = now
					if F.ActiveTabFrame then
						F.UpdateTabColumns(F.ActiveTabFrame)
						F.RefreshTabLayout(F.ActiveTabFrame)
					end
				end
				if settled and not resizing then
					StopResizeLoop()
					ScheduleRefreshAllLayouts()
				end
			end)
		end

		ResizeHandle.MouseEnter:Connect(function() SetGripActive(true) end)
		ResizeHandle.MouseLeave:Connect(function()
			if not resizing then SetGripActive(false) end
		end)

		ResizeHandle.InputBegan:Connect(function(input)
			if Minimized or F._minTween or resizing then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				Util.StopSmoothDrag(Body)
				resizing = true
				resizeInput = input
				SetGripActive(true)
				SnapToOffset()
				startMouse = Vector2.new(input.Position.X, input.Position.Y)
				startSize = Vector2.new(Body.Size.X.Offset, Body.Size.Y.Offset)
				startCenter = Vector2.new(Body.Position.X.Offset, Body.Position.Y.Offset)
				targetSize = startSize
				EnsureResizeLoop()
			end
		end)

		UIS.InputChanged:Connect(function(input)
			if not resizing or not startMouse or not startSize or not startCenter then return end
			if input == resizeInput
				or (resizeInput and resizeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
				or input.UserInputType == Enum.UserInputType.Touch then
				local scale = (MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale or 1
				local cam = workspace.CurrentCamera
				local vp = (cam and cam.ViewportSize) or Vector2.new(1920, 1080)
				local maxW = math.clamp(math.floor((vp.X - 20) / scale), F.MinWindowSize.X, 920)
				local maxH = math.clamp(math.floor((vp.Y - 20) / scale), F.MinWindowSize.Y, 680)

				local dx = (input.Position.X - startMouse.X) / scale
				local dy = (input.Position.Y - startMouse.Y) / scale
				local newW = math.floor(math.clamp(startSize.X + dx, F.MinWindowSize.X, maxW) + 0.5)
				local newH = math.floor(math.clamp(startSize.Y + dy, F.MinWindowSize.Y, maxH) + 0.5)
				targetSize = Vector2.new(newW, newH)
				EnsureResizeLoop()
			end
		end)

		UIS.InputEnded:Connect(function(input)
			if not resizing then return end
			if input == resizeInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				resizing = false
				resizeInput = nil
				SetGripActive(false)
				local saveW = targetSize and targetSize.X or F.WindowSize.X
				local saveH = targetSize and targetSize.Y or F.WindowSize.Y
				SaveSystem:Save("_opt_WindowW", saveW)
				SaveSystem:Save("_opt_WindowH", saveH)
			end
		end)
	end

	local BlurOverlay = Creator("Frame", {
		Name = "BlurOverlay",
		BackgroundColor3 = Color3.fromRGB(26, 25, 22),
		BackgroundTransparency = 0.52,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		Visible = false,
		Active = true,
		ZIndex = 4000,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Creator("TextButton", {
				Name = "ClickBlocker",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				Position = UDim2.new(0, 0, 0, 0),
				Text = "",
				AutoButtonColor = false,
				Active = true,
				ZIndex = 4000,
			})
		}
	}, Body)

	local Dialog = Creator("Frame", {
		Name = "ComfirmDialog",
		BackgroundColor3 = Color3.fromRGB(224, 223, 218),
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 240, 0, 112),
		Visible = false,
		Active = true,
		ZIndex = 4001,
		ClipsDescendants = true,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Thickness = 1.4,
				Transparency = 0.08,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, BlurOverlay)

	Creator("TextLabel", {
		Name = "DialogTitle",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 16),
		Size = UDim2.new(1, -24, 0, 18),
		Text = "Are you sure?",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4002,
	}, Dialog)

	Creator("TextLabel", {
		Name = "DialogSubtitle",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 36),
		Size = UDim2.new(1, -24, 0, 16),
		Text = "Close and destroy interface?",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4002,
	}, Dialog)

	local ComfirmDialog = Creator("TextButton", {
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.05,
		TextColor3 = Color3.fromRGB(40, 39, 35),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -14),
		Size = UDim2.new(0, 96, 0, 28),
		Text = "Yes",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		AutoButtonColor = false,
		Active = true,
		ZIndex = 4002,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
		}
	}, Dialog)

	local CancelDialog = Creator("TextButton", {
		Name = "CancelButton",
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.05,
		TextColor3 = Color3.fromRGB(92, 89, 78),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -14),
		Size = UDim2.new(0, 96, 0, 28),
		Text = "No",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		AutoButtonColor = false,
		Active = true,
		ZIndex = 4002,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
		}
	}, Dialog)

	local fullLockWasHidden = false

	Util.BindHover(
		ComfirmDialog,
		{ BackgroundColor3 = Color3.fromRGB(245, 240, 206) },
		{ BackgroundColor3 = Color3.fromRGB(237, 236, 231) }
	)
	Util.BindHover(
		CancelDialog,
		{ BackgroundColor3 = Color3.fromRGB(245, 240, 206) },
		{ BackgroundColor3 = Color3.fromRGB(237, 236, 231) }
	)

	CloseButton.MouseButton1Click:Connect(function()
		if Minimized then
			ExpandUI()
		end
		if IsCreditsOpen and IsCreditsOpen() then CloseCredits() end
		if IsSettingsOpen and IsSettingsOpen() then CloseSettings() end
		if IsSaveOpen and IsSaveOpen() then CloseSave() end
		BlurOverlay.BackgroundTransparency = 1
		BlurOverlay.Visible = true
		Dialog.Size = UDim2.new(0, 196, 0, 92)
		Dialog.BackgroundTransparency = 0.45
		Dialog.Visible = true
		Tw.Play(BlurOverlay, { BackgroundTransparency = 0.52 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		Tw.Play(Dialog, { Size = UDim2.new(0, 240, 0, 112), BackgroundTransparency = 0.02 }, 0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end)

	ComfirmDialog.MouseButton1Click:Connect(function()
		CircleClick(ComfirmDialog, Mouse.X, Mouse.Y)
		Tw.Play(BlurOverlay, { BackgroundTransparency = 1 }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Tw.Play(Dialog, { Size = UDim2.new(0, 196, 0, 92), BackgroundTransparency = 0.6 }, 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.In, function()
			BlurOverlay.Visible = false
			Dialog.Visible = false
			self:DestroyGui()
		end)
	end)

	CancelDialog.MouseButton1Click:Connect(function()
		CircleClick(CancelDialog, Mouse.X, Mouse.Y)
		Tw.Play(BlurOverlay, { BackgroundTransparency = 1 }, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Tw.Play(Dialog, { Size = UDim2.new(0, 196, 0, 92), BackgroundTransparency = 0.6 }, 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In, function()
			BlurOverlay.Visible = false
			Dialog.Visible = false
			Dialog.Size = UDim2.new(0, 240, 0, 112)
			Dialog.BackgroundTransparency = 0.02
			if fullLockWasHidden then
				CloseFullLock()
			end
		end)
	end)

	UIS.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if input.KeyCode == Enum.KeyCode.Unknown then return end
		if uiKeybindListening then
			UIKeybindCode = input.KeyCode
			SaveSystem:Save("_opt_UIKeybind", input.KeyCode.Name)
			uiKeybindListening = false
			if KeybindValueLabel then KeybindValueLabel.Text = input.KeyCode.Name end
			return
		end
		if UIS:GetFocusedTextBox() then return end
		if input.KeyCode == UIKeybindCode then
			ToggleUIVisible()
		end
	end)

	local uiVisible = true
	F._togTween = false
	F._visToken = 0

	ToggleUIVisible = function(forceState)
		local wantVisible = forceState
		if wantVisible == nil then wantVisible = not uiVisible end
		if wantVisible == uiVisible then return end

		uiVisible = wantVisible
		F._visToken = F._visToken + 1
		local token = F._visToken
		ToggleClose.Visible = true
		ToggleLogo.Visible = true

		local baseScale = (F.CurrentEffectiveScale and F.CurrentEffectiveScale > 0) and F.CurrentEffectiveScale
			or ((MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale)
			or ((UserSetScale and UserSetScale > 0) and UserSetScale)
			or 1
		local uiTrans = SaveSystem:Get("_opt_UITransparency", 0)

		if wantVisible then
			MainUIScale.Scale = baseScale * 0.90
			Body.BackgroundTransparency = math.min(1, uiTrans + 0.35)
			Body.Visible = true
			Tw.Play(MainUIScale, { Scale = baseScale }, 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			Tw.Play(Body, { BackgroundTransparency = uiTrans }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			if BodyVideo and BodyVideoHolder and BodyVideoHolder.Visible then
				pcall(function() BodyVideo.Playing = true; BodyVideo:Play() end)
			end
		else
			Util.StopSmoothDrag(Body)
			if BodyVideo and BodyVideoHolder and BodyVideoHolder.Visible then
				pcall(function() BodyVideo.Playing = false; BodyVideo:Pause() end)
			end
			Tw.Play(Body, { BackgroundTransparency = 1 }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Tw.Play(MainUIScale, { Scale = baseScale * 0.90 }, 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In, function()
				if F._visToken == token and not uiVisible then
					Body.Visible = false
					MainUIScale.Scale = baseScale
					Body.BackgroundTransparency = uiTrans
				end
			end)
		end

		F._togTween = false
	end

	local lastTogglePressTime = 0
	local function OnToggleLogoActivated()
		if togDrag.moved then return end
		local now = tick()
		if now - lastTogglePressTime < 0.22 then return end
		lastTogglePressTime = now
		ToggleUIVisible()
	end
	ToggleLogo.Activated:Connect(OnToggleLogoActivated)

	F.MakeDraggable = Util.MakeDraggable
	Util.MakeDraggable(TopFrame, Body)

	local TabContainer = Creator("Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 32),
		Position = UDim2.new(0, 0, 0, 38),
		ClipsDescendants = false,
	}, Body)
	F.TabContainer = TabContainer

	SearchBarFrame = Creator("Frame", {
		Name = "SearchBarFrame",
		BackgroundColor3 = Color3.fromRGB(237, 236, 231),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.new(0, 128, 0, 26),
		ZIndex = 6,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Thickness = 1,
				Transparency = 0.18,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		}
	}, TabContainer)

	Creator("ImageLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 6, 0.5, -6),
		Size = UDim2.new(0, 12, 0, 12),
		Image = "rbxassetid://3926305904",
		ImageRectOffset = Vector2.new(964, 324),
		ImageRectSize = Vector2.new(36, 36),
		ImageColor3 = Color3.fromRGB(245, 220, 48),
		ZIndex = 7,
	}, SearchBarFrame)

	local SearchBox = Creator("TextBox", {
		Name = "SearchBox",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 21, 0, 0),
		Size = UDim2.new(1, -36, 1, 0),
		Font = Enum.Font.Gotham,
		PlaceholderText = "Search...",
		PlaceholderColor3 = Color3.fromRGB(92, 89, 78),
		Text = "",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 7,
	}, SearchBarFrame)

	local SearchClearBtn = Creator("TextButton", {
		Name = "SearchClear",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -3, 0.5, 0),
		Size = UDim2.new(0, 14, 0, 14),
		Font = Enum.Font.GothamBold,
		Text = "×",
		TextColor3 = Color3.fromRGB(92, 89, 78),
		TextSize = 12,
		Visible = false,
		ZIndex = 8,
		AutoButtonColor = false,
	}, SearchBarFrame)

	local SearchCountBadge = Creator("TextLabel", {
		Name = "SearchCount",
		BackgroundColor3 = Color3.fromRGB(245, 240, 206),
		BackgroundTransparency = 0.2,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -2, 0, -6),
		Size = UDim2.new(0, 22, 0, 13),
		Font = Enum.Font.GothamBold,
		Text = "0",
		TextColor3 = Color3.fromRGB(40, 39, 35),
		TextSize = 9,
		Visible = false,
		ZIndex = 9,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
		}
	}, SearchBarFrame)

	local TabScroll = Creator("ScrollingFrame", {
		Name = "YellowTabScroll",
		Active = true,
		ScrollingEnabled = true,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 174, 0.5, 0),
		Size = UDim2.new(1, -214, 0, 30),
		CanvasPosition = Vector2.new(0, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(245, 220, 48),
		ScrollBarImageTransparency = 0.35,
		ClipsDescendants = true,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 7) }),
			Creator("UIPadding", {
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 2),
			}),
		}
	}, TabContainer)

	local TabLayout = Creator("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6)
	}, TabScroll)

	function F.RefreshTabScrollCanvas()
		DebouncedFitScrollCanvas(TabScroll, TabLayout, "X", 4)
	end
	RegisterLayoutRefresh(function() FitScrollCanvas(TabScroll, TabLayout, "X", 4) end)
	TabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(F.RefreshTabScrollCanvas)
	TabScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(F.RefreshTabScrollCanvas)
	TabScroll.ChildAdded:Connect(F.RefreshTabScrollCanvas)

	-- BEGIN TAB ARROWS
	local function CreateTabArrow(Name, Text, Position, AnchorPoint)
		local Button = Creator("TextButton", {
			Name = Name,
			Text = Text,
			AnchorPoint = AnchorPoint or Vector2.new(0, 0.5),
			Position = Position,
			Size = UDim2.new(0, 24, 0, 26),
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Font = Enum.Font.FredokaOne,
			TextSize = 18,
			TextColor3 = Color3.fromRGB(92, 89, 78),
			ZIndex = 5,
		}, TabContainer)
		Creator("UICorner", { CornerRadius = UDim.new(0, 6) }, Button)
		return Button
	end
	local TabPrevious = CreateTabArrow("TabPrevious", "‹", UDim2.new(0, 144, 0.5, 0), Vector2.new(0, 0.5))
	local TabNext = CreateTabArrow("TabNext", "›", UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5))
	local function TabScrollLimit()
		return math.max(0, TabScroll.AbsoluteCanvasSize.X - TabScroll.AbsoluteWindowSize.X)
	end
	local function RefreshTabArrows()
		local Offset, Limit = TabScroll.CanvasPosition.X, TabScrollLimit()
		local function SetEnabled(Button, Enabled)
			Button.Interactable = Enabled
			Button.Active = Enabled
			Button.AutoButtonColor = Enabled
			Button.TextTransparency = Enabled and 0 or 0.65
		end
		SetEnabled(TabPrevious, Offset > 1)
		SetEnabled(TabNext, Offset < Limit - 1)
	end
	local function StepTabs(Direction)
		local Step = math.max(1, TabScroll.AbsoluteWindowSize.X * 0.78)
		local Offset = math.clamp(TabScroll.CanvasPosition.X + Direction * Step, 0, TabScrollLimit())
		Tw.Play(TabScroll, { CanvasPosition = Vector2.new(Offset, 0) }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, RefreshTabArrows)
	end
	TabPrevious.Activated:Connect(function() StepTabs(-1) end)
	TabNext.Activated:Connect(function() StepTabs(1) end)
	TabScroll:GetPropertyChangedSignal("CanvasPosition"):Connect(RefreshTabArrows)
	TabScroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(RefreshTabArrows)
	TabScroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(RefreshTabArrows)
	RefreshTabArrows()
	-- END TAB ARROWS

	local MainContainer = Creator("Frame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -20, 1, -86),
		Position = UDim2.new(0, 10, 0, 74),
		ClipsDescendants = true,
	}, Body)
	F.MainContainer = MainContainer

	local Container = Creator("Folder", { Name = "Container" }, MainContainer)

	function F.UpdateTabColumns(sf)
		if not sf or not sf.Parent then return end
		local viewW = math.floor(UnscaledLayout(MainContainer.AbsoluteSize.X))
		if viewW < 40 then
			viewW = math.max(100, F.WindowSize.X - 20)
		end
		local gap = 10
		local allCols, visibleCols = {}, {}
		for _, ch in ipairs(sf:GetChildren()) do
			if ch:IsA("ScrollingFrame") and ch.Name == "SectionScroll" then
				table.insert(allCols, ch)
				if ch.Visible then table.insert(visibleCols, ch) end
			end
		end
		local totalCols = #allCols
		local colW = (totalCols <= 1) and viewW or math.floor((viewW - gap) / 2)
		for _, col in ipairs(allCols) do
			col.Size = UDim2.new(0, colW, 1, 0)
		end
		local visCount = #visibleCols
		if visCount <= 2 then
			sf.CanvasSize = UDim2.new(0, 0, 0, 0)
			sf.CanvasPosition = Vector2.new(0, 0)
			sf.ScrollingEnabled = false
		else
			local totalW = visCount * colW + (visCount - 1) * gap
			sf.CanvasSize = UDim2.new(0, totalW, 0, 0)
			sf.ScrollingEnabled = totalW > (viewW + 1)
		end
	end

	SearchRegistry = {}
	TabRegistry = {}
	local SearchMode = false
	local SearchActiveFrame = nil
	local PreSearchFrame = nil
	local transitioning = false
	local LastSearchMatches = {}

	local tabTransitionToken = 0
	function F.ActivateScroll(TargetScrollFrame, TargetTabButton, TargetUnderline, SkipAnim)
		if not SkipAnim and SearchActiveFrame == TargetScrollFrame then return end
		tabTransitionToken = tabTransitionToken + 1

		local prevEntry, prevIdx, targetIdx = nil, nil, nil
		for idx, v in ipairs(TabRegistry) do
			if v.scrollFrame == SearchActiveFrame then
				prevEntry = v
				prevIdx = idx
			end
			if v.scrollFrame == TargetScrollFrame then
				targetIdx = idx
			end
		end
		local slideDir = (prevIdx and targetIdx and targetIdx < prevIdx) and -1 or 1

		if prevEntry and prevEntry.tabButton ~= TargetTabButton then
			Tw.Play(prevEntry.tabButton, { BackgroundTransparency = 1.0 }, SkipAnim and 0 or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

			local prevTitle = prevEntry.tabButton:FindFirstChild("TabTitle")
			if prevTitle then
				Tw.Play(prevTitle, { TextColor3 = Color3.fromRGB(92, 89, 78) }, SkipAnim and 0 or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			else
				prevEntry.tabButton.TextColor3 = Color3.fromRGB(92, 89, 78)
			end

			local prevIcon = prevEntry.tabButton:FindFirstChild("TabIcon")
			if prevIcon then
				Tw.Play(prevIcon, { ImageColor3 = Color3.fromRGB(245, 220, 48) }, SkipAnim and 0 or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			end

			if prevEntry.tabUnderline then
				local oldLine = prevEntry.tabUnderline
				if not SkipAnim then
					Tw.Play(oldLine, { Size = UDim2.new(0, 0, 0, 2.5) }, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In, function()
						if SearchActiveFrame ~= prevEntry.scrollFrame then
							oldLine.Visible = false
						end
					end)
				else
					oldLine.Visible = false
					oldLine.Size = UDim2.new(0, 0, 0, 2.5)
				end
			end

			if prevEntry.scrollFrame then
				prevEntry.scrollFrame.Visible = false
			end
		end

		Tw.Play(TargetTabButton, { BackgroundTransparency = 1.0 }, SkipAnim and 0 or 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local activeTitle = TargetTabButton:FindFirstChild("TabTitle")
		if activeTitle then
			Tw.Play(activeTitle, { TextColor3 = Color3.fromRGB(40, 39, 35) }, SkipAnim and 0 or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		else
			TargetTabButton.TextColor3 = Color3.fromRGB(40, 39, 35)
		end

		local activeIcon = TargetTabButton:FindFirstChild("TabIcon")
		if activeIcon then
			Tw.Play(activeIcon, { ImageColor3 = Color3.fromRGB(222, 198, 30) }, SkipAnim and 0 or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		end

		if TargetUnderline then
			TargetUnderline.Visible = true
			if not SkipAnim then
				TargetUnderline.Size = UDim2.new(0, 0, 0, 2.5)
				Tw.Play(TargetUnderline, { Size = UDim2.new(0.85, 0, 0, 2.5) }, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			else
				TargetUnderline.Size = UDim2.new(0.85, 0, 0, 2.5)
			end
		end

		SearchActiveFrame = TargetScrollFrame
		F.ActiveTabFrame = TargetScrollFrame
		F.UpdateTabColumns(TargetScrollFrame)

		if not SkipAnim then
			TargetScrollFrame.Position = UDim2.new(0, slideDir * 18, 0, 0)
			TargetScrollFrame.Visible = true
			Tw.Play(TargetScrollFrame, { Position = UDim2.new(0, 0, 0, 0) }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		else
			TargetScrollFrame.Position = UDim2.new(0, 0, 0, 0)
			TargetScrollFrame.Visible = true
		end

		pcall(function()
			if TabScroll and TargetTabButton then
				local scrollX = TabScroll.AbsolutePosition.X
				local scrollW = TabScroll.AbsoluteSize.X
				local btnX = TargetTabButton.AbsolutePosition.X
				local btnW = TargetTabButton.AbsoluteSize.X
				local curCanvasX = TabScroll.CanvasPosition.X

				if btnX < scrollX then
					local targetX = math.max(0, curCanvasX - (scrollX - btnX) - 10)
					Tw.Play(TabScroll, { CanvasPosition = Vector2.new(targetX, 0) }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				elseif (btnX + btnW) > (scrollX + scrollW) then
					local targetX = curCanvasX + ((btnX + btnW) - (scrollX + scrollW)) + 10
					Tw.Play(TabScroll, { CanvasPosition = Vector2.new(targetX, 0) }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				end
			end
		end)

		task.defer(function()
			F.RefreshTabLayout(TargetScrollFrame)
		end)
	end

	function F.RefreshSectionVisibility()
		local SectionScrolls, Seen = {}, {}
		for _, v in ipairs(SearchRegistry) do
			if not Seen[v.sectionScroll] then
				Seen[v.sectionScroll] = true
				table.insert(SectionScrolls, v.sectionScroll)
			end
		end
		for _, ss in ipairs(SectionScrolls) do
			local ColumnVisible = false
			for _, x in ipairs(ss:GetChildren()) do
				if x.Name == "Section" then
					local SectionVisible = false
					for _, v in ipairs(SearchRegistry) do
						if v.sectionScroll == ss and v.sectionFrame == x and v.elementFrame.Visible then
							SectionVisible = true; break
						end
					end
					x.Visible = SectionVisible
					if SectionVisible then ColumnVisible = true end
				end
			end
			ss.Visible = ColumnVisible
		end
		local SeenSF, Columns = {}, {}
		for _, v in ipairs(SearchRegistry) do
			if not SeenSF[v.scrollFrame] then
				SeenSF[v.scrollFrame] = true
				Columns[v.scrollFrame] = {}
			end
		end
		for _, x in ipairs(SearchRegistry) do
			local list = Columns[x.scrollFrame]
			local already = false
			for _, v in ipairs(list) do
				if v == x.sectionScroll then
					already = true; break
				end
			end
			if not already then table.insert(list, x.sectionScroll) end
		end
		for sf, _ in pairs(Columns) do
			F.UpdateTabColumns(sf)
		end
		ScheduleRefreshAllLayouts()
	end

	local SearchHistoryFrame = Creator("Frame", {
		Name = "SearchHistoryFrame",
		BackgroundColor3 = Color3.fromRGB(232, 231, 226),
		BackgroundTransparency = 0.04,
		Position = UDim2.new(0, 10, 0, 70),
		Size = UDim2.new(0, 220, 0, 0),
		Visible = false,
		ZIndex = 50,
		ClipsDescendants = true,
		["Children"] = {
			Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Creator("UIStroke", {
				Color = Color3.fromRGB(245, 220, 48),
				Thickness = 1.2,
				Transparency = 0.12,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Creator("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 2),
			}),
			Creator("UIPadding", {
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 6),
				PaddingLeft = UDim.new(0, 6),
				PaddingRight = UDim.new(0, 6),
			}),
		}
	}, Body)

	local SearchTreeScroll = Creator("ScrollingFrame", {
		Name = "SearchTreeScroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -8, 0, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ZIndex = 51,
		Visible = false,
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ScrollingEnabled = true,
		["Children"] = {
			Creator("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 2),
			}),
		}
	}, SearchHistoryFrame)

	local function HideSearchPanel()
		F._searchPanelOpen = false
		Tw.Play(SearchHistoryFrame, { Size = UDim2.new(0, 220, 0, 0) }, 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.In, function()
			if not F._searchPanelOpen then
				SearchHistoryFrame.Visible = false
				SearchTreeScroll.Visible = false
				SearchTreeScroll.Size = UDim2.new(1, -8, 0, 0)
				SearchTreeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
			end
		end)
	end

	function F.fuzzyMatch(str, pattern)
		str = str:lower()
		pattern = pattern:lower()
		local patternIdx = 1
		local strIdx = 1
		while patternIdx <= #pattern and strIdx <= #str do
			if pattern:sub(patternIdx, patternIdx) == str:sub(strIdx, strIdx) then
				patternIdx = patternIdx + 1
			end
			strIdx = strIdx + 1
		end
		return patternIdx > #pattern
	end

	function F.SplitWords(s)
		local words = {}
		for w in string.gmatch(string.lower(s), "%S+") do
			table.insert(words, w)
		end
		return words
	end

	function F.ScoreSearchEntry(entry, query)
		local q = query:lower()
		local title = (entry.title or ""):lower()
		local menu = (entry.menuTitle or ""):lower()
		local tab = (entry.tabTitle or ""):lower()
		local path = tab .. " " .. menu .. " " .. title
		local score = 0

		if title == q then return 200 end
		if title:sub(1, #q) == q then score = math.max(score, 160) end
		if title:find(q, 1, true) then score = math.max(score, 120) end
		if menu:find(q, 1, true) then score = math.max(score, 90) end
		if tab:find(q, 1, true) then score = math.max(score, 70) end

		local words = F.SplitWords(q)
		if #words > 1 then
			local allHit = true
			local wordScore = 0
			for _, w in ipairs(words) do
				if path:find(w, 1, true) then
					wordScore = wordScore + 25
				else
					allHit = false
				end
			end
			if allHit then score = math.max(score, 100 + wordScore) end
		end

		if F.fuzzyMatch(title, query) then score = math.max(score, 45) end
		if F.fuzzyMatch(path, query) then score = math.max(score, 35) end
		return score
	end

	local SearchHistory = SaveSystem:Get("_opt_SearchHistory", {})

	function F.SaveSearchToHistory(query)
		query = query:gsub("^%s+", ""):gsub("%s+$", "")
		if query == "" or #query < 2 then return end
		for i = #SearchHistory, 1, -1 do
			if SearchHistory[i] == query then
				table.remove(SearchHistory, i)
			end
		end
		table.insert(SearchHistory, 1, query)
		if #SearchHistory > 8 then
			table.remove(SearchHistory, 9)
		end
		SaveSystem:Save("_opt_SearchHistory", SearchHistory)
	end

	function F.NavigateToSearchEntry(entry)
		if not entry then return end
		for _, v in ipairs(TabRegistry) do
			if v.scrollFrame == entry.scrollFrame then
				F.ActivateScroll(v.scrollFrame, v.tabButton, v.tabUnderline, true)
				break
			end
		end
		entry.elementFrame.Visible = true
		entry.sectionFrame.Visible = true
		entry.sectionScroll.Visible = true
		F.RefreshSectionVisibility()

		task.defer(function()
			local el = entry.elementFrame
			local sc = entry.sectionScroll
			if not (el and el.Parent and sc and sc.Parent) then return end
			local rel = el.AbsolutePosition.Y - sc.AbsolutePosition.Y + sc.CanvasPosition.Y
			local targetY = math.max(0, rel - 40)
			UISettings:Tween(sc, { CanvasPosition = Vector2.new(0, targetY) }, 0.28, Enum.EasingStyle.Quint)

			local flash = Creator("Frame", {
				BackgroundColor3 = ThemeColor("Accent") or Color3.fromRGB(245, 240, 206),
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 1, 0),
				ZIndex = 50,
				["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 6) }) }
			}, el)
			UISettings:Tween(flash, { BackgroundTransparency = 1 }, 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, function()
				if flash then flash:Destroy() end
			end)
			local stroke = el:FindFirstChildOfClass("UIStroke")
			if not stroke then
				stroke = Creator("UIStroke", {
					Color = ThemeColor("Accent") or Color3.fromRGB(245, 220, 48),
					Transparency = 0.2,
					Thickness = 1.5,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}, el)
				task.delay(0.8, function() if stroke and stroke.Parent then stroke:Destroy() end end)
			else
				local oldT = stroke.Transparency
				stroke.Transparency = 0.15
				task.delay(0.8, function() if stroke and stroke.Parent then stroke.Transparency = oldT end end)
			end
		end)
	end

	function F.UpdateSearchTreeUI(matches, query)
		for _, child in ipairs(SearchTreeScroll:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		local order = 0
		local contentH = 0

		if query == "" or not matches or #matches == 0 then
			SearchTreeScroll.Visible = false
			SearchTreeScroll.Size = UDim2.new(1, -8, 0, 0)
			SearchTreeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
			return 0
		end

		local grouped = {}
		for _, entry in ipairs(matches) do
			local tabKey = entry.tabTitle or "Tab"
			grouped[tabKey] = grouped[tabKey] or {}
			local menuKey = entry.menuTitle or "Section"
			grouped[tabKey][menuKey] = grouped[tabKey][menuKey] or {}
			table.insert(grouped[tabKey][menuKey], entry)
		end

		for tabName, menus in pairs(grouped) do
			order = order + 1
			contentH = contentH + 16 + 2
			Creator("TextLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 16),
				Font = Enum.Font.GothamBold,
				Text = "" .. tabName,
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = order,
				ZIndex = 10001,
			}, SearchTreeScroll)
			for menuName, items in pairs(menus) do
				order = order + 1
				contentH = contentH + 14 + 2
				Creator("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -8, 0, 14),
					Font = Enum.Font.GothamSemibold,
					Text = "  └ " .. menuName,
					TextColor3 = Color3.fromRGB(92, 89, 78),
					TextSize = 9,
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = order,
					ZIndex = 10001,
				}, SearchTreeScroll)
				for _, entry in ipairs(items) do
					order = order + 1
					contentH = contentH + 20 + 2
					local btn = Creator("TextButton", {
						BackgroundColor3 = Color3.fromRGB(237, 236, 231),
						BackgroundTransparency = 0.35,
						Size = UDim2.new(1, -12, 0, 20),
						Font = Enum.Font.Gotham,
						Text = "      • " .. (entry.title or ""),
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextSize = 9,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						LayoutOrder = order,
						ZIndex = 10001,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 4) }),
						}
					}, SearchTreeScroll)
					btn.MouseButton1Click:Connect(function()
						F.NavigateToSearchEntry(entry)
						HideSearchPanel()
					end)
				end
			end
		end

		if order <= 0 or contentH <= 0 then
			SearchTreeScroll.Visible = false
			SearchTreeScroll.Size = UDim2.new(1, -8, 0, 0)
			SearchTreeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
			SearchTreeScroll.ScrollingEnabled = false
			return 0
		end

		local viewH = math.max(UnscaledLayout(SearchTreeScroll.AbsoluteSize.Y), 1)
		local needsScroll = contentH > viewH + 1
		SearchTreeScroll.CanvasSize = UDim2.new(0, 0, 0, needsScroll and contentH or 0)
		SearchTreeScroll.ScrollingEnabled = needsScroll
		SearchTreeScroll.ElasticBehavior = Enum.ElasticBehavior.Never
		SearchTreeScroll.Visible = true
		return contentH
	end

	function F.UpdateHistoryUI(showTree)
		for _, child in ipairs(SearchHistoryFrame:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				if child.Name ~= "SearchTreeScroll" and child ~= SearchTreeScroll then
					child:Destroy()
				end
			end
		end

		local panelHeight = 0
		if showTree then
			local treeH = 0
			if SearchTreeScroll.Visible then
				treeH = SearchTreeScroll.CanvasSize.Y.Offset
			end
			if treeH <= 0 then
				HideSearchPanel()
				return
			end
			local viewH = math.min(treeH, 180)
			SearchTreeScroll.Size = UDim2.new(1, -8, 0, viewH)
			panelHeight = viewH + 12
		else
			SearchTreeScroll.Visible = false
			SearchTreeScroll.Size = UDim2.new(1, -8, 0, 0)
			if #SearchHistory <= 0 then
				HideSearchPanel()
				return
			end
			Creator("TextLabel", {
				Name = "HistoryHeader",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 14),
				Font = Enum.Font.GothamBold,
				Text = "Recent",
				TextColor3 = Color3.fromRGB(92, 89, 78),
				TextSize = 9,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = 1,
				ZIndex = 10000,
			}, SearchHistoryFrame)
			for i, query in ipairs(SearchHistory) do
				local btn = Creator("TextButton", {
					BackgroundColor3 = Color3.fromRGB(237, 236, 231),
					BackgroundTransparency = 0.5,
					Size = UDim2.new(1, 0, 0, 20),
					Font = Enum.Font.Gotham,
					Text = "  " .. query,
					TextColor3 = Color3.fromRGB(92, 89, 78),
					TextSize = 10,
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = i + 1,
					ZIndex = 10000,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 4) })
					}
				}, SearchHistoryFrame)
				btn.MouseButton1Click:Connect(function()
					SearchBox.Text = query
					DoSearch(query)
					HideSearchPanel()
				end)
			end
			panelHeight = (#SearchHistory + 1) * 22 + 12
		end

		if panelHeight <= 0 then
			HideSearchPanel()
			return
		end
		F._searchPanelOpen = true
		SearchHistoryFrame.Visible = true
		Tw.Play(SearchHistoryFrame, { Size = UDim2.new(0, 220, 0, panelHeight) }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end

	function DoSearch(query)
		query = query:lower():gsub("^%s+", ""):gsub("%s+$", "")
		SearchClearBtn.Visible = query ~= ""
		if query == "" then
			SearchMode = false
			LastSearchMatches = {}
			SearchCountBadge.Visible = false
			F.UpdateSearchTreeUI({}, "")
			HideSearchPanel()
			for _, v in ipairs(SearchRegistry) do
				v.elementFrame.Visible = true
				v.sectionFrame.Visible = true
				v.sectionScroll.Visible = true
			end
			for _, v in ipairs(TabRegistry) do
				F.UpdateTabColumns(v.scrollFrame)
			end
			for _, v in ipairs(TabRegistry) do v.tabButton.Visible = true end
			if PreSearchFrame then
				for _, v in ipairs(TabRegistry) do
					if v.scrollFrame == PreSearchFrame then
						F.ActivateScroll(v.scrollFrame, v.tabButton, v.tabUnderline, true)
						break
					end
				end
				PreSearchFrame = nil
			else
				if #TabRegistry > 0 then
					local e = TabRegistry[1]
					F.ActivateScroll(e.scrollFrame, e.tabButton, e.tabUnderline)
				end
			end
			return
		end
		if not SearchMode then
			SearchMode = true
			PreSearchFrame = SearchActiveFrame
		end
		for _, v in ipairs(SearchRegistry) do v.elementFrame.Visible = false end
		for _, v in ipairs(TabRegistry) do
			v.tabButton.Visible = false
			v.scrollFrame.Visible = false
			v.tabButton.TextColor3 = Color3.fromRGB(40, 39, 35)
			local tt = v.tabButton:FindFirstChild("TabTitle")
			if tt then tt.TextColor3 = Color3.fromRGB(40, 39, 35) end
			v.tabUnderline.Visible = false
		end
		local MatchedScrolls, MatchedScrollSet = {}, {}
		local scored = {}
		for _, entry in ipairs(SearchRegistry) do
			local score = F.ScoreSearchEntry(entry, query)
			if score > 0 then
				table.insert(scored, { entry = entry, score = score })
			end
		end
		table.sort(scored, function(a, b) return a.score > b.score end)
		LastSearchMatches = {}
		for _, item in ipairs(scored) do
			local entry = item.entry
			table.insert(LastSearchMatches, entry)
			entry.elementFrame.Visible = true
			if not MatchedScrollSet[entry.scrollFrame] then
				MatchedScrollSet[entry.scrollFrame] = true
				table.insert(MatchedScrolls, entry.scrollFrame)
			end
			for _, v in ipairs(TabRegistry) do
				if v.scrollFrame == entry.scrollFrame then
					v.tabButton.Visible = true; break
				end
			end
		end
		local matchCount = #LastSearchMatches
		SearchCountBadge.Visible = matchCount > 0
		SearchCountBadge.Text = tostring(matchCount)
		SearchCountBadge.Size = UDim2.new(0, math.max(22, #tostring(matchCount) * 8 + 10), 0, 14)
		local treeH = F.UpdateSearchTreeUI(LastSearchMatches, query)
		if treeH <= 0 then
			HideSearchPanel()
		else
			F.UpdateHistoryUI(true)
		end
		if #MatchedScrolls == 0 then return end
		F.RefreshSectionVisibility()
		for _, v in ipairs(TabRegistry) do
			if v.scrollFrame == MatchedScrolls[1] then
				F.ActivateScroll(v.scrollFrame, v.tabButton, v.tabUnderline, true)
				break
			end
		end
	end
	local searchToken = 0
	SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local text = SearchBox.Text
		SearchClearBtn.Visible = text ~= ""
		searchToken = searchToken + 1
		local token = searchToken
		task.delay(0.08, function()
			if token ~= searchToken then return end
			DoSearch(text)
			if text == "" then
				HideSearchPanel()
			end
		end)
	end)
	SearchClearBtn.MouseButton1Click:Connect(function()
		SearchBox.Text = ""
		DoSearch("")
		HideSearchPanel()
		SearchBox:CaptureFocus()
	end)
	SearchBox.Focused:Connect(function()
		UISettings:Tween(SearchBarFrame, { BackgroundTransparency = 0.2 }, 0.15)
		local q = SearchBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if q ~= "" and #LastSearchMatches > 0 then
			F.UpdateSearchTreeUI(LastSearchMatches, q)
			F.UpdateHistoryUI(true)
		elseif q == "" and #SearchHistory > 0 then
			F.UpdateHistoryUI(false)
		else
			HideSearchPanel()
		end
	end)
	SearchBox.FocusLost:Connect(function(enterPressed)
		UISettings:Tween(SearchBarFrame, { BackgroundTransparency = 0.4 }, 0.2)
		if enterPressed then
			F.SaveSearchToHistory(SearchBox.Text)
		end
		task.delay(0.25, function()
			if not SearchBox:IsFocused() then
				HideSearchPanel()
			end
		end)
	end)

	local Tabs = {}
	local FirstTab = true

	function Tabs:AddTab(Tab_Title, Tab_Icon, condition)
		if type(Tab_Title) == "table" then
			local tCfg = Tab_Title
			Tab_Title = tCfg.Name or tCfg.Title or tCfg[1] or "Tab"
			Tab_Icon = tCfg.Icon or tCfg[2] or Tab_Icon
			condition = tCfg.Condition or condition
		end
		if not checkCondition(condition) then return dummyObj end
		if Tab_Title == "Webhook" and not F.SettingsTabAdded then
			self:AddTab("Settings", "settings-quantum")
		end
		local IconMapping = {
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
			["craft-quantum"] = "rbxassetid://118197342073112"
		}

		local icon_size, icon_padding, extra_padding = 16, 6, 12
		local tab_text_size = 14
		local ScrollFrame

		local Tab = Creator("TextButton", {
			BackgroundColor3 = Color3.fromRGB(237, 236, 231),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.FredokaOne,
			TextColor3 = Color3.fromRGB(92, 89, 78),
			TextSize = tab_text_size,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = "",
			ClipsDescendants = false,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
				Creator("ImageLabel", {
					Name = "TabIcon",
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0, 0.5),
					Size = UDim2.new(0, icon_size, 0, icon_size),
					Position = UDim2.new(0, 5, 0.5, 0),
					Image = IconMapping[Tab_Icon] or "",
					ImageColor3 = Color3.fromRGB(245, 220, 48),
					ScaleType = Enum.ScaleType.Fit,
				}),
				Creator("TextLabel", {
					Name = "TabTitle",
					BackgroundTransparency = 1,
					Font = Enum.Font.FredokaOne,
					TextColor3 = Color3.fromRGB(92, 89, 78),
					TextSize = tab_text_size,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = Tab_Title,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 24, 0.5, 0),
					Size = UDim2.new(0, 0, 1, 0),
				})
			}
		}, nil)

		local tabTitleLabel = Tab:FindFirstChild("TabTitle")
		local tabIconLabel = Tab:FindFirstChild("TabIcon")

		Tab.MouseEnter:Connect(function()
			if SearchActiveFrame ~= ScrollFrame then
				Tw.Play(Tab, { BackgroundTransparency = 0.55 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				if tabTitleLabel then
					Tw.Play(tabTitleLabel, { TextColor3 = Color3.fromRGB(40, 39, 35) }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				end
				if tabIconLabel then
					Tw.Play(tabIconLabel, { ImageColor3 = Color3.fromRGB(222, 198, 30) }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				end
			end
		end)
		Tab.MouseLeave:Connect(function()
			if SearchActiveFrame ~= ScrollFrame then
				Tw.Play(Tab, { BackgroundTransparency = 1 }, 0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				if tabTitleLabel then
					Tw.Play(tabTitleLabel, { TextColor3 = Color3.fromRGB(92, 89, 78) }, 0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				end
				if tabIconLabel then
					Tw.Play(tabIconLabel, { ImageColor3 = Color3.fromRGB(245, 220, 48) }, 0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				end
			end
		end)

		local function RefreshTabSize()
			local textWidth = TextService:GetTextSize(
				tabTitleLabel and tabTitleLabel.Text or Tab_Title,
				tab_text_size,
				Enum.Font.FredokaOne,
				Vector2.new(4096, 24)
			).X
			Tab.Size = UDim2.new(0, icon_padding + icon_size + extra_padding + textWidth, 0, 24)
			if tabTitleLabel then
				tabTitleLabel.Size = UDim2.new(0, textWidth + 4, 1, 0)
			end
		end
		RegisterLayoutRefresh(RefreshTabSize)
		if tabTitleLabel then tabTitleLabel:GetPropertyChangedSignal("Text"):Connect(RefreshTabSize) end
		RefreshTabSize()

		local TabUnderline = Creator("Frame", {
			Name = "Tab_Underline",
			BackgroundColor3 = Color3.fromRGB(245, 240, 206),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.new(0.5, 0, 0, 3),
			Position = UDim2.new(0.5, 0, 1, 1),
			Visible = false,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
				Creator("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
					}),
					Rotation = 0,
				}),
			}
		}, Tab)

		F.TabOrder = (F.TabOrder or 0) + 1
		Tab.LayoutOrder = F.TabOrder
		Tab.Parent = TabScroll
		if Tab_Title == "Settings" then
			F.SettingsTabAdded = true
			SettingsBtn.Visible = false
			Tab.Activated:Connect(F.OpenSettingsMenu)
			return dummyObj
		end

		ScrollFrame = Creator("ScrollingFrame", {
			Name = "ScrollingFrame",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 0, 0),
			Size = UDim2.new(1, 0, 1, 0),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			ScrollBarImageColor3 = Color3.fromRGB(245, 220, 48),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ElasticBehavior = Enum.ElasticBehavior.Never,
			ScrollingEnabled = false,
			Visible = false,
			ClipsDescendants = true
		}, Container)

		local ScrollLayout = Creator("UIListLayout", {
			Name = "Scrolling_Layout",
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10)
		}, ScrollFrame)

		local function RefreshTabColumns()
			F.UpdateTabColumns(ScrollFrame)
		end
		RegisterLayoutRefresh(RefreshTabColumns)
		MainContainer:GetPropertyChangedSignal("AbsoluteSize"):Connect(RefreshTabColumns)
		ScrollFrame.ChildAdded:Connect(RefreshTabColumns)
		ScrollFrame.ChildRemoved:Connect(RefreshTabColumns)

		table.insert(TabRegistry, {
			tabButton = Tab,
			tabUnderline = TabUnderline,
			scrollFrame = ScrollFrame,
		})

		if FirstTab then
			FirstTab = false
			F.ActivateScroll(ScrollFrame, Tab, TabUnderline, true)
		end

		Tab.MouseButton1Click:Connect(function()
			if SearchMode then
				F.ActivateScroll(ScrollFrame, Tab, TabUnderline)
				F.RefreshSectionVisibility()
			else
				if SearchBox.Text ~= "" then SearchBox.Text = "" end
				F.ActivateScroll(ScrollFrame, Tab, TabUnderline)
			end
		end)

		local Section = {}
		function Section:addSection(condition)
			if not checkCondition(condition) then return dummyObj end
			local SectionScroll = Creator("ScrollingFrame", {
				Name = "SectionScroll",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(0, math.floor((F.WindowSize.X - 30) / 2), 1, 0),
				ScrollBarThickness = 2,
				ScrollBarImageColor3 = Color3.fromRGB(222, 198, 30),
				ScrollBarImageTransparency = 0.45,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				Active = true,
				ClipsDescendants = true,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				AutomaticCanvasSize = Enum.AutomaticSize.None,
				ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
				ScrollingEnabled = true,
				["Children"] = {
					Creator("UIPadding", {
						PaddingTop = UDim.new(0, 4),
						PaddingBottom = UDim.new(0, 14),
						PaddingLeft = UDim.new(0, 2),
						PaddingRight = UDim.new(0, 5),
					}),
				}
			}, ScrollFrame)

			local SectionLayout = Creator("UIListLayout", {
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 10)
			}, SectionScroll)

			local function RefreshSectionScrollCanvas()
				if not SectionScroll or not SectionScroll.Parent then return end
				local sumH, count = 0, 0
				for _, child in ipairs(SectionScroll:GetChildren()) do
					if child:IsA("GuiObject") and child.Visible then
						local h = child.Size.Y.Offset
						if child.AutomaticSize == Enum.AutomaticSize.Y or child.AutomaticSize == Enum.AutomaticSize.XY or h <= 0 then
							h = math.max(h, UnscaledLayout(child.AbsoluteSize.Y))
						end
						sumH = sumH + h
						count = count + 1
					end
				end
				if count > 1 then
					sumH = sumH + (count - 1) * SectionLayout.Padding.Offset
				end
				local layoutH = UnscaledLayout(SectionLayout.AbsoluteContentSize.Y)
				local contentH = math.max(sumH, layoutH) + 20
				local viewH = UnscaledLayout(SectionScroll.AbsoluteSize.Y)
				if viewH < 2 then
					viewH = math.max(0, F.WindowSize.Y - 86)
				end
				local needsScroll = contentH > (viewH + 1)
				SectionScroll.CanvasSize = UDim2.new(0, 0, 0, needsScroll and math.ceil(contentH) or 0)
				SectionScroll.ScrollingEnabled = true
				pcall(function()
					SectionScroll.ElasticBehavior = needsScroll and Enum.ElasticBehavior.WhenScrollable or Enum.ElasticBehavior.Never
				end)
				if not needsScroll then
					SectionScroll.CanvasPosition = Vector2.new(0, 0)
				end
			end

			local secScrollQueued = false
			local function ScheduleSectionScrollCanvas()
				if secScrollQueued then return end
				secScrollQueued = true
				task.defer(function()
					secScrollQueued = false
					RefreshSectionScrollCanvas()
				end)
			end

			F.UpdateTabColumns(ScrollFrame)
			F.RegisterTabLayout(ScrollFrame, ScheduleSectionScrollCanvas)
			RegisterLayoutRefresh(ScheduleSectionScrollCanvas)
			SectionLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ScheduleSectionScrollCanvas)
			SectionScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSectionScrollCanvas)
			SectionScroll.ChildAdded:Connect(function(ch)
				if ch:IsA("GuiObject") then
					ch:GetPropertyChangedSignal("Size"):Connect(ScheduleSectionScrollCanvas)
					ch:GetPropertyChangedSignal("Visible"):Connect(ScheduleSectionScrollCanvas)
					if ch.AutomaticSize ~= Enum.AutomaticSize.None then
						ch:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSectionScrollCanvas)
					end
				end
				ScheduleSectionScrollCanvas()
			end)
			SectionScroll.ChildRemoved:Connect(ScheduleSectionScrollCanvas)

			local Menus = {}
			function Menus:addMenu(Menu_Title, condition)
				if not checkCondition(condition) then return dummyObj end
				local Section = Creator("Frame", {
					Name = "Section",
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 20),
					ClipsDescendants = false,
				}, SectionScroll)

				local InnerSection = Creator("Frame", {
					Name = "InnerSection",
					BackgroundColor3 = ThemeColor("Secondary"),
					BackgroundTransparency = 0.08,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 2, 0, 2),
					Size = UDim2.new(1, -4, 0, 25),
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
						Creator("UIStroke", {
							Color = ThemeColor("Accent"),
							Thickness = 1.2,
							Transparency = 0.10,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						}),
						Creator("UIPadding", {
							PaddingTop = UDim.new(0, 6),
							PaddingBottom = UDim.new(0, 8),
						}),
					}
				}, Section)

				local SectionListLayout = Creator("UIListLayout", {
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}, InnerSection)

				local TitleContainer = Creator("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 22),
					["Children"] = {
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							BorderSizePixel = 0,
							Size = UDim2.new(0.76, 0, 1, 0),
							Position = UDim2.new(0.12, 0, 0, 0),
							Font = Enum.Font.FredokaOne,
							Text = Menu_Title,
							TextColor3 = Color3.fromRGB(40, 39, 35),
							TextSize = 15,
							TextTruncate = Enum.TextTruncate.AtEnd,
							TextXAlignment = Enum.TextXAlignment.Center,
							ZIndex = 3,
						})
					}
				}, InnerSection)

				local litGrad1 = Creator("UIGradient", { Color = ThemeColor("Lit"), Rotation = 60 })
				local litGrad2 = Creator("UIGradient", { Color = ThemeColor("Lit"), Rotation = 60 })
				RegisterLitGradient(litGrad1)
				RegisterLitGradient(litGrad2)

				local menuDecoLeft = Creator("Frame", {
					BackgroundColor3 = ThemeColor("Accent") or Color3.fromRGB(245, 240, 206),
					BorderSizePixel = 0,
					Size = UDim2.new(0.08, 0, 0, 2),
					Position = UDim2.new(0.02, 0, 0.5, -1),
					ZIndex = 2,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0.5) }),
						litGrad1
					}
				}, TitleContainer)
				local menuDecoRight = Creator("Frame", {
					BackgroundColor3 = ThemeColor("Accent") or Color3.fromRGB(245, 240, 206),
					BorderSizePixel = 0,
					Size = UDim2.new(0.08, 0, 0, 2),
					Position = UDim2.new(0.90, 0, 0.5, -1),
					ZIndex = 2,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0.5) }),
						litGrad2
					}
				}, TitleContainer)
				RegisterThemeElement(menuDecoLeft, "BackgroundColor3", "Accent")
				RegisterThemeElement(menuDecoRight, "BackgroundColor3", "Accent")

				local secSizeQueued = false
				local function SectionSize()
					local sumH, count = 0, 0
					for _, child in ipairs(InnerSection:GetChildren()) do
						if child:IsA("GuiObject") and child.Visible then
							local h = child.Size.Y.Offset
							if child.AutomaticSize == Enum.AutomaticSize.Y or child.AutomaticSize == Enum.AutomaticSize.XY or h <= 0 then
								h = math.max(h, UnscaledLayout(child.AbsoluteSize.Y))
							end
							sumH = sumH + h
							count = count + 1
						end
					end
					if count > 1 then
						sumH = sumH + (count - 1) * SectionListLayout.Padding.Offset
					end
					local layoutH = UnscaledLayout(SectionListLayout.AbsoluteContentSize.Y)
					local Height = math.max(math.max(sumH, layoutH) + 14, 36)
					Section.Size = UDim2.new(1, 0, 0, math.ceil(Height) + 4)
					InnerSection.Size = UDim2.new(1, -4, 0, math.ceil(Height))
					ScheduleSectionScrollCanvas()
				end
				local function ScheduleSectionSize()
					if secSizeQueued then return end
					secSizeQueued = true
					task.defer(function()
						secSizeQueued = false
						SectionSize()
					end)
				end
				F.RegisterTabLayout(ScrollFrame, ScheduleSectionSize)
				RegisterLayoutRefresh(ScheduleSectionSize)
				SectionListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ScheduleSectionSize)
				InnerSection.ChildAdded:Connect(function(ch)
					if ch:IsA("GuiObject") then
						ch:GetPropertyChangedSignal("Size"):Connect(ScheduleSectionSize)
						ch:GetPropertyChangedSignal("Visible"):Connect(ScheduleSectionSize)
						if ch.AutomaticSize ~= Enum.AutomaticSize.None then
							ch:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSectionSize)
						end
					end
					ScheduleSectionSize()
				end)
				SectionSize()

				local function RegisterElement(elementFrame, titleText)
					elementFrame:SetAttribute("STX_SearchElement", true)
					local entry = {
						tabButton     = Tab,
						scrollFrame   = ScrollFrame,
						sectionScroll = SectionScroll,
						sectionFrame  = Section,
						elementFrame  = elementFrame,
						tabTitle      = Tab_Title,
						menuTitle     = Menu_Title,
						title         = titleText or "",
						favKey        = (Tab_Title or "") .. "|" .. (Menu_Title or "") .. "|" .. (titleText or ""),
					}
					table.insert(SearchRegistry, entry)
					FavoritesAPI.Entries[entry.favKey] = entry

					local function isPinned()
						for _, k in ipairs(FavoritesAPI.List) do
							if k == entry.favKey then return true end
						end
						return false
					end

					local function togglePin()
						local list = FavoritesAPI.List
						local idx
						for i, k in ipairs(list) do
							if k == entry.favKey then idx = i; break end
						end
						if idx then
							table.remove(list, idx)
							Library.Notification:Notify({ Title = "Favorites", Description = "Removed " .. (entry.title or "") }, { Time = 2 })
						else
							table.insert(list, entry.favKey)
							Library.Notification:Notify({ Title = "Favorites", Description = "Pinned " .. (entry.title or "") }, { Time = 2 })
						end
						SaveSystem:Save("_favorites", list)
						if FavoritesAPI.Refresh then FavoritesAPI.Refresh() end
						local pulse = Creator("Frame", {
							BackgroundColor3 = ThemeColor("Primary"),
							BackgroundTransparency = 0.4,
							Size = UDim2.new(1, 0, 1, 0),
							ZIndex = 40,
							["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 6) }) }
						}, elementFrame)
						UISettings:Tween(pulse, { BackgroundTransparency = 1 }, 0.4, Enum.EasingStyle.Quad, nil, function()
							if pulse then pulse:Destroy() end
						end)
					end

					local function showStarButton()
						local old = elementFrame:FindFirstChild("_FavStar")
						if old then old:Destroy() end
						local pinned = isPinned()
						local star = Creator("TextButton", {
							Name = "_FavStar",
							AnchorPoint = Vector2.new(1, 0.5),
							BackgroundTransparency = 1,
							BorderSizePixel = 0,
							Position = UDim2.new(1, -6, 0.5, 0),
							Size = UDim2.new(0, 22, 0, 22),
							Font = Enum.Font.GothamBold,
							Text = pinned and "★" or "☆",
							TextColor3 = pinned and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(92, 89, 78),
							TextSize = 16,
							ZIndex = 60,
							AutoButtonColor = false,
						}, elementFrame)
						star.MouseButton1Click:Connect(function()
							togglePin()
							if star and star.Parent then star:Destroy() end
						end)
						task.delay(3.5, function()
							if star and star.Parent then star:Destroy() end
						end)
					end

					local lastTapTime = 0
					local lastTapPos = Vector2.zero
					elementFrame.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton2 then
							showStarButton()
							return
						end
						if input.UserInputType == Enum.UserInputType.Touch then
							local now = os.clock()
							local pos = Vector2.new(input.Position.X, input.Position.Y)
							if (now - lastTapTime <= 0.35) and ((pos - lastTapPos).Magnitude < 40) then
								lastTapTime = 0
								togglePin()
							else
								lastTapTime = now
								lastTapPos = pos
							end
						end
					end)
				end

				local Funcs = {}

				function Funcs:addButton(Title_Button, callback, locked, condition, liteAllowed)
					if type(Title_Button) == "table" then
						local cfg = Title_Button
						Title_Button = cfg.Name or cfg.Title or cfg.Text or "Button"
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						condition = cfg.Condition or condition
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(condition) then return dummyObj end
					callback = callback or function() end
					local MainButton = Creator("TextButton", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.4,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, 32),
						AutoButtonColor = false,
						Text = "",
						ClipsDescendants = true,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
							Creator("TextLabel", {
								Name = "ButtonLabel",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 10, 0, 0),
								Size = UDim2.new(1, -30, 1, 0),
								Font = Enum.Font.GothamBold,
								Text = Title_Button,
								TextColor3 = Color3.fromRGB(40, 39, 35),
								TextXAlignment = Enum.TextXAlignment.Left,
								TextWrapped = false,
								TextScaled = false,
								TextSize = 12,
								TextTruncate = Enum.TextTruncate.AtEnd,
								ZIndex = 3,
							}),
							Creator("TextLabel", {
								Name = "Arrow",
								BackgroundTransparency = 1,
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -12, 0.5, 0),
								Size = UDim2.new(0, 14, 0, 14),
								Font = Enum.Font.GothamBold,
								Text = "›",
								TextColor3 = Color3.fromRGB(92, 89, 78),
								TextScaled = true,
								ZIndex = 3,
							}),
						}
					}, InnerSection)
					RegisterElement(MainButton, Title_Button)
					local Arrow = MainButton:FindFirstChild("Arrow")
					local ButtonLabel = MainButton:FindFirstChild("ButtonLabel")
					RegisterTranslatable(ButtonLabel, Title_Button)
					MainButton.MouseEnter:Connect(function()
						UISettings:Tween(MainButton, { BackgroundTransparency = 0.24 }, 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
						UISettings:Tween(ButtonLabel, { TextColor3 = Color3.fromRGB(40, 39, 35) }, 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
						UISettings:Tween(Arrow,
							{ Position = UDim2.new(1, -8, 0.5, 0), TextColor3 = Color3.fromRGB(92, 89, 78) }, 0.20,
							Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					end)
					MainButton.MouseLeave:Connect(function()
						UISettings:Tween(MainButton, { BackgroundTransparency = 0.40 }, 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
						UISettings:Tween(ButtonLabel, { TextColor3 = Color3.fromRGB(40, 39, 35) }, 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
						UISettings:Tween(Arrow,
							{ Position = UDim2.new(1, -12, 0.5, 0), TextColor3 = Color3.fromRGB(92, 89, 78) }, 0.22,
							Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
					end)
					MainButton.MouseButton1Click:Connect(function()
						CircleClick(MainButton, Mouse.X, Mouse.Y)
						UISettings:Tween(Arrow, { Position = UDim2.new(1, -5, 0.5, 0) }, 0.10, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, function()
							UISettings:Tween(Arrow, { Position = UDim2.new(1, -8, 0.5, 0) }, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						end)
						pcall(callback)
					end)
					RegisterKeyLocked(MainButton, locked)
					return
				end
				function Funcs:addToggle(Title, default, callback, locked, description, savekey, condition, subtoggles, liteAllowed)
					if type(Title) == "table" then
						local cfg = Title
						Title = cfg.Name or cfg.Title or cfg.Text or "Toggle"
						default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						description = cfg.Description or cfg.Desc or description
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						condition = cfg.Condition or condition
						subtoggles = cfg.SubToggles or cfg.subtoggles or subtoggles
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(condition) then return dummyObj end
					callback = callback or function() end
					default = default or false

					if savekey then SaveSystem:RegisterKey(savekey) end
					if savekey then
						if (not locked or F.HasKeyAccess()) and not IsFullLocked() then
							local saved = SaveSystem:Get(savekey, nil)
							if saved ~= nil then
								default = saved
							end
						end
					end

					local Description, DescriptionHeight = Util.DescMetrics(description, Enum.Font.Gotham, 11, 150)
					local frameHeight = DescriptionHeight > 0 and (28 + DescriptionHeight) or 32

					local ToggleFrame = Creator("TextButton", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.4,
						Size = UDim2.new(1, -16, 0, frameHeight),
						Position = UDim2.new(0, 0, 0, 0),
						BorderSizePixel = 0,
						AutoButtonColor = false,
						Text = "",
						ClipsDescendants = true,
						["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 6) }) }
					}, InnerSection)

					RegisterElement(ToggleFrame, Title)

					local BGFrame = Creator("Frame", {
						BackgroundColor3 = default and Color3.fromRGB(248, 236, 150) or Color3.fromRGB(222, 221, 215),
						Position = UDim2.new(1, -46, 0.5, -9),
						Size = UDim2.new(0, 36, 0, 18),
						BorderSizePixel = 0,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
							Creator("UIStroke", {
								Color = Color3.fromRGB(245, 220, 48),
								Transparency = 0.25,
								Thickness = 1.2,
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							}),
						}
					}, ToggleFrame)

					local SlideButton = Creator("ImageLabel", {
						AnchorPoint = Vector2.new(0, 0.5),
						Size = UDim2.fromOffset(14, 14),
						Position = default and UDim2.new(0, 19, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
						Image = "http://www.roblox.com/asset/?id=12266946128",
						ImageTransparency = default and 0 or 0.5,
						BackgroundTransparency = 1,
						ImageColor3 = Color3.fromRGB(222, 198, 30),
					}, BGFrame)

					local SlideGradient = Creator("UIGradient", {
						Color = ThemeColor("Lit"),
						Rotation = 90,
					}, SlideButton)
					SlideGradient.Enabled = default
					RegisterLitGradient(SlideGradient)
					local ToggleTitle = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 10, 0, 7),
						Size = UDim2.new(1, -66, 0, 20),
						Font = Enum.Font.GothamBold,
						Text = Title,
						TextColor3 = default and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(40, 39, 35),
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						TextScaled = false,
						TextSize = 12,
						TextTruncate = Enum.TextTruncate.AtEnd,
						["Children"] = { MakeTextConstraint(14, 8) }
					}, ToggleFrame)
					RegisterTranslatable(ToggleTitle, Title)
					if DescriptionHeight > 0 then
						local DescLabel = Creator("TextLabel", {
							Name = "DescLabel",
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 10, 0, 22),
							Size = UDim2.new(1, -66, 0, DescriptionHeight),
							Font = Enum.Font.Gotham,
							Text = Description,
							TextColor3 = Color3.fromRGB(92, 89, 78),
							TextXAlignment = Enum.TextXAlignment.Left,
							TextYAlignment = Enum.TextYAlignment.Top,
							TextWrapped = true,
							TextSize = 11,
							ZIndex = 2,
						}, ToggleFrame)
						RegisterTranslatable(DescLabel, description)
					end
					-- Reflow against the actual column width, including translated text.
					local function ReflowToggle()
						local innerW = UnscaledLayout(InnerSection.AbsoluteSize.X)
						if innerW < 40 then
							innerW = math.floor((F.WindowSize.X - 30) / 2) - 11
						end
						local width = math.max(80, innerW - 82)
						local titleHeight = math.max(18, Util.TextHeight(ToggleTitle.Text, Enum.Font.GothamBold, 12, width))
						local desc = ToggleFrame:FindFirstChild("DescLabel")
						ToggleTitle.Position = UDim2.new(0, 10, 0, desc and 7 or 8)
						ToggleTitle.Size = UDim2.new(1, -66, 0, titleHeight)
						local height = (desc and 14 or 16) + titleHeight
						if desc then
							local _, descHeight = Util.DescMetrics(desc.Text, Enum.Font.Gotham, 11, width)
							desc.Position = UDim2.new(0, 10, 0, 9 + titleHeight)
							desc.Size = UDim2.new(1, -66, 0, descHeight)
							height = height + 4 + descHeight
						end
						ToggleFrame.Size = UDim2.new(1, -16, 0, math.max(34, height))
					end
					InnerSection:GetPropertyChangedSignal("AbsoluteSize"):Connect(ReflowToggle)
					ToggleTitle:GetPropertyChangedSignal("Text"):Connect(ReflowToggle)
					if ToggleFrame:FindFirstChild("DescLabel") then
						ToggleFrame.DescLabel:GetPropertyChangedSignal("Text"):Connect(ReflowToggle)
					end
					F.RegisterTabLayout(ScrollFrame, ReflowToggle)
					RegisterLayoutRefresh(ReflowToggle)
					ReflowToggle()
					local ToggleState = (locked and not F.HasKeyAccess()) and false or default
					local SubFrames = {}
					local ToggleStroke = ToggleFrame:FindFirstChild("SurfaceBorder")

					local function UpdateSubVisibility()
						for _, subData in ipairs(SubFrames) do
							if subData.Optional then
								subData.Frame.Visible = ToggleState
							end
							if subData.SetInteractable then
								subData.SetInteractable(ToggleState)
							end
						end
					end

					local function UpdateToggle(isInit)
						local dur = isInit and 0 or 0.24
						Tw.Play(SlideButton, {
							Position = ToggleState and UDim2.new(0, 19, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
							ImageTransparency = ToggleState and 0 or 0.5,
							ImageColor3 = Color3.fromRGB(222, 198, 30),
						}, dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						if not isInit then
							Tw.Play(SlideButton, { Size = UDim2.fromOffset(16, 13) }, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, function()
								Tw.Play(SlideButton, { Size = UDim2.fromOffset(14, 14) }, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
							end)
						end
						SlideGradient.Enabled = ToggleState
						Tw.Play(BGFrame, {
							BackgroundColor3 = ToggleState and Color3.fromRGB(248, 236, 150) or Color3.fromRGB(222, 221, 215)
						}, dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						Tw.Play(ToggleTitle, {
							TextColor3 = ToggleState and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(92, 89, 78)
						}, dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						if not isInit and savekey and (not locked or F.HasKeyAccess()) then
							SaveSystem:ElementSave(savekey, ToggleState)
						end
						pcall(callback, ToggleState)
						UpdateSubVisibility()
					end

					ToggleFrame.MouseEnter:Connect(function()
						Tw.Play(ToggleFrame, { BackgroundTransparency = 0.22 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						if ToggleStroke then Tw.Play(ToggleStroke, { Transparency = 0.02 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
					end)
					ToggleFrame.MouseLeave:Connect(function()
						Tw.Play(ToggleFrame, { BackgroundTransparency = 0.40 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						if ToggleStroke then Tw.Play(ToggleStroke, { Transparency = 0.15 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
					end)

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Toggle",
							Default = default,
							Set = function(state, fireCb)
								ToggleState = state == true
								Tw.Play(SlideButton, {
									Position = ToggleState and UDim2.new(0, 19, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
									ImageTransparency = ToggleState and 0 or 0.5,
									ImageColor3 = Color3.fromRGB(222, 198, 30),
								}, 0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
								SlideGradient.Enabled = ToggleState
								Tw.Play(BGFrame, {
									BackgroundColor3 = ToggleState and Color3.fromRGB(248, 236, 150) or Color3.fromRGB(222, 221, 215)
								}, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
								Tw.Play(ToggleTitle, {
									TextColor3 = ToggleState and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(92, 89, 78)
								}, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
								UpdateSubVisibility()
								if fireCb ~= false then
									pcall(callback, ToggleState)
								end
							end,
							Get = function() return ToggleState end,
						})
					end

					UpdateToggle(true)

					local lastToggleClick = 0
					local function OnToggleClick()
						local now = os.clock()
						if now - lastToggleClick < 0.16 then return end
						lastToggleClick = now
						CircleClick(ToggleFrame, Mouse.X, Mouse.Y)
						ToggleState = not ToggleState
						UpdateToggle(false)
					end
					ToggleFrame.Activated:Connect(OnToggleClick)
					ToggleFrame.MouseButton1Click:Connect(OnToggleClick)

					if locked and savekey then
						table.insert(ToggleRegistry, {
							saveKey = savekey,
							UpdateFn = function()
								if F.HasKeyAccess() then
									local saved = SaveSystem:Get(savekey, nil)
									ToggleState = saved ~= nil and saved or default
									UpdateToggle()
								end
							end
						})
					end
					RegisterKeyLocked(ToggleFrame, locked)

					if type(subtoggles) == "table" then
					local originName = savekey or Title:lower():gsub("%s+", "")
					for idx, subConfig in ipairs(subtoggles) do
						local subTitle = subConfig.Title or subConfig[1] or "Sub Toggle"
						local subDefault = subConfig.Default or subConfig[2] or false
						local subCallback = subConfig.Callback or subConfig[3] or function() end
						local subSaveKey = subConfig.SaveKey or subConfig.savekey or (originName .. "_sub" .. idx)
						local isOptional = subConfig.Optional == true

						SaveSystem:RegisterKey(subSaveKey)
						if (not locked or F.HasKeyAccess()) and not IsFullLocked() then
							local saved = SaveSystem:Get(subSaveKey, nil)
							if saved ~= nil then subDefault = saved end
						end

						local SubFrame = Creator("TextButton", {
							BackgroundColor3 = ThemeColor("Primary"),
							BackgroundTransparency = 0.48,
							Size = UDim2.new(1, -38, 0, 28),
							BorderSizePixel = 0,
							AutoButtonColor = false,
							Text = "",
							Active = ToggleState,
							Visible = not isOptional or ToggleState,
							ClipsDescendants = true,
							["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 6) }) }
						}, InnerSection)

						RegisterElement(SubFrame, subTitle .. " (" .. Title .. ")")

						local SubBG = Creator("Frame", {
							BackgroundColor3 = ThemeColor("Primary"),
							Position = UDim2.new(1, -40, 0.5, -8),
							Size = UDim2.new(0, 30, 0, 16),
							BorderSizePixel = 0,
							["Children"] = {
								Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
								Creator("UIStroke", {
									Color = Color3.fromRGB(245, 220, 48),
									Transparency = 0.8,
									Thickness = 2,
									ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
								}),
							}
						}, SubFrame)

						local SubStroke = SubBG.UIStroke

						local SubSlide = Creator("ImageLabel", {
							AnchorPoint = Vector2.new(0, 0.5),
							Size = UDim2.fromOffset(12, 12),
							Position = subDefault and UDim2.new(0, 16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
							Image = "http://www.roblox.com/asset/?id=12266946128",
							ImageTransparency = subDefault and 0 or 0.5,
							BackgroundTransparency = 1,
							ImageColor3 = Color3.fromRGB(222, 198, 30),
						}, SubBG)

						local SubGradient = Creator("UIGradient", {
							Color = ThemeColor("Lit"),
							Rotation = 90,
						}, SubSlide)
						SubGradient.Enabled = subDefault
						RegisterLitGradient(SubGradient)

						local SubTitleLabel = Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 10, 0, 0),
							Size = UDim2.new(1, -52, 1, 0),
							Font = Enum.Font.GothamBold,
							Text = subTitle,
							TextColor3 = subDefault and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(92, 89, 78),
							TextXAlignment = Enum.TextXAlignment.Left,
							TextWrapped = false,
							TextScaled = false,
							TextSize = 11,
							TextTruncate = Enum.TextTruncate.AtEnd,
						}, SubFrame)

						RegisterTranslatable(SubTitleLabel, subTitle)

						local subState = subDefault
						local function UpdateSub(isInit)
							local dur = isInit and 0 or 0.24
							Tw.Play(SubSlide, {
								Position = subState and UDim2.new(0, 16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
								ImageTransparency = subState and 0 or 0.5,
							}, dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
							SubGradient.Enabled = subState
							Tw.Play(SubTitleLabel, {
								TextColor3 = subState and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(92, 89, 78)
							}, dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
							Tw.Play(SubFrame, {
								BackgroundTransparency = subState and 0.35 or 0.48
							}, dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
							if not isInit and (not locked or F.HasKeyAccess()) then
								SaveSystem:ElementSave(subSaveKey, subState)
							end
							subCallback(subState)
						end

						if subSaveKey then
							SaveSystem:RegisterControl(subSaveKey, {
								Type = "SubToggle",
								Default = subConfig.Default or subConfig[2] or false,
								Set = function(state, fireCb)
									subState = state == true
									UISettings:Tween(SubSlide, {
										Position = subState and UDim2.new(0, 16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0),
										ImageTransparency = subState and 0 or 0.5,
									}, 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
									SubGradient.Enabled = subState
									UISettings:Tween(SubTitleLabel, {
										TextColor3 = subState and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(92, 89, 78)
									}, 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
									UISettings:Tween(SubFrame, {
										BackgroundTransparency = subState and 0.35 or 0.48
									}, 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
									if fireCb ~= false then
										pcall(subCallback, subState)
									end
								end,
								Get = function() return subState end,
							})
						end

						local function SetInteractable(enabled)
							SubFrame.Active = enabled
							UISettings:Tween(SubFrame, {
								BackgroundTransparency = enabled and (subState and 0.35 or 0.48) or 0.75
							}, 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
							UISettings:Tween(SubTitleLabel, {
								TextTransparency = enabled and 0 or 0.6,
								TextColor3 = enabled and (subState and Color3.fromRGB(40, 39, 35) or Color3.fromRGB(92, 89, 78)) or Color3.fromRGB(92, 89, 78)
							}, 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
							UISettings:Tween(SubBG, {
								BackgroundTransparency = enabled and 0 or 0.65
							}, 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
							UISettings:Tween(SubSlide, {
								ImageTransparency = enabled and (subState and 0 or 0.5) or 0.75
							}, 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
							UISettings:Tween(SubStroke, {
								Transparency = enabled and 0.8 or 0.9
							}, 0.3, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
						end

						local lastSubClick = 0
						local function OnSubClick()
							if not ToggleState then return end
							local now = os.clock()
							if now - lastSubClick < 0.16 then return end
							lastSubClick = now
							CircleClick(SubFrame, Mouse.X, Mouse.Y)
							subState = not subState
							UpdateSub(false)
						end
						SubFrame.Activated:Connect(OnSubClick)
						SubFrame.MouseButton1Click:Connect(OnSubClick)

						UpdateSub(true)
						SetInteractable(ToggleState)
						table.insert(SubFrames, { Frame = SubFrame, Optional = isOptional, SetInteractable = SetInteractable })
					end
				end

					return {
						Update = function(state)
							ToggleState = state
							UpdateToggle()
						end,
						Get = function() return ToggleState end,
						Frame = ToggleFrame,
					}
				end
				function Funcs:addSlider(slider_title, min, max, default, callback, locked, step, savekey, condition, liteAllowed)
					if type(slider_title) == "table" then
						local cfg = slider_title
						slider_title = cfg.Name or cfg.Title or cfg.Text or "Slider"
						min = cfg.Min or cfg.Minimum or min
						max = cfg.Max or cfg.Maximum or max
						default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						step = cfg.Step or cfg.Increment or cfg.Precise or step
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						condition = cfg.Condition or condition
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(condition) then return dummyObj end
					callback = callback or function() end
					min = min or 0
					max = max or 100
					step = step or 1

					if savekey then SaveSystem:RegisterKey(savekey) end
					if savekey then
						if not locked or F.HasKeyAccess() then
							local saved = SaveSystem:Get(savekey, nil)
							if saved ~= nil then default = saved end
						end
					end

					default = math.clamp(default or min, min, max)
					local decimal = select(2, tostring(step):find("%.")) and #tostring(step) - tostring(step):find("%.") or
						0
					local formatString = "%." .. decimal .. "f"

					local function round(val)
						return math.floor(val / step + 0.5) * step
					end

					local SliderFrame = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.4,
						Size = UDim2.new(1, -16, 0, 54),
						Position = UDim2.new(0, 0, 0, 0),
						BorderSizePixel = 0,
						ClipsDescendants = true,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
						}
					}, InnerSection)
					
					local GlowStroke = SliderFrame:FindFirstChild("SurfaceBorder")

					local SliderTitle = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -68, 0, 18),
						Position = UDim2.new(0, 10, 0, 8),
						Font = Enum.Font.GothamBold,
						Text = slider_title,
						TextSize = 12,
						TextColor3 = Color3.fromRGB(40, 39, 35),
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = false,
						TextScaled = false,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ZIndex = 3,
					}, SliderFrame)

					RegisterTranslatable(SliderTitle, slider_title)
					RegisterElement(SliderFrame, slider_title)

					local ValueCount = Creator("TextBox", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.2,
						Position = UDim2.new(1, -56, 0, 6),
						Size = UDim2.new(0, 46, 0, 20),
						Font = Enum.Font.GothamBold,
						Text = string.format(formatString, default),
						TextSize = 12,
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextXAlignment = Enum.TextXAlignment.Center,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ClipsDescendants = true,
						ClearTextOnFocus = false,
						ZIndex = 3,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIStroke",
								{
									Color = Color3.fromRGB(245, 220, 48),
									Transparency = 0.72,
									Thickness = 1,
									ApplyStrokeMode =
										Enum.ApplyStrokeMode.Border
								}),
						}
					}, SliderFrame)

					local BGSlider = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.1,
						Position = UDim2.new(0, 12, 0, 34),
						Size = UDim2.new(1, -24, 0, 10),
						ZIndex = 2,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
							Creator("UIStroke",
								{
									Color = Color3.fromRGB(245, 220, 48),
									Transparency = 0.82,
									Thickness = 1,
									ApplyStrokeMode =
										Enum.ApplyStrokeMode.Border
								}),
						}
					}, SliderFrame)

					local sliderFillGrad = Creator("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
							ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
						}),
						Rotation = 0,
					})
					RegisterButtonGradient(sliderFillGrad)

					local SliderFill = Creator("Frame", {
						BackgroundTransparency = 0,
						Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
						ZIndex = 3,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
							sliderFillGrad,
						}
					}, BGSlider)

					local Thumb = Creator("Frame", {
						Name = "Thumb",
						BackgroundColor3 = ThemeColor("Primary"),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new((default - min) / (max - min), 0, 0.5, 0),
						Size = UDim2.new(0, 13, 0, 13),
						ZIndex = 5,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
							Creator("UIStroke",
								{
									Color = Color3.fromRGB(245, 220, 48),
									Transparency = 0.3,
									Thickness = 1.5,
									ApplyStrokeMode =
										Enum.ApplyStrokeMode.Border
								}),
							Creator("Frame", {
								BackgroundColor3 = Color3.fromRGB(245, 240, 206),
								AnchorPoint = Vector2.new(0.5, 0.5),
								Position = UDim2.new(0.5, 0, 0.5, 0),
								Size = UDim2.new(0, 5, 0, 5),
								ZIndex = 6,
								["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
							}),
						}
					}, BGSlider)

					local dragging = false
					local currentSliderVal = default

					local function SetSlider(value, animate, skipSave)
						currentSliderVal = value
						local ratio = (max > min) and math.clamp((value - min) / (max - min), 0, 1) or 0
						if animate == true then
							Tw.Play(SliderFill, { Size = UDim2.new(ratio, 0, 1, 0) }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
							Tw.Play(Thumb, { Position = UDim2.new(ratio, 0, 0.5, 0) }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						elseif animate == "live" then
							Tw.Play(SliderFill, { Size = UDim2.new(ratio, 0, 1, 0) }, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
							Tw.Play(Thumb, { Position = UDim2.new(ratio, 0, 0.5, 0) }, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
						else
							SliderFill.Size = UDim2.new(ratio, 0, 1, 0)
							Thumb.Position = UDim2.new(ratio, 0, 0.5, 0)
						end
						ValueCount.Text = string.format(formatString, value)
						if not skipSave and savekey and (not locked or F.HasKeyAccess()) then SaveSystem:ElementSave(savekey, value) end
						pcall(callback, value)
					end

					local function LiveSlider(x)
						local absW = BGSlider.AbsoluteSize.X
						if absW <= 0 then return end
						local rel = math.clamp((x - BGSlider.AbsolutePosition.X) / absW, 0, 1)
						local nextVal = round(min + (max - min) * rel)
						if nextVal ~= currentSliderVal then
							SetSlider(nextVal, "live", true)
						end
					end

					SetSlider(default, false, true)

					local activeDragInput = nil

					SliderFrame.MouseEnter:Connect(function()
						Tw.Play(SliderFrame, { BackgroundTransparency = 0.22 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						if GlowStroke then Tw.Play(GlowStroke, { Transparency = 0.02 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
					end)
					SliderFrame.MouseLeave:Connect(function()
						if not dragging then
							Tw.Play(SliderFrame, { BackgroundTransparency = 0.40 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
							if GlowStroke then Tw.Play(GlowStroke, { Transparency = 0.15 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
						end
					end)

					local function BeginDrag(input)
						if activeDragInput ~= nil then return end
						if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
							dragging = true
							activeDragInput = input
							SectionScroll.ScrollingEnabled = false
							LiveSlider(input.Position.X)
							if GlowStroke then Tw.Play(GlowStroke, { Transparency = 0 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
							Tw.Play(Thumb, { Size = UDim2.new(0, 16, 0, 16) }, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						end
					end

					BGSlider.InputBegan:Connect(BeginDrag)
					Thumb.InputBegan:Connect(BeginDrag)
					SliderFrame.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
							local relY = input.Position.Y - SliderFrame.AbsolutePosition.Y
							if relY >= 28 then BeginDrag(input) end
						end
					end)
					UIS.InputChanged:Connect(function(input)
						if not dragging or not activeDragInput then return end
						if input == activeDragInput or (activeDragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
							LiveSlider(input.Position.X)
						end
					end)
					UIS.InputEnded:Connect(function(input)
						if not dragging then return end
						if input == activeDragInput or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							dragging = false
							activeDragInput = nil
							SectionScroll.ScrollingEnabled = true
							if savekey and (not locked or F.HasKeyAccess()) then
								SaveSystem:ElementSave(savekey, currentSliderVal)
							end
							if GlowStroke then Tw.Play(GlowStroke, { Transparency = 0.15 }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
							Tw.Play(Thumb, { Size = UDim2.new(0, 13, 0, 13) }, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
							Tw.Play(SliderFrame, { BackgroundTransparency = 0.40 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						end
					end)

					ValueCount.FocusLost:Connect(function()
						local val = tonumber(ValueCount.Text)
						if val then
							SetSlider(round(math.clamp(val, min, max)), true)
						else
							SetSlider(default, true)
						end
					end)

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Slider",
							Default = default,
							Set = function(val, fireCb)
								val = tonumber(val) or default
								val = math.clamp(val, min, max)
								local ratio = (val - min) / (max - min)
								SliderFill:TweenSize(UDim2.new(ratio, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quint, 0.15, true)
								UISettings:Tween(Thumb, { Position = UDim2.new(ratio, 0, 0.5, 0) }, 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
								ValueCount.Text = string.format(formatString, val)
								if fireCb ~= false then pcall(callback, val) end
							end,
							Get = function() return tonumber(ValueCount.Text) or default end,
						})
					end

                if locked and savekey then
                    table.insert(ToggleRegistry, {
                        saveKey = savekey,
                        UpdateFn = function()
                            if F.HasKeyAccess() then
                                local saved = SaveSystem:Get(savekey, nil)
                                SetSlider(math.clamp(saved ~= nil and saved or default, min, max))
                            else
                                SetSlider(default)
                            end
                        end
                    })
                end
					RegisterKeyLocked(SliderFrame, locked)
					return
				end

				function Funcs:addDropdown(title, default, options, callback, locked, multimode, savekey, condition, liteAllowed)
					if type(title) == "table" then
						local cfg = title
						title = cfg.Name or cfg.Title or cfg.Text or "Dropdown"
						default = (cfg.Default ~= nil and cfg.Default) or (cfg.Value ~= nil and cfg.Value) or default
						options = cfg.Options or cfg.Values or options
						callback = cfg.Callback or cfg.Function or callback
						locked = cfg.Locked or locked
						multimode = cfg.Multi or cfg.Multimode or cfg.multimode or multimode
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						condition = cfg.Condition or condition
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(condition) then return dummyObj end
					default = default or 1
					options = options or {}
					callback = callback or function() end

					if savekey then SaveSystem:RegisterKey(savekey) end
                    if savekey then
                        if not locked or F.HasKeyAccess() then
                            local saved = SaveSystem:Get(savekey, nil)
                            if saved ~= nil then default = saved end
                        end
                    end
					local SelectedIndices = {}
					local FilteredOptions = {}

					local function AddIndex(i)
						if not table.find(SelectedIndices, i) then table.insert(SelectedIndices, i) end
					end
					local function RemoveIndex(i)
						for k, v in ipairs(SelectedIndices) do
							if v == i then
								table.remove(SelectedIndices, k); return
							end
						end
					end
					local function SelectedValues()
						local t = {}
						for _, i in ipairs(SelectedIndices) do t[#t + 1] = options[i] end
						return t
					end
					local function FormatSelection(selected, limit)
						limit = limit or 2
						if #selected == 0 then
							return "None"
						elseif #selected <= limit then
							return table.concat(selected, ", ")
						else
							local shown = {}
							for i = 1, limit do shown[i] = selected[i] end
							return table.concat(shown, ", ") .. "  +" .. (#selected - limit)
						end
					end
					local function InitializeSelection()
						local function SetAdd(val)
							if #options < 1 then return end
							local idx = type(val) == "number" and math.clamp(val, 1, #options) or
								type(val) == "string" and table.find(options, val)
							if idx then AddIndex(idx) end
						end
						if multimode then
							if typeof(default) == "table" then
								for _, v in ipairs(default) do SetAdd(v) end
							else
								SetAdd(default)
							end
							if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
						else
							SetAdd(default)
							if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
						end
					end
					InitializeSelection()

					local DropdownFrame = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.4,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, 32),
						ClipsDescendants = true,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
						}
					}, InnerSection)

					local GlowStroke = DropdownFrame:FindFirstChild("SurfaceBorder")

					RegisterElement(DropdownFrame, title)

					local DropTitle = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 10, 0, 0),
						Size = UDim2.new(1, -116, 1, 0),
						Font = Enum.Font.GothamBold,
						TextColor3 = Color3.fromRGB(40, 39, 35),
						TextXAlignment = Enum.TextXAlignment.Left,
						Text = title,
						TextWrapped = false,
						TextScaled = false,
						TextSize = 12,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ZIndex = 3,
					}, DropdownFrame)

					local SelectedBox = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.15,
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -28, 0.5, 0),
						Size = UDim2.new(0, 74, 0, 22),
						ZIndex = 3,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIStroke",
								{
									Color = Color3.fromRGB(245, 220, 48),
									Transparency = 0.25,
									Thickness = 1,
									ApplyStrokeMode =
										Enum.ApplyStrokeMode.Border
								}),
						}
					}, DropdownFrame)

					local SelectedText = Creator("TextLabel", {
						BackgroundTransparency = 1,
						Size = UDim2.new(1, -10, 1, 0),
						Position = UDim2.new(0, 5, 0, 0),
						Font = Enum.Font.GothamBold,
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextScaled = false,
						TextWrapped = false,
						TextSize = 10,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Center,
						Text = multimode and FormatSelection(SelectedValues(), 2) or
							(options[SelectedIndices[1]] or "None"),
						ZIndex = 4,
					}, SelectedBox)

					local DropIcon = Creator("ImageButton", {
						BackgroundTransparency = 1,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -8, 0.5, 0),
						Size = UDim2.new(0, 16, 0, 16),
						Image = "rbxassetid://95968409641902",
						ImageColor3 = Color3.fromRGB(245, 220, 48),
						ZIndex = 4,
					}, DropdownFrame)

					local DropHitbox = Creator("TextButton", {
						Name = "DropHitbox",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 1, 0),
						Text = "",
						AutoButtonColor = false,
						ZIndex = 5,
					}, DropdownFrame)

					local Blocker = Creator("Frame", {
						Visible = false,
						Active = true,
						BackgroundTransparency = 0.55,
						BackgroundColor3 = Color3.fromRGB(26, 25, 22),
						Size = UDim2.new(1, 0, 1, 0),
						ZIndex = 9,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
						}
					}, Body)

					local DialogBackground = Creator("Frame", {
						Visible = false,
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0.5, 0, 0.5, 0),
						BackgroundTransparency = 0.04,
						Size = UDim2.new(0, 250, 0, 0),
						BackgroundColor3 = Color3.fromRGB(224, 223, 218),
						ZIndex = 10,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 10) }),
							Creator("UIStroke",
								{
									Color = Color3.fromRGB(245, 220, 48),
									Transparency = 0.10,
									Thickness = 1.4,
									ApplyStrokeMode = Enum.ApplyStrokeMode.Border
								}),
						}
					}, Body)

					Creator("TextLabel", {
						Size = UDim2.new(1, -40, 0, 20),
						Position = UDim2.new(0, 12, 0, 8),
						BackgroundTransparency = 1,
						Text = title,
						Font = Enum.Font.GothamBold,
						TextSize = 13,
						TextColor3 = Color3.fromRGB(40, 39, 35),
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 11,
					}, DialogBackground)

					local DDCloseButton = Creator("TextButton", {
						Text = "×",
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextSize = 18,
						Font = Enum.Font.GothamBold,
						Size = UDim2.new(0, 22, 0, 22),
						Position = UDim2.new(1, -28, 0, 5),
						BackgroundColor3 = Color3.fromRGB(245, 240, 206),
						BackgroundTransparency = 0.88,
						AutoButtonColor = false,
						ZIndex = 12,
						["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 5) }) }
					}, DialogBackground)

					local DDSearchBox = Creator("TextBox", {
						Text = "",
						PlaceholderText = "Search options...",
						PlaceholderColor3 = Color3.fromRGB(92, 89, 78),
						Size = UDim2.new(1, -16, 0, 26),
						Position = UDim2.new(0, 8, 0, 34),
						TextSize = 12,
						Font = Enum.Font.Gotham,
						TextColor3 = Color3.fromRGB(40, 39, 35),
						TextXAlignment = Enum.TextXAlignment.Left,
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.1,
						ClearTextOnFocus = true,
						ZIndex = 11,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
							Creator("UIStroke",
								{
									Color = Color3.fromRGB(245, 220, 48),
									Transparency = 0.78,
									Thickness = 1,
									ApplyStrokeMode =
										Enum.ApplyStrokeMode.Border
								}),
							Creator("UIPadding", { PaddingLeft = UDim.new(0, 8) }),
						}
					}, DialogBackground)

					local DDScrollFrame = Creator("ScrollingFrame", {
						Size = UDim2.new(1, -8, 1, -70),
						Position = UDim2.new(0, 4, 0, 66),
						CanvasSize = UDim2.new(0, 0, 0, 0),
						ScrollBarThickness = 0,
						ScrollBarImageTransparency = 1,
						AutomaticCanvasSize = Enum.AutomaticSize.Y,
						ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
						BackgroundTransparency = 1,
						Active = true,
						ZIndex = 11,
						["Children"] = {
							Creator("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
							Creator("UIPadding",
								{
									PaddingLeft = UDim.new(0, 2),
									PaddingRight = UDim.new(0, 2),
									PaddingTop = UDim.new(0, 2),
									PaddingBottom =
										UDim.new(0, 4)
								}),
						}
					}, DialogBackground)

					local DialogFinalSize = UDim2.new(0, 250, 0, 230)

					local function GetRelativePosition(instance, relativeTo)
						local absPos = instance.AbsolutePosition
						local relAbsPos = relativeTo.AbsolutePosition
						return UDim2.new(0, absPos.X - relAbsPos.X, 0, absPos.Y - relAbsPos.Y)
					end

					local ddOpen = false
					local function CloseDialog()
						if not ddOpen then return end
						ddOpen = false
						local ddW = math.min(250, math.max(200, Body.Size.X.Offset - 28))
						local ddH = math.min(230, math.max(180, Body.Size.Y.Offset - 28))
						Tw.Play(Blocker, { BackgroundTransparency = 1 }, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
						Tw.Play(DialogBackground,
							{ Size = UDim2.new(0, math.floor(ddW * 0.84), 0, math.floor(ddH * 0.84)), BackgroundTransparency = 0.55 }, 0.18,
							Enum.EasingStyle.Quart, Enum.EasingDirection.In, function()
								if not ddOpen then
									DialogBackground.Visible = false
									Blocker.Visible = false
								end
							end)
						Tw.Play(DropIcon, { Rotation = 0 }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						if GlowStroke then Tw.Play(GlowStroke, { Transparency = 0.15 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
					end

					local function RefreshOptions(SearchText)
						for _, c in ipairs(DDScrollFrame:GetChildren()) do
							if c:IsA("Frame") then c:Destroy() end
						end
						FilteredOptions = {}
						for i, val in ipairs(options) do
							if not SearchText or SearchText == "" or string.find(string.lower(val), string.lower(SearchText), 1, true) then
								table.insert(FilteredOptions, { index = i, value = val })
							end
						end
						for order, data in ipairs(FilteredOptions) do
							local i, val = data.index, data.value
							local isSelected = table.find(SelectedIndices, i) ~= nil
							local Item = Creator("Frame", {
								Name = "Item_" .. i,
								BackgroundColor3 = ThemeColor("Primary"),
								BackgroundTransparency = isSelected and 0.3 or 0.55,
								BorderSizePixel = 0,
								Size = UDim2.new(1, 0, 0, 30),
								LayoutOrder = order,
								ZIndex = 12,
								["Children"] = {
									Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
									Creator("UIStroke",
										{
											Color = Color3.fromRGB(245, 220, 48),
											Transparency = isSelected and 0.55 or
												0.90,
											Thickness = 1,
											ApplyStrokeMode = Enum.ApplyStrokeMode.Border
										}),
								}
							}, DDScrollFrame)

							local SelPip = Creator("Frame", {
								BackgroundColor3 = Color3.fromRGB(245, 240, 206),
								BackgroundTransparency = isSelected and 0 or 1,
								AnchorPoint = Vector2.new(0, 0.5),
								Position = UDim2.new(0, 6, 0.5, 0),
								Size = UDim2.new(0, 3, 0, 14),
								ZIndex = 13,
								["Children"] = {
									Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
									Creator("UIGradient", {
										Color = ColorSequence.new({
											ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 220, 48)),
											ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 220, 48)),
										}),
										Rotation = 90,
									}),
								}
							}, Item)

							local ItemLabel = Creator("TextLabel", {
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 16, 0, 0),
								Size = UDim2.new(1, -24, 1, 0),
								Font = Enum.Font.GothamBold,
								Text = val,
								TextSize = 12,
								TextColor3 = isSelected and Color3.fromRGB(92, 89, 78) or
									Color3.fromRGB(40, 39, 35),
								TextXAlignment = Enum.TextXAlignment.Left,
								ZIndex = 13,
							}, Item)

							local CheckMark
							if multimode then
								CheckMark = Creator("TextLabel", {
									BackgroundTransparency = 1,
									AnchorPoint = Vector2.new(1, 0.5),
									Position = UDim2.new(1, -8, 0.5, 0),
									Size = UDim2.new(0, 14, 0, 14),
									Font = Enum.Font.GothamBold,
									Text = isSelected and "★" or "",
									TextSize = 11,
									TextColor3 = Color3.fromRGB(92, 89, 78),
									ZIndex = 13,
								}, Item)
							end

							local ItemBtn = Creator("TextButton", {
								BackgroundTransparency = 1,
								Size = UDim2.new(1, 0, 1, 0),
								Text = "",
								ZIndex = 14,
							}, Item)

							ItemBtn.MouseEnter:Connect(function()
								UISettings:Tween(Item, { BackgroundTransparency = 0.35 }, 0.15)
								UISettings:Tween(ItemLabel, { TextColor3 = Color3.fromRGB(40, 39, 35) }, 0.15)
							end)
							ItemBtn.MouseLeave:Connect(function()
								local sel = table.find(SelectedIndices, i) ~= nil
								UISettings:Tween(Item, { BackgroundTransparency = sel and 0.3 or 0.55 }, 0.15)
								UISettings:Tween(ItemLabel,
									{ TextColor3 = sel and Color3.fromRGB(92, 89, 78) or Color3.fromRGB(40, 39, 35) },
									0.15)
							end)

							ItemBtn.MouseButton1Click:Connect(function()
								CircleClick(Item, Mouse.X, Mouse.Y)
								if multimode then
									local nowSelected
									if table.find(SelectedIndices, i) then
										RemoveIndex(i); nowSelected = false
									else
										AddIndex(i); nowSelected = true
									end
									UISettings:Tween(SelPip, { BackgroundTransparency = nowSelected and 0 or 1 }, 0.2)
									UISettings:Tween(Item, { BackgroundTransparency = nowSelected and 0.3 or 0.55 }, 0.2)
									UISettings:Tween(ItemLabel,
										{
											TextColor3 = nowSelected and Color3.fromRGB(92, 89, 78) or
												Color3.fromRGB(40, 39, 35)
										}, 0.2)
									if CheckMark then CheckMark.Text = nowSelected and "✓" or "" end
									local selected = SelectedValues()
									SelectedText.Text = FormatSelection(selected, 2)
									if savekey and (not locked or F.HasKeyAccess()) then SaveSystem:ElementSave(savekey, selected) end
									callback(selected)
								else
									table.clear(SelectedIndices)
									table.insert(SelectedIndices, i)
									SelectedText.Text = options[i]
									if savekey and (not locked or F.HasKeyAccess()) then
										SaveSystem:ElementSave(savekey,
											options[i])
									end
									callback(options[i])
									CloseDialog()
								end
							end)
						end
						if multimode then
							SelectedText.Text = FormatSelection(SelectedValues(), 2)
						else
							SelectedText.Text = options[SelectedIndices[1]] or "None"
						end
					end

					local function OpenDialog()
						if ddOpen then return end
						ddOpen = true
						DDSearchBox.Text = ""
						RefreshOptions()
						local ddW = math.min(250, math.max(200, Body.Size.X.Offset - 28))
						local ddH = math.min(230, math.max(180, Body.Size.Y.Offset - 28))
						DialogBackground.Position = UDim2.new(0.5, 0, 0.5, 0)
						DialogBackground.Size = UDim2.new(0, math.floor(ddW * 0.84), 0, math.floor(ddH * 0.84))
						DialogBackground.BackgroundTransparency = 0.45
						DialogBackground.Visible = true
						Blocker.BackgroundTransparency = 1
						Blocker.Visible = true
						Tw.Play(Blocker, { BackgroundTransparency = 0.48 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						Tw.Play(DialogBackground,
							{ Size = UDim2.new(0, ddW, 0, ddH), BackgroundTransparency = 0.04 }, 0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						Tw.Play(DropIcon, { Rotation = 180 }, 0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
						if GlowStroke then Tw.Play(GlowStroke, { Transparency = 0 }, 0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
					end

					DropHitbox.MouseEnter:Connect(function()
						Tw.Play(DropdownFrame, { BackgroundTransparency = 0.22 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						Tw.Play(SelectedBox, { BackgroundTransparency = 0.04 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						if GlowStroke then Tw.Play(GlowStroke, { Transparency = 0.02 }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
					end)
					DropHitbox.MouseLeave:Connect(function()
						Tw.Play(DropdownFrame, { BackgroundTransparency = 0.40 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						Tw.Play(SelectedBox, { BackgroundTransparency = 0.15 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						if GlowStroke and not ddOpen then Tw.Play(GlowStroke, { Transparency = 0.15 }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
					end)

					local lastDdOpen = 0
					local function TriggerOpenDialog()
						local now = os.clock()
						if now - lastDdOpen < 0.18 then return end
						lastDdOpen = now
						CircleClick(DropdownFrame, Mouse.X, Mouse.Y)
						OpenDialog()
					end

					DDSearchBox:GetPropertyChangedSignal("Text"):Connect(function() RefreshOptions(DDSearchBox.Text) end)
					DropIcon.MouseButton1Click:Connect(TriggerOpenDialog)
					DropHitbox.MouseButton1Click:Connect(TriggerOpenDialog)
					DropHitbox.Activated:Connect(TriggerOpenDialog)
					DDCloseButton.MouseButton1Click:Connect(CloseDialog)
					Blocker.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then CloseDialog() end
					end)
					callback(multimode and SelectedValues() or options[SelectedIndices[1]] or "None")
                   if locked and savekey then
                    table.insert(ToggleRegistry, {
                        saveKey = savekey,
                        UpdateFn = function()
                            table.clear(SelectedIndices)
                            local function SetAdd(val)
                                if #options < 1 then return end
                                local idx = type(val) == "number" and math.clamp(val, 1, #options)
                                    or type(val) == "string" and table.find(options, val)
                                if idx then AddIndex(idx) end
                            end
                            if F.HasKeyAccess() then
                                local saved = SaveSystem:Get(savekey, nil)
                                if multimode then
                                    if typeof(saved) == "table" then
                                        for _, v in ipairs(saved) do SetAdd(v) end
                                    end
                                    if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
                                    SelectedText.Text = FormatSelection(SelectedValues(), 2)
                                    callback(SelectedValues())
                                else
                                    local idx = saved and table.find(options, saved)
                                    if idx then AddIndex(idx) else SetAdd(default) end
                                    if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
                                    SelectedText.Text = options[SelectedIndices[1]] or "None"
                                    callback(options[SelectedIndices[1]] or "None")
                                end
                            else
                                if multimode then
                                    if typeof(default) == "table" then
                                        for _, v in ipairs(default) do SetAdd(v) end
                                    else
                                        SetAdd(default)
                                    end
                                    if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
                                    SelectedText.Text = FormatSelection(SelectedValues(), 2)
                                    callback(SelectedValues())
                                else
                                    SetAdd(default)
                                    if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
                                    SelectedText.Text = options[SelectedIndices[1]] or "None"
                                    callback(options[SelectedIndices[1]] or "None")
                                end
                            end
                        end
                    })
                end

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Dropdown",
							Default = default,
							Set = function(val, fireCb)
								if multimode then
									table.clear(SelectedIndices)
									if type(val) == "table" then
										for _, item in ipairs(val) do
											local idx = table.find(options, item)
											if idx then AddIndex(idx) end
										end
									end
									SelectedText.Text = FormatSelection(SelectedValues(), 2)
									if fireCb ~= false then pcall(callback, SelectedValues()) end
								else
									table.clear(SelectedIndices)
									local idx = (type(val) == "string" and table.find(options, val)) or (type(val) == "number" and val)
									if idx and options[idx] then
										table.insert(SelectedIndices, idx)
										SelectedText.Text = options[idx]
										if fireCb ~= false then pcall(callback, options[idx]) end
									end
								end
							end,
							Get = function() return multimode and SelectedValues() or (options[SelectedIndices[1]] or "None") end,
						})
					end

					RegisterKeyLocked(DropdownFrame, locked)
					RegisterTranslatable(DropTitle, title)
					return {
						Clear = function()
							for _, v in ipairs(DDScrollFrame:GetChildren()) do
								if v:IsA("Frame") then v:Destroy() end
							end
							SelectedIndices = {}
							FilteredOptions = {}
							SelectedText.Text = "None"
							callback(multimode and {} or "None")
						end,
						Refresh = function(_, NewOptions)
							NewOptions = NewOptions or {}
							options = NewOptions
							local prev = SelectedValues()
							table.clear(SelectedIndices)
							local function ReAdd(val)
								if val then
									local idx = table.find(options, val)
									if idx then AddIndex(idx) end
								end
							end
							if multimode then
								for _, v in ipairs(prev) do ReAdd(v) end
								if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
							else
								ReAdd(prev[1])
								if #SelectedIndices == 0 and #options > 0 then AddIndex(1) end
							end
							SelectedText.Text = multimode and FormatSelection(SelectedValues(), 2) or
								(options[SelectedIndices[1]] or "None")
							RefreshOptions(DDSearchBox.Text)
						end,
					}
				end
			function Funcs:addTextbox(titleText, callback, adjustableTitle, savekey, condition, liteAllowed)
				if type(titleText) == "table" then
					local cfg = titleText
					titleText = cfg.Name or cfg.Title or cfg.Text or "Textbox"
					callback = cfg.Callback or cfg.Function or callback
					adjustableTitle = cfg.Adjustable or cfg.AdjustableTitle or adjustableTitle
					savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
					condition = cfg.Condition or condition
					liteAllowed = cfg.LiteAllowed or liteAllowed
				end
				if not checkCondition(condition) then return dummyObj end
				callback = callback or function() end
				if savekey then SaveSystem:RegisterKey(savekey) end
				local savedText = savekey and SaveSystem:Get(savekey, "") or ""

				local TextBoxFrame = Creator("Frame", {
					BackgroundColor3 = ThemeColor("Primary"),
					BackgroundTransparency = 0.4,
					BorderSizePixel = 0,
					Size = UDim2.new(1, -16, 0, 96),
					ClipsDescendants = true,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
					}
				}, InnerSection)
				RegisterElement(TextBoxFrame, titleText or "Textbox")

				Creator("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 6),
					Size = UDim2.new(1, -20, 0, 20),
					Font = Enum.Font.GothamBold,
					TextColor3 = Color3.fromRGB(40, 39, 35),
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = titleText or "Textbox",
					TextWrapped = false,
					TextScaled = false,
					TextSize = 12,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 3,
				}, TextBoxFrame)

				Creator("Frame", {
					BackgroundColor3 = Color3.fromRGB(245, 240, 206),
					BackgroundTransparency = 0.82,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 30),
					Size = UDim2.new(1, -20, 0, 1),
					ZIndex = 3,
				}, TextBoxFrame)

				local InputPill = Creator("Frame", {
					BackgroundColor3 = ThemeColor("Primary"),
					BackgroundTransparency = 0.1,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 38),
					Size = UDim2.new(1, -20, 0, 24),
					ClipsDescendants = true,
					ZIndex = 3,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
					}
				}, TextBoxFrame)

				local InputStroke = Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Transparency = 0.78,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}, InputPill)

				local TextBox = Creator("TextBox", {
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 8, 0, 0),
					Size = UDim2.new(1, -16, 1, 0),
					Font = Enum.Font.GothamSemibold,
					TextColor3 = Color3.fromRGB(92, 89, 78),
					PlaceholderColor3 = Color3.fromRGB(92, 89, 78),
					PlaceholderText = titleText or "Enter here...",
					TextSize = 11,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ClipsDescendants = true,
					Text = savedText,
					ClearTextOnFocus = false,
					ZIndex = 4,
				}, InputPill)

				local ButtonHolder = Creator("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 70),
					Size = UDim2.new(1, -20, 0, 20),
					ZIndex = 3,
					["Children"] = {
						Creator("UIListLayout", {
							FillDirection = Enum.FillDirection.Horizontal,
							Padding = UDim.new(0, 6),
							HorizontalAlignment = Enum.HorizontalAlignment.Right,
							VerticalAlignment = Enum.VerticalAlignment.Center,
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),
					}
				}, TextBoxFrame)

				local ClearBtn = Creator("TextButton", {
					BackgroundColor3 = Color3.fromRGB(245, 240, 206),
					BackgroundTransparency = 0.84,
					BorderSizePixel = 0,
					LayoutOrder = 1,
					Size = UDim2.new(0, 52, 0, 20),
					Text = "Clear",
					TextColor3 = Color3.fromRGB(92, 89, 78),
					Font = Enum.Font.GothamBold,
					TextSize = 10,
					TextTruncate = Enum.TextTruncate.AtEnd,
					AutoButtonColor = false,
					ZIndex = 3,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
						Creator("UIStroke", {
							Color = Color3.fromRGB(245, 220, 48),
							Transparency = 0.72,
							Thickness = 1,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border
						}),
					}
				}, ButtonHolder)

				local JoinBtn = Creator("TextButton", {
					BackgroundColor3 = Color3.fromRGB(245, 240, 206),
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					LayoutOrder = 2,
					Size = UDim2.new(0, 58, 0, 20),
					Text = adjustableTitle or "Confirm",
					TextColor3 = Color3.fromRGB(92, 89, 78),
					Font = Enum.Font.GothamBold,
					TextSize = 10,
					TextTruncate = Enum.TextTruncate.AtEnd,
					AutoButtonColor = false,
					ZIndex = 3,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
						Creator("UIStroke", {
							Color = Color3.fromRGB(245, 220, 48),
							Transparency = 0.60,
							Thickness = 1,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border
						}),
					}
				}, ButtonHolder)

				TextBox.Focused:Connect(function()
					UISettings:Tween(InputStroke, { Transparency = 0.42 }, 0.2)
					UISettings:Tween(InputPill, { BackgroundTransparency = 0.0 }, 0.2)
				end)
				TextBox.FocusLost:Connect(function()
					UISettings:Tween(InputStroke, { Transparency = 0.78 }, 0.28)
					UISettings:Tween(InputPill, { BackgroundTransparency = 0.1 }, 0.28)
				end)
				ClearBtn.MouseEnter:Connect(function()
					UISettings:Tween(ClearBtn, { BackgroundTransparency = 0.60 }, 0.15)
				end)
				ClearBtn.MouseLeave:Connect(function()
					UISettings:Tween(ClearBtn, { BackgroundTransparency = 0.84 }, 0.2)
				end)
				JoinBtn.MouseEnter:Connect(function()
					UISettings:Tween(JoinBtn, { BackgroundTransparency = 0.25 }, 0.15)
				end)
				JoinBtn.MouseLeave:Connect(function()
					UISettings:Tween(JoinBtn, { BackgroundTransparency = 0.45 }, 0.2)
				end)
				ClearBtn.MouseButton1Click:Connect(function()
					CircleClick(ClearBtn, Mouse.X, Mouse.Y)
					TextBox.Text = ""
					if savekey then SaveSystem:ElementSave(savekey, "") end
					TextBox:CaptureFocus()
				end)
				JoinBtn.MouseButton1Click:Connect(function()
					CircleClick(JoinBtn, Mouse.X, Mouse.Y)
					if TextBox.Text ~= "" then
						if savekey then SaveSystem:ElementSave(savekey, TextBox.Text) end
						callback(TextBox.Text)
					end
				end)
				TextBox.FocusLost:Connect(function(enterPressed)
					if enterPressed and TextBox.Text ~= "" then
						if savekey then SaveSystem:ElementSave(savekey, TextBox.Text) end
						callback(TextBox.Text)
					end
				end)

				if savedText ~= "" then
					task.defer(function()
						callback(savedText)
					end)
				end

				if savekey then
					SaveSystem:RegisterControl(savekey, {
						Type = "Textbox",
						Default = "",
						Set = function(text, fireCb)
							text = tostring(text or "")
							TextBox.Text = text
							if fireCb ~= false then pcall(callback, text) end
						end,
						Get = function() return TextBox.Text end,
					})
				end

				return {
					TextBox = TextBox,
					Clear = ClearBtn,
					Join = JoinBtn,
					Frame = TextBoxFrame,
					SetText = function(_, text) TextBox.Text = text or "" end,
					GetText = function() return TextBox.Text end,
				}
			end

				function Funcs:addLabel(title_text, description_text, locked)
					if type(title_text) == "table" then
						local cfg = title_text
						title_text = cfg.Name or cfg.Title or cfg.Text or "Label"
						description_text = cfg.Description or cfg.Desc or cfg.Content or description_text
						locked = cfg.Locked or locked
					end
					local LabelFunc = {}
					local FontTitle, FontDesc = Enum.Font.GothamBold, Enum.Font.Gotham
					local FontSizeTitle, FontSizeDesc = 13, 11

					local LabelFrame = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.35,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						ClipsDescendants = false,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
							Creator("UIStroke", {
								Color = Color3.fromRGB(245, 220, 48),
								Transparency = 0.15,
								Thickness = 1,
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							}),
							Creator("UIPadding", {
								PaddingTop = UDim.new(0, 10),
								PaddingBottom = UDim.new(0, 10),
								PaddingLeft = UDim.new(0, 14),
								PaddingRight = UDim.new(0, 14),
							}),
							Creator("UIListLayout", {
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(0, 6),
							}),
						}
					}, InnerSection)

					RegisterKeyLocked(LabelFrame, locked)

					local Title = Creator("TextLabel", {
						Name = "TitleLabel",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 1,
						Font = FontTitle,
						TextColor3 = Color3.fromRGB(40, 39, 35),
						TextSize = FontSizeTitle,
						TextWrapped = true,
						RichText = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						Text = title_text or "Default Title",
						ZIndex = 3,
					}, LabelFrame)

					local hasDesc = description_text and description_text ~= ""

					local Divider = Creator("Frame", {
						Name = "Divider",
						BackgroundColor3 = Color3.fromRGB(245, 240, 206),
						BackgroundTransparency = 0.78,
						BorderSizePixel = 0,
						Size = UDim2.new(1, 0, 0, 1),
						LayoutOrder = 2,
						Visible = hasDesc,
						ZIndex = 3,
						["Children"] = {
							Creator("UIGradient", {
								Transparency = NumberSequence.new({
									NumberSequenceKeypoint.new(0, 0),
									NumberSequenceKeypoint.new(0.7, 0),
									NumberSequenceKeypoint.new(1, 1),
								}),
							}),
						}
					}, LabelFrame)

					local Description = Creator("TextLabel", {
						Name = "DescLabel",
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 3,
						Font = FontDesc,
						TextColor3 = Color3.fromRGB(40, 39, 35),
						TextSize = FontSizeDesc,
						TextWrapped = true,
						RichText = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						Text = description_text or "",
						Visible = hasDesc,
						ZIndex = 3,
					}, LabelFrame)

					RegisterTranslatable(Title, title_text)
					RegisterTranslatable(Description, description_text)

					function LabelFunc:RefreshTitle(NewTitle)
						title_text = NewTitle
						Title.Text = NewTitle or ""
					end

					function LabelFunc:RefreshDesc(NewDesc)
						description_text = NewDesc
						Description.Text = NewDesc or ""
						local descActive = NewDesc and NewDesc ~= ""
						Divider.Visible = descActive
						Description.Visible = descActive
					end

					return LabelFunc
				end

				function Funcs:addButtonGrid(title, buttons)
					buttons = buttons or {}

					local rows = math.ceil(#buttons / 3)
					local totalH = 8 + ((title and title ~= "") and 26 or 0) + (rows * 26 + math.max(rows - 1, 0) * 4) +
						8

					local GridFrame = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.4,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, totalH),
						ClipsDescendants = true,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
						}
					}, InnerSection)

					RegisterElement(GridFrame, title or "ButtonGrid")

					if title and title ~= "" then
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 12, 0, 8),
							Size = UDim2.new(1, -20, 0, 20),
							Font = Enum.Font.GothamBold,
							Text = title,
							TextColor3 = Color3.fromRGB(40, 39, 35),
							TextSize = 12,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 3,
						}, GridFrame)
					end

					for idx, btnData in ipairs(buttons) do
						local col = (idx - 1) % 3
						local row = math.floor((idx - 1) / 3)
						local isLocked = btnData.Locked == true

						local Btn = Creator("TextButton", {
							BackgroundColor3 = isLocked and Color3.fromRGB(237, 236, 231) or Color3.fromRGB(237, 236, 231),
							BackgroundTransparency = isLocked and 0.55 or 0.30,
							BorderSizePixel = 0,
							Position = UDim2.new(col / 3, col == 0 and 8 or (col == 1 and 4 or 0), 0,
								8 + ((title and title ~= "") and 26 or 0) + row * 30),
							Size = UDim2.new(1 / 3, -8, 0, 26),
							AutoButtonColor = false,
							ClipsDescendants = true,
							Text = "",
							ZIndex = 3,
							["Children"] = {
								Creator("UICorner", { CornerRadius = UDim.new(0, 3) }),
								Creator("TextLabel", {
									Name = "BtnLabel",
									BackgroundTransparency = 1,
									Size = UDim2.new(1, isLocked and -18 or -4, 1, 0),
									Position = UDim2.new(0, 2, 0, 0),
									Font = Enum.Font.GothamBold,
									Text = btnData.Label or ("Button " .. idx),
									TextColor3 = isLocked and Color3.fromRGB(92, 89, 78) or
										Color3.fromRGB(92, 89, 78),
									TextScaled = true,
									TextTruncate = Enum.TextTruncate.AtEnd,
									ZIndex = 4,
									["Children"] = {
										MakeTextConstraint(12, 8)
									}
								}),
							}
						}, GridFrame)

						if isLocked then
							Creator("ImageLabel", {
								BackgroundTransparency = 1,
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -4, 0.5, 0),
								Size = UDim2.new(0, 10, 0, 10),
								Image = "rbxassetid://7733992528",
								ImageColor3 = Color3.fromRGB(245, 220, 48),
								ImageTransparency = 0.3,
								ZIndex = 5,
							}, Btn)
						end
						local label = Btn:FindFirstChild("BtnLabel")
						if isLocked then
							Btn.MouseButton1Click:Connect(function()
								CircleClick(Btn, Mouse.X, Mouse.Y)
								if typeof(btnData.LockedCallback) == "function" then
									btnData.LockedCallback()
								else
									Library.Notification:Notify({
										Title = "Locked",
										Description = (btnData.Label or "This button") .. " is currently locked.",
									}, { Time = 2 })
								end
							end)
						else
							Btn.MouseEnter:Connect(function()
								UISettings:Tween(Btn, { BackgroundTransparency = 0.10 }, 0.15, Enum.EasingStyle.Quint)
								if label then
									UISettings:Tween(label, { TextColor3 = Color3.fromRGB(92, 89, 78) }, 0.15)
								end
							end)
							Btn.MouseLeave:Connect(function()
								UISettings:Tween(Btn, { BackgroundTransparency = 0.30 }, 0.20, Enum.EasingStyle.Quint)
								if label then
									UISettings:Tween(label, { TextColor3 = Color3.fromRGB(92, 89, 78) }, 0.20)
								end
							end)
							Btn.MouseButton1Click:Connect(function()
								CircleClick(Btn, Mouse.X, Mouse.Y)
								if typeof(btnData.Callback) == "function" then
									btnData.Callback()
								end
							end)
						end
					end
					return GridFrame
				end

				function Funcs:addMultiDropdown(title, default, options, callback, locked, savekey, condition, liteAllowed)
					if type(title) == "table" then
						title.Multi = true
						title.Multimode = true
						title.multimode = true
						return Funcs:addDropdown(title)
					end
					return Funcs:addDropdown(title, default, options, callback, locked, true, savekey, condition, liteAllowed)
				end

				function Funcs:addKeybind(title, default, callback, savekey, condition, liteAllowed)
					if type(title) == "table" then
						local cfg = title
						title = cfg.Name or cfg.Title or cfg.Text or "Keybind"
						default = cfg.Default or cfg.Key or Enum.KeyCode.RightControl
						callback = cfg.Callback or cfg.Function or function() end
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey
						condition = cfg.Condition
						liteAllowed = cfg.LiteAllowed
					end

					if not checkCondition(condition) then return dummyObj end
					callback = callback or function() end
					default = default or Enum.KeyCode.RightControl
					if typeof(default) == "string" then
						default = Enum.KeyCode[default] or Enum.KeyCode.RightControl
					end

					local CurrentKey = default

					if savekey then
						SaveSystem:RegisterKey(savekey)
						local saved = SaveSystem:Get(savekey, nil)
						if saved then
							if typeof(saved) == "string" and Enum.KeyCode[saved] then
								CurrentKey = Enum.KeyCode[saved]
							elseif typeof(saved) == "EnumItem" then
								CurrentKey = saved
							end
						end
					end

					local listening = false

					local KeybindFrame = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.4,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, 32),
						ClipsDescendants = true,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
							Creator("TextLabel", {
								Name = "KeybindTitle",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 10, 0, 0),
								Size = UDim2.new(1, -93, 1, 0),
								Font = Enum.Font.GothamBold,
								Text = title,
								TextColor3 = Color3.fromRGB(40, 39, 35),
								TextXAlignment = Enum.TextXAlignment.Left,
								TextScaled = false,
								TextSize = 12,
								TextTruncate = Enum.TextTruncate.AtEnd,
								ZIndex = 3,
							})
						}
					}, InnerSection)

					RegisterTranslatable(KeybindFrame:FindFirstChild("KeybindTitle"), title)
					RegisterElement(KeybindFrame, title)

					local KeybindButton = Creator("TextButton", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.2,
						BorderSizePixel = 0,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -8, 0.5, 0),
						Size = UDim2.new(0, 75, 0, 22),
						Font = Enum.Font.GothamBold,
						Text = CurrentKey.Name,
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextSize = 11,
						TextTruncate = Enum.TextTruncate.AtEnd,
						AutoButtonColor = false,
						ZIndex = 4,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 5) }),
							Creator("UIStroke", {
								Color = Color3.fromRGB(245, 220, 48),
								Transparency = 0.75,
								Thickness = 1,
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border
							})
						}
					}, KeybindFrame)
					Util.BindHover(
						KeybindButton,
						{ BackgroundTransparency = 0.04 },
						{ BackgroundTransparency = 0.20 },
						{ Transparency = 0.15 },
						{ Transparency = 0.75 },
						KeybindButton:FindFirstChildOfClass("UIStroke")
					)

					local function FormatKey(key)
						if typeof(key) == "EnumItem" then
							return key.Name
						end
						return tostring(key or "None")
					end

					local function UpdateKey(newKey)
						CurrentKey = newKey
						KeybindButton.Text = FormatKey(newKey)
						KeybindButton.TextColor3 = Color3.fromRGB(92, 89, 78)
						if savekey then
							SaveSystem:ElementSave(savekey, newKey.Name)
						end
						pcall(callback, newKey)
					end

					KeybindButton.MouseButton1Click:Connect(function()
						if listening then return end
						listening = true
						KeybindButton.Text = "..."
						KeybindButton.TextColor3 = Color3.fromRGB(40, 39, 35)

						local conn
						conn = UIS.InputBegan:Connect(function(input)
							if input.UserInputType == Enum.UserInputType.Keyboard then
								if input.KeyCode ~= Enum.KeyCode.Unknown then
									if conn then conn:Disconnect() conn = nil end
									listening = false
									UpdateKey(input.KeyCode)
								end
							elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
								if conn then conn:Disconnect() conn = nil end
								listening = false
								UpdateKey(input.UserInputType)
							end
						end)

						task.delay(6, function()
							if listening then
								if conn then conn:Disconnect() conn = nil end
								listening = false
								KeybindButton.Text = FormatKey(CurrentKey)
								KeybindButton.TextColor3 = Color3.fromRGB(92, 89, 78)
							end
						end)
					end)

					local KeybindObj = {
						Set = function(_, key)
							if typeof(key) == "string" and Enum.KeyCode[key] then
								UpdateKey(Enum.KeyCode[key])
							elseif typeof(key) == "EnumItem" then
								UpdateKey(key)
							end
						end,
						Get = function(_) return CurrentKey end,
						Instance = KeybindFrame,
					}

					if savekey then
						SaveSystem:RegisterControl(savekey, {
							Type = "Keybind",
							Default = default and default.Name or "RightControl",
							Set = function(val, fireCb)
								local k = typeof(val) == "string" and Enum.KeyCode[val] or (typeof(val) == "EnumItem" and val)
								if k then
									CurrentKey = k
									KeybindButton.Text = FormatKey(k)
									if fireCb ~= false then pcall(callback, k) end
								end
							end,
							Get = function() return CurrentKey and CurrentKey.Name or "None" end,
						})
					end

					return KeybindObj
				end

				function Funcs:addLine()
					local LineFrame = Creator("Frame", {
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, 8),
						["Children"] = {
							Creator("Frame", {
								BackgroundColor3 = ThemeColor("Primary"),
								BackgroundTransparency = 0.55,
								BorderSizePixel = 0,
								AnchorPoint = Vector2.new(0.5, 0.5),
								Position = UDim2.new(0.5, 0, 0.5, 0),
								Size = UDim2.new(1, 0, 0, 1),
								["Children"] = {
									Creator("UIGradient", {
										Transparency = NumberSequence.new({
											NumberSequenceKeypoint.new(0, 1),
											NumberSequenceKeypoint.new(0.2, 0),
											NumberSequenceKeypoint.new(0.8, 0),
											NumberSequenceKeypoint.new(1, 1),
										}),
									})
								}
							})
						}
					}, InnerSection)
					return LineFrame
				end

				function Funcs:addParagraph(title, content)
					if type(title) == "table" then
						local cfg = title
						title = cfg.Title or cfg.Name or "Paragraph"
						content = cfg.Content or cfg.Text or cfg.Description or ""
					end
					title = title or "Paragraph"
					content = content or ""

					local _, textH = Util.DescMetrics(content, Enum.Font.Gotham, 11, 180)
					local frameH = math.max(34 + textH, 42)

					local ParaFrame = Creator("Frame", {
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.45,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, frameH),
						ClipsDescendants = true,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
							Creator("TextLabel", {
								Name = "ParaTitle",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 10, 0, 6),
								Size = UDim2.new(1, -20, 0, 16),
								Font = Enum.Font.GothamBold,
								Text = title,
								TextColor3 = Color3.fromRGB(40, 39, 35),
								TextSize = 12,
								TextTruncate = Enum.TextTruncate.AtEnd,
								TextXAlignment = Enum.TextXAlignment.Left,
								ZIndex = 3,
							}),
							Creator("TextLabel", {
								Name = "ParaContent",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 10, 0, 24),
								Size = UDim2.new(1, -20, 0, math.max(textH, 14)),
								Font = Enum.Font.Gotham,
								Text = content,
								TextColor3 = Color3.fromRGB(40, 39, 35),
								TextSize = 11,
								TextWrapped = true,
								TextXAlignment = Enum.TextXAlignment.Left,
								TextYAlignment = Enum.TextYAlignment.Top,
								ZIndex = 3,
							})
						}
					}, InnerSection)

					local paraContentLbl = ParaFrame:FindFirstChild("ParaContent")
					local function ReflowParagraph()
						if not paraContentLbl then return end
						local innerW = UnscaledLayout(InnerSection.AbsoluteSize.X)
						if innerW < 40 then
							innerW = math.floor((F.WindowSize.X - 30) / 2) - 11
						end
						local width = math.max(80, innerW - 36)
						local _, h = Util.DescMetrics(paraContentLbl.Text, Enum.Font.Gotham, 11, width)
						paraContentLbl.Size = UDim2.new(1, -20, 0, math.max(h, 14))
						ParaFrame.Size = UDim2.new(1, -16, 0, math.max(32 + h, 42))
					end
					InnerSection:GetPropertyChangedSignal("AbsoluteSize"):Connect(ReflowParagraph)
					F.RegisterTabLayout(ScrollFrame, ReflowParagraph)
					RegisterLayoutRefresh(ReflowParagraph)
					ReflowParagraph()

					RegisterTranslatable(ParaFrame:FindFirstChild("ParaTitle"), title)
					RegisterTranslatable(paraContentLbl, content)

					return {
						SetTitle = function(_, t)
							local lbl = ParaFrame:FindFirstChild("ParaTitle")
							if lbl then lbl.Text = t end
						end,
						SetContent = function(_, c)
							if paraContentLbl then
								paraContentLbl.Text = c
								ReflowParagraph()
							end
						end,
						Instance = ParaFrame,
					}
				end
				function Funcs:addColorPicker(title, default, callback, savekey, condition, liteAllowed)
					if type(title) == "table" then
						local cfg = title
						title = cfg.Name or cfg.Title or cfg.Text or "Color Picker"
						default = cfg.Default or cfg.Color or cfg.Value or Color3.fromRGB(245, 220, 48)
						callback = cfg.Callback or cfg.Function or callback
						savekey = cfg.Flag or cfg.SaveKey or cfg.savekey or savekey
						condition = cfg.Condition or condition
						liteAllowed = cfg.LiteAllowed or liteAllowed
					end
					if not checkCondition(condition) then return dummyObj end

					callback = callback or function() end
					default = F.HexToColor(default, Color3.fromRGB(245, 220, 48))

					local CurrentColor = default
					local CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
					local UpdateUI

					if savekey then
						SaveSystem:RegisterKey(savekey)
						SaveSystem:RegisterControl(savekey, {
							Save = function() return F.ColorToHex(CurrentColor) end,
							Load = function(val)
								CurrentColor = F.HexToColor(val, CurrentColor)
								CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
								UpdateUI(true)
							end,
							Reset = function()
								CurrentColor = default
								CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
								UpdateUI(true)
							end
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

					local CPFrame = Creator("Frame", {
						Name = "ColorPickerFrame",
						BackgroundColor3 = ThemeColor("Primary"),
						BackgroundTransparency = 0.40,
						BorderSizePixel = 0,
						Size = UDim2.new(1, -16, 0, 32),
						ClipsDescendants = true,
						["Children"] = {
							Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
							Creator("TextLabel", {
								Name = "CPTitle",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 12, 0, 0),
								Size = UDim2.new(1, -95, 0, 32),
								Font = Enum.Font.GothamBold,
								Text = title or "Color Picker",
								TextColor3 = Color3.fromRGB(40, 39, 35),
								TextSize = 12,
								TextXAlignment = Enum.TextXAlignment.Left,
								TextTruncate = Enum.TextTruncate.AtEnd,
								ZIndex = 3,
							}),
							Creator("TextButton", {
								Name = "ColorPreviewChip",
								BackgroundColor3 = CurrentColor,
								BorderSizePixel = 0,
								AnchorPoint = Vector2.new(1, 0.5),
								Position = UDim2.new(1, -8, 0, 16),
								Size = UDim2.new(0, 72, 0, 20),
								AutoButtonColor = false,
								Text = "",
								ZIndex = 4,
								["Children"] = {
									Creator("UICorner", { CornerRadius = UDim.new(0, 4) }),
									Creator("TextLabel", {
										Name = "HexBadge",
										BackgroundTransparency = 0.35,
										BackgroundColor3 = ThemeColor("Primary"),
										Size = UDim2.new(1, 0, 1, 0),
										Font = Enum.Font.Code,
										Text = F.ColorToHex(CurrentColor),
										TextColor3 = Color3.fromRGB(40, 39, 35),
										TextSize = 9,
										TextXAlignment = Enum.TextXAlignment.Center,
										ZIndex = 5,
										["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 4) }) }
									})
								}
							}),
						}
					}, InnerSection)

					RegisterTranslatable(CPFrame:FindFirstChild("CPTitle"), title)
					RegisterElement(CPFrame, title)

					local Chip = CPFrame:FindFirstChild("ColorPreviewChip")
					local HexBadge = Chip and Chip:FindFirstChild("HexBadge")

					local EditorContainer = Creator("Frame", {
						Name = "EditorContainer",
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 10, 0, 34),
						Size = UDim2.new(1, -20, 0, 140),
						ZIndex = 3,
						["Children"] = {
							Creator("Frame", {
								Name = "SVBox",
								BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1),
								BorderSizePixel = 0,
								Position = UDim2.new(0, 0, 0, 0),
								Size = UDim2.new(1, -32, 0, 82),
								ClipsDescendants = true,
								ZIndex = 4,
								["Children"] = {
									Creator("UICorner", { CornerRadius = UDim.new(0, 4) }),
									Creator("Frame", {
										Name = "SatLayer",
										BackgroundColor3 = Color3.fromRGB(255, 255, 255),
										BorderSizePixel = 0,
										Size = UDim2.new(1, 0, 1, 0),
										ZIndex = 5,
										["Children"] = {
											Creator("UICorner", { CornerRadius = UDim.new(0, 4) }),
											Creator("UIGradient", {
												Transparency = NumberSequence.new({
													NumberSequenceKeypoint.new(0, 0),
													NumberSequenceKeypoint.new(1, 1)
												})
											})
										}
									}),
									Creator("Frame", {
										Name = "ValLayer",
										BackgroundColor3 = Color3.fromRGB(0, 0, 0),
										BorderSizePixel = 0,
										Size = UDim2.new(1, 0, 1, 0),
										ZIndex = 6,
										["Children"] = {
											Creator("UICorner", { CornerRadius = UDim.new(0, 4) }),
											Creator("UIGradient", {
												Rotation = 90,
												Transparency = NumberSequence.new({
													NumberSequenceKeypoint.new(0, 1),
													NumberSequenceKeypoint.new(1, 0)
												})
											})
										}
									}),
									Creator("Frame", {
										Name = "PickerDot",
										AnchorPoint = Vector2.new(0.5, 0.5),
										BackgroundColor3 = ThemeColor("Primary"),
										BorderSizePixel = 0,
										Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0),
										Size = UDim2.new(0, 10, 0, 10),
										ZIndex = 8,
										["Children"] = {
											Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
											Creator("Frame", {
												AnchorPoint = Vector2.new(0.5, 0.5),
												BackgroundColor3 = Color3.fromRGB(20, 16, 28),
												BorderSizePixel = 0,
												Position = UDim2.new(0.5, 0, 0.5, 0),
												Size = UDim2.new(0, 6, 0, 6),
												ZIndex = 9,
												["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
											})
										}
									})
								}
							}),
							Creator("Frame", {
								Name = "HueBar",
								BackgroundColor3 = Color3.fromRGB(255, 255, 255),
								BorderSizePixel = 0,
								AnchorPoint = Vector2.new(1, 0),
								Position = UDim2.new(1, 0, 0, 0),
								Size = UDim2.new(0, 22, 0, 82),
								ClipsDescendants = true,
								ZIndex = 4,
								["Children"] = {
									Creator("UICorner", { CornerRadius = UDim.new(0, 4) }),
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
										})
									}),
									Creator("Frame", {
										Name = "HueCursor",
										AnchorPoint = Vector2.new(0.5, 0.5),
										BackgroundColor3 = ThemeColor("Primary"),
										BorderSizePixel = 0,
										Position = UDim2.new(0.5, 0, CurrentHue, 0),
										Size = UDim2.new(1, 0, 0, 3),
										ZIndex = 7,
										["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
									})
								}
							}),
							Creator("Frame", {
								Name = "SwatchesRow",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 0, 0, 88),
								Size = UDim2.new(1, 0, 0, 20),
								ZIndex = 4,
								["Children"] = {
									Creator("UIListLayout", {
										FillDirection = Enum.FillDirection.Horizontal,
										SortOrder = Enum.SortOrder.LayoutOrder,
										Padding = UDim.new(0, 4),
									})
								}
							}),
							Creator("Frame", {
								Name = "InfoRow",
								BackgroundTransparency = 1,
								Position = UDim2.new(0, 0, 0, 114),
								Size = UDim2.new(1, 0, 0, 22),
								ZIndex = 4,
								["Children"] = {
									Creator("TextLabel", {
										Name = "RgbDisplay",
										BackgroundTransparency = 1,
										Position = UDim2.new(0, 2, 0, 0),
										Size = UDim2.new(1, -65, 1, 0),
										Font = Enum.Font.Code,
										Text = string.format("RGB: %d, %d, %d", math.floor(CurrentColor.R * 255), math.floor(CurrentColor.G * 255), math.floor(CurrentColor.B * 255)),
										TextColor3 = Color3.fromRGB(92, 89, 78),
										TextSize = 10,
										TextXAlignment = Enum.TextXAlignment.Left,
										ZIndex = 5,
									}),
									Creator("TextButton", {
										Name = "CopyHexBtn",
										BackgroundColor3 = ThemeColor("Primary"),
										BorderSizePixel = 0,
										AnchorPoint = Vector2.new(1, 0.5),
										Position = UDim2.new(1, 0, 0.5, 0),
										Size = UDim2.new(0, 58, 0, 20),
										Font = Enum.Font.GothamBold,
										Text = "COPY HEX",
										TextColor3 = Color3.fromRGB(92, 89, 78),
										TextSize = 8,
										AutoButtonColor = false,
										ZIndex = 5,
										["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 4) }) }
									})
								}
							})
						}
					}, CPFrame)

					local SVBox = EditorContainer:FindFirstChild("SVBox")
					local PickerDot = SVBox and SVBox:FindFirstChild("PickerDot")
					local HueBar = EditorContainer:FindFirstChild("HueBar")
					local HueCursor = HueBar and HueBar:FindFirstChild("HueCursor")
					local SwatchesRow = EditorContainer:FindFirstChild("SwatchesRow")
					local InfoRow = EditorContainer:FindFirstChild("InfoRow")
					local RgbDisplay = InfoRow and InfoRow:FindFirstChild("RgbDisplay")
					local CopyHexBtn = InfoRow and InfoRow:FindFirstChild("CopyHexBtn")

					local presetColors = {
						Color3.fromRGB(239, 68, 68),
						Color3.fromRGB(249, 115, 22),
						Color3.fromRGB(234, 179, 8),
						Color3.fromRGB(34, 197, 94),
						Color3.fromRGB(6, 182, 212),
						Color3.fromRGB(59, 130, 246),
						Color3.fromRGB(168, 85, 247),
						Color3.fromRGB(255, 255, 255),
					}

					UpdateUI = function(doCallback, skipSave)
						CurrentColor = Color3.fromHSV(CurrentHue, CurrentSat, CurrentVal)
						local hex = F.ColorToHex(CurrentColor)

						if Chip then Chip.BackgroundColor3 = CurrentColor end
						if HexBadge then HexBadge.Text = hex end
						if SVBox then SVBox.BackgroundColor3 = Color3.fromHSV(CurrentHue, 1, 1) end
						if PickerDot then
							PickerDot.Position = UDim2.new(CurrentSat, 0, 1 - CurrentVal, 0)
						end
						if HueCursor then
							HueCursor.Position = UDim2.new(0.5, 0, CurrentHue, 0)
						end
						if RgbDisplay then
							RgbDisplay.Text = string.format("RGB: %d, %d, %d", math.floor(CurrentColor.R * 255), math.floor(CurrentColor.G * 255), math.floor(CurrentColor.B * 255))
						end

						if not skipSave and savekey then SaveSystem:ElementSave(savekey, hex) end
						if doCallback ~= false then
							pcall(callback, CurrentColor, hex, {
								R = math.floor(CurrentColor.R * 255),
								G = math.floor(CurrentColor.G * 255),
								B = math.floor(CurrentColor.B * 255)
							})
						end
					end

					for i, col in ipairs(presetColors) do
						local pBtn = Creator("TextButton", {
							Name = "Preset_" .. i,
							BackgroundColor3 = col,
							BorderSizePixel = 0,
							Size = UDim2.new(1 / 8, -4, 0, 18),
							Text = "",
							AutoButtonColor = false,
							LayoutOrder = i,
							ZIndex = 5,
							["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(0, 3) }) }
						}, SwatchesRow)
						pBtn.MouseButton1Click:Connect(function()
							CurrentColor = col
							CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
							UpdateUI(true)
						end)
					end

					Chip.MouseButton1Click:Connect(function()
						isOpen = not isOpen
						Tw.Play(CPFrame, { Size = UDim2.new(1, -16, 0, isOpen and 184 or 32) }, 0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
					end)

					if CopyHexBtn then
						CopyHexBtn.MouseButton1Click:Connect(function()
							local hex = F.ColorToHex(CurrentColor)
							pcall(function()
								if setclipboard then
									setclipboard(hex)
									Library.Notification:Notify({ Title = "Color Copied", Description = hex .. " copied to clipboard!" })
								end
							end)
						end)
					end

					local function UpdateSVFromInput(input)
						if not SVBox then return end
						local absPos = SVBox.AbsolutePosition
						local absSize = SVBox.AbsoluteSize
						local sat = math.clamp((input.Position.X - absPos.X) / absSize.X, 0, 1)
						local val = 1 - math.clamp((input.Position.Y - absPos.Y) / absSize.Y, 0, 1)
						CurrentSat = sat
						CurrentVal = val
						UpdateUI(true, true)
					end

					SVBox.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							draggingSV = true
							SectionScroll.ScrollingEnabled = false
							UpdateSVFromInput(input)
						end
					end)

					local function UpdateHueFromInput(input)
						if not HueBar then return end
						local absPos = HueBar.AbsolutePosition
						local absSize = HueBar.AbsoluteSize
						local hue = math.clamp((input.Position.Y - absPos.Y) / absSize.Y, 0, 1)
						CurrentHue = hue
						UpdateUI(true, true)
					end

					HueBar.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							draggingHue = true
							SectionScroll.ScrollingEnabled = false
							UpdateHueFromInput(input)
						end
					end)

					UIS.InputChanged:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
							if draggingSV then
								UpdateSVFromInput(input)
							elseif draggingHue then
								UpdateHueFromInput(input)
							end
						end
					end)

					UIS.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							if draggingSV or draggingHue then
								draggingSV = false
								draggingHue = false
								SectionScroll.ScrollingEnabled = true
								if savekey then SaveSystem:ElementSave(savekey, F.ColorToHex(CurrentColor)) end
							end
						end
					end)

					UpdateUI(false, true)

					local CPObj = {
						Set = function(_, col)
							CurrentColor = F.HexToColor(col, Color3.fromRGB(245, 220, 48))
							CurrentHue, CurrentSat, CurrentVal = CurrentColor:ToHSV()
							UpdateUI(true)
						end,
						Get = function(_) return CurrentColor end,
						GetValue = function(_) return CurrentColor end,
						GetHex = function(_) return F.ColorToHex(CurrentColor) end,
						Instance = CPFrame,
					}
					return CPObj
				end
				Funcs.AddColorPicker = Funcs.addColorPicker
				Funcs.addColorPicker = Funcs.addColorPicker
				Funcs.AddButton = Funcs.addButton
				Funcs.AddToggle = Funcs.addToggle
				Funcs.AddSlider = Funcs.addSlider
				Funcs.AddDropdown = Funcs.addDropdown
				Funcs.AddMultiDropdown = Funcs.addMultiDropdown
				Funcs.addMultiDropdown = Funcs.addMultiDropdown
				Funcs.AddTextBox = Funcs.addTextbox
				Funcs.AddTextbox = Funcs.addTextbox
				Funcs.AddInput = Funcs.addTextbox
				Funcs.addInput = Funcs.addTextbox
				Funcs.AddLabel = Funcs.addLabel
				Funcs.AddKeybind = Funcs.addKeybind
				Funcs.addKeybind = Funcs.addKeybind
				Funcs.AddLine = Funcs.addLine
				Funcs.addLine = Funcs.addLine
				Funcs.AddDivider = Funcs.addLine
				Funcs.addDivider = Funcs.addLine
				Funcs.AddParagraph = Funcs.addParagraph
				Funcs.addParagraph = Funcs.addParagraph
				Funcs.AddButtonGrid = Funcs.addButtonGrid
				Funcs.InnerSection = InnerSection
				Funcs.Section = Section

				return Funcs
			end
			Menus.AddMenu = Menus.addMenu
			Menus.Scroll = SectionScroll
			Menus.Layout = SectionLayout

			return Menus
		end
		Section.AddSection = Section.addSection
		function Section:addSubTab(name, condition)
			if type(name) == "table" then
				name = name.Name or name.Title or "SubTab"
			end
			local sec = self:addSection(condition)
			return sec:addMenu(name or "Main", condition)
		end
		Section.AddSubTab = Section.addSubTab

		local defaultMenu = nil
		local function GetDefaultMenu()
			if not defaultMenu then
				defaultMenu = Section:addSection():addMenu("General")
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
		function Section:addKeybind(...) return GetDefaultMenu():addKeybind(...) end
		function Section:addLine(...) return GetDefaultMenu():addLine(...) end
		function Section:addDivider(...) return GetDefaultMenu():addLine(...) end
		function Section:addParagraph(...) return GetDefaultMenu():addParagraph(...) end
		function Section:addButtonGrid(...) return GetDefaultMenu():addButtonGrid(...) end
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
		Section.AddKeybind = Section.addKeybind
		Section.AddLine = Section.addLine
		Section.AddDivider = Section.addLine
		Section.AddParagraph = Section.addParagraph
		Section.AddButtonGrid = Section.addButtonGrid
		Section.AddColorPicker = Section.addColorPicker
		Section.addColorPicker = Section.addColorPicker

		return Section
	end
	Tabs.addTab = Tabs.AddTab
	-- Build the home tab in its own function to keep CreateWindow below
	-- the client register limit even when source optimization is disabled.
	function F.BuildHomeTab()
		local H = {}
		H.TierColor = Color3.fromRGB(245, 220, 48)
		H.TierTag = "COMMUNITY PASS"
		if F.IsDeveloperBuild() then
			H.TierColor = Color3.fromRGB(114, 134, 255)
			H.TierTag = "DEV CLIENT"
		elseif F.HasKeyAccess() then
			H.TierColor = Color3.fromRGB(255, 215, 0)
			H.TierTag = ""
		elseif KeyConfig then
			H.TierColor = Color3.fromRGB(52, 211, 153)
			H.TierTag = "FREEMIUM"
		end

		H.Main = Tabs:AddTab("Main", "info-quantum")
		H.LeftCol = H.Main:addSection()
		H.RightCol = H.Main:addSection()

		local LeftScroll = H.LeftCol.Scroll
		local RightScroll = H.RightCol.Scroll

		local function MaskPattern(str)
			if not str or str == "" then return "User***" end
			local len = #str
			if len <= 2 then
				return string.sub(str, 1, 1) .. "*"
			elseif len <= 4 then
				return string.sub(str, 1, 1) .. string.rep("*", len - 2) .. string.sub(str, -1)
			elseif len == 5 then
				return string.sub(str, 1, 2) .. "*" .. string.sub(str, 4)
			else
				local parts = {}
				for i = 1, len do
					if i == 3 or (i >= 6 and i < len) then
						table.insert(parts, "*")
					else
						table.insert(parts, string.sub(str, i, i))
					end
				end
				return table.concat(parts)
			end
		end

		local rawDisplayName = (LocalPlayer and LocalPlayer.DisplayName) or "Operator"
		local rawUserName = (LocalPlayer and LocalPlayer.Name) or "unknown"
		local maskedDisplayName = MaskPattern(rawDisplayName)
		local maskedUserName = MaskPattern(rawUserName)

		local rawUid = tostring((LocalPlayer and LocalPlayer.UserId) or "0")
		local maskedUid = MaskPattern(rawUid)

		H.ProfileCard = Creator("Frame", {
			Name = "UserInfoCard",
			BackgroundColor3 = Color3.fromRGB(232, 231, 226),
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			Size = UDim2.new(1, -4, 0, 114),
			ClipsDescendants = true,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Thickness = 1.2,
					Transparency = 0.12,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("Frame", {
					Name = "HeaderRow",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 8),
					Size = UDim2.new(1, -20, 0, 18),
					ZIndex = 2,
					["Children"] = {
						Creator("TextLabel", {
							Name = "CardTitle",
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 0, 0, 0),
							Size = UDim2.new(1, 0, 1, 0),
							Font = Enum.Font.GothamBold,
							Text = "USER INFO",
							TextColor3 = Color3.fromRGB(92, 89, 78),
							TextSize = 9,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 3,
						}),
					}
				}),
				Creator("Frame", {
					BackgroundColor3 = Color3.fromRGB(245, 220, 48),
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 27),
					Size = UDim2.new(1, -20, 0, 1),
					ZIndex = 2,
				}),
				Creator("Frame", {
					Name = "AvatarFrame",
					BackgroundColor3 = Color3.fromRGB(237, 236, 231),
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 34),
					Size = UDim2.new(0, 40, 0, 40),
					ZIndex = 2,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(1, 0) }),
						Creator("UIStroke", {
							Color = Color3.fromRGB(245, 220, 48),
							Thickness = 1.2,
							Transparency = 0.15,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						}),
						Creator("ImageLabel", {
							Name = "AvatarImg",
							BackgroundTransparency = 1,
							Size = UDim2.new(1, 0, 1, 0),
							Image = "rbxasset://textures/ui/GuiImagePlaceholder.png",
							ScaleType = Enum.ScaleType.Fit,
							ZIndex = 3,
							["Children"] = { Creator("UICorner", { CornerRadius = UDim.new(1, 0) }) }
						}),
					}
				}),
				Creator("TextLabel", {
					Name = "DisplayNameLabel",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 58, 0, 34),
					Size = UDim2.new(1, -68, 0, 15),
					Font = Enum.Font.GothamBold,
					Text = maskedDisplayName,
					TextColor3 = Color3.fromRGB(40, 39, 35),
					TextSize = 13,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
				}),
				Creator("TextLabel", {
					Name = "UsernameLabel",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 58, 0, 49),
					Size = UDim2.new(1, -68, 0, 13),
					Font = Enum.Font.Gotham,
					Text = "@" .. maskedUserName,
					TextColor3 = Color3.fromRGB(92, 89, 78),
					TextSize = 10,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
				}),
				Creator("TextLabel", {
					Name = "UidLabel",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 58, 0, 62),
					Size = UDim2.new(1, -68, 0, 12),
					Font = Enum.Font.Gotham,
					Text = "UID: " .. maskedUid,
					TextColor3 = Color3.fromRGB(92, 89, 78),
					TextSize = 8,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
				}),
				Creator("Frame", {
					BackgroundColor3 = Color3.fromRGB(245, 220, 48),
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 80),
					Size = UDim2.new(1, -20, 0, 1),
					ZIndex = 2,
				}),
				Creator("TextLabel", {
					Name = "DevLabel",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 84),
					Size = UDim2.new(1, -20, 0, 13),
					Font = Enum.Font.GothamBold,
					Text = "Yellow Hub",
					TextColor3 = Color3.fromRGB(40, 39, 35),
					TextSize = 10,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
				}),
				Creator("TextLabel", {
					Name = "LibLabel",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 97),
					Size = UDim2.new(1, -20, 0, 12),
					Font = Enum.Font.Gotham,
					Text = "Library < Flazhy",
					TextColor3 = Color3.fromRGB(92, 89, 78),
					TextSize = 9,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 2,
				}),
			}
		}, LeftScroll)

		task.defer(function()
			if LocalPlayer and LocalPlayer.UserId then
				pcall(function()
					local thumb = Players:GetUserThumbnailAsync(
						LocalPlayer.UserId,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size100x100
					)
					local img = H.ProfileCard:FindFirstChild("AvatarFrame", true)
					if img then
						local avatarLabel = img:FindFirstChild("AvatarImg")
						if avatarLabel then avatarLabel.Image = thumb end
					end
				end)
			end
		end)

		H.DiagCard = Creator("Frame", {
			Name = "LiveDiagnosticsCard",
			BackgroundColor3 = Color3.fromRGB(232, 231, 226),
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			Size = UDim2.new(1, -4, 0, 120),
			ClipsDescendants = true,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Thickness = 1.2,
					Transparency = 0.12,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("Frame", {
					Name = "HeaderRow",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 7),
					Size = UDim2.new(1, -20, 0, 16),
					ZIndex = 2,
					["Children"] = {
						Creator("TextLabel", {
							Name = "CardTitle",
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 0, 0, 0),
							Size = UDim2.new(1, 0, 1, 0),
							Font = Enum.Font.GothamBold,
							Text = "SYSTEM TELEMETRY",
							TextColor3 = Color3.fromRGB(92, 89, 78),
							TextSize = 9,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 3,
						}),
					}
				}),
				Creator("Frame", {
					BackgroundColor3 = Color3.fromRGB(245, 220, 48),
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 26),
					Size = UDim2.new(1, -20, 0, 1),
					ZIndex = 2,
				}),
			}
		}, LeftScroll)

		H.MakeDiagTile = function(name, title, initialVal, pos, parent)
			local tile = Creator("Frame", {
				Name = name,
				BackgroundColor3 = Color3.fromRGB(239, 238, 233),
				BackgroundTransparency = 0.12,
				BorderSizePixel = 0,
				Position = pos,
				Size = UDim2.new(0.5, -13, 0, 38),
				ZIndex = 2,
				["Children"] = {
					Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Creator("UIStroke", {
						Color = Color3.fromRGB(245, 220, 48),
						Thickness = 1,
						Transparency = 0.22,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					}),
					Creator("TextLabel", {
						Name = "Title",
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 8, 0, 4),
						Size = UDim2.new(1, -12, 0, 11),
						Font = Enum.Font.Gotham,
						Text = title,
						TextColor3 = Color3.fromRGB(92, 89, 78),
						TextSize = 8,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 3,
					}),
					Creator("TextLabel", {
						Name = "Val",
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 8, 0, 16),
						Size = UDim2.new(1, -12, 0, 18),
						Font = Enum.Font.GothamBold,
						Text = initialVal,
						TextColor3 = Color3.fromRGB(40, 39, 35),
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 3,
					}),
				}
			}, parent)
			return tile:FindFirstChild("Val")
		end

		H.FpsValLabel = H.MakeDiagTile("FpsTile", "FPS", "60 FPS", UDim2.new(0, 10, 0, 32), H.DiagCard)
		H.PingValLabel = H.MakeDiagTile("PingTile", "NETWORK PING", "0 ms", UDim2.new(0.5, 3, 0, 32), H.DiagCard)
		H.UptimeValLabel = H.MakeDiagTile("UptimeTile", "UPTIME", "00:00:00", UDim2.new(0, 10, 0, 75), H.DiagCard)
		H.PlayersValLabel = H.MakeDiagTile("PlayersTile", "PLAYERS", "1 / 1", UDim2.new(0.5, 3, 0, 75), H.DiagCard)

		H.sessionStartTick = tick()
		task.spawn(function()
			while ScreenGui and ScreenGui.Parent and H.DiagCard and H.DiagCard.Parent do
				local fps = 60
				pcall(function() fps = math.floor(workspace:GetRealPhysicsFPS()) end)

				local ping = 0
				pcall(function()
					local statsItem = game:GetService("Stats").Network.ServerStatsItem
					if statsItem and statsItem:FindFirstChild("Data Ping") then
						ping = math.floor(statsItem["Data Ping"]:GetValue())
					end
				end)

				local elapsed = math.floor(tick() - H.sessionStartTick)
				local hrs = math.floor(elapsed / 3600)
				local mins = math.floor((elapsed % 3600) / 60)
				local secs = elapsed % 60
				local uptimeStr = string.format("%02d:%02d:%02d", hrs, mins, secs)

				local playerCount = 1
				local maxPlayers = 1
				pcall(function()
					playerCount = #Players:GetPlayers()
					maxPlayers = Players.MaxPlayers or 1
				end)

				if H.FpsValLabel and H.FpsValLabel.Parent then
					H.FpsValLabel.Text = tostring(fps) .. " FPS"
					if fps >= 50 then
						H.FpsValLabel.TextColor3 = Color3.fromRGB(25, 115, 62)
					elseif fps >= 30 then
						H.FpsValLabel.TextColor3 = Color3.fromRGB(40, 39, 35)
					else
						H.FpsValLabel.TextColor3 = Color3.fromRGB(165, 42, 42)
					end
				end

				if H.PingValLabel and H.PingValLabel.Parent then
					H.PingValLabel.Text = tostring(ping) .. " ms"
					if ping <= 80 then
						H.PingValLabel.TextColor3 = Color3.fromRGB(25, 115, 62)
					elseif ping <= 160 then
						H.PingValLabel.TextColor3 = Color3.fromRGB(40, 39, 35)
					else
						H.PingValLabel.TextColor3 = Color3.fromRGB(165, 42, 42)
					end
				end

				if H.UptimeValLabel and H.UptimeValLabel.Parent then
					H.UptimeValLabel.Text = uptimeStr
				end

				if H.PlayersValLabel and H.PlayersValLabel.Parent then
					H.PlayersValLabel.Text = string.format("%d / %d", playerCount, maxPlayers)
				end

				task.wait(1.0)
			end
		end)

		H.FavCard = Creator("Frame", {
			Name = "PinnedShortcutsCard",
			BackgroundColor3 = Color3.fromRGB(232, 231, 226),
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			Size = UDim2.new(1, -4, 0, 246),
			AutomaticSize = Enum.AutomaticSize.Y,
			ClipsDescendants = true,
			["Children"] = {
				Creator("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Creator("UIStroke", {
					Color = Color3.fromRGB(245, 220, 48),
					Thickness = 1.2,
					Transparency = 0.12,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				}),
				Creator("Frame", {
					Name = "HeaderRow",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 10, 0, 8),
					Size = UDim2.new(1, -20, 0, 18),
					ZIndex = 2,
					["Children"] = {
						Creator("TextLabel", {
							Name = "CardTitle",
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 0, 0, 0),
							Size = UDim2.new(1, -110, 1, 0),
							Font = Enum.Font.GothamBold,
							Text = "PINNED SHORTCUTS",
							TextColor3 = Color3.fromRGB(40, 39, 35),
							TextSize = 9,
							TextXAlignment = Enum.TextXAlignment.Left,
							ZIndex = 3,
						}),
						Creator("TextLabel", {
							Name = "CardTip",
							BackgroundTransparency = 1,
							Position = UDim2.new(1, -110, 0, 0),
							Size = UDim2.new(0, 110, 1, 0),
							Font = Enum.Font.Gotham,
							Text = "Right-Click / Double-Tap",
							TextColor3 = Color3.fromRGB(92, 89, 78),
							TextSize = 8,
							TextXAlignment = Enum.TextXAlignment.Right,
							ZIndex = 3,
						}),
					}
				}),
				Creator("Frame", {
					BackgroundColor3 = Color3.fromRGB(245, 220, 48),
					BackgroundTransparency = 0.45,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 27),
					Size = UDim2.new(1, -20, 0, 1),
					ZIndex = 2,
				}),
				Creator("Frame", {
					Name = "FavHostContainer",
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 8, 0, 34),
					Size = UDim2.new(1, -16, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					ZIndex = 2,
					["Children"] = {
						Creator("UIListLayout", {
							SortOrder = Enum.SortOrder.LayoutOrder,
							Padding = UDim.new(0, 4),
						}),
						Creator("UIPadding", {
							PaddingBottom = UDim.new(0, 8),
						}),
					}
				}),
			}
		}, RightScroll)

		local favHost = H.FavCard:FindFirstChild("FavHostContainer", true)

		FavoritesAPI.Refresh = function()
			if not favHost or not favHost.Parent then return end
			for _, ch in ipairs(favHost:GetChildren()) do
				if ch:IsA("TextButton") or (ch:IsA("Frame") and ch.Name == "EmptyState") then ch:Destroy() end
			end
			local list = FavoritesAPI.List
			if #list == 0 then
				Creator("Frame", {
					Name = "EmptyState",
					BackgroundColor3 = Color3.fromRGB(239, 238, 233),
					BackgroundTransparency = 0.15,
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, 200),
					ZIndex = 3,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
						Creator("UIStroke", {
							Color = Color3.fromRGB(245, 220, 48),
							Thickness = 1,
							Transparency = 0.25,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						}),
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 10, 0, 72),
							Size = UDim2.new(1, -20, 0, 18),
							Font = Enum.Font.GothamBold,
							Text = "★  No Shortcuts Pinned Yet",
							TextColor3 = Color3.fromRGB(92, 89, 78),
							TextSize = 10,
							TextXAlignment = Enum.TextXAlignment.Center,
							ZIndex = 4,
						}),
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 10, 0, 96),
							Size = UDim2.new(1, -20, 0, 32),
							Font = Enum.Font.Gotham,
							Text = "PC: right-click any toggle, button, or slider\nMobile: double-tap control to pin here",
							TextColor3 = Color3.fromRGB(92, 89, 78),
							TextSize = 9,
							TextXAlignment = Enum.TextXAlignment.Center,
							ZIndex = 4,
						}),
					}
				}, favHost)
				return
			end
			for i, key in ipairs(list) do
				local entry = FavoritesAPI.Entries[key]
				local title = entry and entry.title or (key:match("([^|]+)$") or key)
				local sub = entry and ((entry.tabTitle or "") .. " › " .. (entry.menuTitle or "")) or ""
				local btn = Creator("TextButton", {
					BackgroundColor3 = Color3.fromRGB(237, 236, 231),
					BackgroundTransparency = 0.20,
					Size = UDim2.new(1, 0, 0, 34),
					Text = "",
					AutoButtonColor = false,
					LayoutOrder = i,
					ZIndex = 3,
					["Children"] = {
						Creator("UICorner", { CornerRadius = UDim.new(0, 6) }),
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 10, 0, 2),
							Size = UDim2.new(1, -20, 0, 16),
							Font = Enum.Font.GothamBold,
							Text = "★  " .. title,
							TextColor3 = Color3.fromRGB(40, 39, 35),
							TextSize = 11,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd,
							ZIndex = 4,
						}),
						Creator("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.new(0, 10, 0, 18),
							Size = UDim2.new(1, -20, 0, 12),
							Font = Enum.Font.Gotham,
							Text = sub,
							TextColor3 = Color3.fromRGB(92, 89, 78),
							TextSize = 9,
							TextXAlignment = Enum.TextXAlignment.Left,
							TextTruncate = Enum.TextTruncate.AtEnd,
							ZIndex = 4,
						}),
					}
				}, favHost)
				btn.MouseButton1Click:Connect(function()
					if entry then F.NavigateToSearchEntry(entry) end
				end)
			end
		end

		task.defer(function()
			if FavoritesAPI.Refresh then FavoritesAPI.Refresh() end
			task.delay(1.5, function() if FavoritesAPI.Refresh then FavoritesAPI.Refresh() end end)
		end)
	end
	F.BuildHomeTab()

	task.defer(function()
		pcall(F.SyncKeyAccess)
	end)
	ScheduleRefreshAllLayouts()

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

	local function PresentUI()
		local autoClose = ShouldAutoCloseUI()
		ScheduleRefreshAllLayouts()

		ToggleClose.Visible = true
		ToggleLogo.Visible = true

		if autoClose then
			uiVisible = false
			Body.Visible = false
			ToggleLogo.Size = UDim2.new(1, 0, 1, 0)
		else
			uiVisible = true
			Body.Visible = true
			local baseScale = (F.CurrentEffectiveScale and F.CurrentEffectiveScale > 0) and F.CurrentEffectiveScale
				or ((MainUIScale and MainUIScale.Scale > 0) and MainUIScale.Scale)
				or 1
			local uiTrans = SaveSystem:Get("_opt_UITransparency", 0)
			MainUIScale.Scale = baseScale * 0.90
			Body.BackgroundTransparency = math.min(1, uiTrans + 0.35)
			Tw.Play(MainUIScale, { Scale = baseScale }, 0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			Tw.Play(Body, { BackgroundTransparency = uiTrans }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		end
		ScheduleRefreshAllLayouts()
	end

	PresentUI()

	Tabs.IsDeveloper = F.IsDeveloperBuild
	Tabs.TabScroll = TabScroll
	Tabs.TabLayout = TabLayout
	Tabs.IsPremium = F.HasKeyAccess
	Tabs.ToggleUI = ToggleUIVisible
	Tabs.Favorites = FavoritesAPI
	Tabs.Destroy = function() Library:DestroyGui() end
	Tabs.Notify = function(self, notifCfg, extra)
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
