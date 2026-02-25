return function(kernel, args)
    if not args[1] then
        print("usage: touch <file>")
        return
    end
    local path = kernel:resolvePath(args[1])
    kernel.fs:createFile(path, "")
end
