if not game:IsLoaded() then
	game.Loaded:Wait()
end

if token == "" or channelId == "" then
    game.Players.LocalPlayer:Kick("Add your token or channelId to use")
end

local bb = game:GetService("VirtualUser")
game:service "Players".LocalPlayer.Idled:Connect(function()
    bb:CaptureController()
    bb:ClickButton2(Vector2.new())
end)

local HttpServ = game:GetService("HttpService")
local VirtualInputManager = game:GetService("VirtualInputManager")

-- Archivos locales
if not isfile("user.txt") then writefile("user.txt", "victim username") end
if not isfile("joined_ids.txt") then writefile("joined_ids.txt", "[]") end

local victimUser = readfile("user.txt")
local joinedIds = HttpServ:JSONDecode(readfile("joined_ids.txt"))
local didVictimLeave = false
local timer = 0

-- Función anti-idle de dispositivo
local function selectDevice()
    while task.wait(0.1) do
        local DeviceSelectGui = game.Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("DeviceSelect")
        if DeviceSelectGui then
            local Container = DeviceSelectGui:WaitForChild("Container")
            local button = Container:WaitForChild("Phone"):WaitForChild("Button")
            local buttonPos = button.AbsolutePosition
            local buttonSize = button.AbsoluteSize
            local centerX = buttonPos.X + buttonSize.X / 2
            local centerY = buttonPos.Y + buttonSize.Y / 2
            VirtualInputManager:SendMouseButtonEvent(centerX, centerY, 0, true, game, 1)
            VirtualInputManager:SendMouseButtonEvent(centerX, centerY, 0, false, game, 1)
        end
    end
end
task.spawn(selectDevice)

-- Mensajitos iniciales
task.delay(5, function()
    local count = 0
    while count < 2 do
        pcall(function()
            game:GetService('TextChatService').TextChannels.RBXGeneral:SendAsync('yo!')
        end)
        count += 1
        wait(5)
    end
end)

local waittime = delay or 2
wait(waittime)

-- Trade helpers
local notused = game:GetService('ReplicatedStorage'):WaitForChild('Trade'):WaitForChild('AcceptRequest')

local function saveJoinedId(messageId)
    table.insert(joinedIds, messageId)
    writefile("joined_ids.txt", HttpServ:JSONEncode(joinedIds))
end

local function acceptRequest()
    while task.wait(0.1) do
        game:GetService('ReplicatedStorage'):WaitForChild('Trade'):WaitForChild('AcceptRequest'):FireServer()
    end
end

local function acceptTrade()
    while task.wait(0.1) do
        game:GetService('ReplicatedStorage'):WaitForChild('Trade'):WaitForChild('AcceptTrade'):FireServer(unpack({[1] = 285646582}))
    end
end

-- Detectar si la víctima sale
local function waitForPlayerLeave()
    local playerRemovedConnection
    playerRemovedConnection = game.Players.PlayerRemoving:Connect(function(removedPlayer)
        if removedPlayer.Name == victimUser then
            if playerRemovedConnection then playerRemovedConnection:Disconnect() end
            didVictimLeave = true
        end
    end)
end

-- Estado de trade
local function IsTrading()
    local trade_status = game:GetService("ReplicatedStorage").Trade.GetTradeStatus:InvokeServer()
    return trade_status == "StartTrade"
end

local function tradeTimer()
    while task.wait(1) do
        if IsTrading() then
            timer = 0
        else
            timer = timer + 1
        end
    end
end

waitForPlayerLeave()
task.spawn(acceptRequest)
task.spawn(acceptTrade)
task.spawn(tradeTimer)

-- Auto join al botón "unirse"
local function autoJoin()
    local response = request({
        Url = "https://discord.com/api/v9/channels/"..channelId.."/messages?limit=10",
        Method = "GET",
        Headers = {
            ['Authorization'] = token,
            ['User-Agent'] = 'Mozilla/5.0',
            ["Content-Type"] = "application/json"
        }
    })

    if response.StatusCode == 200 then
        local messages = HttpServ:JSONDecode(response.Body)
        for _, message in ipairs(messages) do
            if message.components then
                for _, row in ipairs(message.components) do
                    if row.components then
                        for _, btn in ipairs(row.components) do
                            if btn.type == 2 and btn.label == "unirse" and btn.url then
                                if not table.find(joinedIds, tostring(message.id)) and (didVictimLeave or timer > 5) then
                                    saveJoinedId(tostring(message.id))
                                    -- Extraer placeId y gameInstanceId del link
                                    local placeId, jobId = string.match(btn.url, "placeId=(%d+)&gameInstanceId=([%w%-]+)")
                                    if placeId and jobId then
                                        writefile("user.txt", victimUser)
                                        game:GetService('TeleportService'):TeleportToPlaceInstance(tonumber(placeId), jobId)
                                        return
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

while wait(5) do
    autoJoin()
end
