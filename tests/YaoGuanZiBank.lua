-- 只在内存移动模拟物品。每次提交后引入一轮延迟，验证不会在确认前发下一笔。
local ns = {}
local bags, timer, t, cursor, open, combat, clicks, stall, family
local function info(id,n,lock) return { itemID = id, stackCount = n, isLocked = lock } end
local function reset()
    t, timer, clicks, cursor, combat, open, stall, family = 0, {}, 0, nil, false, true, false, 0
    bags = { [0]={}, [1]={}, [5]={}, [6]={}, [7]={}, [15]={info(20520,100)}, [-1]={info(20520,100)} }
    ns.db = {bank=true,plans={},custom={}}
    ns.plan={ids={20520,12662,13180},goals={[20520]=5,[12662]=5,[13180]=0}}
    ns.db.plans.me=ns.plan
    ns.class,ns.spec,ns.playerClass={"SHAMAN","萨满"},{"enhancement","增强"},"SHAMAN"
    ns.list={{id=20520},{id=12662},{id=13180}}
    ns.transfer,ns.atBank,ns.stockOpen=nil,true,true
    ns.bankMessage,ns.bankConfirm=nil,nil
end
function GetTime() return t end
function InCombatLockdown() return combat end
function GetCursorInfo() if cursor then return "item",cursor.id end end
function ClearCursor() error("不允许主动清理游标") end
C_Timer = {After=function(s,fn) if s<4 then table.insert(timer,{s,fn}) end end}
local function step()
    local task = table.remove(timer,1)
    if task then t=t+task[1] task[2]() end
end
local function finish()
    for i=1,60 do if #timer==0 then break end step() end
    assert(not ns.transfer and not cursor)
end
Enum={BankType={Character=1}, BagIndex={Backpack=0,Bag_4=4,ReagentBag=5,CharacterBankTab_1=6,CharacterBankTab_9=14}}
C_Bank={
    CanUseBank=function(k) assert(k==1) return open end,
    FetchPurchasedBankTabData=function() return {{ID=6},{ID=7}} end,
    IsItemAllowedInBankType=function() return true end,
}
ItemLocation={CreateFromBagAndSlot=function(_,b,s)return {b,s} end}
C_Item={
    GetItemCount=function(id,bank)
        local n=0
        for _,b in ipairs(bank and {0,1,5,6,7} or {0,1,5}) do
            for _,v in pairs(bags[b]) do if v.itemID==id then n=n+v.stackCount end end
        end
        return n
    end,
    GetItemMaxStackSizeByID=function() return 10 end,
}
local function pick(b,s,n)
    assert(not combat and open and (b==0 or b==1 or b==5 or b==6 or b==7))
    local v=bags[b][s]
    if not cursor then
        assert(v and not v.isLocked and (not n or n<v.stackCount))
        cursor={b=b,s=s,n=n or v.stackCount,id=v.itemID}
    else
        local copy=cursor
        cursor=nil
        clicks=clicks+1
        assert(not v or (v.itemID==copy.id and v.stackCount+copy.n<=10))
        if stall then return end
        C_Timer.After(.08,function()
            local src=bags[copy.b][copy.s]
            src.stackCount=src.stackCount-copy.n
            if src.stackCount==0 then bags[copy.b][copy.s]=nil end
            bags[b][s]=info(copy.id,(v and v.stackCount or 0)+copy.n)
        end)
    end
end
C_Container={
    GetContainerNumSlots=function(b) return bags[b] and 3 or 0 end,
    GetContainerNumFreeSlots=function() return 3,family end,
    GetContainerItemInfo=function(b,s) return bags[b][s] end,
    PickupContainerItem=pick, SplitContainerItem=pick,
}
for _,file in ipairs({"Catalog","Plan","Levels","Status","Transfer"}) do
    assert(loadfile("addons/YaoGuanZi/"..file..".lua"))("YaoGuanZi",ns)
end
ns.Refresh=function() end
ns.RefreshPicker=function() end
reset()
bags[0][1]=info(20520,2)
bags[6][1],bags[6][2],bags[7][1]=info(20520,9),info(12662,2),info(13180,6)
ns.StartTransfer(false)
assert(ns.transfer and clicks==1)
finish()
assert(clicks==2 and bags[0][1].stackCount==5 and bags[6][1].stackCount==6 and bags[0][2].itemID==12662)
assert(ns.db.bankCounts[12662]==0 and ns.db.bankCounts[20520]==6 and bags[7][1].stackCount==6)
ns.StartTransfer(false)
assert(clicks==2)
ns.plan.goals[20520]=1
ns.db.plans.other={ids={20520},goals={[20520]=3}}
bags[0][3]=info(13180,8)
ns.StartTransfer(true)
finish()
assert(bags[0][1].stackCount==3 and bags[6][1].stackCount==8 and bags[0][3].stackCount==8)
-- 另一专精指定的绑定版本在背包第一格，存多余也不能先把它存走。
reset()
ns.plan.ids, ns.plan.goals, ns.list={18262},{[18262]=1},{{id=18262}}
ns.db.plans.other={ids={287980},goals={[287980]=3}}
bags[0]={info(287980,3),info(18262,5)}
ns.StartTransfer(true)
finish()
assert(clicks==1 and bags[0][1].stackCount==3 and bags[6][1].itemID==18262 and bags[6][1].stackCount==5)
reset()
bags[0]={info(20520,1),info(13180,10),info(13180,10)}
bags[6]={info(20520,10),info(12662,10)}
family=8
ns.StartTransfer(false)
finish()
assert(clicks==1 and bags[0][1].stackCount==5 and bags[6][2].stackCount==10 and ns.bankMessage:find("不足"))
reset()
bags[5]={info(20520,3)}
bags[7]={info(20520,9)}
ns.StartTransfer(false)
finish()
assert(clicks==1 and bags[5][1].stackCount==5 and bags[7][1].stackCount==7)
ns.plan.goals[20520]=3
ns.StartTransfer(true)
finish()
assert(clicks==2 and bags[5][1].stackCount==3 and bags[7][1].stackCount==9)
reset()
bags[6]={info(20520,2,true),info(12662,9,true)}
ns.StartTransfer(false)
assert(not ns.transfer and clicks==0)
cursor={id=5510}
ns.StartTransfer(false)
assert(cursor.id==5510 and clicks==0)
for _,case in ipairs({"close","combat","cancel","change","manual","timeout","single"}) do
    reset()
    bags[6]={info(20520,2),info(20520,4),info(12662,1)}
    stall=case=="timeout"
    ns.StartTransfer(false,case=="single" and 20520 or nil)
    assert(clicks==1)
    if case=="close" then open=false
    elseif case=="combat" then combat=true
    elseif case=="cancel" then ns.StartTransfer(false)
    elseif case=="change" then ns.SetGoal(20520,4)
    elseif case=="manual" then bags[1][2]=info(929,2) end
    finish()
    assert(clicks==1 and bags[6][2].stackCount==4,case)
end
reset()
bags[0]={info(20520,9)}
bags[6]={info(118,3),info(929,3),info(929,1)}
bags[7]=bags[6]
ns.StartTransfer(true)
assert(not ns.transfer and clicks==0 and ns.bankMessage:find("不足"))
-- 跨职业必须在同一份预览上再点一次。超时或变更数量都重算确认。
reset()
ns.playerClass="PALADIN"
bags[6]={info(20520,9)}
ns.StartTransfer(false)
assert(ns.bankConfirm and not ns.transfer and clicks==0)
t=6
ns.StartTransfer(false)
assert(ns.bankConfirm and not ns.transfer and clicks==0)
ns.plan.goals[20520]=3
ns.StartTransfer(false)
assert(ns.bankConfirm and not ns.transfer and clicks==0)
ns.StartTransfer(false)
finish()
assert(not ns.bankConfirm and clicks==1 and bags[0][1].stackCount==3 and bags[6][1].stackCount==6)
print("银行模拟通过，覆盖拆堆、合堆、跨分栏、专业包、存多余、单笔操作、锁定、超时和中断。")
