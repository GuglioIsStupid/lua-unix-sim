local FS = require("kernel.fs")
local Shell = require("kernel.shell")
local ProcessManager = require("kernel.process")

local Kernel = {}
Kernel.__index = Kernel

function Kernel:new()
    local k = setmetatable({}, self)

    k.fs = FS:new()
    k.processManager = ProcessManager:new(k)
    k.shell = Shell:new(k)
    k.cwd = "/home"
    k.time = 0
    k.panicked = false

    return k
end

local shellSource = [[
return function(kernel, args)
    kernel.shell:print("init started (PID 1)")
end
]]

function Kernel:boot()
    self.fs:initialize()
    self.fs:loadHome()

    self.shell.pid = self.processManager:spawn(shellSource, {}, {
        commandName = "shell",
        persistent = true,
        tty = "tty1"
    })

    self:loadBinFromDisk("bin")

    self.shell:print("LuaKernel v0.1 booted")
end

function Kernel:loadBinFromDisk(realPath)
    local files = love.filesystem.getDirectoryItems(realPath)
    --print("Loading binaries from disk:", realPath)

    for _, file in ipairs(files) do
        local fullPath = realPath .. "/" .. file
        --print(" - " .. fullPath)
        local content = love.filesystem.read(fullPath)
        if content then
            self.fs:createFile("/bin/" .. file:gsub("%.lua$", ""), content)
            --print("   Loaded " .. file .. " into virtual filesystem")
        end
    end
end

function Kernel:resolvePath(path)
    if path:sub(1,1) == "/" then
        return path
    end

    if self.cwd == "/" then
        return "/" .. path
    end

    return self.cwd .. "/" .. path
end

function Kernel:sleep(seconds)
    if love and love.timer and love.timer.sleep then
        print("Sleeping for " .. seconds .. " seconds...")
        love.timer.sleep(seconds)
    else
        print("Sleeping for " .. seconds .. " seconds (blocking)...")
        local t0 = os.clock()
        while os.clock() - t0 < seconds do end
    end
end

function Kernel:update(dt)
    self.processManager:update()
end

function Kernel:createSandboxEnv()
    return {
        pairs = pairs,
        ipairs = ipairs,
        table = table,
        string = string,
        tostring = tostring,
        tonumber = tonumber,
        math = math,
        kernel = self
    }
end

function Kernel:panic(message)
    self.shell.output = {}
    self.shell:print("=== KERNEL PANIC ===")
    self.shell:print(message)
    error("Kernel halted" .. (message and ": " .. message or ""))
    self.panicked = true
end

return Kernel