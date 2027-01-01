
--[[
    UNIT SNIPER v1.0
    Marketplace Watchlist
    Four independent price limits
    Scan interval: 2 seconds
    No automatic purchases
]]

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("UnitSniper")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "UnitSniper"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local panel = create("Frame", {
    Size = UDim2.fromOffset(350, 430),
    Position = UDim2.new(0.5, -175, 0.5, -215),
    BackgroundColor3 = Color3.fromRGB(24, 27, 35),
    BorderSizePixel = 0
}, gui)

create("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)

local top = create("Frame", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = Color3.fromRGB(35, 41, 54),
    BorderSizePixel = 0
}, panel)

create("UICorner", {CornerRadius = UDim.new(0, 12)}, top)

create("TextLabel", {
    Size = UDim2.new(1, -50, 1, 0),
    Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1,
    Text = "UNIT SNIPER  |  v1.0",
    TextColor3 = Color3.new(1,1,1),
    TextSize = 16,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
}, top)

local close = create("TextButton", {
    Size = UDim2.fromOffset(35, 35),
    Position = UDim2.new(1, -39, 0, 3),
    Text = "X",
    TextColor3 = Color3.new(1,1,1),
    BackgroundColor3 = Color3.fromRGB(170, 55, 55),
    Font = Enum.Font.GothamBold,
    TextSize = 14
}, top)

create("UICorner", {CornerRadius = UDim.new(0, 8)}, close)
close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

-- Drag panel
local dragging, dragStart, startPos

top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = panel.Position
    end
end)

top.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

game:GetService("UserInputService").InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

local function label(text, y)
    return create("TextLabel", {
        Size = UDim2.new(1, -24, 0, 22),
        Position = UDim2.fromOffset(12, y),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Color3.fromRGB(210, 215, 225),
        TextSize = 12,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left
    }, panel)
end

local function textbox(placeholder, y)
    local box = create("TextBox", {
        Size = UDim2.new(1, -24, 0, 34),
        Position = UDim2.fromOffset(12, y),
        BackgroundColor3 = Color3.fromRGB(40, 45, 57),
        TextColor3 = Color3.new(1,1,1),
        PlaceholderColor3 = Color3.fromRGB(150,155,165),
        PlaceholderText = placeholder,
        Text = "",
        TextSize = 13,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false
    }, panel)

    create("UICorner", {CornerRadius = UDim.new(0, 7)}, box)
    return box
end

label("Название юнита", 52)
local nameBox = textbox("Например: Upgraded Titan Drill Man", 75)

label("Максимальные цены по категориям", 116)

local limits = {}
local categories = {
    {"Regular", 143},
    {"Duped", 180},
    {"Shiny", 217},
    {"Shiny Duped", 254}
}

for _, info in ipairs(categories) do
    local name, y = info[1], info[2]

    create("TextLabel", {
        Size = UDim2.fromOffset(125, 30),
        Position = UDim2.fromOffset(14, y),
        BackgroundTransparency = 1,
        Text = name,
        TextColor3 = Color3.fromRGB(220,225,235),
        TextSize = 12,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left
    }, panel)

    local box = create("TextBox", {
        Size = UDim2.fromOffset(190, 29),
        Position = UDim2.fromOffset(145, y),
        BackgroundColor3 = Color3.fromRGB(40,45,57),
        TextColor3 = Color3.new(1,1,1),
        PlaceholderText = "0 = отключено",
        Text = "0",
        TextSize = 12,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false
    }, panel)

    create("UICorner", {CornerRadius = UDim.new(0,6)}, box)
    limits[name] = box
end

local add = create("TextButton", {
    Size = UDim2.new(1, -24, 0, 34),
    Position = UDim2.fromOffset(12, 294),
    BackgroundColor3 = Color3.fromRGB(45, 105, 180),
    Text = "+ ADD TO WATCHLIST",
    TextColor3 = Color3.new(1,1,1),
    TextSize = 13,
    Font = Enum.Font.GothamBold
}, panel)

create("UICorner", {CornerRadius = UDim.new(0,7)}, add)

local toggle = create("TextButton", {
    Size = UDim2.new(1, -24, 0, 34),
    Position = UDim2.fromOffset(12, 335),
    BackgroundColor3 = Color3.fromRGB(45, 135, 85),
    Text = "START SCANNING",
    TextColor3 = Color3.new(1,1,1),
    TextSize = 13,
    Font = Enum.Font.GothamBold
}, panel)

create("UICorner", {CornerRadius = UDim.new(0,7)}, toggle)

local status = label("Status: stopped", 376)
local results = label("Watchlist: empty", 399)

local watchlist = {}
local running = false

local function getMarketplace()
    local lobby = playerGui:FindFirstChild("Lobby")
    local market = lobby and lobby:FindFirstChild("MarketplaceFrame")
    local main = market and market:FindFirstChild("MarketplaceMain")
    local frame = main and main:FindFirstChild("MainFrame")
    local menu = frame and frame:FindFirstChild("BuyMenu")
    return menu and menu:FindFirstChild("AllUnits")
end

local function parsePrice(value)
    if not value then return nil end

    local s = tostring(value):lower()
        :gsub(",", "")
        :gsub("%$", "")
        :gsub("%s+", "")

    local number, suffix = s:match("([%d%.]+)([kmbtq]?)")
    number = tonumber(number)

    if not number then return nil end

    local multipliers = {
        k = 1e3,
        m = 1e6,
        b = 1e9,
        t = 1e12,
        q = 1e15
    }

    return number * (multipliers[suffix] or 1)
end

local function findCard(unitName)
    local folder = getMarketplace()
    if not folder then return nil end

    for _, card in ipairs(folder:GetChildren()) do
        if card.Name == "UnitFrame" then
            local main = card:FindFirstChild("MainFrame")
            local info = main and main:FindFirstChild("UnitInfo")
            local name = info and info:FindFirstChild("UnitName")

            if name and name.Text == unitName then
                return card
            end
        end
    end
end

local function getCategory(card)
    local main = card:FindFirstChild("MainFrame")
    if not main then return nil end

    local shiny = false
    local overlay = main:FindFirstChild("ShineyOverlay")

    if overlay then
        shiny = overlay.Visible
    end

    local duped = main:FindFirstChild("Duped")
    local isDuped = duped and duped.Visible or false

    if shiny and isDuped then return "Shiny Duped" end
    if shiny then return "Shiny" end
    if isDuped then return "Duped" end
    return "Regular"
end

local function getPrice(card)
    local main = card:FindFirstChild("MainFrame")
    local info = main and main:FindFirstChild("UnitInfo")
    local best = info and info:FindFirstChild("BestPrice")
    local price = best and best:FindFirstChild("BestPrice")

    return price and parsePrice(price.Text)
end

add.MouseButton1Click:Connect(function()
    local name = nameBox.Text
    if name == "" then
        status.Text = "Status: enter a unit name"
        return
    end

    local card = findCard(name)
    if not card then
        status.Text = "Status: unit not found in Marketplace"
        return
    end

    local values = {}

    for category, box in pairs(limits) do
        values[category] = tonumber(box.Text) or 0
    end

    watchlist[name] = values
    results.Text = "Watchlist: " .. tostring(#(function()
        local t = {}
        for k in pairs(watchlist) do table.insert(t,k) end
        return t
    end)()) .. " units"

    status.Text = "Added: " .. name
    nameBox.Text = ""
end)

toggle.MouseButton1Click:Connect(function()
    running = not running

    if running then
        toggle.Text = "STOP SCANNING"
        toggle.BackgroundColor3 = Color3.fromRGB(170,65,65)
    else
        toggle.Text = "START SCANNING"
        toggle.BackgroundColor3 = Color3.fromRGB(45,135,85)
        status.Text = "Status: stopped"
    end
end)

task.spawn(function()
    while gui.Parent do
        if running then
            local found = 0
            local checked = 0

            for unitName, unitLimits in pairs(watchlist) do
                checked += 1
                local card = findCard(unitName)

                if card then
                    local category = getCategory(card)
                    local price = getPrice(card)
                    local limit = unitLimits[category]

                    if price and limit and limit > 0 and price <= limit then
                        found += 1
                        status.Text = "MATCH: " .. unitName ..
                            " | " .. category ..
                            " | " .. tostring(price)
                    end
                end
            end

            if found == 0 then
                status.Text = "Scanning: " .. checked .. " units | No matches"
            end
        end

        task.wait(2)
    end
end)
