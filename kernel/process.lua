local ProcessManager = {}
ProcessManager.__index = ProcessManager

function ProcessManager:new(kernel)
    return setmetatable({
        kernel = kernel,
        nextPID = 1,
        nextJobID = 1,
        processes = {},
        jobs = {}
    }, self)
end

function ProcessManager:spawn(source, args, options)
    options = options or {}

    local pid = self.nextPID
    self.nextPID = self.nextPID + 1

    local process = {
        pid = pid,
        state = "running",
        exitCode = nil,
        persistent = options.persistent or false,
        background = options.persistent or false,
        commandName = options.commandName or "unknown",
        args = args or {},
        ppid = options.parentPid or 0,
        tty = options.tty or "tty1",
        owner = options.owner or "root"
    }

    if process.background then
        self.nextJobID = self.nextJobID or 1

        process.jid = self.nextJobID
        process.command = options.commandName or "unknown"

        self.nextJobID = self.nextJobID + 1

        table.insert(self.jobs, process)
    end

    self.processes[pid] = process

    local fn, err = load(source)
    if not fn then
        process.state = "terminated"
        process.exitCode = 1
        self.kernel.shell:print("load error: " .. (err or "unknown"))
        return
    end

    local env = options.env or self.kernel:createSandboxEnv()
    setfenv(fn, env)

    local ok, program = pcall(fn)
    if not ok or type(program) ~= "function" then
        process.state = "terminated"
        process.exitCode = 1
        self.kernel.shell:print("program load error")
        return
    end

    local function runProcess()
        local success, runtimeErr = pcall(function()
            program(self.kernel, args)
        end)

        if success then
            process.exitCode = 0
        else
            process.exitCode = 1
            self.kernel.shell:print("process error: " .. runtimeErr)
        end

        if options.redirect and options.redirect.operator and options.redirect.file then
            local data = table.concat(options.outputCollector or {}, "\n") .. "\n"
            local file = options.redirect.file
            if options.redirect.operator == ">" then
                self.kernel.fs:createFile(file, data)
            elseif options.redirect.operator == ">>" then
                local existing = self.kernel.fs:readFile(file) or ""
                self.kernel.fs:createFile(file, existing .. data)
            end
        end

        if not process.persistent then
            process.state = "terminated"
        end
    end

    if process.background then
        process.co = coroutine.create(runProcess)
        coroutine.resume(process.co)
    else
        local co = coroutine.create(runProcess)
        process.co = co
        while coroutine.status(co) ~= "dead" do
            coroutine.resume(co)
        end
    end

    return pid
end

function ProcessManager:update()
    for pid, proc in pairs(self.processes) do
        if proc.state == "running" and proc.co and coroutine.status(proc.co) ~= "dead" then
            coroutine.resume(proc.co)
        end
    end
end

function ProcessManager:list()
    return self.processes
end

function ProcessManager:kill(pid)
    local proc = self.processes[pid]
    if not proc then return false end
    proc.state = "terminated"
    proc.exitCode = -9
    if pid == 1 then
        self.kernel:panic("init process killed")
    end
    return true
end

function ProcessManager:listJobs()
    local jobList = {}
    for _, job in ipairs(self.jobs) do
        table.insert(jobList, {
            jid = job.jid,
            pid = job.pid,
            command = job.commandName,
            state = job.state
        })
    end
    return jobList
end

function ProcessManager:stopJob(jid)
    for _, job in ipairs(self.jobs) do
        if job.jid == jid and job.state == "running" then
            job.state = "stopped"
            return true
        end
    end
    return false
end

function ProcessManager:continueJob(jid, foreground)
    for _, job in ipairs(self.jobs) do
        if job.jid == jid and job.state == "stopped" then
            job.state = "running"
            if foreground then
                local proc = self.processes[job.pid]
                if not proc then return false end
                local co = proc.co
                while coroutine.status(co) ~= "dead" do
                    coroutine.resume(co)
                end
            else
                local proc = self.processes[job.pid]
                if not proc then return false end
                coroutine.resume(proc.co)
            end
            return true
        end
    end
    return false
end

return ProcessManager