return function(kernel, args)
    if #args == 0 then
        local line = stdin()
        while line do
            print(line)
            line = stdin()
        end
        return
    end

    for _, pathArg in ipairs(args) do
        local path = kernel:resolvePath(pathArg)
        local content = kernel.fs:readFile(path)
        if not content then
            print("cat: " .. pathArg .. ": file not found")
        else
            for line in content:gmatch("[^\n]+") do
                print(line)
            end
        end
    end
end
