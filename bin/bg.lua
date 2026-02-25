return function(kernel, args)
    local jid = tonumber(args[1])
    if not jid then
        print("usage: bg <jobID>")
        return
    end
    local ok = kernel.processManager:continueJob(jid, false)
    if not ok then
        print("bg: job not found or not stopped")
    end
end
