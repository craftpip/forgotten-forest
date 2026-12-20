--[[
	Movement kit (Phase 2: slide replaced by dash-only, per user decision)
	WASD = move, SHIFT = sprint, SPACE = jump, Q = dash (while moving),
	CTRL/X = crouch (sprinting is impossible while crouched), V = camera toggle.
	Gamepad: R1 = dash, B = crouch, L3 = sprint, D-pad Up = camera.
	Touch: on-screen DASH / CROUCH / SPRINT / CAMERA buttons.
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local WALK_SPEED = 16
local SPRINT_SPEED = 34
-- Dash (Phase 2): burst forward while moving. Starts at DASH_SPEED and
-- decays linearly to DASH_END_SPEED over DASH_TIME, then a cooldown.
-- The old sprint-slide (hip drop, pose, dust, C key) was removed per
-- user decision: dash only, upright, jump disabled during the burst.
local DASH_SPEED = 45
local DASH_END_SPEED = 16
local DASH_TIME = 0.45
local DASH_COOLDOWN = 0.6
local DASH_COST = 25
local DASH_RUN_ANIM_SPEED = 1.9
local DRAIN_RATE = 24
local REGEN_RATE = 20
local MAX_STAMINA = 100
local JUMP_POWER = 58
local BASE_FOV = 70
local EXHAUST_RECOVER = 40
local EXHAUST_AT = 0.001

local CROUCH_SPEED = 8
local CROUCH_SINK = 0.83
local CROUCH_CAMERA_DROP = 0.6
local CROUCH_WAIST_PITCH = -35
local CROUCH_NECK_PITCH = 20
local CROUCH_HIP_PITCH = 65
local CROUCH_KNEE_PITCH = -60
local CROUCH_ANKLE_PITCH = 10
local CROUCH_WALK_ANIM_WEIGHT = 0.55
local CROUCH_WALK_ANIM_SPEED = CROUCH_SPEED / WALK_SPEED
local WALK_STEP_VOLUME = 0.45
local WALK_STEP_PITCH = 1.0
local SPRINT_STEP_VOLUME = 0.65
local SPRINT_STEP_PITCH = 1.35
local CROUCH_STEP_VOLUME = 0.18
local CROUCH_STEP_PITCH = 0.7

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local humanoid
local stamina = MAX_STAMINA
local sprinting = false
local dashing = false
local dashTimer = 0
local dashCooldown = 0
local exhausted = false
local crouching = false
local baseHipHeight = 2
-- Touch-button toggles (Phase 2): OR-ed with the physical keys in the loop.
local touchCrouching = false
local touchSprinting = false

local poseKind = nil
local poseSample = nil
local poseConnection = nil
local clearActivePose
local setActivePose

local prevMoveMode = nil
local crouchWasMoving = false
local lastStepVolume = nil
local lastStepPitch = nil
local stepSound = nil
local stepRayParams = nil
local leftFootPart = nil
local rightFootPart = nil
local leftFootContact = false
local rightFootContact = false
local lastStepAt = -10
local curStepVolume = 0
local curStepPitch = 1
local curStepEnabled = false

local function pitch(degrees)
	return CFrame.Angles(math.rad(degrees), 0, 0)
end

-- Movement-state adapter (Phase 1): reports state *changes* to the
-- server via Remotes.MovementState so server systems (stealth noise,
-- survival) can read movement state. The server validates the state
-- string, derives noise itself, and rate-limits; this client code only
-- sends a plain string on change and can never break movement: remote
-- resolution happens in a spawned thread, publishing is a no-op until
-- the remote exists, and every send is pcall-wrapped.
local movementRemote = nil
local lastPublishedMovementState = nil
local lastPublishedAt = 0
local RESEND_INTERVAL = 0.5 -- self-heal if the server rate-limited a change

local function publishMovementState(state)
	if not movementRemote then
		return
	end
	local now = os.clock()
	if state == lastPublishedMovementState and now - lastPublishedAt < RESEND_INTERVAL then
		return
	end
	local ok = pcall(function()
		movementRemote:FireServer(state)
	end)
	if ok then
		lastPublishedMovementState = state
		lastPublishedAt = now
	end
end

task.spawn(function()
	for _ = 1, 20 do
		local ok, remote = pcall(function()
			local replicatedStorage = game:GetService("ReplicatedStorage")
			local remotes = replicatedStorage:WaitForChild("Remotes", 2)
			if not remotes then
				return nil
			end
			return remotes:WaitForChild("MovementState", 2)
		end)
		if ok and remote then
			movementRemote = remote
			break
		end
		if task.wait then
			task.wait(0.5)
		end
	end
end)

local CROUCH_SPECS = {
	{ name = "Waist", cf = pitch(CROUCH_WAIST_PITCH) },
	{ name = "Neck", cf = pitch(CROUCH_NECK_PITCH) },
	{ name = "LeftHip", cf = pitch(CROUCH_HIP_PITCH) },
	{ name = "RightHip", cf = pitch(CROUCH_HIP_PITCH) },
	{ name = "LeftKnee", cf = pitch(CROUCH_KNEE_PITCH) },
	{ name = "RightKnee", cf = pitch(CROUCH_KNEE_PITCH) },
	{ name = "LeftAnkle", cf = pitch(CROUCH_ANKLE_PITCH) },
	{ name = "RightAnkle", cf = pitch(CROUCH_ANKLE_PITCH) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "MovementHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Parent = gui
panel.Position = UDim2.new(0, 24, 0, 24)
panel.Size = UDim2.new(0, 236, 0, 186)
panel.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
panel.BackgroundTransparency = 0.2
panel.BorderSizePixel = 0

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(70, 80, 100)
stroke.Transparency = 0.5
stroke.Parent = panel

local title = Instance.new("TextLabel")
title.Parent = panel
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 14, 0, 12)
title.Size = UDim2.new(1, -28, 0, 18)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "MOVEMENT"

local controls = Instance.new("TextLabel")
controls.Parent = panel
controls.BackgroundTransparency = 1
controls.Position = UDim2.new(0, 14, 0, 38)
controls.Size = UDim2.new(1, -28, 1, -50)
controls.Font = Enum.Font.Code
controls.TextSize = 15
controls.LineHeight = 1.45
controls.RichText = true
controls.TextXAlignment = Enum.TextXAlignment.Left
controls.TextYAlignment = Enum.TextYAlignment.Top
controls.TextColor3 = Color3.fromRGB(225, 229, 238)
controls.Text = table.concat({
	'<font color="#7fd6ff">W A S D</font>    move',
	'<font color="#7fd6ff">SHIFT</font>      sprint',
	'<font color="#7fd6ff">SPACE</font>      jump',
	'<font color="#7fd6ff">Q</font>          dash (while moving)',
	'<font color="#7fd6ff">CTRL/X</font>     crouch',
	'<font color="#7fd6ff">V</font>          camera 1st/3rd',
}, "\n")

local staminaLabel = Instance.new("TextLabel")
staminaLabel.Parent = gui
staminaLabel.AnchorPoint = Vector2.new(0.5, 1)
staminaLabel.Position = UDim2.new(0.5, 0, 1, -64)
staminaLabel.Size = UDim2.new(0, 420, 0, 16)
staminaLabel.BackgroundTransparency = 1
staminaLabel.Font = Enum.Font.Code
staminaLabel.TextSize = 13
staminaLabel.TextColor3 = Color3.fromRGB(205, 210, 220)
staminaLabel.TextXAlignment = Enum.TextXAlignment.Left
staminaLabel.Text = "STAMINA"

local barBack = Instance.new("Frame")
barBack.Parent = gui
barBack.AnchorPoint = Vector2.new(0.5, 1)
barBack.Position = UDim2.new(0.5, 0, 1, -40)
barBack.Size = UDim2.new(0, 420, 0, 14)
barBack.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
barBack.BorderSizePixel = 0

local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(0, 7)
barCorner.Parent = barBack

local barFill = Instance.new("Frame")
barFill.Parent = barBack
barFill.Size = UDim2.fromScale(1, 1)
barFill.BackgroundColor3 = Color3.fromRGB(90, 200, 120)
barFill.BorderSizePixel = 0

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 7)
fillCorner.Parent = barFill

-- Hunger bar (Phase 4): read from the server SurvivalService attribute.
local hungerLabel = Instance.new("TextLabel")
hungerLabel.Parent = gui
hungerLabel.AnchorPoint = Vector2.new(0.5, 1)
hungerLabel.Position = UDim2.new(0.5, 0, 1, -24)
hungerLabel.Size = UDim2.new(0, 420, 0, 14)
hungerLabel.BackgroundTransparency = 1
hungerLabel.Font = Enum.Font.Code
hungerLabel.TextSize = 13
hungerLabel.TextColor3 = Color3.fromRGB(205, 210, 220)
hungerLabel.TextXAlignment = Enum.TextXAlignment.Left
hungerLabel.Text = "HUNGER"

local hungerBarBack = Instance.new("Frame")
hungerBarBack.Parent = gui
hungerBarBack.AnchorPoint = Vector2.new(0.5, 1)
hungerBarBack.Position = UDim2.new(0.5, 0, 1, -10)
hungerBarBack.Size = UDim2.new(0, 420, 0, 10)
hungerBarBack.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
hungerBarBack.BorderSizePixel = 0

local hungerBarCorner = Instance.new("UICorner")
hungerBarCorner.CornerRadius = UDim.new(0, 5)
hungerBarCorner.Parent = hungerBarBack

local hungerFill = Instance.new("Frame")
hungerFill.Parent = hungerBarBack
hungerFill.Size = UDim2.fromScale(1, 1)
hungerFill.BackgroundColor3 = Color3.fromRGB(230, 170, 70)
hungerFill.BorderSizePixel = 0

local hungerFillCorner = Instance.new("UICorner")
hungerFillCorner.CornerRadius = UDim.new(0, 5)
hungerFillCorner.Parent = hungerFill

local function barColorFor(pct)
	if pct > 0.55 then
		return Color3.fromRGB(90, 200, 120)
	elseif pct > 0.25 then
		return Color3.fromRGB(230, 190, 70)
	end
	return Color3.fromRGB(220, 80, 80)
end

local function updateHud()
	-- Server attributes are authoritative when present (Phase 4);
	-- fall back to the local predicted stamina (headless mock, or
	-- before the server's first publish).
	local serverStamina = player:GetAttribute("Stamina")
	local staminaValue = stamina
	if type(serverStamina) == "number" and serverStamina == serverStamina then
		staminaValue = serverStamina
	end
	local pct = math.clamp(staminaValue / MAX_STAMINA, 0, 1)
	barFill.Size = UDim2.fromScale(pct, 1)
	barFill.BackgroundColor3 = barColorFor(pct)

	local serverHunger = player:GetAttribute("Hunger")
	local hungerPct = 1
	if type(serverHunger) == "number" and serverHunger == serverHunger then
		hungerPct = math.clamp(serverHunger / 100, 0, 1)
	end
	hungerFill.Size = UDim2.fromScale(hungerPct, 1)
	hungerFill.BackgroundColor3 = barColorFor(hungerPct)
end

local function onCharacter(char)
	humanoid = char:WaitForChild("Humanoid")
	humanoid.UseJumpPower = true
	humanoid.JumpPower = JUMP_POWER
	humanoid.WalkSpeed = WALK_SPEED
	baseHipHeight = humanoid.HipHeight
	dashing = false
	sprinting = false
	crouching = false
	dashTimer = 0
	dashCooldown = 0
	touchCrouching = false
	touchSprinting = false
	prevMoveMode = nil
	crouchWasMoving = false
	lastStepVolume = nil
	lastStepPitch = nil
	leftFootContact = false
	rightFootContact = false
	lastStepAt = -10
	curStepEnabled = false
	leftFootPart = char:FindFirstChild("LeftFoot", true)
	rightFootPart = char:FindFirstChild("RightFoot", true)

	local rootPart = char:FindFirstChild("HumanoidRootPart")
	if rootPart then
		stepSound = Instance.new("Sound")
		stepSound.Name = "StepSound"
		stepSound.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3"
		stepSound.Volume = WALK_STEP_VOLUME
		stepSound.PlaybackSpeed = WALK_STEP_PITCH
		stepSound.Looped = false
		stepSound.RollOffMaxDistance = 60
		stepSound.Parent = rootPart
	end

	if RaycastParams then
		stepRayParams = RaycastParams.new()
		stepRayParams.FilterType = Enum.RaycastFilterType.Exclude
		stepRayParams.FilterDescendantsInstances = { char }
	end

	if clearActivePose then
		clearActivePose()
	end

	if workspace.CurrentCamera then
		camera = workspace.CurrentCamera
		camera.FieldOfView = BASE_FOV
	end
end

if player.Character then
	task.spawn(onCharacter, player.Character)
end
player.CharacterAdded:Connect(onCharacter)

-- Animation ----------------------------------------------------------------

local BASE_RUN_ANIM_SPEED = 1
local SPRINT_RUN_ANIM_SPEED = 1.6

local function eachMoveTrack(callback)
	local char = humanoid and humanoid.Parent
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator and char then
		animator = char:FindFirstChildOfClass("Animator")
	end
	if not animator then
		return
	end

	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		local anim = track.Animation
		local name = anim and anim.Name or ""
		if name == "RunAnim" or name == "WalkAnim" then
			callback(track, name)
		end
	end
end

local function setMoveTrackWeight(weight, fadeTime)
	eachMoveTrack(function(track)
		track:AdjustWeight(weight, fadeTime)
	end)
end

local function setMoveTracks(weight, speed, fadeTime)
	eachMoveTrack(function(track)
		track:AdjustWeight(weight, fadeTime or 0.1)
		track:AdjustSpeed(speed)
	end)
end

local function silenceRunningSound()
	if lastStepVolume == 0 then
		return
	end
	lastStepVolume = 0

	local rootPart = humanoid and humanoid.RootPart
	local sound = rootPart and rootPart:FindFirstChild("Running")
	if sound then
		sound.Volume = 0
	end
end

local function playStepSound()
	if not stepSound then
		return
	end
	stepSound.Volume = curStepVolume
	stepSound.PlaybackSpeed = curStepPitch
	if stepSound.Stop then
		stepSound:Stop()
	end
	if stepSound.Play then
		stepSound:Play()
	end
end

local function updateFootSteps()
	if not stepRayParams or not workspace.Raycast then
		return
	end

	if not curStepEnabled and stepSound and stepSound.IsPlaying and stepSound.Stop then
		stepSound:Stop(0.03)
	end

	local now = os.clock()
	local function checkFoot(foot, wasContact)
		if not foot then
			return wasContact
		end
		local pos = foot.Position
		local hit = workspace:Raycast(
			Vector3.new(pos.X, pos.Y + 1.5, pos.Z),
			Vector3.new(0, -4, 0),
			stepRayParams
		)
		local groundY = hit and hit.Position.Y or (pos.Y - 0.42)
		local contact = (pos.Y - 0.42) <= groundY + 0.18
		if contact and not wasContact and curStepEnabled and now - lastStepAt > 0.12 then
			lastStepAt = now
			playStepSound()
		end
		return contact
	end

	leftFootContact = checkFoot(leftFootPart, leftFootContact)
	rightFootContact = checkFoot(rightFootPart, rightFootContact)
end

local function setCrouchMoveTracks(moving)
	eachMoveTrack(function(track)
		if moving then
			track:AdjustWeight(CROUCH_WALK_ANIM_WEIGHT, 0.08)
			track:AdjustSpeed(CROUCH_WALK_ANIM_SPEED)
		elseif crouchWasMoving then
			-- Fade gait out once on the stop transition instead of snapping
			-- the legs from mid-stride to the static squat in one frame. Stop
			-- at epsilon weight, never exactly 0: zero-weight tracks drop out
			-- of GetPlayingAnimationTracks() and cannot be restored if key
			-- mashing flickers moving on/off.
			track:AdjustWeight(0.001, 0.18)
		end
	end)
	crouchWasMoving = moving
end

-- Pose ---------------------------------------------------------------------
-- R15 rigs can use either Motor6D joints or AnimationConstraint joints. A
-- Motor6D is posed once through C0 and restored on clear; an
-- AnimationConstraint is driven every PreSimulation by composing a Transform
-- on top of whatever the Animator evaluated, then reset to identity on clear.

local function resetPoseJoints(sample)
	for _, entry in ipairs(sample.joints) do
		if entry.joint.Parent then
			entry.joint.Transform = CFrame.new()
		end
	end
	for _, entry in ipairs(sample.motors) do
		if entry.motor.Parent then
			entry.motor.C0 = entry.c0
		end
	end
end

clearActivePose = function()
	if poseConnection then
		poseConnection:Disconnect()
		poseConnection = nil
	end
	if poseSample then
		resetPoseJoints(poseSample)
	end
	poseSample = nil
	poseKind = nil
end

setActivePose = function(kind, specs)
	if poseKind == kind then
		return
	end
	clearActivePose()

	local char = humanoid and humanoid.Parent
	if not char then
		return
	end

	local joints = {}
	local motors = {}
	for _, spec in ipairs(specs) do
		local joint = char:FindFirstChild(spec.name, true)
		if joint then
			if joint:IsA("AnimationConstraint") then
				table.insert(joints, { joint = joint, cf = spec.cf })
			elseif joint:IsA("Motor6D") then
				table.insert(motors, { motor = joint, c0 = joint.C0, cf = spec.cf })
			end
		end
	end

	for _, entry in ipairs(motors) do
		entry.motor.C0 = entry.motor.C0 * entry.cf
	end

	poseSample = { joints = joints, motors = motors }
	poseKind = kind

	if #joints > 0 and RunService.PreSimulation then
		poseConnection = RunService.PreSimulation:Connect(function()
			local sample = poseSample
			if not sample then
				return
			end
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if animator and animator.EvaluationThrottled then
				return
			end
			for _, entry in ipairs(sample.joints) do
				if entry.joint.Parent then
					entry.joint.Transform = entry.cf * entry.joint.Transform
				end
			end
		end)
	end
end

-- Dash lifecycle -----------------------------------------------------------
-- Dash replaces the old slide (user decision, Phase 2): upright burst
-- while moving (walk or sprint), decaying DASH_SPEED -> DASH_END_SPEED.
-- No sprinting and no dashing while crouched; jump disabled mid-burst.

local function endDash()
	dashing = false
	if humanoid then
		humanoid.JumpPower = JUMP_POWER
		if humanoid.SetStateEnabled then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
		humanoid.WalkSpeed = crouching and CROUCH_SPEED or (sprinting and SPRINT_SPEED or WALK_SPEED)
	end
end

local function tryDash()
	if dashing or dashCooldown > 0 or not humanoid or humanoid.Health <= 0 then
		return
	end
	if crouching then
		return
	end
	if stamina < DASH_COST then
		return
	end
	if humanoid.MoveDirection.Magnitude < 0.1 then
		return
	end
	if humanoid.FloorMaterial == Enum.Material.Air then
		return
	end

	dashing = true
	dashTimer = DASH_TIME
	dashCooldown = DASH_TIME + DASH_COOLDOWN
	stamina = math.max(0, stamina - DASH_COST)

	humanoid.WalkSpeed = DASH_SPEED
	humanoid.JumpPower = 0
	if humanoid.SetStateEnabled then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
end

-- Camera toggle (generic Roblox default camera; Phase 2): V key,
-- gamepad D-pad Up, or the touch CAMERA button switch between the
-- built-in third-person Classic mode and locked first person.
local function toggleCameraMode()
	local current = player.CameraMode
	if current == Enum.CameraMode.LockFirstPerson then
		player.CameraMode = Enum.CameraMode.Classic
	else
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	end
end

-- Attack (Phase 7): resolved lazily like the movement remote; the
-- server validates cooldown/stamina/weapon/range/line-of-sight.
local attackRemote = nil
local function tryAttack()
	if player:GetAttribute("BuildMode") == true then
		return
	end
	task.spawn(function()
		local ok = pcall(function()
			if not attackRemote then
				local replicatedStorage = game:GetService("ReplicatedStorage")
				local remotes = replicatedStorage:WaitForChild("Remotes", 2)
				attackRemote = remotes and remotes:WaitForChild("Attack", 2) or nil
			end
			if attackRemote then
				attackRemote:FireServer()
			end
		end)
		if not ok then
			attackRemote = nil
		end
	end)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonR1 then
		tryDash()
	elseif input.KeyCode == Enum.KeyCode.V or input.KeyCode == Enum.KeyCode.ButtonUp then
		toggleCameraMode()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		tryAttack()
	end
end)

-- Touch buttons (Phase 2): bottom-right cluster for mobile/tablet.
-- DASH fires once; CROUCH/SPRINT toggle; CAMERA toggles camera mode.
-- Buttons only show their active tint; keyboard/gamepad remain primary.
local touchButtons = {}
local function makeTouchButton(name, xOffset, text, onClick)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Parent = gui
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, xOffset, 1, -96)
	button.Size = UDim2.new(0, 72, 0, 56)
	button.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
	button.BackgroundTransparency = 0.25
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.TextColor3 = Color3.fromRGB(225, 229, 238)
	button.Text = text
	button.AutoButtonColor = true
	local buttonCorner = Instance.new("UICorner")
	buttonCorner.CornerRadius = UDim.new(0, 10)
	buttonCorner.Parent = button
	touchButtons[name] = button
	button.MouseButton1Click:Connect(onClick)
	return button
end

makeTouchButton("DashButton", -24, "DASH", function()
	tryDash()
end)
local crouchButton = makeTouchButton("CrouchButton", -108, "CROUCH", function()
	touchCrouching = not touchCrouching
	crouchButton.BackgroundColor3 = touchCrouching and Color3.fromRGB(70, 130, 80) or Color3.fromRGB(28, 31, 40)
end)
local sprintButton = makeTouchButton("SprintButton", -192, "SPRINT", function()
	touchSprinting = not touchSprinting
	sprintButton.BackgroundColor3 = touchSprinting and Color3.fromRGB(70, 130, 80) or Color3.fromRGB(28, 31, 40)
end)
makeTouchButton("CameraButton", -276, "CAMERA", function()
	toggleCameraMode()
end)
makeTouchButton("AttackButton", -360, "ATTACK", function()
	tryAttack()
end)

RunService.RenderStepped:Connect(function(dt)
	if workspace.CurrentCamera then
		camera = workspace.CurrentCamera
	end
	if not humanoid or not camera then
		return
	end
	if humanoid.Health <= 0 then
		if dashing then
			endDash()
		end
		publishMovementState("dead")
		return
	end

	-- Downed (Phase 7): server owns the state via the Downed attribute.
	-- Movement is locked locally to match (WalkSpeed is client-set here).
	if player:GetAttribute("Downed") == true then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		publishMovementState("downed")
		updateHud()
		return
	end

	local moving = humanoid.MoveDirection.Magnitude > 0.1
	-- Sprint: Shift keys, gamepad L3, or the touch SPRINT toggle.
	local shiftDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.ButtonL3)
		or touchSprinting
	-- X is an alternate crouch key: in Studio, Ctrl+W/A/S/D are editor
	-- shortcuts (Close/Select All/Save/Duplicate), so Ctrl+WASD may never
	-- reach the game there. X avoids that conflict; Ctrl still works in
	-- the published game.
	-- Crouch: Ctrl keys, X (Studio-safe), gamepad B, or touch toggle.
	local crouchHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.X)
		or UserInputService:IsKeyDown(Enum.KeyCode.ButtonB)
		or touchCrouching

	if stamina <= EXHAUST_AT then
		exhausted = true
	elseif stamina >= EXHAUST_RECOVER then
		exhausted = false
	end

	if dashing then
		dashTimer = dashTimer - dt
		if dashTimer <= 0 then
			endDash()
		end
	else
		crouching = crouchHeld and humanoid.FloorMaterial ~= Enum.Material.Air
		-- Sprint is impossible while crouched (user-confirmed Phase 2 rule).
		sprinting = shiftDown and moving and not exhausted and not crouching
		if sprinting then
			stamina = math.max(0, stamina - DRAIN_RATE * dt)
		else
			stamina = math.min(MAX_STAMINA, stamina + REGEN_RATE * dt)
		end
	end

	dashCooldown = math.max(0, dashCooldown - dt)

	local moveMode = "idle"
	if dashing then
		moveMode = "dash"
	elseif crouching then
		moveMode = "crouch"
	elseif sprinting then
		moveMode = "sprint"
	elseif moving then
		moveMode = "walk"
	end
	local moveModeChanged = moveMode ~= prevMoveMode
	prevMoveMode = moveMode

	-- Report the state the server should reason about: airborne
	-- overrides the gait mode (death is handled above). Publishing is
	-- change-only and a no-op until the server remote resolves.
	local publishedState = moveMode
	if humanoid.FloorMaterial == Enum.Material.Air then
		publishedState = "airborne"
	end
	publishMovementState(publishedState)

	if dashing then
		local progress = math.clamp(dashTimer / DASH_TIME, 0, 1)
		humanoid.WalkSpeed = DASH_END_SPEED + (DASH_SPEED - DASH_END_SPEED) * progress
		setMoveTracks(1, DASH_RUN_ANIM_SPEED, 0.05)
	elseif sprinting then
		humanoid.WalkSpeed = SPRINT_SPEED
		setMoveTracks(1, SPRINT_RUN_ANIM_SPEED, 0.1)
	elseif crouching then
		humanoid.WalkSpeed = CROUCH_SPEED
		setCrouchMoveTracks(moving)
	else
		humanoid.WalkSpeed = WALK_SPEED
		if moving then
			setMoveTracks(1, BASE_RUN_ANIM_SPEED, 0.1)
		elseif moveModeChanged then
			setMoveTrackWeight(0.001, 0)
		end
	end

	curStepEnabled = false
	if dashing then
		curStepEnabled = true
		curStepVolume = SPRINT_STEP_VOLUME
		curStepPitch = SPRINT_STEP_PITCH
	elseif crouching then
		if moving then
			curStepEnabled = true
			curStepVolume = CROUCH_STEP_VOLUME
			curStepPitch = CROUCH_STEP_PITCH
		end
	elseif sprinting then
		curStepEnabled = true
		curStepVolume = SPRINT_STEP_VOLUME
		curStepPitch = SPRINT_STEP_PITCH
	elseif moving then
		curStepEnabled = true
		curStepVolume = WALK_STEP_VOLUME
		curStepPitch = WALK_STEP_PITCH
	end
	silenceRunningSound()
	updateFootSteps()

	local targetHip = baseHipHeight
	if crouching then
		targetHip = baseHipHeight - CROUCH_SINK
	end
	if math.abs(humanoid.HipHeight - targetHip) > 0.001 then
		humanoid.HipHeight = targetHip
	end

	if crouching then
		setActivePose("crouch", CROUCH_SPECS)
	else
		clearActivePose()
	end

	local targetOffset = Vector3.zero
	if crouching then
		targetOffset = Vector3.new(0, -CROUCH_CAMERA_DROP, 0)
	end
	humanoid.CameraOffset = humanoid.CameraOffset:Lerp(targetOffset, math.min(1, dt * 12))

	local targetFov = BASE_FOV + (dashing and 18 or (sprinting and 8 or 0))
	camera.FieldOfView = camera.FieldOfView + (targetFov - camera.FieldOfView) * math.min(1, dt * 8)

	updateHud()
end)
