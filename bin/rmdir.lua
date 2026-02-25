return function(kernel, args)
    local dir = args[1]
    if not dir then
        print("rmdir: missing operand")
        return
    end

    local node = kernel:resolvePath(dir)
    if not node then
        print("rmdir: failed to remove '" .. dir .. "': No such directory")
        return
    end

    if node.type ~= "dir" then
        print("rmdir: failed to remove '" .. dir .. "': Not a directory")
        return
    end

    if next(node.children) then
        print("rmdir: failed to remove '" .. dir .. "': Directory not empty")
        return
    end

    kernel.fs:deleteFile(dir)
end
