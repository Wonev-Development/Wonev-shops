local checkoutInProgress = {}
local requestLimits = {}
local RATE_WINDOW = 10000
local PREVIEW_LIMIT = 15
local CHECKOUT_LIMIT = 4
local MAX_ITEMS = 60
local MAX_ITEM_QUANTITY = 20

local function balances(src)
    return {
        bank = ShopBridge.getMoney(src, 'bank') or 0,
        cash = ShopBridge.getMoney(src, 'cash') or 0
    }
end

local function nearCashier(source)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then return false end

    local coords = GetEntityCoords(ped)
    for _, location in ipairs(Config.pedLocations or {}) do
        local cashier = vector3(location.x, location.y, location.z)
        if #(coords - cashier) <= 4.0 then return true end
    end
    return false
end

local function getCatalog()
    local products = {}
    for _, location in ipairs(Config.Interaction or {}) do
        for _, item in ipairs(location.items or {}) do
            local id = item.item_name
            if type(id) == 'string' and not products[id] then
                local price = tonumber(item.price)
                if price and price > 0 and price == math.floor(price) then
                    local translationKey = 'product_' .. id
                    local productName = WonevTranslate(translationKey)
                    if productName == translationKey then productName = tostring(item.name or id) end
                    products[id] = { id = id, name = productName, price = price }
                end
            end
        end
    end
    return products
end

local function calculateOrder(data)
    if type(data) ~= 'table' or type(data.items) ~= 'table' then
        return nil, WonevTranslate('invalid_cart')
    end

    local count = 0
    for _ in pairs(data.items) do count = count + 1 end
    if count < 1 then return nil, WonevTranslate('empty_basket') end
    if count > MAX_ITEMS then return nil, WonevTranslate('too_many_lines') end

    local catalog = getCatalog()
    local seen = {}
    local items, total, totalQuantity = {}, 0, 0

    for index = 1, count do
        local entry = data.items[index]
        if type(entry) ~= 'table' then
            return nil, WonevTranslate('invalid_item_format')
        end
        local id = entry.id
        local quantity = entry.quantity
        if type(id) ~= 'string' or seen[id] then
            return nil, WonevTranslate('duplicate_item')
        end
        if type(quantity) ~= 'number' or quantity < 1 or quantity > MAX_ITEM_QUANTITY or quantity ~= math.floor(quantity) then
            return nil, WonevTranslate('invalid_quantity')
        end
        local product = catalog[id]
        if not product or not ShopInventory.exists(id) then
            return nil, WonevTranslate('product_unavailable', id)
        end
        seen[id] = true
        totalQuantity = totalQuantity + quantity
        if totalQuantity > MAX_ITEMS then
            return nil, WonevTranslate('quantity_total_max')
        end
        local lineTotal = product.price * quantity
        total = total + lineTotal
        items[#items + 1] = {
            id = id, name = product.name, price = product.price,
            quantity = quantity, lineTotal = lineTotal
        }
    end

    return { items = items, total = total }
end

local function errorResult(message, src)
    return { success = false, message = message, balances = src and ShopBridge.getPlayer(src) and balances(src) or nil }
end

local function checkoutPreview(src, data)
    if not ShopBridge.getPlayer(src) then return errorResult(WonevTranslate('player_missing')) end
    if not nearCashier(src) then return errorResult(WonevTranslate('cashier_too_far'), src) end

    local order, err = calculateOrder(data)
    if not order then return errorResult(err, src) end
    return { success = true, items = order.items, total = order.total, balances = balances(src) }
end

local function processCheckout(src, data)
    if not ShopBridge.getPlayer(src) then return errorResult(WonevTranslate('player_missing')) end
    if not nearCashier(src) then return errorResult(WonevTranslate('cashier_too_far'), src) end

    local order, err = calculateOrder(data)
    if not order then return errorResult(err, src) end

    local method = type(data) == 'table' and data.paymentMethod or nil
    if method ~= 'bank' and method ~= 'cash' then
        return errorResult(WonevTranslate('invalid_payment'), src)
    end

    local balance = ShopBridge.getMoney(src, method)
    if not balance or balance < order.total then
        return errorResult(WonevTranslate('insufficient_funds'), src)
    end

    local carryOK, carryResult, carryItem, carryReason = pcall(ShopInventory.canCarry, src, order)
    if not carryOK then
        print(('[wonev-shops] Inventory check failed for player %s: %s'):format(src, tostring(carryResult)))
        return errorResult(WonevTranslate('inventory_check_failed'), src)
    end
    if not carryResult then
        if Config.DebugInventory then
            print(('[wonev-shops] Inventory refused purchase | player=%s | item=%s | reason=%s | framework=%s | configured_inventory=%s'):format(
                src, tostring(carryItem), tostring(carryReason), tostring(Config.Framework), tostring(Config.Inventory)
            ))
        end
        if carryReason == 'weight' then
            return errorResult(WonevTranslate('inventory_weight', carryItem or ''), src)
        elseif carryReason == 'slots' then
            return errorResult(WonevTranslate('inventory_slots', carryItem or ''), src)
        end
        return errorResult(WonevTranslate('inventory_full', carryItem or ''), src)
    end

    local chargeOK, paid = pcall(ShopBridge.removeMoney, src, method, order.total)
    if not chargeOK or not paid then
        return errorResult(WonevTranslate('payment_failed'), src)
    end

    local delivered = {}
    local failed = false
    for _, item in ipairs(order.items) do
        local readOK, before = pcall(ShopInventory.count, src, item.id)
        if not readOK or before == nil then
            failed = true
            break
        end

        local addOK, added, slot = pcall(ShopInventory.add, src, item.id, item.quantity)
        local countOK, after = pcall(ShopInventory.count, src, item.id)
        local delta = countOK and after and math.max(0, after - before) or 0

        if delta > 0 then
            delivered[#delivered + 1] = { id = item.id, quantity = delta, slot = slot }
        end

        if not addOK or not added or not countOK or delta ~= item.quantity then
            failed = true
            break
        end
    end

    if failed then
        local rollbackOK = true
        for i = #delivered, 1, -1 do
            local entry = delivered[i]
            local removeOK, removed = pcall(ShopInventory.remove, src, entry.id, entry.quantity, entry.slot)
            if not removeOK or not removed then
                rollbackOK = false
            end
        end
        if rollbackOK then
            local refundOK, refunded = pcall(ShopBridge.addMoney, src, method, order.total)
            if refundOK and refunded then
                return errorResult(WonevTranslate('inventory_rollback_refund'), src)
            end
        end
        print(('[wonev-shops] KRITIK: oyuncu %s, tutar %s, odeme %s. Envanter geri alma veya iade kontrol edilmeli.'):format(src, order.total, method))
        return errorResult(WonevTranslate('inventory_delivery_error'), src)
    end

    return {
        success = true,
        message = WonevTranslate('purchase_complete'),
        total = order.total,
        paymentMethod = method,
        balances = balances(src)
    }
end

local function allowRequest(src, kind)
    local now = GetGameTimer()
    local current = requestLimits[src]
    if not current or now - current.started >= RATE_WINDOW then
        current = { started = now, preview = 0, checkout = 0 }
        requestLimits[src] = current
    end
    if kind == 'checkoutPreview' then
        if current.preview >= PREVIEW_LIMIT then return false end
        current.preview = current.preview + 1
    elseif kind == 'checkout' then
        if current.checkout >= CHECKOUT_LIMIT then return false end
        current.checkout = current.checkout + 1
    else
        return false
    end
    return true
end

RegisterNetEvent('wonev-shops:server:request', function(requestId, kind, data)
    local src = source
    if type(requestId) ~= 'number' or requestId < 1 or requestId > 2000000000 or requestId % 1 ~= 0 then return end
    if kind ~= 'checkoutPreview' and kind ~= 'checkout' then return end

    local result
    if not allowRequest(src, kind) then
        result = { success = false, message = 'Cok fazla istek. Biraz sonra tekrar dene.' }
    elseif kind == 'checkout' and checkoutInProgress[src] then
        result = { success = false, message = WonevTranslate('checkout_in_progress') }
    else
        if kind == 'checkout' then checkoutInProgress[src] = true end
        local ok, response = pcall(kind == 'checkout' and processCheckout or checkoutPreview, src, data)
        if kind == 'checkout' then checkoutInProgress[src] = nil end
        if not ok then
            print(('[wonev-shops] %s HATASI (%s): %s'):format(kind, src, tostring(response)))
            result = { success = false, message = WonevTranslate('server_checkout_failed') }
        else
            result = response
        end
    end
    TriggerClientEvent('wonev-shops:client:response', src, requestId, result)
end)

AddEventHandler('playerDropped', function()
    checkoutInProgress[source] = nil
    requestLimits[source] = nil
end)
