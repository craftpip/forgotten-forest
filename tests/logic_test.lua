--[[
	Headless logic test for src/MovementClient.client.lua

	Runs the real game script against a small Roblox mock so the movement state
	machine can be verified without opening Studio.

	Usage: lua5.4 tests/logic_test.lua
]]

local HERE = (arg and arg[0] or ""):match("^(.*)/[^/]*$") or "."
local SOURCE = HERE .. "/../src/MovementClient.client.lua"

-- Lua 5.4 compatibility for Luau-only bits -------------------------------

math.clamp = function(v, lo, hi)
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

task = { spawn = function(fn, ...) fn(...) end }

-- Instances ---------------------------------------------------------------

local InstanceMethods = {}

function InstanceMethods:FindFirstChild(name, recursive)
	for _, child in ipairs(rawget(self, "Children")) do
		if child.Name == name then
			return child
		end
	end
	if recursive then
		for _, child in ipairs(rawget(self, "Children")) do
			local found = child:FindFirstChild(name, true)
			if found then
				return found
			end
		end
	end
	return nil
end

function InstanceMethods:FindFirstChildOfClass(class)
	for _, child in ipairs(rawget(self, "Children")) do
		if child.ClassName == class then
			return child
		end
	end
	return nil
end

function InstanceMethods:GetChildren()
	return rawget(self, "Children")
end

function InstanceMethods:IsA(class)
	if self.ClassName == class then
		return true
	end
	local isa = rawget(self, "__isa")
	return isa ~= nil and isa[class] == true
end

function InstanceMethods:WaitForChild(name)
	return self:FindFirstChild(name) or error("WaitForChild timed out: " .. tostring(name))
end

function InstanceMethods:GetAttribute(name)
	local attrs = rawget(self, "Attributes")
	if not attrs then
		return nil
	end
	return attrs[name]
end

function InstanceMethods:SetAttribute(name, value)
	local attrs = rawget(self, "Attributes")
	if not attrs then
		attrs = {}
		rawset(self, "Attributes", attrs)
	end
	attrs[name] = value
end

function InstanceMethods:GetPlayingAnimationTracks()
	return rawget(self, "Tracks") or {}
end

function InstanceMethods:AdjustSpeed(speed)
	rawset(self, "Speed", speed)
end

function InstanceMethods:AdjustWeight(weight)
	rawset(self, "Weight", weight)
end

function InstanceMethods:SetStateEnabled(state, enabled)
	local states = rawget(self, "States")
	if not states then
		states = {}
		rawset(self, "States", states)
	end
	states[state] = enabled
end

local InstanceMT = {}

InstanceMT.__index = function(self, key)
	local method = InstanceMethods[key]
	if method then
		return method
	end
	return rawget(self, key)
end

InstanceMT.__newindex = function(self, key, value)
	if key == "Parent" then
		local old = rawget(self, "Parent")
		if old then
			local siblings = rawget(old, "Children")
			if siblings then
				for i, child in ipairs(siblings) do
					if child == self then
						table.remove(siblings, i)
						break
					end
				end
			end
		end
		rawset(self, key, value)
		local children = value and rawget(value, "Children")
		if children then
			table.insert(children, self)
		end
	else
		rawset(self, key, value)
	end
end

local function newInstance(className)
	local self = setmetatable({}, InstanceMT)
	rawset(self, "ClassName", className)
	rawset(self, "Name", className)
	rawset(self, "Children", {})
	if className == "TextButton" then
		rawset(self, "MouseButton1Click", {
			handlers = {},
			Connect = function(signal, fn)
				table.insert(signal.handlers, fn)
			end,
		})
	end
	return self
end

local Instance = {
	new = function(className, parent)
		local inst = newInstance(className)
		if parent then
			inst.Parent = parent
		end
		return inst
	end,
}

-- Math types --------------------------------------------------------------

local Vector3MT = {}
Vector3MT.__index = Vector3MT

local function vec3(x, y, z)
	x, y, z = x or 0, y or 0, z or 0
	return setmetatable({
		X = x,
		Y = y,
		Z = z,
		Magnitude = math.sqrt(x * x + y * y + z * z),
	}, Vector3MT)
end

function Vector3MT:Lerp(other, alpha)
	return vec3(
		self.X + (other.X - self.X) * alpha,
		self.Y + (other.Y - self.Y) * alpha,
		self.Z + (other.Z - self.Z) * alpha
	)
end

local Vector3 = {
	new = vec3,
	zero = vec3(0, 0, 0),
}

local CFrameMT = {}
CFrameMT.__index = CFrameMT
CFrameMT.__mul = function(a, b)
	return setmetatable({ rotation = (a.rotation or 0) + 1, composed = true }, CFrameMT)
end

local function newCFrame()
	return setmetatable({ rotation = 0 }, CFrameMT)
end

local CFrame = {
	new = newCFrame,
	Angles = function()
		return setmetatable({ rotation = 1, angle = true }, CFrameMT)
	end,
}

local function color3(r, g, b)
	return { R = r, G = g, B = b }
end

local Color3 = {
	new = color3,
	fromRGB = function(r, g, b)
		return color3(r / 255, g / 255, b / 255)
	end,
}

local function udim(scale, offset)
	return { Scale = scale, Offset = offset }
end

local UDim = { new = udim }
local UDim2 = {
	new = function(xs, xo, ys, yo)
		return { X = udim(xs, xo), Y = udim(ys, yo) }
	end,
	fromScale = function(x, y)
		return { X = udim(x, 0), Y = udim(y, 0) }
	end,
}

local Vector2 = {
	new = function(x, y)
		return { X = x, Y = y }
	end,
}

local Enum = setmetatable({}, {
	__index = function(self, group)
		local g = setmetatable({}, {
			__index = function(_, key)
				return group .. "." .. key
			end,
		})
		self[group] = g
		return g
	end,
})

local function seqKeypoint(t, v)
	return { Time = t, Value = v }
end

local stubClass = {
	new = function(...)
		return { args = { ... } }
	end,
}

local NumberSequence = stubClass
local NumberRange = stubClass
local ColorSequence = stubClass
local NumberSequenceKeypoint = { new = seqKeypoint }

-- Signals and services ----------------------------------------------------

local function newSignal()
	local signal = { handlers = {} }
	function signal:Connect(fn)
		table.insert(self.handlers, fn)
		return { Disconnect = function() end }
	end
	function signal:Fire(...)
		for _, fn in ipairs(self.handlers) do
			fn(...)
		end
	end
	return signal
end

local keys = {}
local UserInputService = {
	InputBegan = newSignal(),
	IsKeyDown = function(_, keyCode)
		return keys[keyCode] == true
	end,
}

local RenderStepped = newSignal()
local RunService = { RenderStepped = RenderStepped }

local Camera = newInstance("Camera")
Camera.FieldOfView = 70

local workspace = newInstance("Workspace")
workspace.CurrentCamera = Camera

-- World -------------------------------------------------------------------

local function makeMotor(name)
	local motor = newInstance("Motor6D")
	motor.Name = name
	motor.C0 = newCFrame()
	motor.__isa = { Motor6D = true }
	return motor
end

local function makeTrack(name)
	local track = newInstance("AnimationTrack")
	track.Animation = { Name = name }
	track.Speed = 1
	track.Weight = 1
	return track
end

local Animator = newInstance("Animator")
Animator.Tracks = { makeTrack("RunAnim"), makeTrack("WalkAnim") }

local Humanoid = newInstance("Humanoid")
Humanoid.WalkSpeed = 16
Humanoid.JumpPower = 50
Humanoid.UseJumpPower = true
Humanoid.HipHeight = 2
Humanoid.Health = 100
Humanoid.MoveDirection = Vector3.zero
Humanoid.FloorMaterial = Enum.Material.Plastic
Humanoid.CameraOffset = Vector3.zero

local Character = newInstance("Model")
Character.Name = "Player"
Humanoid.Parent = Character
Animator.Parent = Character

local root = newInstance("Part")
root.Name = "HumanoidRootPart"
root.Parent = Character

local upper = newInstance("Part")
upper.Name = "UpperTorso"
upper.Parent = Character
for _, name in ipairs({ "Waist", "Neck", "LeftShoulder", "RightShoulder" }) do
	local motor = makeMotor(name)
	motor.Parent = upper
end

local lower = newInstance("Part")
lower.Name = "LowerTorso"
lower.Parent = Character
for _, name in ipairs({ "LeftHip", "RightHip" }) do
	local motor = makeMotor(name)
	motor.Parent = lower
end

local PlayerGui = newInstance("PlayerGui")

local Player = newInstance("Player")
Player.Name = "Tester"
Player.Character = Character
Player.CharacterAdded = newSignal()
Player.WaitForChild = function(self, name)
	if name == "PlayerGui" then
		return PlayerGui
	end
	return InstanceMethods.WaitForChild(self, name)
end

local Players = { LocalPlayer = Player }

local game = {
	GetService = function(_, name)
		if name == "Players" then
			return Players
		elseif name == "UserInputService" then
			return UserInputService
		elseif name == "RunService" then
			return RunService
		end
		error("unmocked service: " .. name)
	end,
}

-- Load the real script ----------------------------------------------------

local file = assert(io.open(SOURCE, "r"))
local source = file:read("*a")
file:close()

source = source:gsub("([%a_][%w_%.]*)%s*%-=%s*([^\n]+)", "%1 = %1 - (%2)")

local env = setmetatable({
	game = game,
	workspace = workspace,
	Instance = Instance,
	Vector3 = Vector3,
	Vector2 = Vector2,
	CFrame = CFrame,
	Color3 = Color3,
	UDim = UDim,
	UDim2 = UDim2,
	Enum = Enum,
	NumberSequence = NumberSequence,
	NumberRange = NumberRange,
	ColorSequence = ColorSequence,
	NumberSequenceKeypoint = NumberSequenceKeypoint,
	task = task,
	math = math,
	string = string,
	table = table,
	ipairs = ipairs,
	pairs = pairs,
	tostring = tostring,
}, { __index = _G })

assert(load(source, "@MovementClient", "t", env))()

-- Helpers -----------------------------------------------------------------

local failures = 0

local function check(condition, message)
	if condition then
		print(string.format("  ok   %s", message))
	else
		failures = failures + 1
		print(string.format("  FAIL %s", message))
	end
end

local function step(frames, dt)
	for _ = 1, frames do
		for _, fn in ipairs(RenderStepped.handlers) do
			fn(dt or 1 / 60)
		end
	end
end

local function press(keyCode)
	keys[keyCode] = true
	UserInputService.InputBegan:Fire({ KeyCode = keyCode }, false)
end

local function release(keyCode)
	keys[keyCode] = false
end

local function findClass(root, class)
	for _, child in ipairs(root:GetChildren()) do
		if child.ClassName == class then
			return child
		end
		local nested = findClass(child, class)
		if nested then
			return nested
		end
	end
	return nil
end

local function staminaFill()
	local hud = PlayerGui:FindFirstChild("MovementHUD")
	assert(hud, "MovementHUD missing")
	for _, child in ipairs(hud:GetChildren()) do
		if child.ClassName == "Frame" then
			for _, inner in ipairs(child:GetChildren()) do
				if inner.ClassName == "Frame" then
					return inner
				end
			end
		end
	end
	error("stamina fill not found")
end

local function stamina()
	return staminaFill().Size.X.Scale * 100
end

local waist = upper:FindFirstChild("Waist")
local originalWaistC0 = waist.C0

-- Tests -------------------------------------------------------------------

print("1. spawn defaults")
check(Humanoid.WalkSpeed == 16, "walk speed is 16")
check(Humanoid.JumpPower == 58, "jump power is 58")
check(PlayerGui:FindFirstChild("MovementHUD") ~= nil, "HUD created")
check(root:FindFirstChild("StepSound") ~= nil, "foot-synced step sound created")
do
	local hud = PlayerGui:FindFirstChild("MovementHUD")
	local buttonCount = 0
	for _, child in ipairs(hud:GetChildren()) do
		if child.ClassName == "TextButton" then
			buttonCount = buttonCount + 1
		end
	end
	check(buttonCount >= 4, "touch buttons created (DASH/CROUCH/SPRINT/CAMERA)")
end
press(Enum.KeyCode.V)
check(Player.CameraMode == Enum.CameraMode.LockFirstPerson, "V toggles to first person")
press(Enum.KeyCode.V)
check(Player.CameraMode == Enum.CameraMode.Classic, "V toggles back to third person")

print("2. idle")
step(10)
check(math.abs(stamina() - 100) < 0.01, "stamina full")

print("3. sprint")
Humanoid.MoveDirection = vec3(0, 0, -1)
press(Enum.KeyCode.LeftShift)
step(60)
check(Humanoid.WalkSpeed == 34, "walk speed is 34 while sprinting")
check(stamina() < 100 and stamina() > 70, "stamina drains while sprinting")
check(Camera.FieldOfView > 72, "fov widens while sprinting")
local animSpeed = Animator.Tracks[1].Speed
check(animSpeed == 1.6, "run animation sped up to 1.6x")

print("4. dash (Phase 2: dash only, slide removed)")
press(Enum.KeyCode.Q)
check(Humanoid.JumpPower == 0, "jump disabled during dash")
check(Humanoid.States and Humanoid.States[Enum.HumanoidStateType.Jumping] == false, "jumping state disabled during dash")
check(Humanoid.HipHeight == 2, "dash is upright (no hip drop like the old slide)")
check(waist.C0 == originalWaistC0, "no slide pose during dash")
check(findClass(root, "ParticleEmitter") == nil, "no slide dust during dash")
check(Humanoid.WalkSpeed == 45, "dash bursts to 45 from sprint")
local startSpeed = Humanoid.WalkSpeed

step(10)
check(Humanoid.WalkSpeed < startSpeed, "dash decelerates")
check(Humanoid.WalkSpeed > 16, "dash still above walk speed")
check(Humanoid.CameraOffset.Y > -0.1, "no camera drop during dash")
check(Animator.Tracks[1].Weight == 1 and Animator.Tracks[1].Speed == 1.9, "gait runs fast during dash")

print("5. dash ends")
step(30)
check(Humanoid.JumpPower == 58, "jump restored")
check(Humanoid.States[Enum.HumanoidStateType.Jumping] == true, "jumping state re-enabled")
check(math.abs(Humanoid.HipHeight - 2) < 0.001, "hip height unchanged")
check(waist.C0 == originalWaistC0, "pose untouched by dash")
check(Humanoid.WalkSpeed == 34, "back to sprint speed with shift held")
check(Animator.Tracks[1].Weight == 1, "run animation weight restored")

print("6. dash gating: old C key gone, stationary no-op, walking dash works")
release(Enum.KeyCode.LeftShift)
step(10)
check(Humanoid.WalkSpeed == 16, "walk speed when not sprinting")
Humanoid.MoveDirection = Vector3.zero
step(2)
press(Enum.KeyCode.C)
check(Humanoid.JumpPower == 58, "C (old slide key) does nothing")
press(Enum.KeyCode.Q)
check(Humanoid.JumpPower == 58, "Q does nothing while stationary")
check(Humanoid.HipHeight == 2, "hip height untouched when not dashing")
step(30) -- clear dash cooldown from scenario 4/5
Humanoid.MoveDirection = vec3(0, 0, -1)
press(Enum.KeyCode.Q)
check(Humanoid.JumpPower == 0 and Humanoid.WalkSpeed == 45, "dash works while walking (not sprint-only)")
step(40)
check(Humanoid.JumpPower == 58 and Humanoid.WalkSpeed == 16, "walk dash ends back at walk speed")

print("7. crouch")
release(Enum.KeyCode.LeftShift)
Humanoid.MoveDirection = Vector3.zero
step(10)
local hipBefore = Humanoid.HipHeight
press(Enum.KeyCode.LeftControl)
step(10)
check(Humanoid.WalkSpeed == 8, "crouch slows movement to 8")
check(Humanoid.HipHeight < hipBefore - 0.5, "crouch lowers the body")
check(Humanoid.HipHeight > 0.5, "crouch stays above the floor")
check(Humanoid.CameraOffset.Y < -0.3, "crouch lowers the camera")
check(waist.C0 ~= originalWaistC0, "crouch pose applied to Waist")
check(Humanoid.JumpPower == 58, "jump stays enabled while crouching")

Humanoid.MoveDirection = vec3(0, 0, -1)
press(Enum.KeyCode.LeftShift)
step(10)
check(Humanoid.WalkSpeed == 8, "cannot sprint while crouching")
check(Animator.Tracks[2].Weight == 0.55, "crouch-walk blends WalkAnim")
check(Animator.Tracks[2].Speed == 0.5, "crouch-walk slows WalkAnim")
check(Animator.Tracks[1].Weight == 0.55 and Animator.Tracks[1].Speed == 0.5, "crouch-walk blends RunAnim at walk blend")

press(Enum.KeyCode.Q)
check(Humanoid.JumpPower == 58 and Humanoid.WalkSpeed == 8, "cannot dash while crouching")

Humanoid.MoveDirection = Vector3.zero
step(2)
check(Animator.Tracks[1].Weight == 0.001 and Animator.Tracks[2].Weight == 0.001, "crouch stop fades gait out")
Humanoid.MoveDirection = vec3(0, 0, -1)
step(2)

release(Enum.KeyCode.LeftControl)
step(10)
check(Humanoid.WalkSpeed == 34, "sprint resumes after crouch release")
check(Animator.Tracks[1].Weight == 1 and Animator.Tracks[1].Speed == 1.6, "RunAnim restored after crouch")
check(Animator.Tracks[2].Weight == 1 and Animator.Tracks[2].Speed == 1.6, "WalkAnim restored after crouch")

press(Enum.KeyCode.LeftControl)
step(10)
check(Humanoid.WalkSpeed == 8, "crouch re-entered for release checks")

release(Enum.KeyCode.LeftControl)
release(Enum.KeyCode.LeftShift)
step(40)
check(Humanoid.WalkSpeed == 16, "walk speed restored after crouch")
check(math.abs(Humanoid.HipHeight - hipBefore) < 0.001, "hip height unchanged after crouch")
check(waist.C0 == originalWaistC0, "crouch pose cleared")
check(Humanoid.CameraOffset.Y > -0.1, "camera restored after crouch")

press(Enum.KeyCode.X)
step(10)
check(Humanoid.WalkSpeed == 8 and Humanoid.HipHeight < hipBefore - 0.5, "X also crouches (Studio-safe alternate)")
release(Enum.KeyCode.X)
step(10)
check(Humanoid.WalkSpeed == 16 and math.abs(Humanoid.HipHeight - hipBefore) < 0.001, "standing restored after X crouch")

print("8. stamina exhaustion")
press(Enum.KeyCode.LeftShift)
Humanoid.MoveDirection = vec3(0, 0, -1)
local guard = 0
while stamina() > 0.01 and guard < 2000 do
	step(1)
	guard = guard + 1
end
check(stamina() <= 1, "stamina drained to empty")
step(1)
check(Humanoid.WalkSpeed == 16, "sprinting blocked while exhausted")

release(Enum.KeyCode.LeftShift)
guard = 0
while stamina() < 40 and guard < 2000 do
	step(1)
	guard = guard + 1
end
check(stamina() >= 40, "stamina regenerates while not sprinting")

press(Enum.KeyCode.LeftShift)
Humanoid.MoveDirection = vec3(0, 0, -1)
step(2)
check(Humanoid.WalkSpeed == 34, "sprinting allowed again after recovery")

print("")
if failures == 0 then
	print("ALL CHECKS PASSED")
	os.exit(0)
else
	print(string.format("%d CHECK(S) FAILED", failures))
	os.exit(1)
end
