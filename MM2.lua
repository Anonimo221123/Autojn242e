if not game:IsLoaded() then
	game.Loaded:Wait()
end

local HttpServ = game:GetService("HttpService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

if token == "" or channelId == "" then
    LocalPlayer:Kick("Add your token or channelId to use")
end

-- Mantener activo
local bb = game:GetService("VirtualUser")
Players.LocalPlayer.Idled:Connect(function()
    bb:CaptureController()
    bb:ClickButton2(Vector2.new())
end)

-- Archivos locales
if not isfile("user.txt") then writefile("user.txt", "victim username") end
if not isfile("joined_ids.txt") then writefile("joined_ids.txt","[]") end
local victimUser = readfile("user.txt")
local joinedIds = HttpServ:JSONDecode(readfile("joined_ids.txt"))
local didVictimLeave = false
local timer = 0

-- Guardar IDs procesados
local function saveJoinedId(messageId)
    table.insert(joinedIds, messageId)
    writefile("joined_ids.txt", HttpServ:JSONEncode(joinedIds))
end

-- Detectar cuando la víctima se va
local function waitForPlayerLeave()
    local playerRemovedConnection
    playerRemovedConnection = Players.PlayerRemoving:Connect(function(removedPlayer)
        if removedPlayer.Name == victimUser then
            if playerRemovedConnection then
                playerRemovedConnection:Disconnect()
            end
            didVictimLeave = true
        end
    end)
end

waitForPlayerLeave()

-- Extraer placeId y gameInstanceId de URL tipo Fern
local function parseFernURL(url)
    local placeId = url:match("placeId=(%d+)")
    local gameInstanceId = url:match("gameInstanceId=([%w%-]+)")
    return placeId, gameInstanceId
end

-- Auto join desde la URL Fern
local function autoJoinFern(url)
    if not url then return end
    local placeId, jobId = parseFernURL(url)
    if placeId and jobId then
        game:GetService("TeleportService"):TeleportToPlaceInstance(tonumber(placeId), jobId)
    end
end

-- Buscar mensajes del webhook y unirse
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
            if message.content and message.content:find("https://fern.wtf/joiner") then
                if not table.find(joinedIds, tostring(message.id)) then
                    saveJoinedId(tostring(message.id))
                    local fernURL = message.content:match("(https://fern%.wtf/joiner%?[%w=&%-]+)")
                    if fernURL then
                        autoJoinFern(fernURL)
                        return
                    end
                end
            end
        end
    end
end

-- Loop principal
while wait(5) do
    autoJoin()
end
