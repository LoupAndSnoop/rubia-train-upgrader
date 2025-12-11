
local ROLLING_STOCK_REQ = 1000

--Refuel all
local REFUEL = {name= "rocket-fuel", count = 5}
local function refuel_all_trains()
    for _, surface in pairs(game.surfaces) do
        if surface.name == "rubia" then goto continue end
        local trains = surface.find_entities_filtered{name = "rubia-armored-locomotive"}
        for _, train in pairs(trains) do
            if train and train.valid and train.get_fuel_inventory() 
                and train.get_fuel_inventory().can_insert(REFUEL) then
                train.get_fuel_inventory().insert(REFUEL)
            end
        end
    ::continue::
    end
end

script.on_init(function()
    --Don’t do anti cheat checks for new games or simulations.
    if game.simulation then return end
    if game.tick < 10 then
        game.print({"error-messages.ineffective-train-upgrade"})
        return
    end

    if not game.surfaces.rubia then error{"", {"error-messages.rubia-does-not-exist"}, {"error-messages.train-migrator-base"}} end

    local trashdragon_done = false
    for _, force in pairs(game.forces) do
        if force.technologies["rubia-project-trashdragon"].researched then
            trashdragon_done = true; break
        end
    end
    if not trashdragon_done then error{"", {"error-messages.trashdragon-incomplete"}, {"error-messages.train-migrator-base"}} end

    local roll_stocks = {"rubia-armored-locomotive", "rubia-armored-cargo-wagon", "rubia-armored-fluid-wagon"}
    --local roll_stock_count = {}
    local production_string = {""}
    local sufficient_rolling_stock = true
    for _, entry in pairs(roll_stocks) do
        local current_count = 0
        for _, force in pairs(game.forces) do
            local production_stats = force.get_item_production_statistics("rubia")
            for _, quality in pairs(prototypes.quality) do
                current_count = current_count + production_stats.get_input_count{name=entry, quality=quality}
            end
        end
        --roll_stock_count[entry] = current_count
        table.insert(production_string, "      __ENTITY__" .. entry .. "__ = " .. tostring(current_count) .. " / " .. tostring(ROLLING_STOCK_REQ) .. "\n")
        sufficient_rolling_stock = sufficient_rolling_stock and (current_count >= ROLLING_STOCK_REQ)
    end

    if not sufficient_rolling_stock then error{"", {"error-messages.rolling-stock-insufficient"}, production_string, {"error-messages.train-migrator-base"}} end

    --Refuel to prevent jank from trains with insufficient fuel
    refuel_all_trains()

    game.print({"error-messages.successful-migration"})
end)