local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local CoreGui = game:GetService("CoreGui")

local localPlayer = Players.LocalPlayer
local character = localPlayer.Character or localPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")
local backpack = localPlayer:WaitForChild("Backpack")
local playerGui = localPlayer:WaitForChild("PlayerGui")

if getgenv then
	local env = getgenv()
	if env._DominatorCleanup then
		pcall(env._DominatorCleanup)
		env._DominatorCleanup = nil
	end
	env._DominatorShared = nil
end

local oldGui = playerGui:FindFirstChild("AirbagTunerGui")
if oldGui then
	oldGui:Destroy()
end

for _, child in ipairs(CoreGui:GetChildren()) do
	if child:IsA("ScreenGui") and child.Name:find("Dominator") then
		child:Destroy()
	end
end

for _, child in ipairs(playerGui:GetChildren()) do
	if child:IsA("ScreenGui") and child.Name:find("Dominator") then
		child:Destroy()
	end
end

for _, name in ipairs({"Airbags", "Seat TP", "Lights", "Sit (For Dom 1)", "Delete Dominator 1"}) do
	local oldTool = backpack:FindFirstChild(name) or character:FindFirstChild(name)
	if oldTool then
		oldTool:Destroy()
	end
end

for _, soundName in ipairs({"AirbagDeploySound", "AirbagUndeploySound"}) do
	local oldSound = SoundService:FindFirstChild(soundName)
	if oldSound then
		oldSound:Destroy()
	end
end

local assetId = 97188597374642
local modelName = "SpawnedVehicle_" .. tostring(assetId)

for _, child in ipairs(Workspace:GetChildren()) do
	if child.Name == modelName or child:GetAttribute("DominatorSpawnedInstance") then
		child:Destroy()
	end
end

for _, desc in ipairs(character:GetDescendants()) do
	if desc.Name == "ForcedLocalSeatLock" then
		desc:Destroy()
	end
end

if humanoid then
	humanoid.Sit = false
end

local runtimeConnections = {}
local activeSeatExits = {}

local tpTool = Instance.new("Tool")
tpTool.Name = "Sit (For Dom 1)"
tpTool.RequiresHandle = false
tpTool.CanBeDropped = false
tpTool.Parent = backpack

local deleteTool = Instance.new("Tool")
deleteTool.Name = "Delete Dominator 1"
deleteTool.RequiresHandle = false
deleteTool.CanBeDropped = false
deleteTool.Parent = backpack

local deploySound = Instance.new("Sound")
deploySound.Name = "AirbagDeploySound"
deploySound.SoundId = "rbxassetid://119289479120380"
deploySound.Volume = 1
deploySound.Parent = SoundService

local undeploySound = Instance.new("Sound")
undeploySound.Name = "AirbagUndeploySound"
undeploySound.SoundId = "rbxassetid://122259650084409"
undeploySound.Volume = 1
undeploySound.Parent = SoundService

local startupSound = Instance.new("Sound")
startupSound.Name = "Dom1StartupSound"
startupSound.SoundId = "rbxassetid://80217779753510"
startupSound.Volume = 1.2
startupSound.Looped = false
startupSound.Parent = SoundService

local idleSound = Instance.new("Sound")
idleSound.Name = "Dom1IdleSound"
idleSound.SoundId = "rbxassetid://76770609315880"
idleSound.Volume = 0.85
idleSound.Looped = true
idleSound.Parent = SoundService

local interiorEQ = Instance.new("EqualizerSoundEffect")
interiorEQ.Name = "InteriorMuffle"
interiorEQ.HighGain = 0
interiorEQ.MidGain = 0
interiorEQ.LowGain = 0
interiorEQ.Enabled = true
interiorEQ.Parent = idleSound

task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({deploySound, undeploySound, startupSound, idleSound})
	end)
end)

local objects = game:GetObjects("rbxassetid://" .. tostring(assetId))
if not objects or #objects == 0 then
	return
end

local container = Instance.new("Model")
container.Name = modelName
container:SetAttribute("DominatorSpawnedInstance", true)

for _, obj in ipairs(objects) do
	obj.Parent = container
end

local allBaseParts = {}
local neonParts = {}

for _, desc in ipairs(container:GetDescendants()) do
	if desc:IsA("BasePart") then
		desc.Anchored = true
		table.insert(allBaseParts, desc)
		if desc.Material == Enum.Material.Neon then
			desc.Color = Color3.fromRGB(0, 0, 0)
			table.insert(neonParts, desc)
		end
	end
	if desc.Name == "Bolts" then
		for _, child in ipairs(desc:GetDescendants()) do
			if child.Name == "2" then
				if child:IsA("BasePart") or child:IsA("Decal") or child:IsA("Texture") then
					child.Transparency = 1
				end
				for _, sub in ipairs(child:GetDescendants()) do
					if sub:IsA("BasePart") or sub:IsA("Decal") or sub:IsA("Texture") then
						sub.Transparency = 1
					end
				end
			end
		end
	end
end

container.Parent = Workspace

task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync(container:GetDescendants())
	end)
end)

local forwardOffset = 15
local spawnXZ = rootPart.Position + (rootPart.CFrame.LookVector * forwardOffset)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.FilterDescendantsInstances = {character, container}
rayParams.IgnoreWater = true

local function getPlayerStandingFloor()
	local footY = rootPart.Position.Y - (rootPart.Size.Y * 0.5) - humanoid.HipHeight
	local filter = {character, container}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true

	for _ = 1, 15 do
		params.FilterDescendantsInstances = filter
		local hit = Workspace:Raycast(rootPart.Position, Vector3.new(0, -20, 0), params)
		if not hit then break end
		local inst = hit.Instance
		if inst and inst:IsA("BasePart") and (not inst.CanCollide or inst.Transparency >= 0.95) then
			table.insert(filter, inst)
		else
			return hit.Position.Y, inst
		end
	end
	return footY, nil
end

local function raycastFromStandingFloor(origin, direction)
	local footY, floorInst = getPlayerStandingFloor()
	local filter = {character, container}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true

	for _ = 1, 20 do
		params.FilterDescendantsInstances = filter
		local hit = Workspace:Raycast(origin, direction, params)
		if not hit then break end
		local inst = hit.Instance
		if inst and inst:IsA("BasePart") and (not inst.CanCollide or inst.Transparency >= 0.95) then
			table.insert(filter, inst)
		elseif floorInst and inst and inst:IsA("BasePart") and hit.Position.Y > (footY + 0.35) and inst ~= floorInst then
			table.insert(filter, inst)
		else
			return hit
		end
	end

	if footY then
		return { Position = Vector3.new(origin.X, footY, origin.Z), Instance = floorInst }
	end
	return nil
end

local footY = getPlayerStandingFloor()
local solidHit = raycastFromStandingFloor(Vector3.new(spawnXZ.X, rootPart.Position.Y + 15, spawnXZ.Z), Vector3.new(0, -100, 0))
local groundY = (solidHit and solidHit.Position.Y) or footY

local lookAngle = math.atan2(-rootPart.CFrame.LookVector.X, -rootPart.CFrame.LookVector.Z)
local yawOffsetDeg = 90
local targetRotation = CFrame.Angles(0, lookAngle + math.rad(yawOffsetDeg), 0)

local bboxCF, bboxSize = container:GetBoundingBox()
local currentPivot = container:GetPivot()
local pivotOffsetFromCenter = bboxCF:ToObjectSpace(currentPivot)

local targetCenterCF = CFrame.new(spawnXZ.X, groundY + (bboxSize.Y * 0.5), spawnXZ.Z) * targetRotation
container:PivotTo(targetCenterCF * pivotOffsetFromCenter)

local lowestY = math.huge
for _, part in ipairs(allBaseParts) do
	local cf = part.CFrame
	local size = part.Size
	local halfX, halfY, halfZ = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
	local extentY = math.abs(cf.RightVector.Y) * halfX
		+ math.abs(cf.UpVector.Y) * halfY
		+ math.abs(cf.LookVector.Y) * halfZ
	local partBottomY = cf.Position.Y - extentY
	if partBottomY < lowestY then
		lowestY = partBottomY
	end
end

if lowestY < math.huge then
	local deltaY = groundY - lowestY
	container:PivotTo(container:GetPivot() + Vector3.new(0, deltaY, 0))
end

local driveSeatSpecs = {}
local dSeatSpecs = {}
local toDestroy = {}

for _, desc in ipairs(container:GetDescendants()) do
	if string.lower(desc.Name) == "driveseat" or desc:IsA("VehicleSeat") then
		local seatCF
		local seatSize
		local seatParent = desc.Parent
		if desc:IsA("BasePart") then
			seatCF = desc.CFrame
			seatSize = desc.Size
		elseif desc:IsA("Model") then
			local mCF, mSize = desc:GetBoundingBox()
			seatCF = mCF
			seatSize = mSize
		else
			seatCF = container:GetPivot()
			seatSize = Vector3.new(2, 0.5, 2)
		end
		table.insert(driveSeatSpecs, {
			cframe = seatCF,
			size = seatSize,
			parent = seatParent or container
		})
		table.insert(toDestroy, desc)
	elseif desc.Name == "d" and (desc:IsA("Seat") or desc:IsA("VehicleSeat")) then
		table.insert(dSeatSpecs, {
			cframe = desc.CFrame,
			size = desc.Size,
			parent = desc.Parent or container
		})
		table.insert(toDestroy, desc)
	end
end

for _, oldSeat in ipairs(toDestroy) do
	if oldSeat and oldSeat.Parent then
		oldSeat:Destroy()
	end
end

if #driveSeatSpecs == 0 then
	local postBBoxCF, _ = container:GetBoundingBox()
	table.insert(driveSeatSpecs, {
		cframe = CFrame.new(postBBoxCF.Position) * targetRotation,
		size = Vector3.new(2, 0.5, 2),
		parent = container
	})
end

while #dSeatSpecs < 3 do
	local baseDriveCF = driveSeatSpecs[1].cframe
	local idx = #dSeatSpecs + 1
	local fallbackOffset
	if idx == 1 then
		fallbackOffset = CFrame.new(0, 0, 3)
	elseif idx == 2 then
		fallbackOffset = CFrame.new(-3, 0, 0)
	else
		fallbackOffset = CFrame.new(-3, 0, 3)
	end
	table.insert(dSeatSpecs, {
		cframe = baseDriveCF * fallbackOffset,
		size = Vector3.new(2, 0.5, 2),
		parent = container
	})
end

allBaseParts = {}
for _, desc in ipairs(container:GetDescendants()) do
	if desc:IsA("BasePart") then
		desc.Anchored = true
		table.insert(allBaseParts, desc)
	end
end

local function isWheelObject(instance)
	local current = instance
	while current and current ~= container do
		local lowerName = string.lower(current.Name)
		if lowerName == "wheel" or lowerName == "wheels" then
			return true
		end
		current = current.Parent
	end
	return false
end

local finalBBoxCF, finalBBoxSize = container:GetBoundingBox()
local vehicleOriginCF = CFrame.new(finalBBoxCF.Position) * targetRotation
local vehicleLength = finalBBoxSize.Z
local vehicleWidth = finalBBoxSize.X
local dropDistance = 0.94

local frontSign = 1
if #driveSeatSpecs > 0 then
	local relDrivePos = vehicleOriginCF:PointToObjectSpace(driveSeatSpecs[1].cframe.Position)
	if relDrivePos.Z > 0 then
		frontSign = -1
	else
		frontSign = 1
	end
end

local beamAttachments = {}
local beamLights = {}

local function createFrontBeams()
	for _, oldAtt in ipairs(beamAttachments) do
		if oldAtt and oldAtt.Parent then
			oldAtt:Destroy()
		end
	end
	beamAttachments = {}
	beamLights = {}

	local localFaceNormal = Vector3.new(0, 0, -frontSign)
	local worldForward = vehicleOriginCF:VectorToWorldSpace(localFaceNormal)
	local worldRight = vehicleOriginCF:VectorToWorldSpace(Vector3.new(1, 0, 0))
	local worldUp = Vector3.new(0, 1, 0)

	local frontHalfExtent = 0
	local sideHalfExtent = 0
	for _, part in ipairs(allBaseParts) do
		if part and part.Parent and not isWheelObject(part) then
			local relPos = part.Position - vehicleOriginCF.Position
			local fProj = math.abs(relPos:Dot(worldForward))
			local rProj = math.abs(relPos:Dot(worldRight))
			if fProj > frontHalfExtent then
				frontHalfExtent = fProj
			end
			if rProj > sideHalfExtent then
				sideHalfExtent = rProj
			end
		end
	end

	if frontHalfExtent <= 0 then
		frontHalfExtent = finalBBoxSize.Z * 0.5
	end
	if sideHalfExtent <= 0 then
		sideHalfExtent = finalBBoxSize.X * 0.35
	end

	local leftWorldPos
	local rightWorldPos

	if #neonParts >= 2 then
		local validNeons = {}
		for _, p in ipairs(neonParts) do
			if p and p.Parent then
				local relPos = p.Position - vehicleOriginCF.Position
				local fScore = relPos:Dot(worldForward)
				local rScore = relPos:Dot(worldRight)
				table.insert(validNeons, {
					part = p,
					forward = fScore,
					right = rScore
				})
			end
		end
		table.sort(validNeons, function(a, b)
			return a.forward > b.forward
		end)

		local topForward = validNeons[1].forward
		local frontGroup = {}
		for _, item in ipairs(validNeons) do
			if topForward - item.forward <= 2.5 then
				table.insert(frontGroup, item)
			end
		end

		if #frontGroup >= 2 then
			table.sort(frontGroup, function(a, b)
				return a.right < b.right
			end)
			local leftPart = frontGroup[1].part
			local rightPart = frontGroup[#frontGroup].part
			leftWorldPos = leftPart.Position + (worldForward * 1.2)
			rightWorldPos = rightPart.Position + (worldForward * 1.2)
		end
	end

	if not leftWorldPos or not rightWorldPos then
		local noseCenter = vehicleOriginCF.Position + (worldForward * (frontHalfExtent + 1.0)) - (worldUp * (finalBBoxSize.Y * 0.12))
		local spread = math.max(sideHalfExtent * 0.65, 2.4)
		leftWorldPos = noseCenter - (worldRight * spread)
		rightWorldPos = noseCenter + (worldRight * spread)
	end

	for _, pos in ipairs({leftWorldPos, rightWorldPos}) do
		local att = Instance.new("Attachment")
		att.Name = "DominatorHeadlightBeam"
		att.WorldCFrame = CFrame.lookAt(pos, pos + worldForward)

		local spot = Instance.new("SpotLight")
		spot.Name = "HeadlightSpotLight"
		spot.Face = Enum.NormalId.Front
		spot.Color = Color3.fromRGB(255, 255, 255)
		spot.Brightness = 3.5
		spot.Range = 60
		spot.Angle = 55
		spot.Shadows = true
		spot.Enabled = false
		spot.Parent = att

		att.Parent = Workspace.Terrain
		table.insert(beamAttachments, att)
		table.insert(beamLights, spot)
	end
end

createFrontBeams()

local cabinBaseCF = driveSeatSpecs[1].cframe * CFrame.new(0, 3.2, 0)
local cabinAtt = Instance.new("Attachment")
cabinAtt.Name = "DominatorCabinLightBeam"
cabinAtt.WorldCFrame = CFrame.lookAt(cabinBaseCF.Position, cabinBaseCF.Position - Vector3.new(0, 1, 0))

local cabinSpot = Instance.new("SpotLight")
cabinSpot.Name = "CabinDownSpotLight"
cabinSpot.Face = Enum.NormalId.Front
cabinSpot.Color = Color3.fromRGB(255, 240, 210)
cabinSpot.Brightness = 3.2
cabinSpot.Range = 16
cabinSpot.Angle = 115
cabinSpot.Shadows = false
cabinSpot.Enabled = false
cabinSpot.Parent = cabinAtt
cabinAtt.Parent = Workspace.Terrain

local attachmentRelCFs = {}
for _, att in ipairs(beamAttachments) do
	attachmentRelCFs[att] = vehicleOriginCF:ToObjectSpace(att.WorldCFrame)
end
attachmentRelCFs[cabinAtt] = vehicleOriginCF:ToObjectSpace(cabinAtt.WorldCFrame)

local sharedData = {
	localPlayer = localPlayer,
	character = character,
	humanoid = humanoid,
	rootPart = rootPart,
	backpack = backpack,
	playerGui = playerGui,
	container = container,
	allBaseParts = allBaseParts,
	neonParts = neonParts,
	driveSeatSpecs = driveSeatSpecs,
	dSeatSpecs = dSeatSpecs,
	rayParams = rayParams,
	getPlayerStandingFloor = getPlayerStandingFloor,
	raycastFromStandingFloor = raycastFromStandingFloor,
	groundY = groundY,
	targetRotation = targetRotation,
	vehicleOriginCF = vehicleOriginCF,
	vehicleLength = vehicleLength,
	vehicleWidth = vehicleWidth,
	dropDistance = dropDistance,
	frontSign = frontSign,
	beamAttachments = beamAttachments,
	beamLights = beamLights,
	cabinAtt = cabinAtt,
	cabinSpot = cabinSpot,
	attachmentRelCFs = attachmentRelCFs,
	tpTool = tpTool,
	deleteTool = deleteTool,
	deploySound = deploySound,
	undeploySound = undeploySound,
	startupSound = startupSound,
	idleSound = idleSound,
	interiorEQ = interiorEQ,
	runtimeConnections = runtimeConnections,
	activeSeatExits = activeSeatExits,
	isWheelObject = isWheelObject,
	isDriverSeated = false,
	engineOff = false,
	screenGui = nil,
	btnDeploy = nil,
	btnLights = nil,
	btnCabin = nil,
	speedText = nil,
	uiHidden = false,
	setGlobalUIVisibility = nil,
	restoreExternalGuis = nil
}

_G.DominatorShared = sharedData
if getgenv then
	getgenv()._DominatorShared = sharedData
end

do
	local Players = game:GetService("Players")
	local CoreGui = game:GetService("CoreGui")

	local sharedData = (getgenv and getgenv()._DominatorShared) or _G.DominatorShared
	if not sharedData then
		return
	end

	local player = sharedData.localPlayer
	local character = sharedData.character
	local humanoid = sharedData.humanoid
	local rootPart = sharedData.rootPart
	local playerGui = sharedData.playerGui
	local container = sharedData.container
	local driveSeatSpecs = sharedData.driveSeatSpecs
	local dSeatSpecs = sharedData.dSeatSpecs
	local tpTool = sharedData.tpTool
	local startupSound = sharedData.startupSound
	local idleSound = sharedData.idleSound
	local runtimeConnections = sharedData.runtimeConnections
	local activeSeatExits = sharedData.activeSeatExits

	local uiParent = CoreGui
	local testSuccess = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
	end)
	if not testSuccess then
		uiParent = playerGui
	end

	local oldScreenGui = uiParent:FindFirstChild("Dominator2DriveUI")
	if oldScreenGui then oldScreenGui:Destroy() end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "Dominator2DriveUI"
	screenGui.Enabled = false
	screenGui.ResetOnSpawn = false
	screenGui.Parent = uiParent

	local mainUIFrame = Instance.new("Frame", screenGui)
	mainUIFrame.Size = UDim2.new(1, 0, 1, 0)
	mainUIFrame.BackgroundTransparency = 1

	local leftSteerPanel = Instance.new("Frame", mainUIFrame)
	leftSteerPanel.Size = UDim2.new(0, 160, 0, 70)
	leftSteerPanel.Position = UDim2.new(0, 40, 1, -110)
	leftSteerPanel.BackgroundTransparency = 1

	local rightPedalPanel = Instance.new("Frame", mainUIFrame)
	rightPedalPanel.Size = UDim2.new(0, 180, 0, 110)
	rightPedalPanel.Position = UDim2.new(1, -220, 1, -150)
	rightPedalPanel.BackgroundTransparency = 1

	local speedoFrame = Instance.new("Frame", mainUIFrame)
	speedoFrame.Size = UDim2.new(0, 180, 0, 70)
	speedoFrame.Position = UDim2.new(0.5, -90, 1, -120)
	speedoFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
	speedoFrame.BackgroundTransparency = 0.5

	local speedoCorner = Instance.new("UICorner", speedoFrame)
	speedoCorner.CornerRadius = UDim.new(0, 8)

	local speedText = Instance.new("TextLabel", speedoFrame)
	speedText.Size = UDim2.new(1, 0, 0.7, 0)
	speedText.Position = UDim2.new(0, 0, 0, 2)
	speedText.BackgroundTransparency = 1
	speedText.Text = "000"
	speedText.TextColor3 = Color3.fromRGB(100, 240, 255)
	speedText.Font = Enum.Font.Code
	speedText.TextSize = 34

	local unitText = Instance.new("TextLabel", speedoFrame)
	unitText.Size = UDim2.new(1, 0, 0.3, 0)
	unitText.Position = UDim2.new(0, 0, 0.65, 0)
	unitText.BackgroundTransparency = 1
	unitText.Text = "MPH"
	unitText.TextColor3 = Color3.fromRGB(160, 160, 160)
	unitText.Font = Enum.Font.SourceSansBold
	unitText.TextSize = 14

	local controlBar = Instance.new("Frame", mainUIFrame)
	controlBar.Size = UDim2.new(0, 440, 0, 50)
	controlBar.Position = UDim2.new(0.5, -220, 1, -185)
	controlBar.BackgroundTransparency = 1

	local function createSleekButton(text, pos, size, parent)
		local btn = Instance.new("TextButton", parent)
		btn.Text = text
		btn.Size = size
		btn.Position = pos
		btn.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
		btn.TextColor3 = Color3.fromRGB(245, 245, 245)
		btn.Font = Enum.Font.SourceSansBold
		btn.TextSize = 22
		btn.BackgroundTransparency = 0.4
		local corner = Instance.new("UICorner", btn)
		corner.CornerRadius = UDim.new(0, 6)
		return btn
	end

	local btnLeft = createSleekButton("◀", UDim2.new(0, 0, 0, 10), UDim2.new(0, 70, 0, 50), leftSteerPanel)
	local btnRight = createSleekButton("▶", UDim2.new(0, 85, 0, 10), UDim2.new(0, 70, 0, 50), leftSteerPanel)
	local btnBrake = createSleekButton("┃┃┃", UDim2.new(0, 0, 0, 10), UDim2.new(0, 45, 0, 90), rightPedalPanel)
	btnBrake.TextColor3 = Color3.fromRGB(220, 60, 60)
	local btnReverse = createSleekButton("R", UDim2.new(0, 60, 0, 25), UDim2.new(0, 45, 0, 75), rightPedalPanel)
	btnReverse.TextSize = 20
	local btnForward = createSleekButton("┃┃┃", UDim2.new(0, 120, 0, 10), UDim2.new(0, 45, 0, 90), rightPedalPanel)
	btnForward.TextColor3 = Color3.fromRGB(60, 180, 60)

	local btnDeploy = createSleekButton("DEPLOY", UDim2.new(0, 0, 0, 0), UDim2.new(0, 140, 1, 0), controlBar)
	btnDeploy.BackgroundColor3 = Color3.fromRGB(30, 60, 110)
	local btnLights = createSleekButton("LIGHTS", UDim2.new(0, 150, 0, 0), UDim2.new(0, 140, 1, 0), controlBar)
	btnLights.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	local btnCabin = createSleekButton("CABIN", UDim2.new(0, 300, 0, 0), UDim2.new(0, 140, 1, 0), controlBar)
	btnCabin.BackgroundColor3 = Color3.fromRGB(40, 40, 40)

	local persistentPanel = Instance.new("Frame", screenGui)
	persistentPanel.Size = UDim2.new(0, 200, 0, 40)
	persistentPanel.Position = UDim2.new(0, 40, 0, 70)
	persistentPanel.BackgroundTransparency = 1

	local btnHideUI = createSleekButton("HIDE UI", UDim2.new(0, 0, 0, 0), UDim2.new(0, 90, 1, 0), persistentPanel)
	btnHideUI.TextSize = 14
	local btnEngineToggle = createSleekButton("ENG ON", UDim2.new(0, 100, 0, 0), UDim2.new(0, 90, 1, 0), persistentPanel)
	btnEngineToggle.TextSize = 14
	btnEngineToggle.BackgroundColor3 = Color3.fromRGB(20, 100, 20)

	_G.D1DriveStateRef = {
		forward = false,
		reverse = false,
		left = false,
		right = false,
		brake = false,
		currentSpeed = 0
	}
	local stateRef = _G.D1DriveStateRef

	local uiHidden = false
	local hiddenExternalGuis = {}
	local engineSeqToken = 0

	local function stopEngineAudio()
		engineSeqToken = engineSeqToken + 1
		if startupSound then
			startupSound:Stop()
		end
		if idleSound then
			idleSound:Stop()
		end
	end

	local function startEngineAudio()
		if sharedData.engineOff or not sharedData.isDriverSeated then
			return
		end
		engineSeqToken = engineSeqToken + 1
		local token = engineSeqToken
		if startupSound then
			startupSound:Stop()
			startupSound.TimePosition = 0
			startupSound:Play()
		end
		task.delay(0.5, function()
			if engineSeqToken == token and sharedData.isDriverSeated and not sharedData.engineOff then
				if idleSound and not idleSound.IsPlaying then
					idleSound.TimePosition = 0
					idleSound:Play()
				end
			end
		end)
	end

	local function restoreExternalGuis()
		for gui in pairs(hiddenExternalGuis) do
			if gui and gui.Parent then
				gui.Enabled = true
			end
		end
		table.clear(hiddenExternalGuis)
	end

	local function setGlobalUIVisibility(hide)
		uiHidden = hide
		sharedData.uiHidden = hide
		mainUIFrame.Visible = not hide
		btnEngineToggle.Visible = not hide
		btnHideUI.Text = hide and "SHOW UI" or "HIDE UI"
		if hide then
			table.clear(hiddenExternalGuis)
			pcall(function()
				for _, gui in ipairs(CoreGui:GetChildren()) do
					if gui:IsA("ScreenGui") and gui ~= screenGui and gui.Enabled then
						gui.Enabled = false
						hiddenExternalGuis[gui] = true
					end
				end
			end)
			for _, gui in ipairs(playerGui:GetChildren()) do
				if gui:IsA("ScreenGui") and gui ~= screenGui and gui.Enabled then
					gui.Enabled = false
					hiddenExternalGuis[gui] = true
				end
			end
		else
			restoreExternalGuis()
		end
	end

	btnHideUI.MouseButton1Click:Connect(function()
		setGlobalUIVisibility(not uiHidden)
	end)

	btnEngineToggle.MouseButton1Click:Connect(function()
		sharedData.engineOff = not sharedData.engineOff
		if sharedData.engineOff then
			btnEngineToggle.Text = "ENG OFF"
			btnEngineToggle.BackgroundColor3 = Color3.fromRGB(100, 20, 20)
			stateRef.forward = false
			stateRef.reverse = false
			stateRef.left = false
			stateRef.right = false
			stateRef.brake = false
			stopEngineAudio()
		else
			btnEngineToggle.Text = "ENG ON"
			btnEngineToggle.BackgroundColor3 = Color3.fromRGB(20, 100, 20)
			startEngineAudio()
		end
	end)

	local function bindDriveBtn(btn, key, activeColor, defaultColor)
		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if sharedData.engineOff then return end
				if key == "forward" then
					stateRef.reverse = false
				elseif key == "reverse" then
					stateRef.forward = false
				end
				stateRef[key] = true
				btn.BackgroundTransparency = 0.1
				if activeColor then btn.TextColor3 = activeColor end
			end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				stateRef[key] = false
				btn.BackgroundTransparency = 0.4
				btn.TextColor3 = defaultColor
			end
		end)
	end

	bindDriveBtn(btnForward, "forward", Color3.fromRGB(100, 255, 100), Color3.fromRGB(60, 180, 60))
	bindDriveBtn(btnReverse, "reverse", Color3.fromRGB(255, 255, 100), Color3.fromRGB(245, 245, 245))
	bindDriveBtn(btnLeft, "left", nil, Color3.fromRGB(245, 245, 245))
	bindDriveBtn(btnRight, "right", nil, Color3.fromRGB(245, 245, 245))
	bindDriveBtn(btnBrake, "brake", Color3.fromRGB(255, 100, 100), Color3.fromRGB(220, 60, 60))

	local createdDriveSeats = {}

	local function setupIsolatedSeat(spec, seatName, isDriver)
		local isSeated = false
		local playerWeld = nil
		local jumpConnection = nil

		local targetSeat = Instance.new("Part")
		targetSeat.Name = seatName
		targetSeat.Size = Vector3.new(
			math.max(spec.size.X, 2),
			math.max(spec.size.Y, 0.5),
			math.max(spec.size.Z, 2)
		)
		targetSeat.CFrame = spec.cframe
		targetSeat.Transparency = 1
		targetSeat.Anchored = true
		targetSeat.CanCollide = false
		targetSeat.Parent = spec.parent

		local function exitSeat()
			if not isSeated then return end
			isSeated = false

			if isDriver then
				sharedData.isDriverSeated = false
				screenGui.Enabled = false
				stopEngineAudio()
				if uiHidden then
					setGlobalUIVisibility(false)
				end
				stateRef.forward = false
				stateRef.reverse = false
				stateRef.left = false
				stateRef.right = false
				stateRef.brake = false
			end

			if playerWeld and playerWeld.Parent then
				playerWeld:Destroy()
			end
			playerWeld = nil

			if jumpConnection then
				jumpConnection:Disconnect()
			end
			jumpConnection = nil

			if rootPart then
				rootPart.CFrame = targetSeat.CFrame * CFrame.new(-6, 2, 0)
			end

			if humanoid then
				humanoid.Sit = false
			end
		end

		table.insert(activeSeatExits, exitSeat)

		local function enterSeat()
			if isSeated or not character then return end

			if rootPart and humanoid and humanoid.Health > 0 then
				isSeated = true

				rootPart.CFrame = targetSeat.CFrame * CFrame.new(0, 1.5, 0)
				humanoid.Sit = true

				playerWeld = Instance.new("WeldConstraint", rootPart)
				playerWeld.Name = "ForcedLocalSeatLock"
				playerWeld.Part0 = targetSeat
				playerWeld.Part1 = rootPart

				if isDriver then
					sharedData.isDriverSeated = true
					screenGui.Enabled = true
					startEngineAudio()
				end

				jumpConnection = humanoid:GetPropertyChangedSignal("Jump"):Connect(function()
					if humanoid.Jump then
						exitSeat()
					end
				end)
				table.insert(runtimeConnections, jumpConnection)
			end
		end

		local touchConn = targetSeat.Touched:Connect(function(hit)
			if hit.Parent == character then
				enterSeat()
			end
		end)
		table.insert(runtimeConnections, touchConn)

		if isDriver then
			table.insert(createdDriveSeats, {
				seat = targetSeat,
				enter = enterSeat,
				exit = exitSeat,
				getSeated = function() return isSeated end
			})
		end

		return targetSeat
	end

	for _, spec in ipairs(driveSeatSpecs) do
		setupIsolatedSeat(spec, "CustomIsolatedSeat", true)
	end

	for i = 1, 3 do
		local spec = dSeatSpecs[i]
		if spec then
			setupIsolatedSeat(spec, "CustomPassengerSeat_" .. tostring(i), false)
		end
	end

	local tpConn = tpTool.Activated:Connect(function()
		local primarySeatEntry = createdDriveSeats[1]
		if primarySeatEntry and primarySeatEntry.seat and primarySeatEntry.seat.Parent then
			if primarySeatEntry.getSeated() then
				primarySeatEntry.exit()
			else
				primarySeatEntry.enter()
			end
		end
	end)
	table.insert(runtimeConnections, tpConn)

	sharedData.allBaseParts = {}
	for _, desc in ipairs(container:GetDescendants()) do
		if desc:IsA("BasePart") then
			desc.Anchored = true
			table.insert(sharedData.allBaseParts, desc)
		end
	end

	sharedData.screenGui = screenGui
	sharedData.btnDeploy = btnDeploy
	sharedData.btnLights = btnLights
	sharedData.btnCabin = btnCabin
	sharedData.speedText = speedText
	sharedData.setGlobalUIVisibility = setGlobalUIVisibility
	sharedData.restoreExternalGuis = restoreExternalGuis
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local sharedData = (getgenv and getgenv()._DominatorShared) or _G.DominatorShared
if not sharedData then
	return
end

local stateRef = _G.D1DriveStateRef
local localPlayer = sharedData.localPlayer
local character = sharedData.character
local playerGui = sharedData.playerGui or localPlayer:WaitForChild("PlayerGui")
local container = sharedData.container
local allBaseParts = sharedData.allBaseParts
local neonParts = sharedData.neonParts
local rayParams = sharedData.rayParams
local getPlayerStandingFloor = sharedData.getPlayerStandingFloor
local raycastFromStandingFloor = sharedData.raycastFromStandingFloor
local groundY = sharedData.groundY
local targetRotation = sharedData.targetRotation
local vehicleOriginCF = sharedData.vehicleOriginCF
local vehicleLength = sharedData.vehicleLength
local vehicleWidth = sharedData.vehicleWidth or 8
local dropDistance = sharedData.dropDistance
local frontSign = sharedData.frontSign
local beamAttachments = sharedData.beamAttachments
local beamLights = sharedData.beamLights
local cabinAtt = sharedData.cabinAtt
local cabinSpot = sharedData.cabinSpot
local attachmentRelCFs = sharedData.attachmentRelCFs
local deploySound = sharedData.deploySound
local undeploySound = sharedData.undeploySound
local runtimeConnections = sharedData.runtimeConnections
local isWheelObject = sharedData.isWheelObject
local btnDeploy = sharedData.btnDeploy
local btnLights = sharedData.btnLights
local btnCabin = sharedData.btnCabin

local oldWatermarkGui = CoreGui:FindFirstChild("OceanicWatermarkUI")
if oldWatermarkGui then oldWatermarkGui:Destroy() end

local fontCounts, colorCounts = {}, {}
for _, v in ipairs(playerGui:GetDescendants()) do
	if (v:IsA("TextLabel") or v:IsA("TextButton") or v:IsA("TextBox")) and v.Visible and v.Text ~= "" then
		local face = v.FontFace
		local fKey = face.Family .. "|" .. tostring(face.Weight) .. "|" .. tostring(face.Style)
		if not fontCounts[fKey] then fontCounts[fKey] = { count = 0, face = face } end
		fontCounts[fKey].count += 1

		local c = v.TextColor3
		local cKey = string.format("%.2f,%.2f,%.2f", c.R, c.G, c.B)
		if not colorCounts[cKey] then colorCounts[cKey] = { count = 0, color = c } end
		colorCounts[cKey].count += 1
	end
end

local bestFont, maxF = Font.fromEnum(Enum.Font.SourceSansBold), 0
for _, data in pairs(fontCounts) do
	if data.count > maxF then maxF, bestFont = data.count, data.face end
end

local bestColor, maxC = Color3.fromRGB(245, 245, 245), 0
for _, data in pairs(colorCounts) do
	if data.count > maxC then maxC, bestColor = data.count, data.color end
end

local watermarkGui = Instance.new("ScreenGui")
watermarkGui.Name = "OceanicWatermarkUI"
watermarkGui.ResetOnSpawn = false
watermarkGui.IgnoreGuiInset = true
watermarkGui.Parent = CoreGui

local mainFrame = Instance.new("Frame", watermarkGui)
mainFrame.Size = UDim2.new(0, 500, 0, 50)
mainFrame.Position = UDim2.new(0.5, -250, 1, -70)
mainFrame.BackgroundTransparency = 1

local subText = Instance.new("TextLabel", mainFrame)
subText.Size = UDim2.new(1, 0, 0, 18)
subText.Position = UDim2.new(0, 0, 0, 4)
subText.BackgroundTransparency = 1
subText.Text = "Also get me verified on Scriptblox so I can get these out faster!"
subText.TextColor3 = bestColor
subText.FontFace = bestFont
subText.TextSize = 12
subText.TextStrokeTransparency = 0.5

local creditText = Instance.new("TextLabel", mainFrame)
creditText.Size = UDim2.new(1, 0, 0, 24)
creditText.Position = UDim2.new(0, 0, 0, 22)
creditText.BackgroundTransparency = 1
creditText.Text = "Script made by Oceanic"
creditText.TextColor3 = bestColor
creditText.FontFace = bestFont
creditText.TextSize = 16
creditText.TextStrokeTransparency = 0.5

task.delay(5, function()
	if not watermarkGui or not watermarkGui.Parent then return end
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(subText, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	local lastTween = TweenService:Create(creditText, info, { TextTransparency = 1, TextStrokeTransparency = 1 })
	lastTween:Play()
	lastTween.Completed:Wait()
	if watermarkGui and watermarkGui.Parent then watermarkGui:Destroy() end
end)

local lightsOn = false

local function setLightsState(enabled)
	lightsOn = enabled
	local targetColor = enabled and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(0, 0, 0)
	for _, part in ipairs(neonParts) do
		if part and part.Parent then
			part.Color = targetColor
		end
	end
	for _, light in ipairs(beamLights) do
		if light and light.Parent then
			light.Enabled = enabled
		end
	end
	if btnLights then
		btnLights.BackgroundColor3 = enabled and Color3.fromRGB(230, 200, 50) or Color3.fromRGB(50, 50, 50)
		btnLights.TextColor3 = enabled and Color3.new(0, 0, 0) or Color3.fromRGB(245, 245, 245)
	end
end

setLightsState(false)

if btnLights then
	local lightsBtnConn = btnLights.MouseButton1Click:Connect(function()
		setLightsState(not lightsOn)
	end)
	table.insert(runtimeConnections, lightsBtnConn)
end

if btnCabin then
	local cabinActive = false
	local cabinBtnConn = btnCabin.MouseButton1Click:Connect(function()
		cabinActive = not cabinActive
		if cabinSpot and cabinSpot.Parent then
			cabinSpot.Enabled = cabinActive
		end
		btnCabin.BackgroundColor3 = cabinActive and Color3.fromRGB(90, 140, 190) or Color3.fromRGB(40, 40, 40)
		btnCabin.TextColor3 = cabinActive and Color3.new(0, 0, 0) or Color3.fromRGB(245, 245, 245)
	end)
	table.insert(runtimeConnections, cabinBtnConn)
end

local bodyEntries = {}
local wheelClusters = {}

for _, part in ipairs(allBaseParts) do
	part.Anchored = true
	if not isWheelObject(part) then
		local relCF = vehicleOriginCF:ToObjectSpace(part.CFrame)
		table.insert(bodyEntries, {
			part = part,
			relCF = relCF
		})
	end
end

local wheelsGroupFolder = nil
for _, desc in ipairs(container:GetDescendants()) do
	if string.lower(desc.Name) == "wheels" then
		wheelsGroupFolder = desc
		break
	end
end

local wheelUnits = {}
if wheelsGroupFolder then
	local children = wheelsGroupFolder:GetChildren()
	if #children > 0 then
		for _, child in ipairs(children) do
			local parts = {}
			if child:IsA("BasePart") then
				table.insert(parts, child)
			end
			for _, d in ipairs(child:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(parts, d)
				end
			end
			if #parts > 0 then
				table.insert(wheelUnits, {obj = child, parts = parts})
			end
		end
	end
end

if #wheelUnits == 0 then
	local fallbackParts = {}
	for _, part in ipairs(allBaseParts) do
		if isWheelObject(part) then
			table.insert(fallbackParts, {obj = part, parts = {part}})
		end
	end
	wheelUnits = fallbackParts
end

for idx, unit in ipairs(wheelUnits) do
	local parts = unit.parts
	local sumPos = Vector3.new(0, 0, 0)
	local minY = math.huge
	local maxY = -math.huge
	for _, p in ipairs(parts) do
		p.Anchored = true
		sumPos = sumPos + p.Position
		local extentY = math.abs(p.CFrame.RightVector.Y) * p.Size.X * 0.5
			+ math.abs(p.CFrame.UpVector.Y) * p.Size.Y * 0.5
			+ math.abs(p.CFrame.LookVector.Y) * p.Size.Z * 0.5
		if p.Position.Y - extentY < minY then
			minY = p.Position.Y - extentY
		end
		if p.Position.Y + extentY > maxY then
			maxY = p.Position.Y + extentY
		end
	end
	local centerPos = sumPos / #parts
	local radius = math.max((maxY - minY) * 0.5, 1.2)
	local hubWorldCF = CFrame.new(centerPos) * targetRotation
	local hubRelCF = vehicleOriginCF:ToObjectSpace(hubWorldCF)

	local partOffsets = {}
	for _, p in ipairs(parts) do
		table.insert(partOffsets, {
			part = p,
			relToHub = hubWorldCF:ToObjectSpace(p.CFrame)
		})
	end

	table.insert(wheelClusters, {
		index = idx,
		hubRelCF = hubRelCF,
		radius = radius,
		isSteerable = (idx <= 2),
		isLeftSide = (hubRelCF.Position.X < 0),
		parts = partOffsets
	})
end

local poseState = {
	wheelSpinAngle = 0,
	steerAngle = 0,
	currentFrontDrop = 0,
	currentRearDrop = 0,
	currentSteerLeft = 0,
	currentSteerRight = 0,
	terrainPitch = 0,
	terrainRoll = 0,
	isDeployed = false,
	isAnimating = false,
	activeDeployConn = nil
}

local halfTrackL = math.max(vehicleLength * 0.42, 5.0)
local halfTrackW = math.max(vehicleWidth * 0.42, 3.0)

local function sampleFourCornerTerrain(flatOriginCF)
	local fSign = -frontSign
	local localCorners = {
		FL = Vector3.new(-halfTrackW, 6, fSign * halfTrackL),
		FR = Vector3.new(halfTrackW, 6, fSign * halfTrackL),
		RL = Vector3.new(-halfTrackW, 6, -fSign * halfTrackL),
		RR = Vector3.new(halfTrackW, 6, -fSign * halfTrackL)
	}
	local hits = {}
	local sumY = 0
	local count = 0

	for key, offset in pairs(localCorners) do
		local worldOrigin = flatOriginCF:PointToWorldSpace(offset)
		local res = raycastFromStandingFloor(worldOrigin, Vector3.new(0, -35, 0))
		if res then
			hits[key] = res.Position.Y
			sumY = sumY + res.Position.Y
			count = count + 1
		end
	end

	if count == 0 then
		return nil, 0, 0
	end

	local avgY = sumY / count
	local fl = hits.FL or avgY
	local fr = hits.FR or avgY
	local rl = hits.RL or avgY
	local rr = hits.RR or avgY

	local frontAvg = (fl + fr) * 0.5
	local rearAvg = (rl + rr) * 0.5
	local leftAvg = (fl + rl) * 0.5
	local rightAvg = (fr + rr) * 0.5

	local rawPitch = math.atan2(frontAvg - rearAvg, halfTrackL * 2) * frontSign
	local rawRoll = math.atan2(rightAvg - leftAvg, halfTrackW * 2)

	rawPitch = math.clamp(rawPitch, math.rad(-45), math.rad(45))
	rawRoll = math.clamp(rawRoll, math.rad(-40), math.rad(40))

	return avgY, rawPitch, rawRoll
end

local function updateVehiclePose()
	local avgDrop = (poseState.currentFrontDrop + poseState.currentRearDrop) * 0.5
	local deployPitch = vehicleLength > 0 and math.atan2(poseState.currentRearDrop - poseState.currentFrontDrop, vehicleLength) or 0
	local pitchSign = -frontSign

	local alignedVehicleCF = sharedData.vehicleOriginCF * CFrame.Angles(poseState.terrainPitch, 0, poseState.terrainRoll)
	local deformedBodyOrigin = alignedVehicleCF * CFrame.new(0, -avgDrop, 0) * CFrame.Angles(-deployPitch * pitchSign, 0, 0)

	for _, entry in ipairs(bodyEntries) do
		local part = entry.part
		if part and part.Parent then
			part.Anchored = true
			part.CFrame = deformedBodyOrigin * entry.relCF
		end
	end

	for att, relCF in pairs(attachmentRelCFs) do
		if att and att.Parent then
			att.WorldCFrame = deformedBodyOrigin * relCF
		end
	end

	local spinDir = -frontSign
	for _, cluster in ipairs(wheelClusters) do
		local hubWorldCF = alignedVehicleCF * cluster.hubRelCF
		local steerRot = CFrame.new()
		if cluster.isSteerable then
			local appliedYaw = cluster.isLeftSide and poseState.currentSteerLeft or poseState.currentSteerRight
			steerRot = CFrame.Angles(0, appliedYaw, 0)
		end
		local spinRot = CFrame.Angles(poseState.wheelSpinAngle * spinDir, 0, 0)
		local finalHubCF = hubWorldCF * steerRot * spinRot
		for _, item in ipairs(cluster.parts) do
			local p = item.part
			if p and p.Parent then
				p.Anchored = true
				p.CFrame = finalHubCF * item.relToHub
			end
		end
	end
end

local function smoothStep(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function undeployWithBounce(t)
	t = math.clamp(t, 0, 1)
	local risePhase = 0.78
	if t <= risePhase then
		local u = smoothStep(t / risePhase)
		return u * 1.10
	else
		local b = (t - risePhase) / (1 - risePhase)
		local decay = math.exp(-4.2 * b)
		local wave = math.cos(b * math.pi * 2.5)
		return 1 + (0.10 * decay * wave)
	end
end

local function getSoundDuration(sound, fallback)
	if sound.TimeLength and sound.TimeLength > 0.05 then
		return sound.TimeLength
	end
	local waited = 0
	while sound.TimeLength <= 0.05 and waited < 0.75 do
		waited = waited + RunService.Heartbeat:Wait()
	end
	if sound.TimeLength and sound.TimeLength > 0.05 then
		return sound.TimeLength
	end
	return fallback
end

local function runDeploySequence(deploying)
	if poseState.isAnimating then
		return
	end
	poseState.isAnimating = true

	if deploying then
		stateRef.currentSpeed = 0
		stateRef.forward = false
		stateRef.reverse = false
	end

	if poseState.activeDeployConn then
		poseState.activeDeployConn:Disconnect()
		poseState.activeDeployConn = nil
	end

	local soundToPlay = deploying and deploySound or undeploySound
	local otherSound = deploying and undeploySound or deploySound
	otherSound:Stop()
	soundToPlay:Stop()
	soundToPlay.TimePosition = 0
	soundToPlay:Play()

	local duration = getSoundDuration(soundToPlay, 2.5)
	local startFront = poseState.currentFrontDrop
	local startRear = poseState.currentRearDrop
	local targetFront = deploying and dropDistance or 0
	local targetRear = deploying and dropDistance or 0
	local elapsed = 0

	poseState.activeDeployConn = RunService.Heartbeat:Connect(function(dt)
		elapsed = elapsed + dt
		local progress = math.clamp(elapsed / duration, 0, 1)

		local frontAlpha
		local rearAlpha
		if deploying then
			frontAlpha = smoothStep(progress / 0.65)
			rearAlpha = smoothStep((progress - 0.14) / 0.86)
		else
			rearAlpha = undeployWithBounce(progress / 0.92)
			frontAlpha = undeployWithBounce((progress - 0.08) / 0.92)
		end

		poseState.currentFrontDrop = startFront + (targetFront - startFront) * frontAlpha
		poseState.currentRearDrop = startRear + (targetRear - startRear) * rearAlpha
		updateVehiclePose()

		if progress >= 1 then
			if poseState.activeDeployConn then
				poseState.activeDeployConn:Disconnect()
				poseState.activeDeployConn = nil
			end
			poseState.currentFrontDrop = targetFront
			poseState.currentRearDrop = targetRear
			updateVehiclePose()
			poseState.isDeployed = deploying
			poseState.isAnimating = false
			if btnDeploy then
				btnDeploy.Text = poseState.isDeployed and "DEPLOYED" or "DEPLOY"
				btnDeploy.BackgroundColor3 = poseState.isDeployed and Color3.fromRGB(180, 30, 30) or Color3.fromRGB(30, 60, 110)
			end
		end
	end)
end

if btnDeploy then
	local deployBtnConn = btnDeploy.MouseButton1Click:Connect(function()
		if poseState.isAnimating then
			return
		end
		runDeploySequence(not poseState.isDeployed)
	end)
	table.insert(runtimeConnections, deployBtnConn)
end

sharedData.part3Bridge = {
	wheelClusters = wheelClusters,
	poseState = poseState,
	sampleFourCornerTerrain = sampleFourCornerTerrain,
	updateVehiclePose = updateVehiclePose
}local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local sharedData = (getgenv and getgenv()._DominatorShared) or _G.DominatorShared
if not sharedData or not sharedData.part3Bridge then
	return
end

local bridge = sharedData.part3Bridge
local wheelClusters = bridge.wheelClusters
local poseState = bridge.poseState
local sampleFourCornerTerrain = bridge.sampleFourCornerTerrain
local updateVehiclePose = bridge.updateVehiclePose

local stateRef = _G.D1DriveStateRef
local character = sharedData.character
local container = sharedData.container
local groundY = sharedData.groundY
local frontSign = sharedData.frontSign
local beamAttachments = sharedData.beamAttachments
local cabinAtt = sharedData.cabinAtt
local tpTool = sharedData.tpTool
local deleteTool = sharedData.deleteTool
local deploySound = sharedData.deploySound
local undeploySound = sharedData.undeploySound
local startupSound = sharedData.startupSound
local idleSound = sharedData.idleSound
local interiorEQ = sharedData.interiorEQ
local runtimeConnections = sharedData.runtimeConnections
local activeSeatExits = sharedData.activeSeatExits
local screenGui = sharedData.screenGui
local speedText = sharedData.speedText
local restoreExternalGuis = sharedData.restoreExternalGuis

local keyDownConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not sharedData.isDriverSeated or sharedData.engineOff then return end
	if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then
		stateRef.reverse = false
		stateRef.forward = true
	elseif input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.Down then
		stateRef.forward = false
		stateRef.reverse = true
	elseif input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left then
		stateRef.left = true
	elseif input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right then
		stateRef.right = true
	elseif input.KeyCode == Enum.KeyCode.Space then
		stateRef.brake = true
	end
end)
table.insert(runtimeConnections, keyDownConn)

local keyUpConn = UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.Up then
		stateRef.forward = false
	elseif input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.Down then
		stateRef.reverse = false
	elseif input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left then
		stateRef.left = false
	elseif input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right then
		stateRef.right = false
	elseif input.KeyCode == Enum.KeyCode.Space then
		stateRef.brake = false
	end
end)
table.insert(runtimeConnections, keyUpConn)

local maxForwardSpeed = 105
local maxReverseSpeed = 35
local studsPerMph = 1.467
local groundOffsetFromOrigin = sharedData.vehicleOriginCF.Position.Y - groundY

local initialGroundY, initialPitch, initialRoll = sampleFourCornerTerrain(sharedData.vehicleOriginCF)
if initialGroundY then
	poseState.terrainPitch = initialPitch
	poseState.terrainRoll = initialRoll
	local curCF = sharedData.vehicleOriginCF
	sharedData.vehicleOriginCF = CFrame.new(curCF.Position.X, initialGroundY + groundOffsetFromOrigin, curCF.Position.Z) * (curCF - curCF.Position)
end
updateVehiclePose()

local driveLoopConn = RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.05)

	local speed = stateRef.currentSpeed
	local absSpeed = math.abs(speed)

	if poseState.isDeployed or poseState.isAnimating then
		speed = 0
	elseif sharedData.isDriverSeated and not sharedData.engineOff then
		if stateRef.brake then
			if speed > 0 then
				speed = math.max(0, speed - 75 * dt)
			elseif speed < 0 then
				speed = math.min(0, speed + 75 * dt)
			end
		elseif stateRef.forward then
			if speed < 0 then
				speed = math.min(0, speed + 85 * dt)
			else
				local torqueCurve = math.clamp(1.15 - ((speed / maxForwardSpeed) ^ 1.35) * 0.92, 0.14, 1.15)
				speed = math.min(maxForwardSpeed, speed + (24 * torqueCurve * dt))
			end
		elseif stateRef.reverse then
			if speed > 0 then
				speed = math.max(0, speed - 85 * dt)
			else
				local revCurve = math.clamp(1.0 - (absSpeed / maxReverseSpeed) * 0.7, 0.25, 1.0)
				speed = math.max(-maxReverseSpeed, speed - (18 * revCurve * dt))
			end
		else
			local drag = 6.5 + (absSpeed * 0.11)
			if speed > 0 then
				speed = math.max(0, speed - drag * dt)
			elseif speed < 0 then
				speed = math.min(0, speed + drag * dt)
			end
		end
	else
		local drag = 12 + (absSpeed * 0.15)
		if speed > 0 then
			speed = math.max(0, speed - drag * dt)
		elseif speed < 0 then
			speed = math.min(0, speed + drag * dt)
		end
	end

	stateRef.currentSpeed = speed
	absSpeed = math.abs(speed)
	if speedText then
		speedText.Text = string.format("%03d", math.abs(math.floor(speed + 0.5)))
	end

	if idleSound and idleSound.IsPlaying then
		local gearSpan = maxForwardSpeed / 5
		local gearNum = math.min(5, math.floor(absSpeed / gearSpan) + 1)
		local gearProgress = (absSpeed % gearSpan) / gearSpan
		local targetPlayback = 0.85 + (gearProgress * 0.55) + ((gearNum - 1) * 0.08)
		if not stateRef.forward and not stateRef.reverse and absSpeed < 1.5 then
			targetPlayback = 0.85
		end
		idleSound.PlaybackSpeed = idleSound.PlaybackSpeed + (targetPlayback - idleSound.PlaybackSpeed) * math.min(1, dt * 8)
		idleSound.Volume = 0.85 + (absSpeed / maxForwardSpeed) * 0.45

		local cam = Workspace.CurrentCamera
		local head = character and character:FindFirstChild("Head")
		local isFP = cam and head and (cam.CFrame.Position - head.Position).Magnitude < 1.8
		if interiorEQ then
			interiorEQ.HighGain = isFP and -16 or 0
			interiorEQ.MidGain = isFP and -6 or 0
		end
	end

	local targetSteer = 0
	if sharedData.isDriverSeated and not sharedData.engineOff then
		if stateRef.left then
			targetSteer = 1
		elseif stateRef.right then
			targetSteer = -1
		end
	end

	local steerResponse = (targetSteer == 0) and 6.5 or 4.8
	poseState.steerAngle = poseState.steerAngle + (targetSteer - poseState.steerAngle) * math.min(1, dt * steerResponse)

	local speedSteerScale = math.clamp(1 - (absSpeed / maxForwardSpeed) * 0.58, 0.42, 1.0)
	local baseMaxLock = math.rad(34) * speedSteerScale
	local rawLock = poseState.steerAngle * baseMaxLock

	if rawLock > 0 then
		poseState.currentSteerLeft = rawLock * 1.12
		poseState.currentSteerRight = rawLock * 0.88
	elseif rawLock < 0 then
		poseState.currentSteerLeft = rawLock * 0.88
		poseState.currentSteerRight = rawLock * 1.12
	else
		poseState.currentSteerLeft = 0
		poseState.currentSteerRight = 0
	end

	if math.abs(speed) > 0.05 then
		local linearStudsPerSec = speed * studsPerMph
		local moveStep = linearStudsPerSec * dt

		local turnRate = math.rad(52) * speedSteerScale * math.clamp(absSpeed / 12, 0, 1)
		local dirSign = speed >= 0 and 1 or -1
		local yawDelta = poseState.steerAngle * turnRate * dt * dirSign

		local localForward = Vector3.new(0, 0, -frontSign)
		local curOrigin = sharedData.vehicleOriginCF
		local currentPos = curOrigin.Position
		local currentRotOnly = curOrigin - currentPos
		local newRot = currentRotOnly * CFrame.Angles(0, yawDelta, 0)
		local tiltedRot = newRot * CFrame.Angles(poseState.terrainPitch, 0, poseState.terrainRoll)
		local forwardWorld = tiltedRot:VectorToWorldSpace(localForward)
		local nextPos = currentPos + (forwardWorld * moveStep)

		local probeCF = CFrame.new(nextPos) * newRot
		local avgGroundY, targetPitch, targetRoll = sampleFourCornerTerrain(probeCF)

		local nextY = nextPos.Y
		if avgGroundY then
			local targetY = avgGroundY + groundOffsetFromOrigin
			nextY = currentPos.Y + (targetY - currentPos.Y) * math.min(1, dt * 16)
			poseState.terrainPitch = poseState.terrainPitch + (targetPitch - poseState.terrainPitch) * math.min(1, dt * 12)
			poseState.terrainRoll = poseState.terrainRoll + (targetRoll - poseState.terrainRoll) * math.min(1, dt * 12)
		end

		sharedData.vehicleOriginCF = CFrame.new(nextPos.X, nextY, nextPos.Z) * newRot

		local avgRadius = 1.6
		if #wheelClusters > 0 then
			local rSum = 0
			for _, c in ipairs(wheelClusters) do
				rSum = rSum + c.radius
			end
			avgRadius = rSum / #wheelClusters
		end
		poseState.wheelSpinAngle = (poseState.wheelSpinAngle + (moveStep / math.max(avgRadius, 0.5))) % (math.pi * 2)
	end

	updateVehiclePose()
end)
table.insert(runtimeConnections, driveLoopConn)

local cleanupFn = function()
	if poseState.activeDeployConn then
		poseState.activeDeployConn:Disconnect()
		poseState.activeDeployConn = nil
	end
	if sharedData.uiHidden and restoreExternalGuis then
		restoreExternalGuis()
	end
	for _, exitFn in ipairs(activeSeatExits) do
		pcall(exitFn)
	end
	for _, conn in ipairs(runtimeConnections) do
		if conn and conn.Connected then
			conn:Disconnect()
		end
	end
	for _, att in ipairs(beamAttachments) do
		if att and att.Parent then
			att:Destroy()
		end
	end
	if cabinAtt and cabinAtt.Parent then
		cabinAtt:Destroy()
	end
	if deploySound and deploySound.Parent then
		deploySound:Destroy()
	end
	if undeploySound and undeploySound.Parent then
		undeploySound:Destroy()
	end
	if startupSound and startupSound.Parent then
		startupSound:Destroy()
	end
	if idleSound and idleSound.Parent then
		idleSound:Destroy()
	end
	if tpTool and tpTool.Parent then
		tpTool:Destroy()
	end
	if deleteTool and deleteTool.Parent then
		deleteTool:Destroy()
	end
	if screenGui and screenGui.Parent then
		screenGui:Destroy()
	end
	if container and container.Parent then
		container:Destroy()
	end
end

if getgenv then
	getgenv()._DominatorCleanup = cleanupFn
end

if deleteTool then
	local delConn = deleteTool.Activated:Connect(function()
		cleanupFn()
		_G.DominatorShared = nil
		if getgenv then
			getgenv()._DominatorShared = nil
			getgenv()._DominatorCleanup = nil
		end
	end)
	table.insert(runtimeConnections, delConn)
end
