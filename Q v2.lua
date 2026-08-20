-- [[ GREEDY GROWERS LIGHTNING TIMER - FIXED PLOT DETECTION ]]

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
mainFrame.Size = UDim2.new(0, 230, 0, 70)
mainFrame.Position = UDim2.new(1, -250, 0.38, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
mainFrame.BackgroundTransparency = 0.15
mainFrame.BorderSizePixel = 0
mainFrame.Parent = gui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 12)

local stroke = Instance.new("UIStroke", mainFrame)
stroke.Thickness = 2
stroke.Color = Color3.fromRGB(0, 200, 255)
stroke.Transparency = 0.3

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 22)
title.Position = UDim2.new(0, 0, 0, 4)
title.BackgroundTransparency = 1
title.Text = "⚡ LIGHTNING TIMER"
title.TextColor3 = Color3.fromRGB(0, 220, 255)
title.TextSize = 13
title.Font = Enum.Font.GothamBold
title.Parent = mainFrame

local timerLabel = Instance.new("TextLabel")
timerLabel.Size = UDim2.new(1, -16, 0, 36)
timerLabel.Position = UDim2.new(0, 8, 0, 26)
timerLabel.BackgroundTransparency = 1
timerLabel.Text = "กำลังค้นหา..."
timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
timerLabel.TextSize = 20
timerLabel.Font = Enum.Font.GothamBold
timerLabel.TextXAlignment = Enum.TextXAlignment.Center
timerLabel.Parent = mainFrame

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

-- ==================== หาแปลง (แบบใหม่ที่ถูกต้อง) ====================
local function getMyPlot()
    -- วิธีที่ 1: โครงสร้างใหม่ของเกม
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

    -- วิธีที่ 2: เผื่อเกมใช้ชื่ออื่น
    local plots = workspace:FindFirstChild("Plots") or workspace:FindFirstChild("PlayerPlots")
    if plots then
        for _, plot in pairs(plots:GetChildren()) do
            local owner = plot:FindFirstChild("Owner")
            if owner then
                if owner.Value == LocalPlayer.Name or owner.Value == LocalPlayer or owner.Value == LocalPlayer.UserId then
                    return plot
                end
            end
            if plot:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
                return plot
            end
        end
    end

    return nil
end

-- หาตัวจับเวลาสายฟ้า
local function findTimerValue(tree)
    if not tree then return nil end

    local possibleNames = {
        "LightningTime", "TimeLeft", "StrikeTimer", "LightningTimer",
        "Timer", "StrikeTime", "NextStrike", "LightningCountdown", "Countdown"
    }

    for _, name in ipairs(possibleNames) do
        local val = tree:FindFirstChild(name)
        if val and (val:IsA("NumberValue") or val:IsA("IntValue")) then
            return val
        end
    end

    -- ค้นหาแบบลึก
    for _, child in pairs(tree:GetDescendants()) do
        if child:IsA("NumberValue") or child:IsA("IntValue") then
            local lower = string.lower(child.Name)
            if string.find(lower, "light") or string.find(lower, "strike") or string.find(lower, "timer") or string.find(lower, "time") or string.find(lower, "count") then
                return child
            end
        end
    end

    return nil
end

local lastNotified = 0
local function sendNotification(timeLeft)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "⚠️ เตือนภัยสายฟ้า!",
            Text = string.format("ฟ้าจะผ่าใน %.1f วินาที! รีบเก็บเกี่ยว!", timeLeft),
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
    while task.wait(0.05) do
        local success = pcall(function()
            local myPlot = getMyPlot()

            if not myPlot then
                timerLabel.Text = "❌ หาแปลงไม่เจอ"
                timerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
                stroke.Color = Color3.fromRGB(255, 80, 80)
                return
            end

            -- หาต้นไม้ (ชื่ออาจเป็น PlotTree_xxx หรือ CurrentTree)
            local currentTree = nil
            for _, child in pairs(myPlot:GetChildren()) do
                if child.Name:match("PlotTree") or child.Name == "CurrentTree" or child.Name == "Tree" then
                    currentTree = child
                    break
                end
            end

            -- ถ้ายังไม่เจอ ลองหาจาก Descendants
            if not currentTree then
                for _, child in pairs(myPlot:GetDescendants()) do
                    if child.Name:match("PlotTree") or child.Name == "CurrentTree" then
                        currentTree = child
                        break
                    end
                end
            end

            local timerValue = findTimerValue(currentTree)

            if not timerValue then
                timerLabel.Text = "🌱 ยังไม่มีต้นไม้ / ไม่มีตัวจับเวลา"
                timerLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
                stroke.Color = Color3.fromRGB(100, 100, 100)
                return
            end

            local timeLeft = tonumber(timerValue.Value) or 0

            if timeLeft > 0 then
                timerLabel.Text = string.format("⚡ %.1f วินาที", timeLeft)
            else
                timerLabel.Text = "⚡ ฟ้าผ่าแล้ว!"
            end

            if timeLeft <= 3 then
                timerLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
                stroke.Color = Color3.fromRGB(255, 50, 50)
                timerLabel.TextSize = 24

                if tick() - lastNotified > 2.5 then
                    sendNotification(timeLeft)
                    lastNotified = tick()
                end
            elseif timeLeft <= 7 then
                timerLabel.TextColor3 = Color3.fromRGB(255, 170, 0)
                stroke.Color = Color3.fromRGB(255, 170, 0)
                timerLabel.TextSize = 20
            else
                timerLabel.TextColor3 = Color3.fromRGB(0, 255, 120)
                stroke.Color = Color3.fromRGB(0, 200, 255)
                timerLabel.TextSize = 20
            end
        end)

        if not success then
            timerLabel.Text = "⚠️ เกิดข้อผิดพลาด"
            timerLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
        end
    end
end)

print("✅ Lightning Timer Fixed - รองรับโครงสร้างใหม่ของเกม")
