-- Check for table that is shared between executions.
if not shared then
	return warn("No shared, no script.")
end

-- Initialize Luraph globals if they do not exist.
loadstring("getfenv().LPH_NO_VIRTUALIZE = function(...) return ... end")()

getfenv().PP_SCRAMBLE_NUM = function(...) return ... end
getfenv().PP_SCRAMBLE_STR = function(...) return ... end
getfenv().PP_SCRAMBLE_RE_NUM = function(...) return ... end

-- Constants.
local DEFAULT_TWEEN_SPEED = 325
local MAX_DESYNC_DISTANCE = 150
local BODY_CLIP_NAME = "BodyClip"
local DEFAULT_FARM_RANGE = 500
local DEFAULT_FARM_HEIGHT = 25
local DEFAULT_BRING_RANGE = 250
local DEFAULT_BRING_COUNT = 4
local DEFAULT_ATTACK_RANGE = 80
local DEFAULT_ATTACK_DELAY = 0.05
local LOOP_INTERVAL = 0.1
local NPC_INTERACT_DISTANCE = 10
local PORTAL_MIN_SAVINGS = 1000
local TARGET_STYLE_MASTERY = 400
local MAX_STAT_LEVEL = 2600

local SEA_1_PLACE_IDS = {
	[2753915549] = true,
	[85211729168715] = true
}
local SEA_2_PLACE_IDS = {
	[4442272183] = true,
	[79091703265657] = true
}
local SEA_3_PLACE_IDS = {
	[7449423635] = true,
	[100117331123089] = true
}

local PORTAL_ENTRANCES = {
	sea1 = {
		Vector3.new(61163.8515625, 11.6796875, 1819.7841796875),
		Vector3.new(3864.8515625, 6.6796875, -1926.7841796875),
		Vector3.new(-4607.82275, 872.54248, -1667.55688),
		Vector3.new(-7894.61767578125, 5547.1416015625, -380.29119873046875)
	},
	sea2 = {
		Vector3.new(923.21252441406, 126.9760055542, 32852.83203125),
		Vector3.new(-6508.5581054688, 89.034996032715, -132.83953857422),
		Vector3.new(2284.912109375, 15.152046203613281, 905.48291015625)
	},
	sea3 = {
		Vector3.new(-12463.8740234375, 374.9144592285156, -7523.77392578125),
		Vector3.new(-5075.50927734375, 314.5155029296875, -3150.0224609375),
		Vector3.new(5749.7861328125, 611.9736938476562, -276.2497863769531),
		Vector3.new(-11993.580078125, 334.7812805175781, -8844.1826171875)
	}
}

local QUEST_BLACKLIST = {
	"BartiloQuest",
	"CitizenQuest",
	"Trainees",
	"MarineQuest",
	"MarineQuest2",
	"MarineQuest3"
}

local EXP_CODES = {
	"KITT_RESET",
	"Sub2CaptainMaui",
	"kittgaming",
	"Sub2Fer999",
	"Enyu_is_Pro",
	"Magicbus",
	"JCWK",
	"Starcodeheo",
	"Bluxxy",
	"SUB2GAMERROBOT_EXP1",
	"Sub2NoobMaster123",
	"Sub2UncleKizaru",
	"Sub2Daigrock",
	"Axiore",
	"TantaiGaming",
	"StrawHatMaine",
	"Sub2OfficialNoobie",
	"TheGreatAce"
}

-- Fighting style progression chain toward Godhuman.
local MELEE_CHAIN = {
	{ toolName = "Dark Step", label = "Black Leg", sea = 1, beli = 150000, npcName = "Dark Step Teacher", args = { "BuyBlackLeg" } },
	{ toolName = "Electric", label = "Electro", sea = 1, beli = 500000, npcName = "Mad Scientist", args = { "BuyElectro" } },
	{ toolName = "Water Kung Fu", label = "Water Kung Fu", sea = 1, beli = 750000, npcName = "Water Kung-fu Teacher", args = { "BuyFishmanKarate" } },
	{ toolName = "Dragon Breath", label = "Dragon Claw", sea = 2, beli = 0, npcName = "Sabi", args = { "BlackbeardReward", "DragonClaw", "2" } },
	{ toolName = "Superhuman", label = "Superhuman", sea = 2, beli = 3000000, npcName = "Martial Arts Master", args = { "BuySuperhuman" } },
	{ toolName = "Death Step", label = "Death Step", sea = 2, beli = 2500000, npcName = "Phoeyu, the Reformed", args = { "BuyDeathStep" } },
	{ toolName = "Sharkman Karate", label = "Sharkman Karate", sea = 2, beli = 2500000, npcName = "Sharkman Teacher", args = { "BuySharkmanKarate" } },
	{ toolName = "Electric Claw", label = "Electric Claw", sea = 3, beli = 3000000, npcName = "Previous Hero", args = { "BuyElectricClaw" } },
	{ toolName = "Dragon Talon", label = "Dragon Talon", sea = 3, beli = 3000000, npcName = "Uzoth", args = { "BuyDragonTalon" } },
	{ toolName = "Godhuman", label = "Godhuman", sea = 3, beli = 5000000, npcName = "Ancient Monk", args = { "BuyGodhuman" } }
}

local DEFAULT_CONFIG = {
	enabled = true,
	team = "Pirates",
	autoQuest = true,
	autoHaki = true,
	autoStats = true,
	autoRedeemCodes = true,
	autoMeleeProgression = true,
	autoSeaTravel = true,
	boostFps = true,
	bringMob = true,
	bringMobRange = DEFAULT_BRING_RANGE,
	bringMobCount = DEFAULT_BRING_COUNT,
	fastAttack = true,
	attackRange = DEFAULT_ATTACK_RANGE,
	attackDelay = DEFAULT_ATTACK_DELAY,
	range = DEFAULT_FARM_RANGE,
	height = DEFAULT_FARM_HEIGHT,
	tweenSpeed = DEFAULT_TWEEN_SPEED
}

-- Services.
local playersService = game:GetService("Players")
local coreGui = game:GetService("CoreGui")
local lightingService = game:GetService("Lighting")
local replicatedStorage = game:GetService("ReplicatedStorage")
local runService = game:GetService("RunService")
local tweenService = game:GetService("TweenService")
local userInputService = game:GetService("UserInputService")
local virtualUser = game:GetService("VirtualUser")

---Return current Sea number (1, 2, or 3).
---@return number
local function getCurrentSea()
	if SEA_1_PLACE_IDS[game.PlaceId] then
		return 1
	elseif SEA_2_PLACE_IDS[game.PlaceId] then
		return 2
	elseif SEA_3_PLACE_IDS[game.PlaceId] then
		return 3
	end
	return 1
end

---Safely require a game ModuleScript at identity 2 to avoid environment exposure.
---@param moduleScript Instance
---@return any
local function safeRequire(moduleScript)
	if setthreadidentity then
		setthreadidentity(2)
	end
	local ok, result = pcall(require, moduleScript)
	if setthreadidentity then
		setthreadidentity(8)
	end
	if not ok then
		warn("Failed to require module:", moduleScript, result)
		return nil
	end
	return result
end

---Return the CommF_ RemoteFunction if available.
---@return RemoteFunction?
local function getCommRemote()
	local remotesFolder = replicatedStorage:FindFirstChild("Remotes")
	return remotesFolder and remotesFolder:FindFirstChild("CommF_")
end

-- Maid class for lifecycle cleanup.
local Maid = {}
Maid.__index = Maid

---Create a new Maid instance.
---@return table
function Maid.new()
	local self = setmetatable({}, Maid)
	self._tasks = {}
	return self
end

---Register a task to be cleaned up.
---@param task any
---@return any
function Maid:GiveTask(task)
	table.insert(self._tasks, task)
	return task
end

---Clean up all registered tasks.
function Maid:DoCleaning()
	local tasks = self._tasks
	for index, task in pairs(tasks) do
		if typeof(task) == "RBXScriptConnection" then
			task:Disconnect()
		elseif typeof(task) == "Instance" then
			task:Destroy()
		elseif type(task) == "function" then
			task()
		elseif type(task) == "table" and type(task.Destroy) == "function" then
			task:Destroy()
		end
		tasks[index] = nil
	end
end

-- ConsoleUI for real-time timestamped debug logging inside the game.
local ConsoleUI = {}
ConsoleUI.__index = ConsoleUI

local MAX_CONSOLE_LINES = 150
local CONSOLE_BG = Color3.fromRGB(15, 18, 25)
local CONSOLE_HEADER = Color3.fromRGB(22, 26, 36)
local CONSOLE_BORDER = Color3.fromRGB(205, 145, 55)
local CONSOLE_INFO = Color3.fromRGB(225, 230, 240)
local CONSOLE_WARN = Color3.fromRGB(245, 195, 70)
local CONSOLE_ERR = Color3.fromRGB(240, 85, 85)

---Create a new ConsoleUI instance.
---@param maid table
---@return table
function ConsoleUI.new(maid)
	local self = setmetatable({}, ConsoleUI)
	self.maid = maid
	self.logs = {}
	self.labels = {}
	self.screenGui = nil
	self.scrollFrame = nil
	self.mainFrame = nil
	self.minimized = false
	self.expandedSize = UDim2.new(0, 440, 0, 260)
	return self
end

---Mount a ScreenGui safely with pcall fallback.
---@param screenGui ScreenGui
local function mountConsoleGui(screenGui)
	local candidates = {}
	if gethui then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			table.insert(candidates, hui)
		end
	end
	table.insert(candidates, coreGui)
	local playerGui = playersService.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		or playersService.LocalPlayer:WaitForChild("PlayerGui")
	table.insert(candidates, playerGui)

	for _, parent in ipairs(candidates) do
		local ok = pcall(function()
			screenGui.Parent = parent
		end)
		if ok and screenGui.Parent == parent then
			return
		end
	end
end

---Build and mount the Console ScreenGui.
function ConsoleUI:build()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "KaitunConsoleUI"
	screenGui.AutoLocalize = false
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	mountConsoleGui(screenGui)
	self.screenGui = screenGui
	self.maid:GiveTask(screenGui)

	local mainFrame = Instance.new("Frame")
	mainFrame.Size = self.expandedSize
	mainFrame.Position = UDim2.new(1, -460, 1, -280)
	mainFrame.BackgroundColor3 = CONSOLE_BG
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = screenGui
	self.mainFrame = mainFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = mainFrame

	local stroke = Instance.new("UIStroke")
	stroke.Color = CONSOLE_BORDER
	stroke.Thickness = 1.5
	stroke.Parent = mainFrame

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 30)
	header.BackgroundColor3 = CONSOLE_HEADER
	header.BorderSizePixel = 0
	header.Parent = mainFrame

	local headerCorner = Instance.new("UICorner")
	headerCorner.CornerRadius = UDim.new(0, 8)
	headerCorner.Parent = header

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -170, 1, 0)
	title.Position = UDim2.new(0, 10, 0, 0)
	title.BackgroundTransparency = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = CONSOLE_BORDER
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.Text = "Kaitun • Console"
	title.Parent = header

	-- Dragging support on header.
	local dragging = false
	local dragStart = nil
	local startPos = nil
	self.maid:GiveTask(header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			dragStart = input.Position
			startPos = mainFrame.Position
		end
	end))
	self.maid:GiveTask(userInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))
	self.maid:GiveTask(userInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))

	local function makeHeaderBtn(text, width, offsetRight, bgColor, onClick)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, width, 0, 22)
		btn.Position = UDim2.new(1, -offsetRight, 0.5, -11)
		btn.BackgroundColor3 = bgColor
		btn.TextColor3 = Color3.fromRGB(240, 242, 245)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.Text = text
		btn.Parent = header
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 5)
		c.Parent = btn
		self.maid:GiveTask(btn.MouseButton1Click:Connect(onClick))
		return btn
	end

	makeHeaderBtn("Copy", 44, 158, Color3.fromRGB(46, 155, 95), function()
		if setclipboard then
			pcall(setclipboard, table.concat(self.logs, "\n"))
		end
	end)

	makeHeaderBtn("Clear", 46, 108, Color3.fromRGB(65, 72, 88), function()
		self:clear()
	end)

	makeHeaderBtn("-", 24, 56, Color3.fromRGB(65, 72, 88), function()
		self.minimized = not self.minimized
		if self.scrollFrame then
			self.scrollFrame.Visible = not self.minimized
		end
		mainFrame.Size = self.minimized and UDim2.new(0, 440, 0, 30) or self.expandedSize
	end)

	makeHeaderBtn("X", 24, 28, Color3.fromRGB(195, 60, 60), function()
		screenGui.Enabled = false
	end)

	local scrollFrame = Instance.new("ScrollingFrame")
	scrollFrame.Size = UDim2.new(1, -14, 1, -38)
	scrollFrame.Position = UDim2.new(0, 7, 0, 34)
	scrollFrame.BackgroundTransparency = 1
	scrollFrame.BorderSizePixel = 0
	scrollFrame.ScrollBarThickness = 4
	scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
	scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scrollFrame.Parent = mainFrame
	self.scrollFrame = scrollFrame

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 2)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = scrollFrame
end

---Clear all console lines.
function ConsoleUI:clear()
	table.clear(self.logs)
	for _, lbl in ipairs(self.labels) do
		if lbl and lbl.Parent then
			lbl:Destroy()
		end
	end
	table.clear(self.labels)
end

---Append a timestamped log line to the console.
---@param level string
---@param message string
function ConsoleUI:log(level, message)
	local formatted = string.format("[%s][%s] %s", os.date("%H:%M:%S"), level, tostring(message))
	table.insert(self.logs, formatted)

	if #self.logs > MAX_CONSOLE_LINES then
		table.remove(self.logs, 1)
		local oldest = table.remove(self.labels, 1)
		if oldest and oldest.Parent then
			oldest:Destroy()
		end
	end

	if not (self.scrollFrame and self.scrollFrame.Parent) then
		return
	end

	local color = CONSOLE_INFO
	if level == "WARN" then
		color = CONSOLE_WARN
	elseif level == "ERROR" then
		color = CONSOLE_ERR
	end

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -6, 0, 0)
	lbl.AutomaticSize = Enum.AutomaticSize.Y
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Top
	lbl.TextWrapped = true
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 12
	lbl.TextColor3 = color
	lbl.Text = formatted
	lbl.Parent = self.scrollFrame
	table.insert(self.labels, lbl)

	task.defer(function()
		if self.scrollFrame and self.scrollFrame.Parent then
			self.scrollFrame.CanvasPosition = Vector2.new(0, 999999)
		end
	end)
end

---Log an INFO line.
---@param message string
function ConsoleUI:info(message)
	self:log("INFO", message)
end

---Log a WARN line.
---@param message string
function ConsoleUI:warn(message)
	self:log("WARN", message)
end

---Log an ERROR line.
---@param message string
function ConsoleUI:error(message)
	self:log("ERROR", message)
end

-- Movement controller for NoClip, BodyClip, Portal Warp, and HRP tween sync.
local Movement = {}
Movement.__index = Movement

---Create a new Movement controller.
---@param maid table
---@return table
function Movement.new(maid)
	local self = setmetatable({}, Movement)
	self.maid = maid
	self.localPlayer = playersService.LocalPlayer
	self.activeTween = nil
	self.tweenProxy = nil
	self.lastTweenTarget = nil
	self.isFarming = false
	self.noclipEnabled = false
	self.cachedParts = {}
	self.tweenSpeed = DEFAULT_TWEEN_SPEED
	return self
end

---Cache character BaseParts so noclip can restore original CanCollide states.
---@param character Model
function Movement:cacheCharacterParts(character)
	table.clear(self.cachedParts)
	if not character then
		return
	end
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			self.cachedParts[descendant] = descendant.CanCollide
		end
	end
end

---Ensure BodyClip BodyVelocity exists on HumanoidRootPart while farming.
---@param hrp BasePart
---@param enabled boolean
function Movement:setBodyClip(hrp, enabled)
	local existing = hrp:FindFirstChild(BODY_CLIP_NAME)
	if enabled then
		if existing then
			return
		end
		local bodyVelocity = Instance.new("BodyVelocity")
		bodyVelocity.Name = BODY_CLIP_NAME
		bodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
		bodyVelocity.Velocity = Vector3.new(0, 0, 0)
		bodyVelocity.Parent = hrp
	elseif existing then
		existing:Destroy()
	end
end

---Restore original CanCollide values on cached character parts.
function Movement:restoreCollisions()
	for part, originalCollide in pairs(self.cachedParts) do
		if part and part.Parent then
			part.CanCollide = originalCollide
		end
	end
end

---Cancel any active tween and destroy the proxy part.
function Movement:stopTween()
	if self.activeTween then
		self.activeTween:Cancel()
		self.activeTween = nil
	end
	if self.tweenProxy then
		self.tweenProxy:Destroy()
		self.tweenProxy = nil
	end
	self.lastTweenTarget = nil
end

---Start the Heartbeat/Stepped loops for noclip, BodyClip, and HRP sync.
function Movement:start()
	local character = self.localPlayer.Character
	if character then
		self:cacheCharacterParts(character)
	end

	self.maid:GiveTask(self.localPlayer.CharacterAdded:Connect(function(newCharacter)
		self:stopTween()
		self:cacheCharacterParts(newCharacter)
	end))

	self.maid:GiveTask(runService.Stepped:Connect(function()
		if not (self.isFarming or self.noclipEnabled) then
			return
		end
		for part in pairs(self.cachedParts) do
			if part and part.Parent and part.CanCollide then
				part.CanCollide = false
			end
		end
	end))

	self.maid:GiveTask(runService.Heartbeat:Connect(function()
		local currentChar = self.localPlayer.Character
		local hrp = currentChar and currentChar:FindFirstChild("HumanoidRootPart")
		local humanoid = currentChar and currentChar:FindFirstChildOfClass("Humanoid")

		if not (hrp and humanoid and humanoid.Health > 0) then
			self:stopTween()
			return
		end

		self:setBodyClip(hrp, self.isFarming)

		if not self.tweenProxy then
			return
		end

		if (hrp.Position - self.tweenProxy.Position).Magnitude > MAX_DESYNC_DISTANCE then
			self:stopTween()
			return
		end

		hrp.CFrame = CFrame.new(self.tweenProxy.Position) * hrp.CFrame.Rotation
		hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
	end))
end

---Attempt to warp via a closer portal entrance before tweening to a distant island.
---@param targetPosition Vector3
---@return boolean
function Movement:tryPortalWarp(targetPosition)
	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local commRemote = getCommRemote()
	if not (hrp and commRemote) then
		return false
	end

	local sea = getCurrentSea()
	local portals = PORTAL_ENTRANCES["sea" .. tostring(sea)]
	if not portals then
		return false
	end

	local currentDistance = (hrp.Position - targetPosition).Magnitude
	local bestPortal = nil
	local bestDistance = currentDistance - PORTAL_MIN_SAVINGS

	for _, portalPos in ipairs(portals) do
		local distFromPortal = (portalPos - targetPosition).Magnitude
		if distFromPortal < bestDistance then
			bestDistance = distFromPortal
			bestPortal = portalPos
		end
	end

	if not bestPortal then
		return false
	end

	self:stopTween()
	pcall(function()
		commRemote:InvokeServer("requestEntrance", bestPortal)
	end)
	task.wait(0.5)
	return true
end

---Tween the local player smoothly toward targetCFrame.
---@param targetCFrame CFrame
function Movement:tweenTo(targetCFrame)
	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end

	local distance = (hrp.Position - targetCFrame.Position).Magnitude
	if distance < 5 then
		self:stopTween()
		hrp.CFrame = targetCFrame
		return
	end

	if not self.tweenProxy then
		local proxy = Instance.new("Part")
		proxy.Anchored = true
		proxy.CanCollide = false
		proxy.Transparency = 1
		proxy.Size = Vector3.new(1, 1, 1)
		proxy.CFrame = hrp.CFrame
		self.tweenProxy = proxy
	end

	-- Avoid cancelling and recreating tweens every 0.1s when target barely moved.
	if self.activeTween
		and self.activeTween.PlaybackState == Enum.PlaybackState.Playing
		and self.lastTweenTarget
		and (self.lastTweenTarget - targetCFrame.Position).Magnitude < 4
	then
		return
	end

	if self.activeTween then
		self.activeTween:Cancel()
	end

	self.lastTweenTarget = targetCFrame.Position
	local duration = distance / math.max(self.tweenSpeed, 1)
	local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear)
	self.activeTween = tweenService:Create(self.tweenProxy, tweenInfo, { CFrame = targetCFrame })
	self.activeTween:Play()
end

---Stop farming movement and clean up state.
function Movement:stop()
	self.isFarming = false
	self:stopTween()
	self:restoreCollisions()

	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp then
		self:setBodyClip(hrp, false)
	end
end

-- QuestTracker for dynamic level-based quest selection and EnemySpawns lookup.
local QuestTracker = {}
QuestTracker.__index = QuestTracker

---Create a new QuestTracker instance.
---@return table
function QuestTracker.new()
	local self = setmetatable({}, QuestTracker)
	self.localPlayer = playersService.LocalPlayer
	self.questsData = nil
	self.guideData = nil
	self.spawnCycleIndex = 0
	self.lastSpawnMob = nil
	self.acceptedQuestKey = nil
	self.lastQuestStart = 0
	self:loadDependencies()
	return self
end

---Load ReplicatedStorage.Quests and GuideModule safely.
function QuestTracker:loadDependencies()
	local questsModule = replicatedStorage:FindFirstChild("Quests")
	if questsModule then
		self.questsData = safeRequire(questsModule)
	end

	local guideModule = replicatedStorage:FindFirstChild("GuideModule")
	if guideModule then
		self.guideData = safeRequire(guideModule)
	end
end

---Return the player's current level.
---@return number
function QuestTracker:getLevel()
	local dataFolder = self.localPlayer:FindFirstChild("Data")
	local levelValue = dataFolder and dataFolder:FindFirstChild("Level")
	return (levelValue and levelValue.Value) or 1
end

---Return the player's current Beli.
---@return number
function QuestTracker:getBeli()
	local dataFolder = self.localPlayer:FindFirstChild("Data")
	local beliValue = dataFolder and dataFolder:FindFirstChild("Beli")
	return (beliValue and beliValue.Value) or 0
end

---Resolve the optimal non-boss quest for the current level and sea.
---@return table?
function QuestTracker:getQuestForLevel()
	local level = self:getLevel()
	local sea = getCurrentSea()

	if level >= 700 and sea == 1 then
		return {
			mob = "Galley Captain",
			nameQuest = "FountainQuest",
			id = 2
		}
	end

	if level >= 1500 and sea == 2 then
		return {
			mob = "Water Fighter",
			nameQuest = "ForgottenQuest",
			id = 2
		}
	end

	if not self.questsData then
		self:loadDependencies()
		if not self.questsData then
			return nil
		end
	end

	local bestLevelReq = -1
	local bestQuest = nil

	for questName, questList in pairs(self.questsData) do
		if table.find(QUEST_BLACKLIST, questName) or type(questList) ~= "table" then
			continue
		end

		for questId, questInfo in pairs(questList) do
			if type(questInfo) ~= "table" or type(questInfo.LevelReq) ~= "number" then
				continue
			end
			if level < questInfo.LevelReq or questInfo.LevelReq <= bestLevelReq then
				continue
			end
			if type(questInfo.Task) ~= "table" then
				continue
			end

			for mobKey, requiredCount in pairs(questInfo.Task) do
				if type(requiredCount) == "number" and requiredCount > 1 then
					bestLevelReq = questInfo.LevelReq
					bestQuest = {
						mob = string.gsub(mobKey, "_", " "),
						nameQuest = questName,
						id = questId
					}
				end
			end
		end
	end

	return bestQuest
end

---Check whether the Quest UI is visible and matches our accepted quest (language-safe).
---@param questInfo table
---@return boolean
function QuestTracker:hasActiveQuest(questInfo)
	local questKey = questInfo.nameQuest .. "_" .. tostring(questInfo.id)

	-- Cooldown guard so we never loop StartQuest at the NPC.
	if self.acceptedQuestKey == questKey and (os.clock() - self.lastQuestStart) < 5 then
		return true
	end

	if not self:isQuestFrameVisible() then
		self.acceptedQuestKey = nil
		return false
	end

	-- If a quest is already open on startup (any UI language), treat it as active instead of looping AbandonQuest.
	if self.acceptedQuestKey == nil then
		self.acceptedQuestKey = questKey
		return true
	end

	if self.acceptedQuestKey == questKey then
		return true
	end

	return false
end

---Check whether any quest is currently active (v31 GuideData / TrackedQuestFrame / legacy Main.Quest).
---@return boolean
function QuestTracker:isQuestFrameVisible()
	-- 1. Check Blox Fruits v31 GuideData.Data.QuestData (language-independent).
	local guideModule = replicatedStorage:FindFirstChild("GuideModule")
	local guideDataMod = guideModule and guideModule:FindFirstChild("GuideData")
	if guideDataMod then
		local gd = safeRequire(guideDataMod)
		if type(gd) == "table" and type(gd.Data) == "table" and type(gd.Data.QuestData) == "table" then
			local info = gd.Data.QuestData.Info
			if type(info) == "table" and info.Name then
				return true
			end
		end
	end

	-- 2. Check Blox Fruits v31 TrackedQuestFrame UI.
	local playerGui = self.localPlayer:FindFirstChild("PlayerGui")
	if playerGui then
		local tracked = playerGui:FindFirstChild("TrackedQuestFrame")
		if tracked and tracked.Enabled then
			local frame = tracked:FindFirstChild("Frame")
			if frame and frame.Visible then
				return true
			end
		end

		-- 3. Legacy Main.Quest UI fallback.
		local mainGui = playerGui:FindFirstChild("Main")
		local questFrame = mainGui and mainGui:FindFirstChild("Quest")
		if questFrame and questFrame.Visible == true then
			return true
		end
	end

	return false
end

---Abandon the currently active quest via CommF_ remote.
function QuestTracker:abandonQuest()
	self.acceptedQuestKey = nil
	local commRemote = getCommRemote()
	if not commRemote then
		return
	end
	pcall(function()
		commRemote:InvokeServer("AbandonQuest")
	end)
end

---Start the given quest via CommF_ remote.
---@param questInfo table
---@return boolean, any
function QuestTracker:startQuest(questInfo)
	local commRemote = getCommRemote()
	if not (commRemote and questInfo) then
		return false, "no_remote"
	end
	local ok, result = pcall(function()
		return commRemote:InvokeServer("StartQuest", questInfo.nameQuest, questInfo.id)
	end)
	if ok then
		self.acceptedQuestKey = questInfo.nameQuest .. "_" .. tostring(questInfo.id)
		self.lastQuestStart = os.clock()
	end
	return ok, result
end

---Resolve the currently visible quest from the UI title against Quests data.
---@return table?
function QuestTracker:getActiveQuestFromUI()
	local playerGui = self.localPlayer:FindFirstChild("PlayerGui")
	local mainGui = playerGui and playerGui:FindFirstChild("Main")
	local questFrame = mainGui and mainGui:FindFirstChild("Quest")
	local container = questFrame and questFrame:FindFirstChild("Container")
	local titleLabel = container and container:FindFirstChild("QuestTitle") and container.QuestTitle:FindFirstChild("Title")
	local titleText = titleLabel and titleLabel.Text
	if type(titleText) ~= "string" or not self.questsData then
		return nil
	end

	for questName, questList in pairs(self.questsData) do
		if table.find(QUEST_BLACKLIST, questName) or type(questList) ~= "table" then
			continue
		end
		for questId, questInfo in pairs(questList) do
			if type(questInfo) ~= "table" or type(questInfo.Task) ~= "table" then
				continue
			end
			for mobKey in pairs(questInfo.Task) do
				local mobName = string.gsub(mobKey, "_", " ")
				if mobName ~= "" and string.find(titleText, mobName, 1, true) then
					return { mob = mobName, nameQuest = questName, id = questId }
				end
			end
		end
	end

	return nil
end

---Find the Quest Giver NPC CFrame from GuideModule.Data.NPCList.
---@param questName string
---@return CFrame?
function QuestTracker:findQuestNpcCFrame(questName)
	local data = self.guideData and self.guideData.Data
	if not data then
		return nil
	end

	-- Real GuideModule stores Position inside each NPCList entry; keys are NPC names.
	local npcList = data.NPCList
	if npcList then
		for npcKey, npcInfo in pairs(npcList) do
			if type(npcInfo) == "table" and npcInfo.InternalQuestName == questName then
				local pos = npcInfo.Position
				if typeof(pos) == "Vector3" then
					return CFrame.new(pos)
				elseif typeof(pos) == "CFrame" then
					return pos
				end
				if typeof(npcKey) == "CFrame" then
					return npcKey
				elseif typeof(npcKey) == "Vector3" then
					return CFrame.new(npcKey)
				elseif typeof(npcKey) == "Instance" then
					if npcKey:IsA("BasePart") then
						return npcKey.CFrame
					elseif npcKey:IsA("Model") then
						return npcKey:GetPivot()
					end
				end
			end
		end
	end

	-- Fallback: questName -> NPC name mapping, then resolve the live NPC model.
	local npcName = data.NPCs and data.NPCs[questName]
	if type(npcName) == "string" then
		local containers = { workspace:FindFirstChild("NPCs"), replicatedStorage:FindFirstChild("NPCs") }
		for _, container in ipairs(containers) do
			local npc = container and container:FindFirstChild(npcName)
			local hrp = npc and npc:FindFirstChild("HumanoidRootPart")
			if hrp then
				return hrp.CFrame
			end
		end
	end

	return nil
end

---Find and rotate through spawn CFrames for the given mob name in workspace._WorldOrigin.EnemySpawns.
---@param mobName string
---@param advance boolean?
---@return CFrame?
function QuestTracker:findEnemySpawnCFrame(mobName, advance)
	local worldOrigin = workspace:FindFirstChild("_WorldOrigin")
	local enemySpawns = worldOrigin and worldOrigin:FindFirstChild("EnemySpawns")
	if not enemySpawns then
		return nil
	end

	local matches = {}
	for _, spawnPart in ipairs(enemySpawns:GetChildren()) do
		if spawnPart:IsA("BasePart") and string.find(spawnPart.Name, mobName, 1, true) then
			table.insert(matches, spawnPart.CFrame)
		end
	end

	if #matches == 0 then
		return nil
	end

	if self.lastSpawnMob ~= mobName then
		self.lastSpawnMob = mobName
		self.spawnCycleIndex = 1
	elseif advance then
		self.spawnCycleIndex = (self.spawnCycleIndex % #matches) + 1
	end

	return matches[self.spawnCycleIndex] or matches[1]
end

-- FastAttack controller using Blox Fruits Net RegisterAttack / RegisterHit remotes.
local FastAttack = {}
FastAttack.__index = FastAttack

local HIT_PART_PRIORITY = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"RightUpperArm",
	"LeftUpperArm",
	"RightLowerArm",
	"LeftLowerArm"
}

---Create a new FastAttack controller.
---@param maid table
---@param config table
---@return table
function FastAttack.new(maid, config)
	local self = setmetatable({}, FastAttack)
	self.maid = maid
	self.config = config or {}
	self.localPlayer = playersService.LocalPlayer
	self.registerAttack = nil
	self.registerHit = nil
	self.combatFlags = false
	self.hitFunction = nil
	self.hiddenRemote = nil
	self.hiddenRemoteId = nil
	self.netSeed = nil
	self.seedFetching = false
	self.lastSeedTime = 0
	self.lastAttackTime = 0
	self.lastRemoteRetry = 0
	self.console = nil
	self:loadRemotes()
	self:discoverHiddenRemote()
	return self
end

---Discover the Blox Fruits v31 hidden combat RemoteEvent (with Id attribute).
function FastAttack:discoverHiddenRemote()
	local folders = { "Util", "Common", "Remotes", "Assets", "FX" }
	local function inspectChild(child)
		if child:IsA("RemoteEvent") and child:GetAttribute("Id") then
			self.hiddenRemote = child
			self.hiddenRemoteId = child:GetAttribute("Id")
		end
	end

	for _, folderName in ipairs(folders) do
		local folder = replicatedStorage:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				inspectChild(child)
			end
			self.maid:GiveTask(folder.ChildAdded:Connect(inspectChild))
		end
	end
end

---Refresh the Net seed every 5 seconds for hidden remote XOR encoding.
function FastAttack:refreshSeed()
	if self.seedFetching or (os.clock() - self.lastSeedTime) < 5 then
		return
	end

	local modulesFolder = replicatedStorage:FindFirstChild("Modules")
	local netModule = modulesFolder and modulesFolder:FindFirstChild("Net")
	local seedRemote = netModule and netModule:FindFirstChild("seed")
	if not seedRemote then
		return
	end

	self.seedFetching = true
	task.spawn(function()
		local ok, result = pcall(seedRemote.InvokeServer, seedRemote)
		if ok and result then
			self.netSeed = result
		end
		self.lastSeedTime = os.clock()
		self.seedFetching = false
	end)
end

---Start an independent Heartbeat loop for FastAttack.
function FastAttack:start()
	self.maid:GiveTask(runService.Heartbeat:Connect(function()
		if not (self.config.enabled and self.config.fastAttack) then
			return
		end
		self:perform()
	end))
end

---Resolve RegisterAttack and RegisterHit remotes safely.
function FastAttack:loadRemotes()
	local modulesFolder = replicatedStorage:FindFirstChild("Modules")
	local netModule = modulesFolder and modulesFolder:FindFirstChild("Net")
	if not netModule then
		return
	end

	self.registerAttack = netModule:FindFirstChild("RE/RegisterAttack")
	self.registerHit = netModule:FindFirstChild("RE/RegisterHit")

	if not self.registerHit then
		local netLib = safeRequire(netModule)
		if type(netLib) == "table" and type(netLib.RemoteEvent) == "function" then
			local ok, remote = pcall(function()
				return netLib:RemoteEvent("RegisterHit", true)
			end)
			if ok then
				self.registerHit = remote
			end
		end
	end

	-- Note: avoid getsenv(localScript) as it can crash some executors.
end

---Pick a valid hit BasePart on an enemy model.
---@param enemy Model
---@return BasePart?
function FastAttack:getHitPart(enemy)
	for _, partName in ipairs(HIT_PART_PRIORITY) do
		local part = enemy:FindFirstChild(partName)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return enemy:FindFirstChildWhichIsA("BasePart")
end

---Collect exactly one hit entry per alive enemy within attackRange for clean AOE registration.
---@param origin Vector3
---@return table, BasePart?
function FastAttack:collectHits(origin)
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	local hits = {}
	local seen = {}
	local primaryPart = nil
	if not enemiesFolder then
		return hits, nil
	end

	local maxRange = self.config.attackRange or DEFAULT_ATTACK_RANGE
	for _, enemy in ipairs(enemiesFolder:GetChildren()) do
		if seen[enemy] then
			continue
		end

		local enemyHrp = enemy:FindFirstChild("HumanoidRootPart")
		local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
		if not (enemyHrp and enemyHumanoid and enemyHumanoid.Health > 0) then
			continue
		end

		if (enemyHrp.Position - origin).Magnitude <= maxRange then
			local hitPart = self:getHitPart(enemy) or enemyHrp
			seen[enemy] = true
			if not primaryPart then
				primaryPart = hitPart
			end
			hits[#hits + 1] = { enemy, hitPart }
		end
	end

	return hits, primaryPart
end

---Execute a fast AOE attack via Net remotes.
function FastAttack:perform()
	local now = os.clock()
	local delayTime = self.config.attackDelay or DEFAULT_ATTACK_DELAY
	if now - self.lastAttackTime < delayTime then
		return
	end
	self.lastAttackTime = now

	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local stun = character and character:FindFirstChild("Stun")
	if not (hrp and humanoid and humanoid.Health > 0) or (stun and stun.Value ~= 0) then
		return
	end

	if not character:FindFirstChildOfClass("Tool") then
		return
	end

	if self.config.fastAttack and (not self.registerAttack or not self.registerHit) then
		if now - self.lastRemoteRetry >= 2 then
			self.lastRemoteRetry = now
			self:loadRemotes()
		end
	end

	if self.config.fastAttack and self.registerAttack and self.registerHit then
		self:refreshSeed()
		local hits = self:collectHits(hrp.Position)
		local totalTargets = #hits
		if totalTargets == 0 then
			return
		end

		if self.console and (now - (self.lastHitLog or 0)) >= 2 then
			self.lastHitLog = now
			self.console:info(string.format(
				"FastAttack | targets=%d | SendHits=%s | hidden=%s",
				totalTargets,
				tostring(self.combatFlags and self.hitFunction ~= nil),
				tostring(self.hiddenRemote ~= nil and self.netSeed ~= nil)
			))
		end

		-- Single clean attack call per tick to keep network traffic and FPS smooth.
		local primaryEntry = table.remove(hits, 1)
		local primaryPart = primaryEntry and primaryEntry[2]
		if primaryPart then
			pcall(function()
				self.registerAttack:FireServer(0)
				self.registerHit:FireServer(primaryPart, hits)
			end)
		end
		return
	end

	-- Fallback to VirtualUser click if Net remotes are unavailable.
	virtualUser:CaptureController()
	virtualUser:Button1Down(Vector2.new(0, 0))
	virtualUser:Button1Up(Vector2.new(0, 0))
end

-- KaitunController orchestrates autonomous leveling, stats, sea travel, and melee mastery.
local KaitunController = {}
KaitunController.__index = KaitunController

---Check whether we have network ownership of a BasePart.
---@param part BasePart
---@return boolean
local function hasNetworkOwnership(part)
	if not (part and part.Parent) then
		return false
	end
	if isnetworkowner then
		local ok, owned = pcall(isnetworkowner, part)
		if ok then
			return owned
		end
	end
	return true
end

---Create a new KaitunController instance.
---@param maid table
---@param movement table
---@param questTracker table
---@param config table
---@return table
function KaitunController.new(maid, movement, questTracker, config)
	local self = setmetatable({}, KaitunController)
	self.maid = maid
	self.movement = movement
	self.questTracker = questTracker
	self.config = config or {}
	self.localPlayer = playersService.LocalPlayer
	self.npcManager = nil
	self.running = false
	self.lastQuestKey = nil
	self.lastHakiCheck = 0
	self.lastStatsCheck = 0
	self.lastSeaCheck = 0
	self.lastMeleeCheck = 0
	self.lastSimRadiusSet = 0
	self.currentTarget = nil
	self.bringAnchorCFrame = nil
	self.activeQuestInfo = nil
	self.console = nil
	self.lastLoggedStatus = nil
	self.statusText = "Initializing..."
	self.meleeStatusText = "Scanning..."
	return self
end

---Update HUD status and emit a console log when status changes.
---@param text string
function KaitunController:setStatus(text)
	self.statusText = text
	if self.console and self.lastLoggedStatus ~= text then
		self.lastLoggedStatus = text
		self.console:info(text)
	end
end

---Expand SimulationRadius so the client retains network ownership when bringing mobs.
function KaitunController:setSimulationRadius()
	local now = os.clock()
	if now - self.lastSimRadiusSet < 1 then
		return
	end
	self.lastSimRadiusSet = now

	if setscriptable then
		pcall(setscriptable, self.localPlayer, "SimulationRadius", true)
	end
	if sethiddenproperty then
		pcall(sethiddenproperty, self.localPlayer, "SimulationRadius", math.huge)
	elseif setsimulationradius then
		pcall(setsimulationradius, math.huge)
	end
end

---Redeem known 2x EXP codes once at startup.
function KaitunController:redeemExpCodes()
	if not self.config.autoRedeemCodes then
		return
	end
	local remotesFolder = replicatedStorage:FindFirstChild("Remotes")
	local redeemRemote = remotesFolder and remotesFolder:FindFirstChild("Redeem")
	if not redeemRemote then
		return
	end

	task.spawn(function()
		for _, code in ipairs(EXP_CODES) do
			if not self.running then
				break
			end
			pcall(function()
				redeemRemote:InvokeServer(code)
			end)
			task.wait(0.25)
		end
	end)
end

---Find the player's current Melee tool and its Mastery level.
---@return Tool?, number
function KaitunController:getCurrentMeleeTool()
	local character = self.localPlayer.Character
	local backpack = self.localPlayer:FindFirstChild("Backpack")
	local containers = { character, backpack }

	for _, container in ipairs(containers) do
		if not container then
			continue
		end
		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool") and item.ToolTip == "Melee" then
				local levelObj = item:FindFirstChild("Level")
				local mastery = (levelObj and tonumber(levelObj.Value)) or 0
				return item, mastery
			end
		end
	end

	return nil, 0
end

---Equip the current Melee tool.
function KaitunController:equipMelee()
	local character = self.localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local equipped = character:FindFirstChildOfClass("Tool")
	if equipped and equipped.ToolTip == "Melee" then
		return
	end

	local meleeTool = self:getCurrentMeleeTool()
	if meleeTool and meleeTool.Parent ~= character then
		humanoid:EquipTool(meleeTool)
	end
end

---Enable Buso Haki if missing.
function KaitunController:ensureHaki()
	if not self.config.autoHaki then
		return
	end

	local now = os.clock()
	if now - self.lastHakiCheck < 2 then
		return
	end
	self.lastHakiCheck = now

	local character = self.localPlayer.Character
	if not character or character:FindFirstChild("HasBuso") then
		return
	end

	local commRemote = getCommRemote()
	if commRemote then
		pcall(function()
			commRemote:InvokeServer("Buso")
		end)
	end
end

---Balance stat points automatically (Defense + Melee first, then Sword).
function KaitunController:allocateSmartStats()
	if not self.config.autoStats then
		return
	end

	local now = os.clock()
	if now - self.lastStatsCheck < 1.5 then
		return
	end
	self.lastStatsCheck = now

	local dataFolder = self.localPlayer:FindFirstChild("Data")
	local pointsObj = dataFolder and dataFolder:FindFirstChild("Points")
	local available = pointsObj and pointsObj.Value or 0
	if available <= 0 then
		return
	end

	local statsFolder = dataFolder and dataFolder:FindFirstChild("Stats")
	local meleeStat = statsFolder and statsFolder:FindFirstChild("Melee") and statsFolder.Melee:FindFirstChild("Level")
	local defenseStat = statsFolder and statsFolder:FindFirstChild("Defense") and statsFolder.Defense:FindFirstChild("Level")
	local meleeVal = meleeStat and meleeStat.Value or 0
	local defenseVal = defenseStat and defenseStat.Value or 0

	local targetStat = "Melee"
	if meleeVal >= MAX_STAT_LEVEL and defenseVal >= MAX_STAT_LEVEL then
		targetStat = "Sword"
	elseif defenseVal < MAX_STAT_LEVEL and defenseVal < math.floor(meleeVal * 0.75) then
		targetStat = "Defense"
	elseif meleeVal >= MAX_STAT_LEVEL then
		targetStat = "Defense"
	end

	local commRemote = getCommRemote()
	if commRemote then
		pcall(function()
			commRemote:InvokeServer("AddPoint", targetStat, math.min(available, 10))
		end)
	end
end

---Check if the next Sea is unlocked and travel automatically.
function KaitunController:checkSeaTravel()
	if not self.config.autoSeaTravel then
		return
	end

	local now = os.clock()
	if now - self.lastSeaCheck < 10 then
		return
	end
	self.lastSeaCheck = now

	local level = self.questTracker:getLevel()
	local sea = getCurrentSea()
	local commRemote = getCommRemote()
	if not commRemote then
		return
	end

	if sea == 1 and level >= 700 then
		local ok, progress = pcall(function()
			return commRemote:InvokeServer("DressrosaQuestProgress")
		end)
		if ok and type(progress) == "table" and progress.KilledIceBoss then
			self.statusText = "Traveling to Sea 2..."
			pcall(function()
				commRemote:InvokeServer("TravelDressrosa")
			end)
		end
	elseif sea == 2 and level >= 1500 then
		local ok, status = pcall(function()
			return commRemote:InvokeServer("ZQuestProgress", "Check")
		end)
		if ok and status == 1 then
			self.statusText = "Traveling to Sea 3..."
			pcall(function()
				commRemote:InvokeServer("TravelZou")
			end)
		end
	end
end

---Find an NPC model for fighting style purchase.
---@param npcName string
---@return Instance?
function KaitunController:findNpc(npcName)
	local containers = {
		workspace:FindFirstChild("NPCs"),
		replicatedStorage:FindFirstChild("NPCs")
	}

	for _, container in ipairs(containers) do
		if not container then
			continue
		end
		local npc = container:FindFirstChild(npcName)
		if npc and npc:FindFirstChild("HumanoidRootPart") then
			return npc
		end
	end

	if not self.npcManager then
		local npcManagerModule = replicatedStorage:FindFirstChild("NPCManager")
		if npcManagerModule then
			self.npcManager = safeRequire(npcManagerModule)
		end
	end

	if type(self.npcManager) == "table" and type(self.npcManager.getNPCsByName) == "function" then
		local ok, list = pcall(self.npcManager.getNPCsByName, npcName)
		if ok and type(list) == "table" and list[1] and list[1]._modelState then
			return list[1]._modelState._instance
		end
	end

	return nil
end

---Progress to the next fighting style when current style reaches target mastery.
function KaitunController:checkMeleeProgression()
	local meleeTool, mastery = self:getCurrentMeleeTool()
	if meleeTool then
		self.meleeStatusText = meleeTool.Name .. " (Mas " .. tostring(mastery) .. "/" .. tostring(TARGET_STYLE_MASTERY) .. ")"
	else
		self.meleeStatusText = "No Melee"
	end

	if not self.config.autoMeleeProgression then
		return
	end

	local now = os.clock()
	if now - self.lastMeleeCheck < 5 then
		return
	end
	self.lastMeleeCheck = now

	-- Only upgrade when using Combat or when current style reached 400 mastery.
	if meleeTool and meleeTool.Name ~= "Combat" and mastery < TARGET_STYLE_MASTERY then
		return
	end

	local sea = getCurrentSea()
	local beli = self.questTracker:getBeli()
	local currentIndex = 0
	if meleeTool then
		for index, style in ipairs(MELEE_CHAIN) do
			if style.toolName == meleeTool.Name then
				currentIndex = index
				break
			end
		end
	end

	local nextStyle = MELEE_CHAIN[currentIndex + 1]
	if not nextStyle or nextStyle.sea > sea or beli < nextStyle.beli then
		return
	end

	local npc = self:findNpc(nextStyle.npcName)
	local npcHrp = npc and npc:FindFirstChild("HumanoidRootPart")
	if not npcHrp then
		return
	end

	self.statusText = "Upgrading Melee: " .. nextStyle.label
	local deadline = os.clock() + 20
	while self.running and os.clock() < deadline do
		local character = self.localPlayer.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not hrp then
			break
		end

		if (hrp.Position - npcHrp.Position).Magnitude < 10 then
			local commRemote = getCommRemote()
			if commRemote then
				pcall(function()
					commRemote:InvokeServer(table.unpack(nextStyle.args))
				end)
			end
			break
		end

		self.movement:tryPortalWarp(npcHrp.Position)
		self.movement:tweenTo(npcHrp.CFrame * CFrame.new(0, 4, 4))
		task.wait(0.15)
	end
end

---Find the closest alive enemy matching targetName.
---@param targetName string?
---@return Model?
function KaitunController:findNearestEnemy(targetName)
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not (enemiesFolder and hrp) then
		return nil
	end

	local maxRange = self.config.range or DEFAULT_FARM_RANGE
	local closestEnemy = nil
	local closestDistance = maxRange

	for _, enemy in ipairs(enemiesFolder:GetChildren()) do
		if targetName and not string.find(enemy.Name, targetName, 1, true) then
			continue
		end

		local enemyHrp = enemy:FindFirstChild("HumanoidRootPart")
		local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
		if not (enemyHrp and enemyHumanoid and enemyHumanoid.Health > 0) then
			continue
		end

		local distance = (hrp.Position - enemyHrp.Position).Magnitude
		if distance < closestDistance then
			closestDistance = distance
			closestEnemy = enemy
		end
	end

	return closestEnemy
end

---Bring nearby same-name enemies to the target mob's anchor CFrame.
---@param target Model
function KaitunController:bringMobs(target)
	if not (self.config.bringMob and target) then
		return
	end

	local enemiesFolder = workspace:FindFirstChild("Enemies")
	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local targetHrp = target:FindFirstChild("HumanoidRootPart")
	if not (enemiesFolder and hrp and targetHrp) then
		return
	end

	if (hrp.Position - targetHrp.Position).Magnitude > 80 then
		return
	end

	self:setSimulationRadius()

	if not self.bringAnchorCFrame or (self.bringAnchorCFrame.Position - targetHrp.Position).Magnitude > 80 then
		self.bringAnchorCFrame = targetHrp.CFrame
	end

	local anchorCFrame = self.bringAnchorCFrame
	local maxRange = self.config.bringMobRange or DEFAULT_BRING_RANGE
	local maxCount = self.config.bringMobCount or DEFAULT_BRING_COUNT
	local grouped = 0

	for _, enemy in ipairs(enemiesFolder:GetChildren()) do
		if grouped >= maxCount then
			break
		end
		if enemy.Name ~= target.Name or enemy:FindFirstChild("Ignored") then
			continue
		end

		local enemyHrp = enemy:FindFirstChild("HumanoidRootPart")
		local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
		if not (enemyHrp and enemyHumanoid and enemyHumanoid.Health > 0) then
			continue
		end
		if not hasNetworkOwnership(enemyHrp) then
			continue
		end

		if (enemyHrp.Position - anchorCFrame.Position).Magnitude <= maxRange then
			enemyHrp.CanCollide = false
			enemyHumanoid.WalkSpeed = 0
			enemyHumanoid.JumpPower = 0
			enemyHrp.CFrame = anchorCFrame
			enemyHrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			enemyHrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
			grouped += 1
		end
	end
end

---Start the autonomous Kaitun loop.
function KaitunController:start()
	if self.running then
		return
	end

	self.running = true
	self.movement.isFarming = true
	self:redeemExpCodes()

	-- Keep grouped mobs locked to the anchor on Heartbeat so they do not drift.
	self.maid:GiveTask(runService.Heartbeat:Connect(function()
		if not (self.running and self.config.bringMob and self.currentTarget) then
			return
		end
		local targetHumanoid = self.currentTarget:FindFirstChildOfClass("Humanoid")
		if not (self.currentTarget.Parent and targetHumanoid and targetHumanoid.Health > 0) then
			self.currentTarget = nil
			self.bringAnchorCFrame = nil
			return
		end
		self:bringMobs(self.currentTarget)
	end))

	task.spawn(function()
		while self.running do
			self:allocateSmartStats()
			self:checkSeaTravel()
			self:checkMeleeProgression()

			local questInfo = nil
			local targetName = nil

			if self.config.autoQuest then
				local questVisible = self.questTracker:isQuestFrameVisible()

				-- Always finish the currently active quest before switching to a new one.
				if questVisible then
					if not self.activeQuestInfo then
						-- Adopt the quest actually shown in the UI, not blindly the level-optimal one.
						self.activeQuestInfo = self.questTracker:getActiveQuestFromUI() or self.questTracker:getQuestForLevel()
					end
					questInfo = self.activeQuestInfo
				else
					-- Quest is finished (or none active): resolve the latest quest for current level.
					self.activeQuestInfo = nil
					questInfo = self.questTracker:getQuestForLevel()
					if questInfo then
						local questKey = questInfo.nameQuest .. "_" .. tostring(questInfo.id)
						if self.lastQuestKey and self.lastQuestKey ~= questKey then
							self.movement:stopTween()
						end
						self.lastQuestKey = questKey

						local character = self.localPlayer.Character
						local hrp = character and character:FindFirstChild("HumanoidRootPart")
						local npcCFrame = self.questTracker:findQuestNpcCFrame(questInfo.nameQuest)

						local distToNpc = (hrp and npcCFrame) and (hrp.Position - npcCFrame.Position).Magnitude or math.huge
						if hrp and npcCFrame and distToNpc > NPC_INTERACT_DISTANCE then
							self:setStatus("Going to NPC: " .. questInfo.nameQuest)
							self.movement:tryPortalWarp(npcCFrame.Position)
							self.movement:tweenTo(npcCFrame * CFrame.new(0, 3, 0))
							task.wait(LOOP_INTERVAL)
							continue
						end

						if not npcCFrame then
							self:setStatus("Missing NPC data: " .. questInfo.nameQuest)
							task.wait(1)
							continue
						end

						-- Snap right onto the NPC and stop moving before invoking StartQuest.
						if hrp then
							self.movement:stopTween()
							hrp.CFrame = npcCFrame * CFrame.new(0, 3, 0)
							task.wait(0.2)
						end

						self:setStatus("Taking Quest: " .. questInfo.mob .. " (" .. questInfo.nameQuest .. " #" .. tostring(questInfo.id) .. ")")
						local okStart, startRes = self.questTracker:startQuest(questInfo)
						task.wait(0.5)
						if self.questTracker:isQuestFrameVisible() then
							self.activeQuestInfo = questInfo
						else
							-- Server rejected StartQuest: log exact distance & response, back off before retrying.
							if self.console then
								self.console:warn(string.format(
									"StartQuest failed (%s #%s) | dist=%.1f | ok=%s | res=%s",
									tostring(questInfo.nameQuest),
									tostring(questInfo.id),
									distToNpc,
									tostring(okStart),
									tostring(startRes)
								))
							end
							task.wait(1)
						end
					end
				end

				targetName = questInfo and questInfo.mob or nil
			end

			local target = self:findNearestEnemy(targetName)
			if target then
				local targetHrp = target:FindFirstChild("HumanoidRootPart")
				if targetHrp then
					if self.currentTarget ~= target then
						self.currentTarget = target
						self.bringAnchorCFrame = targetHrp.CFrame
					end
					self:setStatus("Farming: " .. target.Name)
					local hoverCFrame = targetHrp.CFrame * CFrame.new(0, self.config.height or DEFAULT_FARM_HEIGHT, 0)
					self:ensureHaki()
					self:equipMelee()
					self.movement:tweenTo(hoverCFrame)
					self:bringMobs(target)
				end
			elseif questInfo then
				self.currentTarget = nil
				self.bringAnchorCFrame = nil
				self:setStatus("Searching: " .. questInfo.mob)
				local character = self.localPlayer.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local spawnCFrame = self.questTracker:findEnemySpawnCFrame(questInfo.mob, false)
				if spawnCFrame then
					if hrp and (hrp.Position - spawnCFrame.Position).Magnitude < 45 then
						spawnCFrame = self.questTracker:findEnemySpawnCFrame(questInfo.mob, true)
					end
					self.movement:tryPortalWarp(spawnCFrame.Position)
					self.movement:tweenTo(spawnCFrame * CFrame.new(0, self.config.height or DEFAULT_FARM_HEIGHT, 0))
				else
					self.movement:stopTween()
				end
			else
				self.statusText = "Idle"
				self.movement:stopTween()
			end

			task.wait(LOOP_INTERVAL)
		end
	end)
end

---Stop the Kaitun loop.
function KaitunController:stop()
	self.running = false
	self.movement:stop()
	self.statusText = "Paused"
end

-- KaitunHUD for lightweight status dashboard and quick controls.
local KaitunHUD = {}
KaitunHUD.__index = KaitunHUD

local HUD_TOGGLE_KEY = Enum.KeyCode.RightShift
local COLOR_BG = Color3.fromRGB(18, 20, 26)
local COLOR_CARD = Color3.fromRGB(28, 31, 40)
local COLOR_ON = Color3.fromRGB(46, 160, 67)
local COLOR_OFF = Color3.fromRGB(60, 65, 80)
local COLOR_DANGER = Color3.fromRGB(190, 56, 56)
local COLOR_TEXT = Color3.fromRGB(238, 240, 245)
local COLOR_ACCENT = Color3.fromRGB(125, 196, 255)

---Safely mount a ScreenGui to gethui, CoreGui, or PlayerGui with pcall fallback.
---@param screenGui ScreenGui
local function mountGui(screenGui)
	local candidates = {}

	if gethui then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			table.insert(candidates, hui)
		end
	end

	table.insert(candidates, coreGui)

	local playerGui = playersService.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		or playersService.LocalPlayer:WaitForChild("PlayerGui")
	table.insert(candidates, playerGui)

	for _, parent in ipairs(candidates) do
		local ok = pcall(function()
			screenGui.Parent = parent
		end)
		if ok and screenGui.Parent == parent then
			return
		end
	end
end

---Add rounded corners to a GuiObject.
---@param target GuiObject
---@param radius number
local function applyCorner(target, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = target
end

---Create a new KaitunHUD instance.
---@param maid table
---@param config table
---@param questTracker table
---@param kaitun table
---@param onDetach function
---@return table
function KaitunHUD.new(maid, config, questTracker, kaitun, onDetach)
	local self = setmetatable({}, KaitunHUD)
	self.maid = maid
	self.config = config
	self.questTracker = questTracker
	self.kaitun = kaitun
	self.onDetach = onDetach
	self.screenGui = nil
	return self
end

---Build and mount the Kaitun status HUD.
function KaitunHUD:build()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "KaitunHUD"
	screenGui.AutoLocalize = false
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	mountGui(screenGui)
	self.screenGui = screenGui
	self.maid:GiveTask(screenGui)

	local mainFrame = Instance.new("Frame")
	mainFrame.Size = UDim2.new(0, 290, 0, 240)
	mainFrame.Position = UDim2.new(0, 24, 0, 24)
	mainFrame.BackgroundColor3 = COLOR_BG
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = screenGui
	applyCorner(mainFrame, 8)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 32)
	header.BackgroundColor3 = COLOR_CARD
	header.TextColor3 = COLOR_TEXT
	header.Font = Enum.Font.GothamBold
	header.TextSize = 14
	header.Text = "Kaitun Auto v18  [RightShift]"
	header.Parent = mainFrame
	applyCorner(header, 8)

	local body = Instance.new("Frame")
	body.Size = UDim2.new(1, -20, 1, -44)
	body.Position = UDim2.new(0, 10, 0, 38)
	body.BackgroundTransparency = 1
	body.Parent = mainFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body

	local function makeInfoRow(initialText, textColor)
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 24)
		lbl.BackgroundColor3 = COLOR_CARD
		lbl.TextColor3 = textColor or COLOR_TEXT
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 12
		lbl.Text = initialText
		lbl.Parent = body
		applyCorner(lbl, 5)
		return lbl
	end

	local statsRow = makeInfoRow("Sea 1 | Lv. 1 | Beli: 0", COLOR_TEXT)
	local meleeRow = makeInfoRow("Melee: Scanning...", COLOR_ACCENT)
	local statusRow = makeInfoRow("Status: Initializing...", COLOR_ACCENT)

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.new(1, 0, 0, 30)
	toggleBtn.BackgroundColor3 = self.config.enabled and COLOR_ON or COLOR_OFF
	toggleBtn.TextColor3 = COLOR_TEXT
	toggleBtn.Font = Enum.Font.GothamBold
	toggleBtn.TextSize = 13
	toggleBtn.Text = self.config.enabled and "Kaitun: RUNNING" or "Kaitun: PAUSED"
	toggleBtn.Parent = body
	applyCorner(toggleBtn, 6)

	self.maid:GiveTask(toggleBtn.MouseButton1Click:Connect(function()
		self.config.enabled = not self.config.enabled
		toggleBtn.BackgroundColor3 = self.config.enabled and COLOR_ON or COLOR_OFF
		toggleBtn.Text = self.config.enabled and "Kaitun: RUNNING" or "Kaitun: PAUSED"
		if self.config.enabled then
			self.kaitun:start()
		else
			self.kaitun:stop()
		end
	end))

	local detachBtn = Instance.new("TextButton")
	detachBtn.Size = UDim2.new(1, 0, 0, 28)
	detachBtn.BackgroundColor3 = COLOR_DANGER
	detachBtn.TextColor3 = COLOR_TEXT
	detachBtn.Font = Enum.Font.GothamBold
	detachBtn.TextSize = 12
	detachBtn.Text = "Unload / Detach"
	detachBtn.Parent = body
	applyCorner(detachBtn, 6)

	self.maid:GiveTask(detachBtn.MouseButton1Click:Connect(function()
		if self.onDetach then
			self.onDetach()
		end
	end))

	local lastUpdate = 0
	self.maid:GiveTask(runService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastUpdate < 0.25 or not screenGui.Parent then
			return
		end
		lastUpdate = now
		statsRow.Text = string.format(
			"Sea %d | Lv. %d | Beli: %d",
			getCurrentSea(),
			self.questTracker:getLevel(),
			self.questTracker:getBeli()
		)
		meleeRow.Text = "Melee: " .. tostring(self.kaitun.meleeStatusText)
		statusRow.Text = "Status: " .. tostring(self.kaitun.statusText)
	end))

	self.maid:GiveTask(userInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == HUD_TOGGLE_KEY and self.screenGui then
			self.screenGui.Enabled = not self.screenGui.Enabled
		end
	end))
end

-- State.
local KaitunHub = {}
local hubMaid = Maid.new()
local movementController = nil
local questTracker = nil
local fastAttackController = nil
local kaitunController = nil
local hudController = nil
local consoleController = nil

---Detach and clean up all active loops and connections.
function KaitunHub.detach()
	if kaitunController then
		kaitunController:stop()
		kaitunController = nil
	end
	if movementController then
		movementController:stop()
		movementController = nil
	end
	questTracker = nil
	fastAttackController = nil
	hudController = nil
	consoleController = nil
	hubMaid:DoCleaning()
end

---Automatically select Pirates or Marines if on the ChooseTeam screen.
---@param teamName string
local function ensureTeamSelected(teamName)
	local localPlayer = playersService.LocalPlayer
	if localPlayer.Team ~= nil and localPlayer.Character then
		return
	end

	local targetTeam = (teamName == "Marines") and "Marines" or "Pirates"
	local commRemote = getCommRemote()

	for _ = 1, 10 do
		if localPlayer.Team ~= nil and localPlayer.Character then
			return
		end

		if commRemote then
			pcall(function()
				commRemote:InvokeServer("SetTeam", targetTeam)
			end)
		end

		-- Fallback: fire ChooseTeam UI button connections if still visible.
		pcall(function()
			local mainGui = localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("Main")
			local chooseTeam = mainGui and mainGui:FindFirstChild("ChooseTeam")
			if chooseTeam and chooseTeam.Visible then
				local btn = chooseTeam.Container[targetTeam].Frame.TextButton
				if firesignal then
					firesignal(btn.Activated)
				elseif getconnections then
					for _, conn in ipairs(getconnections(btn.Activated)) do
						if conn.Function then
							conn.Function()
						end
					end
				end
			end
		end)

		task.wait(0.5)
	end
end

---Apply lightweight Boost FPS settings and suppress newly spawned particles.
---@param maid table
local function applyBoostFps(maid)
	pcall(function()
		lightingService.GlobalShadows = false
		lightingService.FogEnd = 9000000000
		if sethiddenproperty then
			sethiddenproperty(lightingService, "Technology", 2)
		end
		for _, effect in ipairs(lightingService:GetChildren()) do
			if effect:IsA("PostEffect") then
				effect.Enabled = false
			end
		end
	end)

	pcall(function()
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			terrain.WaterWaveSize = 0
			terrain.WaterWaveSpeed = 0
			terrain.WaterReflectance = 0
			terrain.WaterTransparency = 0
		end
	end)

	local function stripEffect(obj)
		if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
			if obj.Parent and obj.Parent.Name ~= "RelicFire" then
				obj.Enabled = false
			end
		elseif obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
			obj.Enabled = false
		end
	end

	task.spawn(function()
		for _, desc in ipairs(workspace:GetDescendants()) do
			stripEffect(desc)
		end
	end)

	maid:GiveTask(workspace.DescendantAdded:Connect(stripEffect))
end

---Initialize all Kaitun modules.
local function initializeScript()
	if shared.KaitunHub then
		shared.KaitunHub.detach()
	end

	shared.KaitunHub = KaitunHub

	consoleController = ConsoleUI.new(hubMaid)
	consoleController:build()
	consoleController:info("Kaitun Auto v18 started | Sea " .. tostring(getCurrentSea()) .. " | PlaceId " .. tostring(game.PlaceId))

	if DEFAULT_CONFIG.boostFps then
		applyBoostFps(hubMaid)
		consoleController:info("Boost FPS applied")
	end

	ensureTeamSelected(DEFAULT_CONFIG.team)

	-- Prevent AFK kick during long Kaitun sessions.
	hubMaid:GiveTask(playersService.LocalPlayer.Idled:Connect(function()
		virtualUser:CaptureController()
		virtualUser:ClickButton2(Vector2.new(0, 0))
	end))

	movementController = Movement.new(hubMaid)
	movementController.tweenSpeed = DEFAULT_CONFIG.tweenSpeed
	movementController:start()

	questTracker = QuestTracker.new()
	fastAttackController = FastAttack.new(hubMaid, DEFAULT_CONFIG)
	fastAttackController.console = consoleController
	consoleController:info(string.format(
		"Remotes | RegisterAttack=%s | RegisterHit=%s",
		tostring(fastAttackController.registerAttack ~= nil),
		tostring(fastAttackController.registerHit ~= nil)
	))
	fastAttackController:start()

	kaitunController = KaitunController.new(hubMaid, movementController, questTracker, DEFAULT_CONFIG)
	kaitunController.console = consoleController
	if DEFAULT_CONFIG.enabled then
		kaitunController:start()
	end

	hudController = KaitunHUD.new(hubMaid, DEFAULT_CONFIG, questTracker, kaitunController, KaitunHub.detach)
	hudController:build()
end

---This is called when initialization errors.
---@param errorMessage string
local function onInitializeError(errorMessage)
	if consoleController then
		consoleController:error(tostring(errorMessage))
	end
	warn("Failed to initialize KaitunHub.")
	warn(errorMessage)
	warn(debug.traceback())
	KaitunHub.detach()
end

-- Safely initialize the script and handle errors.
xpcall(initializeScript, onInitializeError)
