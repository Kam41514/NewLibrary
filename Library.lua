--[[
    ModernLibrary - standalone Roblox/Luau UI library
    Dark / black visual system, Roboto typography, smooth tweens.
    API style intentionally follows common Obsidian patterns:
      Library:CreateWindow(), Window:AddTab(), Tab:AddLeftGroupbox(),
      Groupbox:AddToggle(), AddButton(), AddSlider(), AddDropdown(),
      AddInput(), AddLabel(), AddDivider(), AddColorPicker(), AddKeyPicker()
    This library does NOT load or depend on Obsidian.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local Library = {
    Options = {},
    Toggles = {},
    Theme = {
        Background = Color3.fromRGB(8, 9, 12),
        Sidebar = Color3.fromRGB(12, 13, 17),
        Surface = Color3.fromRGB(17, 19, 24),
        Element = Color3.fromRGB(23, 25, 31),
        Hover = Color3.fromRGB(31, 34, 42),
        Border = Color3.fromRGB(42, 45, 54),
        Text = Color3.fromRGB(238, 240, 245),
        Muted = Color3.fromRGB(139, 145, 158),
        Accent = Color3.fromRGB(105, 145, 255),
        Success = Color3.fromRGB(91, 205, 145),
        Danger = Color3.fromRGB(235, 95, 105),
    },
    Open = true,
    Unloaded = false,
    _connections = {},
    _instances = {},
    _windows = {},
}

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(Library._connections, connection)
    return connection
end

local function track(instance)
    table.insert(Library._instances, instance)
    return instance
end

local function tween(object, properties, duration)
    if not object or not object.Parent then return end
    local info = TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    local ok, result = pcall(function()
        local t = TweenService:Create(object, info, properties)
        t:Play()
        return t
    end)
    return ok and result or nil
end

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, parent)
end

local function stroke(parent, color, transparency, thickness)
    return create("UIStroke", {
        Color = color or Library.Theme.Border,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
    }, parent)
end

local function padding(parent, left, right, top, bottom)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
    }, parent)
end

local function textLabel(parent, text, size, color, font, xalign)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = tostring(text or ""),
        TextColor3 = color or Library.Theme.Text,
        TextSize = size or 13,
        Font = font or Enum.Font.Roboto,
        TextXAlignment = xalign or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Size = UDim2.new(1, 0, 0, 20),
    }, parent)
end

local function button(parent, text, size)
    local b = create("TextButton", {
        AutoButtonColor = false,
        Text = text or "",
        Font = Enum.Font.Roboto,
        TextSize = 13,
        TextColor3 = Library.Theme.Text,
        BackgroundColor3 = Library.Theme.Element,
        BorderSizePixel = 0,
        Size = size or UDim2.new(1, 0, 0, 34),
    }, parent)
    corner(b, 7)
    stroke(b, Library.Theme.Border, 0.25)
    connect(b.MouseEnter, function()
        if b.Parent then tween(b, { BackgroundColor3 = Library.Theme.Hover }, 0.12) end
    end)
    connect(b.MouseLeave, function()
        if b.Parent then tween(b, { BackgroundColor3 = Library.Theme.Element }, 0.12) end
    end)
    return b
end

local function normalizeKey(key)
    if typeof(key) == "EnumItem" then return key end
    if type(key) == "string" then
        local ok, result = pcall(function() return Enum.KeyCode[key] end)
        if ok then return result end
    end
    return Enum.KeyCode.Unknown
end

local function makeOption(group, flag, default, className)
    flag = flag or ("Option" .. tostring(#group._options + 1))
    local option = {
        Flag = flag,
        Value = default,
        Default = default,
        Type = className,
        _callbacks = {},
        _objects = {},
    }
    function option:OnChanged(callback)
        if type(callback) == "function" then
            table.insert(self._callbacks, callback)
        end
        return self
    end
    function option:SetValue(value)
        self.Value = value
        if self.Type == "Toggle" then
            Library.Toggles[self.Flag] = self
        end
        for _, callback in ipairs(self._callbacks) do
            task.spawn(function()
                pcall(callback, value)
            end)
        end
        if self._refresh then pcall(self._refresh, value) end
        return self
    end
    function option:SetDisabled(disabled)
        self.Disabled = disabled == true
        for _, object in ipairs(self._objects) do
            if object and object:IsA("GuiObject") then
                object.Active = not self.Disabled
                object.AutoButtonColor = false
                object.BackgroundTransparency = self.Disabled and 0.35 or 0
            end
        end
        return self
    end
    function option:SetVisible(visible)
        for _, object in ipairs(self._objects) do
            if object and object.Parent then object.Visible = visible ~= false end
        end
        return self
    end
    group._options[#group._options + 1] = option
    Library.Options[flag] = option
    if className == "Toggle" then Library.Toggles[flag] = option end
    return option
end

local function addElement(group, height)
    local frame = create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, height),
