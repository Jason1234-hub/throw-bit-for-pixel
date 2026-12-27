--!strict
-- Throwing animation made in code (no uploaded animation needed).
-- Blends the right arm over whatever Roblox's own animations are doing. R15 and R6.
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local ThrowAnim = {}

type Pose = { angle: number, weight: number, toAngle: number, toWeight: number, speed: number, version: number }
local poses: { [Model]: Pose } = {}

local COCKED = math.rad(170) -- arm straight up; keep below 180 or the blend flips direction
local FOLLOW = math.rad(35) -- arm swung through to the front

local function set(character: Model, angle: number, weight: number, speed: number): Pose
	local p = poses[character]
	if not p then
		p = { angle = math.rad(90), weight = 0, toAngle = 0, toWeight = 0, speed = 0, version = 0 }
		poses[character] = p
	end
	p.toAngle, p.toWeight, p.speed = angle, weight, speed
	p.version += 1
	return p
end

-- Arm goes back and stays there.
function ThrowAnim.windUp(character: Model)
	set(character, COCKED, 1, 14)
end

function ThrowAnim.relax(character: Model)
	set(character, FOLLOW, 0, 8)
end

-- Winds up, swings, and returns at the moment the Bit leaves the hand.
function ThrowAnim.throw(character: Model?)
	if not character then
		task.wait(Config.WINDUP_SECONDS)
		return
	end
	set(character, COCKED, 1, 18)
	task.wait(Config.WINDUP_SECONDS * 0.7)
	local p = set(character, FOLLOW, 1, 26)
	local version = p.version
	task.wait(Config.WINDUP_SECONDS * 0.3)
	task.delay(0.35, function()
		if poses[character] == p and p.version == version then
			ThrowAnim.relax(character)
		end
	end)
end

-- Every frame, after Roblox has applied its walking and idle animations.
RunService.PreSimulation:Connect(function(dt)
	for character, p in poses do
		local blend = 1 - math.exp(-p.speed * dt)
		p.angle += (p.toAngle - p.angle) * blend
		p.weight += (p.toWeight - p.weight) * blend
		if not character.Parent or (p.toWeight == 0 and p.weight < 0.02) then
			poses[character] = nil
			continue
		end
		local joint = character:FindFirstChild("RightShoulder", true)
		local pose = CFrame.Angles(p.angle, 0, 0)
		if not joint then -- R6 joints are turned sideways
			joint = character:FindFirstChild("Right Shoulder", true)
			pose = CFrame.Angles(0, 0, p.angle)
		end
		-- Newer avatars use AnimationConstraint where older ones use Motor6D.
		if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
			joint.Transform = joint.Transform:Lerp(pose, p.weight)
		end
	end
end)

return ThrowAnim
