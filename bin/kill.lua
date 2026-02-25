return function(kernel, args)
    local target = args[1]
    if not target then
        print("usage: kill <pid | %jid>")
        return
    end

    if target:sub(1,1) == "%" then
        local jid = tonumber(target:sub(2))
        for _, job in ipairs(kernel.processManager.jobs) do
            if job.jid == jid then
                kernel.processManager:kill(job.pid)
                print("Killed job %" .. jid)
                return
            end
        end
        print("No such job")
    else
        local pid = tonumber(target)
        if not kernel.processManager:kill(pid) then
            print("No such process")
        end
    end
end
