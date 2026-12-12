local TILE = 30
local SPEED = 300 -- pixels per second

local offsetX, offsetY = 0, 0
local mapMt = {}
local width, height = 50, 60

function love.load()
  love.graphics.setFont(love.graphics.newFont(25)) -- only needs setting once
  for i = 1, width do
    mapMt[i] = {}
    for j = 1, height do
      mapMt[i][j] = 0
    end
  end
end

function love.update(dt)
  local step = SPEED * dt
  if love.keyboard.isDown("left") then
    offsetX = offsetX + step
  elseif love.keyboard.isDown("right") then
    offsetX = offsetX - step
  end
  if love.keyboard.isDown("up") then
    offsetY = offsetY + step
  elseif love.keyboard.isDown("down") then
    offsetY = offsetY - step
  end
end

function love.draw()
  local screenW, screenH = love.graphics.getDimensions()
  local ox, oy = math.floor(offsetX), math.floor(offsetY) -- keeps text sharp

  -- work out which cells are on screen
  local firstX = math.max(1, math.floor(-ox / TILE))
  local lastX  = math.min(width, math.ceil((screenW - ox) / TILE))
  local firstY = math.max(1, math.floor(-oy / TILE))
  local lastY  = math.min(height, math.ceil((screenH - oy) / TILE))

  local left, right = firstX * TILE + ox, (lastX + 1) * TILE + ox
  local top, bottom = firstY * TILE + oy, (lastY + 1) * TILE + oy
  for i = firstX, lastX + 1 do
    local x = i * TILE + ox
    love.graphics.line(x, top, x, bottom)
  end
  for j = firstY, lastY + 1 do
    local y = j * TILE + oy
    love.graphics.line(left, y, right, y)
  end

  -- all the text together, so it can be batched
  for i = firstX, lastX do
    for j = firstY, lastY do
      love.graphics.print(mapMt[i][j], i * TILE + 7 + ox, j * TILE - 3 + oy)
    end
  end

  -- rectangles behind the column/row text
  love.graphics.setColor(0, 0, 0)
  love.graphics.rectangle("fill", 0, 0, screenW, 30)
  love.graphics.rectangle("fill", 0, 0, 30, screenH)
  love.graphics.setColor(1, 1, 1)
  for i = firstX, lastX do
    love.graphics.print(i, i * TILE + ox, 0)
  end
  for j = firstY, lastY do
    love.graphics.print(j, 0, j * TILE + oy)
  end
end

function love.keypressed(key)
  if key == "escape" then
    love.event.quit()
  end
  if key == "c" then
    love.window.showFileDialog("savefile", function(paths)
        if not paths or #paths == 0 then
            return
        end

        local file, err = io.open(paths[1], "w")

        if not file then
            print("Export failed: " .. tostring(err))
            return
        end

        file:write("hello")
        file:close()

        print("Exported successfully!")
    end, {
        defaultname = "map.lua"
    })
  end
end
