return function(kernel, args)
    local jobs = kernel.processManager:listJobs()
    for _, job in ipairs(jobs) do
        print(string.format("[%d] %s %s (PID %d)", job.jid, job.state, job.command, job.pid))
    end
end
