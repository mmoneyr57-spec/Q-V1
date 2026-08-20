-- [[ GREEDY GROWERS LIGHTNING TIMER - DEEP SEARCH + DEBUG ]]

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

-- ==================== UI ====================
local gui = Instance.new("ScreenGui")
gui.Name = "LightningTimerGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 260, 0, 90)
mainFrame.Position = UDim2.new(1, -280, 0.35, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
mainFrame.BackgroundTransparency = 0.12
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)

local stroke = Instance.new("UIStroke", mainFrame)
stroke.Thickness = 2
stroke.Color = Color3.fromRGB(0, 200, 255)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 20)
title.Position = UDim2.new(0, 0, 0, 4)
title.BackgroundTransparency = 1
title.Text = "⚡ LIGHTNING TIMER"
title.TextColor3 = Color3.fromRGB(0, 220, 255)
title.TextSize = 13
title.Font = Enum.Font.GothamBold
title.Parent = mainFrame

local timerLabel = Instance.new("TextLabel")
timerLabel.Size = UDim2.new(1, -12, 0, 28)
timerLabel.Position = UDim2.new(0, 6, 0, 24)
timerLabel.BackgroundTransparency = 1
timerLabel.Text = "กำลังค้นหา..."
timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
timerLabel.TextSize = 18
timerLabel.Font = Enum.Font.GothamBold
timerLabel.TextXAlignment = Enum.TextXAlignment.Center
timerLabel.Parent = mainFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -12, 0, 28)
statusLabel.Position = UDim2.new(0, 6, 0, 52)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = ""
statusLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
statusLabel.TextSize = 12
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextXAlignment = Enum.TextXAlignment.Center
statusLabel.TextWrapped = true
statusLabel.Parent = mainFrame

-- ลากได้
local dragging, dragStart, startPos
mainFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

-- ==================== หาแปลง ====================
local function getMyPlot()
    local field = workspace:FindFirstChild("BigField")
    if field then
        local plots = field:FindFirstChild("PlayerPlots")
        if plots then
            for _, plot in pairs(plots:GetChildren()) do
                if plot:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
                    return plot
                end
            end
        end
    end

    for _, name in ipairs({"Plots", "PlayerPlots", "PlotFolder"}) do
        local plots = workspace:FindFirstChild(name)
        if plots then
            for _, plot in pairs(plots:GetChildren()) do
                if plot:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
                    return plot
                end
                local owner = plot:FindFirstChild("Owner")
                if owner and (owner.Value == LocalPlayer.Name or owner.Value == LocalPlayer or owner.Value == LocalPlayer.UserId) then
                    return plot
                end
            end
        end
    end
    return nil
end

-- ==================== ค้นหาตัวจับเวลาแบบดุมาก ====================
local function findAnyTimer(plot)
    if not plot then return nil, "ไม่มีแปลง" end

    -- 1. หา NumberValue / IntValue ทุกตัวในแปลง
    local candidates = {}

    for _, obj in pairs(plot:GetDescendants()) do
        if obj:IsA("NumberValue") or obj:IsA("IntValue") then
            local name = string.lower(obj.Name)
            local value = tonumber(obj.Value) or 0

            -- ให้คะแนนความน่าจะเป็น
            local score = 0
            if string.find(name, "light") then score = score + 10 end
            if string.find(name, "strike") then score = score + 10 end
            if string.find(name, "timer") then score = score + 8 end
            if string.find(name, "time") then score = score + 5 end
            if string.find(name, "count") then score = score + 5 end
            if string.find(name, "left") then score = score + 4 end
            if string.find(name, "next") then score = score + 3 end

            -- ถ้าค่าอยู่ระหว่าง 0-120 วินาที น่าจะใช่
            if value > 0 and value <= 120 then
                score = score + 6
            end

            table.insert(candidates, {
                obj = obj,
                name = obj.Name,
                value = value,
                score = score
            })
        end
    end

    -- เรียงตามคะแนนสูงสุด
    table.sort(candidates, function(a, b)
        return a.score > b.score
    end)

    if #candidates > 0 and candidates[1].score >= 5 then
        return candidates[1].obj, candidates[1].name
    end

    -- ถ้ายังไม่เจอ ลองเอาตัวแรกที่ค่าอยู่ในช่วงสมเหตุสมผล
    for _, c in ipairs(candidates) do
        if c.value > 0 and c.value <= 180 then
            return c.obj, c.name
        end
    end

    return nil, "ไม่พบตัวจับเวลา"
end

local lastNotified = 0
local function sendNotification(timeLeft)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "⚠️ เตือนภัยสายฟ้า!",
            Text = string.format("ฟ้าจะผ่าใน %.1f วินาที!", timeLeft),
            Duration = 2.5
        })
    end)

    local sound = Instance.new("Sound", workspace)
    sound.SoundId = "rbxassetid://9114223141"
    sound.Volume = 1.5
    sound.PlayOnRemove = true
    sound:Destroy()
end

-- ==================== ลูปหลัก ====================
task.spawn(function()
    while task.wait(0.08) do
        local success = pcall(function()
            local myPlot = getMyPlot()

            if not myPlot then
                timerLabel.Text = "❌ หาแปลงไม่เจอ"
                statusLabel.Text = "ยังไม่พบแปลงของคุณ"
                timerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
                stroke.Color = Color3.fromRGB(255, 80, 80)
                return
            end

            local timerValue, foundName = findAnyTimer(myPlot)

            if not timerValue then
                timerLabel.Text = "🌱 ยังไม่มีต้นไม้"
                statusLabel.Text = "ปลูกต้นไม้แล้วรอสักครู่..."
                timerLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
                stroke.Color = Color3.fromRGB(100, 100, 100)
                return
            end

            local timeLeft = tonumber(timerValue.Value) or 0

            if timeLeft > 0 then
                timerLabel.Text = string.format("⚡ %.1f วินาที", timeLeft)
                statusLabel.Text = "พบ: " .. tostring(foundName)
            else
                timerLabel.Text = "⚡ ฟ้าผ่าแล้ว / พร้อมเก็บ"
                statusLabel.Text = "พบ: " .. tostring(foundName)
            end

            if timeLeft <= 3 and timeLeft > 0 then
                timerLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
                stroke.Color = Color3.fromRGB(255, 50, 50)
                timerLabel.TextSize = 22

                if tick() - lastNotified > 2.5 then
                    sendNotification(timeLeft)
                    lastNotified = tick()
                end
            elseif timeLeft <= 7 then
                timerLabel.TextColor3 = Color3.fromRGB(255, 170, 0)
                stroke.Color = Color3.fromRGB(255, 170, 0)
                timerLabel.TextSize = 18
            else
                timerLabel.TextColor3 = Color3.fromRGB(0, 255, 120)
                stroke.Color = Color3.fromRGB(0, 200, 255)
                timerLabel.TextSize = 18
            end
        end)

        if not success then
            timerLabel.Text = "⚠️ เกิดข้อผิดพลาด"
            statusLabel.Text = ""
        end
    end
end)

print("✅ Lightning Timer Deep Search Loaded")
