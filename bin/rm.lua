return function(kernel, args)
    if #args == 0 then
        print("rm: missing operand")
        return
    end

    local recursive = false
    local paths = {}

    for _, arg in ipairs(args) do
        if arg == "-r" or arg == "-R" then
            recursive = true
        else
            table.insert(paths, arg)
        end
    end

    for _, path in ipairs(paths) do
        local node = kernel:resolvePath(path)
        if not node then
            print("rm: cannot remove '" .. path .. "': No such file or directory")
        elseif node.type == "dir" then
            if recursive then
                local function deleteDirRec(n)
                    for _, child in pairs(n.children) do
                        if child.type == "dir" then
                            deleteDirRec(child)
                        end
                    end
                    kernel.fs:deleteFile(n)
                end
                deleteDirRec(node)
            else
                print("rm: cannot remove '" .. path .. "': Is a directory")
            end
        else
            kernel.fs:deleteFile(node)
        end
    end
end
