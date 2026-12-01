-- ModernLibrary SaveManager
-- Uses executor filesystem APIs when available; falls back gracefully in Studio.

local HttpService = game:GetService("HttpService")

local SaveManager = {
    Folder = "ModernLibrary",
    SubFolder = "",
    Library = nil,
    Ignore = {},
    _ignoreThemeSettings = true,
    _autoload = "autoload.txt",
}

local function fs(name, ...)
    local fn = rawget(getgenv and getgenv() or _G, name) or rawget(_G, name)
    if type(fn) == "function" then
        local ok, result = pcall(fn, ...)
        if ok then return true, result end
    end
    return false, nil
end

local function join(...)
    local parts = {...}
    local out = {}
    for _, p in ipairs(parts) do
        if p and tostring(p) ~= "" then table.insert(out, tostring(p):gsub("^/+", ""):gsub("/+$", "")) end
    end
    return table.concat(out, "/")
end

function SaveManager:SetLibrary(library)
    self.Library = library
    return self
end

function SaveManager:SetFolder(folder)
    self.Folder = tostring(folder or "ModernLibrary")
    fs("makefolder", self.Folder)
    return self
end

function SaveManager:SetSubFolder(folder)
    self.SubFolder = tostring(folder or "")
    fs("makefolder", join(self.Folder, self.SubFolder))
    return self
end

function SaveManager:IgnoreThemeSettings(value)
    self._ignoreThemeSettings = value ~= false
    return self
end

function SaveManager:SetIgnoreIndexes(indexes)
    self.Ignore = {}
    for _, index in ipairs(indexes or {}) do self.Ignore[tostring(index)] = true end
    return self
end

function SaveManager:GetFolder()
    return join(self.Folder, self.SubFolder)
end

function SaveManager:GetConfigPath(name)
    return join(self:GetFolder(), tostring(name) .. ".json")
end

function SaveManager:GetConfig()
    local data = {}
    if not self.Library then return data end
    for flag, option in pairs(self.Library.Options or {}) do
        if not self.Ignore[flag] and not (self._ignoreThemeSettings and option.Type == "Theme") then
            local value = option.Value
            local kind = typeof(value)
            if kind == "Color3" then
                data[flag] = { __type = "Color3", r = value.R, g = value.G, b = value.B }
            elseif kind == "EnumItem" then
                data[flag] = { __type = "EnumItem", enum = tostring(value.EnumType), name = value.Name }
            elseif type(value) == "table" or type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
                data[flag] = value
            end
        end
    end
    return data
end

function SaveManager:LoadConfig(data)
    if not self.Library or type(data) ~= "table" then return false, "Invalid config" end
    for flag, value in pairs(data) do
        local option = self.Library.Options[flag]
        if option and not self.Ignore[flag] then
            if type(value) == "table" and value.__type == "Color3" then
                value = Color3.new(value.r, value.g, value.b)
            elseif type(value) == "table" and value.__type == "EnumItem" then
                local enumName = tostring(value.enum):match("Enum%.(.+)")
