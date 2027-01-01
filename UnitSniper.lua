--[[
    UNIT SNIPER v2.4
    Полный скрипт.
    Mobile UI / Watchlist / Search / Crate rules / Marketplace scan.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("UnitSniper")
if old then old:Destroy() end

local FILE_NAME = "UnitSniper_Settings.json"
local SCAN_INTERVAL = 2

local watchlist = {}
local unitNames = {}
local currentInspectUnit = nil
local selectedName = nil
local running = false
local autoBuy = false
local buying = false
local lastAttempt = {}
local lastMatches = {}

local categories = {"Regular", "Duped", "Shiny", "Shiny Duped"}

local C = {
    bg = Color3.fromRGB(18, 22, 30),
    panel = Color3.fromRGB(27, 33, 44),
    panel2 = Color3.fromRGB(39, 47, 62),
    line = Color3.fromRGB(65, 78, 99),
    text = Color3.fromRGB(240, 243, 249),
    muted = Color3.fromRGB(158, 171, 190),
    blue = Color3.fromRGB(54, 119, 211),
    green = Color3.fromRGB(38, 151, 99),
    red = Color3.fromRGB(180, 65, 65),
    gold = Color3.fromRGB(222, 169, 58)
}

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do
        pcall(function()
            obj[k] = v
        end)
    end
    obj.Parent = parent
    return obj
end

local function round(obj, radius)
    make("UICorner", {
        CornerRadius = UDim.new(0, radius or 7)
    }, obj)
end

local function outline(obj)
    make("UIStroke", {
        Color = C.line,
        Thickness = 1,
        Transparency = 0.15
    }, obj)
end

local function label(parent, txt, size, pos, color, font)
    return make("TextLabel", {
        BackgroundTransparency = 1,
        Size = size,
        Position = pos,
        Text = txt or "",
        TextColor3 = color or C.text,
        TextSize = 11,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false
    }, parent)
end

local function button(parent, txt, size, pos, color)
    local b = make("TextButton", {
        Size = size,
        Position = pos,
        BackgroundColor3 = color or C.panel2,
        Text = txt,
        TextColor3 = C.text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = true
    }, parent)
    round(b, 6)
    return b
end

local function textbox(parent, placeholder, size, pos)
    local t = make("TextBox", {
        Size = size,
        Position = pos,
        BackgroundColor3 = C.panel2,
        TextColor3 = C.text,
        PlaceholderColor3 = C.muted,
        PlaceholderText = placeholder,
        Text = "",
        TextSize = 11,
        Font = Enum.Font.Gotham,
        ClearTextOnFocus = false
    }, parent)
    round(t, 6)
    outline(t)
    return t
end

local function setStatus(a, b, color)
    if status and status.Parent then
        status.Text = "● " .. tostring(a)
        status.TextColor3 = color or C.gold
    end

    if hint and hint.Parent then
        hint.Text = tostring(b or "")
    end
end

local function isCrateName(name)
    return tostring(name or ""):lower():find("crate", 1, true) ~= nil
end

local function normalizeLimits(name, limits)
    limits = type(limits) == "table" and limits or {}

    local result = {
        Regular = math.max(0, tonumber(limits.Regular) or 0),
        Duped = math.max(0, tonumber(limits.Duped) or 0),
        Shiny = math.max(0, tonumber(limits.Shiny) or 0),
        ["Shiny Duped"] = math.max(0, tonumber(limits["Shiny Duped"]) or 0)
    }

    if isCrateName(name) then
        result.Duped = 0
        result.Shiny = 0
        result["Shiny Duped"] = 0
    end

    return result
end

local function saveSettings()
    if type(writefile) ~= "function" then
        return
    end

    pcall(function()
        local clean = {}

        for name, limits in pairs(watchlist) do
            clean[name] = normalizeLimits(name, limits)
        end

        writefile(FILE_NAME, HttpService:JSONEncode(clean))
    end)
end

local function loadSettings()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then
        return
    end

    local ok, exists = pcall(function()
        return isfile(FILE_NAME)
    end)

    if not ok or not exists then
        return
    end

    local good, raw = pcall(function()
        return readfile(FILE_NAME)
    end)

    if not good then
        return
    end

    local decoded, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)

    if not decoded or type(data) ~= "table" then
        return
    end

    for name, limits in pairs(data) do
        if type(name) == "string" and type(limits) == "table" then
            watchlist[name] = normalizeLimits(name, limits)
        end
    end
end

local gui = make("ScreenGui", {
    Name = "UnitSniper",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, playerGui)

local camera = workspace.CurrentCamera
local viewport = camera and camera.ViewportSize or Vector2.new(390, 780)

local panelW = math.clamp(viewport.X - 24, 270, 315)
local panelH = math.clamp(viewport.Y - 90, 350, 425)

local main = make("Frame", {
    Size = UDim2.fromOffset(panelW, panelH),
    Position = UDim2.new(0.5, -panelW / 2, 0.5, -panelH / 2),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    Active = true,
    ClipsDescendants = true
}, gui)

round(main, 10)
outline(main)

local top = make("Frame", {
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    Active = true
}, main)

round(top, 10)

local title = label(
    top,
    "🎯 UNIT SNIPER",
    UDim2.new(1, -75, 1, 0),
    UDim2.fromOffset(10, 0),
    C.text,
    Enum.Font.GothamBold
)

title.TextSize = 13

label(
    top,
    "2.4",
    UDim2.fromOffset(25, 30),
    UDim2.new(1, -62, 0, 3),
    C.muted
)

local close = button(
    top,
    "×",
    UDim2.fromOffset(27, 27),
    UDim2.new(1, -31, 0, 4),
    C.red
)

close.TextSize = 17
close.Activated:Connect(function()
    gui:Destroy()
end)

-- Перетаскивание мышью и пальцем.
local dragging = false
local dragStart = nil
local startPosition = nil
local dragInput = nil

top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        dragInput = input
    end
end)

UIS.InputChanged:Connect(function(input)
    if not dragging then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseMovement
    or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - dragStart

        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
        dragInput = nil
    end
end)

local body = make("Frame", {
    Size = UDim2.new(1, -14, 1, -43),
    Position = UDim2.fromOffset(7, 40),
    BackgroundTransparency = 1
}, main)

status = label(
    body,
    "● Ожидание",
    UDim2.new(1, 0, 0, 18),
    UDim2.fromOffset(2, 0),
    C.gold,
    Enum.Font.GothamBold
)

hint = label(
    body,
    "Открой Marketplace, затем нажми +.",
    UDim2.new(1, 0, 0, 15),
    UDim2.fromOffset(2, 17),
    C.muted
)

hint.TextSize = 9

local add = button(
    body,
    "+ ДОБАВИТЬ ЮНИТА",
    UDim2.new(1, 0, 0, 29),
    UDim2.fromOffset(0, 36),
    C.blue
)

label(
    body,
    "WATCHLIST",
    UDim2.new(1, 0, 0, 16),
    UDim2.fromOffset(2, 69),
    C.text,
    Enum.Font.GothamBold
)

local watch = make("ScrollingFrame", {
    Size = UDim2.new(1, 0, 0, math.floor(panelH * 0.30)),
    Position = UDim2.fromOffset(0, 87),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.new()
}, body)

round(watch, 7)

local watchLayout = make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder
}, watch)

make("UIPadding", {
    PaddingTop = UDim.new(0, 5),
    PaddingLeft = UDim.new(0, 5),
    PaddingRight = UDim.new(0, 5),
    PaddingBottom = UDim.new(0, 5)
}, watch)

local resultY = 87 + math.floor(panelH * 0.30) + 20

label(
    body,
    "НАЙДЕННЫЕ ПРЕДЛОЖЕНИЯ",
    UDim2.new(1, 0, 0, 16),
    UDim2.fromOffset(2, resultY),
    C.text,
    Enum.Font.GothamBold
)

local results = make("ScrollingFrame", {
    Size = UDim2.new(1, 0, 1, -(resultY + 56)),
    Position = UDim2.fromOffset(0, resultY + 18),
    BackgroundColor3 = C.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.new()
}, body)

round(results, 7)

local resultLayout = make("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder
}, results)

make("UIPadding", {
    PaddingTop = UDim.new(0, 5),
    PaddingLeft = UDim.new(0, 5),
    PaddingRight = UDim.new(0, 5),
    PaddingBottom = UDim.new(0, 5)
}, results)

local scanButton = button(
    body,
    "▶ СКАНИРОВАТЬ",
    UDim2.new(0.49, 0, 0, 30),
    UDim2.new(0, 0, 1, -31),
    C.green
)

local autoToggle = button(
    body,
    "🛒 АВТО: ВЫКЛ",
    UDim2.new(0.49, 0, 0, 30),
    UDim2.new(0.51, 0, 1, -31),
    C.panel2
)

-- Окно выбора юнита.
local picker = make("Frame", {
    Size = UDim2.new(1, -14, 1, -48),
    Position = UDim2.fromOffset(7, 42),
    BackgroundColor3 = C.panel,
    Visible = false,
    ZIndex = 20
}, main)

round(picker, 8)
outline(picker)

label(
    picker,
    "ВЫБЕРИ ЮНИТА",
    UDim2.new(1, -45, 0, 28),
    UDim2.fromOffset(9, 3),
    C.text,
    Enum.Font.GothamBold
).ZIndex = 21

local pickerClose = button(
    picker,
    "×",
    UDim2.fromOffset(25, 25),
    UDim2.new(1, -30, 0, 4),
    C.red
)

pickerClose.ZIndex = 22

local search = textbox(
    picker,
    "Поиск юнита...",
    UDim2.new(1, -16, 0, 30),
    UDim2.fromOffset(8, 34)
)

search.ZIndex = 21

local refresh = button(
    picker,
    "↻",
    UDim2.fromOffset(28, 28),
    UDim2.new(1, -36, 0, 68),
    C.blue
)

refresh.ZIndex = 22

local unitScroll = make("ScrollingFrame", {
    Size = UDim2.new(1, -16, 1, -108),
    Position = UDim2.fromOffset(8, 68),
    BackgroundColor3 = C.bg,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.new(),
    ZIndex = 21
}, picker)

round(unitScroll, 6)

local unitLayout = make("UIListLayout", {
    Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.LayoutOrder
}, unitScroll)

-- Окно лимитов.
local editor = make("Frame", {
    Size = UDim2.new(1, -20, 0, 250),
    Position = UDim2.new(0, 10, 0.5, -125),
    BackgroundColor3 = C.panel,
    Visible = false,
    ZIndex = 30
}, main)

round(editor, 8)
outline(editor)

local editorTitle = label(
    editor,
    "ЛИМИТЫ",
    UDim2.new(1, -42, 0, 28),
    UDim2.fromOffset(10, 3),
    C.text,
    Enum.Font.GothamBold
)

editorTitle.ZIndex = 31

local editorClose = button(
    editor,
    "×",
    UDim2.fromOffset(25, 25),
    UDim2.new(1, -30, 0, 4),
    C.red
)

editorClose.ZIndex = 32

local editBoxes = {}
local categoryLabels = {}

for i, cat in ipairs(categories) do
    local y = 36 + (i - 1) * 39

    local l = label(
        editor,
        cat,
        UDim2.fromOffset(105, 30),
        UDim2.fromOffset(10, y),
        C.text
    )

    l.ZIndex = 31
    categoryLabels[cat] = l

    local box = textbox(
        editor,
        "0 = выкл.",
        UDim2.new(1, -125, 0, 29),
        UDim2.fromOffset(112, y)
    )

    box.Text = "0"
    box.ZIndex = 31
    editBoxes[cat] = box
end

local save = button(
    editor,
    "СОХРАНИТЬ",
    UDim2.new(1, -20, 0, 30),
    UDim2.fromOffset(10, 195),
    C.blue
)

save.ZIndex = 31

local delete = button(
    editor,
    "УДАЛИТЬ ЮНИТА",
    UDim2.new(1, -20, 0, 24),
    UDim2.fromOffset(10, 229),
    C.red
)

delete.ZIndex = 31

local function updateCanvas(scroll, layout)
    task.defer(function()
        if scroll and scroll.Parent then
            scroll.CanvasSize = UDim2.new(
                0, 0, 0,
                layout.AbsoluteContentSize.Y + 10
            )
        end
    end)
end

local function clearRows(scroll, layout)
    for _, child in ipairs(scroll:GetChildren()) do
        if child ~= layout and not child:IsA("UIPadding") then
            child:Destroy()
        end
    end
end

local function getMarketMain()
    local lobby = playerGui:FindFirstChild("Lobby")
    local market = lobby and lobby:FindFirstChild("MarketplaceFrame")
    local mp = market and market:FindFirstChild("MarketplaceMain")

    return mp and mp:FindFirstChild("MainFrame")
end

local function findNamed(root, name, className)
    if not root then
        return nil
    end

    if root.Name == name and (not className or root:IsA(className)) then
        return root
    end

    for _, obj in ipairs(root:GetDescendants()) do
        if obj.Name == name and (not className or obj:IsA(className)) then
            return obj
        end
    end

    return nil
end

local function getCardName(card)
    local mainCard = card:FindFirstChild("MainFrame")
        or findNamed(card, "MainFrame", "Frame")

    local info = mainCard and (
        mainCard:FindFirstChild("UnitInfo")
        or findNamed(mainCard, "UnitInfo")
    )

    local nameObj = info and (
        info:FindFirstChild("UnitName")
        or findNamed(info, "UnitName", "TextLabel")
    )

    if nameObj and nameObj:IsA("TextLabel") then
        local name = nameObj.Text:gsub("^%s+", ""):gsub("%s+$", "")

        if name ~= "" then
            return name
        end
    end

    return nil
end

local function refreshUnits()
    local frame = getMarketMain()
    local allUnits = frame and findNamed(frame, "AllUnits")
    local found = {}

    if not allUnits then
        unitNames = {}
        return 0
    end

    for _, obj in ipairs(allUnits:GetDescendants()) do
        if obj.Name == "UnitFrame" and obj:IsA("Frame") then
            local name = getCardName(obj)

            if name then
                found[name] = true

                local more = findNamed(obj, "SeeMore", "GuiButton")

                if more and not more:GetAttribute("US_Hooked") then
                    more:SetAttribute("US_Hooked", true)

                    more.Activated:Connect(function()
                        currentInspectUnit = name

                        setStatus(
                            "Выбран " .. name,
                            "Теперь можно сканировать его предложения.",
                            C.green
                        )
                    end)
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

    return #names
end

local function renderWatchlist()
    clearRows(watch, watchLayout)

    local names = {}

    for name in pairs(watchlist) do
        table.insert(names, name)
    end

    table.sort(names)

    if #names == 0 then
        label(
            watch,
            "Список пуст — нажми +",
            UDim2.new(1, -8, 0, 28),
            UDim2.fromOffset(4, 0),
            C.muted
        )
    else
        for i, name in ipairs(names) do
            local row = make("Frame", {
                Size = UDim2.new(1, -3, 0, 32),
                BackgroundColor3 = C.panel2,
                BorderSizePixel = 0,
                LayoutOrder = i
            }, watch)

            round(row, 5)

            local n = label(
                row,
                name,
                UDim2.new(1, -76, 1, 0),
                UDim2.fromOffset(7, 0),
                C.text
            )

            n.TextTruncate = Enum.TextTruncate.AtEnd

            local e = button(
                row,
                "ЛИМИТЫ",
                UDim2.fromOffset(63, 24),
                UDim2.new(1, -67, 0, 4),
                C.blue
            )

            e.Activated:Connect(function()
                selectedName = name
                editorTitle.Text = name

                local crate = isCrateName(name)

                for _, cat in ipairs(categories) do
                    editBoxes[cat].Text = tostring(
                        watchlist[name][cat] or 0
                    )

                    local visible = not crate or cat == "Regular"

                    categoryLabels[cat].Visible = visible
                    editBoxes[cat].Visible = visible
                end

                editor.Visible = true
            end)
        end
    end

    updateCanvas(watch, watchLayout)
end

local function renderPicker()
    clearRows(unitScroll, unitLayout)

    local query = search.Text:lower()
    local count = 0

    for _, name in ipairs(unitNames) do
        if query == "" or name:lower():find(query, 1, true) then
            count += 1

            local b = button(
                unitScroll,
                name,
                UDim2.new(1, -4, 0, 29),
                UDim2.new(),
                C.panel2
            )

            b.TextXAlignment = Enum.TextXAlignment.Left
            b.Text = "  " .. name
            b.LayoutOrder = count
            b.ZIndex = 22

            b.Activated:Connect(function()
                if not watchlist[name] then
                    watchlist[name] = normalizeLimits(name, {})
                end

                selectedName = name
                editorTitle.Text = name

                local crate = isCrateName(name)

                for _, cat in ipairs(categories) do
                    editBoxes[cat].Text = tostring(
                        watchlist[name][cat] or 0
                    )

                    local visible = not crate or cat == "Regular"

                    categoryLabels[cat].Visible = visible
                    editBoxes[cat].Visible = visible
                end

                saveSettings()
                renderWatchlist()

                picker.Visible = false
                editor.Visible = true
            end)
        end
    end

    if count == 0 then
        label(
            unitScroll,
            "Юниты не найдены. Открой Marketplace и нажми ↻.",
            UDim2.new(1, -8, 0, 35),
            UDim2.fromOffset(4, 0),
            C.muted
        )
    end

    updateCanvas(unitScroll, unitLayout)
end

local function parsePrice(value)
    if not value then
        return nil
    end

    local s = tostring(value):lower()
        :gsub(",", "")
        :gsub("%$", "")
        :gsub("%s+", "")

    local number, suffix = s:match("^([%d%.]+)([kmbtq]?)$")

    if not number then
        number, suffix = s:match("([%d%.]+)([kmbtq]?)")
    end

    local n = tonumber(number)

    if not n then
        return nil
    end

    local mult = {
        k = 1e3,
        m = 1e6,
        b = 1e9,
        t = 1e12,
        q = 1e15
    }

    return n * (mult[suffix] or 1)
end

local function fmt(n)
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

    for _, unit in ipairs(units) do
        if n >= unit[1] then
            return string.format("%.2f%s", n / unit[1], unit[2])
        end
    end

    return tostring(math.floor(n))
end

local function getOpenSellers()
    local frame = getMarketMain()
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

local function findWatchedNameInInspect(inspect)
    local foundName = nil

    for name in pairs(watchlist) do
        for _, obj in ipairs(inspect:GetDescendants()) do
            if obj:IsA("TextLabel") and obj.Text == name then
                foundName = name
                break
            end
        end

        if foundName then
            break
        end
    end

    return foundName
end

local function categoryFromLot(lot, unitName)
    if isCrateName(unitName) then
        return "Regular"
    end

    local icon = lot:FindFirstChild("UnitIcon")

    if not icon then
        return nil
    end

    local dupedObj = icon:FindFirstChild("Duped")
        or findNamed(icon, "Duped")

    local duped = dupedObj and dupedObj.Visible == true or false

    local shinyObj = findNamed(icon, "ShineyOverlay")
        or findNamed(icon, "ShinyOverlay")

    -- Не угадываем Shiny, если индикатора нет.
    if not shinyObj then
        return nil
    end

    local shiny = shinyObj.Visible == true

    if shiny and duped then
        return "Shiny Duped"
    elseif shiny then
        return "Shiny"
    elseif duped then
        return "Duped"
    end

    return "Regular"
end

local function addResult(text, color)
    local row = make("Frame", {
        Size = UDim2.new(1, -3, 0, 42),
        BackgroundColor3 = C.panel2,
        BorderSizePixel = 0
    }, results)

    round(row, 5)

    local t = label(
        row,
        text,
        UDim2.new(1, -10, 1, -4),
        UDim2.fromOffset(6, 2),
        color or C.text
    )

    t.TextSize = 9
    t.TextWrapped = true

    updateCanvas(results, resultLayout)
end

local function cancelPopup(popup)
    local options = popup and popup:FindFirstChild("Options")
    local cancelFrame = options and options:FindFirstChild("Cancel")
    local cancelButton = cancelFrame and cancelFrame:FindFirstChild("CancelButton")

    if cancelButton and cancelButton:IsA("GuiButton") then
        pcall(function()
            cancelButton:Activate()
        end)
    end
end

local function tryPurchase(lot, unitName, category, price, priceText)
    if not autoBuy or buying or not lot or not lot.Parent then
        return false
    end

    local now = os.clock()

    if lastAttempt[lot.Name] and now - lastAttempt[lot.Name] < 4 then
        return false
    end

    lastAttempt[lot.Name] = now

    local mainFrame = getMarketMain()
    local inspect, sellers = getOpenSellers()

    if not mainFrame or not inspect or not sellers or lot.Parent ~= sellers then
        return false
    end

    local popup = mainFrame:FindFirstChild("ConfirmPopup")

    if popup and popup.Visible then
        return false
    end

    local lotId = lot.Name

    local function readLot(target)
        if not target or target.Parent ~= sellers then
            return nil
        end

        local priceFrame = target:FindFirstChild("Price")
        local priceLabel = priceFrame and priceFrame:FindFirstChild("Price")
        local icon = target:FindFirstChild("UnitIcon")
        local serial = icon and icon:FindFirstChild("SerialNumber")
        local seller = target:FindFirstChild("SellerName")

        return {
            price = priceLabel and parsePrice(priceLabel.Text),
            category = categoryFromLot(target, unitName),
            serial = serial and serial.Text or "",
            seller = seller and seller.Text or ""
        }
    end

    local before = readLot(lot)

    if not before or before.price ~= price or before.category ~= category then
        return false
    end

    local buyContainer = lot:FindFirstChild("BuyUnit")
    local buyButton = buyContainer and buyContainer:FindFirstChild("BuyButton")

    if not buyButton or not buyButton:IsA("GuiButton") then
        return false
    end

    buying = true

    local clicked = pcall(function()
        buyButton:Activate()
    end)

    if not clicked then
        buying = false
        return false
    end

    task.wait(0.4)

    popup = mainFrame:FindFirstChild("ConfirmPopup")

    local titleObj = popup and popup:FindFirstChild("ConfirmTitle")

    if not popup or not popup.Visible
    or not titleObj or titleObj.Text ~= "Confirm Purchase" then
        buying = false
        return false
    end

    local sameLot = sellers:FindFirstChild(lotId)
    local after = readLot(sameLot)

    if not after
    or after.price ~= before.price
    or after.category ~= before.category
    or after.serial ~= before.serial
    or after.seller ~= before.seller then
        cancelPopup(popup)

        setStatus(
            "Лот изменился",
            "Подтверждение отменено ради безопасности.",
            C.red
        )

        buying = false
        return false
    end

    local options = popup:FindFirstChild("Options")
    local confirmFrame = options and options:FindFirstChild("Confirm")
    local confirmButton = confirmFrame and confirmFrame:FindFirstChild("ConfirmButton")

    if not confirmButton or not confirmButton:IsA("GuiButton") then
        buying = false
        return false
    end

    local confirmed = pcall(function()
        confirmButton:Activate()
    end)

    if confirmed then
        setStatus(
            "Подтверждение отправлено",
            unitName .. " / " .. category .. " / " .. tostring(priceText),
            C.green
        )
    end

    task.wait(0.8)
    buying = false

    return confirmed
end

local function scan()
    local inspect, sellers = getOpenSellers()

    if not inspect then
        hint.Text = "Открой See More у нужного юнита."
        return 0, 0, 0
    end

    local unitName = currentInspectUnit or findWatchedNameInInspect(inspect)

    if not unitName or not watchlist[unitName] then
        hint.Text = "Юнит не определён. Открой See More у юнита из watchlist."
        return 0, 0, 0
    end

    local checked = 0
    local matches = 0
    local unknown = 0
    local fresh = {}

    for _, lot in ipairs(sellers:GetChildren()) do
        if lot:IsA("Frame")
        and lot:FindFirstChild("BuyUnit")
        and lot:FindFirstChild("Price") then

            checked += 1

            local priceFrame = lot:FindFirstChild("Price")
            local priceLabel = priceFrame and priceFrame:FindFirstChild("Price")
            local priceText = priceLabel and priceLabel.Text
            local price = parsePrice(priceText)

            local category = categoryFromLot(lot, unitName)

            if not category then
                unknown += 1
            end

            local limits = normalizeLimits(unitName, watchlist[unitName])
            local limit = category and tonumber(limits[category]) or 0

            local sellerObj = lot:FindFirstChild("SellerName")
            local seller = sellerObj and sellerObj.Text or "?"

            local icon = lot:FindFirstChild("UnitIcon")
            local serialObj = icon and icon:FindFirstChild("SerialNumber")
            local serial = serialObj and serialObj.Text or "?"

            local key = unitName .. "|" .. lot.Name .. "|"
                .. tostring(price) .. "|" .. tostring(category)

            fresh[key] = true

            if category and price and limit and limit > 0 and price <= limit then
                matches += 1

                if not lastMatches[key] then
                    addResult(
                        "✓ " .. unitName .. " / " .. category
                        .. " / " .. tostring(priceText)
                        .. " ≤ " .. fmt(limit)
                        .. "\n" .. seller .. " | #" .. serial,
                        C.green
                    )
                end

                if autoBuy and not buying then
                    tryPurchase(lot, unitName, category, price, priceText)
                    break
                end
            end
        end
    end

    lastMatches = fresh

    if unknown > 0 then
        hint.Text = "Юнит: " .. unitName
            .. " | Не определена категория у лотов: " .. unknown
    else
        hint.Text = "Юнит: " .. unitName .. " | Проверено лотов: " .. checked
    end

    return matches, checked, unknown
end

-- Кнопки и события.

add.Activated:Connect(function()
    local count = refreshUnits()

    search.Text = ""
    renderPicker()
    picker.Visible = true

    if count == 0 then
        setStatus(
            "Список пуст",
            "Сначала открой Marketplace, чтобы игра загрузила карточки.",
            C.gold
        )
    else
        setStatus(
            "Найдено юнитов: " .. count,
            "Введи часть названия в поиск.",
            C.green
        )
    end
end)

refresh.Activated:Connect(function()
    local count = refreshUnits()
    renderPicker()

    setStatus(
        "Обновлено: " .. count,
        "Список собран из загруженных карточек Marketplace.",
        C.green
    )
end)

search:GetPropertyChangedSignal("Text"):Connect(renderPicker)

pickerClose.Activated:Connect(function()
    picker.Visible = false
end)

editorClose.Activated:Connect(function()
    editor.Visible = false
end)

save.Activated:Connect(function()
    if not selectedName or not watchlist[selectedName] then
        return
    end

    local crate = isCrateName(selectedName)

    for _, cat in ipairs(categories) do
        if not crate or cat == "Regular" then
            local n = tonumber(editBoxes[cat].Text)

            if not n or n < 0 then
                setStatus(
                    "Неверный лимит",
                    "Введи число 0 или больше.",
                    C.red
                )
                return
            end

            watchlist[selectedName][cat] = n
        else
            watchlist[selectedName][cat] = 0
        end
    end

    watchlist[selectedName] = normalizeLimits(
        selectedName,
        watchlist[selectedName]
    )

    saveSettings()
    editor.Visible = false
    renderWatchlist()

    setStatus(
        "Лимиты сохранены",
        selectedName,
        C.green
    )
end)

delete.Activated:Connect(function()
    if selectedName then
        watchlist[selectedName] = nil
        saveSettings()
        editor.Visible = false
        renderWatchlist()

        setStatus(
            "Юнит удалён",
            "Он удалён из watchlist.",
            C.gold
        )
    end
end)

autoToggle.Activated:Connect(function()
    autoBuy = not autoBuy

    autoToggle.Text = autoBuy and "🛒 АВТО: ВКЛ" or "🛒 АВТО: ВЫКЛ"
    autoToggle.BackgroundColor3 = autoBuy and C.green or C.panel2

    if autoBuy then
        setStatus(
            "Автопокупка включена",
            "Покупка возможна только при совпадении ID, цены и категории.",
            C.green
        )
    else
        setStatus(
            "Автопокупка выключена",
            "Сканер продолжает работать отдельно.",
            C.gold
        )
    end
end)

scanButton.Activated:Connect(function()
    running = not running

    if running then
        scanButton.Text = "■ ОСТАНОВИТЬ"
        scanButton.BackgroundColor3 = C.red

        setStatus(
            "Сканирование включено",
            "Открой See More у юнита из watchlist.",
            C.green
        )
    else
        scanButton.Text = "▶ СКАНИРОВАТЬ"
        scanButton.BackgroundColor3 = C.green

        setStatus(
            "Сканирование остановлено",
            "",
            C.gold
        )
    end
end)

-- Загрузка настроек и первый рендер.

loadSettings()
renderWatchlist()

if type(readfile) ~= "function" or type(writefile) ~= "function" then
    hint.Text = "В этом executor сохранение настроек недоступно."
end

-- Основной цикл сканирования.

task.spawn(function()
    while gui.Parent do
        if running then
            local ok, matches, checked, unknown = pcall(scan)

            if ok then
                status.Text = "● Лотов: " .. checked
                    .. " | Подходящих: " .. matches

                if matches > 0 then
                    status.TextColor3 = C.green
                elseif unknown > 0 then
                    status.TextColor3 = C.gold
                else
                    status.TextColor3 = C.muted
                end
            else
                setStatus(
                    "Ошибка сканирования",
                    tostring(matches),
                    C.red
                )
            end
        end

        task.wait(SCAN_INTERVAL)
    end
end)

-- Обновление списка юнитов, пока открыто окно выбора.

task.spawn(function()
    while gui.Parent do
        if picker.Visible then
            refreshUnits()
            renderPicker()
        end

        task.wait(4)
    end
end)

setStatus(
    "UnitSniper v2.4 запущен",
    "Открой Marketplace и нажми +, чтобы добавить юнитов.",
    C.green
)
