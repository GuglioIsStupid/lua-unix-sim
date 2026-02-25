return function(kernel, args)
    local countLines = 0
    local countWords = 0
    local countChars = 0

    local function processContent(content)
        for line in content:gmatch("[^\n]*") do
            if line ~= "" then countLines = countLines + 1 end
            for _ in line:gmatch("%S+") do countWords = countWords + 1 end
            countChars = countChars + #line + 1
        end
    end

    if #args == 0 then
        local line = stdin()
        while line do
            processContent(line)
            line = stdin()
        end
    else
        for _, pathArg in ipairs(args) do
            local path = kernel:resolvePath(pathArg)
            local content = kernel.fs:readFile(path)
            if content then
                processContent(content)
            else
                print("wc: " .. pathArg .. ": file not found")
            end
        end
    end

    print(countLines, countWords, countChars)
end
