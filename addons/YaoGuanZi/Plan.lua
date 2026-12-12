local addon, ns = ...

ns.categories = { "合剂", "武器附魔", "药剂", "食物与酒", "战斗用品" }
ns.variantParent = {}
for id, variants in pairs(ns.variants) do
    for _, other in ipairs(variants) do
        ns.variantParent[other] = id
    end
end

local function contains(list, id)
    for _, value in ipairs(list) do
        if value == id then
            return true
        end
    end
end

function ns.Record(id)
    return ns.items[id] or ns.db.custom[id]
end

function ns.Selected(id)
    return contains(ns.plan.ids, id)
end

local function insert(id, at)
    if not ns.Selected(id) then
        table.insert(ns.plan.ids, at or (#ns.plan.ids + 1), id)
    end
end

function ns.Remove(id)
    for i, value in ipairs(ns.plan.ids) do
        if value == id then
            table.remove(ns.plan.ids, i)
            return i
        end
    end
end

local function option(group, id)
    for n = 3, #group do
        if contains(group[n], id) then
            return group[n]
        end
    end
end

function ns.FindGroup(id)
    for _, g in ipairs(ns.profile) do
        if option(g, id) then
            return g
        end
    end
end

-- 同一组中的多件组合要整体替换，且保留原位置。
function ns.Choose(group, choice)
    local first
    for i = #ns.plan.ids, 1, -1 do
        local id = ns.plan.ids[i]
        if option(group, id) or (group[1] == "合剂" and ns.Record(id)[3] == 1) then
            first = i
            table.remove(ns.plan.ids, i)
        end
    end
    for _, id in ipairs(choice) do
        insert(id, first)
        if first then
            first = first + 1
        end
    end
end

function ns.Add(id)
    if ns.Selected(id) then
        return
    end
    -- 指定变体时只绑定输入的 ID，避免同时把它计入同一物品的合并栏。
    local family = ns.variantParent[id] or id
    if ns.variants[family] then
        ns.Remove(family)
        for _, other in ipairs(ns.variants[family]) do
            ns.Remove(other)
        end
    end
    local group = ns.FindGroup(id)
    if group and group[2] == "one" then
        return ns.Choose(group, option(group, id))
    end
    if ns.Record(id)[3] == 1 then
        return ns.Choose({ "合剂" }, { id })
    end
    insert(id)
end

function ns.Select(class, spec)
    ns.class, ns.spec = class, spec
    ns.profile = ns.profiles[spec[3]]
    local db, key = ns.db, spec[1]
    db.selected = key
    db.last[class[1]] = key
    ns.plan = db.plans[key]
    if not ns.plan then
        ns.plan = { ids = {}, goals = {} }
        db.plans[key] = ns.plan
        for _, group in ipairs(ns.profile) do
            local last = group[2] == "all" and #group or 3
            for n = 3, last do
                for _, id in ipairs(group[n]) do
                    insert(id)
                end
            end
        end
    end
    -- 旧版也只补一次。保留自选物品、已调整的备货量及主动清空的战斗栏。
    if not ns.plan.battleExpanded then
        local at
        for i, id in ipairs(ns.plan.ids) do
            if ns.Record(id)[3] == 5 then
                at = i + 1
                break
            end
        end
        if at then
            local extras = ns.extraBattle[spec[3]]
            for i = #extras, 1, -1 do
                local id = extras[i]
                local present = ns.Selected(id)
                for _, other in ipairs(ns.variants[id] or {}) do
                    present = present or ns.Selected(other)
                end
                if not present then
                    insert(id, at)
                end
            end
        end
        ns.plan.battleExpanded = true
    end
end

function ns.Goal(id)
    return ns.plan.goals[id] or ns.Record(id)[4]
end

function ns.SetGoal(id, count)
    ns.plan.goals[id] = math.max(0, math.min(9999, math.floor(count)))
end

function ns.ShoppingName()
    return "药罐子 · " .. ns.class[2] .. " " .. ns.spec[2]
end

function ns.CanBuy(id)
    if ns.items[id] then
        return not ns.noAuction[id]
    end
    local bind = select(14, C_Item.GetItemInfo(id))
    return bind == 0 or bind == 2 or bind == 3
end

local function unchanged(api, manager, saved)
    if not saved or not manager:GetIndexForName(saved.name) then
        return false
    end
    local current = api.GetShoppingListItems(addon, saved.name)
    if #current ~= #saved.terms then
        return false
    end
    for i, term in ipairs(current) do
        if term ~= saved.terms[i] then
            return false
        end
    end
    return true
end

-- 预览与点击共用命名规则。Auctionator 359 会覆盖同名清单，只更新自己生成且内容未改的清单。
function ns.ShoppingTarget()
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    local manager = Auctionator and Auctionator.Shopping and Auctionator.Shopping.ListManager
    if not (manager and manager.GetIndexForName and manager.GetUnusedName and api
        and api.CreateShoppingList and api.ConvertToSearchString and api.GetShoppingListItems) then
        return
    end
    local previous = ns.plan.shopping
    local name = unchanged(api, manager, previous) and previous.name or manager:GetUnusedName(ns.ShoppingName())
    return name, api, manager
end

function ns.CreateShoppingList()
    local name, api, manager = ns.ShoppingTarget()
    if not name then
        return "Auctionator 未就绪，右键可复制待买清单"
    end
    local terms, hasWithdrawal = {}, false
    for _, st in ipairs(ns.list) do
        if st.take > 0 then
            hasWithdrawal = true
        end
        if st.canBuy and st.deficit > 0 then
            terms[#terms + 1] = api.ConvertToSearchString(addon, {
                searchString = ns.Record(st.id)[1],
                isExact = true,
                quantity = st.deficit,
            })
        end
    end
    if #terms == 0 then
        if hasWithdrawal then
            return "缺少的物品都可从银行取出，无需购买。"
        end
        return "已备齐，未生成购物单"
    end
    api.CreateShoppingList(addon, name, terms)
    ns.plan.shopping = { name = name, terms = terms }
    if not unchanged(api, manager, ns.plan.shopping) then
        return "请在 Auctionator 核对购物单"
    end
    return "已更新购物单「" .. name .. "」共 " .. #terms .. " 项"
end

function ns.LoadSelection(token, tree)
    local own
    for _, class in ipairs(ns.classes) do
        if class[1] == token then
            own = class
        end
        for _, spec in ipairs(class[4]) do
            if spec[1] == ns.db.selected then
                return ns.Select(class, spec)
            end
        end
    end
    own = own or ns.classes[1]
    for _, spec in ipairs(own[4]) do
        if spec[4] == tree then
            return ns.Select(own, spec)
        end
    end
    ns.Select(own, own[4][1])
end

-- 先从角色银行补足背包，剩下的缺口才进入购物单。
function ns.Deficit(goal, bags, bank, include)
    local needed = math.max(0, goal - bags)
    local take = include and bank and math.min(needed, bank) or 0
    return needed - take, take
end

function ns.State(count, active, unknown, monitor)
    if active then
        return "active"
    elseif count == 0 then
        return "empty"
    elseif unknown then
        return "unknown"
    elseif monitor then
        return "missing"
    end
    return "ready"
end
