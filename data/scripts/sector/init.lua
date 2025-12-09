package.path = package.path .. ";data/scripts/lib/?.lua"
include("utility")

-- This runs automatically whenever ANY sector is loaded
print("=== AUTO EXPLORE: Sector init loaded ===")

-- Automatically add our visit logger to every sector
if onServer() then
    local sector = Sector()
    if sector then
        sector:addScriptOnce("data/scripts/sector/sectorvisitlogger.lua")
        local x, y = sector:getCoordinates()
        print("=== AUTO EXPLORE: Added visit logger to sector", x, y, "===")
    end
end