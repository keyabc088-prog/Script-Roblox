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
local DEFAULT_TWEEN_SPEED = 300
local MAX_DESYNC_DISTANCE = 150
local BODY_CLIP_NAME = "BodyClip"
local DEFAULT_FARM_RANGE = 500
local DEFAULT_FARM_HEIGHT = 25
local DEFAULT_BRING_RANGE = 250
local DEFAULT_BRING_COUNT = 4
local DEFAULT_ATTACK_RANGE = 65
local DEFAULT_ATTACK_DELAY = 0.05
local LOOP_INTERVAL = 0.1
local NPC_INTERACT_DISTANCE = 15
local PORTAL_MIN_SAVINGS = 1000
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

local WEAPON_TYPES = { "Melee", "Sword", "Blox Fruit" }
local STAT_TYPES = { "Melee", "Defense", "Sword", "Gun", "Demon Fruit" }
local MELEE_STYLES = {
	{ label = "Black Leg", npcName = "Dark Step Teacher", args = { "BuyBlackLeg" } },
	{ label = "Electro", npcName = "Mad Scientist", args = { "BuyElectro" } },
	{ label = "Water Kung Fu", npcName = "Water Kung-fu Teacher", args = { "BuyFishmanKarate" } },
	{ label = "Dragon Claw", npcName = "Sabi", args = { "BlackbeardReward", "DragonClaw", "2" } },
	{ label = "Superhuman", npcName = "Martial Arts Master", args = { "BuySuperhuman" } },
	{ label = "Death Step", npcName = "Phoeyu, the Reformed", args = { "BuyDeathStep" } },
	{ label = "Sharkman Karate", npcName = "Sharkman Teacher", args = { "BuySharkmanKarate" } },
	{ label = "Electric Claw", npcName = "Previous Hero", args = { "BuyElectricClaw" } },
	{ label = "Dragon Talon", npcName = "Uzoth", args = { "BuyDragonTalon" } },
	{ label = "Godhuman", npcName = "Ancient Monk", args = { "BuyGodhuman" } },
	{ label = "Sanguine Art", npcName = "Shafi", args = { "BuySanguineArt" } }
}

local DEFAULT_CONFIG = {
	enabled = true,
	autoQuest = true,
	autoHaki = true,
	autoStats = false,
	statType = "Melee",
	bringMob = true,
	bringMobRange = DEFAULT_BRING_RANGE,
	bringMobCount = DEFAULT_BRING_COUNT,
	fastAttack = true,
	attackRange = DEFAULT_ATTACK_RANGE,
	attackDelay = DEFAULT_ATTACK_DELAY,
	range = DEFAULT_FARM_RANGE,
	height = DEFAULT_FARM_HEIGHT,
	tweenSpeed = DEFAULT_TWEEN_SPEED,
	weaponType = "Melee",
	weaponName = nil,
	targetName = nil
}

-- Services.
local playersService = game:GetService("Players")
local coreGui = game:GetService("CoreGui")
local replicatedStorage = game:GetService("ReplicatedStorage")
local runService = game:GetService("RunService")
local tweenService = game:GetService("TweenService")
local userInputService = game:GetService("UserInputService")
local virtualUser = game:GetService("VirtualUser")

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

-- Movement controller for NoClip, BodyClip, and HRP tween sync.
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
end

---Start the Heartbeat/Stepped loops for noclip, BodyClip, and HRP sync.
function Movement:start()
	local character = self.localPlayer.Character
	if character then
		self:cacheCharacterParts(character)
	end

	-- Re-cache parts whenever the character respawns.
	self.maid:GiveTask(self.localPlayer.CharacterAdded:Connect(function(newCharacter)
		self:stopTween()
		self:cacheCharacterParts(newCharacter)
	end))

	-- Apply noclip on Stepped before physics simulation.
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

	-- Sync HRP to tween proxy and zero out linear/angular velocity.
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

		-- Cancel tween if character desynced too far from proxy.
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
	local remotesFolder = replicatedStorage:FindFirstChild("Remotes")
	local commRemote = remotesFolder and remotesFolder:FindFirstChild("CommF_")
	if not (hrp and commRemote) then
		return false
	end

	local portals = nil
	if SEA_1_PLACE_IDS[game.PlaceId] then
		portals = PORTAL_ENTRANCES.sea1
	elseif SEA_2_PLACE_IDS[game.PlaceId] then
		portals = PORTAL_ENTRANCES.sea2
	elseif SEA_3_PLACE_IDS[game.PlaceId] then
		portals = PORTAL_ENTRANCES.sea3
	end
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

	if self.activeTween then
		self.activeTween:Cancel()
	end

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

---Create a new QuestTracker instance.
---@return table
function QuestTracker.new()
	local self = setmetatable({}, QuestTracker)
	self.localPlayer = playersService.LocalPlayer
	self.questsData = nil
	self.guideData = nil
	self.commRemote = nil
	self.lastQuestCheck = 0
	self.cachedQuest = nil
	self.spawnCycleIndex = 0
	self.lastSpawnMob = nil
	self:loadDependencies()
	return self
end

---Load ReplicatedStorage.Quests, GuideModule, and CommF_ remote.
function QuestTracker:loadDependencies()
	local questsModule = replicatedStorage:FindFirstChild("Quests")
	if questsModule then
		self.questsData = safeRequire(questsModule)
	end

	local guideModule = replicatedStorage:FindFirstChild("GuideModule")
	if guideModule then
		self.guideData = safeRequire(guideModule)
	end

	local remotesFolder = replicatedStorage:FindFirstChild("Remotes")
	if remotesFolder then
		self.commRemote = remotesFolder:FindFirstChild("CommF_")
	end
end

---Return the player's current level.
---@return number
function QuestTracker:getLevel()
	local dataFolder = self.localPlayer:FindFirstChild("Data")
	local levelValue = dataFolder and dataFolder:FindFirstChild("Level")
	return (levelValue and levelValue.Value) or 1
end

---Resolve the optimal non-boss quest for the current level and sea.
---@return table?
function QuestTracker:getQuestForLevel()
	local level = self:getLevel()

	-- Sea cap overrides so players do not get quests from higher seas.
	if level >= 700 and SEA_1_PLACE_IDS[game.PlaceId] then
		return {
			mob = "Galley Captain",
			nameQuest = "FountainQuest",
			id = 2
		}
	end

	if level >= 1500 and SEA_2_PLACE_IDS[game.PlaceId] then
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
		if table.find(QUEST_BLACKLIST, questName) then
			continue
		end
		if type(questList) ~= "table" then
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

			-- Skip single-kill boss quests (count <= 1).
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

---Check whether the Quest UI is visible and matches the target mob.
---@param mobName string
---@return boolean
function QuestTracker:hasActiveQuest(mobName)
	local playerGui = self.localPlayer:FindFirstChild("PlayerGui")
	local mainGui = playerGui and playerGui:FindFirstChild("Main")
	local questFrame = mainGui and mainGui:FindFirstChild("Quest")
	if not (questFrame and questFrame.Visible) then
		return false
	end

	local container = questFrame:FindFirstChild("Container")
	local titleLabel = container and container:FindFirstChild("QuestTitle") and container.QuestTitle:FindFirstChild("Title")
	if not (titleLabel and type(titleLabel.Text) == "string") then
		return true
	end

	return string.find(titleLabel.Text, mobName, 1, true) ~= nil
end

---Check whether any quest is currently visible in the Quest UI.
---@return boolean
function QuestTracker:isQuestFrameVisible()
	local playerGui = self.localPlayer:FindFirstChild("PlayerGui")
	local mainGui = playerGui and playerGui:FindFirstChild("Main")
	local questFrame = mainGui and mainGui:FindFirstChild("Quest")
	return questFrame ~= nil and questFrame.Visible == true
end

---Abandon the currently active quest via CommF_ remote.
function QuestTracker:abandonQuest()
	if not self.commRemote then
		return
	end
	pcall(function()
		self.commRemote:InvokeServer("AbandonQuest")
	end)
end

---Start the given quest via CommF_ remote.
---@param questInfo table
function QuestTracker:startQuest(questInfo)
	if not (self.commRemote and questInfo) then
		return
	end
	pcall(function()
		self.commRemote:InvokeServer("StartQuest", questInfo.nameQuest, questInfo.id)
	end)
end

---Find the Quest Giver NPC CFrame from GuideModule.Data.NPCList.
---@param questName string
---@return CFrame?
function QuestTracker:findQuestNpcCFrame(questName)
	if not (self.guideData and self.guideData.Data and self.guideData.Data.NPCList) then
		return nil
	end

	for npcKey, npcInfo in pairs(self.guideData.Data.NPCList) do
		if type(npcInfo) == "table" and npcInfo.InternalQuestName == questName then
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
	"HumanoidRootPart",
	"Head",
	"UpperTorso",
	"LowerTorso",
	"RightUpperArm",
	"LeftUpperArm"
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
	self.lastAttackTime = 0
	self.lastRemoteRetry = 0
	self:loadRemotes()
	return self
end

---Start an independent Heartbeat loop so FastAttack is not throttled by the farm loop.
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

---Collect all alive enemies within attackRange for an AOE hit payload.
---@param origin Position
---@return table
function FastAttack:collectHits(origin)
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	local hits = {}
	if not enemiesFolder then
		return hits
	end

	local maxRange = self.config.attackRange or DEFAULT_ATTACK_RANGE
	for _, enemy in ipairs(enemiesFolder:GetChildren()) do
		local enemyHrp = enemy:FindFirstChild("HumanoidRootPart")
		local enemyHumanoid = enemy:FindFirstChildOfClass("Humanoid")
		if not (enemyHrp and enemyHumanoid and enemyHumanoid.Health > 0) then
			continue
		end

		if (enemyHrp.Position - origin).Magnitude <= maxRange then
			local hitPart = self:getHitPart(enemy)
			if hitPart then
				table.insert(hits, { enemy, hitPart })
			end
		end
	end

	return hits
end

---Execute a fast AOE attack via Net remotes, falling back to VirtualUser click.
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

	-- Require an equipped Tool before firing combat remotes.
	if not character:FindFirstChildOfClass("Tool") then
		return
	end

	-- Retry resolving remotes periodically if Net loaded after script startup.
	if self.config.fastAttack and (not self.registerAttack or not self.registerHit) then
		if now - self.lastRemoteRetry >= 2 then
			self.lastRemoteRetry = now
			self:loadRemotes()
		end
	end

	if self.config.fastAttack and self.registerAttack and self.registerHit then
		local hits = self:collectHits(hrp.Position)
		if #hits == 0 then
			return
		end

		local primaryHit = table.remove(hits, 1)
		pcall(function()
			self.registerAttack:FireServer(0)
			self.registerHit:FireServer(primaryHit[2], hits)
		end)
		return
	end

	virtualUser:CaptureController()
	virtualUser:Button1Down(Vector2.new(0, 0))
	virtualUser:Button1Up(Vector2.new(0, 0))
end

-- Farm controller for targeting, questing, equipping, and attacking.
local Farm = {}
Farm.__index = Farm

---Create a new Farm controller.
---@param maid table
---@param movement table
---@param questTracker table
---@param fastAttack table
---@param config table
---@return table
function Farm.new(maid, movement, questTracker, fastAttack, config)
	local self = setmetatable({}, Farm)
	self.maid = maid
	self.movement = movement
	self.questTracker = questTracker
	self.fastAttack = fastAttack
	self.config = config or {}
	self.localPlayer = playersService.LocalPlayer
	self.running = false
	self.lastQuestKey = nil
	self.lastHakiCheck = 0
	self.lastStatsCheck = 0
	self.statusText = "Idle"
	return self
end

---Allocate available stat points to the configured stat category.
function Farm:allocateStats()
	if not self.config.autoStats then
		return
	end

	local now = os.clock()
	if now - self.lastStatsCheck < 1.5 then
		return
	end
	self.lastStatsCheck = now

	local dataFolder = self.localPlayer:FindFirstChild("Data")
	local pointsValue = dataFolder and dataFolder:FindFirstChild("Points")
	local availablePoints = pointsValue and pointsValue.Value or 0
	if availablePoints <= 0 then
		return
	end

	local remotesFolder = replicatedStorage:FindFirstChild("Remotes")
	local commRemote = remotesFolder and remotesFolder:FindFirstChild("CommF_")
	if commRemote then
		pcall(function()
			commRemote:InvokeServer("AddPoint", self.config.statType or "Melee", availablePoints)
		end)
	end
end

---Enable Buso Haki if missing on the character.
function Farm:ensureHaki()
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

	local remotesFolder = replicatedStorage:FindFirstChild("Remotes")
	local commRemote = remotesFolder and remotesFolder:FindFirstChild("CommF_")
	if commRemote then
		pcall(function()
			commRemote:InvokeServer("Buso")
		end)
	end
end

---Equip the configured weapon by name or ToolTip (Melee / Sword / Blox Fruit).
function Farm:equipWeapon()
	local character = self.localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = self.localPlayer:FindFirstChild("Backpack")
	if not (humanoid and backpack) then
		return
	end

	local weaponName = self.config.weaponName
	local weaponType = self.config.weaponType
	local equippedTool = character:FindFirstChildOfClass("Tool")

	if weaponName and equippedTool and equippedTool.Name == weaponName then
		return
	end
	if not weaponName and weaponType and equippedTool and equippedTool.ToolTip == weaponType then
		return
	end

	local tool = weaponName and backpack:FindFirstChild(weaponName)
	if not tool and weaponType then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") and item.ToolTip == weaponType then
				tool = item
				break
			end
		end
	end

	if not tool then
		for _, item in ipairs(backpack:GetChildren()) do
			if item:IsA("Tool") then
				tool = item
				break
			end
		end
	end

	if tool then
		humanoid:EquipTool(tool)
	end
end

---Find the closest alive enemy in workspace.Enemies within range.
---@param overrideTargetName string?
---@return Model?
function Farm:findNearestEnemy(overrideTargetName)
	local enemiesFolder = workspace:FindFirstChild("Enemies")
	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not (enemiesFolder and hrp) then
		return nil
	end

	local maxRange = self.config.range or DEFAULT_FARM_RANGE
	local targetName = overrideTargetName or self.config.targetName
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

---Bring nearby same-name enemies to the target mob's anchor CFrame.
---@param target Model
function Farm:bringMobs(target)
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

	-- Only bring mobs when the player is close enough to maintain network ownership.
	if (hrp.Position - targetHrp.Position).Magnitude > 60 then
		return
	end

	local anchorCFrame = targetHrp.CFrame
	local maxRange = self.config.bringMobRange or DEFAULT_BRING_RANGE
	local maxCount = self.config.bringMobCount or DEFAULT_BRING_COUNT
	local grouped = 1

	for _, enemy in ipairs(enemiesFolder:GetChildren()) do
		if grouped >= maxCount then
			break
		end
		if enemy == target or enemy.Name ~= target.Name or enemy:FindFirstChild("Ignored") then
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
			enemyHrp.CFrame = anchorCFrame * CFrame.new(0, math.random(0, 2), math.random(0, 2))
			grouped += 1
		end
	end
end

---Trigger FastAttack or fallback click.
function Farm:attack()
	if self.fastAttack then
		self.fastAttack:perform()
		return
	end
	virtualUser:CaptureController()
	virtualUser:Button1Down(Vector2.new(0, 0))
	virtualUser:Button1Up(Vector2.new(0, 0))
end

---Start the auto farm loop.
function Farm:start()
	if self.running then
		return
	end

	self.running = true
	self.movement.isFarming = true

	task.spawn(function()
		while self.running do
			self:allocateStats()
			local targetName = self.config.targetName
			local questInfo = nil

			if self.config.autoQuest and self.questTracker then
				questInfo = self.questTracker:getQuestForLevel()
				if questInfo then
					targetName = questInfo.mob
					local questKey = questInfo.nameQuest .. "_" .. tostring(questInfo.id)

					-- Reset tween when leveling up into a new quest/island bracket.
					if self.lastQuestKey and self.lastQuestKey ~= questKey then
						self.movement:stopTween()
					end
					self.lastQuestKey = questKey

					if not self.questTracker:hasActiveQuest(questInfo.mob) then
						-- Abandon mismatched/outdated quest before accepting the new one.
						if self.questTracker:isQuestFrameVisible() then
							self.questTracker:abandonQuest()
							task.wait(0.25)
						end

						local character = self.localPlayer.Character
						local hrp = character and character:FindFirstChild("HumanoidRootPart")
						local npcCFrame = self.questTracker:findQuestNpcCFrame(questInfo.nameQuest)

						if hrp and npcCFrame and (hrp.Position - npcCFrame.Position).Magnitude > NPC_INTERACT_DISTANCE then
							self.statusText = "Lv." .. tostring(self.questTracker:getLevel()) .. " | Going to NPC"
							self.movement:tryPortalWarp(npcCFrame.Position)
							self.movement:tweenTo(npcCFrame * CFrame.new(0, 5, 0))
							task.wait(LOOP_INTERVAL)
							continue
						end

						self.statusText = "Lv." .. tostring(self.questTracker:getLevel()) .. " | Taking Quest"
						self.questTracker:startQuest(questInfo)
						task.wait(0.35)
					end
				end
			end

			local target = self:findNearestEnemy(targetName)
			if target then
				local targetHrp = target:FindFirstChild("HumanoidRootPart")
				if targetHrp then
					self.statusText = "Farming: " .. target.Name
					local height = self.config.height or DEFAULT_FARM_HEIGHT
					local hoverCFrame = targetHrp.CFrame * CFrame.new(0, height, 0)
					self:ensureHaki()
					self:equipWeapon()
					self.movement:tweenTo(hoverCFrame)
					self:bringMobs(target)
					self:attack()
				end
			elseif questInfo and self.questTracker then
				-- Rotate through the mob's spawn points on the island when no enemy is loaded nearby.
				self.statusText = "Searching: " .. questInfo.mob
				local character = self.localPlayer.Character
				local hrp = character and character:FindFirstChild("HumanoidRootPart")
				local spawnCFrame = self.questTracker:findEnemySpawnCFrame(questInfo.mob, false)
				if spawnCFrame then
					if hrp and (hrp.Position - spawnCFrame.Position).Magnitude < 45 then
						spawnCFrame = self.questTracker:findEnemySpawnCFrame(questInfo.mob, true)
					end
					self.movement:tryPortalWarp(spawnCFrame.Position)
					local height = self.config.height or DEFAULT_FARM_HEIGHT
					self.movement:tweenTo(spawnCFrame * CFrame.new(0, height, 0))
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

---Stop the auto farm loop and reset movement.
function Farm:stop()
	self.running = false
	self.movement:stop()
end

-- MeleeShop controller for locating fighting style NPCs and purchasing styles.
local MeleeShop = {}
MeleeShop.__index = MeleeShop

---Create a new MeleeShop controller.
---@param movement table
---@param farm table
---@return table
function MeleeShop.new(movement, farm)
	local self = setmetatable({}, MeleeShop)
	self.movement = movement
	self.farm = farm
	self.localPlayer = playersService.LocalPlayer
	self.npcManager = nil
	self.buying = false
	return self
end

---Find a fighting style NPC instance in workspace, ReplicatedStorage, or NPCManager.
---@param npcName string
---@return Instance?
function MeleeShop:findNpc(npcName)
	local character = self.localPlayer.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return nil
	end

	local containers = {
		workspace:FindFirstChild("NPCs"),
		replicatedStorage:FindFirstChild("NPCs")
	}

	local closestNpc = nil
	local closestDistance = math.huge

	for _, container in ipairs(containers) do
		if not container then
			continue
		end
		for _, npc in ipairs(container:GetChildren()) do
			if npc.Name == npcName and npc:FindFirstChild("HumanoidRootPart") then
				local dist = (hrp.Position - npc.HumanoidRootPart.Position).Magnitude
				if dist < closestDistance then
					closestDistance = dist
					closestNpc = npc
				end
			end
		end
	end

	if closestNpc then
		return closestNpc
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

---Tween to the selected fighting style NPC and invoke the purchase remote.
---@param styleInfo table
function MeleeShop:buy(styleInfo)
	if self.buying or not styleInfo then
		return
	end

	self.buying = true
	task.spawn(function()
		local wasFarming = self.farm and self.farm.running
		if wasFarming then
			self.farm:stop()
		end

		local npc = self:findNpc(styleInfo.npcName)
		local npcHrp = npc and npc:FindFirstChild("HumanoidRootPart")
		if not npcHrp then
			if self.farm then
				self.farm.statusText = "NPC not found: " .. styleInfo.npcName
			end
			self.buying = false
			if wasFarming then
				self.farm:start()
			end
			return
		end

		self.movement.isFarming = true
		if self.farm then
			self.farm.statusText = "Buying: " .. styleInfo.label
		end

		local deadline = os.clock() + 30
		while self.buying and os.clock() < deadline do
			local character = self.localPlayer.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			if not hrp then
				break
			end

			local targetPos = npcHrp.Position
			if (hrp.Position - targetPos).Magnitude < 10 then
				local remotesFolder = replicatedStorage:FindFirstChild("Remotes")
				local commRemote = remotesFolder and remotesFolder:FindFirstChild("CommF_")
				if commRemote then
					pcall(function()
						commRemote:InvokeServer(table.unpack(styleInfo.args))
					end)
				end
				break
			end

			self.movement:tryPortalWarp(targetPos)
			self.movement:tweenTo(npcHrp.CFrame * CFrame.new(0, 4, 4))
			task.wait(0.15)
		end

		self.movement:stop()
		self.buying = false
		if self.farm then
			self.farm.statusText = "Bought: " .. styleInfo.label
			if wasFarming then
				self.farm:start()
			end
		end
	end)
end

-- Menu controller for lightweight standalone ScreenGui.
local Menu = {}
Menu.__index = Menu

local MENU_TOGGLE_KEY = Enum.KeyCode.RightShift
local COLOR_BG = Color3.fromRGB(22, 24, 30)
local COLOR_HEADER = Color3.fromRGB(30, 33, 42)
local COLOR_ON = Color3.fromRGB(46, 160, 67)
local COLOR_OFF = Color3.fromRGB(55, 60, 74)
local COLOR_DANGER = Color3.fromRGB(190, 56, 56)
local COLOR_TEXT = Color3.fromRGB(238, 240, 245)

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

---Create a new Menu instance.
---@param maid table
---@param config table
---@param movement table
---@param farm table
---@param meleeShop table
---@param onDetach function
---@return table
function Menu.new(maid, config, movement, farm, meleeShop, onDetach)
	local self = setmetatable({}, Menu)
	self.maid = maid
	self.config = config
	self.movement = movement
	self.farm = farm
	self.meleeShop = meleeShop
	self.onDetach = onDetach
	self.screenGui = nil
	return self
end

---Enable dragging a Frame by its header bar.
---@param header GuiObject
---@param frame Frame
function Menu:bindDrag(header, frame)
	local dragging = false
	local dragStart = nil
	local startPos = nil

	self.maid:GiveTask(header.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		dragging = true
		dragStart = input.Position
		startPos = frame.Position
	end))

	self.maid:GiveTask(userInputService.InputChanged:Connect(function(input)
		if not dragging or input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local delta = input.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end))

	self.maid:GiveTask(userInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))
end

---Create a toggle button inside container.
---@param parent Instance
---@param label string
---@param initialState boolean
---@param onToggle function
function Menu:addToggle(parent, label, initialState, onToggle)
	local state = initialState == true
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 32)
	button.BackgroundColor3 = state and COLOR_ON or COLOR_OFF
	button.TextColor3 = COLOR_TEXT
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 13
	button.Text = label .. ": " .. (state and "ON" or "OFF")
	button.AutoButtonColor = false
	button.Parent = parent
	applyCorner(button, 6)

	self.maid:GiveTask(button.MouseButton1Click:Connect(function()
		state = not state
		button.BackgroundColor3 = state and COLOR_ON or COLOR_OFF
		button.Text = label .. ": " .. (state and "ON" or "OFF")
		onToggle(state)
	end))
end

---Create a numeric stepper row (- / value / +) inside container.
---@param parent Instance
---@param label string
---@param initialValue number
---@param step number
---@param minValue number
---@param maxValue number
---@param onChange function
function Menu:addStepper(parent, label, initialValue, step, minValue, maxValue, onChange)
	local value = initialValue
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 30)
	row.BackgroundColor3 = COLOR_HEADER
	row.Parent = parent
	applyCorner(row, 6)

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, -76, 1, 0)
	textLabel.Position = UDim2.new(0, 10, 0, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	textLabel.TextColor3 = COLOR_TEXT
	textLabel.Font = Enum.Font.Gotham
	textLabel.TextSize = 12
	textLabel.Text = label .. ": " .. tostring(value)
	textLabel.Parent = row

	local minusBtn = Instance.new("TextButton")
	minusBtn.Size = UDim2.new(0, 28, 0, 22)
	minusBtn.Position = UDim2.new(1, -64, 0.5, -11)
	minusBtn.BackgroundColor3 = COLOR_OFF
	minusBtn.TextColor3 = COLOR_TEXT
	minusBtn.Font = Enum.Font.GothamBold
	minusBtn.TextSize = 14
	minusBtn.Text = "-"
	minusBtn.Parent = row
	applyCorner(minusBtn, 4)

	local plusBtn = Instance.new("TextButton")
	plusBtn.Size = UDim2.new(0, 28, 0, 22)
	plusBtn.Position = UDim2.new(1, -32, 0.5, -11)
	plusBtn.BackgroundColor3 = COLOR_OFF
	plusBtn.TextColor3 = COLOR_TEXT
	plusBtn.Font = Enum.Font.GothamBold
	plusBtn.TextSize = 14
	plusBtn.Text = "+"
	plusBtn.Parent = row
	applyCorner(plusBtn, 4)

	local function updateValue(delta)
		value = math.clamp(value + delta, minValue, maxValue)
		textLabel.Text = label .. ": " .. tostring(value)
		onChange(value)
	end

	self.maid:GiveTask(minusBtn.MouseButton1Click:Connect(function()
		updateValue(-step)
	end))
	self.maid:GiveTask(plusBtn.MouseButton1Click:Connect(function()
		updateValue(step)
	end))
end

---Build and mount the ScreenGui.
function Menu:build()
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "FarmRewriteUI"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	mountGui(screenGui)
	self.screenGui = screenGui
	self.maid:GiveTask(screenGui)

	local mainFrame = Instance.new("Frame")
	mainFrame.Size = UDim2.new(0, 250, 0, 560)
	mainFrame.Position = UDim2.new(0, 24, 0.5, -280)
	mainFrame.BackgroundColor3 = COLOR_BG
	mainFrame.BorderSizePixel = 0
	mainFrame.Parent = screenGui
	applyCorner(mainFrame, 8)

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 34)
	header.BackgroundColor3 = COLOR_HEADER
	header.BorderSizePixel = 0
	header.Parent = mainFrame
	applyCorner(header, 8)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 1, 0)
	title.Position = UDim2.new(0, 10, 0, 0)
	title.BackgroundTransparency = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = COLOR_TEXT
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.Text = "FarmHub  [RightShift]"
	title.Parent = header

	self:bindDrag(header, mainFrame)

	local body = Instance.new("Frame")
	body.Size = UDim2.new(1, -20, 1, -46)
	body.Position = UDim2.new(0, 10, 0, 42)
	body.BackgroundTransparency = 1
	body.Parent = mainFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Size = UDim2.new(1, 0, 0, 24)
	statusLabel.BackgroundColor3 = COLOR_HEADER
	statusLabel.TextColor3 = Color3.fromRGB(160, 210, 255)
	statusLabel.Font = Enum.Font.Gotham
	statusLabel.TextSize = 12
	statusLabel.Text = "Status: Idle"
	statusLabel.Parent = body
	applyCorner(statusLabel, 6)

	self.maid:GiveTask(runService.Heartbeat:Connect(function()
		if self.farm and statusLabel.Parent then
			statusLabel.Text = "Status: " .. tostring(self.farm.statusText or "Idle")
		end
	end))

	self:addToggle(body, "Auto Farm", self.config.enabled, function(state)
		self.config.enabled = state
		if state then
			self.farm:start()
		else
			self.farm:stop()
			self.farm.statusText = "Paused"
		end
	end)

	self:addToggle(body, "Auto Quest", self.config.autoQuest, function(state)
		self.config.autoQuest = state
	end)

	self:addToggle(body, "Auto Haki", self.config.autoHaki, function(state)
		self.config.autoHaki = state
	end)

	self:addToggle(body, "Bring Mob", self.config.bringMob, function(state)
		self.config.bringMob = state
	end)

	self:addToggle(body, "Fast Attack", self.config.fastAttack, function(state)
		self.config.fastAttack = state
	end)

	local weaponIndex = table.find(WEAPON_TYPES, self.config.weaponType) or 1
	local weaponBtn = Instance.new("TextButton")
	weaponBtn.Size = UDim2.new(1, 0, 0, 30)
	weaponBtn.BackgroundColor3 = COLOR_HEADER
	weaponBtn.TextColor3 = COLOR_TEXT
	weaponBtn.Font = Enum.Font.GothamMedium
	weaponBtn.TextSize = 13
	weaponBtn.Text = "Weapon: " .. WEAPON_TYPES[weaponIndex]
	weaponBtn.Parent = body
	applyCorner(weaponBtn, 6)

	self.maid:GiveTask(weaponBtn.MouseButton1Click:Connect(function()
		weaponIndex = (weaponIndex % #WEAPON_TYPES) + 1
		self.config.weaponType = WEAPON_TYPES[weaponIndex]
		weaponBtn.Text = "Weapon: " .. WEAPON_TYPES[weaponIndex]
	end))

	self:addToggle(body, "Auto Stats", self.config.autoStats, function(state)
		self.config.autoStats = state
	end)

	local statIndex = table.find(STAT_TYPES, self.config.statType) or 1
	local statBtn = Instance.new("TextButton")
	statBtn.Size = UDim2.new(1, 0, 0, 30)
	statBtn.BackgroundColor3 = COLOR_HEADER
	statBtn.TextColor3 = COLOR_TEXT
	statBtn.Font = Enum.Font.GothamMedium
	statBtn.TextSize = 13
	statBtn.Text = "Stat: " .. STAT_TYPES[statIndex]
	statBtn.Parent = body
	applyCorner(statBtn, 6)

	self.maid:GiveTask(statBtn.MouseButton1Click:Connect(function()
		statIndex = (statIndex % #STAT_TYPES) + 1
		self.config.statType = STAT_TYPES[statIndex]
		statBtn.Text = "Stat: " .. STAT_TYPES[statIndex]
	end))

	local meleeIndex = 1
	local meleeBtn = Instance.new("TextButton")
	meleeBtn.Size = UDim2.new(1, 0, 0, 30)
	meleeBtn.BackgroundColor3 = COLOR_HEADER
	meleeBtn.TextColor3 = COLOR_TEXT
	meleeBtn.Font = Enum.Font.GothamMedium
	meleeBtn.TextSize = 13
	meleeBtn.Text = "Melee: " .. MELEE_STYLES[meleeIndex].label
	meleeBtn.Parent = body
	applyCorner(meleeBtn, 6)

	self.maid:GiveTask(meleeBtn.MouseButton1Click:Connect(function()
		meleeIndex = (meleeIndex % #MELEE_STYLES) + 1
		meleeBtn.Text = "Melee: " .. MELEE_STYLES[meleeIndex].label
	end))

	local buyMeleeBtn = Instance.new("TextButton")
	buyMeleeBtn.Size = UDim2.new(1, 0, 0, 30)
	buyMeleeBtn.BackgroundColor3 = COLOR_ON
	buyMeleeBtn.TextColor3 = COLOR_TEXT
	buyMeleeBtn.Font = Enum.Font.GothamBold
	buyMeleeBtn.TextSize = 13
	buyMeleeBtn.Text = "Buy Selected Melee"
	buyMeleeBtn.Parent = body
	applyCorner(buyMeleeBtn, 6)

	self.maid:GiveTask(buyMeleeBtn.MouseButton1Click:Connect(function()
		if self.meleeShop then
			self.meleeShop:buy(MELEE_STYLES[meleeIndex])
		end
	end))

	self:addStepper(body, "Tween Speed", self.config.tweenSpeed, 25, 100, 600, function(val)
		self.config.tweenSpeed = val
		self.movement.tweenSpeed = val
	end)

	self:addStepper(body, "Farm Height", self.config.height, 5, 5, 60, function(val)
		self.config.height = val
	end)

	local detachBtn = Instance.new("TextButton")
	detachBtn.Size = UDim2.new(1, 0, 0, 30)
	detachBtn.BackgroundColor3 = COLOR_DANGER
	detachBtn.TextColor3 = COLOR_TEXT
	detachBtn.Font = Enum.Font.GothamBold
	detachBtn.TextSize = 13
	detachBtn.Text = "Unload / Detach"
	detachBtn.Parent = body
	applyCorner(detachBtn, 6)

	self.maid:GiveTask(detachBtn.MouseButton1Click:Connect(function()
		if self.onDetach then
			self.onDetach()
		end
	end))

	-- Toggle menu visibility with RightShift.
	self.maid:GiveTask(userInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then
			return
		end
		if input.KeyCode == MENU_TOGGLE_KEY and self.screenGui then
			self.screenGui.Enabled = not self.screenGui.Enabled
		end
	end))
end

-- State.
local FarmHub = {}
local hubMaid = Maid.new()
local movementController = nil
local questTracker = nil
local fastAttackController = nil
local farmController = nil
local meleeShopController = nil
local menuController = nil

---Detach and clean up all active loops and connections.
function FarmHub.detach()
	if meleeShopController then
		meleeShopController.buying = false
		meleeShopController = nil
	end
	if farmController then
		farmController:stop()
		farmController = nil
	end
	if movementController then
		movementController:stop()
		movementController = nil
	end
	questTracker = nil
	fastAttackController = nil
	menuController = nil
	hubMaid:DoCleaning()
end

---Initialize movement, quest tracker, fast attack, farm, melee shop, and menu modules.
local function initializeScript()
	if shared.FarmHub then
		shared.FarmHub.detach()
	end

	shared.FarmHub = FarmHub

	-- Prevent AFK kick during long farm sessions.
	hubMaid:GiveTask(playersService.LocalPlayer.Idled:Connect(function()
		virtualUser:CaptureController()
		virtualUser:ClickButton2(Vector2.new(0, 0))
	end))

	movementController = Movement.new(hubMaid)
	movementController.tweenSpeed = DEFAULT_CONFIG.tweenSpeed
	movementController:start()

	questTracker = QuestTracker.new()
	fastAttackController = FastAttack.new(hubMaid, DEFAULT_CONFIG)
	fastAttackController:start()
	farmController = Farm.new(hubMaid, movementController, questTracker, fastAttackController, DEFAULT_CONFIG)
	meleeShopController = MeleeShop.new(movementController, farmController)
	if DEFAULT_CONFIG.enabled then
		farmController:start()
	end

	menuController = Menu.new(hubMaid, DEFAULT_CONFIG, movementController, farmController, meleeShopController, FarmHub.detach)
	menuController:build()
end

---This is called when initialization errors.
---@param errorMessage string
local function onInitializeError(errorMessage)
	warn("Failed to initialize FarmHub.")
	warn(errorMessage)
	warn(debug.traceback())
	FarmHub.detach()
end

-- Safely initialize the script and handle errors.
xpcall(initializeScript, onInitializeError)
