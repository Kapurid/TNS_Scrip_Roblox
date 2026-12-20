--!strict
--========================================================
-- TNS SCRIPT | DUMP MAP (Kapurid/TNS_DUMP saveinstance.luau)
--========================================================

local RunService = game:GetService("RunService")

local Config = require(script.Parent.Parent.hud.config)
local State = require(script.Parent.Parent.hud.state)
local Utils = require(script.Parent.Parent.hud.utils)

local COLORS = Config.COLORS
local create = Utils.create
local addCorner = Utils.addCorner
local makeGlassCard = Utils.makeGlassCard

local TNS_DUMP_URL = "https://raw.githubusercontent.com/Kapurid/TNS_DUMP/main/saveinstance.luau"

local TNSDump = {}

function TNSDump.showConfirmation(main: Frame)
	if main:FindFirstChild("TNSDumpConfirmation") then
		return
	end

	local overlay = create("Frame", {
		Name = "TNSDumpConfirmation",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(3, 7, 16),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 20,
	}, main) :: Frame

	local dialog = makeGlassCard(overlay, UDim2.fromOffset(400, 224), UDim2.new(0.5, -200, 0.5, -112), 14)
	dialog.ZIndex = 21

	create("TextLabel", {
		Size = UDim2.new(1, -32, 0, 28),
		Position = UDim2.fromOffset(16, 14),
		BackgroundTransparency = 1,
		Text = "DUMP MAP (TNS_DUMP)?",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, dialog)

	create("TextLabel", {
		Size = UDim2.new(1, -32, 0, 56),
		Position = UDim2.fromOffset(16, 46),
		BackgroundTransparency = 1,
		Text = "Runs TNS_DUMP (saveinstance.luau) in the background while this HUD stays active. Output is saved to your executor workspace with cache in TNS_cache/.",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 22,
	}, dialog)

	local progressText = create("TextLabel", {
		Size = UDim2.new(1, -32, 0, 18),
		Position = UDim2.fromOffset(16, 112),
		BackgroundTransparency = 1,
		Text = if State.isDumpingMap then "Dump already running..." else "Waiting for confirmation...",
		TextColor3 = if State.isDumpingMap then COLORS.AccentAmber else COLORS.TextMuted,
		Font = Enum.Font.Code,
		TextSize = 10,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
	}, dialog) :: TextLabel

	local progressBack = create("Frame", {
		Size = UDim2.new(1, -32, 0, 10),
		Position = UDim2.fromOffset(16, 136),
		BackgroundColor3 = COLORS.BgDeep,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 22,
	}, dialog) :: Frame
	addCorner(progressBack, 6)

	local progressFill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = COLORS.AccentCyan,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, progressBack) :: Frame
	addCorner(progressFill, 6)

	local closeBtn = create("TextButton", {
		Size = UDim2.fromOffset(92, 32),
		Position = UDim2.new(1, -204, 1, -48),
		BackgroundColor3 = COLORS.CardElevated,
		Text = if State.isDumpingMap then "HIDE" else "NO",
		TextColor3 = COLORS.TextSub,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		ZIndex = 22,
	}, dialog) :: TextButton
	addCorner(closeBtn, 8)

	local yesBtn = create("TextButton", {
		Size = UDim2.fromOffset(92, 32),
		Position = UDim2.new(1, -104, 1, -48),
		BackgroundColor3 = COLORS.AccentIndigo,
		Text = if State.isDumpingMap then "RUNNING" else "YES, DUMP",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		Active = not State.isDumpingMap,
		ZIndex = 22,
	}, dialog) :: TextButton
	addCorner(yesBtn, 8)

	local animConn: RBXScriptConnection? = nil
	local statusConns: { RBXScriptConnection } = {}
	local dumpingState = "idle"
	local animTime = 0

	local function disconnectDialogConns()
		if animConn and animConn.Connected then
			animConn:Disconnect()
			animConn = nil
		end
		for _, c in ipairs(statusConns) do
			if c.Connected then
				c:Disconnect()
			end
		end
		table.clear(statusConns)
	end

	local function closeOverlay()
		disconnectDialogConns()
		if overlay.Parent then
			overlay:Destroy()
		end
	end

	closeBtn.MouseButton1Click:Connect(function()
		if dumpingState == "idle" then
			State.logActivity("TNS_DUMP cancelled", COLORS.AccentAmber)
		end
		closeOverlay()
	end)

	local function mirrorStatusText(text: string)
		if not progressText.Parent then
			return
		end
		progressText.Text = text
		local lower = string.lower(text)
		if string.sub(lower, 1, 5) == "saved" then
			dumpingState = "done"
			progressText.TextColor3 = COLORS.AccentMint
			progressFill.BackgroundColor3 = COLORS.AccentMint
			progressFill.Position = UDim2.fromScale(0, 0)
			progressFill.Size = UDim2.fromScale(1, 1)
		elseif string.sub(lower, 1, 6) == "failed" then
			dumpingState = "failed"
			progressText.TextColor3 = COLORS.AccentDanger
			progressFill.BackgroundColor3 = COLORS.AccentDanger
			progressFill.Position = UDim2.fromScale(0, 0)
			progressFill.Size = UDim2.fromScale(1, 1)
		end
	end

	local function attachStatusMirror()
		local globalenv: any = (getgenv and getgenv()) or _G
		local statusGui = globalenv.StatusGui
		if typeof(statusGui) ~= "Instance" then
			return
		end
		local function watchChild(child: Instance)
			if child:IsA("TextLabel") and child.Name == "TNSStatusTemplate" then
				mirrorStatusText(child.Text)
				table.insert(statusConns, child:GetPropertyChangedSignal("Text"):Connect(function()
					mirrorStatusText(child.Text)
				end))
			end
		end
		for _, ch in ipairs(statusGui:GetChildren()) do
			watchChild(ch)
		end
		table.insert(statusConns, statusGui.ChildAdded:Connect(watchChild))
	end

	yesBtn.MouseButton1Click:Connect(function()
		if State.isDumpingMap then
			return
		end

		local env: any = (getgenv and getgenv()) or _G
		local loadFn = env.loadstring or loadstring
		if type(loadFn) ~= "function" then
			progressText.TextColor3 = COLORS.AccentAmber
			progressText.Text = "Executor required (loadstring/HttpGet not available)"
			State.logActivity("TNS_DUMP skipped (Studio mode)", COLORS.AccentAmber)
			return
		end

		State.isDumpingMap = true
		dumpingState = "running"
		yesBtn.Active = false
		yesBtn.Text = "DUMPING..."
		closeBtn.Text = "HIDE"
		progressText.TextColor3 = COLORS.AccentCyan
		progressText.Text = "Loading TNS_DUMP from GitHub..."
		State.logActivity("TNS_DUMP started", COLORS.AccentCyan)

		animConn = RunService.Heartbeat:Connect(function(dt)
			if not overlay.Parent or dumpingState ~= "running" then
				return
			end
			animTime += dt
			local t = (math.sin(animTime * 3.0) + 1) * 0.5
			progressFill.Size = UDim2.fromScale(0.32, 1)
			progressFill.Position = UDim2.fromScale(t * 0.68, 0)
		end)

		task.spawn(function()
			local okFetch, src = pcall(function()
				return game:HttpGet(TNS_DUMP_URL, true)
			end)
			if not okFetch or type(src) ~= "string" or src == "" then
				State.isDumpingMap = false
				dumpingState = "failed"
				if overlay.Parent then
					progressText.TextColor3 = COLORS.AccentDanger
					progressText.Text = "Failed to download TNS_DUMP"
					progressFill.BackgroundColor3 = COLORS.AccentDanger
					progressFill.Position = UDim2.fromScale(0, 0)
					progressFill.Size = UDim2.fromScale(1, 1)
					yesBtn.Text = "RETRY"
					yesBtn.Active = true
				end
				State.logActivity("TNS_DUMP download failed", COLORS.AccentDanger)
				return
			end

			local compiled, compileErr = loadFn(src, "TNS_DUMP")
			if type(compiled) ~= "function" then
				State.isDumpingMap = false
				dumpingState = "failed"
				if overlay.Parent then
					progressText.TextColor3 = COLORS.AccentDanger
					progressText.Text = "Compile error: " .. tostring(compileErr)
					progressFill.BackgroundColor3 = COLORS.AccentDanger
					progressFill.Position = UDim2.fromScale(0, 0)
					progressFill.Size = UDim2.fromScale(1, 1)
					yesBtn.Text = "RETRY"
					yesBtn.Active = true
				end
				State.logActivity("TNS_DUMP compile failed", COLORS.AccentDanger)
				return
			end

			local okRun, synsaveinstance = pcall(compiled)
			if not okRun or type(synsaveinstance) ~= "function" then
				State.isDumpingMap = false
				dumpingState = "failed"
				if overlay.Parent then
					progressText.TextColor3 = COLORS.AccentDanger
					progressText.Text = "Init failed: " .. tostring(synsaveinstance)
					progressFill.BackgroundColor3 = COLORS.AccentDanger
					progressFill.Position = UDim2.fromScale(0, 0)
					progressFill.Size = UDim2.fromScale(1, 1)
					yesBtn.Text = "RETRY"
					yesBtn.Active = true
				end
				State.logActivity("TNS_DUMP init failed", COLORS.AccentDanger)
				return
			end

			attachStatusMirror()
			if overlay.Parent and dumpingState == "running" then
				progressText.Text = "Running saveinstance..."
			end

			local okSave, saveErr = pcall(synsaveinstance, {})
			State.isDumpingMap = false
			if okSave then
				dumpingState = "done"
				if overlay.Parent then
					if string.sub(string.lower(progressText.Text), 1, 5) ~= "saved" then
						progressText.Text = "Saved! Check executor workspace folder."
					end
					progressText.TextColor3 = COLORS.AccentMint
					progressFill.BackgroundColor3 = COLORS.AccentMint
					progressFill.Position = UDim2.fromScale(0, 0)
					progressFill.Size = UDim2.fromScale(1, 1)
					yesBtn.Text = "DONE"
					yesBtn.Active = true
					yesBtn.MouseButton1Click:Once(closeOverlay)
				end
				State.logActivity("TNS_DUMP completed", COLORS.AccentMint)
			else
				dumpingState = "failed"
				if overlay.Parent then
					progressText.TextColor3 = COLORS.AccentDanger
					progressText.Text = "Failed: " .. tostring(saveErr)
					progressFill.BackgroundColor3 = COLORS.AccentDanger
					progressFill.Position = UDim2.fromScale(0, 0)
					progressFill.Size = UDim2.fromScale(1, 1)
					yesBtn.Text = "CLOSE"
					yesBtn.Active = true
					yesBtn.MouseButton1Click:Once(closeOverlay)
				end
				State.logActivity("TNS_DUMP failed", COLORS.AccentDanger)
			end
		end)
	end)
end

return TNSDump
