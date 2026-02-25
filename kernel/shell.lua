local Shell = {}
Shell.__index = Shell

function Shell:new(kernel)
    return setmetatable({
        kernel = kernel,
        inputBuffer = "",
        output = {},
        foregroundPid = nil
    }, self)
end

function Shell:createEnv()
    return {
        PATH = "/bin",
        HOME = "/home",
        USER = "root",
        PWD  = self.kernel.cwd
    }
end

function Shell:print(text)
    table.insert(self.output, text)
end

function Shell:resolveExecutable(name)
    return self.kernel.fs:readFile("/bin/" .. name)
end

function string:split(sep)
    local t = {}
    for part in self:gmatch("([^" .. sep .. "]+)") do
        table.insert(t, part)
    end
    return t
end

local baseluaenv = {
    pairs = pairs,
    ipairs = ipairs,
    print = print,
    tonumber = tonumber,
    tostring = tostring,
    type = type,
    error = error,
    pcall = pcall,
    xpcall = xpcall,
    select = select,
    unpack = unpack or table.unpack,
    string = string,
    table = table,
    math = math,
    os = {
        time = os.time,
        date = os.date,
        clock = os.clock,
        difftime = os.difftime
    },
    coroutine = {
        create = coroutine.create,
        resume = coroutine.resume,
        yield = coroutine.yield,
        status = coroutine.status,
        wrap = coroutine.wrap,
        running = coroutine.running
    }
}

function Shell:runCommand(input)
    input = input:match("^%s*(.-)%s*$")
    if input == "" then return end

    local isBackground = input:sub(-1) == "&"
    if isBackground then
        input = input:sub(1, -2):match("^%s*(.-)%s*$")
    end

    local pipeline = {}
    for cmd in input:gmatch("[^|]+") do
        table.insert(pipeline, cmd:match("^%s*(.-)%s*$"))
    end

    local prevOutputLines = nil
    for i, cmdStr in ipairs(pipeline) do
        local cmdPart, redir, targetFile = cmdStr:match("^(.-)%s*(>>?)%s*(%S+)$")
        if cmdPart and i == #pipeline then
            cmdStr = cmdPart
        else
            redir, targetFile = nil, nil
        end

        local args = {}
        for word in cmdStr:gmatch("%S+") do
            table.insert(args, word)
        end
        local commandName = table.remove(args, 1)
        if not commandName then return end

        local source = self.kernel.fs:readFile("/bin/" .. commandName)
        if not source then
            self:print(commandName .. ": command not found")
            return
        end

        local outputCollector = {}
        local env = self.kernel:createSandboxEnv()
        env.print = function(...)
            table.insert(outputCollector, table.concat({...}, " "))
        end

        setmetatable(env, { __index = baseluaenv })

        local stdinLines = prevOutputLines or {}
        env.stdin = function()
            if #stdinLines == 0 then return nil end
            return table.remove(stdinLines, 1)
        end

        local pid = self.kernel.processManager:spawn(source, args, {
            env = env,
            outputCollector = outputCollector,
            redirect = (i == #pipeline and redir and targetFile) and {
                operator = redir,
                file = self.kernel:resolvePath(targetFile)
            } or nil,
            persistent = isBackground
        })

        if not isBackground then
            self.foregroundPid = pid
        end

        prevOutputLines = {}
        for _, line in ipairs(outputCollector) do
            table.insert(prevOutputLines, line)
        end
    end

    if prevOutputLines and (not input:match(">") and not input:match(">>")) then
        for _, line in ipairs(prevOutputLines) do
            self:print(line)
        end
    end
end

function Shell:textinput(text)
    if self.kernel.panicked then return end
    self.inputBuffer = self.inputBuffer .. text
end

local utf8 = require("utf8")
function Shell:keypressed(key)
    if self.kernel.panicked then return end
    if key == "return" then
        self:print("> " .. self.inputBuffer)
        self:runCommand(self.inputBuffer)
        self.inputBuffer = ""
    elseif key == "backspace" then
        if #self.inputBuffer > 0 then
            local byteoffset = utf8.offset(self.inputBuffer, -1)
            if byteoffset then
                self.inputBuffer = self.inputBuffer:sub(1, byteoffset - 1)
            end
        end
    elseif key == "c" and love.keyboard.isDown("lctrl", "rctrl") then
        if self.foregroundPid then
            self.kernel.processManager:kill(self.foregroundPid)
            self:print("^C")
            self.foregroundPid = nil
        end
    elseif key == "z" and love.keyboard.isDown("lctrl", "rctrl") then
        if self.foregroundPid then
            local proc = self.kernel.processManager.processes[self.foregroundPid]
            if proc then
                proc.state = "stopped"
                self:print("^Z")
                self:print(string.format("[%d]+ Stopped %s",
                    proc.jid or 0,
                    proc.commandName or "process"
                ))
            end
            self.foregroundPid = nil
        end
    end
end

function Shell:draw()
    local y = 10

    for i = math.max(1, #self.output - 20), #self.output do
        love.graphics.print(self.output[i], 10, y)
        y = y + 18
    end

    love.graphics.print(self.kernel.cwd .. " $ " .. self.inputBuffer, 10, y)
end

return Shell