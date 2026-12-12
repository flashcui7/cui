-- 在工作区根目录用 Lua 运行。只载入数据和计算函数，不注册游戏事件或创建界面。
local ns = {}
for _, file in ipairs({ "Catalog", "Plan", "Status" }) do
    local chunk = assert(loadfile("addons/YaoGuanZi/" .. file .. ".lua"))
    chunk("YaoGuanZi", ns)
end
ns.db = { plans = {}, last = {}, custom = {}, zoom = 1 }
local ids, count, routes = {}, 0, 0
for id, rec in pairs(ns.items) do
    assert(rec[2] > 0 and rec[3] >= 1 and rec[3] <= 5 and rec[4] > 0)
    ids[id] = rec
    count = count + 1
end
assert(count == 148)
for _, class in ipairs(ns.classes) do
    for _, spec in ipairs(class[4]) do
        ns.Select(class, spec)
        routes = routes + 1
        local seen = {}
        for _, id in ipairs(ns.plan.ids) do
            assert(ids[id] and not seen[id], spec[1])
            seen[id] = true
        end
        local profile = spec[3]
        if profile == "tank" or profile == "paladin_prot" then
            assert(seen[13455], spec[1])
        elseif profile == "healer" or profile == "paladin_holy" then
            assert(seen[13444] and seen[20520] and seen[12662], spec[1])
        else
            assert(seen[250937] or seen[250943], spec[1])
        end
        if class[1] ~= "WARRIOR" and class[1] ~= "ROGUE" and spec[1] ~= "bear" then
            assert(seen[13444] and seen[20520] and seen[12662], spec[1])
        end
        for _, group in ipairs(ns.profile) do
            for i = 3, #group do
                for _, id in ipairs(group[i]) do
                    assert(ids[id])
                end
            end
        end
    end
end
assert(routes == 28)
-- 迁移已有的惩戒方案，后续移除的物品在切换专精后不再出现。
ns.db.plans.ret = { ids = { 3824, 12820, 250937, 9421, 13180 }, goals = { [12820] = 8 } }
local paladin = ns.classes[1]
ns.Select(paladin, paladin[4][3])
assert(#ns.plan.ids == 9 and ns.Selected(250943) and ns.Selected(13444))
assert(ns.Selected(3824) and ns.Selected(12820) and ns.Goal(12820) == 8)
ns.Remove(12662)
ns.Select(paladin, paladin[4][2])
ns.Select(paladin, paladin[4][3])
assert(not ns.Selected(12662) and ns.Selected(20520))
ns.db.selected = nil
ns.LoadSelection("SHAMAN", 2)
assert(ns.spec[1] == "enhancement" and #ns.plan.ids == 20)
ns.Add(12820)
assert(ns.Selected(12820) and not ns.Selected(12460))
ns.Add(246948)
assert(ns.Selected(246948) and not ns.Selected(12820))
ns.Add(12451)
assert(ns.Selected(13452) and ns.Selected(12451) and not ns.Selected(9206))
ns.Add(13510)
assert(ns.Selected(13510) and not ns.Selected(13512))
ns.SetGoal(13510, 9)
ns.Remove(21151)
ns.Select(ns.class, ns.class[4][1])
assert(not ns.Selected(12451))
ns.Select(ns.class, ns.class[4][2])
assert(not ns.Selected(21151) and ns.Goal(13510) == 9)
assert(ns.Deficit(2, 1, 3, false) == 1 and ns.Deficit(2, 1, 3, true) == 0)
assert(ns.Deficit(2, 1, nil, true) == 1)
local buy, take = ns.Deficit(5, 1, 2, true)
assert(buy == 2 and take == 2)
buy, take = ns.Deficit(5, 0, 75, true)
assert(buy == 0 and take == 5)
buy, take = ns.Deficit(0, 0, 75, true)
assert(buy == 0 and take == 0)
assert(ns.State(1, nil, false, true) == "missing")
assert(ns.State(0, {}, false, true) == "active")
assert(ns.State(0, nil, false, true) == "empty")
assert(ns.State(2, nil, true, true) == "unknown")
assert(ns.State(2, nil, false, false) == "ready")
assert(ns.items[20452][5] == 1248422 and ns.items[3824][6] == 25)
ns.Add(9421)
ns.Add(19012)
assert(ns.Selected(19012) and not ns.Selected(9421))
ns.Add(9421)
assert(ns.Selected(9421) and not ns.Selected(19012))
local bags = { [19012] = 1, [250341] = 1, [250937] = 37, [20452] = 1 }
local buffs = { 1248401, 1250948 }
local hidden, now = false, 100
function wipe(t)
    for key in pairs(t) do
        t[key] = nil
    end
end
function GetTime()
    return now
end
Enum = { WeaponSlot = { MainHand = 0, OffHand = 1 } }
C_Item = {
    GetItemCount = function(id, bank)
        return (bags[id] or 0) + (bank and id == 21151 and 3 or 0)
    end,
    GetWeaponEnchantInfo = function(slot)
        return { { hasEnchant = slot == 0, enchantID = 25, timeLeft = 900000 } }
    end,
}
C_Secrets = { ShouldAurasBeSecret = function() return hidden end }
C_UnitAuras = {
    GetAuraDataByIndex = function(_, i)
        if buffs[i] then
            return { spellId = buffs[i], expirationTime = 140, duration = 900 }
        end
    end,
}
ns.IndexEffects()
ns.Scan()
assert(ns.Carried(9421) == 19012)
assert(ns.Status(9421, 19012).total == 1)
for id in pairs(ns.noAuction) do
    local st = ns.Status(id, id)
    assert(not st.canBuy and st.deficit == 0, id)
end
-- 自定义物品等客户端给出绑定类型后才进入购物单。
local binding
C_Item.GetItemInfo = function() return (unpack or table.unpack)({ [14] = binding }, 1, 14) end
assert(not ns.CanBuy(999999))
for value = 0, 4 do
    binding = value
    assert(ns.CanBuy(999999) == (value == 0 or value == 2 or value == 3))
end
assert(ns.Status(20520, 20520).canBuy and ns.Status(20520, 20520).deficit == 3)
bags[287976] = 2
local potion = ns.Status(5634, ns.Carried(5634))
assert(potion.canBuy and potion.actual == 287976 and potion.id == 5634 and potion.deficit == 3)
bags[287976] = nil
assert(ns.Status(20452, 20452).state == "missing")
assert(ns.Status(250937, 250937).state == "ready")
local low = ns.Status(250341, 250341)
assert(low.state == "active" and low.deficit == 1 and ns.TimeLeft(low.active) == "0:40")
assert(ns.Status(3824, 3824).active.ends == 1000)
assert(ns.Status(3829, 3829).state == "empty")
buffs[1] = 1248422
ns.Scan()
assert(ns.Status(20452, 20452).state == "active")
ns.db.bank = true
assert(ns.Status(21151, 21151).deficit == 1)
ns.atBank = true
ns.SyncBank()
local rum = ns.Status(21151, 21151)
assert(rum.deficit == 0 and rum.take == 1 and rum.bank == 3 and rum.needed == 1)
ns.atBank = false
assert(ns.Status(21151, 21151).take == 1)
ns.db.bankCounts[5634], ns.db.bankCounts[287976] = 1, 2
bags[287976] = 1
local combined = ns.Status(5634, ns.Carried(5634))
assert(combined.total == 1 and combined.bank == 3 and combined.take == 3 and combined.deficit == 1)
bags[287976] = nil
hidden = true
ns.Scan()
assert(ns.Status(20452, 20452).state == "unknown")
assert(ns.Price(12820) == "—")
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id)
    if id == 250329 then
        return 12345
    end
end } } }
assert(ns.Price(12820) == "—")
local g = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:1:0|t"
local s = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:1:0|t"
local c = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:1:0|t"
assert(ns.Price(250329) == "1" .. g .. " 23" .. s .. " 45" .. c)
assert(ns.Coins(6663) == "66" .. s .. " 63" .. c)
assert(ns.Coins(16702460) == "1,670" .. g .. " 24" .. s .. " 60" .. c)
assert(ns.Coins(20003) == "2" .. g .. " 3" .. c)
assert(ns.Coins(0) == "0" .. g and ns.Coins(91) == "91" .. c and ns.Coins(nil) == "—")
Auctionator.API.v1.GetAuctionPriceByItemID = function(_, id)
    if id == 12820 then
        error("price lookup failed")
    end
    return 273036
end
assert(ns.Price(12820) == "—")
assert(ns.Price(250329) == "27" .. g .. " 30" .. s .. " 36" .. c)
-- 估价与库存、购买目标和已选专精无关。不能按背包数量乘价或重复计算相同效果。
local prices = { [3824] = 4600, [250329] = 14694, [250937] = 30828, [20452] = 5000, [250070] = 6300 }
Auctionator.API.v1.GetAuctionPriceByItemID = function(_, id)
    return prices[id]
end
hidden = false
buffs = { 1250920, 1250920, 1251932, 987654321 }
ns.Scan()
assert(ns.value.total == 4600 + 14694 + 30828 and #ns.value == 3 and ns.value.missing == 0)
ns.Select(paladin, paladin[4][1])
ns.IndexEffects()
ns.Scan()
assert(ns.value.total == 4600 + 14694 + 30828 and ns.value.expires == 140)
prices[250329] = nil
ns.Scan()
assert(ns.value.total == 4600 + 30828 and ns.value.missing == 1)
now = 141
ns.Scan()
assert(ns.value.total == 4600 and #ns.value == 1)
C_Item.GetWeaponEnchantInfo = function() return {} end
buffs = {}
ns.Scan()
assert(ns.value.total == 0 and #ns.value == 0)
now = 100
buffs = { 1248422 }
ns.Scan()
assert(ns.value.total == 0 and ns.value.missing == 1 and #ns.value == 1)
bags[20452] = 0
ns.CheckSharedItems()
now = 111
C_UnitAuras.GetAuraDataByIndex = function(_, i)
    if buffs[i] then
        return { spellId = buffs[i], expirationTime = 1011, duration = 900 }
    end
end
ns.Scan()
assert(ns.value.total == 5000 and #ns.value == 1 and ns.value[1].id == 20452)
now = 350
ns.Scan()
assert(ns.value.total == 5000)
hidden = true
ns.Scan()
assert(ns.value.restricted and ns.value.total == 0)
-- 购物单按精确名称和缺口生成，不覆盖用户的同名列表。
ns.Select(paladin, paladin[4][3])
ns.SetGoal(12820, 0)
assert(ns.Goal(12820) == 0 and ns.Status(12820, 12820).deficit == 0)
ns.SetGoal(12820, 15000)
assert(ns.Goal(12820) == 9999)
ns.SetGoal(12820, 20)
bags[12820] = 3
local function testList()
    ns.list = { ns.Status(12820, 12820), ns.Status(12662, 12662), ns.Status(9421, 9421), ns.Status(20520, 20520) }
    ns.CreateShoppingList()
end
local original = ns.ShoppingName()
local lists = { [original] = { "keep" } }
local manager = {}
function manager:GetIndexForName(key)
    return lists[key] and 1 or nil
end
function manager:GetUnusedName(base)
    local unique, i = base, 1
    while lists[unique] do
        i = i + 1
        unique = base .. " " .. i
    end
    return unique
end
Auctionator.Shopping = { ListManager = manager }
local api = Auctionator.API.v1
function api.ConvertToSearchString(caller, term)
    assert(caller == "YaoGuanZi" and term.isExact)
    return term.searchString .. "=" .. term.quantity
end
function api.GetShoppingListItems(_, name)
    return lists[name]
end
function api.CreateShoppingList(_, name, items)
    lists[name] = {}
    for i, v in ipairs(items) do lists[name][i] = v end
end
local preview = ns.ShoppingTarget()
assert(preview == original .. " 2" and not lists[preview])
testList()
local saved = ns.plan.shopping.name
assert(saved == preview and ns.ShoppingTarget() == saved and lists[original][1] == "keep")
assert(#lists[saved] == 2 and lists[saved][1] == "冬泉火酒=17" and lists[saved][2] == "黑暗符文=3")
ns.SetGoal(12820, 5)
testList()
assert(ns.plan.shopping.name == saved and lists[saved][1] == "冬泉火酒=2")
lists[saved][1] = "custom"
preview = ns.ShoppingTarget()
assert(preview ~= saved and not lists[preview])
testList()
assert(ns.plan.shopping.name == preview and lists[saved][1] == "custom")
-- 银行有货时，购物单只生成扣除待取量后仍缺的部分。
ns.db.bankCounts[12820], ns.db.bankCounts[20520] = 1, 5
testList()
assert(#lists[preview] == 1 and lists[preview][1] == "冬泉火酒=1")
ns.db.bankCounts[12820] = 5
ns.list = { ns.Status(12820, 12820), ns.Status(20520, 20520) }
assert(ns.CreateShoppingList():find("银行") and lists[preview][1] == "冬泉火酒=1")
ns.list = {}
assert(ns.CreateShoppingList() == "已备齐，未生成购物单")
Auctionator = nil
assert(ns.ShoppingTarget() == nil)
assert(ns.CreateShoppingList():find("Auctionator"))
print("148 items, 28 specs, battle migration, plans, shared buffs, active totals, goals and shopping lists OK")
