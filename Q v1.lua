-- [[ GREEDY GROWERS LIGHTNING TIMER - IMPROVED ]]
-- ระบบตรวจจับและแจ้งเตือนเวลาสายฟ้าผ่า (แม่นยำ + UI สวย)

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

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

local corner = Instance.new("UICorner", mainFrame)
corner.CornerRadius = UDim.new(0, 12)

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

-- ทำให้ลากได้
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

-- ==================== ฟังก์ชันหลัก ====================

local function getMyPlot()
    local plots = workspace:FindFirstChild("Plots")
    if not plots then return nil end
    
    for _, plot in pairs(plots:GetChildren()) do
        local owner = plot:FindFirstChild("Owner")
        if owner and (owner.Value == LocalPlayer.Name or owner.Value == LocalPlayer) then
            return plot
        end
    end
    return nil
end

local function findTimerValue(tree)
    if not tree then return nil end
    
    -- รายชื่อตัวแปรที่อาจเป็นตัวจับเวลา (ครอบคลุมหลายเวอร์ชันของเกม)
    local possibleNames = {
        "LightningTime",
        "TimeLeft",
        "StrikeTimer",
        "LightningTimer",
        "Timer",
        "StrikeTime",
        "NextStrike",
        "LightningCountdown"
    }
    
    for _, name in ipairs(possibleNames) do
        local val = tree:FindFirstChild(name)
        if val and (val:IsA("NumberValue") or val:IsA("IntValue") or val:IsA("NumberValue")) then
            return val
        end
    end
    
    -- ถ้าไม่เจอ ลองค้นหาแบบลึก
    for _, child in pairs(tree:GetDescendants()) do
        if (child:IsA("NumberValue") or child:IsA("IntValue")) then
            local lowerName = string.lower(child.Name)
            if string.find(lowerName, "light") or string.find(lowerName, "strike") or string.find(lowerName, "timer") or string.find(lowerName, "time") then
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
    
    -- เล่นเสียงเตือน
    local sound = Instance.new("Sound", workspace)
    sound.SoundId = "rbxassetid://9114223141"
    sound.Volume = 1.5
    sound.PlayOnRemove = true
    sound:Destroy()
end

-- ==================== ลูปหลัก ====================
local currentColor = Color3.fromRGB(0, 255, 100)

task.spawn(function()
    while task.wait(0.05) do
        local success, err = pcall(function()
            local myPlot = getMyPlot()
            
            if not myPlot then
                timerLabel.Text = "❌ หาแปลงไม่เจอ"
                timerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
                stroke.Color = Color3.fromRGB(255, 80, 80)
                return
            end
            
            local currentTree = myPlot:FindFirstChild("CurrentTree") or myPlot:FindFirstChild("Tree")
            local timerValue = findTimerValue(currentTree)
            
            if not timerValue then
                timerLabel.Text = "🌱 ยังไม่มีต้นไม้"
                timerLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
                stroke.Color = Color3.fromRGB(100, 100, 100)
                return
            end
            
            local timeLeft = tonumber(timerValue.Value) or 0
            
            -- อัปเดตข้อความ
            if timeLeft > 0 then
                timerLabel.Text = string.format("⚡ %.1f วินาที", timeLeft)
            else
                timerLabel.Text = "⚡ ฟ้าผ่าแล้ว!"
            end
            
            -- เปลี่ยนสีตามเวลา
            if timeLeft <= 3 then
                timerLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
                stroke.Color = Color3.fromRGB(255, 50, 50)
                timerLabel.TextSize = 24
                
                -- แจ้งเตือนทุก 2.5 วินาที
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

print("✅ Greedy Growers Lightning Timer (Improved) Loaded!")
