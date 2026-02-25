local Kernel = require("kernel.kernel")

local kernel

function love.load()
    love.graphics.setFont(love.graphics.newFont(14))
    kernel = Kernel:new()
    kernel:boot()
end

function love.update(dt)
    kernel.time = kernel.time + dt
    kernel:update()
end

function love.draw()
    kernel.shell:draw()
end

function love.textinput(text)
    kernel.shell:textinput(text)
end

function love.keypressed(key)
    kernel.shell:keypressed(key)
end