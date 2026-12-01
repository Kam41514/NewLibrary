-- ModernLibrary ThemeManager
-- Applies the same dark visual palette to the standalone ModernLibrary UI.

local ThemeManager = {
    Library = nil,
    Folder = "ModernLibrary",
    ThemeFolder = "Themes",
    CurrentTheme = "Midnight",
    Themes = {
        Midnight = {
            Background = Color3.fromRGB(8, 9, 12),
            Sidebar = Color3.fromRGB(12, 13, 17),
            Surface = Color3.fromRGB(17, 19, 24),
            Element = Color3.fromRGB(23, 25, 31),
            Hover = Color3.fromRGB(31, 34, 42),
            Border = Color3.fromRGB(42, 45, 54),
            Text = Color3.fromRGB(238, 240, 245),
            Muted = Color3.fromRGB(139, 145, 158),
            Accent = Color3.fromRGB(105, 145, 255),
        },
        Onyx = {
            Background = Color3.fromRGB(5, 5, 7),
            Sidebar = Color3.fromRGB(10, 10, 12),
            Surface = Color3.fromRGB(15, 15, 18),
            Element = Color3.fromRGB(22, 22, 26),
            Hover = Color3.fromRGB(33, 33, 38),
            Border = Color3.fromRGB(43, 43, 48),
            Text = Color3.fromRGB(245, 245, 247),
            Muted = Color3.fromRGB(145, 145, 151),
            Accent = Color3.fromRGB(190, 190, 205),
        },
        Graphite = {
            Background = Color3.fromRGB(13, 14, 17),
            Sidebar = Color3.fromRGB(18, 19, 23),
            Surface = Color3.fromRGB(24, 26, 31),
            Element = Color3.fromRGB(31, 34, 40),
            Hover = Color3.fromRGB(42, 46, 54),
            Border = Color3.fromRGB(54, 58, 68),
            Text = Color3.fromRGB(240, 242, 247),
            Muted = Color3.fromRGB(151, 157, 170),
            Accent = Color3.fromRGB(115, 165, 235),
        },
        Emerald = {
            Background = Color3.fromRGB(7, 12, 11),
            Sidebar = Color3.fromRGB(11, 18, 16),
            Surface = Color3.fromRGB(16, 25, 22),
            Element = Color3.fromRGB(22, 34, 30),
            Hover = Color3.fromRGB(31, 48, 41),
            Border = Color3.fromRGB(43, 62, 54),
            Text = Color3.fromRGB(235, 245, 239),
            Muted = Color3.fromRGB(135, 160, 146),
            Accent = Color3.fromRGB(76, 205, 145),
        },
    },
}

local function fs(name, ...)
    local env = getgenv and getgenv() or _G
    local fn = rawget(env, name) or rawget(_G, name)
    if type(fn) == "function" then
        local ok, result = pcall(fn, ...)
        if ok then return true, result end
    end
    return false, nil
end

local function path(...)
    local parts = {...}
    local out = {}
    for _, part in ipairs(parts) do
        if part and tostring(part) ~= "" then table.insert(out, tostring(part):gsub("^/+", ""):gsub("/+$", "")) end
    end
    return table.concat(out, "/")
end

function ThemeManager:SetLibrary(library)
    self.Library = library
    return self
end

function ThemeManager:SetFolder(folder)
    self.Folder = tostring(folder or "ModernLibrary")
    fs("makefolder", self.Folder)
    fs("makefolder", path(self.Folder, self.ThemeFolder))
    return self
end

function ThemeManager:SetSubFolder(folder)
    self.ThemeFolder = tostring(folder or "Themes")
    fs("makefolder", path(self.Folder, self.ThemeFolder))
    return self
end

function ThemeManager:GetThemes()
    local names = {}
    for name in pairs(self.Themes) do table.insert(names, name) end
