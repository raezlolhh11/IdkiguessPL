-- Raez.Club
-- One self-contained file. The Airflow UI library (Example_luau.txt, unminified) is embedded
-- unchanged below. Premium gold: bodies, ESP and glows. Rose gold: surroundings and UI accent.
-- Guard is per server (JobId): a rejoin into a new server runs normally.

if getgenv().RaezClubJob == game.JobId then
	warn("[Raez.Club] already running in this server. Rejoin to reopen.")
	return
end
getgenv().RaezClubJob = game.JobId

-- ============ UI LIBRARY (Airflow, embedded unchanged) ============
local Library = (function()
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer

local Library = {}

Library.Flags = {}
Library.Windows = {}

local function normalize(source, map)
    local opts = {}
    if type(source) == "string" then
        opts.Name = source
    elseif type(source) == "table" then
        for key, value in pairs(source) do
            opts[key] = value
        end
    end
    for from, to in pairs(map or {}) do
        if opts[to] == nil and opts[from] ~= nil then
            opts[to] = opts[from]
        end
    end
    if opts.Range then
        opts.Min = opts.Min or opts.Range[1]
        opts.Max = opts.Max or opts.Range[2]
    end
    return opts
end

local function finishElement(tab, opts, element, frame, kind)
    element._type = kind
    element._frame = frame
    element._listeners = element._listeners or {}
    local window = tab and tab.Window
    if opts.Flag then
        Library.Flags[opts.Flag] = element
        if window then
            local callback = opts.Callback
            opts.Callback = function(...)
                if type(callback) == "function" then
                    callback(...)
                end
                window:_autoSave()
            end
        end
    end
    function element:Destroy()
        if element._destroyed then
            return
        end
        element._destroyed = true
        for _, disconnect in ipairs(element._listeners) do
            disconnect()
        end
        element._listeners = {}
        if opts.Flag and Library.Flags[opts.Flag] == element then
            Library.Flags[opts.Flag] = nil
        end
        if window then
            window._controlsDirty = true
        end
        if frame then
            frame:Destroy()
        end
    end
    return element
end

Library.Theme = {
    Background = Color3.fromRGB(20, 16, 20),
    Surface = Color3.fromRGB(24, 19, 24),
    Surface2 = Color3.fromRGB(28, 22, 28),
    Surface3 = Color3.fromRGB(42, 36, 43),
    Stroke = Color3.fromRGB(40, 32, 41),
    StrokeHover = Color3.fromRGB(88, 70, 90),
    Accent = Color3.fromRGB(235, 199, 246),
    AccentDark = Color3.fromRGB(24, 18, 26),
    Text = Color3.fromRGB(233, 229, 234),
    Muted = Color3.fromRGB(125, 115, 126),
    Warning = Color3.fromRGB(240, 176, 108),
    Success = Color3.fromRGB(150, 220, 170),
    Error = Color3.fromRGB(240, 120, 120),
}

Library.Assets = {
    Shadow = "rbxassetid://6014261993",
    Glow = "rbxassetid://8992230677",
    Logo = "rbxassetid://103859712365480",
}

local LUCIDE_URL = "https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua"
local lucideSet = nil

local function loadLucide()
    if lucideSet ~= nil then
        return lucideSet
    end
    local ok, result = pcall(function()
        local source = game:HttpGet(LUCIDE_URL)
        return loadstring(source)()
    end)
    if ok and type(result) == "table" then
        lucideSet = result
    else
        lucideSet = false
        warn("[AirFlow] lucide icons unavailable: " .. tostring(result))
    end
    return lucideSet
end

local FONT_PRESETS = {
    ValleySans = {
        Regular = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-Regular.ttf",
        Medium = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-Medium.ttf",
        SemiBold = "https://raw.githubusercontent.com/HelsinkiTypeStudio/valley-sans/main/fonts/ttf/ValleySans-SemiBold.ttf",
    },
}

local FONT_WEIGHTS = {
    Regular = { 400, Enum.FontWeight.Regular },
    Medium = { 500, Enum.FontWeight.Medium },
    SemiBold = { 600, Enum.FontWeight.SemiBold },
    Bold = { 700, Enum.FontWeight.Bold },
}

function Library:LoadFont(opts)
    opts = normalize(opts, {})
    if type(writefile) ~= "function" or type(isfile) ~= "function" or typeof(getcustomasset) ~= "function" then
        warn("[AirFlow] custom fonts need writefile, isfile and getcustomasset")
        return false
    end
    local name = opts.Name or "CustomFont"
    local weights = opts.Weights or FONT_PRESETS[name]
    if type(weights) ~= "table" then
        warn("[AirFlow] no font weights for " .. name)
        return false
    end
    local folder = opts.Folder or "AirFlowFonts"
    pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(folder) then
            makefolder(folder)
        end
    end)
    local faces = {}
    for weightName, url in pairs(weights) do
        local info = FONT_WEIGHTS[weightName]
        if info then
            local path = folder .. "/" .. name .. "-" .. weightName .. ".ttf"
            local ok = true
            if not isfile(path) then
                ok = pcall(function()
                    writefile(path, game:HttpGet(url))
                end)
            end
            if ok then
                table.insert(faces, { name = weightName, weight = info[1], style = "normal", assetId = getcustomasset(path) })
            else
                warn("[AirFlow] could not download " .. weightName .. " weight of " .. name)
            end
        end
    end
    if #faces == 0 then
        return false
    end
    local familyPath = folder .. "/" .. name .. ".json"
    local okWrite = pcall(function()
        writefile(familyPath, HttpService:JSONEncode({ name = name, faces = faces }))
    end)
    if not okWrite then
        return false
    end
    local family = getcustomasset(familyPath)
    local function face(weightName, fallback)
        local info = FONT_WEIGHTS[weightName]
        if info and weights[weightName] then
            return Font.new(family, info[2])
        end
        return fallback
    end
    Library.Fonts.Regular = face("Regular", Library.Fonts.Regular)
    Library.Fonts.Medium = face("Medium", face("Regular", Library.Fonts.Medium))
    Library.Fonts.Bold = face("SemiBold", face("Bold", Library.Fonts.Bold))
    return true
end

function Library:PreloadIcons()
    return loadLucide() ~= false
end

local function resolveIcon(icon)
    if typeof(icon) == "table" then
        return icon.Image, icon.RectOffset, icon.RectSize
    end
    if type(icon) ~= "string" then
        return nil
    end
    if icon:find("^rbxassetid://") or icon:find("^rbxasset://") or icon:find("^http") then
        return icon
    end
    local name = icon:gsub("^lucide:", "")
    local set = loadLucide()
    if not set then
        return nil
    end
    local entry = (set.Icons and set.Icons[name]) or set[name]
    if type(entry) == "table" then
        local image = entry.Image
        if type(image) == "number" then
            image = "rbxassetid://" .. tostring(image)
        end
        local sheet = (set.Spritesheets and set.Spritesheets[tostring(image)]) or image
        return sheet, entry.ImageRectPosition, entry.ImageRectSize
    elseif type(entry) == "string" then
        return entry
    end
    warn("[AirFlow] unknown lucide icon: " .. name)
    return nil
end

local BUTTON_HINT_ICON = "chevron-right"

local FONT_FAMILY = "rbxasset://fonts/families/BuilderSans.json"
Library.Fonts = {
    Regular = Font.new(FONT_FAMILY, Enum.FontWeight.Regular),
    Medium = Font.new(FONT_FAMILY, Enum.FontWeight.Medium),
    Bold = Font.new(FONT_FAMILY, Enum.FontWeight.SemiBold),
}

local Theme = Library.Theme
local Assets = Library.Assets
local Fonts = Library.Fonts

local TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Library.Touch = TOUCH

local SIDEBAR_WIDTH = 170
local HEADER_HEIGHT = 72
local CARD_HEIGHT = TOUCH and 54 or 48
local CARD_HEIGHT_DESC = TOUCH and 70 or 64
local DROPDOWN_OPTION_HEIGHT = TOUCH and 40 or 34
local CHIP_HEIGHT = TOUCH and 34 or 28

local tweenInfoCache = {}

local function tween(object, props, duration, style, direction)
    duration = duration or 0.2
    if duration <= 0 then
        for key, value in pairs(props) do
            object[key] = value
        end
        return nil
    end
    style = style or Enum.EasingStyle.Quart
    direction = direction or Enum.EasingDirection.Out
    local key = duration .. style.Name .. direction.Name
    local info = tweenInfoCache[key]
    if not info then
        info = TweenInfo.new(duration, style, direction)
        tweenInfoCache[key] = info
    end
    local t = TweenService:Create(object, info, props)
    t:Play()
    return t
end

local function create(className, props, children)
    local inst = Instance.new(className)
    for key, value in pairs(props) do
        if key ~= "Parent" then
            inst[key] = value
        end
    end
    if children then
        for _, child in ipairs(children) do
            child.Parent = inst
        end
    end

    if props.Parent then
        inst.Parent = props.Parent
    end
    return inst
end

local function corner(parent, radius)
    return create("UICorner", {
        CornerRadius = radius or UDim.new(0, 8),
        Parent = parent,
    })
end

local function stroke(parent, color, transparency, thickness)
    return create("UIStroke", {
        Color = color or Theme.Stroke,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

local function padding(parent, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
        Parent = parent,
    })
end

local function label(props)
    local defaults = {
        BackgroundTransparency = 1,
        TextColor3 = Theme.Text,
        TextSize = 14,
        FontFace = Fonts.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }
    for key, value in pairs(props) do
        defaults[key] = value
    end
    return create("TextLabel", defaults)
end

local function glow(parent, size, position, transparency, rotation)
    local image = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = position,
        Size = size,
        BackgroundTransparency = 1,
        Image = Assets.Glow,
        ImageColor3 = Color3.fromRGB(226, 218, 230),
        ImageTransparency = transparency,
        ZIndex = 0,
        Parent = parent,
    })
    create("UIGradient", {
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Theme.Accent),
        Rotation = rotation or 90,
        Parent = image,
    })
    return image
end

local function edgeHighlight(parent)
    return create("Frame", {
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.93,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = parent,
    })
end

local function applyIcon(imageLabel, icon)
    local image, rectOffset, rectSize = resolveIcon(icon)
    if not image then
        return
    end
    imageLabel.Image = image
    imageLabel.ImageRectOffset = rectOffset or Vector2.zero
    imageLabel.ImageRectSize = rectSize or Vector2.zero
end

local function defaultParent()
    local hidden
    pcall(function()
        if typeof(gethui) == "function" then
            hidden = gethui()
        end
    end)
    if typeof(hidden) == "Instance" then
        return hidden
    end
    local core
    pcall(function()
        core = game:GetService("CoreGui")
        local probe = Instance.new("Folder")
        probe.Parent = core
        probe:Destroy()
    end)
    if core then
        return core
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local insetFrame, insetValue = nil, Vector2.zero
local function pointerPosition()
    local frame = time()
    if insetFrame ~= frame then
        insetFrame = frame
        insetValue = GuiService:GetGuiInset()
    end
    return UserInputService:GetMouseLocation() - insetValue
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
    return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
end

local function glowIcon(parent, icon, color, position)
    local holder = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = position,
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local image = create("ImageLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ImageColor3 = color,
        ScaleType = Enum.ScaleType.Fit,
        Parent = holder,
    })
    applyIcon(image, icon)
    return holder, image
end

local function arrowIndicator(parent, anchorX, offsetX)
    local holder = create("Frame", {
        AnchorPoint = Vector2.new(anchorX, 0.5),
        Position = UDim2.new(anchorX, offsetX, 0.5, 0),
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local indicator = {}
    local image = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        ImageColor3 = Theme.Muted,
        ScaleType = Enum.ScaleType.Fit,
        Parent = holder,
    })
    applyIcon(image, "chevron-down")
    if image.Image ~= "" then
        function indicator:Set(open)
            tween(image, {
                Rotation = open and 180 or 0,
                ImageColor3 = open and Theme.Accent or Theme.Muted,
            }, 0.3, Enum.EasingStyle.Quint)
        end
        return indicator
    end
    image:Destroy()
    local function glyph(rotation, transparency)
        return label({
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(18, 18),
            Text = "›",
            TextSize = 22,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextColor3 = Theme.Muted,
            TextTransparency = transparency,
            Rotation = rotation,
            Parent = holder,
        })
    end
    local down = glyph(90, 0)
    local up = glyph(270, 1)
    function indicator:Set(open)
        tween(down, { TextTransparency = open and 1 or 0 }, 0.2)
        tween(up, { TextTransparency = open and 0 or 1, TextColor3 = open and Theme.Accent or Theme.Muted }, 0.2)
    end
    return indicator
end

local ripplePool = {}

local function ripple(button)
    local mouse = pointerPosition()
    local diameter = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.2
    local circle = table.remove(ripplePool)
    if not circle then
        circle = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Theme.Accent,
            BorderSizePixel = 0,
        })
        corner(circle, UDim.new(1, 0))
    end
    circle.Position = UDim2.fromOffset(mouse.X - button.AbsolutePosition.X, mouse.Y - button.AbsolutePosition.Y)
    circle.Size = UDim2.fromOffset(0, 0)
    circle.BackgroundTransparency = 0.82
    circle.ZIndex = button.ZIndex + 1
    circle.Parent = button
    tween(circle, { Size = UDim2.fromOffset(diameter, diameter), BackgroundTransparency = 1 }, 0.55)
    task.delay(0.55, function()
        circle.Parent = nil
        if #ripplePool < 4 then
            table.insert(ripplePool, circle)
        else
            circle:Destroy()
        end
    end)
end

local function flashStroke(strokeObject)
    if not strokeObject then
        return
    end
    tween(strokeObject, { Color = Theme.Accent, Transparency = 0.2 }, 0.08)
    task.delay(0.12, function()
        tween(strokeObject, { Color = Theme.Stroke, Transparency = 0 }, 0.35)
    end)
end

local function hoverStroke(target, strokeObject)
    target.MouseEnter:Connect(function()
        tween(strokeObject, { Color = Theme.StrokeHover }, 0.12)
    end)
    target.MouseLeave:Connect(function()
        tween(strokeObject, { Color = Theme.Stroke }, 0.25)
    end)
end

local KEY_NAMES = {
    [Enum.KeyCode.LeftControl] = "LCtrl",
    [Enum.KeyCode.RightControl] = "RCtrl",
    [Enum.KeyCode.LeftShift] = "LShift",
    [Enum.KeyCode.RightShift] = "RShift",
    [Enum.KeyCode.LeftAlt] = "LAlt",
    [Enum.KeyCode.RightAlt] = "RAlt",
    [Enum.KeyCode.Return] = "Enter",
    [Enum.KeyCode.Escape] = "Esc",
    [Enum.KeyCode.Backspace] = "Backspace",
}

local function keyName(keyCode)
    if keyCode == nil then
        return "None"
    end
    return KEY_NAMES[keyCode] or keyCode.Name
end

local function safeCall(callback, ...)
    if type(callback) ~= "function" then
        return
    end
    local ok, err = pcall(callback, ...)
    if not ok then
        warn("[AirFlow] callback error: " .. tostring(err))
    end
end

local function numberFormat(min, max, step)
    local decimals = 0
    local text = tostring(step)
    local dot = text:find("%.")
    if dot then
        decimals = #text - dot
    end
    local pattern = "%." .. decimals .. "f"
    return {
        snap = function(value)
            value = math.floor(value / step + 0.5) * step
            return math.clamp(value, min, max)
        end,
        format = function(value)
            return string.format(pattern, value)
        end,
    }
end

local function card(tab, className, height, opts)
    local props = {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = tab:_nextOrder(),
        Parent = tab.List,
    }
    if className == "TextButton" then
        props.AutoButtonColor = false
        props.Text = ""
    end
    local frame = create(className, props)
    frame:SetAttribute("NoDrag", true)
    corner(frame)
    local frameStroke = stroke(frame, Theme.Stroke)
    return frame, frameStroke
end

local function titleDesc(parent, name, desc, rightReserve)
    local title, descLabel
    if desc then
        local top = (CARD_HEIGHT_DESC - 38) / 2
        title = label({
            Position = UDim2.fromOffset(14, top),
            Size = UDim2.new(1, -(14 + rightReserve), 0, 18),
            Text = name,
            Parent = parent,
        })
        descLabel = label({
            Position = UDim2.fromOffset(14, top + 20),
            Size = UDim2.new(1, -(14 + rightReserve), 0, 17),
            Text = desc,
            TextSize = 13,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            Parent = parent,
        })
    else
        title = label({
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.new(1, -(14 + rightReserve), 1, 0),
            Text = name,
            Parent = parent,
        })
    end
    return title, descLabel
end

local function beginElement(tab, opts, map, className, rightReserve, fallbackName)
    opts = normalize(opts, map)
    local height = opts.Desc and CARD_HEIGHT_DESC or CARD_HEIGHT
    local frame, frameStroke = card(tab, className or "Frame", height, opts)
    hoverStroke(frame, frameStroke)
    local title, descLabel
    if rightReserve then
        title, descLabel = titleDesc(frame, opts.Name or fallbackName, opts.Desc, rightReserve)
    end
    return opts, frame, frameStroke, height, title, descLabel
end

local function reserveRight(title, descLabel, width)
    if title then
        title.Size = UDim2.new(1, -(14 + width), title.Size.Y.Scale, title.Size.Y.Offset)
    end
    if descLabel then
        descLabel.Size = UDim2.new(1, -(14 + width), 0, descLabel.Size.Y.Offset)
    end
end

local Tab = {}
Tab.__index = Tab

function Tab:_nextOrder()
    self._order = self._order + 1
    return self._order
end

function Tab:Section(text)
    if type(text) == "table" then
        text = text.Name or text.Title or ""
    end
    local holder = create("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List,
    })
    local text_ = label({
        Position = UDim2.fromOffset(2, 8),
        Size = UDim2.new(0, 0, 0, 16),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = string.upper(text),
        TextSize = 12,
        TextColor3 = Theme.Muted,
        TextTruncate = Enum.TextTruncate.None,
        Parent = holder,
    })
    local rule = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0, 16),
        Size = UDim2.new(1, -12, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        Parent = holder,
    })
    text_:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        rule.Size = UDim2.new(1, -(text_.AbsoluteSize.X + 14), 0, 1)
    end)
    task.defer(function()
        rule.Size = UDim2.new(1, -(text_.AbsoluteSize.X + 14), 0, 1)
    end)
    return finishElement(self, {}, {
        Set = function(_, value)
            text_.Text = string.upper(value)
        end,
    }, holder, "Section")
end

function Tab:Divider()
    local line = create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List,
    })
    return finishElement(self, {}, {}, line, "Divider")
end

function Tab:Label(opts)
    opts = normalize(opts, { Name = "Text", Title = "Text" })
    local text_ = label({
        Size = UDim2.new(1, 0, 0, 18),
        Text = opts.Text or "",
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = opts.Color or Theme.Muted,
        LayoutOrder = self:_nextOrder(),
        Parent = self.List,
    })
    padding(text_, 2)
    local handle = {
        Set = function(_, value)
            text_.Text = tostring(value)
        end,
        Get = function()
            return text_.Text
        end,
    }
    if type(opts.Update) == "function" then
        local rate = math.max(tonumber(opts.UpdateRate) or 1, 0.05)
        local running = true
        handle._listeners = handle._listeners or {}
        table.insert(handle._listeners, function()
            running = false
        end)
        task.spawn(function()
            while running and text_.Parent do
                local ok, value = pcall(opts.Update)
                if ok and value ~= nil then
                    text_.Text = tostring(value)
                elseif not ok then
                    warn("[AirFlow] label update error: " .. tostring(value))
                end
                task.wait(rate)
            end
        end)
        function handle:SetUpdateRate(seconds)
            rate = math.max(tonumber(seconds) or rate, 0.05)
        end
    end
    return finishElement(self, opts, handle, text_, "Label")
end

function Tab:Paragraph(opts)
    opts = normalize(opts, { Title = "Name" })
    local frame = card(self, "Frame", 0, opts)
    frame.AutomaticSize = Enum.AutomaticSize.Y
    padding(frame, 14, 14, 11, 12)
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
        Parent = frame,
    })
    label({
        Size = UDim2.new(1, 0, 0, 14),
        Text = opts.Name or "",
        LayoutOrder = 1,
        Parent = frame,
    })
    local content = label({
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = opts.Content or "",
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = 2,
        Parent = frame,
    })
    return finishElement(self, opts, {
        Set = function(_, value)
            content.Text = value
        end,
    }, frame, "Paragraph")
end

function Tab:Button(opts)
    opts = normalize(opts, { Title = "Name", Description = "Desc" })
    local primary = opts.Style == "Primary"
    local height = opts.Desc and CARD_HEIGHT_DESC or CARD_HEIGHT
    local button, buttonStroke = card(self, "TextButton", height, opts)
    button.ClipsDescendants = true

    if primary then
        button.BackgroundColor3 = Theme.Accent
        button.BackgroundTransparency = 0.12
        buttonStroke.Color = Theme.Accent
        buttonStroke.Transparency = 0.4
        button.MouseEnter:Connect(function()
            tween(button, { BackgroundTransparency = 0 }, 0.12)
            tween(buttonStroke, { Transparency = 0 }, 0.12)
        end)
        button.MouseLeave:Connect(function()
            tween(button, { BackgroundTransparency = 0.12 }, 0.25)
            tween(buttonStroke, { Transparency = 0.4 }, 0.25)
        end)
    else
        hoverStroke(button, buttonStroke)
    end

    local textColor = primary and Theme.AccentDark or Theme.Text
    local iconOffset = 0
    if opts.Icon then
        glowIcon(button, opts.Icon, primary and Theme.AccentDark or Theme.Accent, UDim2.new(0, 14, 0.5, 0))
        iconOffset = 26
    end
    local title = titleDesc(button, opts.Name or "Button", opts.Desc, 30)
    if iconOffset > 0 then
        for _, child in ipairs(button:GetChildren()) do
            if child:IsA("TextLabel") then
                child.Position = child.Position + UDim2.fromOffset(iconOffset, 0)
                child.Size = child.Size - UDim2.fromOffset(iconOffset, 0)
            end
        end
    end
    if primary then
        for _, child in ipairs(button:GetChildren()) do
            if child:IsA("TextLabel") then
                child.TextColor3 = textColor
            end
        end
    end

    glowIcon(button, BUTTON_HINT_ICON, primary and Theme.AccentDark or Theme.Muted, UDim2.new(1, -30, 0.5, 0))

    button.MouseButton1Click:Connect(function()
        ripple(button)
        safeCall(opts.Callback)
    end)

    return finishElement(self, opts, {
        SetText = function(_, value)
            title.Text = value
        end,
    }, button, "Button")
end

function Tab:Toggle(opts)
    local button, buttonStroke
    opts, button, buttonStroke = beginElement(self, opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default" }, "TextButton", 56, "Toggle")

    local pill = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = TOUCH and UDim2.fromOffset(44, 24) or UDim2.fromOffset(36, 20),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = button,
    })
    corner(pill, UDim.new(1, 0))
    stroke(pill, Theme.Stroke)

    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 3, 0.5, 0),
        Size = TOUCH and UDim2.fromOffset(18, 18) or UDim2.fromOffset(14, 14),
        BackgroundColor3 = Theme.Muted,
        BorderSizePixel = 0,
        Parent = pill,
    })
    corner(knob, UDim.new(1, 0))
    local pillGlow = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 24, 1, 24),
        BackgroundTransparency = 1,
        Image = Assets.Glow,
        ImageColor3 = Theme.Accent,
        ImageTransparency = 1,
        ZIndex = 0,
        Parent = pill,
    })

    local self_ = { Value = opts.Default == true }

    local function render(animate)
        local on = self_.Value
        local duration = animate and 0.25 or 0
        tween(pill, { BackgroundColor3 = on and Theme.Accent or Theme.Surface3 }, duration)
        tween(pillGlow, { ImageTransparency = on and 0.75 or 1 }, duration)
        local knobSize = TOUCH and 18 or 14
        tween(knob, {
            Position = on and UDim2.new(0, (TOUCH and 44 or 36) - 3 - knobSize, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
            BackgroundColor3 = on and Theme.AccentDark or Theme.Muted,
        }, duration, Enum.EasingStyle.Back)
        if animate then
            tween(knob, { Size = UDim2.fromOffset(knobSize + 4, knobSize - 2) }, 0.08)
            task.delay(0.08, function()
                tween(knob, { Size = UDim2.fromOffset(knobSize, knobSize) }, 0.2, Enum.EasingStyle.Back)
            end)
        end
    end

    local fromClick = false
    function self_:Set(value, silent)
        value = value == true
        if value == self_.Value then
            return
        end
        self_.Value = value
        render(true)
        if not fromClick then
            flashStroke(buttonStroke)
        end
        if not silent then
            safeCall(opts.Callback, value)
        end
    end

    function self_:Get()
        return self_.Value
    end

    render(false)
    button.MouseButton1Click:Connect(function()
        fromClick = true
        self_:Set(not self_.Value)
        fromClick = false
    end)

    local handle = finishElement(self, opts, self_, button, "Toggle")
    if self_.Value then
        safeCall(opts.Callback, true)
    end
    return handle
end

function Tab:Slider(opts)
    opts = normalize(opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step" })
    local min = opts.Min or 0
    local max = opts.Max or 100
    local step = opts.Step or 1
    local suffix = opts.Suffix or ""
    local numbers = numberFormat(min, max, step)

    local frame, frameStroke = card(self, "Frame", CARD_HEIGHT_DESC, opts)
    hoverStroke(frame, frameStroke)

    label({
        Position = UDim2.fromOffset(14, 12),
        Size = UDim2.new(1, -120, 0, 18),
        Text = opts.Name or "Slider",
        Parent = frame,
    })

    local valueChip = create("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -10, 0, 9),
        Size = UDim2.fromOffset(40, 24),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = frame,
    })
    corner(valueChip, UDim.new(0, 6))
    local chipStroke = stroke(valueChip)
    local valueLabel = label({
        Size = UDim2.new(1, 0, 1, 0),
        TextSize = 13,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.None,
        Parent = valueChip,
    })
    local valueBox = create("TextBox", {
        Position = UDim2.fromOffset(9, 0),
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Theme.Text,
        TextSize = 13,
        FontFace = Fonts.Medium,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Visible = false,
        Parent = valueChip,
    })
    create("UISizeConstraint", { MinSize = Vector2.new(14, 0), Parent = valueBox })
    local suffixLabel = label({
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = suffix,
        TextSize = 13,
        TextColor3 = Theme.Accent,
        TextTruncate = Enum.TextTruncate.None,
        Visible = false,
        Parent = valueChip,
    })
    local chipButton = create("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 2,
        Parent = valueChip,
    })
    local editing = false
    local function fitChip(instant)
        local width
        if editing then
            width = 9 + valueBox.AbsoluteSize.X / (self.Window.Scale.Scale) + suffixLabel.TextBounds.X + 9
            suffixLabel.Position = UDim2.fromOffset(9 + valueBox.AbsoluteSize.X / (self.Window.Scale.Scale), 0)
        else
            width = valueLabel.TextBounds.X + 18
        end
        width = math.max(width, 36)
        if instant then
            valueChip.Size = UDim2.fromOffset(width, 24)
        else
            tween(valueChip, { Size = UDim2.fromOffset(width, 24) }, 0.2)
        end
    end
    valueLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
        if not editing then
            fitChip(false)
        end
    end)
    valueBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if editing then
            fitChip(false)
        end
    end)

    local track = create("Frame", {
        Position = UDim2.new(0, 14, 0, CARD_HEIGHT_DESC - 18),
        Size = UDim2.new(1, -28, 0, 5),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = frame,
    })
    corner(track, UDim.new(1, 0))
    local fill = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = track,
    })
    corner(fill, UDim.new(1, 0))

    local knobGlow = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 1,
        Image = Assets.Glow,
        ImageColor3 = Theme.Accent,
        ImageTransparency = 0.85,
        ZIndex = 2,
        Parent = track,
    })
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = track,
    })
    corner(knob, UDim.new(1, 0))

    local hit = create("TextButton", {
        Position = UDim2.new(0, 8, 0, CARD_HEIGHT_DESC - (TOUCH and 37 or 31)),
        Size = UDim2.new(1, -16, 0, TOUCH and 40 or 28),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
        Parent = frame,
    })

    local self_ = { Value = math.clamp(opts.Default or min, min, max) }
    local dragging = false
    chipButton.MouseEnter:Connect(function()
        tween(chipStroke, { Color = Theme.StrokeHover }, 0.12)
    end)
    chipButton.MouseLeave:Connect(function()
        if not valueBox:IsFocused() then
            tween(chipStroke, { Color = Theme.Stroke }, 0.2)
        end
    end)
    chipButton.MouseButton1Click:Connect(function()
        editing = true
        valueBox.Text = numbers.format(self_.Value)
        valueLabel.Visible = false
        valueBox.Visible = true
        suffixLabel.Visible = suffix ~= ""
        chipButton.Visible = false
        tween(chipStroke, { Color = Theme.StrokeHover }, 0.12)
        valueBox:CaptureFocus()
        task.defer(fitChip, false)
    end)
    valueBox.FocusLost:Connect(function()
        local typed = tonumber(valueBox.Text)
        editing = false
        valueBox.Visible = false
        suffixLabel.Visible = false
        valueLabel.Visible = true
        chipButton.Visible = true
        tween(chipStroke, { Color = Theme.Stroke }, 0.2)
        if typed then
            self_:Set(typed)
        end
        fitChip(false)
    end)
    hit.MouseEnter:Connect(function()
        if not dragging then
            tween(knobGlow, { ImageTransparency = 0.78, Size = UDim2.fromOffset(34, 34) }, 0.15)
        end
    end)
    hit.MouseLeave:Connect(function()
        if not dragging then
            tween(knobGlow, { ImageTransparency = 0.85, Size = UDim2.fromOffset(28, 28) }, 0.2)
        end
    end)

    local snap = numbers.snap

    local function fraction()
        return (max - min) == 0 and 0 or (self_.Value - min) / (max - min)
    end

    local function moveTo(frac, duration, style)
        style = style or Enum.EasingStyle.Linear
        tween(fill, { Size = UDim2.new(frac, 0, 1, 0) }, duration, style)
        tween(knob, { Position = UDim2.new(frac, 0, 0.5, 0) }, duration, style)
        tween(knobGlow, { Position = UDim2.new(frac, 0, 0.5, 0) }, duration, style)
    end

    local function render(duration, style)
        moveTo(fraction(), duration, style)
        valueLabel.Text = numbers.format(self_.Value) .. suffix
    end

    local function settleTo(previousFrac)
        local target = fraction()
        local width = math.max(track.AbsoluteSize.X, 1)
        local overshoot = (target >= previousFrac and 1 or -1) * (5 / width)
        moveTo(math.clamp(target + overshoot, 0, 1), 0.22, Enum.EasingStyle.Quint)
        task.delay(0.22, function()
            if not dragging then
                moveTo(fraction(), 0.18, Enum.EasingStyle.Quint)
            end
        end)
        valueLabel.Text = numbers.format(self_.Value) .. suffix
    end

    local function bounceKnob()
        tween(knob, { Size = UDim2.fromOffset(14, 12) }, 0.08)
        tween(knobGlow, { Size = UDim2.fromOffset(32, 32), ImageTransparency = 0.78 }, 0.12)
        task.delay(0.1, function()
            tween(knob, { Size = UDim2.fromOffset(12, 12) }, 0.25, Enum.EasingStyle.Quint)
            tween(knobGlow, { Size = UDim2.fromOffset(28, 28), ImageTransparency = 0.85 }, 0.25)
        end)
    end

    function self_:Set(value, silent)
        value = snap(tonumber(value) or min)
        if value == self_.Value then
            return
        end
        local previousFrac = fraction()
        self_.Value = value
        if dragging then
            render(0.05)
        else
            settleTo(previousFrac)
            bounceKnob()
            flashStroke(frameStroke)
        end
        if not silent then
            safeCall(opts.Callback, value)
        end
    end

    function self_:Get()
        return self_.Value
    end

    local function updateFromX(x)
        local frac = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        self_:Set(min + (max - min) * frac)
    end

    hit.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
            tween(knob, { Size = UDim2.fromOffset(16, 16) }, 0.15, Enum.EasingStyle.Back)
            tween(knobGlow, { Size = UDim2.fromOffset(44, 44), ImageTransparency = 0.7 }, 0.15)
            updateFromX(pointerPosition().X)
        end
    end)

    self.Window:_listen("Changed", function(input)
        if dragging and isMove(input) then
            updateFromX(pointerPosition().X)
        end
    end, self_)

    self.Window:_listen("Ended", function(input)
        if dragging and isPress(input) then
            dragging = false
            tween(knob, { Size = UDim2.fromOffset(12, 12) }, 0.2)
            tween(knobGlow, { Size = UDim2.fromOffset(28, 28), ImageTransparency = 0.85 }, 0.2)
        end
    end, self_)

    self_.Value = snap(self_.Value)
    render(0)
    task.defer(fitChip, true)
    return finishElement(self, opts, self_, frame, "Slider")
end

function Tab:Dropdown(opts)
    opts = normalize(opts, { Title = "Name", Description = "Desc", CurrentOption = "Default", Value = "Default", MultipleOptions = "Multi", Values = "Options" })
    if opts.Multi and type(opts.Default) ~= "table" and opts.Default ~= nil then
        opts.Default = { opts.Default }
    elseif not opts.Multi and type(opts.Default) == "table" then
        opts.Default = opts.Default[1]
    end
    local multi = opts.Multi == true
    local options = opts.Options or {}
    local frame, frameStroke, height
    opts, frame, frameStroke, height = beginElement(self, opts, {}, "Frame")
    frame.ClipsDescendants = true

    local header = create("TextButton", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Parent = frame,
    })
    local titleLabel, descLabel = titleDesc(header, opts.Name or "Dropdown", opts.Desc, 180)

    local chip = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(60, CHIP_HEIGHT),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = header,
    })
    corner(chip, UDim.new(0, 6))
    local chipStroke = stroke(chip)
    local valueLabel = label({
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -34, 1, 0),
        TextColor3 = Theme.Muted,
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = true,
        Parent = chip,
    })
    local arrow = arrowIndicator(chip, 1, -6)
    local measure = label({
        Size = UDim2.fromOffset(0, CHIP_HEIGHT),
        AutomaticSize = Enum.AutomaticSize.X,
        TextSize = 13,
        Visible = false,
        Parent = chip,
    })
    local fullText = ""
    local function trimmed()
        local maxText = 190 - 10 - 34
        measure.Text = fullText
        if measure.TextBounds.X <= maxText then
            return fullText
        end
        local text = fullText
        while #text > 1 do
            text = text:sub(1, -2)
            measure.Text = text .. ".."
            if measure.TextBounds.X <= maxText then
                return text .. ".."
            end
        end
        return ".."
    end
    local function fitChip(instant)
        local width = math.clamp(valueLabel.TextBounds.X + 10 + 34, 60, 190)
        reserveRight(titleLabel, descLabel, width + 20)
        if instant then
            chip.Size = UDim2.fromOffset(width, CHIP_HEIGHT)
        else
            tween(chip, { Size = UDim2.fromOffset(width, CHIP_HEIGHT) }, 0.2)
        end
    end
    valueLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
        fitChip(false)
    end)

    local listHolder = create("Frame", {
        Position = UDim2.new(0, 10, 0, height),
        Size = UDim2.new(1, -20, 0, 0),
        BackgroundTransparency = 1,
        Parent = frame,
    })
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
        Parent = listHolder,
    })

    local self_ = { Open = false }
    local selected = {}
    local optionButtons = {}
    local filter = ""
    local SEARCH_THRESHOLD = opts.SearchAfter or 6

    local searchHolder = create("Frame", {
        Size = UDim2.new(1, 0, 0, DROPDOWN_OPTION_HEIGHT),
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        LayoutOrder = 0,
        Visible = false,
        Parent = listHolder,
    })
    corner(searchHolder, UDim.new(0, 6))
    local searchStroke = stroke(searchHolder, Theme.Stroke, 1)
    local searchBox = create("TextBox", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = "Search",
        PlaceholderColor3 = Theme.Muted,
        TextColor3 = Theme.Text,
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        TextTransparency = 1,
        Parent = searchHolder,
    })

    local function matches(option)
        return filter == "" or string.find(string.lower(tostring(option)), filter, 1, true) ~= nil
    end

    if multi then
        for _, value in ipairs(opts.Default or {}) do
            selected[value] = true
        end
    elseif opts.Default ~= nil then
        selected[opts.Default] = true
    end

    local function currentValue()
        if multi then
            local list = {}
            for _, option in ipairs(options) do
                if selected[option] then
                    table.insert(list, option)
                end
            end
            return list
        end
        for _, option in ipairs(options) do
            if selected[option] then
                return option
            end
        end
        return nil
    end

    local function renderValueLabel()
        local value = currentValue()
        if multi then
            fullText = #value > 0 and table.concat(value, ", ") or "None"
        else
            fullText = value ~= nil and tostring(value) or "None"
        end
        valueLabel.Text = trimmed()
        for option, button in pairs(optionButtons) do
            local on = selected[option] == true
            if button.On ~= on then
                button.On = on
                tween(button.Label, { TextColor3 = on and Theme.Text or Theme.Muted }, 0.15)
                if self_.Open then
                    tween(button.Check, { ImageTransparency = on and 0 or 1 }, 0.15)
                    tween(button.CheckScale, { Scale = on and 1 or 0.6 }, on and 0.3 or 0.15, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quint)
                end
            end
        end
    end

    local function visibleCount()
        local count = 0
        for _, option in ipairs(options) do
            if matches(option) then
                count = count + 1
            end
        end
        return count
    end

    local function applyFilter()
        for option, button in pairs(optionButtons) do
            button.Frame.Visible = matches(option)
        end
    end

    local function expandedHeight()
        local rows = visibleCount() + (searchHolder.Visible and 1 or 0)
        return height + rows * (DROPDOWN_OPTION_HEIGHT + 4) + 8
    end

    local function setOpen(open)
        self_.Open = open
        searchHolder.Visible = #options > SEARCH_THRESHOLD
        if not open then
            filter = ""
            searchBox.Text = ""
            applyFilter()
        end
        tween(frame, { Size = UDim2.new(1, 0, 0, open and expandedHeight() or height) }, 0.3, Enum.EasingStyle.Quint)
        tween(searchHolder, { BackgroundTransparency = open and 0 or 1 }, 0.2)
        tween(searchStroke, { Transparency = open and 0 or 1 }, 0.2)
        tween(searchBox, { TextTransparency = open and 0 or 1 }, 0.2)
        arrow:Set(open)
        tween(chipStroke, { Color = open and Theme.StrokeHover or Theme.Stroke }, 0.2)
        local function show(button)
            if not button.Stroke then
                button.Stroke = stroke(button.Frame, Theme.Stroke, 1)
            end
            local on = open and button.On
            tween(button.Check, { ImageTransparency = on and 0 or 1 }, 0.18)
            button.CheckScale.Scale = on and 1 or 0.6
            tween(button.Label, { TextTransparency = open and 0 or 1 }, 0.18)
            tween(button.Stroke, { Transparency = open and 0 or 1 }, 0.18)
            tween(button.Frame, { BackgroundTransparency = open and 0 or 1 }, 0.18)
        end
        if open then
            local generation = (self_._openGeneration or 0) + 1
            self_._openGeneration = generation
            task.spawn(function()
                local first = true
                for _, option in ipairs(options) do
                    local button = optionButtons[option]
                    if button and button.Frame.Visible then
                        if not first then
                            task.wait(0.025)
                            if self_._openGeneration ~= generation or not self_.Open then
                                return
                            end
                        end
                        first = false
                        show(button)
                    end
                end
            end)
        else
            local generation = (self_._openGeneration or 0) + 1
            self_._openGeneration = generation
            local visible = {}
            for _, option in ipairs(options) do
                local button = optionButtons[option]
                if button and button.Frame.Visible then
                    table.insert(visible, button)
                end
            end
            task.spawn(function()
                for index = #visible, 1, -1 do
                    show(visible[index])
                    if index > 1 then
                        task.wait(0.015)
                        if self_._openGeneration ~= generation or self_.Open then
                            return
                        end
                    end
                end
            end)
        end
    end

    local function buildOptions()
        local keep = {}
        for index, option in ipairs(options) do
            keep[option] = index
        end
        for option, button in pairs(optionButtons) do
            if not keep[option] then
                button.Frame:Destroy()
                optionButtons[option] = nil
            end
        end
        for index, option in ipairs(options) do
            local existing = optionButtons[option]
            if existing then
                existing.Frame.LayoutOrder = index
                continue
            end
            local button = create("TextButton", {
                Size = UDim2.new(1, 0, 0, DROPDOWN_OPTION_HEIGHT),
                BackgroundColor3 = Theme.Surface,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = index,
                Parent = listHolder,
            })
            corner(button, UDim.new(0, 6))
            local check = create("ImageLabel", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(14, 14),
                BackgroundTransparency = 1,
                ImageColor3 = Theme.Accent,
                ImageTransparency = 1,
                ScaleType = Enum.ScaleType.Fit,
                Parent = button,
            })
            applyIcon(check, "check")
            local checkScale = create("UIScale", { Scale = 0.6, Parent = check })
            local text_ = label({
                Position = UDim2.fromOffset(12, -1),
                Size = UDim2.new(1, -36, 1, 0),
                Text = tostring(option),
                TextSize = 13,
                TextColor3 = Theme.Muted,
                TextTransparency = 1,
                Parent = button,
            })
            button.MouseEnter:Connect(function()
                tween(text_, { TextColor3 = Theme.Text }, 0.15)
                local entry = optionButtons[option]
                if entry and entry.Stroke then
                    tween(entry.Stroke, { Color = Theme.StrokeHover }, 0.12)
                end
            end)
            button.MouseLeave:Connect(function()
                tween(text_, { TextColor3 = selected[option] and Theme.Text or Theme.Muted }, 0.2)
                local entry = optionButtons[option]
                if entry and entry.Stroke then
                    tween(entry.Stroke, { Color = Theme.Stroke }, 0.2)
                end
            end)
            button.MouseButton1Click:Connect(function()
                if selected[option] then
                    selected[option] = nil
                else
                    if not multi then
                        selected = {}
                    end
                    selected[option] = true
                end
                renderValueLabel()
                safeCall(opts.Callback, currentValue())
                if not multi and selected[option] then
                    setOpen(false)
                end
            end)
            optionButtons[option] = { Frame = button, Label = text_, Check = check, CheckScale = checkScale, Stroke = nil, On = nil }
        end
        applyFilter()
        if self_.Open then
            frame.Size = UDim2.new(1, 0, 0, expandedHeight())
        end
    end

    function self_:Set(value, silent)
        selected = {}
        if multi then
            for _, item in ipairs(type(value) == "table" and value or { value }) do
                selected[item] = true
            end
        elseif value ~= nil then
            selected[value] = true
        end
        renderValueLabel()
        flashStroke(frameStroke)
        if not silent then
            safeCall(opts.Callback, currentValue())
        end
    end

    function self_:Get()
        return currentValue()
    end

    function self_:Refresh(newOptions, keepSelection)
        options = newOptions or {}
        if not keepSelection then
            selected = {}
        end
        buildOptions()
        renderValueLabel()
        if self_.Open then
            setOpen(true)
        end
    end

    function self_:SetOpen(open)
        setOpen(open == true)
    end

    header.MouseButton1Click:Connect(function()
        setOpen(not self_.Open)
    end)
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        filter = string.lower(searchBox.Text)
        applyFilter()
        if self_.Open then
            tween(frame, { Size = UDim2.new(1, 0, 0, expandedHeight()) }, 0.2, Enum.EasingStyle.Quint)
        end
    end)
    buildOptions()
    renderValueLabel()
    task.defer(fitChip, true)
    return finishElement(self, opts, self_, frame, "Dropdown")
end

function Tab:Input(opts)
    local frame, frameStroke, _, titleLabel, descLabel
    opts, frame, frameStroke, _, titleLabel, descLabel = beginElement(self, opts, { Title = "Name", Description = "Desc", PlaceholderText = "Placeholder", CurrentValue = "Default", Value = "Default" }, "Frame", 160, "Input")

    local boxHolder = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(170, 30),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = frame,
    })
    corner(boxHolder, UDim.new(0, 6))
    local boxStroke = stroke(boxHolder)

    local boxIcon = opts.Icon
    if boxIcon then
        glowIcon(boxHolder, boxIcon, Theme.Muted, UDim2.new(0, 8, 0.5, 0))
    end
    local box = create("TextBox", {
        Position = UDim2.fromOffset(boxIcon and 30 or 8, 0),
        Size = UDim2.new(1, boxIcon and -38 or -16, 1, 0),
        BackgroundTransparency = 1,
        Text = opts.Default or "",
        PlaceholderText = opts.Placeholder or "",
        PlaceholderColor3 = Theme.Muted,
        TextColor3 = Theme.Text,
        TextSize = 14,
        FontFace = Fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = true,
        Parent = boxHolder,
    })
    boxHolder.ClipsDescendants = true

    local focused = false
    local textInset = (boxIcon and 30 or 8) + 8
    local function fitBox(instant)
        local cardWidth = frame.AbsoluteSize.X / self.Window.Scale.Scale
        local maxWidth = math.clamp(cardWidth - 14 - 110 - 20, 100, 200)
        local content = box.Text
        local measured = box.TextBounds.X
        if #content == 0 then
            measured = math.min(box.TextBounds.X, 90)
        end
        local width = math.clamp(measured + textInset + 12, 90, maxWidth) + (focused and 8 or 0)
        width = math.min(width, maxWidth + 8)
        reserveRight(titleLabel, descLabel, width + 20)
        if instant then
            boxHolder.Size = UDim2.fromOffset(width, 30)
        else
            tween(boxHolder, { Size = UDim2.fromOffset(width, 30) }, 0.18)
        end
    end
    frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        fitBox(true)
    end)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        fitBox(false)
    end)
    box:GetPropertyChangedSignal("TextBounds"):Connect(function()
        fitBox(false)
    end)
    task.defer(fitBox, true)

    box.Focused:Connect(function()
        focused = true
        tween(boxStroke, { Color = Theme.StrokeHover }, 0.15)
        fitBox(false)
    end)
    box.FocusLost:Connect(function(enterPressed)
        focused = false
        tween(boxStroke, { Color = Theme.Stroke }, 0.15)
        fitBox(false)
        if opts.Numeric then
            local number = tonumber(box.Text)
            if not number then
                box.Text = ""
                return
            end
        end
        safeCall(opts.Callback, box.Text, enterPressed)
    end)

    return finishElement(self, opts, {
        Set = function(_, value)
            box.Text = tostring(value)
            flashStroke(frameStroke)
        end,
        Get = function()
            return box.Text
        end,
    }, frame, "Input")
end

function Tab:Keybind(opts)
    local frame, frameStroke, _, titleLabel, descLabel
    opts, frame, frameStroke, _, titleLabel, descLabel = beginElement(self, opts, { Title = "Name", Description = "Desc", CurrentKeybind = "Default", Value = "Default" }, "Frame", 110, "Keybind")
    if type(opts.Default) == "string" then
        opts.Default = Enum.KeyCode[opts.Default]
    end

    local chip = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(44, CHIP_HEIGHT),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        Parent = frame,
    })
    corner(chip, UDim.new(0, 6))
    local chipStroke = stroke(chip)
    local chipLabel = label({
        Size = UDim2.new(1, 0, 1, 0),
        TextSize = 13,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.None,
        Parent = chip,
    })

    local self_ = { Value = opts.Default, Listening = false }

    local function fitChip(instant)
        local width = math.max(chipLabel.TextBounds.X + 20, TOUCH and 44 or 36)
        reserveRight(titleLabel, descLabel, width + 20)
        if instant then
            chip.Size = UDim2.fromOffset(width, CHIP_HEIGHT)
        else
            tween(chip, { Size = UDim2.fromOffset(width, CHIP_HEIGHT) }, 0.2)
        end
    end
    chipLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
        fitChip(false)
    end)

    local function render()
        chipLabel.Text = self_.Listening and "..." or keyName(self_.Value)
        tween(chipStroke, { Color = self_.Listening and Theme.StrokeHover or Theme.Stroke }, 0.15)
        tween(chipLabel, { TextColor3 = self_.Listening and Theme.Accent or Theme.Muted }, 0.15)
    end

    function self_:Set(keyCode, silent)
        local wasListening = self_.Listening
        self_.Value = keyCode
        self_.Listening = false
        render()
        if not wasListening then
            flashStroke(frameStroke)
        end
        if not silent then
            safeCall(opts.OnChanged, keyCode)
        end
    end

    chip.MouseButton1Click:Connect(function()
        self_.Listening = not self_.Listening
        render()
    end)

    self.Window:_listen("Began", function(input, gameProcessed)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        if self_.Listening then
            self.Window._consumedKey = input.KeyCode
            self.Window._consumedAt = os.clock()
            if input.KeyCode == Enum.KeyCode.Escape then
                self_.Listening = false
                render()
            else
                self_:Set(input.KeyCode)
            end
            return
        end
        if not gameProcessed and self_.Value ~= nil and input.KeyCode == self_.Value then
            safeCall(opts.Callback, input.KeyCode)
        end
    end, self_)

    render()
    task.defer(fitChip, true)
    function self_:Get()
        return self_.Value
    end
    return finishElement(self, opts, self_, frame, "Keybind")
end

function Tab:ColorPicker(opts)
    local PANEL_HEIGHT = 168
    local frame, frameStroke, height
    opts, frame, frameStroke, height = beginElement(self, opts, { Title = "Name", Description = "Desc", Color = "Default", CurrentValue = "Default", Value = "Default" }, "Frame")
    frame.ClipsDescendants = true

    local header = create("TextButton", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Parent = frame,
    })
    titleDesc(header, opts.Name or "Color", opts.Desc, 90)

    local swatch = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -34, 0.5, 0),
        Size = UDim2.fromOffset(36, 20),
        BorderSizePixel = 0,
        Parent = header,
    })
    corner(swatch, UDim.new(0, 6))
    stroke(swatch, Theme.Stroke)
    local arrow = arrowIndicator(header, 1, -12)

    local panel = create("Frame", {
        Position = UDim2.fromOffset(14, height + 2),
        Size = UDim2.new(1, -28, 0, PANEL_HEIGHT - 12),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = frame,
    })

    local svBox = create("TextButton", {
        Size = UDim2.new(1, -30, 0, 110),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        Parent = panel,
    })
    corner(svBox, UDim.new(0, 6))
    local svHueGradient = create("UIGradient", {
        Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 0, 0)),
        Parent = svBox,
    })
    local svDark = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Parent = svBox,
    })
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        }),
        Rotation = 90,
        Parent = svDark,
    })
    local svCursor = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = svBox,
    })
    corner(svCursor, UDim.new(1, 0))
    stroke(svCursor, Color3.new(1, 1, 1), 0, 2)

    local hueBar = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(14, 110),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = panel,
    })
    corner(hueBar, UDim.new(0, 6))
    create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
        }),
        Rotation = 90,
        Parent = hueBar,
    })
    local hueCursor = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.fromOffset(18, 5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = hueBar,
    })
    corner(hueCursor, UDim.new(1, 0))
    stroke(hueCursor, Theme.AccentDark, 0.4)

    local hexHolder = create("Frame", {
        Position = UDim2.fromOffset(6, 122),
        Size = UDim2.fromOffset(118, 28),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = panel,
    })
    corner(hexHolder, UDim.new(0, 6))
    local hexStroke = stroke(hexHolder)
    local hexBox = create("TextBox", {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -24, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        TextTruncate = Enum.TextTruncate.None,
        ClipsDescendants = false,
        TextColor3 = Theme.Text,
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        Parent = hexHolder,
    })
    local rgbLabel = label({
        Position = UDim2.fromOffset(134, 122),
        Size = UDim2.new(1, -134, 0, 28),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = panel,
    })

    local self_ = { Open = false }
    local hue, sat, val = Color3.toHSV(opts.Default or Theme.Accent)
    local dragTarget = nil

    local function toHex(color)
        return string.format("#%02X%02X%02X",
            math.floor(color.R * 255 + 0.5),
            math.floor(color.G * 255 + 0.5),
            math.floor(color.B * 255 + 0.5))
    end

    local function render(duration)
        local color = Color3.fromHSV(hue, sat, val)
        self_.Value = color
        swatch.BackgroundColor3 = color
        svHueGradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(hue, 1, 1))
        tween(svCursor, { Position = UDim2.fromScale(sat, 1 - val) }, duration, Enum.EasingStyle.Linear)
        tween(hueCursor, { Position = UDim2.new(0.5, 0, hue, 0) }, duration, Enum.EasingStyle.Linear)
        if not hexBox:IsFocused() then
            hexBox.Text = toHex(color)
        end
        rgbLabel.Text = string.format("RGB %d, %d, %d",
            math.floor(color.R * 255 + 0.5),
            math.floor(color.G * 255 + 0.5),
            math.floor(color.B * 255 + 0.5))
    end

    local function commit(duration, silent)
        render(duration)
        if not silent then
            safeCall(opts.Callback, self_.Value)
        end
    end

    function self_:Set(color, silent)
        hue, sat, val = Color3.toHSV(color)
        commit(0.25, silent)
        flashStroke(frameStroke)
    end

    function self_:Get()
        return self_.Value
    end

    local function setOpen(open)
        self_.Open = open
        tween(frame, { Size = UDim2.new(1, 0, 0, open and (height + PANEL_HEIGHT) or height) }, 0.35, Enum.EasingStyle.Quint)
        arrow:Set(open)
        if open then
            panel.Visible = true
        else
            task.delay(0.35, function()
                if not self_.Open then
                    panel.Visible = false
                end
            end)
        end
    end

    function self_:SetOpen(open)
        setOpen(open == true)
    end

    header.MouseButton1Click:Connect(function()
        setOpen(not self_.Open)
    end)

    local function updateSV(position)
        sat = math.clamp((position.X - svBox.AbsolutePosition.X) / svBox.AbsoluteSize.X, 0, 1)
        val = 1 - math.clamp((position.Y - svBox.AbsolutePosition.Y) / svBox.AbsoluteSize.Y, 0, 1)
        commit(0.04)
    end
    local function updateHue(position)
        hue = math.clamp((position.Y - hueBar.AbsolutePosition.Y) / hueBar.AbsoluteSize.Y, 0, 0.999)
        commit(0.04)
    end

    svBox.InputBegan:Connect(function(input)
        if isPress(input) then
            dragTarget = "sv"
            tween(svCursor, { Size = UDim2.fromOffset(14, 14) }, 0.15, Enum.EasingStyle.Back)
            updateSV(pointerPosition())
        end
    end)
    hueBar.InputBegan:Connect(function(input)
        if isPress(input) then
            dragTarget = "hue"
            tween(hueCursor, { Size = UDim2.fromOffset(20, 7) }, 0.15, Enum.EasingStyle.Back)
            updateHue(pointerPosition())
        end
    end)
    self.Window:_listen("Changed", function(input)
        if not dragTarget or not isMove(input) then
            return
        end
        local position = pointerPosition()
        if dragTarget == "sv" then
            updateSV(position)
        else
            updateHue(position)
        end
    end, self_)
    self.Window:_listen("Ended", function(input)
        if dragTarget and isPress(input) then
            dragTarget = nil
            tween(svCursor, { Size = UDim2.fromOffset(10, 10) }, 0.2)
            tween(hueCursor, { Size = UDim2.fromOffset(18, 5) }, 0.2)
        end
    end, self_)

    hexBox.Focused:Connect(function()
        tween(hexStroke, { Color = Theme.StrokeHover }, 0.15)
    end)
    hexBox.FocusLost:Connect(function()
        tween(hexStroke, { Color = Theme.Stroke }, 0.15)
        local r, g, b = hexBox.Text:match("^%s*#?(%x%x)(%x%x)(%x%x)%s*$")
        if r then
            self_:Set(Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)))
        else
            hexBox.Text = toHex(self_.Value)
        end
    end)

    render(0)
    return finishElement(self, opts, self_, frame, "ColorPicker")
end

function Tab:Stepper(opts)
    local frame, frameStroke, _, titleLabel, descLabel
    opts, frame, frameStroke, _, titleLabel, descLabel = beginElement(self, opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step" }, "Frame", 150, "Stepper")
    local min = opts.Min or 0
    local max = opts.Max or 100
    local step = opts.Step or 1
    local suffix = opts.Suffix or ""
    local numbers = numberFormat(min, max, step)

    local group = create("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(0, CHIP_HEIGHT),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = frame,
    })
    corner(group, UDim.new(0, 6))
    local groupStroke = stroke(group)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Parent = group,
    })

    local function stepButton(text, order)
        local button = create("TextButton", {
            Size = UDim2.fromOffset(CHIP_HEIGHT, CHIP_HEIGHT),
            BackgroundTransparency = 1,
            Text = text,
            TextColor3 = Theme.Muted,
            TextSize = 18,
            FontFace = Fonts.Medium,
            AutoButtonColor = false,
            LayoutOrder = order,
            Parent = group,
        })
        button.MouseEnter:Connect(function()
            tween(button, { TextColor3 = Theme.Accent }, 0.12)
        end)
        button.MouseLeave:Connect(function()
            tween(button, { TextColor3 = Theme.Muted }, 0.2)
        end)
        return button
    end
    local minus = stepButton("−", 1)
    local valueLabel = label({
        Size = UDim2.new(0, 30, 1, 0),
        TextSize = 13,
        TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.None,
        LayoutOrder = 2,
        Parent = group,
    })
    local plus = stepButton("+", 3)
    local function fitValue(instant)
        local width = math.max(valueLabel.TextBounds.X + 12, 30)
        if instant then
            valueLabel.Size = UDim2.new(0, width, 1, 0)
        else
            tween(valueLabel, { Size = UDim2.new(0, width, 1, 0) }, 0.2)
        end
    end
    valueLabel:GetPropertyChangedSignal("TextBounds"):Connect(function()
        fitValue(false)
    end)
    group:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        reserveRight(titleLabel, descLabel, group.AbsoluteSize.X / self.Window.Scale.Scale + 20)
    end)

    local self_ = { Value = math.clamp(opts.Default or min, min, max) }
    local snap = numbers.snap
    local fromButton = false
    local function render()
        valueLabel.Text = numbers.format(self_.Value) .. suffix
        tween(minus, { TextTransparency = self_.Value <= min and 0.6 or 0 }, 0.15)
        tween(plus, { TextTransparency = self_.Value >= max and 0.6 or 0 }, 0.15)
    end
    function self_:Set(value, silent)
        value = snap(tonumber(value) or min)
        if value == self_.Value then
            return
        end
        self_.Value = value
        render()
        if not fromButton then
            flashStroke(frameStroke)
        end
        if not silent then
            safeCall(opts.Callback, value)
        end
    end
    function self_:Get()
        return self_.Value
    end

    local function bump(direction)
        fromButton = true
        self_:Set(self_.Value + direction * step)
        fromButton = false
        tween(groupStroke, { Color = Theme.StrokeHover }, 0.08)
        task.delay(0.12, function()
            tween(groupStroke, { Color = Theme.Stroke }, 0.2)
        end)
    end
    local function holdRepeat(button, direction)
        local holding = false
        button.InputBegan:Connect(function(input)
            if not isPress(input) then
                return
            end
            holding = true
            bump(direction)
            task.delay(0.4, function()
                while holding do
                    bump(direction)
                    task.wait(0.07)
                end
            end)
        end)
        button.InputEnded:Connect(function(input)
            if isPress(input) then
                holding = false
            end
        end)
        button.MouseLeave:Connect(function()
            holding = false
        end)
    end
    holdRepeat(minus, -1)
    holdRepeat(plus, 1)

    render()
    task.defer(fitValue, true)
    return finishElement(self, opts, self_, frame, "Stepper")
end

function Tab:Progress(opts)
    opts = normalize(opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default" })
    local frame, frameStroke = card(self, "Frame", opts.Desc and CARD_HEIGHT_DESC + 10 or CARD_HEIGHT + 10, opts)
    hoverStroke(frame, frameStroke)
    local top = opts.Desc and (CARD_HEIGHT_DESC - 38) / 2 - 2 or 12

    label({
        Position = UDim2.fromOffset(14, top),
        Size = UDim2.new(1, -110, 0, 18),
        Text = opts.Name or "Progress",
        Parent = frame,
    })
    if opts.Desc then
        label({
            Position = UDim2.fromOffset(14, top + 20),
            Size = UDim2.new(1, -110, 0, 17),
            Text = opts.Desc,
            TextSize = 13,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            Parent = frame,
        })
    end
    local valueLabel = label({
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, top),
        Size = UDim2.fromOffset(90, 18),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextSize = 13,
        TextColor3 = Theme.Accent,
        Parent = frame,
    })
    local track = create("Frame", {
        Position = UDim2.new(0, 14, 1, -16),
        Size = UDim2.new(1, -28, 0, 5),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = frame,
    })
    corner(track, UDim.new(1, 0))
    local fill = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = opts.Color or Theme.Accent,
        BorderSizePixel = 0,
        Parent = track,
    })
    corner(fill, UDim.new(1, 0))

    local self_ = { Value = math.clamp(opts.Default or 0, 0, 1) }
    local formatter = opts.Format
    local function render(duration)
        local frac = self_.Value
        tween(fill, { Size = UDim2.new(frac, 0, 1, 0) }, duration, Enum.EasingStyle.Quint)
        if type(formatter) == "function" then
            valueLabel.Text = tostring(formatter(frac))
        else
            valueLabel.Text = string.format("%d%%", math.floor(frac * 100 + 0.5))
        end
    end
    function self_:Set(value, silent)
        value = math.clamp(tonumber(value) or 0, 0, 1)
        if value == self_.Value then
            return
        end
        self_.Value = value
        render(0.35)
        if not silent then
            safeCall(opts.Callback, value)
        end
    end
    function self_:Get()
        return self_.Value
    end
    function self_:SetColor(color)
        fill.BackgroundColor3 = color
    end
    render(0)
    return finishElement(self, opts, self_, frame, "Progress")
end


function Tab:ConfigManager(opts)
    opts = normalize(opts, {})
    local window = self.Window
    local manager = {}
    self:Section(opts.Name or "Configs")
    local nameInput = self:Input({
        Name = "Config name",
        Placeholder = window.ConfigName,
        Callback = function(text, enterPressed)
            if enterPressed and #text > 0 then
                manager:Save(text)
            end
        end,
    })
    local list = self:Dropdown({
        Name = "Saved configs",
        Options = window:ListConfigs(),
        Default = window.ConfigName,
        Callback = function(choice)
            if choice then
                nameInput:Set(choice)
            end
        end,
    })
    function manager:Refresh()
        list:Refresh(window:ListConfigs(), true)
    end
    function manager:Save(name)
        name = name or list:Get() or window.ConfigName
        local ok, err = window:SaveConfig(name)
        manager:Refresh()
        list:Set(name, true)
        window:Notify({ Title = ok and "Config saved" or "Save failed", Content = ok and name or tostring(err), Type = ok and "Success" or "Error", Duration = 3 })
    end
    function manager:Load(name)
        name = name or list:Get()
        if not name then
            return
        end
        local ok, err = window:LoadConfig(name)
        window:Notify({ Title = ok and "Config loaded" or "Load failed", Content = ok and name or tostring(err), Type = ok and "Success" or "Error", Duration = 3 })
    end
    function manager:Delete(name)
        name = name or list:Get()
        if not name then
            return
        end
        local ok, err = window:DeleteConfig(name)
        manager:Refresh()
        window:Notify({ Title = ok and "Config deleted" or "Delete failed", Content = ok and name or tostring(err), Type = ok and "Info" or "Error", Duration = 3 })
    end
    self:Button({ Name = "Save", Desc = "Writes every flagged element to the selected name", Icon = "save", Style = "Primary", Callback = function()
        local typed = nameInput:Get()
        manager:Save(#typed > 0 and typed or nil)
    end })
    self:Button({ Name = "Load", Icon = "folder-open", Callback = function()
        manager:Load()
    end })
    self:Button({ Name = "Delete", Icon = "trash-2", Callback = function()
        local name = list:Get()
        if not name then
            return
        end
        window:Confirm({
            Title = "Delete config",
            Content = "Remove " .. name .. "? This cannot be undone.",
            Icon = "trash-2",
            ConfirmText = "Delete",
            Callback = function()
                manager:Delete(name)
            end,
        })
    end })
    self:Toggle({
        Name = "Auto save",
        Desc = "Save whenever a flagged element changes",
        Default = window._autoSaveEnabled,
        Callback = function(on)
            window._autoSaveEnabled = on
        end,
    })
    return manager
end

for name, method in pairs(table.clone(Tab)) do
    if type(method) == "function" and name:sub(1, 1) ~= "_" and name:sub(1, 6) ~= "Create" then
        Tab["Create" .. name] = method
    end
end

local function detectExecutor()
    local name
    pcall(function()
        if typeof(identifyexecutor) == "function" then
            name = (identifyexecutor())
        elseif typeof(getexecutorname) == "function" then
            name = getexecutorname()
        end
    end)
    if type(name) == "string" and #name > 0 then
        return name
    end
    return RunService:IsStudio() and "Studio" or "Unknown"
end

local function detectGameName()
    local ok, info = pcall(function()
        return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
    end)
    if ok and type(info) == "table" and info.Name then
        return info.Name
    end
    return "Unknown game"
end

local REGION_NAMES = {
    US = "United States", GB = "United Kingdom", DE = "Germany", FR = "France",
    NL = "Netherlands", SG = "Singapore", JP = "Japan", AU = "Australia",
    BR = "Brazil", IN = "India", HK = "Hong Kong", CA = "Canada",
}

local function detectRegion(callback)
    task.spawn(function()
        local requester = request or http_request or (syn and syn.request) or (http and http.request)
        local region
        if type(requester) == "function" then
            pcall(function()
                local response = requester({ Url = "https://ipinfo.io/json", Method = "GET" })
                local body = type(response) == "table" and (response.Body or response.body) or nil
                if type(body) == "string" then
                    local data = HttpService:JSONDecode(body)
                    if type(data) == "table" and data.country then
                        local label = REGION_NAMES[data.country] or data.country
                        region = data.city and (data.city .. ", " .. label) or label
                    end
                end
            end)
        end
        callback(region or "Unavailable")
    end)
end

local NOTIFY_COLORS = {
    Success = Theme.Success,
    Warning = Theme.Warning,
    Error = Theme.Error,
}

local Window = {}
Window.__index = Window

function Library.Window(_, opts)
    opts = normalize(opts, { Name = "Title", LoadingSubtitle = "Subtitle", ToggleUIKeybind = "Keybind" })

    if type(opts.Keybind) == "string" then
        opts.Keybind = Enum.KeyCode[opts.Keybind]
    end
    local size = opts.Size or UDim2.fromOffset(640, 480)
    local keybind = opts.Keybind or Enum.KeyCode.RightControl

    local self = setmetatable({
        Tabs = {},
        CurrentTab = nil,
        Open = true,
        Keybind = keybind,
        _connections = {},
        _controls = {},
        _inputListeners = { Began = {}, Changed = {}, Ended = {}, Render = {} },
        _frameSteps = {},
        _destroyed = false,
    }, Window)
    local function dispatch(kind)
        return function(...)
            for _, handler in ipairs(self._inputListeners[kind]) do
                handler(...)
            end
        end
    end
    local renderDispatch = dispatch("Render")
    table.insert(self._connections, RunService.RenderStepped:Connect(function(deltaTime)
        renderDispatch(deltaTime)
        for _, step in ipairs(self._frameSteps) do
            step(deltaTime)
        end
    end))
    table.insert(self._connections, UserInputService.InputBegan:Connect(dispatch("Began")))
    table.insert(self._connections, UserInputService.InputChanged:Connect(dispatch("Changed")))
    table.insert(self._connections, UserInputService.InputEnded:Connect(dispatch("Ended")))

    local gui = create("ScreenGui", {
        Name = opts.Name or "AirflowUI",
        IgnoreGuiInset = true,
        ResetOnSpawn = false,
        DisplayOrder = 999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    self.Gui = gui

    local root = create("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = size,
        BackgroundTransparency = 1,
        Parent = gui,
    })
    self.Root = root
    local scale = create("UIScale", { Parent = root })
    self.Scale = scale

    local shadow = create("ImageLabel", {
        Position = UDim2.fromOffset(-25, -25),
        Size = UDim2.new(1, 50, 1, 50),
        BackgroundTransparency = 1,
        Image = Assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 0.6,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Parent = root,
    })
    self.Shadow = shadow

    local body = create("CanvasGroup", {
        Name = "Body",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        Parent = root,
    })
    self.Body = body
    corner(body, UDim.new(0, 10))
    self.BodyStroke = stroke(body, Theme.Stroke)
    edgeHighlight(body)

    glow(body, UDim2.fromOffset(500, 180), UDim2.new(0.5, 0, 1, 8), 0.86, 270)
    glow(body, UDim2.fromOffset(130, 60), UDim2.new(0, -10, 1, -10), 0.75, 90)
    glow(body, UDim2.fromOffset(520, 240), UDim2.new(1, -14, 0, 10), 0.92, 90)

    local sidebar = create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0),
        BackgroundTransparency = 1,
        Parent = body,
    })
    create("Frame", {
        Position = UDim2.new(0, SIDEBAR_WIDTH, 0, 28),
        Size = UDim2.new(0, 1, 1, -56),
        BackgroundColor3 = Theme.Stroke,
        BorderSizePixel = 0,
        Parent = body,
    })

    local header = create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
        BackgroundTransparency = 1,
        Parent = sidebar,
    })
    local logo = create("ImageLabel", {
        Position = UDim2.fromOffset(22, 27),
        Size = UDim2.fromOffset(30, 28),
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = Theme.Accent,
        ScaleType = Enum.ScaleType.Fit,
        Parent = header,
    })
    applyIcon(logo, opts.Icon or Assets.Logo)
    label({
        Position = UDim2.fromOffset(60, 25),
        Size = UDim2.new(1, -70, 0, 20),
        Text = opts.Title or "Airflow",
        TextSize = 20,
        Parent = header,
    })
    label({
        Position = UDim2.fromOffset(60, 45),
        Size = UDim2.new(1, -70, 0, 14),
        Text = opts.Subtitle or "",
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = header,
    })

    local tabList = create("ScrollingFrame", {
        Name = "Tabs",
        Position = UDim2.fromOffset(0, HEADER_HEIGHT + 8),
        Size = UDim2.new(1, 0, 1, -(HEADER_HEIGHT + 8 + 36)),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = sidebar,
    })
    self.TabList = tabList
    padding(tabList, 16, 16, 4, 4)
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
        Parent = tabList,
    })

    local indicator = create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromOffset(6, 0),
        Size = UDim2.fromOffset(3, 18),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 2,
        Parent = sidebar,
    })
    corner(indicator, UDim.new(1, 0))
    self.Indicator = indicator
    local lastCanvasY = tabList.CanvasPosition.Y
    table.insert(self._frameSteps, function()
        local canvasY = tabList.CanvasPosition.Y
        if canvasY == lastCanvasY or not self.CurrentTab or not self._introDone then
            return
        end
        lastCanvasY = canvasY
        local targetY = self:_indicatorY(self.CurrentTab)
        local top = tabList.Position.Y.Offset
        local bottom = top + tabList.AbsoluteSize.Y / self.Scale.Scale
        indicator.Visible = targetY > top and targetY < bottom
        indicator.Position = UDim2.fromOffset(6, targetY)
    end)

    local footer = create("Frame", {
        Position = UDim2.new(0, 22, 1, -36),
        Size = UDim2.new(1, -44, 0, 22),
        BackgroundTransparency = 1,
        Parent = sidebar,
    })
    local keyChip = create("Frame", {
        Size = UDim2.fromOffset(0, 22),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = footer,
    })
    corner(keyChip, UDim.new(0, 5))
    stroke(keyChip)
    padding(keyChip, 7, 7)
    local keyChipLabel = label({
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = keyName(keybind),
        TextSize = 11,
        TextColor3 = Theme.Muted,
        TextTruncate = Enum.TextTruncate.None,
        Parent = keyChip,
    })
    self._keyChipLabel = keyChipLabel
    local hintLabel = label({
        Size = UDim2.new(1, 0, 1, 0),
        Text = TOUCH and "or tap the pill" or "to hide",
        TextSize = 12,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = footer,
    })
    local function placeHint()
        hintLabel.Position = UDim2.fromOffset(keyChip.AbsoluteSize.X / self.Scale.Scale + 8, 0)
    end
    keyChip:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeHint)
    task.defer(placeHint)

    local content = create("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(SIDEBAR_WIDTH + 1, 0),
        Size = UDim2.new(1, -(SIDEBAR_WIDTH + 1), 1, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Parent = body,
    })
    self.Content = content
    self._outLayer = create("CanvasGroup", {
        Name = "TransitionOut",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = content,
    })
    self._inLayer = create("CanvasGroup", {
        Name = "TransitionIn",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 3,
        Parent = content,
    })

    local closeButton = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 14),
        Size = UDim2.fromOffset(34, 34),
        BackgroundColor3 = Theme.Surface2,
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = Theme.Muted,
        TextSize = 28,
        FontFace = Fonts.Bold,
        AutoButtonColor = false,
        ZIndex = 5,
        Parent = content,
    })
    padding(closeButton, 0, 0, 1, 0)
    corner(closeButton, UDim.new(0, 8))
    closeButton.MouseEnter:Connect(function()
        tween(closeButton, { BackgroundTransparency = 0, TextColor3 = Theme.Text }, 0.15)
    end)
    closeButton.MouseLeave:Connect(function()
        tween(closeButton, { BackgroundTransparency = 1, TextColor3 = Theme.Muted }, 0.2)
    end)
    closeButton.MouseButton1Click:Connect(function()
        self:Toggle(false)
    end)

    local notifyHolder = create("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20, 1, -20),
        Size = UDim2.new(0, 280, 1, -40),
        BackgroundTransparency = 1,
        Parent = gui,
    })
    local function fitToasts()
        notifyHolder.Size = UDim2.new(0, math.min(280, gui.AbsoluteSize.X - 40), 1, -40)
    end
    table.insert(self._connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitToasts))
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = UDim.new(0, 4),
        Parent = notifyHolder,
    })
    self.NotifyHolder = notifyHolder
    self._notifyOrder = 0
    self._toasts = {}
    self.MaxNotifications = opts.MaxNotifications or 4

    self._controlsDirty = true
    table.insert(self._connections, body.DescendantAdded:Connect(function()
        self._controlsDirty = true
    end))
    table.insert(self._connections, body.DescendantRemoving:Connect(function()
        self._controlsDirty = true
    end))

    self:_enableDrag()
    self.MaxSize = opts.MaxSize
    self.KeepOnScreen = opts.KeepOnScreen ~= false
    self:_enableResize(opts.MinSize or Vector2.new(480, 360))

    local saving = opts.ConfigurationSaving
    if type(saving) == "table" and saving.Enabled ~= false then
        self.ConfigFolder = saving.FolderName or "AirflowUI"
        self.ConfigName = saving.FileName or "default"
        self._autoSaveEnabled = true
    else
        self.ConfigFolder = "AirflowUI"
        self.ConfigName = "default"
        self._autoSaveEnabled = false
    end

    table.insert(self._connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == self.Keybind then
            task.defer(function()
                local consumed = self._consumedKey == input.KeyCode and os.clock() - (self._consumedAt or 0) < 0.2
                self._consumedKey = nil
                if not consumed and not self._destroyed then
                    self:Toggle(not self.Open)
                end
            end)
        end
    end))

    pcall(function()
        if typeof(syn) == "table" and typeof(syn.protect_gui) == "function" then
            syn.protect_gui(gui)
        end
    end)
    gui.Parent = opts.Parent or defaultParent()

    scale.Scale = 0.9
    body.GroupTransparency = 1
    shadow.ImageTransparency = 1
    self.BodyStroke.Transparency = 1
    root.Visible = false
    self:_fitToScreen(true)
    table.insert(self._connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        self:_fitToScreen()
        self:_clampToScreen()
    end))
    if (opts.OpenButton ~= nil and opts.OpenButton ~= false) or (opts.OpenButton == nil and TOUCH) then
        self:_createOpenButton(type(opts.OpenButton) == "table" and opts.OpenButton or {})
    end
    self._introDone = false

    table.insert(Library.Windows, self)

    if opts.Home then
        self:_buildHome(type(opts.Home) == "table" and opts.Home or {})
    end

    local loading = opts.Loading
    if type(loading) == "table" then
        opts.LoadingDuration = loading.Duration or opts.LoadingDuration
        opts.LoadingText = loading.Text or loading.Subtitle or opts.LoadingText
        opts.LoadingSteps = loading.Steps or opts.LoadingSteps
        opts.LoadingTitle = loading.Title or opts.LoadingTitle
        loading = loading.Enabled ~= false
    end
    if loading == false then
        task.defer(function()
            self:_playIntro()
        end)
    else
        self:_showLoader(opts)
    end
    return self
end

Library.CreateWindow = Library.Window



function Library:Notify(opts)
    local window = Library.Windows[#Library.Windows]
    if window then
        return window:Notify(opts)
    end
end

function Library:Confirm(opts)
    local window = Library.Windows[#Library.Windows]
    if window then
        return window:Confirm(opts)
    end
end

function Library:Dialog(opts)
    local window = Library.Windows[#Library.Windows]
    if window then
        return window:Dialog(opts)
    end
end

local function pointInside(point, object)
    local position, size = object.AbsolutePosition, object.AbsoluteSize
    return point.X >= position.X and point.X <= position.X + size.X
        and point.Y >= position.Y and point.Y <= position.Y + size.Y
end

local function isShown(object, stopAt, point)
    local child = object
    while child and child ~= stopAt and child:IsA("GuiObject") do
        if not child.Visible then
            return false
        end
        local parent = child.Parent
        if parent and parent ~= stopAt and parent:IsA("GuiObject") and (parent.ClipsDescendants or parent:IsA("ScrollingFrame")) and not pointInside(point, parent) then
            return false
        end
        child = parent
    end
    return true
end

function Window:_refreshControls()
    local controls = {}
    for _, object in ipairs(self.Body:GetDescendants()) do
        if object:IsA("GuiButton") or object:IsA("TextBox") or object:GetAttribute("NoDrag") then
            table.insert(controls, object)
        end
    end
    self._controls = controls
    self._controlsDirty = false
end

function Window:_overControl(point)
    if self._dialog then
        return true
    end
    if self._controlsDirty then
        self:_refreshControls()
    end
    for _, object in ipairs(self._controls) do
        if object.Parent and pointInside(point, object) and isShown(object, self.Body, point) then
            return true
        end
    end
    return false
end

function Window:_enableDrag()
    local dragging = false
    local grabOffset = Vector2.zero
    local target = nil

    local function centre()
        local root = self.Root
        return root.AbsolutePosition + root.AbsoluteSize * root.AnchorPoint - self.Gui.AbsolutePosition
    end

    table.insert(self._connections, UserInputService.InputBegan:Connect(function(input)
        if not isPress(input) then
            return
        end
        if not self.Open or not self.Root.Visible then
            return
        end
        local point = pointerPosition()
        if not pointInside(point, self.Body) or self:_overControl(point) then
            return
        end
        dragging = true
        grabOffset = point - centre()
    end))

    table.insert(self._connections, UserInputService.InputEnded:Connect(function(input)
        if not dragging then
            return
        end
        if isPress(input) then
            dragging = false
            target = nil
            self:_clampToScreen()
        end
    end))

    table.insert(self._frameSteps, function(deltaTime)
        if not dragging then
            return
        end
        target = pointerPosition() - grabOffset
        local current = centre()
        local alpha = 1 - math.exp(-deltaTime * 45)
        local step = current:Lerp(target, alpha)
        self.Root.Position = UDim2.fromOffset(step.X, step.Y)
    end)
end

local function popIn(object, delay, force)
    if not object.Visible and not force then
        return
    end
    object.Visible = false
    task.delay(delay, function()
        if not object.Parent then
            return
        end
        local scaleObject = create("UIScale", { Scale = 0.94, Parent = object })
        object.Visible = true
        tween(scaleObject, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
        task.delay(0.4, function()
            scaleObject:Destroy()
        end)
    end)
end

function Window:_revealCards(tab, baseDelay)
    if tab._revealed then
        return
    end
    tab._revealed = true
    local index = 0
    for _, child in ipairs(tab.List:GetChildren()) do
        if child:IsA("GuiObject") then
            popIn(child, (baseDelay or 0) + index * 0.035)
            index += 1
        end
    end
end

function Window:_playIntro(morph)
    if self._introDone then
        return
    end
    self._introDone = true
    task.delay(1, function()
        self._autoSaveReady = true
    end)
    local root, body, shadow, scale = self.Root, self.Body, self.Shadow, self.Scale
    if self.CurrentTab then
        self:_revealCards(self.CurrentTab, morph and 0.15 or 0.25)
    end
    root.Visible = true
    if morph then
        scale.Scale = self._fitScale or 1
        root.Position = UDim2.fromScale(0.5, 0.5)
        tween(body, { GroupTransparency = 0 }, 0.3)
        tween(self.BodyStroke, { Transparency = 0 }, 0.3)
        tween(shadow, { ImageTransparency = 0.6 }, 0.3)
    else
        root.Position = UDim2.new(0.5, 0, 0.5, 24)
        tween(scale, { Scale = self._fitScale or 1 }, 0.5, Enum.EasingStyle.Back)
        tween(root, { Position = UDim2.fromScale(0.5, 0.5) }, 0.5, Enum.EasingStyle.Quint)
        tween(body, { GroupTransparency = 0 }, 0.35)
        tween(self.BodyStroke, { Transparency = 0 }, 0.35)
    end
    if not morph then
        tween(shadow, { ImageTransparency = 0.6 }, 0.5)
    end

    for index, tab in ipairs(self.Tabs) do
        popIn(tab._button, 0.1 + index * 0.05, true)
    end
    self.Indicator.Visible = false
    task.delay(0.15 + #self.Tabs * 0.05, function()
        if self.CurrentTab then
            self:_placeIndicator(self.CurrentTab)
        end
    end)
end

function Window:_showLoader(opts)
    local duration = opts.LoadingDuration or 1.6
    local gui = self.Gui
    local loader = create("CanvasGroup", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 16),
        Size = UDim2.fromOffset(300, 132),
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        ZIndex = 10,
        Parent = gui,
    })
    local loaderCorner = corner(loader, UDim.new(0, 12))
    local loaderStroke = stroke(loader, Theme.Stroke, 1)
    edgeHighlight(loader)
    glow(loader, UDim2.fromOffset(320, 140), UDim2.new(1, -20, 0, -20), 0.85, 90)
    glow(loader, UDim2.fromOffset(240, 100), UDim2.new(0, 10, 1, 10), 0.9, 270)
    local loaderScale = create("UIScale", { Scale = 0.92, Parent = loader })
    local loaderShadow = create("ImageLabel", {
        Position = UDim2.fromOffset(-25, -25),
        Size = UDim2.new(1, 50, 1, 50),
        BackgroundTransparency = 1,
        Image = Assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = loader,
    })

    local logoHolder = create("Frame", {
        Position = UDim2.fromOffset(24, 26),
        Size = UDim2.fromOffset(40, 40),
        BackgroundTransparency = 1,
        Parent = loader,
    })
    local logo = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(0.5, 0.5),
        Rotation = -14,
        BackgroundTransparency = 1,
        ImageColor3 = Theme.Accent,
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Parent = logoHolder,
    })
    applyIcon(logo, opts.Icon or Assets.Logo)
    task.delay(0.15, function()
        tween(logo, { Size = UDim2.fromScale(0.85, 0.85), Rotation = 0, ImageTransparency = 0 }, 0.6, Enum.EasingStyle.Back)
    end)
    label({
        Position = UDim2.fromOffset(78, 30),
        Size = UDim2.new(1, -100, 0, 22),
        Text = opts.LoadingTitle or opts.Title or "Airflow",
        TextSize = 20,
        Parent = loader,
    })
    local statusLabel = label({
        Position = UDim2.fromOffset(78, 52),
        Size = UDim2.new(1, -100, 0, 16),
        Text = opts.LoadingText or opts.Subtitle or "Loading",
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = loader,
    })
    local track = create("Frame", {
        Position = UDim2.new(0, 24, 1, -30),
        Size = UDim2.new(1, -48, 0, 4),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = loader,
    })
    corner(track, UDim.new(1, 0))
    local fill = create("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = track,
    })
    corner(fill, UDim.new(1, 0))
    local sheen = create("Frame", {
        Position = UDim2.fromScale(-0.4, 0),
        Size = UDim2.fromScale(0.4, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = track,
    })
    create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = sheen,
    })

    tween(loader, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, 0.4, Enum.EasingStyle.Quint)
    tween(loaderScale, { Scale = 1 }, 0.5, Enum.EasingStyle.Back)
    tween(loaderShadow, { ImageTransparency = 0.6 }, 0.4)
    local sweep = TweenService:Create(sheen, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), {
        Position = UDim2.fromScale(1, 0),
    })
    sweep:Play()
    tween(fill, { Size = UDim2.fromScale(0.85, 1) }, duration * 0.8, Enum.EasingStyle.Quart)

    task.spawn(loadLucide)

    local steps = opts.LoadingSteps or { "Preparing interface", "Loading icons", "Almost there" }
    for index, text in ipairs(steps) do
        task.delay(duration * (index - 1) / #steps, function()
            if loader.Parent then
                statusLabel.Text = text
            end
        end)
    end

    task.delay(duration, function()
        tween(fill, { Size = UDim2.fromScale(1, 1) }, 0.25, Enum.EasingStyle.Quint)
        task.delay(0.25, function()
            sweep:Cancel()
            for _, item in ipairs(loader:GetChildren()) do
                if item:IsA("TextLabel") then
                    tween(item, { TextTransparency = 1 }, 0.15)
                end
            end
            for _, item in ipairs(logoHolder:GetChildren()) do
                tween(item, { ImageTransparency = 1 }, 0.15)
            end
            tween(track, { BackgroundTransparency = 1 }, 0.15)
            tween(fill, { BackgroundTransparency = 1 }, 0.15)
            tween(sheen, { BackgroundTransparency = 1 }, 0.1)

            local fit = self._fitScale or 1
            local target = self.Root.Size
            tween(loader, {
                Size = UDim2.fromOffset(target.X.Offset * fit, target.Y.Offset * fit),
                Position = UDim2.fromScale(0.5, 0.5),
            }, 0.5, Enum.EasingStyle.Quint)
            tween(loaderCorner, { CornerRadius = UDim.new(0, 10) }, 0.5, Enum.EasingStyle.Quint)
            tween(loaderScale, { Scale = 1 }, 0.5, Enum.EasingStyle.Quint)

            task.delay(0.28, function()
                self:_playIntro(true)
                tween(loader, { GroupTransparency = 1 }, 0.25)
                tween(loaderStroke, { Transparency = 1 }, 0.2)
                tween(loaderShadow, { ImageTransparency = 1 }, 0.2)
            end)
            task.delay(0.6, function()
                loader:Destroy()
            end)
        end)
    end)
end

function Window:_fitToScreen(instant)
    local viewport = self.Gui.AbsoluteSize
    if viewport.X == 0 or viewport.Y == 0 then
        return
    end
    local size = self.Root.Size
    local scale = math.min(1, (viewport.X - 24) / math.max(size.X.Offset, 1), (viewport.Y - 24) / math.max(size.Y.Offset, 1))
    self._fitScale = math.max(scale, 0.45)
    if self._introDone and self.Open then
        if instant then
            self.Scale.Scale = self._fitScale
        else
            tween(self.Scale, { Scale = self._fitScale }, 0.2)
        end
    end
end

function Window:_clampToScreen()
    if not self.KeepOnScreen then
        return
    end
    local viewport = self.Gui.AbsoluteSize
    local root = self.Root
    local half = root.AbsoluteSize / 2
    local centre = root.AbsolutePosition + half - self.Gui.AbsolutePosition
    local clamped = Vector2.new(
        math.clamp(centre.X, math.min(half.X, viewport.X / 2), math.max(viewport.X - half.X, viewport.X / 2)),
        math.clamp(centre.Y, math.min(half.Y, viewport.Y / 2), math.max(viewport.Y - half.Y, viewport.Y / 2))
    )
    if (clamped - centre).Magnitude > 0.5 then
        tween(root, { Position = UDim2.fromOffset(clamped.X, clamped.Y) }, 0.25, Enum.EasingStyle.Quint)
    end
end

function Window:_createOpenButton(opts)
    local gui = self.Gui
    local pill = create("TextButton", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 14),
        Size = UDim2.fromOffset(0, 40),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 30,
        Parent = gui,
    })
    corner(pill, UDim.new(1, 0))
    stroke(pill, Theme.Stroke)
    padding(pill, 12, 16)
    local icon = create("ImageLabel", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(20, 20),
        BackgroundTransparency = 1,
        ImageColor3 = Theme.Accent,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 31,
        Parent = pill,
    })
    applyIcon(icon, opts.Icon or Assets.Logo)
    label({
        Position = UDim2.fromOffset(28, 0),
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = opts.Title or "Airflow",
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.None,
        ZIndex = 31,
        Parent = pill,
    })
    self.OpenButton = pill

    local dragging, moved = false, false
    local grab = Vector2.zero
    pill.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
            moved = false
            grab = pointerPosition() - pill.AbsolutePosition
        end
    end)
    table.insert(self._connections, UserInputService.InputChanged:Connect(function(input)
        if not dragging then
            return
        end
        if isMove(input) then
            local point = pointerPosition() - grab - gui.AbsolutePosition
            if (point - (pill.AbsolutePosition - gui.AbsolutePosition)).Magnitude > 3 then
                moved = true
            end
            pill.AnchorPoint = Vector2.new(0, 0)
            pill.Position = UDim2.fromOffset(
                math.clamp(point.X, 0, math.max(gui.AbsoluteSize.X - pill.AbsoluteSize.X, 0)),
                math.clamp(point.Y, 0, math.max(gui.AbsoluteSize.Y - pill.AbsoluteSize.Y, 0))
            )
        end
    end))
    table.insert(self._connections, UserInputService.InputEnded:Connect(function(input)
        if dragging and isPress(input) then
            dragging = false
            if not moved then
                self:Toggle()
            end
        end
    end))
end

function Window:_enableResize(minSize)
    local maxSize = self.MaxSize or Vector2.new(math.huge, math.huge)
    local grip = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(1, 4, 1, 4),
        Size = UDim2.fromOffset(32, 32),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 20,
        Parent = self.Root,
    })
    local gripImage = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, -16, 0.5, -16),
        Size = UDim2.fromOffset(96, 96),
        BackgroundTransparency = 1,
        Image = "rbxassetid://120997033468887",
        ImageColor3 = Theme.Accent,
        ImageTransparency = 0.8,
        ZIndex = 20,
        Parent = grip,
    })

    local resizing = false
    local initialSize = self.Root.Size
    local initialPointer = Vector2.zero
    local targetSize = nil

    grip.InputBegan:Connect(function(input)
        if isPress(input) then
            resizing = true
            initialSize = self.Root.Size
            initialPointer = pointerPosition()
            tween(gripImage, { ImageTransparency = 0.35 }, 0.1)
        end
    end)
    grip.MouseEnter:Connect(function()
        if not resizing then
            tween(gripImage, { ImageTransparency = 0.35 }, 0.1)
        end
    end)
    grip.MouseLeave:Connect(function()
        if not resizing then
            tween(gripImage, { ImageTransparency = 0.8 }, 0.17)
        end
    end)
    table.insert(self._connections, UserInputService.InputEnded:Connect(function(input)
        if resizing and isPress(input) then
            resizing = false
            tween(gripImage, { ImageTransparency = 0.8 }, 0.17)
            if targetSize then
                self.Root.Size = UDim2.fromOffset(targetSize.X, targetSize.Y)
                targetSize = nil
            end
            self:_fitToScreen()
            self:_clampToScreen()
        end
    end))
    table.insert(self._frameSteps, function(deltaTime)
        if not resizing then
            return
        end
        local delta = (pointerPosition() - initialPointer) / self.Scale.Scale
        targetSize = Vector2.new(
            math.clamp(initialSize.X.Offset + delta.X * 2, minSize.X, maxSize.X),
            math.clamp(initialSize.Y.Offset + delta.Y * 2, minSize.Y, maxSize.Y)
        )
        local current = Vector2.new(self.Root.Size.X.Offset, self.Root.Size.Y.Offset)
        local alpha = 1 - math.exp(-deltaTime * 35)
        local step = current:Lerp(targetSize, alpha)
        step = Vector2.new(math.floor(step.X + 0.5), math.floor(step.Y + 0.5))
        if step ~= current then
            self.Root.Size = UDim2.fromOffset(step.X, step.Y)
        end
    end)
end

local function configPath(self, name)
    return self.ConfigFolder .. "/" .. name .. ".json"
end

local function fileApiAvailable()
    return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

local function ensureFolder(folder)
    if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(folder) then
        makefolder(folder)
    end
end

local function serializeFlag(element)
    local kind = element._type
    local value = element:Get()
    if kind == "Keybind" then
        return { Type = kind, Value = value and value.Name or nil }
    elseif kind == "ColorPicker" then
        return { Type = kind, Value = { value.R, value.G, value.B } }
    end
    return { Type = kind, Value = value }
end

local function deserializeFlag(element, entry, silent)
    local kind = element._type
    local value = entry.Value
    if kind == "Keybind" then
        element:Set(value and Enum.KeyCode[value] or nil, silent)
    elseif kind == "ColorPicker" then
        if type(value) == "table" then
            element:Set(Color3.new(value[1], value[2], value[3]), silent)
        end
    elseif value ~= nil then
        element:Set(value, silent)
    end
end

function Window:SaveConfig(name)
    name = name or self.ConfigName
    if not fileApiAvailable() then
        return false, "file API unavailable"
    end
    ensureFolder(self.ConfigFolder)
    local data = {}
    for flag, element in pairs(Library.Flags) do
        if element._type and type(element.Get) == "function" then
            data[flag] = serializeFlag(element)
        end
    end
    local ok, err = pcall(function()
        writefile(configPath(self, name), HttpService:JSONEncode(data))
    end)
    if ok then
        self.ConfigName = name
    end
    return ok, err
end

function Window:LoadConfig(name, silent)
    name = name or self.ConfigName
    if not fileApiAvailable() then
        return false, "file API unavailable"
    end
    local path = configPath(self, name)
    if not isfile(path) then
        return false, "no config named " .. name
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(readfile(path))
    end)
    if not ok or type(data) ~= "table" then
        return false, "config is not valid JSON"
    end
    local previous = self._autoSaveEnabled
    self._autoSaveEnabled = false
    for flag, entry in pairs(data) do
        local element = Library.Flags[flag]
        if element and type(element.Set) == "function" and type(entry) == "table" and entry.Type == element._type then
            pcall(deserializeFlag, element, entry, silent == true)
        end
    end
    self._autoSaveEnabled = previous
    self._autoSaveReady = true
    self.ConfigName = name
    return true
end


function Window:DeleteConfig(name)
    if not fileApiAvailable() or type(delfile) ~= "function" then
        return false, "file API unavailable"
    end
    local path = configPath(self, name)
    if not isfile(path) then
        return false, "no config named " .. name
    end
    delfile(path)
    return true
end

function Window:ListConfigs()
    local names = {}
    if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(self.ConfigFolder) then
        return names
    end
    for _, path in ipairs(listfiles(self.ConfigFolder)) do
        local name = path:match("([^/\\]+)%.json$")
        if name then
            table.insert(names, name)
        end
    end
    table.sort(names)
    return names
end

function Window:_autoSave()
    if not self._autoSaveEnabled or self._destroyed or not self._autoSaveReady then
        return
    end
    if self._autoSavePending then
        return
    end
    self._autoSavePending = true
    task.delay(0.5, function()
        self._autoSavePending = false
        if not self._destroyed then
            self:SaveConfig(self.ConfigName)
        end
    end)
end

local function emptyState(parent, icon, text)
    local holder = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, -10),
        Size = UDim2.fromOffset(200, 70),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    local image = create("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 0),
        Size = UDim2.fromOffset(26, 26),
        BackgroundTransparency = 1,
        ImageColor3 = Theme.Muted,
        ImageTransparency = 0.15,
        ScaleType = Enum.ScaleType.Fit,
        Parent = holder,
    })
    applyIcon(image, icon)
    local caption = label({
        Position = UDim2.fromOffset(0, 36),
        Size = UDim2.new(1, 0, 0, 16),
        Text = text,
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        Parent = holder,
    })
    return holder, caption, image
end

local function statRow(parent, order, icon, title)
    local card = create("Frame", {
        Size = UDim2.new(0.5, -4, 0, 62),
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = order,
        Parent = parent,
    })
    corner(card)
    stroke(card)
    card:SetAttribute("NoDrag", true)
    if icon then
        glowIcon(card, icon, Theme.Muted, UDim2.new(0, 14, 0, 21))
    end
    label({
        Position = UDim2.fromOffset(icon and 36 or 14, 12),
        Size = UDim2.new(1, -(icon and 50 or 28), 0, 16),
        Text = title,
        TextSize = 12,
        TextColor3 = Theme.Muted,
        Parent = card,
    })
    return label({
        Position = UDim2.fromOffset(14, 34),
        Size = UDim2.new(1, -28, 0, 18),
        Text = "…",
        TextSize = 15,
        Parent = card,
    })
end

local function fadeCard(card)
    local parts = {}
    local function collect(object)
        for _, child in ipairs(object:GetChildren()) do
            if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
                table.insert(parts, { child, "TextTransparency", child.TextTransparency })
            elseif child:IsA("ImageLabel") or child:IsA("ImageButton") then
                table.insert(parts, { child, "ImageTransparency", child.ImageTransparency })
            elseif child:IsA("UIStroke") then
                table.insert(parts, { child, "Transparency", child.Transparency })
            elseif child:IsA("Frame") then
                table.insert(parts, { child, "BackgroundTransparency", child.BackgroundTransparency })
            end
            collect(child)
        end
    end
    if card:IsA("Frame") then
        table.insert(parts, { card, "BackgroundTransparency", card.BackgroundTransparency })
    end
    collect(card)
    for _, part in ipairs(parts) do
        part[1][part[2]] = 1
        tween(part[1], { [part[2]] = part[3] }, 0.28)
    end
end

local function fadeSlideIn(group, restY)
    restY = restY or 0
    group.GroupTransparency = 1
    group.Position = UDim2.fromOffset(0, restY + 14)
    group.Visible = true
    tween(group, { GroupTransparency = 0, Position = UDim2.fromOffset(0, restY) }, 0.32, Enum.EasingStyle.Quint)
end

function Window:_buildHome(opts)
    local tab = self:Tab({
        Name = opts.Name or "Home",
        Desc = opts.Desc,
        Icon = opts.Icon or "house",
    })
    local list = tab.List

    local pages = opts.Pages or opts.Tabs
    local panels = {}
    local strip = nil
    if type(pages) == "table" and #pages > 0 then
        strip = create("Frame", {
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Parent = list,
        })
        create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 6),
            Parent = strip,
        })
    end

    local greeting = opts.Greeting
    if greeting == nil then
        local hour = tonumber(os.date("%H")) or 12
        local part = hour < 12 and "morning" or (hour < 18 and "afternoon" or "evening")
        greeting = "Good " .. part .. "."
    end
    local header = create("Frame", {
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundColor3 = Theme.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = 2,
        Parent = list,
    })
    header:SetAttribute("NoDrag", true)
    corner(header)
    stroke(header)
    local avatar = create("ImageLabel", {
        Position = UDim2.fromOffset(12, 11),
        Size = UDim2.fromOffset(36, 36),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = header,
    })
    corner(avatar, UDim.new(0, 8))
    stroke(avatar)
    task.spawn(function()
        local ok, url = pcall(function()
            return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and url then
            avatar.Image = url
        end
    end)
    label({
        Position = UDim2.fromOffset(58, 11),
        Size = UDim2.new(1, -72, 0, 18),
        Text = (opts.Welcome or "Hello, ") .. LocalPlayer.DisplayName,
        TextSize = 15,
        Parent = header,
    })
    label({
        Position = UDim2.fromOffset(58, 30),
        Size = UDim2.new(1, -72, 0, 16),
        Text = greeting,
        TextSize = 13,
        FontFace = Fonts.Regular,
        TextColor3 = Theme.Muted,
        Parent = header,
    })

    local infoPanel = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 3,
        Parent = list,
    })
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
        Parent = infoPanel,
    })

    if opts.Sections ~= false then
        local heading = create("Frame", {
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            Parent = infoPanel,
        })
        local headingText = label({
            Position = UDim2.fromOffset(2, 6),
            Size = UDim2.new(0, 0, 0, 16),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = string.upper(opts.SectionName or "System info"),
            TextSize = 12,
            TextColor3 = Theme.Muted,
            TextTruncate = Enum.TextTruncate.None,
            Parent = heading,
        })
        local rule = create("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, 0, 0, 14),
            Size = UDim2.new(1, -12, 0, 1),
            BackgroundColor3 = Theme.Stroke,
            BorderSizePixel = 0,
            Parent = heading,
        })
        local function fitRule()
            rule.Size = UDim2.new(1, -(headingText.AbsoluteSize.X + 14), 0, 1)
        end
        headingText:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRule)
        task.defer(fitRule)
    end

    local grid = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Parent = infoPanel,
    })
    create("UIGridLayout", {
        CellSize = UDim2.new(0.5, -4, 0, 62),
        CellPadding = UDim2.fromOffset(8, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = grid,
    })

    local show = opts.Stats or { "FPS", "Ping", "Executor", "Game", "Region", "Time" }
    local enabled = {}
    for _, name in ipairs(show) do
        enabled[name] = true
    end
    local order = 0
    local function add(name, icon, title)
        if not enabled[name] then
            return nil
        end
        order += 1
        return statRow(grid, order, icon, title)
    end

    local fpsValue = add("FPS", "activity", "FPS")
    local pingValue = add("Ping", "wifi", "Ping")
    local executorValue = add("Executor", "terminal", "Executor")
    local gameValue = add("Game", "gamepad-2", "Game")
    local regionValue = add("Region", "globe", "Server region")
    local timeValue = add("Time", "clock", "Time of day")
    local playersValue = add("Players", "users", "Players")
    local uptimeValue = add("Uptime", "timer", "Session")

    if executorValue then
        executorValue.Text = detectExecutor()
    end
    if gameValue then
        gameValue.Text = "Loading"
        task.spawn(function()
            gameValue.Text = detectGameName()
        end)
    end
    if regionValue then
        regionValue.Text = "Loading"
        detectRegion(function(region)
            regionValue.Text = region
        end)
    end

    local frames = 0
    local started = os.clock()
    self:_listen("Render", function()
        frames += 1
    end)
    task.spawn(function()
        while not self._destroyed and tab.List.Parent and tab._page.Parent do
            if not self.Open or self.CurrentTab ~= tab then
                frames = 0
                task.wait(1)
                continue
            end
            if fpsValue then
                fpsValue.Text = tostring(frames)
            end
            frames = 0
            if pingValue then
                local ok, ping = pcall(function()
                    return math.floor(LocalPlayer:GetNetworkPing() * 1000)
                end)
                pingValue.Text = (ok and ping or 0) .. " ms"
            end
            if timeValue then
                timeValue.Text = os.date(opts.TimeFormat or "%H:%M")
            end
            if playersValue then
                playersValue.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
            end
            if uptimeValue then
                local elapsed = math.floor(os.clock() - started)
                uptimeValue.Text = string.format("%d:%02d", math.floor(elapsed / 60), elapsed % 60)
            end
            task.wait(1)
        end
    end)

    table.insert(panels, { Title = opts.SectionName or "Details", Icon = opts.TabIcon or "layout-grid", Frame = infoPanel })

    if strip then
        for _, page in ipairs(pages) do
            local panel = create("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = false,
                LayoutOrder = 3,
                Parent = list,
            })
            create("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8),
                Parent = panel,
            })
            if type(page.Content) == "string" then
                local card = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = Theme.Surface2,
                    BorderSizePixel = 0,
                    LayoutOrder = 1,
                    Parent = panel,
                })
                card:SetAttribute("NoDrag", true)
                corner(card)
                stroke(card)
                padding(card, 14, 14, 12, 14)
                label({
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = page.Content,
                    TextSize = 13,
                    FontFace = Fonts.Regular,
                    TextColor3 = Theme.Muted,
                    TextWrapped = true,
                    TextTruncate = Enum.TextTruncate.None,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    Parent = card,
                })
            end
            if type(page.Entries) == "table" then
                for index, entry in ipairs(page.Entries) do
                    local card = create("Frame", {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundColor3 = Theme.Surface2,
                        BorderSizePixel = 0,
                        LayoutOrder = index,
                        Parent = panel,
                    })
                    card:SetAttribute("NoDrag", true)
                    corner(card)
                    stroke(card)
                    padding(card, 14, 14, 12, 14)
                    create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 4),
                        Parent = card,
                    })
                    local head = create("Frame", {
                        Size = UDim2.new(1, 0, 0, 18),
                        BackgroundTransparency = 1,
                        LayoutOrder = 1,
                        Parent = card,
                    })
                    label({
                        Size = UDim2.new(1, -70, 1, 0),
                        Text = entry.Title or entry.Version or "Update",
                        TextSize = 14,
                        Parent = head,
                    })
                    if entry.Date or entry.Tag then
                        local chip = create("Frame", {
                            AnchorPoint = Vector2.new(1, 0.5),
                            Position = UDim2.new(1, 0, 0.5, 0),
                            Size = UDim2.fromOffset(0, 20),
                            AutomaticSize = Enum.AutomaticSize.X,
                            BackgroundColor3 = Theme.Surface,
                            BorderSizePixel = 0,
                            Parent = head,
                        })
                        corner(chip, UDim.new(0, 5))
                        stroke(chip)
                        padding(chip, 8, 8)
                        label({
                            Size = UDim2.new(0, 0, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.X,
                            Text = entry.Tag or entry.Date,
                            TextSize = 11,
                            TextColor3 = Theme.Muted,
                            TextTruncate = Enum.TextTruncate.None,
                            Parent = chip,
                        })
                    end
                    local body = entry.Content or entry.Body
                    if type(entry.Changes) == "table" then
                        body = "• " .. table.concat(entry.Changes, "\n• ")
                    end
                    if body then
                        label({
                            Size = UDim2.new(1, 0, 0, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = body,
                            TextSize = 13,
                            FontFace = Fonts.Regular,
                            TextColor3 = Theme.Muted,
                            TextWrapped = true,
                            TextTruncate = Enum.TextTruncate.None,
                            TextYAlignment = Enum.TextYAlignment.Top,
                            LayoutOrder = 2,
                            Parent = card,
                        })
                    end
                end
            end
            if type(page.Build) == "function" then
                safeCall(page.Build, panel)
                for _, child in ipairs(panel:GetChildren()) do
                    if child:IsA("GuiObject") then
                        child:SetAttribute("NoDrag", true)
                    end
                end
            end
            table.insert(panels, { Title = page.Name or page.Title or "Page", Icon = page.Icon, Frame = panel })
        end

        local buttons = {}
        local function select(index, instant)
            local changed = self._homeIndex ~= index
            self._homeIndex = index
            header.Visible = index == 1
            if index == 1 and changed and not instant then
                fadeCard(header)
            end
            for position, entry in ipairs(panels) do
                local on = position == index
                local frame = entry.Frame
                frame.Visible = on
                if on and changed and not instant then
                    for _, child in ipairs(frame:GetChildren()) do
                        if child:IsA("GuiObject") then
                            fadeCard(child)
                        end
                    end
                end
                local button = buttons[position]
                if button then
                    tween(button.Frame, { BackgroundTransparency = on and 0 or 1 }, 0.15)
                    tween(button.Stroke, { Transparency = on and 0 or 1 }, 0.15)
                    tween(button.Label, { TextColor3 = on and Theme.Text or Theme.Muted }, 0.15)
                    if button.Icon then
                        tween(button.Icon, { ImageColor3 = on and Theme.Accent or Theme.Muted }, 0.15)
                    end
                end
            end
        end
        for index, entry in ipairs(panels) do
            local button = create("TextButton", {
                Size = UDim2.fromOffset(0, 32),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = Theme.Surface2,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = index,
                Parent = strip,
            })
            corner(button, UDim.new(0, 7))
            local buttonStroke = stroke(button, Theme.Stroke, 1)
            padding(button, 12, 12)
            local iconImage
            if entry.Icon then
                iconImage = create("ImageLabel", {
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    BackgroundTransparency = 1,
                    ImageColor3 = Theme.Muted,
                    ScaleType = Enum.ScaleType.Fit,
                    Parent = button,
                })
                applyIcon(iconImage, entry.Icon)
            end
            local text = label({
                Position = UDim2.fromOffset(iconImage and 20 or 0, 0),
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                Text = entry.Title,
                TextSize = 13,
                TextColor3 = Theme.Muted,
                TextTruncate = Enum.TextTruncate.None,
                Parent = button,
            })
            buttons[index] = { Frame = button, Stroke = buttonStroke, Label = text, Icon = iconImage }
            button.MouseEnter:Connect(function()
                if self._homeIndex ~= index then
                    tween(button, { BackgroundTransparency = 0.4 }, 0.12)
                    tween(buttonStroke, { Transparency = 0.5 }, 0.12)
                end
            end)
            button.MouseLeave:Connect(function()
                if self._homeIndex ~= index then
                    tween(button, { BackgroundTransparency = 1 }, 0.2)
                    tween(buttonStroke, { Transparency = 1 }, 0.2)
                end
            end)
            button.MouseButton1Click:Connect(function()
                select(index)
            end)
        end
        select(1)
    end

    tab._order = 10
    self.Home = tab
    return tab
end

function Window:Tab(opts, icon)
    opts = normalize(opts, { Title = "Name", Description = "Desc" })
    if icon ~= nil and opts.Icon == nil then
        opts.Icon = icon
    end
    local tab = setmetatable({
        Name = opts.Name or "Tab",
        Window = self,
        _order = 0,
    }, Tab)

    local button = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Theme.Surface2,
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = #self.Tabs + 1,
        Parent = self.TabList,
    })
    corner(button)
    local buttonStroke = stroke(button, Theme.Stroke, 1)
    tab._button = button

    local hasIcon = opts.Icon ~= nil
    if hasIcon then
        local iconImage = create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1,
            ImageColor3 = Theme.Muted,
            ScaleType = Enum.ScaleType.Fit,
            Parent = button,
        })
        applyIcon(iconImage, opts.Icon)
        tab._icon = iconImage
    end
    tab._label = label({
        Position = UDim2.fromOffset(hasIcon and 36 or 14, 0),
        Size = UDim2.new(1, -(hasIcon and 44 or 22), 1, 0),
        Text = tab.Name,
        TextColor3 = Theme.Muted,
        Parent = button,
    })

    local page = create("Frame", {
        Name = tab.Name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = self.Content,
    })
    tab._page = page
    label({
        Position = UDim2.fromOffset(24, 20),
        Size = UDim2.new(1, -72, 0, 24),
        Text = tab.Name,
        TextSize = 22,
        Parent = page,
    })
    if opts.Desc then
        label({
            Position = UDim2.fromOffset(24, 44),
            Size = UDim2.new(1, -72, 0, 16),
            Text = opts.Desc,
            TextSize = 13,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            Parent = page,
        })
    end
    local listTop = opts.Desc and 70 or 58
    local list = create("ScrollingFrame", {
        Position = UDim2.fromOffset(0, listTop),
        Size = UDim2.new(1, 0, 1, -listTop),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Accent,
        ScrollBarImageTransparency = 0.5,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Parent = page,
    })
    padding(list, 24, 24, 2, 24)
    create("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
        Parent = list,
    })
    tab.List = list

    local empty = emptyState(page, opts.Icon or "layout-grid", opts.EmptyText or "Nothing here yet")
    local elementCount = 0
    list.ChildAdded:Connect(function(child)
        if child:IsA("GuiObject") then
            elementCount += 1
            empty.Visible = false
        end
    end)
    list.ChildRemoved:Connect(function(child)
        if child:IsA("GuiObject") then
            elementCount = math.max(elementCount - 1, 0)
            empty.Visible = elementCount <= 0
        end
    end)
    empty.Visible = true

    button.MouseEnter:Connect(function()
        if self.CurrentTab ~= tab then
            tween(button, { BackgroundTransparency = 0.4 }, 0.12)
            tween(buttonStroke, { Transparency = 0.5 }, 0.12)
        end
    end)
    button.MouseLeave:Connect(function()
        if self.CurrentTab ~= tab then
            tween(button, { BackgroundTransparency = 1 }, 0.2)
            tween(buttonStroke, { Transparency = 1 }, 0.2)
        end
    end)
    button.MouseButton1Click:Connect(function()
        self:SelectTab(tab)
    end)
    tab._stroke = buttonStroke

    if not self._introDone then
        button.Visible = false
    end
    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then
        task.defer(function()
            self:SelectTab(tab)
        end)
    end
    return tab
end

Window.CreateTab = Window.Tab

function Window:Dialog(opts)
    opts = normalize(opts, { Text = "Content", Message = "Content" })
    if self._dialog then
        self._dialog.Close()
    end
    local WIDTH = 300
    local PAD = 18

    local overlay = create("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 40,
        Parent = self.Body,
    })
    local card = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 10),
        Size = UDim2.fromOffset(WIDTH, 120),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 41,
        Parent = overlay,
    })
    corner(card, UDim.new(0, 10))
    local cardStroke = stroke(card, Theme.Stroke, 1)
    local cardScale = create("UIScale", { Scale = 0.94, Parent = card })
    local fading = {}

    local titleOffset = 0
    if opts.Icon then
        local holder, image = glowIcon(card, opts.Icon, Theme.Accent, UDim2.new(0, PAD, 0, PAD + 9))
        image.ImageTransparency = 1
        holder.ZIndex = 42
        image.ZIndex = 42
        table.insert(fading, { image, "ImageTransparency", 0 })
        titleOffset = 24
    end
    local title = label({
        Position = UDim2.fromOffset(PAD + titleOffset, PAD),
        Size = UDim2.new(1, -(PAD * 2 + titleOffset), 0, 18),
        Text = opts.Title or "Are you sure?",
        TextSize = 15,
        TextTransparency = 1,
        ZIndex = 42,
        Parent = card,
    })
    table.insert(fading, { title, "TextTransparency", 0 })

    local contentHeight = 0
    if opts.Content then
        local content = label({
            Position = UDim2.fromOffset(PAD, PAD + 24),
            Size = UDim2.new(1, -PAD * 2, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = opts.Content,
            TextSize = 13,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            TextWrapped = true,
            TextTransparency = 1,
            TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 42,
            Parent = card,
        })
        table.insert(fading, { content, "TextTransparency", 0 })
        contentHeight = math.max(content.TextBounds.Y, 16) + 6
        content:GetPropertyChangedSignal("TextBounds"):Connect(function()
            local newHeight = math.max(content.TextBounds.Y, 16) + 6
            if newHeight ~= contentHeight then
                contentHeight = newHeight
                card.Size = UDim2.fromOffset(WIDTH, PAD + 24 + contentHeight + 12 + 34 + PAD)
                local rowFrame = card:FindFirstChild("ButtonRow")
                if rowFrame then
                    rowFrame.Position = UDim2.fromOffset(PAD, PAD + 24 + contentHeight + 12)
                end
            end
        end)
    end

    local row = create("Frame", {
        Name = "ButtonRow",
        Position = UDim2.fromOffset(PAD, PAD + 24 + contentHeight + 12),
        Size = UDim2.new(1, -PAD * 2, 0, 34),
        BackgroundTransparency = 1,
        ZIndex = 42,
        Parent = card,
    })
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
        Parent = row,
    })
    card.Size = UDim2.fromOffset(WIDTH, PAD + 24 + contentHeight + 12 + 34 + PAD)

    local dialog = {}
    local closed = false
    function dialog.Close()
        if closed then
            return
        end
        closed = true
        if self._dialog == dialog then
            self._dialog = nil
        end
        tween(overlay, { BackgroundTransparency = 1 }, 0.18)
        tween(card, { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 8) }, 0.18, Enum.EasingStyle.Quint)
        tween(cardScale, { Scale = 0.96 }, 0.18, Enum.EasingStyle.Quint)
        tween(cardStroke, { Transparency = 1 }, 0.12)
        for _, entry in ipairs(fading) do
            tween(entry[1], { [entry[2]] = 1 }, 0.12)
        end
        task.delay(0.2, function()
            overlay:Destroy()
        end)
    end

    for index, spec in ipairs(opts.Buttons or {}) do
        local primary = spec.Variant == "Primary"
        local buttonFrame = create("TextButton", {
            Size = UDim2.fromOffset(0, 34),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = primary and Theme.Accent or Theme.Surface2,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            LayoutOrder = index,
            ZIndex = 43,
            Parent = row,
        })
        corner(buttonFrame, UDim.new(0, 7))
        local buttonStroke = stroke(buttonFrame, primary and Theme.Accent or Theme.Stroke, 1)
        padding(buttonFrame, 14, 14)
        local text = label({
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = spec.Title or spec.Name or "OK",
            TextSize = 13,
            TextColor3 = primary and Theme.AccentDark or Theme.Text,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextTransparency = 1,
            ZIndex = 44,
            Parent = buttonFrame,
        })
        local restBg = primary and 0.12 or 0
        local restStroke = primary and 0.4 or 0
        table.insert(fading, { buttonFrame, "BackgroundTransparency", restBg })
        table.insert(fading, { buttonStroke, "Transparency", restStroke })
        table.insert(fading, { text, "TextTransparency", 0 })
        buttonFrame.MouseEnter:Connect(function()
            if closed then
                return
            end
            if primary then
                tween(buttonFrame, { BackgroundTransparency = 0 }, 0.12)
                tween(buttonStroke, { Transparency = 0 }, 0.12)
            else
                tween(buttonStroke, { Color = Theme.StrokeHover }, 0.12)
            end
        end)
        buttonFrame.MouseLeave:Connect(function()
            if closed then
                return
            end
            if primary then
                tween(buttonFrame, { BackgroundTransparency = restBg }, 0.2)
                tween(buttonStroke, { Transparency = restStroke }, 0.2)
            else
                tween(buttonStroke, { Color = Theme.Stroke }, 0.2)
            end
        end)
        buttonFrame.MouseButton1Click:Connect(function()
            dialog.Close()
            safeCall(spec.Callback)
        end)
    end

    if opts.CloseOnBackdrop ~= false then
        overlay.MouseButton1Click:Connect(function()
            dialog.Close()
            safeCall(opts.OnCancel)
        end)
    end

    self._dialog = dialog
    tween(overlay, { BackgroundTransparency = 0.45 }, 0.25)
    tween(card, { BackgroundTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, 0.3, Enum.EasingStyle.Quint)
    tween(cardStroke, { Transparency = 0 }, 0.25)
    tween(cardScale, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
    for _, entry in ipairs(fading) do
        tween(entry[1], { [entry[2]] = entry[3] }, 0.25)
    end
    return dialog
end

function Window:Confirm(opts)
    opts = normalize(opts, { Text = "Content", Message = "Content" })
    return self:Dialog({
        Title = opts.Title or "Are you sure?",
        Content = opts.Content,
        Icon = opts.Icon,
        OnCancel = opts.OnCancel,
        Buttons = {
            { Title = opts.CancelText or "Cancel", Callback = opts.OnCancel },
            { Title = opts.ConfirmText or "Confirm", Variant = "Primary", Callback = opts.Callback },
        },
    })
end

function Window:_listen(kind, handler, owner)
    local list = self._inputListeners[kind]
    table.insert(list, handler)
    local function disconnect()
        for index, entry in ipairs(list) do
            if entry == handler then
                table.remove(list, index)
                break
            end
        end
    end
    if owner then
        owner._listeners = owner._listeners or {}
        table.insert(owner._listeners, disconnect)
    end
    return disconnect
end

function Window:_indicatorY(tab)
    local list = self.TabList
    local scale = self.Scale.Scale
    return (tab._button.AbsolutePosition.Y - list.AbsolutePosition.Y + tab._button.AbsoluteSize.Y / 2) / scale
        + list.Position.Y.Offset
end

function Window:_placeIndicator(tab)
    local indicator = self.Indicator
    local targetY = self:_indicatorY(tab)
    if not indicator.Visible then
        indicator.Visible = true
        indicator.Position = UDim2.fromOffset(6, targetY)
        indicator.Size = UDim2.fromOffset(3, 0)
    end
    tween(indicator, { Position = UDim2.fromOffset(6, targetY), Size = UDim2.fromOffset(3, 18) }, 0.35, Enum.EasingStyle.Back)
end

function Window:SelectTab(tab)
    if self.CurrentTab == tab then
        return
    end
    local previous = self.CurrentTab
    self.CurrentTab = tab

    self:_settleTransition()
    local generation = (self._transitionGeneration or 0) + 1
    self._transitionGeneration = generation

    if previous then
        tween(previous._button, { BackgroundTransparency = 1 }, 0.2)
        tween(previous._stroke, { Transparency = 1 }, 0.2)
        tween(previous._label, { TextColor3 = Theme.Muted }, 0.2)
        if previous._icon then
            tween(previous._icon, { ImageColor3 = Theme.Muted }, 0.2)
        end
        local outLayer = self._outLayer
        previous._page.Parent = outLayer
        self._outPage = previous._page
        outLayer.GroupTransparency = 0
        outLayer.Position = UDim2.fromOffset(0, 0)
        outLayer.Visible = true
        tween(outLayer, { GroupTransparency = 1, Position = UDim2.fromOffset(0, -10) }, 0.18)
        task.delay(0.18, function()
            if self._transitionGeneration == generation then
                self:_settleOut()
            end
        end)
    end

    tween(tab._button, { BackgroundTransparency = 0 }, 0.2)
    tween(tab._stroke, { Transparency = 0 }, 0.2)
    tween(tab._label, { TextColor3 = Theme.Text }, 0.2)
    if tab._icon then
        tween(tab._icon, { ImageColor3 = Theme.Accent }, 0.2)
    end

    self:_placeIndicator(tab)

    local page = tab._page
    page.Position = UDim2.fromOffset(0, 0)
    page.Visible = true
    page.Parent = self._inLayer
    self._inPage = page
    fadeSlideIn(self._inLayer)
    task.delay(0.32, function()
        if self._transitionGeneration == generation then
            self:_settleIn()
        end
    end)
end

function Window:_settleOut()
    local page = self._outPage
    if page then
        page.Parent = self.Content
        page.Visible = false
        self._outPage = nil
    end
    self._outLayer.Visible = false
end

function Window:_settleIn()
    local page = self._inPage
    if page then
        page.Parent = self.Content
        page.Position = UDim2.fromOffset(0, 0)
        self._inPage = nil
    end
    self._inLayer.Visible = false
end

function Window:_settleTransition()
    self:_settleOut()
    self:_settleIn()
end

function Window:Toggle(open)
    if not self._introDone then
        return
    end
    if open == nil then
        open = not self.Open
    end
    if open == self.Open then
        return
    end
    self.Open = open
    if open then
        self.Root.Visible = true
        tween(self.Scale, { Scale = self._fitScale or 1 }, 0.4, Enum.EasingStyle.Back)
        tween(self.Body, { GroupTransparency = 0 }, 0.25)
        tween(self.BodyStroke, { Transparency = 0 }, 0.25)
        tween(self.Shadow, { ImageTransparency = 0.6 }, 0.3)
    else

        tween(self.Scale, { Scale = (self._fitScale or 1) * 0.94 }, 0.2, Enum.EasingStyle.Quint)
        tween(self.Body, { GroupTransparency = 1 }, 0.16)
        tween(self.BodyStroke, { Transparency = 1 }, 0.12)
        tween(self.Shadow, { ImageTransparency = 1 }, 0.16)
        task.delay(0.2, function()
            if not self.Open then
                self.Root.Visible = false
            end
        end)
    end
end

function Window:SetKeepOnScreen(enabled)
    self.KeepOnScreen = enabled ~= false
    if self.KeepOnScreen then
        self:_clampToScreen()
    end
end

function Window:SetKeybind(keyCode)
    self.Keybind = keyCode
    self._keyChipLabel.Text = keyName(keyCode)
end

function Window:Notify(opts)
    opts = normalize(opts, { Text = "Content", Message = "Content", Image = "Icon" })
    local duration = opts.Duration or 4
    local titleColor = NOTIFY_COLORS[opts.Type] or Theme.Text

    self._notifyOrder = self._notifyOrder + 1
    local outer = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        LayoutOrder = self._notifyOrder,
        Parent = self.NotifyHolder,
    })
    local slide = create("Frame", {
        Position = UDim2.fromOffset(320, 0),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = outer,
    })
    local shadow = create("ImageLabel", {
        Position = UDim2.fromOffset(-20, -20),
        Size = UDim2.new(1, 40, 1, 40),
        BackgroundTransparency = 1,
        Image = Assets.Shadow,
        ImageColor3 = Color3.new(0, 0, 0),
        ImageTransparency = 1,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 0,
        Parent = slide,
    })
    local toast = create("CanvasGroup", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Background,
        BorderSizePixel = 0,
        GroupTransparency = 1,
        Parent = slide,
    })
    corner(toast, UDim.new(0, 10))
    local toastStroke = stroke(toast, Theme.Stroke)
    edgeHighlight(toast)
    glow(toast, UDim2.fromOffset(260, 120), UDim2.new(1, -10, 0, -10), 0.86, 90)

    local inner = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = toast,
    })
    padding(inner, 16, 16, 14, 24)

    local titleOffset = 0
    if opts.Icon then
        glowIcon(inner, opts.Icon, titleColor == Theme.Text and Theme.Accent or titleColor, UDim2.new(0, 0, 0, 8))
        titleOffset = 24
    end
    label({
        Position = UDim2.fromOffset(titleOffset, 0),
        Size = UDim2.new(1, -28 - titleOffset, 0, 16),
        Text = opts.Title or "Notification",
        TextSize = 14,
        TextColor3 = titleColor,
        Parent = inner,
    })
    local closeButton = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 6, 0, -5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundTransparency = 1,
        Text = "×",
        TextColor3 = Theme.Muted,
        TextSize = 22,
        FontFace = Fonts.Bold,
        AutoButtonColor = false,
        Parent = inner,
    })
    closeButton.MouseEnter:Connect(function()
        tween(closeButton, { TextColor3 = Theme.Text }, 0.15)
    end)
    closeButton.MouseLeave:Connect(function()
        tween(closeButton, { TextColor3 = Theme.Muted }, 0.2)
    end)
    if opts.Content then
        label({
            Position = UDim2.fromOffset(titleOffset, 21),
            Size = UDim2.new(1, -titleOffset, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = opts.Content,
            TextSize = 13,
            FontFace = Fonts.Regular,
            TextColor3 = Theme.Muted,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top,
            Parent = inner,
        })
    end

    local track = create("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 16, 1, -8),
        Size = UDim2.new(1, -32, 0, 3),
        BackgroundColor3 = Theme.Surface3,
        BorderSizePixel = 0,
        Parent = toast,
    })
    corner(track, UDim.new(1, 0))
    local progress = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = track,
    })
    corner(progress, UDim.new(1, 0))

    task.defer(function()
        if outer.Parent then
            tween(outer, { Size = UDim2.new(1, 0, 0, toast.AbsoluteSize.Y) }, 0.3, Enum.EasingStyle.Quint)
        end
    end)
    tween(slide, { Position = UDim2.fromOffset(0, 0) }, 0.5, Enum.EasingStyle.Back)
    tween(toast, { GroupTransparency = 0 }, 0.3)
    tween(shadow, { ImageTransparency = 0.6 }, 0.4)
    tween(progress, { Size = UDim2.fromScale(0, 1) }, duration, Enum.EasingStyle.Linear)

    local dismissed = false
    local function dismiss()
        if dismissed then
            return
        end
        dismissed = true
        for index, entry in ipairs(self._toasts) do
            if entry == dismiss then
                table.remove(self._toasts, index)
                break
            end
        end
        tween(slide, { Position = UDim2.fromOffset(320, 0) }, 0.3, Enum.EasingStyle.Quint)
        tween(toast, { GroupTransparency = 1 }, 0.2)
        tween(toastStroke, { Transparency = 1 }, 0.15)
        tween(shadow, { ImageTransparency = 1 }, 0.2)
        task.delay(0.22, function()
            outer.ClipsDescendants = true
            tween(outer, { Size = UDim2.new(1, 0, 0, -4) }, 0.22, Enum.EasingStyle.Quint)
            task.delay(0.24, function()
                outer:Destroy()
            end)
        end)
    end

    task.delay(duration, dismiss)
    closeButton.MouseButton1Click:Connect(dismiss)

    table.insert(self._toasts, dismiss)
    while #self._toasts > self.MaxNotifications do
        local oldest = table.remove(self._toasts, 1)
        oldest()
    end

    return { Dismiss = dismiss }
end

function Window:Destroy()
    if self._destroyed then
        return
    end
    self._destroyed = true
    for index, entry in ipairs(Library.Windows) do
        if entry == self then
            table.remove(Library.Windows, index)
            break
        end
    end
    for _, connection in ipairs(self._connections) do
        connection:Disconnect()
    end
    self._connections = {}
    tween(self.Scale, { Scale = 0.9 }, 0.2)
    tween(self.Body, { GroupTransparency = 1 }, 0.2)
    tween(self.BodyStroke, { Transparency = 1 }, 0.12)
    tween(self.Shadow, { ImageTransparency = 1 }, 0.2)
    task.delay(0.22, function()
        self.Gui:Destroy()
    end)
end

    return Library
end)()

-- ============ RAEZ.CLUB FEATURES ============
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

local GOLD = Color3.fromRGB(255, 196, 60)
local GOLD_LIGHT = Color3.fromRGB(255, 226, 140)
local GOLD_DEEP = Color3.fromRGB(176, 124, 24)

local hasDrawing = Drawing ~= nil and type(Drawing.new) == "function"

local Settings = {
	-- Combat
	SilentAim = false,
	UseFOV = true,
	ShowFOV = true,
	SilentAimFOV = 120,
	WallCheck = true,
	TeamCheck = true,
	AimBody = false,
	Ragebot = false,
	RagebotWallbang = true,
	RagebotTeamCheck = true,
	RagebotFire = true,
	-- Visuals
	ESP = false,
	ESPNames = true,
	ESPChams = true,
	ESPBox = true,
	ESPSkeleton = true,
	ESPTracers = true,
	ESPTeamCheck = true,
	ESPColor = GOLD,
	CameraFOVEnabled = false,
	CameraFOV = 70,
	-- Style
	ChinaHat = false,
	HatColor = GOLD,
	CharacterGlow = false,
	-- Gun
	GunGlow = false,
	GunFastFire = false,
	GunAutoFire = false,
	GunNoSpread = false,
	GunAutoReload = false,
	-- Misc
	InfiniteJump = false,
	Noclip = false,
	InfiniteStamina = false,
	Invisible = false,
	HitboxExpander = false,
	HitboxTeamCheck = true,
	HitboxSize = 1,
	HitboxTransparency = 0.5,
	HitboxShape = "Box",
	-- Kill aura / speed / glow / logs / aim drawings
	KillAura = false,
	KillAuraRange = 25,
	Speed = false,
	SpeedValue = 30,
	GlowIntensity = 100,
	HitLog = false,
	DamageNumbers = false,
	AimLine = true,
	TargetDot = true,
}

local HAT_NAME = "RaezHat"
local HAT_MESH_ID = "rbxassetid://1033714"
local HAT_SCALE = Vector3.new(1.7, 1.1, 1.7)

-- Shared state
local currentAimPart = nil
local currentAimPlayer = nil
local insideInternalRaycast = false

-- ============ TARGETING ============
local function isEnemy(plr, teamCheck)
	if plr == LocalPlayer then return false end
	if teamCheck and plr.Team and LocalPlayer.Team and plr.Team == LocalPlayer.Team then
		return false
	end
	return true
end

local function getAimPart(char, body)
	if body then
		return char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
	end
	return char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end

local function isVisible(origin, part, targetChar)
	local prev = insideInternalRaycast
	insideInternalRaycast = true
	local ok, visible = pcall(function()
		local ignore = { targetChar }
		if LocalPlayer.Character then table.insert(ignore, LocalPlayer.Character) end
		if Workspace.CurrentCamera then table.insert(ignore, Workspace.CurrentCamera) end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.CollisionGroup = "ClientBullet"
		params.IgnoreWater = true

		local from = origin
		local to = part.Position
		for _ = 1, 5 do
			params.FilterDescendantsInstances = ignore
			local dir = to - from
			if dir.Magnitude < 0.01 then return true end
			local hit = Workspace:Raycast(from, dir, params)
			if not hit then return true end
			local inst = hit.Instance
			if inst.Transparency >= 0.9 or not inst.CanCollide then
				table.insert(ignore, inst)
				from = hit.Position + dir.Unit * 0.05
			else
				return false
			end
		end
		return false
	end)
	insideInternalRaycast = prev
	return (ok and visible) or false
end

-- useFOV: screen-radius limit (silent aim). Otherwise nearest in world (ragebot).
local local function pickTarget(useFOV, radius, wallCheck, teamCheck, body, maxRange)
	local cam = Workspace.CurrentCamera
	local myChar = LocalPlayer.Character
	if not cam or not myChar then return nil, nil end

	local myHead = myChar:FindFirstChild("Head")
	local origin = myHead and myHead.Position or cam.CFrame.Position
	local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)

	local bestPart, bestPlr, bestDist = nil, nil, useFOV and radius or math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if isEnemy(plr, teamCheck) then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local part = char and getAimPart(char, body)
			if hum and hum.Health > 0 and part and not char:FindFirstChildOfClass("ForceField") then
				local d
				if useFOV then
					local sp, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen and sp.Z > 0 then
						d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
					end
				else
					d = (part.Position - origin).Magnitude
				end
				if d and maxRange and (part.Position - origin).Magnitude > maxRange then d = nil end
				if d and d < bestDist and (not wallCheck or isVisible(origin, part, char)) then
					bestDist = d
					bestPart = part
					bestPlr = plr
				end
			end
		end
	end
	return bestPart, bestPlr
end

local function getEquippedGun(char)
	if not char then return nil end
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") and child:GetAttribute("ToolType") == "Gun" then
			return child
		end
	end
	return nil
end

-- ============ GUN REMOTES ============
local shootRemote = nil
local function getShootRemote()
	if shootRemote and shootRemote.Parent then return shootRemote end
	local folder = ReplicatedStorage:FindFirstChild("GunRemotes")
	shootRemote = folder and folder:FindFirstChild("ShootEvent") or nil
	return shootRemote
end

local funcReloadRemote = nil
local function getFuncReload()
	if funcReloadRemote and funcReloadRemote.Parent then return funcReloadRemote end
	local folder = ReplicatedStorage:FindFirstChild("GunRemotes")
	funcReloadRemote = folder and folder:FindFirstChild("FuncReload") or nil
	return funcReloadRemote
end

-- ============ SILENT AIM / RAGEBOT HOOK (StarCrow method) ============
if hookmetamethod and newcclosure and getnamecallmethod then
	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
		local method = getnamecallmethod()
		local callerIsExecutor = checkcaller and checkcaller()

		local target = currentAimPart
		if callerIsExecutor or insideInternalRaycast or not target or not target.Parent then
			return oldNamecall(self, ...)
		end

		if method == "Raycast" and self == Workspace then
			local origin, dir, params = ...
			if typeof(origin) == "Vector3" and typeof(dir) == "Vector3"
				and typeof(params) == "RaycastParams" and params.CollisionGroup == "ClientBullet" then
				local offset = target.Position - origin
				if offset.Magnitude > 0.01 then
					return oldNamecall(self, origin, offset.Unit * dir.Magnitude, params)
				end
			end
		elseif method == "FireServer" and self == getShootRemote() then
			local args = table.pack(...)
			local bullets = args[1]
			if type(bullets) == "table" then
				for i = 1, #bullets do
					if type(bullets[i]) == "table" then
						bullets[i][2] = target.Position
						bullets[i][3] = target
					end
				end
			end
			return oldNamecall(self, table.unpack(args, 1, args.n))
		end

		return oldNamecall(self, ...)
	end))
end

-- ============ FOV RING (gold, no glow) ============
local fovGui = Instance.new("ScreenGui")
fovGui.Name = "RaezFOV"
fovGui.IgnoreGuiInset = true
fovGui.ResetOnSpawn = false
fovGui.DisplayOrder = 9999
pcall(function() fovGui.Parent = CoreGui end)
if not fovGui.Parent then fovGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local fovRing = Instance.new("Frame")
fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
fovRing.Position = UDim2.fromScale(0.5, 0.5)
fovRing.BackgroundTransparency = 1
fovRing.BorderSizePixel = 0
fovRing.Visible = false
fovRing.Parent = fovGui
Instance.new("UICorner", fovRing).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke", fovRing)
fovStroke.Color = GOLD
fovStroke.Thickness = 1

-- ============ CHINA HAT ============
local function removeHat(character)
	local old = character and character:FindFirstChild(HAT_NAME)
	if old then old:Destroy() end
end

local function createHat(character)
	removeHat(character)
	if not Settings.ChinaHat or not character then return end

	local head = character:WaitForChild("Head", 5)
	if not head then return end

	local cone = Instance.new("Part")
	cone.Name = HAT_NAME
	cone.Size = Vector3.new(1, 1, 1)
	cone.Material = Enum.Material.Neon
	cone.Color = Settings.HatColor
	cone.Transparency = 0.15
	cone.Anchored = false
	cone.CanCollide = false
	cone.CanQuery = false
	cone.CanTouch = false
	cone.Massless = true
	cone.CastShadow = false
	cone.CFrame = head.CFrame * CFrame.new(0, 0.9, 0)

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = HAT_MESH_ID
	mesh.Scale = HAT_SCALE
	mesh.Parent = cone

	local light = Instance.new("PointLight")
	light.Color = Settings.HatColor
	light.Brightness = 1.5
	light.Range = 10
	light.Shadows = false
	light.Parent = cone

	cone.Parent = character

	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = cone
	weld.C0 = CFrame.new(0, 0.9, 0)
	weld.Parent = cone
end

local function recolorHat()
	local char = LocalPlayer.Character
	local hat = char and char:FindFirstChild(HAT_NAME)
	if hat then
		hat.Color = Settings.HatColor
		local light = hat:FindFirstChildOfClass("PointLight")
		if light then light.Color = Settings.HatColor end
	end
end

-- ============ CHARACTER GLOW ============
local CHAR_GLOW = "RaezCharGlow"

local function refreshCharacterGlow()
	local char = LocalPlayer.Character
	if not char then return end
	local hl = char:FindFirstChild(CHAR_GLOW)
	local root = char:FindFirstChild("HumanoidRootPart")
	local light = root and root:FindFirstChild("RaezCharLight")
	if not Settings.CharacterGlow then
		if hl then hl:Destroy() end
		if light then light:Destroy() end
		return
	end
	local k = math.clamp(Settings.GlowIntensity / 100, 0, 1)
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = CHAR_GLOW
		hl.Parent = char
	end
	hl.FillColor = GOLD
	hl.OutlineColor = GOLD_LIGHT
	hl.FillTransparency = 1 - k
	hl.OutlineTransparency = 1 - k
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	if root then
		if not light then
			light = Instance.new("PointLight")
			light.Name = "RaezCharLight"
			light.Parent = root
		end
		light.Color = GOLD
		light.Brightness = 8 * k
		light.Range = 6 + 12 * k
		light.Shadows = false
	end
end

-- ============ GUN GLOW + GUN MODS ============
local GUN_GLOW = "RaezGunGlow"

local function stripGunGlow(container, keep)
	if not container then return end
	for _, tool in ipairs(container:GetChildren()) do
		if tool:IsA("Tool") and tool ~= keep then
			for _, part in ipairs(tool:GetChildren()) do
				if part:IsA("BasePart") then
					local hl = part:FindFirstChild(GUN_GLOW)
					if hl then hl:Destroy() end
				end
			end
			local handle = tool:FindFirstChild("Handle")
			local light = handle and handle:FindFirstChild(GUN_GLOW)
			if light then light:Destroy() end
		end
	end
end

local function refreshGunGlow()
	local char = LocalPlayer.Character
	local gun = Settings.GunGlow and getEquippedGun(char) or nil
	stripGunGlow(char, gun)
	stripGunGlow(LocalPlayer:FindFirstChildOfClass("Backpack"), gun)
	if not gun then return end

	local count = 0
	for _, part in ipairs(gun:GetChildren()) do
		if part:IsA("BasePart") then
			count = count + 1
			if count > 30 then break end
			local hl = part:FindFirstChild(GUN_GLOW)
			if not hl then
				hl = Instance.new("Highlight")
				hl.Name = GUN_GLOW
				hl.Parent = part
			end
			hl.FillColor = GOLD
			hl.OutlineColor = GOLD_LIGHT
			hl.FillTransparency = 0.6
			hl.OutlineTransparency = 0.1
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		end
	end

	local handle = gun:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		local light = handle:FindFirstChild(GUN_GLOW)
		if not light then
			light = Instance.new("PointLight")
			light.Name = GUN_GLOW
			light.Range = 8
			light.Parent = handle
		end
		light.Color = GOLD
		light.Brightness = 1
	end
end

-- Gun mod attributes (same names as the hubs). Originals are saved on first sight and restored when a mod is off.
local originalGunAttrs = setmetatable({}, { __mode = "k" })

local function applyGunMods(tool)
	if not (tool:IsA("Tool") and tool:GetAttribute("ToolType") == "Gun") then return end
	local orig = originalGunAttrs[tool]
	if not orig then
		orig = {
			FireRate = tool:GetAttribute("FireRate"),
			AutoFire = tool:GetAttribute("AutoFire"),
			SpreadRadius = tool:GetAttribute("SpreadRadius"),
		}
		originalGunAttrs[tool] = orig
	end
	if orig.FireRate ~= nil then
		tool:SetAttribute("FireRate", Settings.GunFastFire and 0 or orig.FireRate)
	end
	if orig.AutoFire ~= nil then
		tool:SetAttribute("AutoFire", Settings.GunAutoFire and true or orig.AutoFire)
	end
	if orig.SpreadRadius ~= nil then
		tool:SetAttribute("SpreadRadius", Settings.GunNoSpread and 0 or orig.SpreadRadius)
	end
end

local function applyAllGunMods()
	local char = LocalPlayer.Character
	if char then
		for _, child in ipairs(char:GetChildren()) do applyGunMods(child) end
	end
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do applyGunMods(child) end
	end
end

local lastReloadAttempt = 0
local function tryAutoReload()
	if not Settings.GunAutoReload then return end
	local gun = getEquippedGun(LocalPlayer.Character)
	if not gun then return end
	local cur = gun:GetAttribute("CurrentAmmo")
	local stored = gun:GetAttribute("StoredAmmo") or 0
	local session = gun:GetAttribute("Local_ReloadSession") or 0
	if cur == nil or cur > 0 or stored <= 0 or session > 0 then return end
	if tick() - lastReloadAttempt < 1 then return end
	lastReloadAttempt = tick()
	local remote = getFuncReload()
	if remote then
		task.spawn(function()
			pcall(function() remote:InvokeServer() end)
		end)
	end
end

-- ============ ESP: chams + name tag (Instances) ============
local ESP_HL = "RaezESP"
local ESP_TAG = "RaezESPTag"

local function clearESPInstances(char)
	if not char then return end
	local hl = char:FindFirstChild(ESP_HL)
	if hl then hl:Destroy() end
	local head = char:FindFirstChild("Head")
	local tag = head and head:FindFirstChild(ESP_TAG)
	if tag then tag:Destroy() end
end

local function ensureESPInstances(plr, char)
	local color = Settings.ESPColor
	local isTarget = (plr == currentAimPlayer)

	if Settings.ESPChams then
		local hl = char:FindFirstChild(ESP_HL)
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = ESP_HL
			hl.Parent = char
		end
		hl.FillColor = color
		hl.OutlineColor = color
		hl.FillTransparency = isTarget and 0.45 or 0.7
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	else
		local hl = char:FindFirstChild(ESP_HL)
		if hl then hl:Destroy() end
	end

	local head = char:FindFirstChild("Head")
	if not head then return end
	local tag = head:FindFirstChild(ESP_TAG)
	if not Settings.ESPNames then
		if tag then tag:Destroy() end
		return
	end
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = ESP_TAG
		tag.Adornee = head
		tag.Size = UDim2.fromOffset(200, 36)
		tag.StudsOffset = Vector3.new(0, 2.2, 0)
		tag.AlwaysOnTop = true
		tag.Parent = head

		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.TextStrokeTransparency = 0.5
		label.TextColor3 = GOLD_LIGHT
		label.Parent = tag

		local grad = Instance.new("UIGradient")
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, GOLD_LIGHT),
			ColorSequenceKeypoint.new(1, GOLD_DEEP),
		})
		grad.Rotation = 90
		grad.Parent = label
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local dist = myRoot and math.floor((myRoot.Position - head.Position).Magnitude) or 0
	local weapon = "none"
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") then weapon = c.Name break end
	end
	local hp = hum and math.floor(hum.Health) or 0
	tag.Label.Text = plr.Name .. "\n" .. hp .. " HP | " .. dist .. "st | " .. weapon
end

local function refreshESPInstances()
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char and plr ~= LocalPlayer then
			if Settings.ESP and isEnemy(plr, Settings.ESPTeamCheck) then
				ensureESPInstances(plr, char)
			else
				clearESPInstances(char)
			end
		end
	end
end

-- ============ ESP: box, skeleton, tracers (Drawing, gold) ============
local R15_BONES = {
	{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}
local R6_BONES = {
	{"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"},
	{"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

local espDraw = {}

local function newLine()
	local l = Drawing.new("Line")
	l.Visible = false
	l.Thickness = 1.5
	l.Transparency = 1
	l.Color = GOLD
	return l
end

local function getDraw(plr)
	local d = espDraw[plr]
	if not d then
		d = { box = {}, tracer = newLine(), bones = {} }
		for i = 1, 4 do d.box[i] = newLine() end
		espDraw[plr] = d
	end
	return d
end

local function hideDraw(d)
	for _, l in ipairs(d.box) do l.Visible = false end
	d.tracer.Visible = false
	for _, l in ipairs(d.bones) do l.Visible = false end
end

local function setLine(l, a, b, color)
	l.From = a
	l.To = b
	l.Color = color
	l.Visible = true
end

local function destroyDraw(plr)
	local d = espDraw[plr]
	if not d then return end
	for _, l in ipairs(d.box) do l:Remove() end
	d.tracer:Remove()
	for _, l in ipairs(d.bones) do l:Remove() end
	espDraw[plr] = nil
end

Players.PlayerRemoving:Connect(destroyDraw)

local function updateESPDrawings()
	if not hasDrawing then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vs = cam.ViewportSize
	local color = Settings.ESPColor

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local active = Settings.ESP and root and hum and hum.Health > 0 and isEnemy(plr, Settings.ESPTeamCheck)

			if not active then
				local d = espDraw[plr]
				if d then hideDraw(d) end
			else
				local d = getDraw(plr)

				-- Box
				if Settings.ESPBox then
					local cf, size = char:GetBoundingBox()
					local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
					local any = false
					for _, sx in ipairs({ -1, 1 }) do
						for _, sy in ipairs({ -1, 1 }) do
							for _, sz in ipairs({ -1, 1 }) do
								local corner = cf * Vector3.new(sx * size.X / 2, sy * size.Y / 2, sz * size.Z / 2)
								local sp, on = cam:WorldToViewportPoint(corner)
								if on and sp.Z > 0 then
									any = true
									minX = math.min(minX, sp.X)
									minY = math.min(minY, sp.Y)
									maxX = math.max(maxX, sp.X)
									maxY = math.max(maxY, sp.Y)
								end
							end
						end
					end
					if any then
						local tl = Vector2.new(minX, minY)
						local tr = Vector2.new(maxX, minY)
						local bl = Vector2.new(minX, maxY)
						local br = Vector2.new(maxX, maxY)
						setLine(d.box[1], tl, tr, color)
						setLine(d.box[2], tr, br, color)
						setLine(d.box[3], br, bl, color)
						setLine(d.box[4], bl, tl, color)
					else
						for _, l in ipairs(d.box) do l.Visible = false end
					end
				else
					for _, l in ipairs(d.box) do l.Visible = false end
				end

				-- Tracer (bottom centre to root)
				local rp, ron = cam:WorldToViewportPoint(root.Position)
				if Settings.ESPTracers and ron and rp.Z > 0 then
					setLine(d.tracer, Vector2.new(vs.X / 2, vs.Y), Vector2.new(rp.X, rp.Y), color)
				else
					d.tracer.Visible = false
				end

				-- Skeleton
				local bones = Settings.ESPSkeleton and (char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES) or nil
				if bones then
					while #d.bones < #bones do
						table.insert(d.bones, newLine())
					end
					for i, pair in ipairs(bones) do
						local a = char:FindFirstChild(pair[1])
						local b = char:FindFirstChild(pair[2])
						local line = d.bones[i]
						if a and b then
							local pa, oa = cam:WorldToViewportPoint(a.Position)
							local pb, ob = cam:WorldToViewportPoint(b.Position)
							if oa and ob and pa.Z > 0 and pb.Z > 0 then
								setLine(line, Vector2.new(pa.X, pa.Y), Vector2.new(pb.X, pb.Y), color)
							else
								line.Visible = false
							end
						else
							line.Visible = false
						end
					end
					for i = #bones + 1, #d.bones do
						d.bones[i].Visible = false
					end
				else
					for _, l in ipairs(d.bones) do l.Visible = false end
				end
			end
		end
	end
end

-- ============ NOCLIP ============
local noclipChanged = setmetatable({}, { __mode = "k" })
RunService.Stepped:Connect(function()
	local char = LocalPlayer.Character
	if Settings.Noclip and char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				part.CanCollide = false
				noclipChanged[part] = true
			end
		end
	elseif next(noclipChanged) ~= nil then
		for part in pairs(noclipChanged) do
			if part.Parent then part.CanCollide = true end
		end
		table.clear(noclipChanged)
	end
end)

-- ============ HITBOX EXPANDER (Precision Hub logic) ============
local hitboxModified = setmetatable({}, { __mode = "k" })

local function resetHitbox(hrp)
	if not hrp or not hrp.Parent then return end
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.Material = Enum.Material.Plastic
	hrp.Shape = Enum.PartType.Block
end

local function applyHitbox(plr)
	local char = plr.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local seated = hum ~= nil and (hum.Sit or hum.SeatPart ~= nil)
	local sameTeam = Settings.HitboxTeamCheck and LocalPlayer.Team ~= nil and plr.Team == LocalPlayer.Team
	if seated or sameTeam then
		if hitboxModified[hrp] then
			resetHitbox(hrp)
			hitboxModified[hrp] = nil
		end
		return
	end
	local size = Settings.HitboxSize
	hrp.Size = Vector3.new(size, size, size)
	hrp.Transparency = Settings.HitboxTransparency
	hrp.CanCollide = false
	hrp.Material = Enum.Material.ForceField
	hrp.Shape = (Settings.HitboxShape == "Ball") and Enum.PartType.Ball or Enum.PartType.Block
	hitboxModified[hrp] = true
end

-- ============ CAMERA FOV ============
local defaultCameraFOV = nil
RunService.RenderStepped:Connect(function()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if not defaultCameraFOV then defaultCameraFOV = cam.FieldOfView end
	if Settings.CameraFOVEnabled then
		cam.FieldOfView = Settings.CameraFOV
	else
		cam.FieldOfView = defaultCameraFOV
	end
end)

-- ============ INVISIBLE (Precision Hub, method by A2Flacko) ============
local invisRealCF = nil
local invisTrack = nil
local invisRenderKey = "RaezInvisibleRender"
local invisOrigTransparency = {}
local invisOrigCanCollide = {}

local function loadInvisibleAnimation(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return nil end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local animation = Instance.new("Animation")
	animation.AnimationId = isR15 and "rbxassetid://18665825805" or "rbxassetid://215384594"
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action4
	track:Play(0, 0.001, 0)
	animation:Destroy()
	task.delay(0, function()
		track.TimePosition = isR15 and 1.95 or 0.4
	end)
	return track
end

local function stopInvisible()
	pcall(function() RunService:UnbindFromRenderStep(invisRenderKey) end)
	if invisTrack then
		invisTrack:Stop()
		invisTrack:Destroy()
		invisTrack = nil
	end
	local character = LocalPlayer.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if rootPart and invisRealCF then
		rootPart.CFrame = invisRealCF
		local v = rootPart.AssemblyLinearVelocity
		rootPart.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
	end
	invisRealCF = nil
	if character then
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") and part ~= rootPart then
				if invisOrigTransparency[part] ~= nil then
					part.Transparency = invisOrigTransparency[part]
				end
				if invisOrigCanCollide[part] ~= nil then
					part.CanCollide = invisOrigCanCollide[part]
				end
			end
		end
		if rootPart then rootPart.Transparency = 1 end
	end
	table.clear(invisOrigTransparency)
	table.clear(invisOrigCanCollide)
end

local function startInvisible()
	local character = LocalPlayer.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then return end

	invisTrack = loadInvisibleAnimation(character)
	invisRealCF = nil
	table.clear(invisOrigTransparency)
	table.clear(invisOrigCanCollide)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and part ~= rootPart then
			invisOrigTransparency[part] = part.Transparency
			invisOrigCanCollide[part] = part.CanCollide
			part.Transparency = 0.5
			part.CanCollide = false
		end
	end
	rootPart.Transparency = 1

	pcall(function() RunService:UnbindFromRenderStep(invisRenderKey) end)
	RunService:BindToRenderStep(invisRenderKey, Enum.RenderPriority.Camera.Value - 1, function()
		if Settings.Invisible and invisRealCF and rootPart.Parent then
			rootPart.CFrame = invisRealCF
			if invisTrack then invisTrack:AdjustWeight(0.001) end
		end
	end)
end

RunService.Heartbeat:Connect(function()
	if not Settings.Invisible then return end
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart then return end

	-- Moving: give control back to the game (no pinning, no drop) so movement works.
	if humanoid.MoveDirection.Magnitude > 0.05 then
		if invisRealCF then
			rootPart.CFrame = invisRealCF
			invisRealCF = nil
		end
		return
	end

	local isR15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local dropOffset = humanoid.HipHeight + (rootPart.Size.Y / 2) - 1
	invisRealCF = rootPart.CFrame
	rootPart.CFrame = (rootPart.CFrame - Vector3.new(0, dropOffset, 0)) * CFrame.Angles(math.rad(isR15 and 180 or 90), 0, 0)
	local v = rootPart.AssemblyLinearVelocity
	rootPart.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
	if invisTrack then invisTrack:AdjustWeight(100) end
end)

LocalPlayer.CharacterAdded:Connect(function()
	if Settings.Invisible then
		task.wait(0.5)
		startInvisible()
	end
end)

-- ============ INFINITE JUMP ============
UserInputService.JumpRequest:Connect(function()
	if not Settings.InfiniteJump then return end
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- ============ INFINITE STAMINA (disables the AntiJump script, as in Precision Hub) ============
RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	local antiJump = char and char:FindFirstChild("AntiJump")
	if antiJump then antiJump.Disabled = Settings.InfiniteStamina end
end)

-- ============ MAIN HEARTBEAT: target selection, hitboxes, FOV ring ============
RunService.Heartbeat:Connect(function()
	local ok, part, plr = pcall(function()
		if Settings.KillAura then
			return pickTarget(false, 0, true, Settings.RagebotTeamCheck, false, Settings.KillAuraRange)
		elseif Settings.Ragebot then
			return pickTarget(false, 0, not Settings.RagebotWallbang, Settings.RagebotTeamCheck, false)
		elseif Settings.SilentAim then
			return pickTarget(Settings.UseFOV, Settings.SilentAimFOV, Settings.WallCheck, Settings.TeamCheck, Settings.AimBody)
		end
		return nil, nil
	end)
	if ok then
		currentAimPart = part
		currentAimPlayer = plr
	else
		currentAimPart = nil
		currentAimPlayer = nil
	end

	local showRing = Settings.SilentAim and Settings.ShowFOV and Settings.UseFOV
	fovRing.Visible = showRing
	if showRing then
		local r = Settings.SilentAimFOV
		fovRing.Size = UDim2.fromOffset(r * 2, r * 2)
	end

	if not Settings.HitboxExpander then
		for hrp in pairs(hitboxModified) do resetHitbox(hrp) end
		table.clear(hitboxModified)
	else
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer and p.Character then pcall(applyHitbox, p) end
		end
	end
end)

-- ============ AUTO FIRE (Ragebot / Kill Aura) ============
-- Clicks at most once per gun fire rate, only with a live target, and never while Invisible.
local lastAutoShot = 0
task.spawn(function()
	while true do
		local gun = getEquippedGun(LocalPlayer.Character)
		local wantFire = (Settings.Ragebot or Settings.KillAura) and Settings.RagebotFire
		if wantFire and currentAimPart and gun and mouse1click and not Settings.Invisible then
			local rate = Settings.GunFastFire and 0.05 or math.max(0.05, gun:GetAttribute("FireRate") or 0.1)
			if tick() - lastAutoShot >= rate then
				lastAutoShot = tick()
				pcall(mouse1click)
			end
		end
		task.wait(0.02)
	end
end)

-- ============ MAINTENANCE LOOP ============
task.spawn(function()
	while true do
		pcall(refreshESPInstances)
		pcall(refreshCharacterGlow)
		pcall(refreshGunGlow)
		pcall(applyAllGunMods)
		pcall(tryAutoReload)
		task.wait(0.25)
	end
end)

-- ============ SPEED + MOVEMENT WATCHDOG ============
-- Nothing in this script sets PlatformStand, so a lingering true is a stuck lock: clear it.
local speedApplied = false
RunService.Heartbeat:Connect(function()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if hum.PlatformStand then hum.PlatformStand = false end
	if Settings.Speed then
		hum.WalkSpeed = Settings.SpeedValue
		speedApplied = true
	elseif speedApplied then
		hum.WalkSpeed = 16
		speedApplied = false
	end
end)

-- ============ HIT LOG + DAMAGE NUMBERS ============
-- Logs any health drop on enemies. It cannot tell who dealt the damage or which body part was hit.
local hitGui = Instance.new("ScreenGui")
hitGui.Name = "RaezHitLog"
hitGui.IgnoreGuiInset = true
hitGui.ResetOnSpawn = false
hitGui.DisplayOrder = 9998
pcall(function() hitGui.Parent = CoreGui end)
if not hitGui.Parent then hitGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local hitList = Instance.new("Frame")
hitList.Name = "List"
hitList.Position = UDim2.fromOffset(12, 12)
hitList.Size = UDim2.fromOffset(340, 200)
hitList.BackgroundTransparency = 1
hitList.Parent = hitGui
local hitLayout = Instance.new("UIListLayout")
hitLayout.Padding = UDim.new(0, 2)
hitLayout.SortOrder = Enum.SortOrder.LayoutOrder
hitLayout.Parent = hitList

local hitOrder = 0
local function logHit(text)
	if not Settings.HitLog then return end
	hitOrder = hitOrder + 1
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, 0, 0, 16)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = GOLD_LIGHT
	lbl.TextStrokeTransparency = 0.5
	lbl.Text = text
	lbl.LayoutOrder = hitOrder
	lbl.Parent = hitList
	task.delay(4, function()
		if lbl.Parent then lbl:Destroy() end
	end)
	local labels = {}
	for _, c in ipairs(hitList:GetChildren()) do
		if c:IsA("TextLabel") then table.insert(labels, c) end
	end
	while #labels > 6 do
		local old = table.remove(labels, 1)
		old:Destroy()
	end
end

local function floatDamage(char, amount)
	if not Settings.DamageNumbers then return end
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	local bb = Instance.new("BillboardGui")
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(80, 30)
	bb.StudsOffset = Vector3.new(0, 2, 0)
	bb.AlwaysOnTop = true
	bb.Parent = head
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextSize = 16
	t.TextColor3 = GOLD
	t.TextStrokeTransparency = 0.4
	t.Text = "-" .. tostring(amount)
	t.Parent = bb
	task.spawn(function()
		for i = 1, 20 do
			bb.StudsOffset = Vector3.new(0, 2 + i * 0.08, 0)
			t.TextTransparency = i / 20
			task.wait(0.03)
		end
		bb:Destroy()
	end)
end

local lastHealth = setmetatable({}, { __mode = "k" })
local watchedHum = setmetatable({}, { __mode = "k" })

local function watchHumanoid(plr, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum or watchedHum[hum] then return end
	watchedHum[hum] = true
	lastHealth[hum] = hum.Health
	hum.HealthChanged:Connect(function(new)
		local old = lastHealth[hum] or new
		lastHealth[hum] = new
		if new < old and plr ~= LocalPlayer then
			local dmg = math.floor(old - new + 0.5)
			logHit("Hit " .. plr.Name .. " for " .. dmg)
			floatDamage(char, dmg)
		end
	end)
end

local function watchPlayer(plr)
	if plr.Character then task.spawn(watchHumanoid, plr, plr.Character) end
	plr.CharacterAdded:Connect(function(c) task.spawn(watchHumanoid, plr, c) end)
end
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
Players.PlayerAdded:Connect(watchPlayer)

-- ============ AIM LINE + TARGET DOT (Drawing) ============
local aimLine = nil
local targetDot = nil

local function updateAimDrawings()
	if not hasDrawing then return end
	if not aimLine then
		aimLine = Drawing.new("Line")
		aimLine.Thickness = 1
		aimLine.Transparency = 1
		aimLine.Color = GOLD
		aimLine.Visible = false
	end
	if not targetDot then
		targetDot = Drawing.new("Circle")
		targetDot.Thickness = 1.5
		targetDot.NumSides = 24
		targetDot.Radius = 5
		targetDot.Filled = false
		targetDot.Color = GOLD
		targetDot.Visible = false
	end
	local cam = Workspace.CurrentCamera
	local part = currentAimPart
	local live = cam and part and part.Parent and (Settings.SilentAim or Settings.Ragebot or Settings.KillAura)
	local sp, on = nil, false
	if live then sp, on = cam:WorldToViewportPoint(part.Position) end
	if not (live and on and sp.Z > 0) then
		aimLine.Visible = false
		targetDot.Visible = false
		return
	end
	local vs = cam.ViewportSize
	if Settings.AimLine then
		aimLine.From = Vector2.new(vs.X / 2, vs.Y / 2)
		aimLine.To = Vector2.new(sp.X, sp.Y)
		aimLine.Visible = true
	else
		aimLine.Visible = false
	end
	targetDot.Position = Vector2.new(sp.X, sp.Y)
	targetDot.Visible = Settings.TargetDot
end

-- Drawing ESP updates every frame (lightweight line updates)
RunService.RenderStepped:Connect(function()
	pcall(updateESPDrawings)
	pcall(updateAimDrawings)
end)

LocalPlayer.CharacterAdded:Connect(function(char)
	if Settings.ChinaHat then
		task.spawn(createHat, char)
	end
end)
if LocalPlayer.Character and Settings.ChinaHat then
	task.spawn(createHat, LocalPlayer.Character)
end

-- ============ UI (Airflow example API) ============
local Airflow = Library

-- Premium gold/rose-gold accent for the interface
Airflow.Theme.Accent = ROSE
Airflow.Theme.AccentDark = Color3.fromRGB(50, 28, 28)
Airflow.Theme.StrokeHover = ROSE

-- Clearer font (needs writefile/getcustomasset; falls back to the default font otherwise)
pcall(function() Airflow:LoadFont({ Name = "ValleySans" }) end)

local Window = Airflow:CreateWindow({
	Name = "Raez.Club",
	LoadingSubtitle = "raez.club",
	ToggleUIKeybind = "RightControl",
	OpenButton = { Title = "Raez" },
	ConfigurationSaving = { Enabled = true, FolderName = "RaezClub", FileName = "default" },
})

-- Combat
local Combat = Window:CreateTab({ Name = "Combat", Icon = "crosshair" })
Combat:CreateSection("Silent Aim")
Combat:CreateToggle({ Name = "Silent Aim", CurrentValue = false, Flag = "rz_silent", Callback = function(v) Settings.SilentAim = v end })
Combat:CreateToggle({ Name = "Use FOV", CurrentValue = true, Flag = "rz_usefov", Callback = function(v) Settings.UseFOV = v end })
Combat:CreateToggle({ Name = "Show FOV Ring", CurrentValue = true, Flag = "rz_showfov", Callback = function(v) Settings.ShowFOV = v end })
Combat:CreateSlider({ Name = "FOV Radius", Range = { 20, 400 }, Increment = 1, Suffix = "px", CurrentValue = 120, Flag = "rz_fovr", Callback = function(v) Settings.SilentAimFOV = v end })
Combat:CreateToggle({ Name = "Wall Check", CurrentValue = true, Flag = "rz_wall", Callback = function(v) Settings.WallCheck = v end })
Combat:CreateToggle({ Name = "Team Check", CurrentValue = true, Flag = "rz_team", Callback = function(v) Settings.TeamCheck = v end })
Combat:CreateToggle({ Name = "Aim Body", CurrentValue = false, Flag = "rz_body", Callback = function(v) Settings.AimBody = v end })

Combat:CreateSection("Ragebot")
Combat:CreateToggle({ Name = "Ragebot", CurrentValue = false, Flag = "rz_rage", Callback = function(v) Settings.Ragebot = v end })
Combat:CreateToggle({ Name = "Auto Fire", CurrentValue = true, Flag = "rz_ragefire", Callback = function(v) Settings.RagebotFire = v end })
Combat:CreateToggle({ Name = "Wallbang (ignore walls)", CurrentValue = true, Flag = "rz_ragewall", Callback = function(v) Settings.RagebotWallbang = v end })
Combat:CreateToggle({ Name = "Team Check", CurrentValue = true, Flag = "rz_ragteam", Callback = function(v) Settings.RagebotTeamCheck = v end })

Combat:CreateSection("Kill Aura")
Combat:CreateToggle({ Name = "Kill Aura", CurrentValue = false, Flag = "rz_killaura", Callback = function(v) Settings.KillAura = v end })
Combat:CreateSlider({ Name = "Range", Range = { 5, 100 }, Increment = 1, Suffix = "st", CurrentValue = 25, Flag = "rz_karange", Callback = function(v) Settings.KillAuraRange = v end })

Combat:CreateSection("Hitbox Expander")
Combat:CreateToggle({ Name = "Hitbox Expander", CurrentValue = false, Flag = "rz_hitbox", Callback = function(v) Settings.HitboxExpander = v end })
Combat:CreateToggle({ Name = "Hitbox Team Check", CurrentValue = true, Flag = "rz_hitteam", Callback = function(v) Settings.HitboxTeamCheck = v end })
Combat:CreateSlider({ Name = "Hitbox Size", Range = { 1, 20 }, Increment = 1, CurrentValue = 1, Flag = "rz_hitsize", Callback = function(v) Settings.HitboxSize = v end })
Combat:CreateSlider({ Name = "Hitbox Transparency", Range = { 0, 1 }, Increment = 0.05, CurrentValue = 0.5, Flag = "rz_hittr", Callback = function(v) Settings.HitboxTransparency = v end })
Combat:CreateToggle({ Name = "Ball Shape", CurrentValue = false, Flag = "rz_hitball", Callback = function(v) Settings.HitboxShape = v and "Ball" or "Box" end })

-- Visuals
local Visuals = Window:CreateTab({ Name = "Visuals", Icon = "eye" })
Visuals:CreateSection("Player ESP")
Visuals:CreateToggle({ Name = "ESP", CurrentValue = false, Flag = "rz_esp", Callback = function(v) Settings.ESP = v end })
Visuals:CreateColorPicker({ Name = "ESP Color", Color = GOLD, Flag = "rz_espcolor", Callback = function(c) Settings.ESPColor = c end })
Visuals:CreateToggle({ Name = "Chams (glow highlight)", CurrentValue = true, Flag = "rz_chams", Callback = function(v) Settings.ESPChams = v end })
Visuals:CreateToggle({ Name = "Name / HP / Dist / Weapon", CurrentValue = true, Flag = "rz_names", Callback = function(v) Settings.ESPNames = v end })
Visuals:CreateToggle({ Name = "Box", CurrentValue = true, Flag = "rz_box", Callback = function(v) Settings.ESPBox = v end })
Visuals:CreateToggle({ Name = "Skeleton", CurrentValue = true, Flag = "rz_skel", Callback = function(v) Settings.ESPSkeleton = v end })
Visuals:CreateToggle({ Name = "Tracers", CurrentValue = true, Flag = "rz_tracers", Callback = function(v) Settings.ESPTracers = v end })
Visuals:CreateToggle({ Name = "ESP Team Check", CurrentValue = true, Flag = "rz_espteam", Callback = function(v) Settings.ESPTeamCheck = v end })

Visuals:CreateSection("Aim Visuals")
Visuals:CreateToggle({ Name = "Aim Line", CurrentValue = true, Flag = "rz_aimline", Callback = function(v) Settings.AimLine = v end })
Visuals:CreateToggle({ Name = "Target Dot", CurrentValue = true, Flag = "rz_targetdot", Callback = function(v) Settings.TargetDot = v end })

Visuals:CreateSection("Logs")
Visuals:CreateToggle({ Name = "Hit Log", CurrentValue = false, Flag = "rz_hitlog", Callback = function(v) Settings.HitLog = v end })
Visuals:CreateToggle({ Name = "Damage Numbers", CurrentValue = false, Flag = "rz_dmgnum", Callback = function(v) Settings.DamageNumbers = v end })

Visuals:CreateSection("Camera")
Visuals:CreateToggle({ Name = "Camera FOV", CurrentValue = false, Flag = "rz_camfov", Callback = function(v) Settings.CameraFOVEnabled = v end })
Visuals:CreateSlider({ Name = "Camera FOV Value", Range = { 30, 120 }, Increment = 1, CurrentValue = 70, Flag = "rz_camfovval", Callback = function(v) Settings.CameraFOV = v end })

-- Style
local Style = Window:CreateTab({ Name = "Style", Icon = "palette" })
Style:CreateSection("China Hat")
Style:CreateToggle({
	Name = "China Hat",
	CurrentValue = false,
	Flag = "rz_hat",
	Callback = function(v)
		Settings.ChinaHat = v
		if v then
			task.spawn(createHat, LocalPlayer.Character)
		else
			removeHat(LocalPlayer.Character)
		end
	end,
})
Style:CreateColorPicker({
	Name = "Hat Color",
	Color = GOLD,
	Flag = "rz_hatcolor",
	Callback = function(c)
		Settings.HatColor = c
		recolorHat()
	end,
})

Style:CreateSection("Character Glow")
Style:CreateToggle({ Name = "Character Glow", CurrentValue = false, Flag = "rz_charglow", Callback = function(v) Settings.CharacterGlow = v end })
Style:CreateSlider({ Name = "Glow Intensity", Range = { 0, 100 }, Increment = 1, Suffix = "%", CurrentValue = 100, Flag = "rz_glowint", Callback = function(v) Settings.GlowIntensity = v end })

-- Gun
local Gun = Window:CreateTab({ Name = "Gun", Icon = "crosshair" })
Gun:CreateSection("Gun Glow")
Gun:CreateToggle({ Name = "Gun Glow", CurrentValue = false, Flag = "rz_gunglow", Callback = function(v) Settings.GunGlow = v end })

Gun:CreateSection("Gun Mods")
Gun:CreateToggle({ Name = "Fast Fire", CurrentValue = false, Flag = "rz_fastfire", Callback = function(v) Settings.GunFastFire = v end })
Gun:CreateToggle({ Name = "Auto Fire", CurrentValue = false, Flag = "rz_autofire", Callback = function(v) Settings.GunAutoFire = v end })
Gun:CreateToggle({ Name = "No Spread", CurrentValue = false, Flag = "rz_nospread", Callback = function(v) Settings.GunNoSpread = v end })
Gun:CreateToggle({ Name = "Auto Reload", CurrentValue = false, Flag = "rz_autoreload", Callback = function(v) Settings.GunAutoReload = v end })

-- Misc
local Misc = Window:CreateTab({ Name = "Misc", Icon = "gamepad-2" })
Misc:CreateSection("Movement")
Misc:CreateToggle({ Name = "Infinite Jump", CurrentValue = false, Flag = "rz_infjump", Callback = function(v) Settings.InfiniteJump = v end })
Misc:CreateToggle({ Name = "Noclip", CurrentValue = false, Flag = "rz_noclip", Callback = function(v) Settings.Noclip = v end })
Misc:CreateToggle({ Name = "Infinite Stamina", CurrentValue = false, Flag = "rz_stamina", Callback = function(v) Settings.InfiniteStamina = v end })
Misc:CreateToggle({ Name = "Speed", CurrentValue = false, Flag = "rz_speed", Callback = function(v) Settings.Speed = v end })
Misc:CreateSlider({ Name = "Speed Value", Range = { 16, 100 }, Increment = 1, CurrentValue = 30, Flag = "rz_speedval", Callback = function(v) Settings.SpeedValue = v end })

Misc:CreateSection("Invisible")
Misc:CreateToggle({
	Name = "Invisible",
	CurrentValue = false,
	Flag = "rz_invis",
	Callback = function(v)
		Settings.Invisible = v
		if v then
			startInvisible()
		else
			stopInvisible()
		end
	end,
})

-- Settings
local SettingsTab = Window:CreateTab({ Name = "Settings", Icon = "settings" })
SettingsTab:CreateKeybind({
	Name = "Toggle UI",
	CurrentKeybind = "RightControl",
	OnChanged = function(key) Window:SetKeybind(key) end,
})
SettingsTab:CreateConfigManager({ Name = "Configs" })

pcall(function() Window:LoadConfig() end)
Airflow:Notify({ Title = "Raez.Club", Content = "Loaded. Click the Raez button to open.", Type = "Success", Duration = 4 })
