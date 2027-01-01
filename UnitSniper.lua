
-- UNIT SNIPER v2.0
-- Marketplace watcher for Toilet Tower Defense
-- Four independent price limits:
-- Regular / Duped / Shiny / Shiny Duped
-- No RemoteEvents, no automatic purchases.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("UnitSniper")
if old then old:Destroy() end

local FILE_NAME = "UnitSniper_Settings.json"
local SCAN_INTERVAL = 2

local C = {
    bg = Color3.fromRGB(19, 22, 30),
    panel = Color3.fromRGB(27, 32, 43),
    panel2 = Color3.fromRGB(37, 44, 58),
    line = Color3.fromRGB(57, 68, 86),
    text = Color3.fromRGB(238, 242, 249),
    muted = Color3.fromRGB(157, 169, 187),
    blue = Color3.fromRGB(58, 126, 220),
    green = Color3.fromRGB(43, 158, 105),
    red = Color3.fromRGB(184, 68, 68),
    gold = Color3.fromRGB(226, 173, 65)
}

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do
        pcall(function() obj[k] = v end)
    end
    obj.Parent = parent
    return obj
end

local function corner(obj, radius)
    create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8)
    }, obj)
end

local function stroke(obj, color, thickness)
    create("UIStroke", {
        Color = color or C.line,
        Thickness = thickness or 1,
        Transparency = 0.15
    }, obj)
end

local function label(parent, text, size, pos, font, color)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = pos,
        Text = text or "",
        TextColor3 = color or C.text,
        TextSize = 12,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false
    }, parent)
end

local function button(parent, text, size, pos, color)
    local b = create("TextButton", {
        Size = size,
        Position = pos,
        BackgroundColor3 = color or C.panel2,
        Text = text,
        TextColor3 = C.text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true
    }, parent)
    corner(b, 7)
    return b
end

local function textbox(parent, placeholder, size, pos, initial)
    local t = create("TextBox", {
        Size = size,
        Position = pos,
        BackgroundColor3 = C.panel2,
        TextColor3 = C.text,
        PlaceholderColor3 = C.muted,
        PlaceholderText = placeholder,
        Text = initial or "",
        TextSize = 12,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false
    }, parent)
    corner(t, 7)
    stroke(t)
    return t
end

local gui = create("ScreenGui", {
    Name = "UnitSniper",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)

local main = create("Frame", {
    Size = UDim2.fromOffset(370, 500),
    Position = UDim2.new(0.5, -185, 0.5, -250),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true
}, gui)

corner(main, 12)
stroke(main, C.line, 1)

local top = create("Frame", {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0
}, main)

corner(top, 12)

label(
    top,
    "🎯 UNIT SNIPER",
    UDim2.new(1, -90, 1, 0),
    UDim2.fromOffset(13, 0),
    Enum.Font.GothamBold,
    C.text
).TextSize = 15

local version = label(
    top,
    "v2.0",
    UDim2.fromOffset(35, 35),
    UDim2.new(1, -83, 0, 3),
    Enum.Font.GothamBold,
    C.muted
)

version.TextXAlignment = Enum.TextXAlignment.Center

local close = button(
    top,
    "×",
    UDim2.fromOffset(32, 32),
    UDim2.new(1, -37, 0, 5),
    C.red
)

close.TextSize = 19

close.MouseButton1Click:Connect(function()
    gui:Destroy()
end)

-- Drag support

local dragging, dragInput, dragStart, startPos

top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPos = main.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

top.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
    or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart

        main.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

local body = create("Frame", {
    Size = UDim2.new(1, -18, 1, -52),
    Position = UDim2.fromOffset(9, 47),
    BackgroundTransparency = 1
}, main)

local status = label(
    body,
    "● Ожидание",
    UDim2.new(1, 0, 0, 22),
    UDim2.fromOffset(2, 0),
    Enum.Font.GothamBold,
    C.gold
)

local substatus = label(
    body,
    "Открой Marketplace и выбери юнита.",
    UDim2.new(1, 0, 0, 18),
    UDim2.fromOffset(2, 21),
    Enum.Font.Gotham,
    C.muted
)

substatus.TextSize = 10

local addButton = button(
    body,
    "+ ДОБАВИТЬ ЮНИТА",
    UDim2.new(1, 0, 0, 34),
    UDim2.fromOffset(0, 45),
    C.blue
)

local watchTitle = label(
    body,
    "WATCHLIST",
    UDim2.new(1, 0, 0, 20),
    UDim2.fromOffset(2, 84),
    Enum.Font.GothamBold,
    C.text
)

watchTitle.TextSize = 11

local watchScroll = create("ScrollingFrame", {
    Size = UDim2.new(1, 0, 0, 148),
    Position = UDim2.fromOffset(0, 106),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new()
}, body)

corner(watchScroll, 8)

local watchLayout = create("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, watchScroll)

create("UIPadding", {
    PaddingTop = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6)
}, watchScroll)

local resultTitle = label(
    body,
    "НАЙДЕННЫЕ ПРЕДЛОЖЕНИЯ",
    UDim2.new(1, 0, 0, 20),
    UDim2.fromOffset(2, 262),
    Enum.Font.GothamBold,
    C.text
)

resultTitle.TextSize = 11

local resultScroll = create("ScrollingFrame", {
    Size = UDim2.new(1, 0, 0, 132),
    Position = UDim2.fromOffset(0, 284),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new()
}, body)

corner(resultScroll, 8)

local resultLayout = create("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder
}, resultScroll)

create("UIPadding", {
    PaddingTop = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6)
}, resultScroll)

local bottom = create("Frame", {
    Size = UDim2.new(1, 0, 0, 36),
    Position = UDim2.new(0, 0, 1, -36),
    BackgroundTransparency = 1
}, body)

local scanToggle = button(
    bottom,
    "▶ ЗАПУСТИТЬ СКАНИРОВАНИЕ",
    UDim2.new(1, 0, 1, 0),
    UDim2.fromOffset(0, 0),
    C.green
)

-- Unit picker

local picker = create("Frame", {
    Size = UDim2.new(1, -20, 1, -70),
    Position = UDim2.fromOffset(10, 55),
    BackgroundColor3 = C.panel,
    Visible = false,
    ZIndex = 20
}, main)

corner(picker, 10)
stroke(picker, C.line, 1)

local pickerTitle = label(
    picker,
    "ВЫБЕРИ ЮНИТА",
    UDim2.new(1, -50, 0, 30),
    UDim2.fromOffset(12, 5),
    Enum.Font.GothamBold,
    C.text
)

pickerTitle.ZIndex = 21

local pickerClose = button(
    picker,
    "×",
    UDim2.fromOffset(30, 28),
    UDim2.new(1, -38, 0, 5),
    C.red
)

pickerClose.ZIndex = 21

local searchBox = textbox(
    picker,
    "Поиск по названию...",
    UDim2.new(1, -20, 0, 34),
    UDim2.fromOffset(10, 40),
    ""
)

searchBox.ZIndex = 21

local unitScroll = create("ScrollingFrame", {
    Size = UDim2.new(1, -20, 1, -91),
    Position = UDim2.fromOffset(10, 81),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ScrollBarThickness = 4,
    CanvasSize = UDim2.new(),
    ZIndex = 21
}, picker)

corner(unitScroll, 7)

local unitLayout = create("UIListLayout", {
    Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.Name
}, unitScroll)

-- Limits editor

local editor = create("Frame", {
    Size = UDim2.new(1, -20, 0, 300),
    Position = UDim2.new(0, 10, 0.5, -150),
    BackgroundColor3 = C.panel,
    Visible = false,
    ZIndex = 30
}, main)

corner(editor, 10)
stroke(editor, C.line, 1)

local editorName = label(
    editor,
    "UNIT",
    UDim2.new(1, -55, 0, 34),
    UDim2.fromOffset(12, 3),
    Enum.Font.GothamBold,
    C.text
)

editorName.ZIndex = 31

local editorClose = button(
    editor,
    "×",
    UDim2.fromOffset(30, 28),
    UDim2.new(1, -38, 0, 5),
    C.red
)

editorClose.ZIndex = 31

local categories = {
    "Regular",
    "Duped",
    "Shiny",
    "Shiny Duped"
}

local editBoxes = {}

for i, cat in ipairs(categories) do
    local y = 48 + (i - 1) * 43

    local l = label(
        editor,
        cat,
        UDim2.fromOffset(105, 32),
        UDim2.fromOffset(12, y),
        Enum.Font.Gotham,
        C.text
    )

    l.ZIndex = 31

    local box = textbox(
        editor,
        "0 = выкл.",
        UDim2.new(1, -135, 0, 31),
        UDim2.fromOffset(120, y),
        "0"
    )

    box.ZIndex = 31
    editBoxes[cat] = box
end

local saveEdit = button(
    editor,
    "СОХРАНИТЬ ЛИМИТЫ",
    UDim2.new(1, -24, 0, 34),
    UDim2.fromOffset(12, 226),
    C.blue
)

saveEdit.ZIndex = 31

local deleteEdit = button(
    editor,
    "УДАЛИТЬ ИЗ WATCHLIST",
    UDim2.new(1, -24, 0, 27),
    UDim2.fromOffset(12, 265),
    C.red
)

deleteEdit.ZIndex = 31

local watchlist = {}
local selectedForEdit = nil
local running = false
local resultRows = {}
local lastMatches = {}
local unitNames = {}
local pickerButtons = {}

-- Settings save/load

local function saveSettings()
    if type(writefile) ~= "function" then
        return false
    end

    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(watchlist)
    end)

    if not ok then
        return false
    end

    return pcall(function()
        writefile(FILE_NAME, encoded)
    end)
end

local function loadSettings()
    if type(readfile) ~= "function"
    or type(isfile) ~= "function" then
        return
    end

    local ok, exists = pcall(function()
        return isfile(FILE_NAME)
    end)

    if not ok or not exists then
        return
    end

    local readOk, raw = pcall(function()
        return readfile(FILE_NAME)
    end)

    if not readOk or type(raw) ~= "string" then
        return
    end

    local decodeOk, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)

    if decodeOk and type(data) == "table" then
        for name, limits in pairs(data) do
            if type(name) == "string"
            and type(limits) == "table" then

                watchlist[name] = {}

                for _, cat in ipairs(categories) do
                    local n = tonumber(limits[cat]) or 0
                    watchlist[name][cat] = math.max(0, n)
                end
            end
        end
    end
end

-- Marketplace paths

local function getMarket()
    local lobby = playerGui:FindFirstChild("Lobby")
    local market = lobby and lobby:FindFirstChild("MarketplaceFrame")
    local marketplaceMain = market and market:FindFirstChild("MarketplaceMain")
    local mainFrame = marketplaceMain and marketplaceMain:FindFirstChild("MainFrame")

    return market, mainFrame
end

-- Price parser

local function parsePrice(value)
    if value == nil then
        return nil
    end

    local s = tostring(value):lower()
    s = s:gsub(",", ""):gsub("%$", ""):gsub("%s+", "")

    local number, suffix = s:match("^([%d%.]+)([kmbtq]?)$")

    if not number then
        number, suffix = s:match("([%d%.]+)([kmbtq]?)")
    end

    number = tonumber(number)

    if not number then
        return nil
    end

    local mult = {
        k = 1e3,
        m = 1e6,
        b = 1e9,
        t = 1e12,
        q = 1e15
    }

    return number * (mult[suffix] or 1)
end

local function formatPrice(n)
    if not n then
        return "?"
    end

    local units = {
        {1e15, "Q"},
        {1e12, "T"},
        {1e9, "B"},
        {1e6, "M"},
        {1e3, "K"}
    }

    for _, u in ipairs(units) do
        if n >= u[1] then
            return string.format("%.2f%s", n / u[1], u[2])
        end
    end

    return tostring(math.floor(n))
end

-- Read unit names from currently loaded Marketplace cards

local function refreshUnits()
    local _, frame = getMarket()
    local buyMenu = frame and frame:FindFirstChild("BuyMenu")
    local allUnits = buyMenu and buyMenu:FindFirstChild("AllUnits")

    local found = {}

    if allUnits then
        for _, card in ipairs(allUnits:GetChildren()) do
            if card.Name == "UnitFrame" then
                local mainCard = card:FindFirstChild("MainFrame")
                local info = mainCard and mainCard:FindFirstChild("UnitInfo")
                local nameLabel = info and info:FindFirstChild("UnitName")

                if nameLabel
                and nameLabel:IsA("TextLabel")
                and nameLabel.Text ~= "" then

                    found[nameLabel.Text] = true
                end
            end
        end
    end

    local names = {}

    for name in pairs(found) do
        table.insert(names, name)
    end

    table.sort(names)
    unitNames = names
end

local function updateCanvas(scroll, layout)
    task.defer(function()
        scroll.CanvasSize = UDim2.new(
            0,
            0,
            0,
            layout.AbsoluteContentSize.Y + 12
        )
    end)
end

-- Watchlist rendering

local function renderWatchlist()
    for _, child in ipairs(watchScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end

    local names = {}

    for name in pairs(watchlist) do
        table.insert(names, name)
    end

    table.sort(names)

    if #names == 0 then
        local empty = label(
            watchScroll,
            "Список пуст. Нажми +, чтобы добавить юнита.",
            UDim2.new(1, -10, 0, 32),
            UDim2.fromOffset(4, 0),
            Enum.Font.Gotham,
            C.muted
        )

        empty.TextSize = 10
    else
        for _, name in ipairs(names) do
            local row = create("Frame", {
                Size = UDim2.new(1, -4, 0, 37),
                BackgroundColor3 = C.panel2,
                BorderSizePixel = 0
            }, watchScroll)

            corner(row, 6)

            local nameLabel = label(
                row,
                name,
                UDim2.new(1, -90, 1, 0),
                UDim2.fromOffset(9, 0),
                Enum.Font.Gotham,
                C.text
            )

            nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

            local edit = button(
                row,
                "ЛИМИТЫ",
                UDim2.fromOffset(68, 27),
                UDim2.new(1, -74, 0, 5),
                C.blue
            )

            edit.MouseButton1Click:Connect(function()
                selectedForEdit = name
                editorName.Text = name

                for _, cat in ipairs(categories) do
                    editBoxes[cat].Text =
                        tostring(watchlist[name][cat] or 0)
                end

                editor.Visible = true
            end)
        end
    end

    updateCanvas(watchScroll, watchLayout)
end

-- Picker rendering

local function renderPicker()
    for _, row in ipairs(pickerButtons) do
        if row and row.Parent then
            row:Destroy()
        end
    end

    table.clear(pickerButtons)

    local query = searchBox.Text:lower()
    local count = 0

    for _, name in ipairs(unitNames) do
        if query == ""
        or name:lower():find(query, 1, true) then

            count += 1

            local b = button(
                unitScroll,
                name,
                UDim2.new(1, -6, 0, 31),
                UDim2.new(),
                C.panel2
            )

            b.TextXAlignment = Enum.TextXAlignment.Left
            b.Text = "  " .. name
            b.LayoutOrder = count

            table.insert(pickerButtons, b)

            b.MouseButton1Click:Connect(function()
                if not watchlist[name] then
                    watchlist[name] = {
                        Regular = 0,
                        Duped = 0,
                        Shiny = 0,
                        ["Shiny Duped"] = 0
                    }
                end

                saveSettings()
                renderWatchlist()
                picker.Visible = false

                selectedForEdit = name
                editorName.Text = name

                for _, cat in ipairs(categories) do
                    editBoxes[cat].Text =
                        tostring(watchlist[name][cat] or 0)
                end

                editor.Visible = true
            end)
        end
    end

    if count == 0 then
        local empty = label(
            unitScroll,
            "Юнит не найден в текущем Marketplace.",
            UDim2.new(1, -8, 0, 30),
            UDim2.fromOffset(4, 0),
            Enum.Font.Gotham,
            C.muted
        )

        table.insert(pickerButtons, empty)
    end

    updateCanvas(unitScroll, unitLayout)
end

addButton.MouseButton1Click:Connect(function()
    refreshUnits()
    searchBox.Text = ""
    renderPicker()
    picker.Visible = true
end)

pickerClose.MouseButton1Click:Connect(function()
    picker.Visible = false
end)

searchBox:GetPropertyChangedSignal("Text"):Connect(renderPicker)

editorClose.MouseButton1Click:Connect(function()
    editor.Visible = false
end)

saveEdit.MouseButton1Click:Connect(function()
    if not selectedForEdit
    or not watchlist[selectedForEdit] then
        return
    end

    for _, cat in ipairs(categories) do
        local n = tonumber(editBoxes[cat].Text)

        if not n or n < 0 then
            status.Text = "● Ошибка: введи число 0 или больше"
            status.TextColor3 = C.red
            return
        end

        watchlist[selectedForEdit][cat] = n
    end

    saveSettings()
    editor.Visible = false
    renderWatchlist()

    status.Text = "● Лимиты сохранены"
    status.TextColor3 = C.green
end)

deleteEdit.MouseButton1Click:Connect(function()
    if selectedForEdit then
        watchlist[selectedForEdit] = nil
        saveSettings()
        editor.Visible = false
        renderWatchlist()

        status.Text = "● Юнит удалён"
        status.TextColor3 = C.gold
    end
end)

-- Category detection from a seller lot.
-- Shiny and Duped are independent flags.

local function getCategoryFromLot(lot)
    local icon = lot:FindFirstChild("UnitIcon")

    if not icon then
        return nil
    end

    local dupedObj = icon:FindFirstChild("Duped")
    local duped = dupedObj and dupedObj.Visible == true or false

    local shinyObj =
        icon:FindFirstChild("ShineyOverlay")
        or icon:FindFirstChild("ShinyOverlay")

    if not shinyObj then
        for _, d in ipairs(icon:GetDescendants()) do
            if d.Name == "ShineyOverlay"
            or d.Name == "ShinyOverlay" then

                shinyObj = d
                break
            end
        end
    end

    -- If shiny flag is absent, do not guess.
    if not shinyObj then
        return nil
    end

    local shiny = shinyObj.Visible == true

    if shiny and duped then
        return "Shiny Duped"
    end

    if shiny then
        return "Shiny"
    end

    if duped then
        return "Duped"
    end

    return "Regular"
end

local function getLotPrice(lot)
    local priceFrame = lot:FindFirstChild("Price")
    local priceLabel = priceFrame and priceFrame:FindFirstChild("Price")

    if priceLabel and priceLabel:IsA("TextLabel") then
        return parsePrice(priceLabel.Text), priceLabel.Text
    end

    return nil, nil
end

local function getLotSerial(lot)
    local icon = lot:FindFirstChild("UnitIcon")
    local serial = icon and icon:FindFirstChild("SerialNumber")

    if serial
    and serial:IsA("TextLabel")
    and serial.Text ~= "" then

        return serial.Text
    end

    return "no-serial"
end

local function getOpenInspect()
    local _, frame = getMarket()
    local inspect = frame and frame:FindFirstChild("InspectUnitsMenu")

    if not inspect or not inspect.Visible then
        return nil
    end

    local sellers = inspect:FindFirstChild("OtherSellers")

    if not sellers then
        return nil
    end

    return inspect, sellers
end

local function getInspectedUnitName(inspect)
    local names = {}

    for name in pairs(watchlist) do
        table.insert(names, name)
    end

    table.sort(names, function(a, b)
        return #a > #b
    end)

    for _, wanted in ipairs(names) do
        for _, obj in ipairs(inspect:GetDescendants()) do
            if obj:IsA("TextLabel")
            and obj.Text == wanted then

                return wanted
            end
        end
    end

    return nil
end

local function addResult(textValue, color)
    local row = create("Frame", {
        Size = UDim2.new(1, -4, 0, 43),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0
    }, resultScroll)

    corner(row, 6)

    local txt = label(
        row,
        textValue,
        UDim2.new(1, -12, 1, -4),
        UDim2.fromOffset(7, 2),
        Enum.Font.Gotham,
        color or C.text
    )

    txt.TextSize = 10
    txt.TextWrapped = true

    table.insert(resultRows, row)
    updateCanvas(resultScroll, resultLayout)
end

-- Scan currently opened seller list

local function scanSellerLots()
    local inspect, sellers = getOpenInspect()

    if not inspect then
        substatus.Text =
            "Открой See More у юнита, чтобы сканировать лоты продавцов."

        return 0, 0
    end

    local unitName = getInspectedUnitName(inspect)

    if not unitName or not watchlist[unitName] then
        substatus.Text =
            "Не удалось точно определить юнита. Совпадения пропущены."

        return 0, 0
    end

    local limits = watchlist[unitName]
    local found, checked = 0, 0
    local freshKeys = {}

    for _, lot in ipairs(sellers:GetChildren()) do
        if lot:IsA("Frame")
        and lot:FindFirstChild("BuyUnit")
        and lot:FindFirstChild("Price") then

            checked += 1

            local category = getCategoryFromLot(lot)
            local price, rawPrice = getLotPrice(lot)
            local limit = category and tonumber(limits[category]) or 0

            local lotId = lot.Name
            local serial = getLotSerial(lot)

            local sellerObj = lot:FindFirstChild("SellerName")
            local seller = sellerObj and sellerObj.Text or "Unknown seller"

            local key =
                unitName .. "|" ..
                lotId .. "|" ..
                tostring(price) .. "|" ..
                tostring(category)

            freshKeys[key] = true

            if category
            and price
            and limit
            and limit > 0
            and price <= limit then

                found += 1

                if not lastMatches[key] then
                    addResult(
                        "✓ " .. unitName .. " | " .. category ..
                        "\n" .. tostring(rawPrice) ..
                        " ≤ " .. formatPrice(limit) ..
                        " | " .. seller ..
                        " | " .. serial,
                        C.green
                    )
                end
            end
        end
    end

    lastMatches = freshKeys

    return found, checked
end

loadSettings()
renderWatchlist()

scanToggle.MouseButton1Click:Connect(function()
    running = not running

    if running then
        scanToggle.Text = "■ ОСТАНОВИТЬ СКАНИРОВАНИЕ"
        scanToggle.BackgroundColor3 = C.red

        status.Text = "● Сканирование включено"
        status.TextColor3 = C.green
    else
        scanToggle.Text = "▶ ЗАПУСТИТЬ СКАНИРОВАНИЕ"
        scanToggle.BackgroundColor3 = C.green

        status.Text = "● Сканирование остановлено"
        status.TextColor3 = C.gold
    end
end)

-- Main scan loop

task.spawn(function()
    while gui.Parent do
        if running then
            local found, checked = scanSellerLots()

            status.Text =
                "● Проверено лотов: " .. tostring(checked) ..
                " | Совпадений: " .. tostring(found)

            status.TextColor3 =
                found > 0 and C.green or C.gold

            if type(writefile) == "function" then
                saveSettings()
            end
        end

        task.wait(SCAN_INTERVAL)
    end
end)

-- Refresh available units while picker is open

task.spawn(function()
    while gui.Parent do
        if picker.Visible then
            refreshUnits()
            renderPicker()
        end

        task.wait(5)
    end
end)

if type(readfile) ~= "function"
or type(writefile) ~= "function" then

    substatus.Text =
        "Файловые функции недоступны: настройки сохранятся только до закрытия."
else
    substatus.Text =
        "Настройки загружены. Открой See More для проверки отдельных лотов."
end
