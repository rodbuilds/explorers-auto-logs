package.path = package.path .. ";data/scripts/lib/?.lua"
include("utility")

local config = {
    enableLogging = true,
    customMessage = "Visited by ${playerName}",
    addCoordinates = true,
    addTimestamp = true
}

local loggedPlayers = {}
local lastPlayerCheck = 0

function initialize()
    if onServer() then
        local x, y = Sector():getCoordinates()
        print("=== SECTOR VISIT LOGGER: Initialized for sector", x, y, "===")
        -- Immediate check for existing players
        checkForPlayers()
        lastPlayerCheck = 0
    end
end

function updateServer(timeStep)
    if not onServer() then return end
    
    lastPlayerCheck = lastPlayerCheck + timeStep
    if lastPlayerCheck >= 5.0 then
        lastPlayerCheck = 0
        checkForPlayers()
    end
end

function checkForPlayers()
    local players = {}
    local x, y = Sector():getCoordinates()
    
    local sectorPlayers = {Sector():getPlayers()}
    for _, player in pairs(sectorPlayers) do
        if player then
            table.insert(players, player)
        end
    end
    
    if #players == 0 then
        local allPlayers = {Server():getPlayers()}
        for _, player in pairs(allPlayers) do
            if player then
                local px, py = player:getSectorCoordinates()
                if px == x and py == y then
                    table.insert(players, player)
                end
            end
        end
    end
    
    for _, player in pairs(players) do
        if player then
            local playerKey = string.format("%s_%d_%d", player.name, x, y)
            if not loggedPlayers[playerKey] then
                print("=== Found new player:", player.name, "in sector", x, y, "===")
                serverCreateVisitNote(player.index, x, y)
            end
        end
    end
end

function serverCreateVisitNote(playerIndex, x, y)
    if not onServer() then return end
    
    local player = Player(playerIndex)
    if not player or not config.enableLogging then
        return 
    end
    
    local playerKey = string.format("%s_%d_%d", player.name, x, y)
    if loggedPlayers[playerKey] then
        return
    end
    
    print("=== Creating visit note for", player.name, "at", x, y, "===")
    
    local faction = player
    local existingSector = faction:getKnownSector(x, y)
    local view = existingSector or SectorView()
    local existingNoteText = ""
    
    if existingSector and existingSector.note and existingSector.note.text then
        existingNoteText = existingSector.note.text
    end
    
    if existingNoteText ~= "" and string.find(string.lower(existingNoteText), "visited") then
        loggedPlayers[playerKey] = true
        return
    end
    
    local newVisitText = config.customMessage:gsub("${playerName}", player.name)
    
    if config.addCoordinates then
        if newVisitText ~= "" then newVisitText = newVisitText .. "\n" end
        newVisitText = newVisitText .. string.format("Coordinates: (%d:%d)", x, y)
    end
    
    if config.addTimestamp then
        if newVisitText ~= "" then newVisitText = newVisitText .. "\n" end
        newVisitText = newVisitText .. "Visited: " .. os.date("%Y-%m-%d %H:%M:%S")
    end
    
    local finalNoteText = ""
    if existingNoteText ~= "" then
        finalNoteText = existingNoteText .. "\n\n--- Visit Log ---\n" .. newVisitText
    else
        finalNoteText = newVisitText
    end
    
    view.note = finalNoteText
    
    if not view.tagIconPath or view.tagIconPath == "" then 
        view.tagIconPath = "data/textures/icons/nothing.png"
    end
    
    view.timeStamp = Server().unpausedRuntime
    faction:addKnownSector(view)
    
    loggedPlayers[playerKey] = true
    print("=== SUCCESS: Visit note created ===")
end

function onPlayerEntered(playerIndex)
    if onServer() then
        local x, y = Sector():getCoordinates()
        serverCreateVisitNote(playerIndex, x, y)
    end
end