-- 使用真实预设和隔离存档，验证 30 级增强角色、专业变化及跨档位手选。
local ns = {}
local level, engineering, playerClass = 30, nil, "SHAMAN"
function UnitLevel() return level end
function GetMaxPlayerLevel() return 60 end
function UnitClass() return playerClass, playerClass end
function wipe(t) for k in pairs(t) do t[k] = nil end end
C_SkillInfo = { GetSkillLineInfoByID = function(id)
    if id == 202 and engineering then return { skillID = id, rank = engineering } end
end }
C_Item = { GetItemCount = function() return 0 end }
for _, file in ipairs({ "Catalog", "Plan", "Levels", "Status" }) do
    assert(loadfile("addons/YaoGuanZi/" .. file .. ".lua"))("YaoGuanZi", ns)
end
local ids = { 274273,13452,9206,12460,250329,3826,250341,13454,250343,20452,12217,21151,13444,250943,250937,20520,3824 }
local saved = { ids = ids, goals = {}, battleExpanded = true }
ns.db = { plans = { enhancement = saved }, last = {}, custom = {}, zoom = 1.5 }
local start = table.concat(ids, ",")
local function selectEnh()
    ns.LoadSelection("SHAMAN", 2)
end
selectEnh()
assert(ns.plan ~= saved and ns.plan == saved.leveling)
assert(table.concat(ns.plan.ids, ",") == "3824,8949,3391,8951,3826,250340,21217,12217,1710,3827")
assert(ns.Goal(8949)==3 and ns.Goal(3827)==5 and ns.Goal(12217)==2)
for _, id in ipairs({ 274273,13452,250937,250943,13444,10646,18641,14530 }) do assert(not ns.Eligible(id)) end
ns.SetGoal(3827, 8)
assert(ns.RequirementHint(10646)=="需要工程学 205" and ns.RequirementHint(13444)=="需要 49 级")
assert(ns.Eligible(260814) and ns.items[260814][2]==ns.items[18641][2] and not ns.Eligible(18641))
assert(ns.items[21217][5]==1249520 and ns.items[12210][5]==1248421 and ns.items[2680][5]==1248420)
assert(ns.items[2862][6]==40 and ns.items[2863][6]==13 and ns.items[2871][6]==14)
ns.SetGoal(8949, 0)
ns.Add(3390)
assert(ns.Selected(3390) and not ns.Selected(8949) and ns.Goal(3390)==0)
ns.Remove(3391)
ns.Pin(250340)
level = 31
selectEnh()
assert(ns.Selected(6149) and not ns.Selected(3827) and ns.Goal(6149) == 8)
assert(ns.Selected(3390) and not ns.Selected(3391) and ns.plan.ids[2] == 250340)
for _, rank in ipairs({0, 204, 205, 249, 250}) do
    engineering = rank
    selectEnh()
    assert(ns.Eligible(10646) == (rank >= 205))
    assert(ns.Eligible(18641) == (rank >= 250))
end
level = 50
selectEnh()
ns.Add(13510)
selectEnh()
assert(ns.Selected(13510) and not ns.Selected(13512))
ns.Add(13512)
assert(ns.Selected(13512) and not ns.Selected(13510))
level = 60
selectEnh()
assert(ns.plan == saved and table.concat(saved.ids, ",") == start and next(saved.goals)==nil)
level=30
selectEnh()
assert(ns.Selected(3390) and not ns.Selected(3391))
ns.db.bank = true
ns.db.bankCounts = { [20520]=2, [12662]=2, [13180]=0 }
for _, id in ipairs({20520,12662,13180,9421}) do ns.Add(id) end
ns.list = {}
for _, id in ipairs({20520,12662,13180}) do
    ns.SetGoal(id,5)
    local st = ns.Status(id,id)
    ns.list[#ns.list+1]=st
    assert(st.needed==5 and st.take==(id==13180 and 0 or 2))
    assert(st.deficit==(id==20520 and 3 or 0))
    assert(st.selfNeed==(id==20520 and 0 or id==13180 and 5 or 3))
end
local buy,why=ns.Purchases()
assert(not why and #buy==1 and buy[1].id==20520 and buy[1].deficit==3)
table.remove(ns.list,1)
assert(select(2,ns.Purchases()):find("仍有待补"))
ns.SetGoal(12662,0)
assert(ns.Status(12662,12662).needed==0)
ns.db.bankCounts[20520]=nil
ns.list={ns.Status(20520,20520)}
assert(select(2,ns.Purchases()):find("未同步"))
ns.db.bank=false
ns.list={ns.Status(20520,20520)}
assert(not select(2,ns.Purchases()) and ns.Status(20520,20520).deficit==5)
-- 练级职业用品只影响各自的方案，不能把移除的战斗栏或手选附魔重置。
playerClass, level, engineering = "ROGUE", 6, nil
ns.db.plans, ns.db.selected = {}, nil
ns.LoadSelection("ROGUE", 1)
assert(ns.Selected(2863) and ns.Selected(7676) and not ns.Eligible(6947))
assert(ns.RequirementHint(6947) == "需要 20 级")
assert(not ns.Suggested(2455) and not ns.Suggested(20520) and not ns.Suggested(6265))
assert(not ns.Suggested(17029) and not ns.Suggested(13603) and ns.Suggested(7676))
ns.Remove(7676)
ns.Add(2862)
level = 20
ns.LoadSelection("ROGUE", 1)
assert(ns.Selected(2862) and not ns.Selected(6947) and not ns.Selected(7676))
playerClass, level = "WARRIOR", 10
ns.db.plans, ns.db.selected = { arms = { ids={18262}, goals={}, battleExpanded=true } }, nil
ns.LoadSelection("WARRIOR", 1)
assert(not ns.Selected(858) and not ns.Selected(5631) and not ns.Eligible(7676))
local count=0
for _,class in ipairs(ns.classes) do
    playerClass = class[1]
    for _,spec in ipairs(class[4]) do
        ns.db.plans={}
        for n=1,60 do
            level=n
            ns.Select(class,spec)
            if playerClass == "ROGUE" and n < 60 then
                assert(ns.Selected(n < 5 and 2862 or n < 15 and 2863 or n < 20 and 2871 or 6947))
                assert((not not ns.Selected(7676)) == (n >= 5))
            elseif playerClass == "WARRIOR" and spec[3] == "warrior_dps" and n < 60 then
                if n >= 4 then assert(ns.Selected(n < 25 and 5631 or n < 46 and 5633 or 13442))
                else assert(not ns.Selected(5631)) end
            end
            if n == 6 and playerClass == "ROGUE" then
                assert(ns.Selected(2680) and ns.Selected(858) and not ns.Selected(6947) and not ns.Selected(2455))
            elseif n == 10 and playerClass == "WARRIOR" then
                assert(ns.Selected(2863) and ns.Selected(858) and not ns.Selected(2455))
                assert(ns.Selected(spec[3]=="tank" and 5472 or 2681))
            end
            local seen={}
            for _,id in ipairs(ns.plan.ids) do
                assert(ns.Record(id) and not seen[id],spec[1].."/"..n.."/"..id)
                if ns.Eligible(id) then assert(ns.Minimum(id)<=level) end
                seen[id]=true
            end
            count=count+1
        end
    end
end
assert(count==1680)
print("等级与专业模拟通过，覆盖 28 专精 × 60 级、30 级增强存档、升级、手选、工程学和取买缺。")
