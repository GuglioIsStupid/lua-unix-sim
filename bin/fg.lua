return function(kernel, args)
    local jid = tonumber(args[1])
    if not jid then
        print("usage: fg <jobID>")
        return
    end
    local ok = kernel.processManager:continueJob(jid, true)
    if not ok then
        print("fg: job not found or not stopped")
    end
end
