local utf8 = require("utf8")
local TILE = 30
local SPEED = 300 -- pixels per second

local offsetX, offsetY = 0, 0
local mapMt = {}
local width, height = 50, 60
local cmdBuffer = ""

function printfit(text, x, y, limit)
  text = tostring(text)

  local textWidth = font:getWidth(text)
  local scale = math.min(1, limit / textWidth)

  local pfOffsetX = (limit - textWidth * scale) / 2
  local pfOffsetY = font:getHeight() * (1 - scale) / 2

  love.graphics.print(text, x + pfOffsetX, y + pfOffsetY, 0, scale, scale)
end

function love.load()
  font = love.graphics.newFont(25)
  love.graphics.setFont(font) -- only needs setting once
  for i = 1, width do
    mapMt[i] = {}
    for j = 1, height do
      mapMt[i][j] = 0
    end
  end
  love.keyboard.setKeyRepeat(true)
  errorSnd = love.audio.newSource("sfx/error.wav", "static")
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
  love.graphics.setColor(1, 1, 1)
  love.graphics.setLineWidth(1)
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
      printfit(mapMt[i][j], i * TILE + ox, j * TILE - 3 + oy, TILE)
    end
  end

  -- rectangles behind the column/row text
  love.graphics.setColor(0, 0, 0)
  love.graphics.rectangle("fill", 0, 0, screenW, 30)
  love.graphics.rectangle("fill", 0, 0, 30, screenH)
  love.graphics.setColor(1, 1, 1)
  for i = firstX, lastX do
    printfit(i, i * TILE + ox, 0, TILE)
  end
  for j = firstY, lastY do
    printfit(j, 0, j * TILE + oy, TILE)
  end


  love.graphics.setLineWidth(5)
  love.graphics.setColor(0, 0, 0)
  love.graphics.rectangle("fill", 50, 550, 700, 50)
  love.graphics.setColor(0, 0.5, 0)
  love.graphics.rectangle("line", 50, 550, 700, 50)
  love.graphics.setColor(1, 1, 1)
  love.graphics.print(cmdBuffer, 55, 555)
end

function love.textinput(t)
  if t ~= "c" and t ~= "r" then
    cmdBuffer = cmdBuffer .. t
  end
end

function love.keypressed(key)
  if key == "escape" then
    love.event.quit()
  end
  if key == "r" then
    offsetX = 0
    offsetY = 0
  end
  if key == "c" then
    local assembledString = "-- generated with the JÖHN map editor\nlocal mapMt = {}\n"
    for i=1,width do
      assembledString = assembledString .. "mapMt[" .. i .. "] = {}\n"
      for j=1,height do
        assembledString = assembledString .. "mapMt[" .. i .. "][" .. j .. "] = " .. mapMt[i][j] .. "\n"
      end
    end
    assembledString = assembledString .. "return mapMt"

    love.window.showFileDialog("savefile", function(paths)
        if not paths or #paths == 0 then
            return
        end

        local file, err = io.open(paths[1], "w")

        if not file then
            print("Export failed: " .. tostring(err))
            return
        end

        file:write(assembledString)
        file:close()

        print("Exported successfully!")
    end, {
        defaultname = "map.lua"
    })
  end
  -- handle backspace in command bar
  if key == "backspace" then
    -- get the byte offset to the last UTF-8 character in the string.
    local byteoffset = utf8.offset(cmdBuffer, -1)
    if byteoffset then
      cmdBuffer = string.sub(cmdBuffer, 1, byteoffset - 1)
    end
  end
  if key == "return" then
    -- command parsing
    local x1, y1, x2, y2, value = cmdBuffer:match("^(%d+),(%d+):(%d+),(%d+)=(%d+)$")

    if not x1 then
      x1, y1, value = cmdBuffer:match("^(%d+),(%d+)=(%d+)$")
      x2, y2 = x1, y1
    end

    if not x1 then
      wAdj, hAdj = cmdBuffer:match("^DIM=(%d+),(%d+)$")
      wAdj, hAdj = tonumber(wAdj), tonumber(hAdj)
      if not wAdj or wAdj < 1 or hAdj < 1 then
        print("Error: Couldn't find coordinate")
        errorSnd:play()
        return
      end
      for x=1, math.max(width, wAdj) do
        if x > wAdj then
          mapMt[x] = nil
        else
          mapMt[x] = mapMt[x] or {}
          for y = 1, math.max(height, hAdj) do
            if y > hAdj then
              mapMt[x][y] = nil
            else
              mapMt[x][y] = mapMt[x][y] or 0
            end
          end
        end
      end
      width, height = wAdj, hAdj
      cmdBuffer = ""
      return
    end

    x1, y1, x2, y2, value = tonumber(x1), tonumber(y1), tonumber(x2), tonumber(y2), tonumber(value)
    x1, x2 = math.min(x1, x2), math.max(x1, x2)
    y1, y2 = math.min(y1, y2), math.max(y1, y2)

    if x1 > width or x2 > width then
      print("Error: X coordinate too large")
      errorSnd:play()
      return
    end

    if y1 > height or y2 > height then
      print("Error: Y coordinate too large")
      errorSnd:play()
      return
    end

    for x = x1,x2 do
      for y = y1, y2 do
        mapMt[x][y] = value
      end
    end

    cmdBuffer = ""
  end
end
