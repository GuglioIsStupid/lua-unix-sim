return function(kernel, args)
    if not args[1] then
        print("usage: cd <dir>")
        return
    end

    if args[1] == ".." then
        if kernel.cwd ~= "/" then
            kernel.cwd = kernel.cwd:match("(.*/)")
            if kernel.cwd == "" then
                kernel.cwd = "/"
            end
        end
        return
    end

    local path = kernel:resolvePath(args[1])

    if not kernel.fs:isDirectory(path) then
        print("no such directory")
        return
    end

    kernel.cwd = path
end
