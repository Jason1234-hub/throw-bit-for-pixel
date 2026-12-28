--!strict
-- Full-body throwing animation made in code (no uploaded animation needed).
-- Aim stance -> coil with the knee up -> step -> whip and release -> follow-through.
-- Blends over whatever Roblox's own animations are doing. Works on R15 and R6.
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local ThrowAnim = {}

type Pose = { [string]: CFrame }
type Key = { at: number, pose: Pose, ease: (number) -> number }
type State = {
	joints: { [string]: Instance }, root: BasePart?, r6: boolean,
	mode: string, clock: number, weight: number, now: Pose, from: Pose, version: number,
}
local states: { [Model]: State } = {}

---------------------------------------------------------------- Poses (degrees; the character looks along -Z)
local function turn(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
-- raise: 0 hangs down, 90 straight out. forward: swings it to the front. twist: rolls the forearm up (-) or down (+).
local function rightArm(forward: number, raise: number, twist: number): CFrame
	return turn(0, forward, 0) * turn(0, 0, raise) * turn(0, twist, 0)
end
local function leftArm(forward: number, raise: number, twist: number): CFrame
	return turn(0, -forward, 0) * turn(0, 0, -raise) * turn(0, -twist, 0)
end
-- Hips, chest and head together. lean: toward the target (+) or away from it (-). The head keeps facing the target.
local function body(pose: Pose, offset: Vector3, hips: number, chest: number, lean: number): Pose
	pose.Root = CFrame.new(offset) * turn(0, hips, 0)
	pose.Waist = turn(0, -hips, 0) * turn(-lean, 0, 0) * turn(0, hips + chest, 0)
	pose.Neck = turn(0, -(hips + chest) * 0.85, 0) * turn(lean * 0.6, 0, 0)
	return pose
end

local AIM = body({
	RightShoulder = rightArm(-15, 85, -105), RightElbow = turn(100, 0, 0), RightWrist = turn(-15, 0, 0),
	LeftShoulder = leftArm(5, 88, 0), LeftElbow = turn(8, 0, 0),
	RightHip = turn(28, 0, 12), RightKnee = turn(-52, 0, 0), RightAnkle = turn(24, 0, -12),
	LeftHip = turn(22, 0, -16), LeftKnee = turn(-42, 0, 0), LeftAnkle = turn(20, 0, 16),
}, Vector3.new(0, -0.3, 0.25), -50, -25, -6)

local COIL = body({
	RightShoulder = rightArm(-30, 80, -95), RightElbow = turn(115, 0, 0), RightWrist = turn(-25, 0, 0),
	LeftShoulder = leftArm(15, 105, 0), LeftElbow = turn(15, 0, 0),
	RightHip = turn(16, 0, 4), RightKnee = turn(-30, 0, 0), RightAnkle = turn(14, 0, -4),
	LeftHip = turn(95, 0, 0), LeftKnee = turn(-105, 0, 0), LeftAnkle = turn(-15, 0, 0),
}, Vector3.new(0, -0.1, 0.5), -65, -30, -16)

local STEP = body({
	RightShoulder = rightArm(-30, 98, -130), RightElbow = turn(95, 0, 0), RightWrist = turn(-35, 0, 0),
	LeftShoulder = leftArm(30, 80, 0), LeftElbow = turn(30, 0, 0),
	RightHip = turn(0, 35, 0) * turn(-24, 0, 0), RightKnee = turn(-22, 0, 0), RightAnkle = turn(18, 0, 0),
	LeftHip = turn(0, 35, 0) * turn(44, 0, 0), LeftKnee = turn(-22, 0, 0), LeftAnkle = turn(-10, 0, 0),
}, Vector3.new(0, -0.28, -0.5), -35, -45, -10)

local RELEASE = body({
	RightShoulder = rightArm(40, 152, -75), RightElbow = turn(12, 0, 0), RightWrist = turn(20, 0, 0),
	LeftShoulder = leftArm(-20, 25, 0), LeftElbow = turn(100, 0, 0),
	RightHip = turn(-38, 0, 0), RightKnee = turn(-25, 0, 0), RightAnkle = turn(-15, 0, 0),
	LeftHip = turn(42, 0, 0), LeftKnee = turn(-40, 0, 0), LeftAnkle = turn(0, 0, 0),
}, Vector3.new(0, -0.3, -1.1), 10, 20, 12)

local FOLLOW = body({
	RightShoulder = turn(0, 45, 0) * turn(38, 0, 0), RightElbow = turn(25, 0, 0), RightWrist = turn(25, 0, 0),
	LeftShoulder = leftArm(-45, 45, 0), LeftElbow = turn(45, 0, 0),
	RightHip = turn(-30, 0, 0), RightKnee = turn(-70, 0, 0), RightAnkle = turn(-25, 0, 0),
	LeftHip = turn(48, 0, 0), LeftKnee = turn(-56, 0, 0), LeftAnkle = turn(10, 0, 0),
}, Vector3.new(0, -0.32, -1.3), 25, 30, 40)

-- Overclock exercise: presses up and down.
local PRESS_LOW = body({
	RightShoulder = rightArm(20, 50, -90), RightElbow = turn(125, 0, 0),
	LeftShoulder = leftArm(20, 50, -90), LeftElbow = turn(125, 0, 0),
	RightHip = turn(38, 0, 8), RightKnee = turn(-70, 0, 0), RightAnkle = turn(30, 0, -8),
	LeftHip = turn(38, 0, -8), LeftKnee = turn(-70, 0, 0), LeftAnkle = turn(30, 0, 8),
}, Vector3.new(0, -0.42, 0), 0, 0, 4)
local PRESS_HIGH = body({
	RightShoulder = rightArm(0, 168, -90), RightElbow = turn(8, 0, 0),
	LeftShoulder = leftArm(0, 168, -90), LeftElbow = turn(8, 0, 0),
	RightHip = turn(0, 0, 8), RightAnkle = turn(0, 0, -8), LeftHip = turn(0, 0, -8), LeftAnkle = turn(0, 0, 8),
}, Vector3.new(0, 0, 0), 0, 0, -3)

local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end
local function speedUp(t: number): number
	return t * t
end
local function slowDown(t: number): number
	return 1 - (1 - t) ^ 3
end

local W = Config.WINDUP_SECONDS
local KEYS: { Key } = {
	{ at = W * 0.45, pose = COIL, ease = smooth },
	{ at = W * 0.76, pose = STEP, ease = smooth },
	{ at = W, pose = RELEASE, ease = speedUp },
	{ at = W + 0.32, pose = FOLLOW, ease = slowDown },
}
ThrowAnim.STEP_AT = W * 0.76 -- the front foot lands
local HOLD_UNTIL = W + 0.65

---------------------------------------------------------------- Playing them
local JOINTS = { "Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow",
	"RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
local R6_NAMES: { [string]: string } = {
	RootJoint = "Root", ["Right Shoulder"] = "RightShoulder", ["Left Shoulder"] = "LeftShoulder",
	["Right Hip"] = "RightHip", ["Left Hip"] = "LeftHip",
}
local LOWER: { [string]: boolean } = {
	Root = true, RightHip = true, RightKnee = true, RightAnkle = true, LeftHip = true, LeftKnee = true, LeftAnkle = true,
}

local function start(character: Model, mode: string): State
	local s = states[character]
	if not s then
		local joints: { [string]: Instance } = {}
		for _, d in character:GetDescendants() do
			-- Newer avatars use AnimationConstraint where older ones use Motor6D.
			if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
				joints[R6_NAMES[d.Name] or d.Name] = d
			end
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		s = {
			joints = joints, root = if root and root:IsA("BasePart") then root else nil,
			r6 = character:FindFirstChild("Torso") ~= nil,
			mode = mode, clock = 0, weight = 0, now = {}, from = {}, version = 0,
		}
		states[character] = s
	end
	s.mode, s.clock, s.from = mode, 0, table.clone(s.now)
	s.version += 1
	return s
end

-- Takes the aiming stance and stays in it.
function ThrowAnim.windUp(character: Model)
	start(character, "aim")
end

function ThrowAnim.train(character: Model)
	start(character, "train")
end

function ThrowAnim.relax(character: Model)
	if states[character] then
		start(character, "relax")
	end
end

-- Plays the whole throw, and returns at the moment the Bit leaves the hand.
function ThrowAnim.throw(character: Model?)
	if character then
		start(character, "throw")
	end
	task.wait(W)
end

local function mix(from: Pose, to: Pose, t: number, out: Pose)
	for _, name in JOINTS do
		out[name] = (from[name] or CFrame.identity):Lerp(to[name] or CFrame.identity, t)
	end
end

local function step(s: State, dt: number)
	s.clock += dt
	if s.mode == "aim" then
		mix(s.from, AIM, smooth(math.min(s.clock / 0.25, 1)), s.now)
		-- Rocks gently on the back foot, so waiting on the meter does not look frozen.
		local rock = math.sin(s.clock * 5)
		s.now.Waist *= turn(0, rock * 4, 0)
		s.now.RightShoulder *= turn(0, rock * 6, 0)
	elseif s.mode == "train" then -- one press a second, together with the Power
		mix(PRESS_LOW, PRESS_HIGH, smooth(0.5 - 0.5 * math.cos(s.clock * math.pi * 2)), s.now)
	elseif s.mode == "throw" then
		local from, begun = s.from, 0
		for _, key in KEYS do
			if s.clock < key.at then
				mix(from, key.pose, key.ease((s.clock - begun) / (key.at - begun)), s.now)
				break
			end
			from, begun = key.pose, key.at
		end
		if s.clock >= HOLD_UNTIL then
			s.mode = "relax"
		elseif s.clock >= KEYS[#KEYS].at then
			mix(FOLLOW, FOLLOW, 1, s.now)
		end
	end
	local toWeight = if s.mode == "relax" then 0 else 1
	s.weight += (toWeight - s.weight) * (1 - math.exp(-(if toWeight == 0 then 7 else 22) * dt))
end

-- Turns a pose into this joint's own axes (R6 joints are mounted sideways).
local function apply(joint: Instance, pose: CFrame, weight: number)
	if joint:IsA("Motor6D") then
		local mount = joint.C0.Rotation
		joint.Transform = joint.Transform:Lerp(mount:Inverse() * pose * mount, weight)
	elseif joint:IsA("AnimationConstraint") then
		local mount = if joint.Attachment0 then joint.Attachment0.CFrame.Rotation else CFrame.identity
		joint.Transform = joint.Transform:Lerp(mount:Inverse() * pose * mount, weight)
	end
end

-- Every frame, after Roblox has applied its walking and idle animations.
RunService.PreSimulation:Connect(function(dt)
	for character, s in states do
		step(s, dt)
		if not character.Parent or (s.mode == "relax" and s.weight < 0.02) then
			states[character] = nil
			continue
		end
		local speed, size = 0, 1
		if s.root then
			local v = s.root.AssemblyLinearVelocity
			speed, size = Vector3.new(v.X, 0, v.Z).Magnitude, s.root.Size.Y / 2
		end
		local planted = 1 - math.clamp(speed / 8, 0, 1) -- while walking, the legs belong to the walk
		for name, joint in s.joints do
			local pose = s.now[name]
			if pose then
				if name == "Root" then
					if s.r6 then -- no waist to turn or lean with
						pose *= (s.now.Waist or CFrame.identity):Lerp(CFrame.identity, 0.5)
					end
					pose = pose.Rotation + pose.Position * size
				end
				apply(joint, pose, s.weight * (if LOWER[name] then planted else 1))
			end
		end
	end
end)

return ThrowAnim
