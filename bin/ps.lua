return function(kernel, args)
    local showAll = false
    local fullFormat = false

    if #args == 1 and args[1] == "aux" then
        showAll = true
        fullFormat = true
    else
        for _, arg in ipairs(args) do
            if arg == "-a" then showAll = true end
            if arg == "-f" then fullFormat = true end
        end
    end

    if fullFormat then
        print(string.format("%-6s %-5s %-5s %-11s %-20s %-5s", "USER", "PID", "PPID", "STATE", "COMMAND", "TTY"))
    else
        print(string.format("%-6s %-5s %-11s %-20s", "USER", "PID", "STATE", "COMMAND"))
    end

    local processes = kernel.processManager:list()
    local sortedPIDs = {}
    for pid in pairs(processes) do table.insert(sortedPIDs, pid) end
    table.sort(sortedPIDs)

    for _, pid in ipairs(sortedPIDs) do
        local proc = processes[pid]
        local state = proc.state or "unknown"

        if state == "terminated" and not showAll then
            goto continue
        end

        local user = proc.owner or "root"
        local cmdName = proc.commandName or "-"
        local cmdArgs = proc.args and table.concat(proc.args, " ") or ""
        local ppid = proc.ppid or 0
        local tty = proc.tty or "?"

        if fullFormat then
            local line = string.format(
                "%-6s %-5d %-5d %-11s %-20s %-5s",
                user,
                pid,
                ppid,
                state,
                cmdName .. (cmdArgs ~= "" and " " .. cmdArgs or ""),
                tty
            )
            print(line)
        else
            local line = string.format(
                "%-6s %-5d %-11s %-20s",
                user,
                pid,
                state,
                cmdName .. (cmdArgs ~= "" and " " .. cmdArgs or "")
            )
            print(line)
        end

        ::continue::
    end
end
