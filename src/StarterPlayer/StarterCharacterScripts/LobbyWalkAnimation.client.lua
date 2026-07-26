local WALK_ANIMATION_ID = "rbxassetid://111229996591594"

local MOVEMENT_ANIMATIONS = {
	walk = "WalkAnim",
	run = "RunAnim",
}

local character = script.Parent

local function setWalkAnimation(animation: Instance)
	if animation:IsA("Animation") then
		animation.AnimationId = WALK_ANIMATION_ID
	end
end

local function getOrCreateAnimationSlot(animateScript: Instance, slotName: string): Instance
	local slot = animateScript:FindFirstChild(slotName)
	if slot then
		return slot
	end

	local newSlot = Instance.new("Folder")
	newSlot.Name = slotName
	newSlot.Parent = animateScript
	return newSlot
end

local function applyWalkAnimation(animateScript: Instance, slotName: string, fallbackAnimationName: string)
	local slot = getOrCreateAnimationSlot(animateScript, slotName)
	local hasAnimation = false

	for _, descendant in slot:GetDescendants() do
		if descendant:IsA("Animation") then
			hasAnimation = true
			setWalkAnimation(descendant)
		end
	end

	if not hasAnimation then
		local animation = Instance.new("Animation")
		animation.Name = fallbackAnimationName
		animation.AnimationId = WALK_ANIMATION_ID
		animation.Parent = slot
	end

	slot.DescendantAdded:Connect(setWalkAnimation)
end

local animateScript = character:WaitForChild("Animate", 10)
if not animateScript then
	warn("Animate script not found to apply lobby walk animation.")
	return
end

for slotName, fallbackAnimationName in MOVEMENT_ANIMATIONS do
	applyWalkAnimation(animateScript, slotName, fallbackAnimationName)
end

animateScript.ChildAdded:Connect(function(child)
	local fallbackAnimationName = MOVEMENT_ANIMATIONS[child.Name]
	if fallbackAnimationName then
		applyWalkAnimation(animateScript, child.Name, fallbackAnimationName)
	end
end)
