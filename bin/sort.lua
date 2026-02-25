return function(kernel, args)
    local lines = {}

    if #args == 0 then
        local line = stdin()
        while line do
            table.insert(lines, line)
            line = stdin()
        end
    else
        for _, pathArg in ipairs(args) do
            local path = kernel:resolvePath(pathArg)
            local content = kernel.fs:readFile(path)
            if content then
                for line in content:gmatch("[^\n]+") do
                    table.insert(lines, line)
                end
            else
                print("sort: " .. pathArg .. ": file not found")
            end
        end
    end

    table.sort(lines)

    for _, line in ipairs(lines) do
        print(line)
    end
end
