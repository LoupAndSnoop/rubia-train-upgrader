
local ROLLING_STOCK_REQ = 1000
local GREEN_COLOR = "[color=0,200,0]"
local RED_COLOR = "[color=200,0,0]"
--bool and GREEN_COLOR or RED_COLOR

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

--Propagate item filters to the rest of the item slots of the wagon
local function extend_item_filters()
    local INVENTORY_SIZE_INITIAL = prototypes.entity["cargo-wagon"].get_inventory_size(defines.inventory.cargo_wagon) 
    local INVENTORY_SIZE_FINAL = prototypes.entity["rubia-armored-cargo-wagon"].get_inventory_size(defines.inventory.cargo_wagon) 

    for _, surface in pairs(game.surfaces) do
        if surface.name == "rubia" then goto continue end
        local wagons = surface.find_entities_filtered{name = "rubia-armored-cargo-wagon"}
        for _, wagon in pairs(wagons) do
            if wagon and wagon.valid then
                local inventory = wagon.get_inventory(defines.inventory.cargo_wagon)
                if inventory then
                    --Duplicate the whole thing however many slots it is
                    local duplicates = math.floor(INVENTORY_SIZE_FINAL / INVENTORY_SIZE_INITIAL)
                    for j = 1, duplicates - 1 do
                        for i = 1, INVENTORY_SIZE_INITIAL do
                            inventory.set_filter(i + INVENTORY_SIZE_INITIAL * j, inventory.get_filter(i))
                        end
                    end
                    --Extend first slot to everything else
                    local filter = inventory and inventory.get_filter(1)
                    if filter then
                        for i = INVENTORY_SIZE_INITIAL * duplicates + 1, INVENTORY_SIZE_FINAL do
                            inventory.set_filter(i, filter)
                        end
                    end
                end
            end
        end
        ::continue::
    end
end


script.on_init(function()
    --Don’t do anti cheat checks for new games or simulations.
    if game.simulation then return end
    
    if game.tick < 10 then error{"error-messages.ineffective-train-upgrade"} end

    if not game.surfaces.rubia then error{"", {"error-messages.rubia-does-not-exist"}, {"error-messages.train-migrator-base"}} end

    local trashdragon_done = false
    for _, force in pairs(game.forces) do
        if force.technologies["rubia-project-trashdragon"].researched then
            trashdragon_done = true; break
        end
    end
    if not trashdragon_done then error{"", {"error-messages.trashdragon-incomplete"}, {"error-messages.train-migrator-base"}} end

    local roll_stocks = {"rubia-armored-locomotive", "rubia-armored-cargo-wagon", "rubia-armored-fluid-wagon"}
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
        local color = (current_count >= ROLLING_STOCK_REQ) and GREEN_COLOR or RED_COLOR
        table.insert(production_string, "      " .. color .. "__ENTITY__" .. entry .. "__ = " .. tostring(current_count) 
            .. " / " .. tostring(ROLLING_STOCK_REQ) .. "[/color]\n")
        sufficient_rolling_stock = sufficient_rolling_stock and (current_count >= ROLLING_STOCK_REQ)
    end

    if not sufficient_rolling_stock then error{"", {"error-messages.rolling-stock-insufficient"}, production_string, {"error-messages.train-migrator-base"}} end

    --Refuel to prevent jank from trains with insufficient fuel
    refuel_all_trains()

    if settings.startup["rtu-extend-item-filters"].value then
        extend_item_filters()
    end
end)

script.on_nth_tick(60,function() 
    game.print({"", GREEN_COLOR, {"error-messages.successful-migration"}, "[/color]"})
    script.on_nth_tick(60,nil)
end)