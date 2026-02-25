return function(kernel, args)
    if #args == 0 then
        print("mkdir: missing operand")
        return
    end

    local createParents = false
    local paths = {}

    for _, arg in ipairs(args) do
        if arg == "-p" then
            createParents = true
        else
            table.insert(paths, arg)
        end
    end

    for _, path in ipairs(paths) do
        local parentPath, name = path:match("(.+)/([^/]+)$")
        if not parentPath then
            parentPath = "/"
            name = path
        end

        local parent = kernel:resolvePath(parentPath)

        if not parent then
            if createParents then
                local parts = {}
                for part in string.gmatch(parentPath, "[^/]+") do
                    table.insert(parts, part)
                end

                local cur = kernel.fs:resolvePath("/")
                for _, part in ipairs(parts) do
                    if not cur.children[part] then
                        kernel.fs:createDir((cur.path or "/") .. "/" .. part)
                    end
                    cur = cur.children[part]
                end
                parent = cur
            else
                print("mkdir: cannot create directory '" .. path .. "': No such parent directory")
                goto continue
            end
        end

        if parent.children[name] then
            print("mkdir: cannot create directory '" .. path .. "': File exists")
        else
            kernel.fs:createDir(path)
        end
        ::continue::
    end
end
