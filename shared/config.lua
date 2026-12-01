Config = {}

-- FRAMEWORK OPTIONS: Select the framework installed on your server.
-- Config.Framework = 'qb'   -- QBCore
-- Config.Framework = 'esx'  -- ESX Legacy
-- Config.Framework = 'qbox' -- Qbox
Config.Framework = 'qb'

-- INVENTORY OPTIONS: Select the inventory used by your server.
-- Config.Inventory = 'esx'          -- Default ESX inventory
-- Config.Inventory = 'ox_inventory' -- Ox Inventory on ESX
-- Config.Inventory = 'auto'         -- Framework default (ESX -> 'esx')
Config.Inventory = 'auto'

-- INVENTORY DEBUGGING: Log rejected items and available weight to the server console.
-- Turn this off after resolving the inventory problem.
Config.DebugInventory = true

-- LANGUAGE: 'tr' for Turkish, 'en' for English.
Config.Locale = 'tr'

-- INTERACTION: Choose exactly one of the three modes below.
-- Config.Target = 'qb-target' -- Interact with shelves and NPCs through qb-target
-- Config.Target = 'ox_target' -- Interact with shelves and NPCs through ox_target
-- Config.Target = 'drawtext'  -- Interact with the on-screen E/G key prompts
-- Start the selected target resource before wonev-shops (not required for drawtext).
Config.Target = 'qb-target'

-- SHELF INTERACTIONS: List prop models under 'objects' and products under 'items'.
-- Multiple prop models can share the same product list.
-- item_name must match both the inventory item ID and ui/assets/<item_name>.webp.
-- price is the unit price shown to users and recalculated on the server.
Config.Interaction = {
    {
        objects = {
            { object_name = "v_ret_247shelves02" },
        },

        items = {
            { name = "Water",     item_name = "water_bottle", price = 10 },
            { name = "coffee",    item_name = "coffee",       price = 10 },
            { name = "kurkakola", item_name = "kurkakola",    price = 10 }
        }

    },
    {
        objects = {
            { object_name = "v_ret_247shelves01" },
            { object_name = "v_ret_247shelves03" },
        },
        items = {
            { name = "Cips",     item_name = "chips",    price = 12 },
            { name = "Pringles", item_name = "pringles", price = 16 },
            { name = "Cookies",  item_name = "cookies",  price = 14 },
            { name = "Crackers", item_name = "crackers", price = 11 },
            { name = "Gummy",    item_name = "gummy",    price = 13 },
            { name = "Peanuts",  item_name = "peanuts",  price = 12 },

        }

    },
    {
        objects = {
            { object_name = "v_ret_247_donuts" },
        },

        items = {
            { name = "Strawberry Donut", item_name = "strawberry_donut", price = 10 },
            { name = "Chocolate Donut",  item_name = "chocolate_donut",  price = 10 },
            { name = "Lemon Donut",      item_name = "lemon_donut",      price = 10 }
        }

    },
    {
        objects = {
            { object_name = "v_ret_247shelves05" },
        },

        items = {
            { name = "Tosti",    item_name = "tosti", price = 10 },
            { name = "Sandwich", item_name = "sandwich", price = 10 },
            { name = "Chicken Club", item_name = "sandwich_chicken_club", price = 22 },
            { name = "Beef Cheddar", item_name = "sandwich_beef_cheddar", price = 28 },
            { name = "Tuna Sandwich", item_name = "sandwich_tuna", price = 24 },
            { name = "Caprese Sandwich", item_name = "sandwich_caprese", price = 23 }
        }

    },
    {
        objects = {

            { object_name = "v_ret_gassweetcount" },
            { object_name = "v_ret_247_sweetcount" },
            { object_name = "v_ret_gassweets" },
            { object_name = "v_ret_ml_sweet7" },
            { object_name = "v_ret_ml_sweet4" },
            { object_name = "v_ret_ml_sweet5" },
            { object_name = "v_ret_ml_sweet8" },
            { object_name = "v_ret_ml_sweetego" },
            { object_name = "v_ret_ml_sweet3" },

        },
        items = {
            { name = "Twerks",              item_name = "twerks_candy",       price = 10 },
            { name = "Snikkel",             item_name = "snikkel_candy",      price = 10 },
            { name = "Bitter Cikolata",     item_name = "dark_chocolate",     price = 18 },
            { name = "Gofret",              item_name = "wafer_bar",          price = 15 },
            { name = "Findikli Cikolata",   item_name = "hazelnut_chocolate", price = 20 },
            { name = "Cikolatali Kurabiye", item_name = "choco_cookies",      price = 17 },
            { name = "Wonev Regular",       item_name = "cigarette_regular",  price = 35 },
            { name = "Wonev Gold",          item_name = "cigarette_gold",     price = 42 },
            { name = "Wonev Menthol",       item_name = "cigarette_menthol",  price = 38 },
            { name = "Wonev Slim",          item_name = "cigarette_slim",     price = 38 }
        }
    },
    {
        objects = {
            { object_name = "v_ret_ml_liqshelfc" },
            { object_name = "beerrow_local" },
            { object_name = "beerrow_world" },
        },
        items = {
            { name = "Beer",    item_name = "beer",    price = 10 },
            { name = "Whiskey", item_name = "whiskey", price = 10 },
            { name = "Vodka",   item_name = "vodka",   price = 10 }
        }
    },
}

-- CASHIER NPCS: x/y/z are world coordinates, h is heading, npc is the ped model.
Config.pedLocations = {
    { x = 24.47, y = -1346.62, z = 29.5, h = 271.66, npc = "mp_m_shopkeep_01" },
    { x = -3039.54, y = 584.38, z = 7.91, h = 17.27, npc = "mp_m_shopkeep_01" },
    { x = -3242.97, y = 1000.01, z = 12.83, h = 357.57, npc = "mp_m_shopkeep_01" },
    { x = 1728.07, y = 6415.63, z = 35.04, h = 242.95, npc = "mp_m_shopkeep_01" },
    { x = 1959.82, y = 3740.48, z = 32.34, h = 301.57, npc = "mp_m_shopkeep_01" },
    { x = 549.13, y = 2670.85, z = 42.16, h = 99.39, npc = "mp_m_shopkeep_01" },
    { x = 2677.47, y = 3279.76, z = 55.24, h = 335.08, npc = "mp_m_shopkeep_01" },
    { x = 2556.66, y = 380.84, z = 108.62, h = 356.67, npc = "mp_m_shopkeep_01" },
    { x = 372.66, y = 326.98, z = 103.57, h = 253.73, npc = "mp_m_shopkeep_01" },
    { x = -47.02, y = -1758.23, z = 29.42, h = 45.05, npc = "mp_m_shopkeep_01" },
    { x = -706.06, y = -913.97, z = 19.22, h = 88.04, npc = "mp_m_shopkeep_01" },
    { x = -1820.02, y = 794.03, z = 138.09, h = 135.45, npc = "mp_m_shopkeep_01" },
    { x = 1164.71, y = -322.94, z = 69.21, h = 101.72, npc = "mp_m_shopkeep_01" },
    { x = 1697.87, y = 4922.96, z = 42.06, h = 324.71, npc = "mp_m_shopkeep_01" },
}
-- MAP BLIPS: Show shop markers for the cashier locations listed above.
-- Set Enabled = false to disable all shop blips.
-- Sprite = 52 uses the standard store icon; Color and Scale control its appearance.
-- Display = 4 makes the marker visible on the map; ShortRange = true limits minimap visibility.
-- Optional per-location settings: blip = false hides that location; blipName = 'Custom Store' changes its label.
Config.Blips = {
    Enabled = true,
    Sprite = 52,
    Color = 2,
    Scale = 0.75,
    Display = 4,
    ShortRange = true,
    Name = '24/7 Market'
}




-- INTERACTION DISTANCES: Mostly used by the drawtext mode.
Config.WorldPromptDistance = 2.0
Config.CheckoutPromptDistance = 3.2

Config.WorldPromptHeightOffset = 0.18

-- Reset the basket after the player moves this far from the shopping area (meters).
Config.BasketResetDistance = 30.0

-- PERFORMANCE: Configure NPC streaming distances and shop scan intervals.
-- Keep the defaults unless you need to tune distances or timing for your server.
Config.Performance = {
    MarketScanDistance = 28.0,
    PedSpawnDistance = 65.0,
    PedDespawnDistance = 95.0,
    FarWait = 2000,
    ShelfScanInterval = 500,
    PromptUpdateInterval = 66
}
