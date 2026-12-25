local addon, ns = ...
local effects, enchants = {}, {}
local hands = {}
local auraUnknown, enchantUnknown

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function readAuras()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then
        return true
    end
    local unknown = false
    for i = 1, 255 do
        local info = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
        if secret(info) then
            return true
        elseif not info then
            break
        elseif secret(info.spellId) or secret(info.expirationTime) or secret(info.duration) then
            unknown = true
        elseif info.spellId then
            effects[info.spellId] = { ends = info.expirationTime or 0, duration = info.duration or 0 }
        end
    end
    return unknown
end

local function readEnchants()
    local unknown = false
    local slots = Enum.WeaponSlot
    for _, hand in ipairs({ slots and slots.MainHand or 0, slots and slots.OffHand or 1 }) do
        local entries = C_Item.GetWeaponEnchantInfo(hand)
        if secret(entries) or not entries then
            return true
        end
        for _, entry in ipairs(entries) do
            if secret(entry) or secret(entry.hasEnchant) or secret(entry.enchantID) or secret(entry.timeLeft) then
                unknown = true
            elseif entry.hasEnchant and entry.enchantID and entry.enchantID > 0 then
                local id = entry.enchantID
                local remaining = (entry.timeLeft or 0) / 1000
                local expires = remaining > 0 and (GetTime() + remaining) or 0
                hands[#hands + 1] = { hand = hand, key = -id, ends = expires }
                if not enchants[id] or expires > enchants[id].ends then
                    enchants[id] = { ends = expires, duration = math.max(1800, remaining) }
                end
            end
        end
    end
    return unknown
end

function ns.Scan()
    wipe(effects)
    wipe(enchants)
    wipe(hands)
    local ok, result = pcall(readAuras)
    auraUnknown = not ok or result
    ok, result = pcall(readEnchants)
    enchantUnknown = not ok or result
    ns.Revalue()
end

function ns.Bags(id, bank)
    return C_Item.GetItemCount(id, bank or false) or 0
end

-- 只在角色银行开放时写入记录。按物品 ID 保存纯银行数量，换专精和背包变化时不会重复计数。
local function bankCount(id)
    local total = C_Item.GetItemCount(id, true)
    local carried = C_Item.GetItemCount(id, false)
    if not secret(total) and not secret(carried) and total and carried and total >= carried then
        return total - carried
    end
end

function ns.SyncBank()
    if not ns.atBank or ns.transfer or (ns.BankAccess and not ns.BankAccess()) then
        return
    end
    local counts = {}
    for id in pairs(ns.items) do
        counts[id] = bankCount(id)
    end
    for id in pairs(ns.db.custom) do
        counts[id] = bankCount(id)
    end
    ns.db.bankCounts = counts
    ns.db.bankTime = time and time()
end

local function stored(id)
    local counts = ns.db.bankCounts
    return counts and counts[id]
end

-- 使用按钮、图标和角标始终指向同一个具体 ID。战斗锁定期间不换绑定。
local function available(id)
    return not ns.Eligible or ns.Eligible(id)
end

function ns.Carried(id, forUse)
    if forUse and ns.levelKeys then
        local spare = ns.SparePotion(id)
        if spare then return spare end
    end
    local choices = ns.variants[id]
    if choices then
        for i = #choices, 1, -1 do
            local other = choices[i]
            if (id == 2892 or id == 6947) and available(other) and ns.Bags(other) > 0 then
                return other
            end
        end
        if ns.Bags(id) == 0 then
            for _, other in ipairs(choices) do
                if available(other) and ns.Bags(other) > 0 then
                    return other
                end
            end
        end
    end
    return id
end

local function lookup(id)
    local data = ns.Record(id)
    if data[6] > 0 then
        return enchants[data[6]], enchantUnknown, true
    end
    if data[5] > 0 then
        return effects[data[5]], auraUnknown and data[3] ~= 5, data[3] ~= 5
    end
    return nil, false, false
end

function ns.Status(id, actual)
    local count = ns.Bags(actual)
    local spare = actual ~= id and not ns.variants[id]
    local total = spare and ns.Bags(id) or count
    local storage = stored(id)
    local active, unknown, monitor = lookup(actual)
    if ns.variants[id] then
        total = ns.Bags(id)
        active = active or lookup(id)
        for _, other in ipairs(ns.variants[id]) do
            if available(other) then
                total = total + ns.Bags(other)
                local otherBank = stored(other)
                storage = storage and otherBank and storage + otherBank
                active = active or lookup(other)
            end
        end
    end
    local goal = ns.Goal(id)
    -- 同类绑定变体只抵扣库存。备货、查价、购物都使用方案中的可交易物品。
    local canBuy = ns.CanBuy(id)
    local deficit, take = ns.Deficit(goal, total, storage, ns.db.bank ~= false)
    return {
        id = id,
        actual = actual,
        spare = spare,
        count = count,
        total = total,
        bank = storage,
        goal = goal,
        canBuy = canBuy,
        deficit = canBuy and deficit or 0,
        selfNeed = canBuy == false and deficit or 0,
        unknownBind = canBuy == nil,
        unsynced = ns.db.bank ~= false and storage == nil,
        take = take,
        needed = deficit + take,
        active = active,
        state = ns.State(count, active, unknown, monitor),
    }
end

function ns.TimeLeft(active)
    if not active or active.ends == 0 then
        return ""
    end
    local seconds = math.max(0, math.ceil(active.ends - GetTime()))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function ns.AuctionPrice(id)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.GetAuctionPriceByItemID then
        local ok, price = pcall(api.GetAuctionPriceByItemID, addon, id)
        if ok and not secret(price) and type(price) == "number" and price > 0 then
            return math.floor(price)
        end
    end
end

local goldIcon = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:1:0|t"
local silverIcon = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:1:0|t"
local copperIcon = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:1:0|t"

function ns.Coins(price)
    if not price then
        return "—"
    end
    if price == 0 then
        return "0" .. goldIcon
    end
    local gold = math.floor(price / 10000)
    local silver = math.floor(price / 100) % 100
    local copper = price % 100
    local parts = {}
    if gold > 0 then
        local digits = tostring(gold):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
        parts[#parts + 1] = digits .. goldIcon
    end
    if silver > 0 then
        parts[#parts + 1] = silver .. silverIcon
    end
    if copper > 0 then
        parts[#parts + 1] = copper .. copperIcon
    end
    return table.concat(parts, " ")
end

function ns.Price(id, compact)
    local price = ns.AuctionPrice(id)
    local text = ns.Coins(price)
    if compact then
        text = text:gsub(":12:12:", ":10:10:")
    end
    return text, price
end

-- 按实际效果查来源，独立于当前展示的专精和备货目标。附魔和法术使用不同的键。
local sources, counts, lost = {}, {}, {}
local function indexItems(items)
    for id, data in pairs(items) do
        local key = data[6] > 0 and -data[6] or data[5]
        if key ~= 0 then
            sources[key] = sources[key] or {}
            table.insert(sources[key], id)
        end
    end
end

function ns.IndexEffects()
    wipe(sources)
    indexItems(ns.items)
    indexItems(ns.db.custom)
    ns.db.origins = ns.db.origins or {}
    for _, ids in pairs(sources) do
        if #ids > 1 then
            for _, id in ipairs(ids) do
                counts[id] = ns.Bags(id)
            end
        end
    end
end

-- 多种食物可能给出同一个“进食充分”。只用背包的减少量辨别来源，不按减少量计费。
function ns.CheckSharedItems()
    local now = GetTime()
    for id, previous in pairs(counts) do
        local count = ns.Bags(id)
        if count < previous and not ns.atBank and not ns.transfer and not ns.bankSettling then
            lost[id] = now
        end
        counts[id] = count
    end
end

local function sourceID(key, ids, effect, now)
    if #ids == 1 then
        return ids[1]
    end
    local slot = key .. "/" .. (effect.hand or "")
    local saved = ns.db.origins[slot]
    if saved and effect.ends > 0 and math.abs(saved.ends - effect.ends) < 2 then
        return saved.id
    end
    local start = effect.duration and (effect.ends - effect.duration) or now
    local found
    for _, id in ipairs(ids) do
        local since = lost[id]
        local window = ns.Record(id)[3] == 4 and 15 or 2
        if since and now - since <= window and math.abs(start - since) <= window then
            if found then
                return nil
            end
            found = id
        end
    end
    if found then
        ns.db.origins[slot] = { id = found, ends = effect.ends }
        lost[found] = nil
    end
    return found
end

function ns.Revalue()
    local now = GetTime()
    local result = { total = 0, missing = 0, restricted = auraUnknown or enchantUnknown }
    local function add(key, effect)
        local ids = sources[key]
        if not ids or (effect.ends > 0 and effect.ends <= now) then
            return
        end
        if effect.ends > 0 and (not result.expires or effect.ends < result.expires) then
            result.expires = effect.ends
        end
        local id = sourceID(key, ids, effect, now)
        local price = id and ns.AuctionPrice(id)
        local name = ns.Record(id or ids[1])[1]
        if not id then
            local cat = ns.Record(ids[1])[3]
            name = cat == 4 and "进食充分" or ns.categories[cat]
        end
        if price then
            result.total = result.total + price
        else
            result.missing = result.missing + 1
        end
        result[#result + 1] = { id = id, name = name, price = price }
    end
    for key, effect in pairs(effects) do
        add(key, effect)
    end
    for _, hand in ipairs(hands) do
        add(hand.key, hand)
    end
    table.sort(result, function(a, b) return a.name < b.name end)
    ns.value = result
end
