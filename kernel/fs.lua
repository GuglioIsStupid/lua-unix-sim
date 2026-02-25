local FS = {}
FS.__index = FS

function FS:new()
    return setmetatable({
        nodes = {}
    }, self)
end

function FS:initialize()
    self.nodes["/"] = { type = "dir" }
    self.nodes["/bin"] = { type = "dir" }
    self.nodes["/home"] = { type = "dir" }

    love.filesystem.createDirectory("home")
end

function FS:loadHome()
    local items = love.filesystem.getDirectoryItems("home")
    for _, file in ipairs(items) do
        local content = love.filesystem.read("home/" .. file)
        self:createFile("/home/" .. file, content)
    end
end

local function virtualToReal(path)
    if path:sub(1, 6) == "/home/" then
        return path:sub(2)
    end
    return nil
end

function FS:normalizePath(path)
    if path:sub(1,1) ~= "/" then
        path = "/home/" .. path
    end

    path = path:gsub("//", "/")
    return path
end

function FS:createFile(path, content)
    local fullPath = self:normalizePath(path)

    self.nodes[fullPath] = {
        type = "file",
        content = content or ""
    }

    local realPath = fullPath:match("^/home/(.+)$")
    if realPath then
        love.filesystem.write("home/" .. realPath, content or "")
    end
end

function FS:readFile(path)
    local node = self.nodes[path]

    if node and node.type == "file" then
        return node.content
    end

    local realPath = virtualToReal(path)
    if realPath and love.filesystem.getInfo(realPath) then
        local data = love.filesystem.read(realPath)
        self:createFile(path, data)
        return data
    end

    return nil
end

function FS:createDirectory(path)
    self.nodes[path] = {
        type = "dir"
    }

    local realPath = virtualToReal(path)
    if realPath then
        love.filesystem.createDirectory(realPath)
    end
end

function FS:deleteFile(path)
    self.nodes[path] = nil

    local realPath = virtualToReal(path)
    if realPath and love.filesystem.getInfo(realPath) then
        print("Deleting real file " .. realPath .. " from disk")
        love.filesystem.remove(realPath)
    end
end

function FS:isDirectory(path)
    local node = self.nodes[path]
    return node and node.type == "dir"
end

function FS:list(directory)
    local result = {}

    for path, node in pairs(self.nodes) do
        if path:match("^" .. directory .. "/[^/]+$") then
            local name = path:match(".*/(.+)")
            table.insert(result, name)
        end
    end

    if directory == "/home" then
        local items = love.filesystem.getDirectoryItems("home")
        for _, item in ipairs(items) do
            table.insert(result, item)
        end
    end

    return result
end

return FS