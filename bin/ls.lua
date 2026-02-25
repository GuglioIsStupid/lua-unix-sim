return function(kernel, args)
    local dir = args[1] and kernel:resolvePath(args[1]) or kernel.cwd
    local list = kernel.fs:list(dir)
    if not list then
        print("no such directory")
        return
    end

    local seen = {}
    local uniqueList = {}
    for _, name in ipairs(list) do
        if not seen[name] then
            table.insert(uniqueList, name)
            seen[name] = true
        end
    end

    for _, name in ipairs(uniqueList) do
        print(name)
    end
end
