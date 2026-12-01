local framework = Config.Framework or 'qb'
local inventoryType = Config.Inventory or 'auto'

if inventoryType == 'auto' then
    if framework == 'qb' then
        inventoryType = 'qb-inventory'
    elseif framework == 'qbox' then
        inventoryType = 'ox_inventory'
    elseif framework == 'esx' then
        inventoryType = 'esx'
    end
end

local supported = {
    qb = { ['qb-inventory'] = true, ox_inventory = true },
    esx = { esx = true, ox_inventory = true },
    qbox = { ox_inventory = true }
}

assert(supported[framework] and supported[framework][inventoryType], ('[wonev-shops] Gecersiz framework/envanter: %s / %s'):format(tostring(framework), tostring(inventoryType)))

local coreName = ({ qb = 'qb-core', esx = 'es_extended', qbox = 'qbx_core' })[framework]
assert(GetResourceState(coreName) == 'started', ('[wonev-shops] Framework baslatilmamis: %s'):format(coreName))
if inventoryType ~= 'esx' then
    assert(GetResourceState(inventoryType) == 'started', ('[wonev-shops] Envanter baslatilmamis: %s'):format(inventoryType))
end

local core
if framework == 'qb' then
    core = exports['qb-core']:GetCoreObject()
elseif framework == 'esx' then
    core = exports['es_extended']:getSharedObject()
end

ShopBridge = {}
ShopInventory = {}

function ShopBridge.getPlayer(src)
    if framework == 'qb' then
        return core.Functions.GetPlayer(src)
    elseif framework == 'esx' then
        return core.GetPlayerFromId(src)
    end
    return exports.qbx_core:GetPlayer(src)
end

function ShopBridge.getMoney(src, moneyType)
    local player = ShopBridge.getPlayer(src)
    if not player then return nil end
    if framework == 'qb' then
        return tonumber(player.Functions.GetMoney(moneyType))
    elseif framework == 'qbox' then
        return tonumber(exports.qbx_core:GetMoney(src, moneyType))
    elseif moneyType == 'cash' then
        return tonumber(player.getMoney())
    elseif moneyType == 'bank' then
        local account = player.getAccount('bank')
        return account and tonumber(account.money) or nil
    end
    return nil
end

function ShopBridge.removeMoney(src, moneyType, amount)
    local player = ShopBridge.getPlayer(src)
    if not player then return false end
    if framework == 'qb' then
        return player.Functions.RemoveMoney(moneyType, amount, 'wonev-shops-purchase') == true
    elseif framework == 'qbox' then
        return exports.qbx_core:RemoveMoney(src, moneyType, amount, 'wonev-shops-purchase') == true
    end
    local before = ShopBridge.getMoney(src, moneyType)
    if not before or before < amount then return false end
    if moneyType == 'cash' then
        player.removeMoney(amount, 'wonev-shops-purchase')
    else
        player.removeAccountMoney('bank', amount, 'wonev-shops-purchase')
    end
    local after = ShopBridge.getMoney(src, moneyType)
    return after ~= nil and after <= before - amount
end

function ShopBridge.addMoney(src, moneyType, amount)
    local player = ShopBridge.getPlayer(src)
    if not player then return false end
    if framework == 'qb' then
        return player.Functions.AddMoney(moneyType, amount, 'wonev-shops-refund') == true
    elseif framework == 'qbox' then
        return exports.qbx_core:AddMoney(src, moneyType, amount, 'wonev-shops-refund') == true
    end
    local before = ShopBridge.getMoney(src, moneyType)
    if not before then return false end
    if moneyType == 'cash' then
        player.addMoney(amount, 'wonev-shops-refund')
    else
        player.addAccountMoney('bank', amount, 'wonev-shops-refund')
    end
    local after = ShopBridge.getMoney(src, moneyType)
    return after ~= nil and after >= before + amount
end

function ShopInventory.exists(id)
    if inventoryType == 'qb-inventory' then
        return core.Shared and core.Shared.Items and core.Shared.Items[id] ~= nil or false
    elseif inventoryType == 'ox_inventory' then
        return exports.ox_inventory:Items(id) ~= nil
    end
    local all = core.GetItems and core.GetItems() or core.Items
    if all then return all[id] ~= nil end
    return false
end

function ShopInventory.count(src, id)
    if inventoryType == 'qb-inventory' then
        local player = ShopBridge.getPlayer(src)
        if not player then return nil end
        local count = 0
        for _, entry in pairs(player.PlayerData.items or {}) do
            if entry and entry.name == id then
                count = count + (tonumber(entry.amount) or 0)
            end
        end
        return count
    elseif inventoryType == 'ox_inventory' then
        return tonumber(exports.ox_inventory:GetItemCount(src, id))
    end
    local player = ShopBridge.getPlayer(src)
    if not player then return nil end
    local item = player.getInventoryItem(id)
    return item and tonumber(item.count) or nil
end

function ShopInventory.canCarry(src, order)
    if inventoryType == 'ox_inventory' then
        local totalWeight = 0
        for _, item in ipairs(order.items) do
            local definition = exports.ox_inventory:Items(item.id)
            if not definition then return false, item.name, 'missing_item' end
            totalWeight = totalWeight + (tonumber(definition.weight) or 0) * item.quantity
        end
        if not exports.ox_inventory:CanCarryWeight(src, totalWeight) then
            return false, 'Basket', 'weight'
        end
    end

    for _, item in ipairs(order.items) do
        local fits, reason
        if inventoryType == 'qb-inventory' then
            fits, reason = exports['qb-inventory']:CanAddItem(src, item.id, item.quantity)
        elseif inventoryType == 'ox_inventory' then
            fits = exports.ox_inventory:CanCarryItem(src, item.id, item.quantity)
            if not fits then
                local definition = exports.ox_inventory:Items(item.id)
                local itemWeight = definition and (tonumber(definition.weight) or 0) * item.quantity or 0
                if itemWeight > 0 and not exports.ox_inventory:CanCarryWeight(src, itemWeight) then
                    reason = 'weight'
                else
                    reason = 'slots_or_restriction'
                end
            end
        else
            local player = ShopBridge.getPlayer(src)
            fits = player and player.canCarryItem(item.id, item.quantity) or false
            if not fits then
                reason = 'capacity_or_restriction'
                if framework == 'esx' and player then
                    local currentWeight, maxWeight, itemWeight
                    local currentOK, currentResult = pcall(function() return player.getWeight() end)
                    local maxOK, maxResult = pcall(function() return player.getMaxWeight() end)
                    if currentOK then currentWeight = tonumber(currentResult) end
                    if maxOK then maxWeight = tonumber(maxResult) end
                    local definition = core.GetItems and core.GetItems() or core.Items
                    if type(definition) == 'table' and type(definition[item.id]) == 'table' then
                        itemWeight = tonumber(definition[item.id].weight)
                    end
                    if currentWeight and maxWeight and itemWeight and currentWeight + itemWeight * item.quantity > maxWeight then
                        reason = 'weight'
                    end
                    if Config.DebugInventory then
                        print(('[wonev-shops][ESX] Rejected item=%s quantity=%s currentWeight=%s maxWeight=%s itemWeight=%s reason=%s'):format(
                            tostring(item.id), tostring(item.quantity), tostring(currentWeight),
                            tostring(maxWeight), tostring(itemWeight), reason
                        ))
                    end
                end
            end
        end
        if not fits then return false, item.name, reason or 'unknown' end
    end
    return true
end

function ShopInventory.add(src, id, amount)
    if inventoryType == 'qb-inventory' then
        local success, slot = exports['qb-inventory']:AddItem(src, id, amount, false, false, 'wonev-shops-purchase')
        return success == true, type(slot) == 'table' and slot.slot or nil
    elseif inventoryType == 'ox_inventory' then
        local success, slotData = exports.ox_inventory:AddItem(src, id, amount)
        return success == true, type(slotData) == 'table' and slotData.slot or nil
    end
    local player = ShopBridge.getPlayer(src)
    if not player then return false end
    local result = player.addInventoryItem(id, amount)
    return result ~= false, nil
end

function ShopInventory.remove(src, id, amount, slot)
    if inventoryType == 'qb-inventory' then
        return exports['qb-inventory']:RemoveItem(src, id, amount, slot or false, 'wonev-shops-rollback') == true
    elseif inventoryType == 'ox_inventory' then
        return exports.ox_inventory:RemoveItem(src, id, amount, nil, slot) == true
    end
    local player = ShopBridge.getPlayer(src)
    if not player then return false end
    local result = player.removeInventoryItem(id, amount)
    return result ~= false
end

print(('[wonev-shops] Framework: %s | Envanter: %s | Target: %s'):format(framework, inventoryType, tostring(Config.Target)))
