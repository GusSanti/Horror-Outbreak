local Workspace = game:GetService("Workspace")

local BLINK_INTERVAL = 30
local INITIAL_DELAY = 2
local LIGHT_PART_NAMES = { "Light1", "Light2" }
local OFF_TRANSPARENCY = 1
local MIN_VISIBLE_INTENSITY = 0.03

local function waitForPath(parent, path)
	local current = parent

	for _, childName in ipairs(path) do
		current = current:WaitForChild(childName)
	end

	return current
end

local function waitForDescendant(parent, descendantName)
	local descendant = parent:FindFirstChild(descendantName, true)

	while not descendant do
		local addedDescendant = parent.DescendantAdded:Wait()

		if addedDescendant.Name == descendantName then
			descendant = addedDescendant
		else
			descendant = parent:FindFirstChild(descendantName, true)
		end
	end

	return descendant
end

local function collectLightParts(lightGroup)
	local lightParts = {}

	for _, partName in ipairs(LIGHT_PART_NAMES) do
		local part = waitForDescendant(lightGroup, partName)

		if part:IsA("BasePart") then
			table.insert(lightParts, {
				instance = part,
				originalTransparency = part.Transparency,
			})
		else
			warn("LobbyBlinkEffect: " .. part:GetFullName() .. " precisa ser uma BasePart para piscar.")
		end
	end

	return lightParts
end

local function collectLights(lightGroup)
	local attachment = lightGroup:WaitForChild("Part"):WaitForChild("Attachment")
	local lightNames = { "PointLight", "SpotLight" }
	local lights = {}

	for _, lightName in ipairs(lightNames) do
		local light = attachment:WaitForChild(lightName)

		if light:IsA("PointLight") or light:IsA("SpotLight") then
			table.insert(lights, {
				instance = light,
				originalBrightness = light.Brightness,
				originalEnabled = light.Enabled,
			})
		else
			warn("LobbyBlinkEffect: " .. light:GetFullName() .. " precisa ser PointLight ou SpotLight.")
		end
	end

	return lights
end

local function collectLightGroups(blinkEffect)
	local lightGroups = {}

	for _, child in ipairs(blinkEffect:GetChildren()) do
		if child:FindFirstChild("Part") then
			table.insert(lightGroups, child)
		end
	end

	if #lightGroups == 0 and blinkEffect:FindFirstChild("Part") then
		table.insert(lightGroups, blinkEffect)
	end

	table.sort(lightGroups, function(left, right)
		local leftNumber = tonumber(left.Name:match("%d+"))
		local rightNumber = tonumber(right.Name:match("%d+"))

		if leftNumber and rightNumber and leftNumber ~= rightNumber then
			return leftNumber < rightNumber
		end

		return left.Name < right.Name
	end)

	return lightGroups
end

local function buildFixture(lightGroup)
	return {
		name = lightGroup.Name,
		lightParts = collectLightParts(lightGroup),
		lights = collectLights(lightGroup),
		random = Random.new(),
	}
end

local function setIntensity(lightParts, lights, intensity)
	intensity = math.clamp(intensity, 0, 1)

	for _, lightPartData in ipairs(lightParts) do
		local part = lightPartData.instance
		local originalTransparency = lightPartData.originalTransparency

		part.Transparency = OFF_TRANSPARENCY - ((OFF_TRANSPARENCY - originalTransparency) * intensity)
	end

	for _, lightData in ipairs(lights) do
		local light = lightData.instance

		light.Brightness = lightData.originalBrightness * intensity
		light.Enabled = lightData.originalEnabled and intensity > MIN_VISIBLE_INTENSITY
	end
end

local function restoreOriginalState(lightParts, lights)
	for _, lightPartData in ipairs(lightParts) do
		lightPartData.instance.Transparency = lightPartData.originalTransparency
	end

	for _, lightData in ipairs(lights) do
		lightData.instance.Brightness = lightData.originalBrightness
		lightData.instance.Enabled = lightData.originalEnabled
	end
end

local function flickerOnce(fixture)
	local lightParts = fixture.lightParts
	local lights = fixture.lights
	local fixtureRandom = fixture.random
	local pulses = fixtureRandom:NextInteger(5, 9)

	for _ = 1, pulses do
		local failureIntensity = fixtureRandom:NextNumber(0, 0.35)

		if fixtureRandom:NextNumber() < 0.45 then
			failureIntensity = 0
		end

		setIntensity(lightParts, lights, failureIntensity)
		task.wait(fixtureRandom:NextNumber(0.035, 0.14))

		setIntensity(lightParts, lights, fixtureRandom:NextNumber(0.65, 1))
		task.wait(fixtureRandom:NextNumber(0.025, 0.11))
	end

	if fixtureRandom:NextNumber() < 0.35 then
		setIntensity(lightParts, lights, 0)
		task.wait(fixtureRandom:NextNumber(0.18, 0.32))
		setIntensity(lightParts, lights, fixtureRandom:NextNumber(0.25, 0.5))
		task.wait(fixtureRandom:NextNumber(0.05, 0.12))
	end

	restoreOriginalState(lightParts, lights)
end

local blinkEffect = waitForPath(Workspace, { "Map", "Lighting", "BlinkEffect" })
local lightGroups = collectLightGroups(blinkEffect)
local fixtures = {}

for _, lightGroup in ipairs(lightGroups) do
	local fixture = buildFixture(lightGroup)

	restoreOriginalState(fixture.lightParts, fixture.lights)
	table.insert(fixtures, fixture)
end

for index, fixture in ipairs(fixtures) do
	local staggerDelay = ((index - 1) / #fixtures) * BLINK_INTERVAL

	task.spawn(function()
		task.wait(INITIAL_DELAY + staggerDelay)

		local nextBlinkTime = os.clock()

		while true do
			flickerOnce(fixture)

			nextBlinkTime = nextBlinkTime + BLINK_INTERVAL

			if nextBlinkTime < os.clock() then
				nextBlinkTime = os.clock() + BLINK_INTERVAL
			end

			task.wait(math.max(0, nextBlinkTime - os.clock()))
		end
	end)
end
