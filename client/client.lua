local function resolveTargetSystem()
    local selected = Config.Target
    if selected == true then return 'qb-target' end
    if selected == false or selected == nil then return 'drawtext' end
    if selected == 'qb-target' or selected == 'ox_target' or selected == 'drawtext' then
        return selected
    end
    print('[wonev-shops] ' .. WonevTranslate('target_invalid', tostring(selected)))
    return 'drawtext'
end

local targetSystem = resolveTargetSystem()
local productTargetName = 'wonev_shops_products'
local cashierTargetName = 'wonev_shops_checkout'

local shopPeds = {}
local shopBlips = {}
local targetModels = {}
local objectInteractions = {}
local promptVisible = false
local menuOpen = false
local targetLabel = WonevTranslate('target_market')
local basketOrigin = nil
local shopPoints = {}
local objectHeightCache = {}
local lastPromptX, lastPromptY, lastPromptKind, lastPromptSecondary

local perf = Config.Performance or {}
local marketScanDistance = math.max(15.0, tonumber(perf.MarketScanDistance) or 28.0)
local pedSpawnDistance = math.max(marketScanDistance, tonumber(perf.PedSpawnDistance) or 65.0)
local pedDespawnDistance = math.max(pedSpawnDistance + 10.0, tonumber(perf.PedDespawnDistance) or 95.0)
local farWait = math.max(800, tonumber(perf.FarWait) or 2000)
local shelfScanInterval = math.max(250, tonumber(perf.ShelfScanInterval) or 500)
local promptUpdateInterval = math.max(33, tonumber(perf.PromptUpdateInterval) or 66)

for _, loc in ipairs(Config.pedLocations or {}) do
    shopPoints[#shopPoints + 1] = vector3(loc.x, loc.y, loc.z)
end

local function createShopBlips()
    local settings = Config.Blips
    if not settings or not settings.Enabled or #shopBlips > 0 then return end

    for _, location in ipairs(Config.pedLocations or {}) do
        if location.blip ~= false then
            local blip = AddBlipForCoord(location.x, location.y, location.z)
            if blip and blip ~= 0 then
                SetBlipSprite(blip, tonumber(settings.Sprite) or 52)
                SetBlipDisplay(blip, tonumber(settings.Display) or 4)
                SetBlipScale(blip, tonumber(settings.Scale) or 0.75)
                SetBlipColour(blip, tonumber(settings.Color) or 2)
                SetBlipAsShortRange(blip, settings.ShortRange ~= false)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentString(tostring(location.blipName or settings.Name or 'Market'))
                EndTextCommandSetBlipName(blip)
                shopBlips[#shopBlips + 1] = blip
            end
        end
    end
end

local function removeShopBlips()
    for index = #shopBlips, 1, -1 do
        local blip = shopBlips[index]
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
        shopBlips[index] = nil
    end
end

local function isNearMarket(coords, radius)
    local radiusSquared = radius * radius
    for i = 1, #shopPoints do
        local shop = shopPoints[i]
        local dx = coords.x - shop.x
        local dy = coords.y - shop.y
        local dz = coords.z - shop.z
        if dx * dx + dy * dy + dz * dz <= radiusSquared then
            return true
        end
    end
    return false
end

local function notify(message, notificationType)
    SendNUIMessage({
        action = 'showNotification',
        type = notificationType or 'info',
        message = tostring(message),
        duration = 3700
    })
end

local function showError(message)
    notify(message, 'error')
end

local function showProducts(items)
    if type(items) ~= 'table' or #items == 0 then
        showError(WonevTranslate('market_empty'))
        return
    end

    local translatedItems = {}
    for _, item in ipairs(items) do
        local textKey = 'product_' .. tostring(item.item_name)
        local translated = WonevTranslate(textKey)
        translatedItems[#translatedItems + 1] = {
            item_name = item.item_name,
            name = translated == textKey and item.name or translated,
            price = item.price
        }
    end
    SendNUIMessage({ action = 'openItemsMenu', items = translatedItems })
    SetNuiFocus(true, true)
    menuOpen = true
end

local function showCheckout()
    SendNUIMessage({ action = 'openCheckoutMenu' })
    SetNuiFocus(true, true)
    menuOpen = true
end

local function prepareObjectInteractions()
    for _, location in ipairs(Config.Interaction or {}) do
        for _, object in ipairs(location.objects or {}) do
            if object.object_name then
                local hash = GetHashKey(object.object_name)
                if not objectInteractions[hash] then
                    objectInteractions[hash] = location.items
                end
            end
        end
    end
end

local function hideWorldPrompt()
    if not promptVisible then return end
    promptVisible = false
    lastPromptX, lastPromptY, lastPromptKind, lastPromptSecondary = nil, nil, nil, nil
    SendNUIMessage({ action = 'hideWorldPrompt' })
end

local function findNearbyInteractions(coords)
    local shelfDistance = tonumber(Config.WorldPromptDistance or Config.DrawTextDistance) or 2.0
    local cashierDistance = tonumber(Config.CheckoutPromptDistance) or 3.2
    local closestCashier, closestProducts
    local nearestCashierDistance = cashierDistance
    local nearestShelfDistance = shelfDistance

    for _, ped in pairs(shopPeds) do
        if DoesEntityExist(ped) then
            local distance = #(coords - GetEntityCoords(ped))
            if distance <= nearestCashierDistance then
                nearestCashierDistance = distance
                closestCashier = { type = 'checkout', entity = ped }
            end
        end
    end

    for modelHash, items in pairs(objectInteractions) do
        local object = GetClosestObjectOfType(
            coords.x, coords.y, coords.z, shelfDistance + 0.5,
            modelHash, false, false, false
        )
        if object ~= 0 and DoesEntityExist(object) then
            local distance = #(coords - GetEntityCoords(object))
            if distance <= nearestShelfDistance then
                nearestShelfDistance = distance
                closestProducts = { type = 'products', entity = object, items = items }
            end
        end
    end

    return closestCashier, closestProducts
end

local function getPromptWorldPosition(interaction)
    if interaction.type == 'checkout' then
        return GetPedBoneCoords(interaction.entity, 31086, 0.0, 0.0, 0.28)
    end

    local model = GetEntityModel(interaction.entity)
    local height = objectHeightCache[model]
    if not height then
        local _, maxDim = GetModelDimensions(model)
        height = maxDim and maxDim.z or 0.8
        objectHeightCache[model] = height
    end
    return GetOffsetFromEntityInWorldCoords(interaction.entity, 0.0, 0.0,
        height + (tonumber(Config.WorldPromptHeightOffset) or 0.18))
end

local function getPromptScreenPosition(interaction)
    if not interaction or not DoesEntityExist(interaction.entity) then return nil end

    local pos = getPromptWorldPosition(interaction)
    local onScreen, x, y = World3dToScreen2d(pos.x, pos.y, pos.z)
    if not onScreen or x < 0.02 or x > 0.98 or y < 0.04 or y > 0.95 then
        return nil
    end
    return x, y
end

local function updateWorldPrompt(primary, secondary)
    local x, y = getPromptScreenPosition(primary)
    if not x and secondary then
        x, y = getPromptScreenPosition(secondary)
    end
    if not x then
        hideWorldPrompt()
        return false
    end

    local secondaryKind = secondary and secondary.type or nil
    if not promptVisible
        or math.abs(x - (lastPromptX or 0)) > 0.0015
        or math.abs(y - (lastPromptY or 0)) > 0.0015
        or lastPromptKind ~= primary.type
        or lastPromptSecondary ~= secondaryKind then
        SendNUIMessage({
            action = 'showWorldPrompt',
            x = x,
            y = y,
            kind = primary.type,
            secondaryKind = secondaryKind
        })
        lastPromptX, lastPromptY = x, y
        lastPromptKind, lastPromptSecondary = primary.type, secondaryKind
    end
    promptVisible = true
    return true
end

local function activateInteraction(interaction)
    if interaction.type == 'checkout' then
        showCheckout()
    else
        showProducts(interaction.items)
    end
end

local function startWorldPromptInteractions()
    CreateThread(function()
        local primaryInteraction, secondaryInteraction
        local nextSearch = 0
        local nextPromptUpdate = 0
        local nextMarketCheck = 0
        local isMarketArea = false
        local shownOnScreen = false

        while true do
            if menuOpen then
                hideWorldPrompt()
                primaryInteraction, secondaryInteraction = nil, nil
                nextSearch = 0
                shownOnScreen = false
                Wait(350)
            else
                local now = GetGameTimer()

                if now >= nextMarketCheck then
                    isMarketArea = isNearMarket(GetEntityCoords(PlayerPedId()), marketScanDistance)
                    nextMarketCheck = now + (isMarketArea and 900 or farWait)
                    if not isMarketArea then
                        primaryInteraction, secondaryInteraction = nil, nil
                        nextSearch = 0
                        shownOnScreen = false
                        hideWorldPrompt()
                    end
                end

                if not isMarketArea then
                    Wait(farWait)
                else
                    if now >= nextSearch then
                        local cashier, shelf = findNearbyInteractions(GetEntityCoords(PlayerPedId()))
                        primaryInteraction = cashier or shelf
                        secondaryInteraction = cashier and shelf or nil
                        nextSearch = now + shelfScanInterval
                        nextPromptUpdate = 0
                    end

                    if primaryInteraction then
                        if now >= nextPromptUpdate then
                            shownOnScreen = updateWorldPrompt(primaryInteraction, secondaryInteraction)
                            nextPromptUpdate = now + promptUpdateInterval
                        end

                        local chosen
                        if shownOnScreen then
                            if secondaryInteraction then
                                DisableControlAction(0, 47, true)
                            end
                            if IsControlJustReleased(0, 38) then
                                chosen = primaryInteraction
                            elseif secondaryInteraction and IsDisabledControlJustReleased(0, 47) then
                                chosen = secondaryInteraction
                            end
                        end

                        if chosen then
                            hideWorldPrompt()
                            primaryInteraction, secondaryInteraction = nil, nil
                            shownOnScreen = false
                            nextSearch = 0
                            activateInteraction(chosen)
                        end
                        Wait(shownOnScreen and 0 or 100)
                    else
                        hideWorldPrompt()
                        shownOnScreen = false
                        Wait(200)
                    end
                end
            end
        end
    end)
end



local function createObjectTargets()
    if targetSystem == 'drawtext' then return end
    if GetResourceState(targetSystem) ~= 'started' then
        print('[wonev-shops] ' .. WonevTranslate('target_not_running', targetSystem))
        return
    end

    for _, location in ipairs(Config.Interaction or {}) do
        local items = location.items
        for _, object in ipairs(location.objects or {}) do
            local model = object.object_name
            if model and not targetModels[model] then
                if targetSystem == 'qb-target' then
                    exports['qb-target']:AddTargetModel(model, {
                        options = {{
                            type = 'client',
                            icon = 'fas fa-basket-shopping',
                            label = targetLabel,
                            action = function() showProducts(items) end
                        }},
                        distance = 1.5
                    })
                else
                    exports.ox_target:addModel(model, {{
                        name = productTargetName,
                        icon = 'fa-solid fa-basket-shopping',
                        label = targetLabel,
                        distance = 1.5,
                        onSelect = function() showProducts(items) end
                    }})
                end
                targetModels[model] = true
            end
        end
    end
end

local function addCashierTarget(ped)
    if targetSystem == 'drawtext' or GetResourceState(targetSystem) ~= 'started' then return end
    if targetSystem == 'qb-target' then
        exports['qb-target']:AddTargetEntity(ped, {
            options = {{
                type = 'client',
                icon = 'fas fa-cash-register',
                label = WonevTranslate('target_checkout'),
                action = showCheckout
            }},
            distance = 2.0
        })
    else
        exports.ox_target:addLocalEntity(ped, {{
            name = cashierTargetName,
            icon = 'fa-solid fa-cash-register',
            label = WonevTranslate('target_checkout'),
            distance = 2.0,
            onSelect = showCheckout
        }})
    end
end

local function removeCashierTarget(ped)
    if targetSystem == 'drawtext' or GetResourceState(targetSystem) ~= 'started' then return end
    if targetSystem == 'qb-target' then
        exports['qb-target']:RemoveTargetEntity(ped, WonevTranslate('target_checkout'))
    else
        exports.ox_target:removeLocalEntity(ped, cashierTargetName)
    end
end

local function removeObjectTargets()
    if targetSystem ~= 'drawtext' and GetResourceState(targetSystem) == 'started' then
        for model in pairs(targetModels) do
            if targetSystem == 'qb-target' then
                exports['qb-target']:RemoveTargetModel(model, targetLabel)
            else
                exports.ox_target:removeModel(model, productTargetName)
            end
        end
    end
    for model in pairs(targetModels) do
        targetModels[model] = nil
    end
end

local function spawnShopPed(index, location)
    local model = GetHashKey(location.npc)
    if not IsModelInCdimage(model) or not IsModelAPed(model) then
        print('[wonev-shops] ' .. WonevTranslate('ped_invalid', tostring(location.npc)))
        return
    end

    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(50) end
    if not HasModelLoaded(model) then
        print('[wonev-shops] ' .. WonevTranslate('ped_not_loaded', tostring(location.npc)))
        return
    end

    local ped = CreatePed(4, model, location.x, location.y, location.z - 0.90,
        location.h, false, false)
    SetModelAsNoLongerNeeded(model)
    if not DoesEntityExist(ped) then return end

    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    SetEntityAsMissionEntity(ped, true, true)
    shopPeds[index] = ped

    addCashierTarget(ped)
end

local function removeShopPed(index)
    local ped = shopPeds[index]
    shopPeds[index] = nil
    if not ped or not DoesEntityExist(ped) then return end
    removeCashierTarget(ped)
    DeletePed(ped)
end

local function startPedStreaming()
    CreateThread(function()
        local locations = Config.pedLocations or {}
        while true do
            local coords = GetEntityCoords(PlayerPedId())
            local nearby = false
            for index, location in ipairs(locations) do
                local dx = coords.x - location.x
                local dy = coords.y - location.y
                local dz = coords.z - location.z
                local distanceSquared = dx * dx + dy * dy + dz * dz

                if distanceSquared <= pedSpawnDistance * pedSpawnDistance then
                    nearby = true
                    if not shopPeds[index] or not DoesEntityExist(shopPeds[index]) then
                        spawnShopPed(index, location)
                    end
                elseif distanceSquared >= pedDespawnDistance * pedDespawnDistance then
                    if shopPeds[index] then removeShopPed(index) end
                end
            end
            Wait(nearby and 1200 or farWait)
        end
    end)
end

local function cleanup()
    removeShopBlips()
    removeObjectTargets()

    for index in pairs(shopPeds) do
        removeShopPed(index)
    end

    hideWorldPrompt()
    if menuOpen then SetNuiFocus(false, false) end
    menuOpen = false
    basketOrigin = nil
end

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        createShopBlips()
        if targetSystem == 'drawtext' then
            prepareObjectInteractions()
            startWorldPromptInteractions()
        else
            createObjectTargets()
        end
        startPedStreaming()
        return
    end

    if resourceName == targetSystem and targetSystem ~= 'drawtext' then
        for model in pairs(targetModels) do
            targetModels[model] = nil
        end
        createObjectTargets()
        for _, ped in pairs(shopPeds) do
            if DoesEntityExist(ped) then addCashierTarget(ped) end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    cleanup()
end)

RegisterNUICallback('wonev:basketStatus', function(data, cb)
    local count = tonumber(data and data.count) or 0
    if count <= 0 then
        basketOrigin = nil
    elseif not basketOrigin then
        basketOrigin = GetEntityCoords(PlayerPedId())
    end
    cb({ success = true })
end)

CreateThread(function()
    while true do
        if basketOrigin then
            Wait(1500)
            if basketOrigin then
                local ped = PlayerPedId()
                local current = GetEntityCoords(ped)
                local maxDistance = tonumber(Config.BasketResetDistance) or 30.0
                if #(current - basketOrigin) > maxDistance then
                    basketOrigin = nil
                    SendNUIMessage({ action = 'resetBasket' })
                    if menuOpen then
                        menuOpen = false
                        SetNuiFocus(false, false)
                    end
                    notify(WonevTranslate('basket_reset'), 'info')
                end
            end
        else
            Wait(1000)
        end
    end
end)

RegisterNUICallback('wonev:uiClosed', function(_, cb)
    menuOpen = false
    SetNuiFocus(false, false)
    cb({ success = true })
end)

local nextRequestId = 0
local pendingRequests = {}

local function requestShopServer(kind, data, callback)
    nextRequestId = nextRequestId + 1
    if nextRequestId > 2000000000 then nextRequestId = 1 end
    local id = nextRequestId
    pendingRequests[id] = callback
    TriggerServerEvent('wonev-shops:server:request', id, kind, data)
    SetTimeout(20000, function()
        local waiting = pendingRequests[id]
        if waiting then
            pendingRequests[id] = nil
            waiting({ success = false, message = WonevTranslate('checkout_response_unavailable') })
        end
    end)
end

RegisterNetEvent('wonev-shops:client:response', function(id, result)
    local callback = pendingRequests[id]
    if not callback then return end
    pendingRequests[id] = nil
    callback(result or { success = false, message = WonevTranslate('checkout_response_unavailable') })
end)

RegisterNUICallback('wonev:checkoutPreview', function(data, cb)
    requestShopServer('checkoutPreview', data, cb)
end)

RegisterNUICallback('wonev:checkout', function(data, cb)
    requestShopServer('checkout', data, function(result)
        if result and result.success then
            notify(WonevTranslate('checkout_success_notify'), 'success')
        end
        cb(result)
    end)
end)

RegisterNUICallback('wonev:getLocale', function(_, cb)
    local locale = WonevLocales[Config.Locale] and Config.Locale or 'tr'
    cb({ locale = locale, translations = WonevLocales[locale] })
end)
