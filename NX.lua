-- NX_ : animation log + player (R6). LocalScript in StarterPlayerScripts
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Market = game:GetService("MarketplaceService")
local LP = Players.LocalPlayer
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local COOLDOWN, KEY = 0.25, Enum.KeyCode.RightControl

local conns, names, creators = {}, {}, {}
local function on(signal, fn)
	local c = signal:Connect(fn)
	table.insert(conns, c)
	return c
end

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o) make("UICorner", {CornerRadius = UDim.new(0, 6)}, o) end

local function text(class, str, x, y, w, h, parent)
	return make(class, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, Text = str, TextColor3 = WHITE, TextSize = 12,
		Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
end

local function button(str, x, y, w, parent, fn)
	local b = text("TextButton", str, x, y, w, 24, parent)
	b.BackgroundColor3, b.BackgroundTransparency = BLACK, 0.25
	b.TextXAlignment = Enum.TextXAlignment.Center
	round(b)
	make("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Transparency = 0.6}, b)
	b.Activated:Connect(function() fn(b) end)
	b.MouseEnter:Connect(function() b.BackgroundColor3, b.TextColor3 = WHITE, BLACK end)
	b.MouseLeave:Connect(function() b.BackgroundColor3, b.TextColor3 = BLACK, WHITE end)
	return b
end

local playerGui = LP:WaitForChild("PlayerGui")
local gui = make("ScreenGui", {Name = "NX_", ResetOnSpawn = false, DisplayOrder = 999})
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = playerGui end

local main = make("Frame", {
	Size = UDim2.fromOffset(680, 470), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), ClipsDescendants = true,
	BackgroundColor3 = BLACK, BackgroundTransparency = 0.75, Active = true,
}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 14)}, main)
local scale = make("UIScale", {}, main)
local function fit()
	local v = gui.AbsoluteSize
	if v.X > 0 then scale.Scale = math.min(1, (v.X - 20) / 680, (v.Y - 80) / 470) end
end
on(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
fit()
make("Frame", {Position = UDim2.fromOffset(12, 40), Size = UDim2.fromOffset(656, 1),
	BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0}, main)
make("UIStroke", {Color = WHITE, Transparency = 0.4}, main)

local title = text("TextLabel", "NX_", 14, 8, 60, 26, main)
title.Font, title.TextSize = Enum.Font.GothamBlack, 20
local countText = text("TextLabel", "0 logs", 80, 9, 200, 26, main)

local function input(hint, x, y, w)
	local b = text("TextBox", "", x, y, w, 24, main)
	b.PlaceholderText, b.ClearTextOnFocus = hint, false
	b.BackgroundColor3, b.BackgroundTransparency = WHITE, 0.88
	round(b)
	return b
end

local idBox = input("Animation ID...", 12, 48, 380)
local info = text("TextLabel", "No animation playing", 16, 80, 648, 20, main)
local timeText = text("TextLabel", "0.00 / 0.00", 16, 102, 648, 20, main)
local search = input("search...", 412, 132, 256)

-- copy: clipboard if there is one, otherwise ID box / Output
local function copy(str, btn)
	local old = btn.Text
	if setclipboard then
		setclipboard(str)
		btn.Text = "OK"
	elseif str:find("\n") then
		print(str)
		btn.Text = "OUTPUT"
	else
		idBox.Text = str
		idBox:CaptureFocus()
		idBox.SelectionStart, idBox.CursorPosition = 1, #str + 1
		btn.Text = "IN BOX"
	end
	task.delay(0.8, function() btn.Text = old end)
end

-- player
local current, currentId, looping, run = nil, nil, false, 0

local function stop()
	run += 1
	if current then
		current:Stop(0.1)
		current:Destroy()
		current = nil
	end
	currentId = nil
	timeText.Text = "0.00 / 0.00"
end

local function play(raw)
	local id = tostring(raw):match("%d+")
	if not id then return end
	stop()
	local mine = run
	local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		info.Text = "Character not ready"
		return
	end
	if hum.RigType ~= Enum.HumanoidRigType.R6 then
		info.Text = "R6 only"
		return
	end

	currentId = id
	local anim = make("Animation", {AnimationId = "rbxassetid://" .. id})
	local ok, t = pcall(animator.LoadAnimation, animator, anim)
	if not ok then
		info.Text = "Can't load " .. id
		return
	end
	current = t
	t.Priority, t.Looped = Enum.AnimationPriority.Action, looping
	t:Play()
	info.Text = "ID " .. id .. "  |  R6  |  loading name..."

	task.spawn(function()
		local good, data = pcall(Market.GetProductInfo, Market, tonumber(id))
		if run == mine and good then
			info.Text = ("%s  |  by %s (%s)  |  ID %s"):format(data.Name, data.Creator.Name, tostring(data.Creator.CreatorTargetId), id)
		end
	end)
	task.spawn(function()
		while run == mine do
			timeText.Text = ("time %.2f / %.2f  |  %s  |  speed %.1f  |  loop %s  |  %s"):format(
				t.TimePosition, t.Length, t.Priority.Name, t.Speed, t.Looped and "on" or "off", t.IsPlaying and "playing" or "stopped")
			task.wait(0.1)
		end
	end)
end

button("PLAY", 400, 48, 84, main, function() play(idBox.Text) end)
button("STOP", 490, 48, 84, main, stop)
button("LOOP: OFF", 580, 48, 88, main, function(b)
	looping = not looping
	b.Text = looping and "LOOP: ON" or "LOOP: OFF"
	if current then current.Looped = looping end
end)

-- log
local scroll = make("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 164), Size = UDim2.fromOffset(656, 294),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, main)
make("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)

local entries, byKey, filter, paused, order = {}, {}, "ALL", false, 0

local function matches(e)
	if filter == "LOCAL" and not e.isLocal then return false end
	if filter == "OTHERS" and e.isLocal then return false end
	return e.label.Text:lower():find(search.Text:lower(), 1, true) ~= nil
end
local function applyFilter()
	for _, e in ipairs(entries) do e.row.Visible = matches(e) end
end
search:GetPropertyChangedSignal("Text"):Connect(applyFilter)

local filterButtons = {}
local function paintFilters()
	for name, b in pairs(filterButtons) do
		local active = name == filter
		b.BackgroundColor3 = active and WHITE or BLACK
		b.BackgroundTransparency = active and 0 or 0.25
		b.TextColor3 = active and BLACK or WHITE
	end
end
local function addFilter(name, label, x, w)
	local b = button(label, x, 132, w, main, function()
		filter = name
		paintFilters()
		applyFilter()
	end)
	b.MouseLeave:Connect(paintFilters)
	filterButtons[name] = b
end
addFilter("ALL", "ALL", 12, 46)
addFilter("LOCAL", "ONLY LOCAL", 62, 92)
addFilter("OTHERS", "EXCEPT LOCAL", 158, 108)
paintFilters()
button("PAUSE", 274, 132, 68, main, function(b)
	paused = not paused
	b.Text = paused and "RESUME" or "PAUSE"
end)
button("CLEAR", 346, 132, 60, main, function()
	for _, e in ipairs(entries) do e.row:Destroy() end
	table.clear(entries)
	table.clear(byKey)
	countText.Text = "0 logs"
end)
button("COPY ALL", 540, 9, 90, main, function(b)
	local lines = {"-- NX_"}
	for _, e in ipairs(entries) do
		if matches(e) then table.insert(lines, e.label.Text) end
	end
	copy(table.concat(lines, "\n\n"), b)
end)

local function refresh(e)
	e.label.Text = ("%s\nID: %s  |  by %s\n%s  x%d  [%s]\n%s"):format(
		names[e.id] or "Animation", e.id:match("%d+") or e.id, creators[e.id] or "?", e.owner, e.count, e.time, e.extra)
	e.row.Visible = matches(e)
end

local function addLog(owner, isLocal, id, extra)
	local key = owner .. "|" .. id
	local e = byKey[key]
	if e then
		if os.clock() - e.last < COOLDOWN then return end
		e.count += 1
	else
		order += 1
		local row = make("Frame", {Size = UDim2.fromOffset(648, 70), BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.92, LayoutOrder = order}, scroll)
		round(row)
		local label = text("TextLabel", "", 10, 4, 420, 62, row)
		make("UIStroke", {Color = WHITE, Transparency = 0.8}, row)
		label.TextSize = 11
		e = {row = row, label = label, owner = owner, isLocal = isLocal, id = id, count = 1, key = key}
		button("PLAY", 436, 23, 50, row, function() play(id) end)
		button("STOP", 490, 23, 50, row, function()
			if currentId == id:match("%d+") then stop() end
			local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			if not animator then return end
			for _, t in ipairs(animator:GetPlayingAnimationTracks()) do
				if t.Animation and t.Animation.AnimationId == id then t:Stop(0.1) end
			end
		end)
		button("COPY", 544, 23, 52, row, function(b) copy(id, b) end)
		button("LUA", 600, 23, 42, row, function(b)
			copy(('local a = Instance.new("Animation")\na.AnimationId = "%s"\ngame.Players.LocalPlayer.Character.Humanoid:LoadAnimation(a):Play()'):format(id), b)
		end)
		byKey[key] = e
		table.insert(entries, e)
		countText.Text = #entries .. " logs"
		local num = tonumber(id:match("%d+"))
		if num and not names[id] then
			task.spawn(function()
				local ok, data = pcall(Market.GetProductInfo, Market, num)
				if ok then
					names[id], creators[id] = data.Name, data.Creator.Name
					for _, other in ipairs(entries) do
						if other.id == id then refresh(other) end
					end
				end
			end)
		end
	end
	e.last, e.extra, e.time = os.clock(), extra, os.date("%H:%M:%S")
	refresh(e)
end

local hooked = setmetatable({}, {__mode = "k"})
local function hook(an)
	if not an:IsA("Animator") or hooked[an] then return end
	hooked[an] = true
	on(an.AnimationPlayed, function(t)
		if paused or not t.Animation then return end
		local id = t.Animation.AnimationId
		local model = an:FindFirstAncestorOfClass("Model")
		local plr = model and Players:GetPlayerFromCharacter(model)
		local isLocal = plr == LP
		if isLocal and currentId and id:find(currentId, 1, true) then return end
		local owner = isLocal and "you" or plr and plr.Name or model and model.Name or "?"
		addLog(owner, isLocal, id, ("length %.2fs  |  %s  |  %s  |  speed %.1f"):format(t.Length, t.Priority.Name, t.Looped and "loop" or "once", t.Speed))
	end)
end
for _, d in ipairs(workspace:GetDescendants()) do hook(d) end
on(workspace.DescendantAdded, hook)
on(LP.CharacterAdded, stop)

-- drag, hide (RightCtrl), close
local dragging, from, start
main.InputBegan:Connect(function(i)
	if (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch)
		and i.Position.Y - main.AbsolutePosition.Y < 40 * scale.Scale then
		dragging, from, start = true, i.Position, main.Position
		i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)
on(UIS.InputChanged, function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - from
		local v, size = gui.AbsoluteSize, main.AbsoluteSize
		local mx, my = math.max(0, (v.X - size.X) / 2), math.max(0, (v.Y - size.Y) / 2)
		main.Position = UDim2.new(0.5, math.clamp(start.X.Offset + d.X, -mx, mx), 0.5, math.clamp(start.Y.Offset + d.Y, -my, my))
	end
end)
on(UIS.InputBegan, function(i, used)
	if not used and i.KeyCode == KEY then main.Visible = not main.Visible end
end)
button("X", 640, 9, 28, main, function()
	stop()
	for _, c in ipairs(conns) do c:Disconnect() end
	gui:Destroy()
end)
