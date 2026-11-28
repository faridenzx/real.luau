--c

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"))()

if licen_key ~= "Sudhanshu" then
    game.Players.LocalPlayer:Kick("Key Wrong ...")
    return
end

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function Notify(text, duration)
    Fluent:Notify({
        Title = "Darker Hub",
        Content = text,
        Duration = duration or 3
    })
end

local C = Color3.fromRGB
local CUSTOM_THEMES = {
    {"Dark Neon Red", {
        Accent = C(255, 0, 51),

        AcrylicMain = C(10, 0, 0),
        AcrylicBorder = C(110, 0, 25),
        AcrylicGradient = ColorSequence.new(C(40, 0, 8), C(12, 0, 2)),
        AcrylicNoise = 0.94,

        TitleBarLine = C(90, 0, 20),
        Tab = C(150, 40, 60),

        Element = C(120, 20, 35),
        ElementBorder = C(51, 0, 10),
        InElementBorder = C(100, 15, 30),
        ElementTransparency = 0.85,

        ToggleSlider = C(150, 40, 60),
        ToggleToggled = C(0, 0, 0),

        SliderRail = C(150, 40, 60),

        DropdownFrame = C(170, 60, 80),
        DropdownHolder = C(26, 5, 5),
        DropdownBorder = C(51, 0, 10),
        DropdownOption = C(150, 40, 60),

        Keybind = C(150, 40, 60),

        Input = C(170, 60, 80),
        InputFocused = C(15, 0, 3),
        InputIndicator = C(190, 70, 90),

        Dialog = C(26, 5, 5),
        DialogHolder = C(18, 2, 3),
        DialogHolderLine = C(51, 0, 10),
        DialogButton = C(26, 5, 5),
        DialogButtonBorder = C(110, 15, 30),
        DialogBorder = C(90, 10, 25),
        DialogInput = C(40, 8, 12),
        DialogInputLine = C(200, 60, 80),

        Text = C(255, 255, 255),
        SubText = C(190, 150, 155),

        Hover = C(150, 40, 60),
        HoverChange = 0.05,
    }},
}

local function InjectThemes()
    if not getgc then return false end

    for _, t in ipairs(getgc(true)) do
        if type(t) == "table"
        and rawget(t, "Names") == Fluent.Themes
        and rawget(t, "Dark") then

            local oldNames, isCustom = {}, {}
            for _, name in ipairs(t.Names) do
                table.insert(oldNames, name)
            end
            table.clear(t.Names)

            for _, item in ipairs(CUSTOM_THEMES) do
                local name, data = item[1], item[2]
                data.Name = name
                t[name] = data
                isCustom[name] = true
                table.insert(t.Names, name)
            end

            for _, name in ipairs(oldNames) do
                if not isCustom[name] then
                    table.insert(t.Names, name)
                end
            end

            return true
        end
    end
    return false
end

local ThemeOK = InjectThemes()
local ThemeName = ThemeOK and CUSTOM_THEMES[1][1] or "Dark"
if not ThemeOK then
    Notify("ใส่ธีม Dark Neon Red ไม่สำเร็จ (executor อาจไม่รองรับ getgc)", 6)
end

local Krypt = {}
Krypt.__index = Krypt

local MacroData = {}
local Recording = false
local Playing = false
local RecordStart = 0

local Folder = "Darker Hub"
local MacroFolder = Folder .. "/Macro"
local SettingsFolder = Folder .. "/Settings"
local SettingsFile = SettingsFolder .. "/skibi-defense.json"

if not isfolder(Folder) then makefolder(Folder) end
if not isfolder(MacroFolder) then makefolder(MacroFolder) end
if not isfolder(SettingsFolder) then makefolder(SettingsFolder) end

----------------------------------------------------------------
-- SaveSettings System
----------------------------------------------------------------
local SavedSettings = {}

local function LoadSettings()
    if isfile(SettingsFile) then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(readfile(SettingsFile))
        end)
        if ok and type(data) == "table" then
            SavedSettings = data
        end
    end
end

local function SaveSettings()
    local data = {}
    for key, opt in pairs(Fluent.Options) do
        pcall(function()
            if opt.Type == "Toggle" then
                data[key] = { Type = "Toggle", Value = opt.Value }
            elseif opt.Type == "Dropdown" then
                data[key] = { Type = "Dropdown", Value = opt.Value }
            elseif opt.Type == "Slider" then
                data[key] = { Type = "Slider", Value = opt.Value }
            elseif opt.Type == "Input" then
                data[key] = { Type = "Input", Value = opt.Value }
            end
        end)
    end
    pcall(function()
        writefile(SettingsFile, HttpService:JSONEncode(data))
    end)
end

local function ApplySettings()
    if not SavedSettings or not next(SavedSettings) then return end
    for key, info in pairs(SavedSettings) do
        pcall(function()
            local opt = Fluent.Options[key]
            if opt then
                opt:SetValue(info.Value)
            end
        end)
    end
end

-- Hook into Fluent.Options to auto-save on any change
local function HookAutoSave()
    for key, opt in pairs(Fluent.Options) do
        pcall(function()
            if opt.OnChanged then
                local origCallback = opt._DarkerAutoSaveHooked
                if not origCallback then
                    opt._DarkerAutoSaveHooked = true
                    opt:OnChanged(function()
                        task.defer(SaveSettings)
                    end)
                end
            end
        end)
    end
end

LoadSettings()

local mt = getrawmetatable(game)
setreadonly(mt, false)

local oldNamecall = mt.__namecall
mt.__namecall = function(self, ...)
    local Method = getnamecallmethod()
    local Args = {...}

    if Method == "FireServer" and Recording then
        if self == ReplicatedStorage.GAME_START.readyButton and LocalPlayer.PlayerGui.StartUI:FindFirstChild('Frame') and LocalPlayer.PlayerGui.StartUI.Frame:FindFirstChild('Labels') and  LocalPlayer.PlayerGui.StartUI.Frame.Labels:FindFirstChild('startbutton') then
            table.insert(MacroData, {
                Type = "Start Game",
                Ready_Map = Args[1],
                Timestamp = os.clock() - RecordStart
            })

        elseif self == ReplicatedStorage.Event.placeTower then
            local CF = Args[2]
            table.insert(MacroData, {
                Type = "Place Unit",
                NameUnit = Args[1],
                CFrameUnit = {
                    CF.X, CF.Y, CF.Z,
                    CF.RightVector.X, CF.RightVector.Y, CF.RightVector.Z,
                    CF.UpVector.X,    CF.UpVector.Y,    CF.UpVector.Z,
                    CF.LookVector.X,  CF.LookVector.Y,  CF.LookVector.Z
                },
                OtherUnit = Args[3],
                Timestamp = os.clock() - RecordStart
            })

        elseif self == ReplicatedStorage.Event.UpgradeTower then
            table.insert(MacroData, {
                Type = "Upgrade Unit",
                UnitNum = Args[1],
                Timestamp = os.clock() - RecordStart
            })

        elseif self == ReplicatedStorage.Event.RemoveTower then
            table.insert(MacroData, {
                Type = "Remove Unit",
                UnitNum = Args[1],
                Timestamp = os.clock() - RecordStart
            })

        elseif self == ReplicatedStorage.Event.waveSkip then
            table.insert(MacroData, {
                Type = "Wave Skip",
                Value = Args[1],
                Timestamp = os.clock() - RecordStart
            })
        elseif self == ReplicatedStorage.Game.Speed.Change then
            table.insert(MacroData, {
                Type = "Speed Wave",
                Value = Args[1],
                Timestamp = os.clock() - RecordStart
            })
        end
    end

    return oldNamecall(self, ...)
end

function Krypt:StartRecord()
    table.clear(MacroData)
    RecordStart = os.clock()
    Recording = true
    print("Recording Started")
end

function Krypt:StopRecord(Name)
    Recording = false

    if not Name or Name:gsub("%s+", "") == "" then
        return Notify("ใส่ชื่อไฟล์ก่อนหยุด Record", 2)
    end

    local Path = MacroFolder .. "/" .. Name .. ".json"
    local Success, Result = pcall(function()
        writefile(Path, HttpService:JSONEncode(MacroData))
    end)

    if Success then
        Notify("Macro Saved! (" .. #MacroData .. " events)", 2)
    else
        Notify("Save Failed: " .. tostring(Result), 3)
    end
end

function Krypt:ExecuteEvent(Event)
    if Event.Type == "Start Game" then
        ReplicatedStorage.GAME_START.readyButton:FireServer(Event.Ready_Map)

    elseif Event.Type == "Place Unit" then
        local C = Event.CFrameUnit
        local CF = CFrame.new(
            C[1],  C[2],  C[3],
            C[4],  C[5],  C[6],
            C[7],  C[8],  C[9],
            C[10], C[11], C[12]
        )
        ReplicatedStorage.Event.placeTower:FireServer(Event.NameUnit, CF, Event.OtherUnit)

    elseif Event.Type == "Upgrade Unit" then
        ReplicatedStorage.Event.UpgradeTower:FireServer(Event.UnitNum)

    elseif Event.Type == "Remove Unit" then
        ReplicatedStorage.Event.RemoveTower:FireServer(Event.UnitNum)

    elseif Event.Type == "Wave Skip" then
        ReplicatedStorage.Event.waveSkip:FireServer(Event.Value)
    elseif Event.Type == "Speed Wave" then
        ReplicatedStorage.Game.Speed.Change:FireServer(Event.Value)
    end
end

function Krypt:RefreshMacroList()
    local Out = {}
    for _, File in ipairs(listfiles(MacroFolder)) do
        if File:sub(-5) == ".json" then
            local name = File:match("([^/\\]+)%.json$")
            if name then table.insert(Out, name) end
        end
    end
    return Out
end

function Krypt:LoadMacro(Name)
    local Path = MacroFolder .. "/" .. Name .. ".json"
    if not isfile(Path) then return nil end
    local OK, Result = pcall(function()
        return HttpService:JSONDecode(readfile(Path))
    end)
    return OK and Result or nil
end

----------------------------------------------------------------
-- Window / Tabs
----------------------------------------------------------------
local Window = Fluent:CreateWindow({
    Title = "Darker Hub",
    SubTitle = "Skibi Defense",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true,
    Theme = ThemeName,
    MinimizeKey = Enum.KeyCode.LeftControl
})

local Tabs = {
    Macro    = Window:AddTab({ Title = "Macro", Icon = "play" }),
    Lobby    = Window:AddTab({ Title = "Lobby", Icon = "door-open" }),
    Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
}

local Options = Fluent.Options

----------------------------------------------------------------
-- Toggle UI Button (floating + draggable + logo)
----------------------------------------------------------------
local LOGO = "https://raw.githubusercontent.com/faridenx/dsdsdsada/refs/heads/main/logo.jpg" -- ลิงก์รูป หรือ "rbxassetid://123456789"
local ACCENT = Color3.fromRGB(255, 0, 51)

local function GetGuiParent()
    if gethui then return gethui() end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok then return cg end
    return player:WaitForChild("PlayerGui")
end

local ToggleGui = Instance.new("ScreenGui")
ToggleGui.Name = "DarkerHubToggle"
ToggleGui.ResetOnSpawn = false
ToggleGui.IgnoreGuiInset = true
ToggleGui.DisplayOrder = 999
ToggleGui.Parent = GetGuiParent()

local ToggleBtn = Instance.new("ImageButton")
ToggleBtn.Name = "ToggleButton"
ToggleBtn.Size = UDim2.fromOffset(50, 50)
ToggleBtn.Position = UDim2.new(0, 20, 0.5, -25)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(15, 0, 3)
ToggleBtn.BackgroundTransparency = 0.1
ToggleBtn.AutoButtonColor = false
ToggleBtn.Image = ""
ToggleBtn.ScaleType = Enum.ScaleType.Fit
ToggleBtn.Parent = ToggleGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = ToggleBtn

local Stroke = Instance.new("UIStroke")
Stroke.Color = ACCENT
Stroke.Thickness = 2
Stroke.Parent = ToggleBtn

-- ตัวอักษรสำรอง แสดงระหว่างโหลดรูป หรือถ้าโหลดรูปไม่สำเร็จ
local FallbackLabel = Instance.new("TextLabel")
FallbackLabel.Size = UDim2.fromScale(1, 1)
FallbackLabel.BackgroundTransparency = 1
FallbackLabel.Text = "D"
FallbackLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
FallbackLabel.Font = Enum.Font.GothamBold
FallbackLabel.TextSize = 26
FallbackLabel.Parent = ToggleBtn

-- โหลดโลโก้จากลิงก์ (ดาวน์โหลดเก็บเป็นไฟล์ แล้วใช้ getcustomasset) หรือจาก rbxassetid
local function SetLogo(img, src)
    if src:match("^https?://") then
        local ok = pcall(function()
            local name = "DarkerHub_logo_" .. src:gsub("%W", ""):sub(-30) .. ".png"
            if not isfile(name) then
                writefile(name, game:HttpGet(src))
            end
            img.Image = getcustomasset(name)
        end)
        return ok
    end
    img.Image = src
    return true
end

task.spawn(function()
    if SetLogo(ToggleBtn, LOGO) then
        FallbackLabel.Visible = false
    end
end)

-- สลับเปิด/ปิด UI
local function ToggleUI()
    local root = Window.Root
    if root then
        root.Visible = not root.Visible
        Window.Minimized = not root.Visible
    elseif Fluent.GUI then
        Fluent.GUI.Enabled = not Fluent.GUI.Enabled
    else
        pcall(function() Window:Minimize() end)
    end
end

-- ลากปุ่ม (แยกระหว่างคลิกกับลาก)
local dragging, dragStart, startPos, moved = false, nil, nil, false

ToggleBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        moved = false
        dragStart = input.Position
        startPos = ToggleBtn.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement
    or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - dragStart
        if delta.Magnitude > 5 then moved = true end
        if moved then
            ToggleBtn.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if (input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch) and dragging then
        dragging = false
        if not moved then
            ToggleUI()
            task.spawn(function()
                TweenService:Create(ToggleBtn, TweenInfo.new(0.1), { Size = UDim2.fromOffset(44, 44) }):Play()
                task.wait(0.1)
                TweenService:Create(ToggleBtn, TweenInfo.new(0.1), { Size = UDim2.fromOffset(50, 50) }):Play()
            end)
        end
    end
end)

Tabs.Macro:AddParagraph({
    Title = "Macro",
    Content = "เลือกไฟล์ก่อน แล้วค่อยเปิด Record หรือ Play"
})

local MacroList = Tabs.Macro:AddDropdown("SaveMacro_List", {
    Title = "File List",
    Values = Krypt:RefreshMacroList(),
    Multi = false
})

Tabs.Macro:AddInput("SaveMacro_Name", {
    Title = "File Name",
    Default = "",
    Placeholder = "ชื่อไฟล์ macro",
    Numeric = false,
    Finished = false
})

Tabs.Macro:AddButton({
    Title = "Create File",
    Description = "สร้างไฟล์ macro ใหม่",
    Callback = function()
        local Name = Options.SaveMacro_Name.Value

        if not Name or Name:gsub("%s+", "") == "" then
            return Notify("Invalid File Name", 2)
        end

        local Path = MacroFolder .. "/" .. Name .. ".json"
        if isfile(Path) then
            return Notify("File Already Exists!", 2)
        end

        writefile(Path, "[]")
        task.wait(0.1)

        MacroList:SetValues(Krypt:RefreshMacroList())
        MacroList:SetValue(Name)
        Notify("Created: " .. Name, 2)
    end
})

Tabs.Macro:AddButton({
    Title = "Refresh List",
    Callback = function()
        MacroList:SetValues(Krypt:RefreshMacroList())
    end
})

local RecordToggle = Tabs.Macro:AddToggle("Record_Macro", { Title = "Record Macro", Default = false })
local PlayToggle   = Tabs.Macro:AddToggle("Play_Macro",   { Title = "Play Macro",   Default = false })
local ReturnLobby  = Tabs.Macro:AddToggle("Return_Lobby", { Title = "Return Lobby", Default = false })
local Replay        = Tabs.Macro:AddToggle("Replay_Game", { Title = "Replay Game", Default = false })

function fireclickbutton(button)
    if not button then return end
    xpcall(function()
        local VisibleUI = playerGui:FindFirstChild("_") or Instance.new("Frame")
        VisibleUI.Name = "_"
        VisibleUI.BackgroundTransparency = 1
        VisibleUI.Parent = playerGui
        playerGui.SelectionImageObject = VisibleUI
        GuiService.SelectedObject = button
        VirtualInputManager:SendKeyEvent(true, 'Return', false, game)
        VirtualInputManager:SendKeyEvent(false, 'Return', false, game)
    end, warn)
end
task.spawn(function()
    while not Fluent.Unloaded do
        pcall(function()
            local currentReplay = Options.Replay_Game.Value
            local currentReturn = Options.Return_Lobby.Value

            if playerGui:FindFirstChild('GameEnded').Enabled == true then
                if currentReplay then
                    fireclickbutton(playerGui:FindFirstChild('GameEnded'):FindFirstChild('Frame').replay)
                elseif currentReturn then
                    fireclickbutton(playerGui:FindFirstChild('GameEnded'):FindFirstChild('Frame').back)
                end
            end
        end)

        task.wait(0.1)
    end
end)

task.spawn(function()
    local lastState = false
    while not Fluent.Unloaded do
        local currentState = Options.Record_Macro.Value
        
        if currentState ~= lastState then
            lastState = currentState
            
            if currentState then
                if not Recording then
                    Krypt:StartRecord()
                end
            else
                if Recording then
                    local Name = Options.SaveMacro_List.Value
                    print("Saving:", Name)
                    Krypt:StopRecord(Name)
                end
            end
        end
        
        task.wait(0.1)
    end
end)
task.spawn(function()
    local lastState = false
    while not Fluent.Unloaded do
        local currentState = Options.Play_Macro.Value

        if currentState ~= lastState then
            lastState = currentState

            if currentState then
                if not Playing then
                    local Name = Options.SaveMacro_List.Value
                    if not Name then
                        Options.Play_Macro:SetValue(false)
                        Notify("Please select a Macro", 2)
                    else
                        local Data = Krypt:LoadMacro(Name)
                        if not Data or #Data == 0 then
                            Options.Play_Macro:SetValue(false)
                            Notify("Failed to load Macro", 2)
                        else
                            Playing = true
                            Notify("Macro Started! (" .. #Data .. " events)", 2)

                            task.spawn(function()
                                local StartTime = os.clock()
                                for _, Event in ipairs(Data) do
                                    if not Playing then break end
                                    local Wait = Event.Timestamp - (os.clock() - StartTime)
                                    if Wait > 0 then task.wait(Wait) end
                                    if not Playing then break end
                                    pcall(function() Krypt:ExecuteEvent(Event) end)
                                end

                                local Finished = Playing
                                Playing = false
                                -- Options.Play_Macro:SetValue(false)
                                if Finished then Notify("Macro Finished!", 2) end
                            end)
                        end
                    end
                end
            else
                if Playing then
                    Playing = false
                    Notify("Macro Stopped!", 2)
                end
            end
        end

        task.wait(0.1)
    end
end)

Tabs.Lobby:AddDropdown("AutoJoin_Mode", {
    Title = "Select Mode",
    Values = { "Nightmare", "Endless" },
    Multi = false,
    Default = 1
})

Tabs.Lobby:AddDropdown("AutoJoin_Endless", {
    Title = "Select Endless",
    Values = { "Normal", "Roguelite" },
    Multi = false,
    Default = 1
})

Tabs.Lobby:AddDropdown("AutoJoin_Chapter", {
    Title = "Select Chapter",
    Values = { "Chapter 1", "Chapter 1.5", "Chapter 2", "Chapter 3", "Chapter 4", "Chapter 5", "Chapter 6", "Chapter 7", "Chapter 8", "Chapter 9" },
    Multi = false,
    Default = 1
})

Tabs.Lobby:AddToggle("AutoJoin_Toggle", { Title = "Auto Join", Default = false })

task.spawn(function()
    while not Fluent.Unloaded do
        pcall(function()
            if Options.AutoJoin_Toggle.Value and game.PlaceId == 14279693118 then
                local Mode = Options.AutoJoin_Mode.Value
                if Mode == nil then
                    return Notify("Please select a mode", 2)
                end

                if Mode == "Endless" then
                    ReplicatedStorage.Events.createServer:InvokeServer(Options.AutoJoin_Endless.Value)
                elseif Mode == "Nightmare" then
                    ReplicatedStorage.Events.createServer:InvokeServer(Options.AutoJoin_Chapter.Value)
                end

                task.wait(1.5)
                ReplicatedStorage.Events.start:FireServer(false)
            end
        end)
        task.wait(3)
    end
end)

Tabs.Settings:AddButton({
    Title = "Destroy UI",
    Callback = function()
        ToggleGui:Destroy()
        pcall(function() Fluent:Destroy() end)
        pcall(function() Fluent.GUI:Destroy() end)
        pcall(function() game:GetService("CoreGui"):FindFirstChild("Fluent"):Destroy() end)
    end
})

SaveManager:SetLibrary(Fluent)
InterfaceManager:SetLibrary(Fluent)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})

InterfaceManager:SetFolder("DarkerHub")
SaveManager:SetFolder("DarkerHub/skibi-defense")

if InterfaceManager.Settings then
    InterfaceManager.Settings.Theme = ThemeName
end

InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)

Window:SelectTab(1)
task.spawn(function()
    task.wait(1)
    if ThemeOK then
        pcall(function()
            Fluent:SetTheme(ThemeName)
        end)
        pcall(function()
            Window:SetTheme(ThemeName)
        end)
        pcall(function()

            if Fluent.Themes and Fluent.Themes[ThemeName] then
                Fluent.Theme = Fluent.Themes[ThemeName]
                Fluent:UpdateTheme()
            end
        end)
    end
end)
Fluent:Notify({
    Title = "Darker Hub",
    Content = "The script has been loaded.",
    Duration = 8
})

SaveManager:LoadAutoloadConfig()

-- Apply saved settings and hook auto-save
task.defer(function()
    task.wait(0.5)
    ApplySettings()
    task.wait(0.3)
    HookAutoSave()
    Notify("Settings Loaded!", 2)
end)

player.Idled:Connect(function()
    local VU = game:GetService("VirtualUser")
    VU:CaptureController()
    VU:ClickButton2(Vector2.new())
end)
