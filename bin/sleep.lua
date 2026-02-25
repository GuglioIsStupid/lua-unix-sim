return function(kernel, args)
    local sec = tonumber(args[1]) or 1
    local co = coroutine.running()
    if not co then
        error("sleep must run in coroutine")
    end

    local start = kernel.time
    while kernel.time - start < sec do
        coroutine.yield()
    end
end
