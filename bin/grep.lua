return function(kernel, args)
    if #args == 0 then
        print("usage: grep <pattern> [file]")
        return
    end

    local pattern = args[1]
    local files = {}
    for i = 2, #args do table.insert(files, args[i]) end

    if #files == 0 then
        local line = stdin()
        while line do
            if line:match(pattern) then
                print(line)
            end
            line = stdin()
        end
    else
        for _, file in ipairs(files) do
            local path = kernel:resolvePath(file)
            local content = kernel.fs:readFile(path)
            if not content then
                print("grep: " .. file .. ": file not found")
            else
                for line in content:gmatch("[^\n]+") do
                    if line:match(pattern) then
                        print(line)
                    end
                end
            end
        end
    end
end
