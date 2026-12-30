--@curseforge-project-slug: libdbicon-1-0@
-----------------------------------------------------------------------
-- LibDBIcon-1.0
--
-- Allows addons to easily create a lightweight minimap icon as an alternative to heavier LDB displays.
--

local DBICON10 = "LibDBIcon-1.0"
local DBICON10_MINOR = 1058 -- Bump on changes
if not LibStub then error(DBICON10 .. " requires LibStub.") end
local ldb = LibStub("LibDataBroker-1.1", true)
if not ldb then error(DBICON10 .. " requires LibDataBroker-1.1.") end
local lib, oldMinor = LibStub:NewLibrary(DBICON10, DBICON10_MINOR)
if not lib then return end

lib.objects = lib.objects or {}
lib.callbackRegistered = lib.callbackRegistered or nil
lib.callbacks = lib.callbacks or LibStub("CallbackHandler-1.0"):New(lib)
lib.radius = type(lib.radius) == "number" and lib.radius or 10
local next, Minimap, CreateFrame, AddonCompartmentFrame = next, Minimap, CreateFrame, AddonCompartmentFrame
lib.tooltip = lib.tooltip or CreateFrame("GameTooltip", "LibDBIconTooltip", UIParent, "GameTooltipTemplate")
local dragging
local dragButtons = setmetatable({}, {__mode = "k"})
local checkDragging
local legacy = {}
if (oldMinor == 56 or oldMinor == 57) and lib.Unlock then
	local function ignore() end
	local probe = {icon = {UpdateCoord = ignore}, LockHighlight = ignore, UnlockHighlight = ignore, Hide = ignore}
	function probe:SetScript(key, func) self[key] = func end
	local objects, tooltip = lib.objects, lib.tooltip
	lib.objects, lib.tooltip = {[probe] = probe}, probe
	local ok = pcall(function()
		lib:Unlock(probe)
		probe:OnDragStart()
		legacy.OnUpdate = probe.OnUpdate
		probe:OnDragStop()
		legacy.OnDragStart, legacy.OnDragStop = probe.OnDragStart, probe.OnDragStop
	end)
	lib.objects, lib.tooltip = objects, tooltip
	if not ok then legacy = {} end
end
local lateLoad = not lib.loggedIn and IsLoggedIn and IsLoggedIn()
if lateLoad then lib.loggedIn = true end
local legacyPending = (oldMinor == 56 or oldMinor == 57) and (lateLoad or lib.EnableLibrary)
local pendingVisibility = (not lib.loggedIn or legacyPending) and {}
local objects = lib.objects
local pendingRegistry
if not lib.loggedIn and (oldMinor == 14 or oldMinor == 56 or oldMinor == 57) and not getmetatable(objects) then
	pendingRegistry, objects = objects, {}
	for name, button in next, pendingRegistry do
		objects[name], pendingRegistry[name] = button, nil
	end
	setmetatable(pendingRegistry, {__index = objects, __newindex = objects})
end

local function restoreRegistry()
	if not pendingRegistry then return end
	setmetatable(pendingRegistry, nil)
	for name, button in next, objects do pendingRegistry[name] = button end
	objects, pendingRegistry = pendingRegistry, nil
end

local function draggingButton()
	checkDragging()
	return dragging and dragging.button
end

function lib:IconCallback(event, name, key, value)
	if lib.objects[name] then
		if key == "icon" then
			lib.objects[name].icon:SetTexture(value)
			if lib:IsButtonInCompartment(name) and lib:IsButtonCompartmentAvailable() then
				local addonList = AddonCompartmentFrame.registeredAddons
				for i =1, #addonList do
					if addonList[i].text == name then
						addonList[i].icon = value
						return
					end
				end
			end
		elseif key == "iconCoords" then
			lib.objects[name].icon:UpdateCoord()
		elseif key == "iconR" then
			local _, g, b = lib.objects[name].icon:GetVertexColor()
			lib.objects[name].icon:SetVertexColor(value, g, b)
		elseif key == "iconG" then
			local r, _, b = lib.objects[name].icon:GetVertexColor()
			lib.objects[name].icon:SetVertexColor(r, value, b)
		elseif key == "iconB" then
			local r, g = lib.objects[name].icon:GetVertexColor()
			lib.objects[name].icon:SetVertexColor(r, g, value)
		end
	end
end
ldb.RegisterCallback(lib, "LibDataBroker_AttributeChanged__icon", "IconCallback")
ldb.RegisterCallback(lib, "LibDataBroker_AttributeChanged__iconCoords", "IconCallback")
ldb.RegisterCallback(lib, "LibDataBroker_AttributeChanged__iconR", "IconCallback")
ldb.RegisterCallback(lib, "LibDataBroker_AttributeChanged__iconG", "IconCallback")
ldb.RegisterCallback(lib, "LibDataBroker_AttributeChanged__iconB", "IconCallback")
lib.callbackRegistered = true

local function createFadeOut(button)
	button.fadeOut = button:CreateAnimationGroup()
	local animIn = button.fadeOut:CreateAnimation("Alpha")
	animIn:SetOrder(1)
	animIn:SetDuration(0)
	animIn:SetChange(1)
	local animOut = button.fadeOut:CreateAnimation("Alpha")
	animOut:SetOrder(2)
	animOut:SetDuration(0.2)
	animOut:SetChange(-1)
	animOut:SetStartDelay(1)
end

local function playFadeOut(button)
	button:SetAlpha(0)
	button.fadeOut:Play()
end

local function getAnchors(frame)
	local x, y = frame:GetCenter()
	if not x or not y then return "CENTER" end
	local hhalf = (x > UIParent:GetWidth()*2/3) and "RIGHT" or (x < UIParent:GetWidth()/3) and "LEFT" or ""
	local vhalf = (y > UIParent:GetHeight()/2) and "TOP" or "BOTTOM"
	return vhalf..hhalf, frame, (vhalf == "TOP" and "BOTTOM" or "TOP")..hhalf
end

local function onEnter(self)
	if draggingButton() then return end

	for _, button in next, objects do
		if button.showOnMouseover then
			button.fadeOut:Stop()
			button:SetAlpha(1)
		end
	end

	local obj = self.dataObject
	if obj.OnTooltipShow then
		lib.tooltip:SetOwner(self, "ANCHOR_NONE")
		lib.tooltip:SetPoint(getAnchors(self))
		obj.OnTooltipShow(lib.tooltip)
		lib.tooltip:Show()
	elseif obj.OnEnter then
		obj.OnEnter(self)
	end
end

local function onLeave(self)
	lib.tooltip:Hide()

	if not draggingButton() then
		for _, button in next, objects do
			if button.showOnMouseover then
				playFadeOut(button)
			end
		end
	end

	local obj = self.dataObject
	if obj.OnLeave then
		obj.OnLeave(self)
	end
end

local function onEnterCompartment(self, menu)
	local buttonName = menu.text
	local object = lib.objects[buttonName]
	if object and object.dataObject then
		if object.dataObject.OnTooltipShow then
			lib.tooltip:SetOwner(self, "ANCHOR_NONE")
			lib.tooltip:SetPoint(getAnchors(self))
			object.dataObject.OnTooltipShow(lib.tooltip)
			lib.tooltip:Show()
		elseif object.dataObject.OnEnter then
			object.dataObject.OnEnter(self)
		end
	end
end

local function onLeaveCompartment(self, menu)
	lib.tooltip:Hide()

	local buttonName = menu.text
	local object = lib.objects[buttonName]
	if object and object.dataObject then
		if object.dataObject.OnLeave then
			object.dataObject.OnLeave(self)
		end
	end
end

--------------------------------------------------------------------------------

local onDragStart, onDragStop, updatePosition, arrangeButtons, savedAngle
local temporaryAngles = setmetatable({}, {__mode = "k"})

do
	local minimapShapes = {
		["ROUND"] = {true, true, true, true},
		["SQUARE"] = {false, false, false, false},
		["CORNER-TOPLEFT"] = {false, false, false, true},
		["CORNER-TOPRIGHT"] = {false, false, true, false},
		["CORNER-BOTTOMLEFT"] = {false, true, false, false},
		["CORNER-BOTTOMRIGHT"] = {true, false, false, false},
		["SIDE-LEFT"] = {false, true, false, true},
		["SIDE-RIGHT"] = {true, false, true, false},
		["SIDE-TOP"] = {false, false, true, true},
		["SIDE-BOTTOM"] = {true, true, false, false},
		["TRICORNER-TOPLEFT"] = {false, true, true, true},
		["TRICORNER-TOPRIGHT"] = {true, false, true, true},
		["TRICORNER-BOTTOMLEFT"] = {true, true, false, true},
		["TRICORNER-BOTTOMRIGHT"] = {true, true, true, false},
	}

	local rad, cos, sin, sqrt, max, min = math.rad, math.cos, math.sin, math.sqrt, math.max, math.min
	local function geometry()
		local minimapShape = type(GetMinimapShape) == "function" and GetMinimapShape() or "ROUND"
		local quadTable = minimapShapes[minimapShape] or minimapShapes.ROUND
		local w = (Minimap:GetWidth() / 2) + lib.radius
		local h = (Minimap:GetHeight() / 2) + lib.radius
		return quadTable, w, h
	end

	local function coordinates(position, quadTable, w, h)
		local angle = rad(position)
		local x, y, q = cos(angle), sin(angle), 1
		if x < 0 then q = q + 1 end
		if y > 0 then q = q + 2 end
		if quadTable[q] then
			x, y = x*w, y*h
		else
			local diagRadiusW = sqrt(2*(w)^2)-10
			local diagRadiusH = sqrt(2*(h)^2)-10
			x = max(-w, min(x*diagRadiusW, w))
			y = max(-h, min(y*diagRadiusH, h))
		end
		return x, y
	end

	function updatePosition(button, position)
		local x, y = coordinates(tonumber(position) or 225, geometry())
		button:SetPoint("CENTER", Minimap, "CENTER", x, y)
	end

	function savedAngle(button)
		if button.db then return tonumber(button.db.minimapPos) end
		return tonumber(button.minimapPos)
	end

	local function angleFor(button)
		local saved = savedAngle(button)
		local manual = temporaryAngles[button]
		if manual and manual.saved == saved and manual.db == button.db then return manual.angle end
		temporaryAngles[button] = nil
		return saved
	end

	local automatic = setmetatable({}, {__mode = "k"})
	local function bounds(button)
		local scale = button.GetEffectiveScale and button:GetEffectiveScale() or 1
		return scale, (button.GetWidth and button:GetWidth() or 31) * scale / 2, (button.GetHeight and button:GetHeight() or 31) * scale / 2
	end

	local function screenBounds()
		local cx, cy = Minimap:GetCenter()
		if not cx or not cy then return end
		local mapScale, screenScale = Minimap:GetEffectiveScale(), UIParent:GetEffectiveScale()
		local left, bottom = -cx * mapScale, -cy * mapScale
		return left, bottom, left + UIParent:GetWidth() * screenScale, bottom + UIParent:GetHeight() * screenScale, mapScale
	end

	local function layout(project, overrides, left, bottom, right, top)
		local occupied, pending, positions = {}, {}, {}
		local function center(angle, scale, w, h)
			local x, y = project(angle, scale)
			if not left then return x, y end
			return max(left + w, min(right - w, x)), max(bottom + h, min(top - h, y))
		end
		local function place(button, angle, target)
			target = target or positions
			target[button] = angle
			if button:IsShown() then
				local scale, w, h = bounds(button)
				local x, y = center(angle, scale, w, h)
				occupied[#occupied + 1] = {x = x, y = y, w = w, h = h}
			end
		end
		local function clearance(angle, scale, w, h)
			local x, y = center(angle, scale, w, h)
			local space = math.huge
			for _, other in ipairs(occupied) do
				space = min(space, max(math.abs(x - other.x) - other.w - w, math.abs(y - other.y) - other.h - h))
			end
			return space
		end
		for name, button in next, objects do
			if not overrides or overrides[button] then
				local angle = overrides and tonumber(overrides[button]) or angleFor(button)
				if angle then
					place(button, angle)
				elseif not button:IsShown() then
					positions[button] = automatic[button] or 225
				else
					pending[#pending + 1] = name
				end
			end
		end
		local fixed, crowded = #occupied, false
		table.sort(pending, function(a, b) return tostring(a) < tostring(b) end)
		for _, name in ipairs(pending) do
			local button = objects[name]
			local previous = automatic[button]
			if previous and clearance(previous, bounds(button)) >= 0 then place(button, previous) end
		end
		for _, name in ipairs(pending) do
			local button = objects[name]
			if not positions[button] then
				local scale, w, h = bounds(button)
				local best, gap = 225, -math.huge
				for i = 0, 71 do
					local candidate = (225 + i * 5) % 360
					local space = clearance(candidate, scale, w, h)
					if space > gap then best, gap = candidate, space end
					if space >= 8 * scale then break end
				end
				if gap < 0 then crowded = true end
				place(button, best)
			end
		end
		if crowded then
			local function fit(start, step)
				for i = #occupied, fixed + 1, -1 do occupied[i] = nil end
				local candidate, angle = {}, start
				for i, name in ipairs(pending) do
					local button = objects[name]
					local scale, w, h = bounds(button)
					while clearance(angle % 360, scale, w, h) < 0.05 * scale do
						if step or angle >= start + 359 then return false end
						angle = angle + 1
					end
					place(button, angle % 360, candidate)
					if step then angle = start + i * step end
				end
				for button, angle in pairs(candidate) do positions[button] = angle end
				return true
			end
			local step = 360 / #pending
			for i = 0, 7 do
				if fit(225 + i * step / 8, step) then return positions end
			end
			for i = 0, 3 do
				if fit(225 + i * 15) then break end
			end
		end
		return positions
	end

	function lib:GetButtonLayout(overrides, project)
		return layout(project, overrides, screenBounds())
	end

	local lastShape, lastWidth, lastHeight
	local lastLeft, lastBottom, lastRight, lastTop, lastScale
	function arrangeButtons(target, reset, checkOnly)
		if not lib.loggedIn and not reset then
			if target then updatePosition(target, angleFor(target)) end
			return
		end
		local shape, width, height = geometry()
		local left, bottom, right, top, scale = screenBounds()
		reset = reset or shape ~= lastShape or width ~= lastWidth or height ~= lastHeight
		local changed = left ~= lastLeft or bottom ~= lastBottom or right ~= lastRight or top ~= lastTop or scale ~= lastScale
		if checkOnly and (not left or not (reset or changed)) then return end
		lastShape, lastWidth, lastHeight = shape, width, height
		lastLeft, lastBottom, lastRight, lastTop, lastScale = left, bottom, right, top, scale
		local function project(angle, scale)
			local x, y = coordinates(angle, shape, width, height)
			return x * scale, y * scale
		end
		local moved = {}
		for button, angle in pairs(layout(project, nil, left, bottom, right, top)) do
			local previous = automatic[button]
			local auto = not angleFor(button) and button:IsShown()
			automatic[button] = auto and angle or nil
			if reset or target == button or (auto and previous ~= angle) or button:GetNumPoints() == 0 then
				local x, y = coordinates(angle, shape, width, height)
				button:SetPoint("CENTER", Minimap, "CENTER", x, y)
				moved[button] = true
			end
		end
		if changed or next(moved) then lib.callbacks:Fire("LibDBIcon_LayoutChanged", moved) end
	end

	local watcher = CreateFrame("Frame", nil, Minimap)
	local elapsed = 0
	watcher:SetScript("OnUpdate", function(self, delta)
		elapsed = elapsed + delta
		if elapsed < 0.1 then return end
		elapsed = 0
		local _, minor = LibStub(DBICON10)
		if minor ~= DBICON10_MINOR then self:SetScript("OnUpdate", nil) return end
		if lib.loggedIn and not lib.disabled and not dragging and next(objects) and not InCombatLockdown() then
			arrangeButtons(nil, false, true)
		end
	end)
end

local function onClick(self, b)
	if self.dataObject.OnClick then
		self.dataObject.OnClick(self, b)
	end
end

local function onMouseDown(self)
	self.isMouseDown = true
	self.icon:UpdateCoord()
end

local function onMouseUp(self)
	self.isMouseDown = false
	self.icon:UpdateCoord()
end

local function getHandler(button, event)
	local getter = button.GetScript
	if getter then return getter(button, event) end
end

local function stopDragging(button, ...)
	local active = dragging
	if not active or active.button ~= button then return end
	dragging = nil
	local current = getHandler(button, "OnUpdate")
	if active.finish then
		active.finish(button, ...)
		if legacy.OnDragStop and getHandler(button, "OnUpdate") == active.update then legacy.OnDragStop(button) end
	end
	local after = getHandler(button, "OnUpdate")
	if not after or after == active.update then
		if current == active.update then current = active.previous end
		button:SetScript("OnUpdate", current)
	end
	if active.moved then arrangeButtons() end
	if active.finish and legacy.OnDragStop then return end
	button.isMouseDown = false
	button.icon:UpdateCoord()
	button:UnlockHighlight()
	for _, other in next, objects do
		if other.showOnMouseover then playFadeOut(other) end
	end
end

function checkDragging()
	local active = dragging
	if not active then return end
	local button = active.button
	if lib.objects[active.name] ~= button or button.db ~= active.db or (button.db and button.db.lock)
		or not button:IsVisible() or getHandler(button, "OnUpdate") ~= active.update then
		stopDragging(button)
	end
end

do
	local deg, atan2 = math.deg, math.atan2
	local function moveButton(self)
		local mx, my = Minimap:GetCenter()
		local px, py = GetCursorPosition()
		local scale = Minimap:GetEffectiveScale()
		if not mx or not my or not px or not py or not scale or scale <= 0 then return end
		local pos = deg(atan2(py / scale - my, px / scale - mx)) % 360
		if self.db then
			self.db.minimapPos = pos
		else
			self.minimapPos = pos
		end
		temporaryAngles[self] = nil
		if dragging and dragging.button == self then dragging.moved = true end
		updatePosition(self, pos)
	end

	function onDragStart(self, ...)
		local state = dragButtons[self]
		if not state or state.locked or (self.db and self.db.lock) or lib.objects[state.name] ~= self or not self:IsVisible() then return end
		if dragging then stopDragging(dragging.button) end
		local active = {button = self, db = self.db, name = state.name, previous = getHandler(self, "OnUpdate")}
		active.update = function(button, ...)
			if dragging ~= active then return end
			if active.previous then active.previous(button, ...) end
			checkDragging()
			if dragging == active then moveButton(button) end
		end
		local start = state.start or legacy.OnDragStart
		if start then
			start(self, ...)
			local update = getHandler(self, "OnUpdate")
			if not ((legacy.OnUpdate and update == legacy.OnUpdate) or (oldMinor == 14 and self.isMoving)) then
				state.custom = true
				return
			end
			active.finish = state.stop or legacy.OnDragStop
			dragging = active
			self:SetScript("OnUpdate", active.update)
			checkDragging()
			return
		end
		dragging = active
		self:LockHighlight()
		self.isMouseDown = true
		self.icon:UpdateCoord()
		self:SetScript("OnUpdate", active.update)
		lib.tooltip:Hide()
		for _, button in next, objects do
			if button.showOnMouseover then
				button.fadeOut:Stop()
				button:SetAlpha(1)
			end
		end
	end
end

function onDragStop(self, ...)
	local state = dragButtons[self]
	if state and state.custom then
		state.custom = nil
		if state.stop and state.stop ~= legacy.OnDragStop then state.stop(self, ...) end
	else
		stopDragging(self, ...)
	end
end

local function configureDrag(name, button, locked, oldStart, oldStop)
	local state = dragButtons[button]
	if not state then
		state = {name = name, start = oldStart, stop = oldStop}
		dragButtons[button] = state
		button:SetClampedToScreen(true)
		button:HookScript("OnHide", stopDragging)
		button:HookScript("OnMouseUp", function(self, mouse)
			if mouse == "LeftButton" then stopDragging(self, mouse) end
		end)
	end
	state.locked = locked
	local start, stop = getHandler(button, "OnDragStart"), getHandler(button, "OnDragStop")
	if locked then
		stopDragging(button)
		if start == onDragStart then button:SetScript("OnDragStart", nil) end
		if stop == onDragStop then button:SetScript("OnDragStop", nil) end
	else
		if not start then button:SetScript("OnDragStart", onDragStart) end
		if not stop then button:SetScript("OnDragStop", onDragStop) end
	end
end

local defaultCoords = {0, 1, 0, 1}
local function updateCoord(self)
	local coords = self:GetParent().dataObject.iconCoords or defaultCoords
	local deltaX, deltaY = 0, 0
	if not self:GetParent().isMouseDown then
		deltaX = (coords[2] - coords[1]) * 0.05
		deltaY = (coords[4] - coords[3]) * 0.05
	end
	self:SetTexCoord(coords[1] + deltaX, coords[2] - deltaX, coords[3] + deltaY, coords[4] - deltaY)
end

local function createButton(name, object, db, customCompartmentIcon)
	local button = CreateFrame("Button", "LibDBIcon10_"..name, Minimap)
	button.dataObject = object
	button.db = db
	lib.objects[name] = button

	button:SetFrameStrata("MEDIUM")
	if button.SetFixedFrameStrata then
		button:SetFixedFrameStrata(true)
	end
	button:SetFrameLevel(8)
	if button.SetFixedFrameLevel then
		button:SetFixedFrameLevel(true)
	end
	button:RegisterForClicks("anyUp")
	button:RegisterForDrag("LeftButton")
	lib:ResetButtonHighlightTexture(name)
	lib:ResetButtonSize(name)

	local border = button:CreateTexture(nil, "OVERLAY")
	button.border = border
	lib:ResetButtonBorder(name)

	local background = button:CreateTexture(nil, "BACKGROUND")
	button.background = background
	lib:ResetButtonBackground(name)

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(object.icon)
	local r, g, b = icon:GetVertexColor()
	icon:SetVertexColor(object.iconR or r, object.iconG or g, object.iconB or b)
	icon.UpdateCoord = updateCoord
	icon:UpdateCoord()
	button.icon = icon
	lib:ResetButtonIcon(name)

	button.isMouseDown = false
	button:SetScript("OnEnter", onEnter)
	button:SetScript("OnLeave", onLeave)
	button:SetScript("OnClick", onClick)
	button:SetScript("OnMouseDown", onMouseDown)
	button:SetScript("OnMouseUp", onMouseUp)
	configureDrag(name, button, db and db.lock)

	createFadeOut(button)

	if lib.loggedIn then
		if not lib.disabled and (not db or not db.hide) then
			button:Show()
		else
			button:Hide()
		end
		arrangeButtons(button)
	end

	if db and db.showInCompartment then
		lib:AddButtonToCompartment(name, customCompartmentIcon)
	end
	lib.callbacks:Fire("LibDBIcon_IconCreated", button, name) -- Fire 'Icon Created' callback
end

-- Wait a bit with the initial positioning to let any GetMinimapShape addons
-- load up.
if pendingVisibility then
	local frame = CreateFrame("Frame")
	frame:SetScript("OnEvent", function(self, event)
		restoreRegistry()
		self:UnregisterEvent(event)
		if event == "PLAYER_LOGIN" then return end
		self:SetScript("OnEvent", nil)
		local _, minor = LibStub(DBICON10)
		if minor ~= DBICON10_MINOR then return end
		lib.loggedIn = true
		for _, button in next, objects do
			local visible = pendingVisibility[button]
			if visible == nil then visible = not button.db or not button.db.hide end
			if not lib.disabled and visible then button:Show() else button:Hide() end
		end
		pendingVisibility = nil
		arrangeButtons(nil, true)
	end)
	if oldMinor == 14 then frame:RegisterEvent("PLAYER_LOGIN") end
	frame:RegisterEvent("PLAYER_ENTERING_WORLD")
end

if not legacy.OnDragStart then
	local function OnMinimapEnter()
		if draggingButton() then return end
		for _, button in next, objects do
			if button.showOnMouseover then
				button.fadeOut:Stop()
				button:SetAlpha(1)
			end
		end
	end
	local function OnMinimapLeave()
		if draggingButton() then return end
		for _, button in next, objects do
			if button.showOnMouseover then
				playFadeOut(button)
			end
		end
	end
	Minimap:HookScript("OnEnter", OnMinimapEnter)
	Minimap:HookScript("OnLeave", OnMinimapLeave)
end

--------------------------------------------------------------------------------
-- Button API
--

function lib:Register(name, object, db, customCompartmentIcon)
	if not object.icon then error("Can't register LDB objects without icons set!") end
	if lib:GetMinimapButton(name) then error(DBICON10.. ": Object '".. name .."' is already registered.") end
	createButton(name, object, db, customCompartmentIcon)
end

function lib:Lock(name)
	local button = lib:GetMinimapButton(name)
	if button then
		configureDrag(name, button, true)
		if button.db then button.db.lock = true end
	end
end

function lib:Unlock(name)
	local button = lib:GetMinimapButton(name)
	if button then
		if button.db then button.db.lock = nil end
		configureDrag(name, button, false)
	end
end

function lib:Hide(name)
	local button = lib:GetMinimapButton(name)
	if button then
		stopDragging(button)
		if pendingVisibility then pendingVisibility[button] = false end
		button:Hide()
	end
end

function lib:Show(name)
	if lib.disabled then return end
	local button = lib:GetMinimapButton(name)
	if button then
		if pendingVisibility then pendingVisibility[button] = true end
		button:Show()
		arrangeButtons(button)
	end
end

function lib:IsRegistered(name)
	return lib.objects[name] and true or false
end

if lib.EnableLibrary then
	lib.notCreated = lib.notCreated or {}
	function lib:DisableLibrary()
		lib.disabled = true
		for _, button in next, objects do
			stopDragging(button)
			button:Hide()
		end
	end
	function lib:EnableLibrary()
		lib.disabled = nil
		for name, button in next, objects do
			if not button.db or not button.db.hide then lib:Show(name) end
		end
	end
end

function lib:Refresh(name, db)
	local button = lib:GetMinimapButton(name)
	if button then
		if db and db ~= button.db then
			stopDragging(button)
			temporaryAngles[button] = nil
			button.db = db
		end
		local locked = button.db and button.db.lock
		if not button.db and dragButtons[button] then locked = dragButtons[button].locked end
		configureDrag(name, button, locked)
		if pendingVisibility then pendingVisibility[button] = nil end
		if not lib.disabled and (not button.db or not button.db.hide) then
			button:Show()
		else
			stopDragging(button)
			button:Hide()
		end
		arrangeButtons(button)
	end
end

function lib:ShowOnEnter(name, value)
	local button = lib:GetMinimapButton(name)
	if button then
		if value then
			button.showOnMouseover = true
			button.fadeOut:Stop()
			button:SetAlpha(0)
		else
			button.showOnMouseover = false
			button.fadeOut:Stop()
			button:SetAlpha(1)
		end
	end
end

function lib:GetMinimapButton(name)
	checkDragging()
	return lib.objects[name]
end

function lib:GetButtonList()
	local t = {}
	for name in next, objects do
		t[#t+1] = name
	end
	return t
end

function lib:SetButtonRadius(radius)
	if type(radius) == "number" then
		lib.radius = radius
		arrangeButtons(nil, true)
	end
end

function lib:SetButtonToPosition(button, position)
	button = lib.objects[button] or button
	if (type(button) == "table" or type(button) == "userdata") and type(button.SetPoint) == "function" then
		local state = dragButtons[button]
		if state and objects[state.name] == button then
			local angle = tonumber(position)
			temporaryAngles[button] = angle and {angle = angle, saved = savedAngle(button), db = button.db} or nil
			arrangeButtons(button)
		else
			updatePosition(button, position)
		end
	end
end

-- Button Configuration
function lib:SetButtonSize(name, size)
	local button = lib:GetMinimapButton(name)
	if button and type(size) == "number" then
		button:SetSize(size, size)
		arrangeButtons()
	end
end

function lib:ResetButtonSize(name)
	local button = lib:GetMinimapButton(name)
	if button then
		button:SetSize(31, 31)
		if button.icon then arrangeButtons() end
	end
end

function lib:SetButtonHighlightTexture(name, highlightTexture)
	local button = lib:GetMinimapButton(name)
	if button and (type(highlightTexture) == "number" or type(highlightTexture) == "string") then
		button:SetHighlightTexture(highlightTexture)
	end
end

function lib:ResetButtonHighlightTexture(name)
	local button = lib:GetMinimapButton(name)
	if button then
		button:SetHighlightTexture([[Interface\Minimap\UI-Minimap-ZoomButton-Highlight]])
	end
end

-- Border configuration
function lib:RemoveButtonBorder(name)
	local button = lib:GetMinimapButton(name)
	if button and button.border then
		button.border:Hide()
	end
end

function lib:SetButtonBorder(name, borderTexture, size, framePoint, offsetX, offsetY)
	local button = lib:GetMinimapButton(name)
	if button and button.border then
		lib:ResetButtonBorder(name)
		if type(borderTexture) == "number" or type(borderTexture) == "string" then
			button.border:SetTexture(borderTexture)
		end
		if type(size) == "number" then
			button.border:SetSize(size, size)
		end
		if type(framePoint) == "string" then
			button.border:ClearAllPoints()
			button.border:SetPoint(framePoint, type(offsetX) == "number" and offsetX or 0, type(offsetY) == "number" and offsetY or 0)
		end
	end
end

function lib:ResetButtonBorder(name)
	local button = lib:GetMinimapButton(name)
	if button and button.border then
		button.border:Show()
		button.border:ClearAllPoints()
		button.border:SetPoint("TOPLEFT", 0, 0)
		button.border:SetTexture([[Interface\Minimap\MiniMap-TrackingBorder]])
		button.border:SetSize(53, 53)
	end
end

-- Background configuration
function lib:RemoveButtonBackground(name)
	local button = lib:GetMinimapButton(name)
	if button and button.background then
		button.background:Hide()
	end
end

function lib:SetButtonBackground(name, backgroundTexture, size, framePoint, offsetX, offsetY)
	local button = lib:GetMinimapButton(name)
	if button and button.background then
		lib:ResetButtonBackground(name)
		if type(backgroundTexture) == "number" or type(backgroundTexture) == "string" then
			button.background:SetTexture(backgroundTexture)
		end
		if type(size) == "number" then
			button.background:SetSize(size, size)
		end
		if type(framePoint) == "string" then
			button.background:ClearAllPoints()
			button.background:SetPoint(framePoint, type(offsetX) == "number" and offsetX or 0, type(offsetY) == "number" and offsetY or 0)
		end
	end
end

function lib:ResetButtonBackground(name)
	local button = lib:GetMinimapButton(name)
	if button and button.background then
		button.background:Show()
		button.background:ClearAllPoints()
		button.background:SetTexture([[Interface\Minimap\UI-Minimap-Background]])
		button.background:SetSize(20, 20)
		button.background:SetPoint("TOPLEFT", 7, -5)
	end
end

-- Icon Configuration
function lib:SetButtonIcon(name, iconTexture, size, framePoint, offsetX, offsetY)
	local button = lib:GetMinimapButton(name)
	if button and button.icon then
		lib:ResetButtonIcon(name)
		if type(iconTexture) == "number" or type(iconTexture) == "string" then
			button.icon:SetTexture(iconTexture)
		end
		if type(size) == "number" then
			button.icon:SetSize(size, size)
		end
		if type(framePoint) == "string" then
			button.icon:ClearAllPoints()
			button.icon:SetPoint(framePoint, type(offsetX) == "number" and offsetX or 0, type(offsetY) == "number" and offsetY or 0)
		end
	end
end

function lib:ResetButtonIcon(name)
	local button = lib:GetMinimapButton(name)
	if button and button.icon then
		button.icon:SetTexture(button.dataObject.icon)
		button.icon:UpdateCoord()
		local r, g, b = button.icon:GetVertexColor()
		button.icon:SetVertexColor(button.dataObject.iconR or r, button.dataObject.iconG or g, button.dataObject.iconB or b)
		button.icon:SetSize(17, 17)
		button.icon:ClearAllPoints()
		button.icon:SetPoint("TOPLEFT", 7, -6)
	end
end

--------------------------------------------------------------------------------
-- Addon Compartment API
--

function lib:IsButtonCompartmentAvailable()
	if AddonCompartmentFrame then
		return true
	end
end

function lib:IsButtonInCompartment(buttonName)
	local object = lib.objects[buttonName]
	if object and object.db and object.db.showInCompartment then
		return true
	end
	return false
end

function lib:AddButtonToCompartment(buttonName, customIcon)
	if lib:IsButtonCompartmentAvailable() then
		local object = lib.objects[buttonName]
		if object and not object.compartmentData then
			if object.db then
				object.db.showInCompartment = true
			end
			object.compartmentData = {
				text = buttonName,
				icon = customIcon or object.dataObject.icon,
				notCheckable = true,
				registerForAnyClick = true,
				func = function(_, menuInputData, menu)
					object.dataObject.OnClick(menu, menuInputData.buttonName)
				end,
				funcOnEnter = onEnterCompartment,
				funcOnLeave = onLeaveCompartment,
			}
			AddonCompartmentFrame:RegisterAddon(object.compartmentData)
		end
	end
end

function lib:RemoveButtonFromCompartment(buttonName)
	if lib:IsButtonCompartmentAvailable() then
		local object = lib.objects[buttonName]
		if object and object.compartmentData then
			for i = 1, #AddonCompartmentFrame.registeredAddons do
				local entry = AddonCompartmentFrame.registeredAddons[i]
				if entry == object.compartmentData then
					object.compartmentData = nil
					if object.db then
						object.db.showInCompartment = nil
					end
					table.remove(AddonCompartmentFrame.registeredAddons, i)
					AddonCompartmentFrame:UpdateDisplay()
					return
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Upgrades
--

for name, button in next, objects do
	local db = button.db
	if pendingVisibility and not button:IsShown() then pendingVisibility[button] = false end
	local start, stop = getHandler(button, "OnDragStart"), getHandler(button, "OnDragStop")
	if getHandler(button, "OnUpdate") then
		if oldMinor == 14 and button.isMoving and stop then
			stop(button)
		elseif legacy.OnDragStop and getHandler(button, "OnUpdate") == legacy.OnUpdate then
			legacy.OnDragStop(button)
		end
	end
	if start then button:SetScript("OnDragStart", nil) end
	if stop then button:SetScript("OnDragStop", nil) end
	if not getHandler(button, "OnEnter") then button:SetScript("OnEnter", onEnter) end
	if not getHandler(button, "OnLeave") then button:SetScript("OnLeave", onLeave) end
	if not getHandler(button, "OnClick") then button:SetScript("OnClick", onClick) end
	if not getHandler(button, "OnMouseDown") then button:SetScript("OnMouseDown", onMouseDown) end
	if not getHandler(button, "OnMouseUp") then button:SetScript("OnMouseUp", onMouseUp) end
	configureDrag(name, button, db and db.lock, start, stop)
	if lateLoad and db and db.hide then button:Hide() end

	if not button.fadeOut then
		createFadeOut(button)
	end
	if not button.icon.UpdateCoord then
		button.icon.UpdateCoord = updateCoord
		button.isMouseDown = false
	end
end
if lib.notCreated then
	for name, pending in next, lib.notCreated do
		lib.notCreated[name] = nil
		if not lib.objects[name] then createButton(name, pending[1], pending[2]) end
	end
end

if lib.loggedIn then arrangeButtons() end
