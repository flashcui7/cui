local _, ns = ...
local container = C_Container
local function character()
    return Enum.BankType and Enum.BankType.Character
end

function ns.BankAccess()
    if not ns.atBank then return false end
    if not C_Bank then return true end
    local kind = character()
    return kind and C_Bank.CanUseBank(kind)
end

function ns.BankReady()
    return container and C_Bank and ns.BankAccess() and not InCombatLockdown()
end

-- 无限的 -1 是钥匙串。只用角色银行已开放的实际分栏，不访问账号银行。
local function slots()
    if not ns.BankReady() then return nil, "请打开角色银行" end
    local tabs = C_Bank.FetchPurchasedBankTabData(character())
    if not tabs or #tabs == 0 then return nil, "银行分栏未就绪" end
    local result, seen = {}, {}
    local function scan(bag, bank)
        local n = container.GetContainerNumSlots(bag)
        if not n or (bank and n < 1) then return false end
        local normal = true
        if not bank and bag > 0 and n > 0 then
            local _, family = container.GetContainerNumFreeSlots(bag)
            -- 材料背包可以作为来源或合并同 ID，不向其空格盲放普通消耗品。
            normal = bag ~= Enum.BagIndex.ReagentBag and family == 0
        end
        for index = 1, n do
            local item = container.GetContainerItemInfo(bag, index)
            if item and (not item.itemID or not item.stackCount or item.stackCount < 1) then return false end
            result[#result + 1] = {
                bag = bag, index = index, bank = bank, normal = normal,
                id = item and item.itemID, count = item and item.stackCount or 0,
                locked = item and item.isLocked, bound = item and item.isBound,
            }
        end
        return true
    end
    local bags = Enum.BagIndex
    for b = bags.Backpack, bags.ReagentBag or bags.Bag_4 do
        if not scan(b, false) then return nil, "背包未就绪" end
    end
    for _, tab in ipairs(tabs) do
        local id = tab.ID
        if not id or id < bags.CharacterBankTab_1 or id > bags.CharacterBankTab_9
            or seen[id] or not scan(id, true) then
            return nil, "分栏数据不完整"
        end
        seen[id] = true
    end
    return result
end

local function canStore(src)
    if not ItemLocation or not C_Bank.IsItemAllowedInBankType then return false end
    local loc = ItemLocation:CreateFromBagAndSlot(src.bag, src.index)
    return C_Bank.IsItemAllowedInBankType(character(), loc)
end

local function allowed(id)
    if not ns.Eligible(id) then return false end
    if ns.items[id] then return true end
    local actual, _, _, _, _, category = C_Item.GetItemInfoInstant(id)
    return actual == id and category == 0 and ns.CanBuy(id) ~= nil and ns.plan.goals[id] ~= nil
end

local function family(id)
    local ids = { [id] = true }
    for _, extra in ipairs(ns.variants[id] or {}) do
        if ns.Eligible(extra) then ids[extra] = true end
    end
    return ids
end

-- 只保护玩家另行明确设过的同物品目标，绝不把其他方案加入本次存入范围。
local function reserve(ids, goal)
    local exact = {}
    for _, plan in pairs(ns.db.plans) do
        if ns.levelKeys then plan = plan.leveling end
        if plan and plan ~= ns.plan and plan.goals then
            for _, other in ipairs(plan.ids or {}) do
                if other ~= plan.pausedFlask and plan.goals[other] and ids[other] then
                    goal = math.max(goal, plan.goals[other])
                    if ns.variantParent[other] then
                        exact[other] = math.max(exact[other] or 0, plan.goals[other])
                    end
                elseif other ~= plan.pausedFlask and plan.goals[other] and ns.variants[other] then
                    for _, variant in ipairs(ns.variants[other]) do
                        if ids[variant] then goal = math.max(goal, plan.goals[other]) end
                    end
                end
            end
        end
    end
    return goal, exact
end

local function destination(layout, src)
    local empty
    local limit = C_Item.GetItemMaxStackSizeByID(src.id)
    for _, dst in ipairs(layout) do
        if src.bank ~= dst.bank and not dst.locked then
            if dst.id == src.id and limit and dst.count < limit and dst.bound == src.bound then
                return dst, limit - dst.count
            elseif dst.count == 0 and dst.normal and not empty then
                empty = dst
            end
        end
    end
    return empty, src.count
end

-- 对快照预排，优先同 ID 合堆。实际移动始终在源格和目标格核验后单笔提交。
local function build(deposit, single)
    if not deposit and ns.db.bank == false then return nil, "请先计入银行" end
    local snap, why = slots()
    if not snap then return nil, why end
    local layout, used = {}, {}
    for i, cell in ipairs(snap) do
        local copy = {}
        for key, value in pairs(cell) do copy[key] = value end
        copy.pos = i
        layout[i] = copy
    end
    local job = { plan = ns.plan, deposit = deposit, single = single, steps = {}, layout = snap,
        items = {}, total = 0, done = 0, kinds = {}, skipped = 0, completed = 0 }
    for _, st in ipairs(ns.list) do
        local id = st.id
        if (not single or single == id) and ns.Selected(id) and ns.plan.pausedFlask ~= id
            and ns.Goal(id) > 0 and allowed(id) then
            local ids = family(id)
            local target = ns.Goal(id)
            local hold, exact = target, {}
            if deposit then hold, exact = reserve(ids, target) end
            local bags, bank = 0, 0
            for key in pairs(ids) do
                if used[key] then return nil, "方案存在重复物品" end
                used[key] = true
            end
            local kept = 0
            for _, cell in ipairs(layout) do
                if ids[cell.id] then
                    if cell.bank then
                        bank = bank + cell.count
                    else
                        bags = bags + cell.count
                        if exact[cell.id] then
                            cell.keep = math.min(cell.count, exact[cell.id])
                            exact[cell.id] = exact[cell.id] - cell.keep
                            kept = kept + cell.keep
                        end
                    end
                end
            end
            hold = math.max(hold, kept)
            local live = ns.Status(id, ns.Carried(id))
            if live.total ~= bags or (live.bank and live.bank ~= bank) then return nil, "库存变化，请重试" end
            local wanted = math.max(0, deposit and (bags - hold) or math.min(bank, target - bags))
            local left, reason = wanted
            for _, src in ipairs(layout) do
                if left > 0 and src.bank ~= deposit and ids[src.id] then
                    if src.locked then
                        reason = "物品锁定"
                    elseif deposit and not canStore(src) then
                        reason = "不允许存入"
                    else
                        local keep = src.keep or 0
                        while left > 0 and src.count > keep do
                            local dst, space = destination(layout, src)
                            if not dst then
                                reason = deposit and "银行空间不足" or "背包空间不足"
                                break
                            end
                            local count = math.min(left, space, src.count - keep)
                            job.steps[#job.steps + 1] = {
                                from = src.pos, to = dst.pos, id = src.id, key = id, count = count, goal = target,
                            }
                            src.count, left = src.count - count, left - count
                            dst.id, dst.bound, dst.count = src.id, src.bound, dst.count + count
                            if single then break end
                        end
                    end
                end
                if single and #job.steps > 0 then break end
            end
            if left > 0 and (not single or #job.steps == 0) then
                job.skipped = job.skipped + 1
                job.reason = reason or "暂无可用格子"
            end
            if wanted > left then
                local count = wanted - left
                job.items[#job.items + 1] = { id = id, count = count, remaining = bags - count, hold = hold }
                job.total = job.total + count
            end
        end
    end
    return job
end

function ns.BankPreview(deposit, single)
    local ok, job, why = pcall(build, deposit, single)
    if not ok then return nil, "银行资料尚未就绪" end
    if job and #job.steps == 0 then
        why = job.reason or (deposit and "没有多余库存" or "没有可取物品")
    end
    return job, why
end

local notice = 0
local function report(message, pending)
    notice = notice + 1
    local ticket = notice
    ns.bankMessage, ns.bankConfirm = message, pending
    ns.RefreshPicker()
    C_Timer.After(5, function()
        if notice == ticket and ns.bankMessage then
            ns.bankMessage, ns.bankConfirm = nil, nil
            ns.RefreshPicker()
        end
    end)
end

function ns.StopTransfer(reason)
    local job = ns.transfer
    if not job then return end
    ns.transfer = nil
    local label = job.deposit and "已存 " or "已取 "
    local status = label .. job.completed .. " 种 · " .. job.done .. " 件"
    if reason then
        status = reason .. (job.done > 0 and (" · " .. label .. job.done) or "")
    elseif job.skipped > 0 then
        status = label .. job.done .. " 件 · " .. job.skipped .. " 种" .. job.reason
    end
    if ns.atBank then
        ns.CheckSharedItems()
        if not InCombatLockdown() then ns.SyncBank() end
    end
    ns.Refresh()
    report(status)
end

local function consistent(job, now, step)
    if #job.layout ~= #now then return false end
    for i, cell in ipairs(job.layout) do
        local other = now[i]
        if cell.bag ~= other.bag or cell.index ~= other.index then return false end
        if not step or (i ~= step.from and i ~= step.to) then
            if cell.id ~= other.id or cell.count ~= other.count then return false end
        end
    end
    return true
end

local function run(job)
    if ns.transfer ~= job or job.busy then return end
    job.busy = true
    local step = job.steps[job.index]
    if not step then return ns.StopTransfer() end
    if not ns.BankReady() or ns.plan ~= job.plan or not ns.Selected(step.key) or
        ns.Goal(step.key) ~= step.goal or not ns.Eligible(step.id) or not ns.stockOpen then
        return ns.StopTransfer("条件已改变")
    end
    if GetCursorInfo() then return ns.StopTransfer("请先放下手中物品") end
    local now, why = slots()
    if not now then return ns.StopTransfer(why) end
    local oldSrc, oldDst = job.layout[step.from], job.layout[step.to]
    local src, dst = now[step.from], now[step.to]
    if not consistent(job, now, job.waiting and step) then return ns.StopTransfer("库存已改变") end
    if job.waiting then
        local from = oldSrc.count - step.count
        local to = oldDst.count + step.count
        if not src.locked and not dst.locked and src.count == from and dst.count == to
            and (from == 0 or src.id == step.id) and dst.id == step.id then
            job.layout, job.waiting = now, nil
            job.index, job.done = job.index + 1, job.done + step.count
            if not job.kinds[step.key] then
                job.kinds[step.key], job.completed = true, job.completed + 1
            end
            if job.index > #job.steps then return ns.StopTransfer() end
            ns.RefreshPicker()
        elseif GetTime() > job.deadline then
            return ns.StopTransfer("未确认，请逐项操作")
        elseif (src.count ~= oldSrc.count and src.count ~= from)
            or (dst.count ~= oldDst.count and dst.count ~= to)
            or (src.id and src.id ~= step.id) or (dst.id and dst.id ~= step.id) then
            return ns.StopTransfer("格子已改变")
        end
    else
        if src.locked or dst.locked or src.id ~= step.id or (dst.id and dst.id ~= src.id)
            or (job.deposit and not canStore(src)) then return ns.StopTransfer("格子不可用") end
        job.waiting, job.deadline = true, GetTime() + 2
        if src.count == step.count then
            container.PickupContainerItem(src.bag, src.index)
        else
            container.SplitContainerItem(src.bag, src.index, step.count)
        end
        local kind, id = GetCursorInfo()
        if kind ~= "item" or id ~= step.id then return ns.StopTransfer("未拿起，请逐项操作") end
        -- 仅在这一次同步调用内能证明游标所有权。绝不清理玩家原有的游标。
        local ok = pcall(container.PickupContainerItem, dst.bag, dst.index)
        local held, heldID = GetCursorInfo()
        if not ok or held then
            if held == "item" and heldID == step.id and not dst.id then ClearCursor() end
            return ns.StopTransfer("未放入，请检查游标")
        end
    end
    job.busy = false
    job.ticket = (job.ticket or 0) + 1
    local ticket = job.ticket
    C_Timer.After(0.12, function()
        if ns.transfer == job and job.ticket == ticket then ns.CheckTransfer() end
    end)
end

function ns.CheckTransfer()
    local job = ns.transfer
    if job and not pcall(run, job) then ns.StopTransfer("未完成，请检查库存") end
end

local function confirmed(job)
    local pending = ns.bankConfirm
    if not pending or pending.plan ~= job.plan or pending.deposit ~= job.deposit or pending.single ~= job.single
        or GetTime() >= pending.untilTime or #pending.steps ~= #job.steps then return false end
    for i, step in ipairs(job.steps) do
        local old = pending.steps[i]
        if old.id ~= step.id or old.key ~= step.key or old.count ~= step.count or old.goal ~= step.goal then
            return false
        end
    end
    return true
end

function ns.StartTransfer(deposit, single)
    if ns.transfer then return ns.StopTransfer("已停止") end
    if not ns.stockOpen or not ns.BankReady() then return end
    if GetCursorInfo() then return report("请先放下手中物品") end
    ns.SyncBank()
    ns.Refresh()
    local job, why = ns.BankPreview(deposit, single)
    if why then return report(why) end
    if ns.playerClass ~= ns.class[1] and not confirmed(job) then
        job.untilTime = GetTime() + 5
        return report("非本职业，再点确认", job)
    end
    ns.bankConfirm = nil
    job.index, ns.transfer, ns.bankMessage = 1, job, nil
    ns.RefreshPicker()
    ns.CheckTransfer()
end

