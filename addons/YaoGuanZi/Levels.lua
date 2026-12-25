local _, ns = ...

-- 无限服 Item / ItemSparse 1.60.1.71346。客户端已缓存的使用等级优先。
-- 直接药剂优先取客户端使用法术。食物记录进食结束触发的增益，磨刀石记录临时附魔。
local supplies = {
    [118] = { "初级治疗药水", 134829, 5, 5, 0, 0 },
    [858] = { "次级治疗药水", 134830, 5, 5, 0, 0 },
    [929] = { "治疗药水", 134831, 5, 5, 0, 0 },
    [1017] = { "干烤狼肉串", 133972, 4, 5, 1248420, 0 },
    [1710] = { "强效治疗药水", 134832, 5, 5, 0, 0 },
    [2454] = { "初级力量药剂", 134836, 3, 2, 2367, 0 },
    [2455] = { "初级法力药水", 134850, 5, 5, 0, 0 },
    [2457] = { "初级敏捷药剂", 134871, 3, 2, 2374, 0 },
    [2458] = { "初级坚韧药剂", 134822, 3, 2, 2378, 0 },
    [2680] = { "香辣狼肉", 134021, 4, 5, 1248420, 0 },
    [2681] = { "烤野猪肉", 133974, 4, 5, 1248422, 0 },
    [2682] = { "煮蟹爪", 133708, 4, 5, 1248421, 0 },
    [2685] = { "多汁猪排", 133972, 4, 5, 1248422, 0 },
    [2862] = { "劣质磨刀石", 135248, 2, 1, 0, 40 },
    [2863] = { "粗制磨刀石", 135249, 2, 1, 0, 13 },
    [2871] = { "重磨刀石", 135250, 2, 1, 0, 14 },
    [3382] = { "初级巨魔之血药剂", 134858, 3, 2, 3219, 0 },
    [3383] = { "智慧药剂", 134717, 3, 2, 3166, 0 },
    [3385] = { "次级法力药水", 134851, 5, 5, 0, 0 },
    [3388] = { "次级巨魔之血药剂", 134859, 3, 2, 3222, 0 },
    [3389] = { "次级防御药剂", 134844, 3, 2, 3220, 0 },
    [3390] = { "次级敏捷药剂", 134872, 3, 2, 3160, 0 },
    [3391] = { "食人魔力量药剂", 134837, 3, 2, 3164, 0 },
    [3665] = { "美味煎蛋卷", 132835, 4, 5, 1248406, 0 },
    [3728] = { "香烤狮肉", 133970, 4, 5, 1248420, 0 },
    [3825] = { "次级坚韧药剂", 134823, 3, 2, 3593, 0 },
    [3827] = { "法力药水", 134852, 5, 5, 0, 0 },
    [3928] = { "超强治疗药水", 134833, 5, 5, 0, 0 },
    [5472] = { "卡多雷蜘蛛烤肉", 134024, 4, 5, 1248406, 0 },
    [5631] = { "怒气药水", 134804, 5, 5, 0, 0 },
    [5633] = { "暴怒药水", 134801, 5, 5, 0, 0 },
    [5997] = { "初级防御药剂", 134843, 3, 2, 673, 0 },
    [6038] = { "烧烤巨蚌", 132386, 4, 5, 1248406, 0 },
    [6149] = { "强效法力药水", 134853, 5, 5, 0, 0 },
    [7964] = { "坚固的磨刀石", 135251, 2, 1, 0, 483 },
    [8949] = { "敏捷药剂", 134873, 3, 2, 11328, 0 },
    [8951] = { "防御药剂", 134845, 3, 2, 11349, 0 },
    [9155] = { "奥法药剂", 134810, 3, 2, 11390, 0 },
    [12210] = { "烤迅猛龙肉", 134006, 4, 5, 1248421, 0 },
    [13443] = { "超强法力药水", 134854, 5, 5, 0, 0 },
    [18269] = { "戈多克绿酒", 132790, 4, 5, 22789, 0 },
    [20007] = { "魔血药剂", 134762, 3, 2, 24363, 0 },
    [20744] = { "初级巫师之油", 134711, 2, 1, 0, 2623 },
    [20745] = { "初级法力之油", 134878, 2, 1, 0, 2624 },
    [20746] = { "次级巫师之油", 134725, 2, 1, 0, 2626 },
    [21217] = { "美味鼠尾鱼", 133907, 4, 5, 1249520, 0 },
    [250330] = { "初级牧师药剂", 967524, 3, 2, 1250922, 0 },
    [250331] = { "次级牧师药剂", 134752, 3, 2, 1250924, 0 },
    [250332] = { "牧师药剂", 134764, 3, 2, 1250925, 0 },
    [250334] = { "坚韧药剂", 134824, 3, 2, 1250928, 0 },
    [250339] = { "初级魔血药剂", 967519, 3, 2, 1250942, 0 },
    [250340] = { "次级魔血药剂", 134750, 3, 2, 1250944, 0 },
    [250342] = { "次级奥法药剂", 134729, 3, 2, 1250971, 0 },
    [250349] = { "力量药剂", 134838, 3, 2, 1250984, 0 },
    [250353] = { "次级智力药剂", 134823, 3, 2, 1250988, 0 },
    [250354] = { "智力药剂", 134824, 3, 2, 1250989, 0 },
}
for id, rec in pairs(supplies) do ns.items[id] = rec end
ns.noAuction[18269] = true

local levels = {}
for level, ids in pairs({
    [0] = { 6265, 8410, 8411, 8412, 8423, 8424, 10646, 11565, 12451, 12455, 12460, 12662, 13180, 13603, 13701, 14530, 17029, 18269, 18284, 18641, 20520, 21151, 216619, 284868 },
    [1] = { 118, 2454, 2680, 2681, 2682, 2862, 3382, 5472, 5997, 260814, 260817, 287975, 287976, 287980 },
    [2] = { 2457, 2458 },
    [3] = { 858 },
    [4] = { 5631 },
    [5] = { 2455, 2459, 2863, 7676, 20744, 250330, 250339 },
    [10] = { 3383 },
    [12] = { 929 },
    [14] = { 3385, 3386 },
    [15] = { 1017, 2685, 2871, 3388, 3665, 12210 },
    [16] = { 3389 },
    [18] = { 3390, 6373 },
    [20] = { 3391, 5634, 6947, 20745 },
    [21] = { 1710 },
    [22] = { 3827 },
    [24] = { 3824, 5509, 19008, 19009 },
    [25] = { 3728, 3825, 5633, 6038, 7964, 12217, 250331, 250340, 250342, 250353 },
    [26] = { 3826 },
    [27] = { 8949 },
    [28] = { 6949, 17708 },
    [29] = { 8951 },
    [30] = { 2892, 3829, 20746, 21217, 250950 },
    [31] = { 6149, 8956 },
    [32] = { 9030, 9036 },
    [35] = { 3928, 12404, 12643, 13932, 250953, 286152 },
    [36] = { 5510, 6950, 19010, 19011 },
    [37] = { 9155 },
    [38] = { 2893, 9088, 9187 },
    [40] = { 9224, 9264, 20007, 20747, 20750, 21546, 250954, 250955 },
    [41] = { 13443 },
    [43] = { 13445 },
    [44] = { 8926 },
    [45] = { 3387, 11951, 11952, 12820, 13446, 13933, 13934, 13935, 20452, 20748, 20749, 246948, 249870, 249876, 250066, 250067, 250068, 250069, 250070, 250071, 250072, 250075, 250081, 250332, 250334, 250349, 250354, 250951 },
    [46] = { 8984, 13442, 13452, 13455, 277500, 277501, 277502 },
    [47] = { 13454, 20008 },
    [48] = { 9206, 9421, 13456, 13457, 13458, 13459, 13460, 13461, 19012, 19013 },
    [49] = { 13444 },
    [50] = { 13510, 13511, 13512, 13513, 18253, 18262 },
    [52] = { 8927, 15997, 18042 },
    [54] = { 8985 },
    [55] = { 250329, 250333, 250335, 250336, 250337, 250338, 250341, 250343, 250348, 250351, 250937, 250943, 250949, 274273, 274274, 274275, 274276 },
    [58] = { 8008 },
    [60] = { 8928, 20844, 241650, 274387, 274388 },
}) do
    for _, id in ipairs(ids) do levels[id] = level end
end

-- 包括玩家用 ID 添加的炸弹、绷带等物品；仅记录消耗品和材料的使用门槛。
local required = {}
for skill, ranks in pairs({
    [39] = {
        [5049] = 150,
    },
    [129] = {
        [8546] = 200, [279940] = 140, [279951] = 300, [279968] = 20,
    },
    [142] = {
        [6183] = 25,
    },
    [164] = {
        [6041] = 190, [6042] = 150, [6043] = 165, [7967] = 215, [7969] = 215, [12645] = 250,
        [15869] = 75, [15870] = 125, [15871] = 175, [15872] = 250, [279944] = 20, [279955] = 300,
        [279988] = 140,
    },
    [165] = {
        [15846] = 250, [279941] = 125, [279945] = 300, [279978] = 20,
    },
    [171] = {
        [279956] = 20, [279970] = 140, [279990] = 300,
    },
    [182] = {
        [279947] = 300, [279962] = 20, [279964] = 140,
    },
    [185] = {
        [279957] = 140, [279961] = 90, [279974] = 220, [279981] = 1, [279982] = 300,
    },
    [186] = {
        [279948] = 140, [279952] = 300, [279960] = 20,
    },
    [197] = {
        [279943] = 140, [279959] = 300, [279972] = 20, [279973] = 20,
    },
    [202] = {
        [4358] = 1, [4360] = 30, [4365] = 75, [4366] = 85, [4367] = 100, [4370] = 105,
        [4374] = 120, [4378] = 125, [4380] = 140, [4384] = 150, [4390] = 175, [4391] = 175,
        [4392] = 185, [4394] = 190, [4395] = 195, [4398] = 200, [4403] = 165, [10507] = 175,
        [10514] = 205, [10562] = 235, [10586] = 225, [10646] = 205, [10719] = 205, [11590] = 200,
        [15993] = 260, [16005] = 285, [16023] = 275, [16040] = 300, [17716] = 190, [18232] = 300,
        [18594] = 275, [18641] = 250, [18645] = 265, [18660] = 250, [260807] = 225, [260826] = 300,
        [260827] = 250, [277132] = 65, [279949] = 140, [279950] = 20, [279989] = 300,
    },
    [333] = {
        [217308] = 225, [228978] = 290, [242269] = 280, [242270] = 280, [242271] = 280, [242362] = 280,
        [279976] = 20, [279985] = 140, [279987] = 300,
    },
    [356] = {
        [6530] = 50, [6532] = 100, [6533] = 100, [6811] = 50, [7307] = 100, [19971] = 150,
        [273636] = 275, [279965] = 140, [279966] = 300, [279967] = 20, [291005] = 50,
    },
    [393] = {
        [279938] = 300, [279969] = 140, [279979] = 20,
    },
    [2942] = {
        [1251] = 1, [2581] = 20, [3530] = 50, [3531] = 75, [6450] = 100, [6451] = 125,
        [8544] = 150, [8545] = 175, [14529] = 200, [14530] = 225, [19066] = 225, [19067] = 175,
        [19068] = 125, [19307] = 225, [19440] = 300, [20065] = 175, [20066] = 225, [20067] = 125,
        [20232] = 175, [20234] = 225, [20235] = 125, [20237] = 175, [20243] = 225, [20244] = 125,
        [23684] = 225, [232433] = 300, [272056] = 125, [272057] = 175, [272058] = 225,
    },
    [3012] = {
        [211780] = 1, [211784] = 15, [211785] = 1, [211786] = 1, [211787] = 1, [211853] = 15,
        [211854] = 15, [211855] = 15, [213543] = 50, [213544] = 50, [213545] = 50, [213546] = 50,
        [213547] = 50, [281015] = 175, [281016] = 175, [281017] = 175, [281018] = 175,
    },
}) do
    for id, rank in pairs(ranks) do required[id] = { skill, rank } end
end
local classes = {
    [2892] = "ROGUE",
    [2893] = "ROGUE",
    [5631] = "WARRIOR",
    [5633] = "WARRIOR",
    [6947] = "ROGUE",
    [6949] = "ROGUE",
    [6950] = "ROGUE",
    [7676] = "ROGUE",
    [8926] = "ROGUE",
    [8927] = "ROGUE",
    [8928] = "ROGUE",
    [8984] = "ROGUE",
    [8985] = "ROGUE",
    [13442] = "WARRIOR",
    [20844] = "ROGUE",
    [277500] = "MAGE",
    [277501] = "MAGE",
    [277502] = "MAGE",
}
local ranks, requested, gates = {}, {}, {}
local function loadItem(id)
    if not requested[id] and C_Item.RequestLoadItemDataByID then
        requested[id] = true
        C_Item.RequestLoadItemDataByID(id)
    end
end

function ns.Minimum(id)
    if not gates[id] then
        local minLevel
        if C_Item.GetItemInfo then minLevel = select(5, C_Item.GetItemInfo(id)) end
        if type(minLevel) == "number" then
            gates[id] = minLevel
        else
            loadItem(id)
        end
    end
    return gates[id] or levels[id]
end

local function meetsSkill(id)
    local pair = required[id]
    if not pair then return true end
    local skill = pair[1]
    if not ranks[skill] then
        local lookup = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
        local info = lookup and lookup(skill)
        ranks[skill] = info and info.rank and (info.rank + (info.modifier or 0) + (info.tempPoints or 0)) or 0
    end
    return ranks[skill] >= math.max(1, pair[2])
end

function ns.Eligible(id)
    if not ns.level then return true end
    if classes[id] and classes[id] ~= ns.playerClass then return false end
    local minimum = ns.Minimum(id)
    return minimum ~= nil and minimum <= ns.level and meetsSkill(id)
end

function ns.RequirementHint(id)
    if classes[id] and classes[id] ~= ns.playerClass then return "职业不符" end
    local minimum = ns.Minimum(id)
    if not minimum then return "正在加载，请重试" end
    if ns.level and minimum > ns.level then return "需要 " .. minimum .. " 级" end
    local pair = required[id]
    if pair and not meetsSkill(id) then
        local skill = pair[1] == 202 and "工程学" or (pair[1] == 2942 or pair[1] == 129) and "急救" or "专业技能"
        return "需要" .. skill .. " " .. pair[2]
    end
    return "当前不可用"
end

function ns.ItemResolved(id)
    if not requested[id] then return end
    local old = levels[id]
    local new = ns.Minimum(id)
    if gates[id] then requested[id] = nil end
    return old ~= new or (supplies[id] and supplies[id][3] == 3 and ns.Selected(id))
end

-- 键表示同一用途。顺序决定升级时选用的档位，不参与同 ID 变体合计。
local tiers = {
    red = { 118, 858, 929, 1710, 3928, 13446 },
    blue = { 2455, 3385, 3827, 6149, 13443, 13444 },
    agi = { 2457, 3390, 8949, 9187, 13452 },
    str = { 2454, 3391, 250349, 9206 },
    armor = { 5997, 3389, 8951, 13445, 250329 },
    health = { 3382, 3388, 3826 },
    regen = { 250339, 250340, 20007, 250341 },
    spell = { 250342, 9155, 13454 },
    heal = { 250330, 250331, 250332, 250333 },
    int = { 3383, 250353, 250354 },
    stam = { 2458, 3825, 250334, 250335 },
    blade = { 2862, 2863, 2871, 7964, 12404, 18262 },
    wizard = { 20744, 20746, 20750, 20749 },
    mana = { 20745, 20747, 20748 },
    oil = { 3824 },
    food = { 2682, 12210, 21217, 13935 },
    meat = { 2681, 2685, 20452 },
    agilityFood = { 2680, 1017, 3728, 250072 },
    tankFood = { 5472, 3665, 6038, 250081 },
    pepper = { 12217 },
    poison = { 2862, 2863, 2871, 6947 },
    tea = { 7676 },
    rage = { 5631, 5633, 13442 },
    casterFlask = { 13512 },
    manaFlask = { 13511 },
    tankFlask = { 13510 },
}
local melee = { "blade", "agi", "str", "armor", "health", "meat", "pepper", "red" }
local healer = { "manaFlask", "mana", "heal", "int", "health", "regen", "food", "red", "blue" }
local caster = { "casterFlask", "wizard", "spell", "int", "health", "regen", "food", "red", "blue" }
local tank = { "tankFlask", "blade", "agi", "str", "armor", "stam", "health", "tankFood", "red" }
local templates = {
    healer = healer, paladin_holy = healer, tank = tank, paladin_prot = tank,
    mage = caster, warlock = caster, shaman_ele = caster, druid_boom = caster, priest_shadow = caster,
    rogue = { "poison", "agi", "str", "armor", "health", "agilityFood", "pepper", "red" },
    shaman_enh = { "casterFlask", "oil", "agi", "str", "armor", "health", "regen", "food", "pepper", "red", "blue" },
}
local starter = { agi = 3, str = 3, food = 5, meat = 5, tankFood = 5, agilityFood = 5, pepper = 2, red = 5, blue = 5 }

-- 无等级要求的职业材料也会出现在物品库。只精简练级候选，不影响已选项和按 ID 添加。
local reagents = {
    [6265] = "WARLOCK", [13603] = "WARLOCK", [13701] = "WARLOCK",
    [17029] = "PRIEST", [8008] = "MAGE",
}
local restoresMana = { [12662] = true, [20520] = true }
for _, id in ipairs(tiers.blue) do restoresMana[id] = true end
for _, id in ipairs(tiers.regen) do restoresMana[id] = true end

function ns.Suggested(id)
    if not ns.levelKeys or ns.Selected(id) then return true end
    if reagents[id] then return ns.playerClass == reagents[id] end
    return not restoresMana[id] or (ns.playerClass ~= "WARRIOR" and ns.playerClass ~= "ROGUE")
end

local function best(key)
    local choices = tiers[key]
    for i = #choices, 1, -1 do
        if ns.Eligible(choices[i]) then return choices[i] end
    end
end

-- 练级自动红蓝药缺货时，只替换快捷使用的实物，不改手选档位和备货目标。
function ns.SparePotion(id)
    local auto = ns.plan.auto
    local key = auto.red == id and "red" or auto.blue == id and "blue"
    if not key or ns.Bags(id) > 0 then return end
    local choices = tiers[key]
    for i = #choices, 1, -1 do
        local other = choices[i]
        if other ~= id and ns.Eligible(other) and ns.Bags(other) > 0 then return other end
    end
end

local function family(id)
    if not ns.levelKeys then return end
    for _, key in ipairs(ns.levelKeys) do
        for _, candidate in ipairs(tiers[key]) do
            if candidate == id then return key end
        end
    end
end

function ns.LevelGroup(id)
    local key = family(id)
    if not key then return end
    local tier = tiers[key]
    local group = { ns.Record(best(key) or id)[1], "one", levelKey = key }
    for i = #tier, 1, -1 do
        if ns.Eligible(tier[i]) then group[#group + 1] = { tier[i] } end
    end
    if #group > 3 then return group end
end

function ns.LevelChoice(id)
    local key = family(id)
    if not key then return end
    local plan = ns.plan
    if ns.Selected(id) then return true end
    local at
    for i = #plan.ids, 1, -1 do
        local other = plan.ids[i]
        if family(other) == key then
            at = i
            if plan.goals[id] == nil then plan.goals[id] = plan.goals[other] end
            table.remove(plan.ids, i)
        end
    end
    plan.off[key], plan.auto[key] = nil, nil
    if ns.Record(id)[3] == 1 then
        ns.Choose({ "合剂" }, { id })
    else
        table.insert(plan.ids, at or (#plan.ids + 1), id)
    end
    return true
end

function ns.LevelRemove(id)
    local key = family(id)
    if key then
        ns.plan.off[key], ns.plan.auto[key] = true, nil
    end
end

local function contains(list, id)
    for _, value in ipairs(list) do if id == value then return true end end
end

-- 满级方案不作破坏性迁移。用独立的练级清单保存手选、删除和置顶。
function ns.AdaptPlan()
    ns.levelKeys = nil
    local level = UnitLevel and UnitLevel("player")
    ns.level = level and level > 0 and level or nil
    ns.playerClass = select(2, UnitClass("player"))
    wipe(ranks)
    local ok, cap = pcall(GetMaxPlayerLevel)
    if not ns.level or not ok or not cap or cap <= ns.level then return end
    local base, profile = ns.plan, ns.spec[3]
    local spec = templates[profile] or melee
    ns.levelKeys = {}
    for _, key in ipairs(spec) do
        if not (key == "blade" and ns.class[1] == "DRUID") then
            local agility = profile == "hunter" or profile == "druid_cat"
            table.insert(ns.levelKeys, key == "meat" and agility and "agilityFood" or key)
        end
    end
    if (spec == melee or spec == tank) and ns.class[1] ~= "WARRIOR" and ns.class[1] ~= "DRUID" then
        table.insert(ns.levelKeys, "blue")
    end
    if profile == "rogue" and contains(base.ids, 7676) then
        table.insert(ns.levelKeys, "tea")
    elseif profile == "warrior_dps" and contains(base.ids, 13442) then
        table.insert(ns.levelKeys, "rage")
    end
    local first = not base.leveling
    base.leveling = base.leveling or { ids = {}, goals = {}, auto = {}, off = {}, battleExpanded = true }
    local plan = base.leveling
    ns.plan = plan
    if first then
        for _, id in ipairs(base.ids) do
            local key = family(id)
            if key and base.goals[id] ~= nil then
                local candidate = best(key)
                if candidate then plan.goals[candidate] = base.goals[id] end
            end
            if ns.db.custom[id] or required[id] or (not key and base.goals[id] ~= nil) then
                table.insert(plan.ids, id)
                plan.goals[id] = base.goals[id]
            end
        end
        local haveBattle = false
        for _, id in ipairs(base.ids) do
            if ns.Record(id) and ns.Record(id)[3] == 5 then haveBattle = true end
        end
        if not haveBattle then plan.off.red, plan.off.blue = true, true end
    end
    for _, key in ipairs(ns.levelKeys) do
        local prev, nextID = plan.auto[key], best(key)
        local manual, at
        for i, id in ipairs(plan.ids) do
            if id == prev then at = i
            elseif family(id) == key or (nextID and ns.Record(nextID)[3] == 1 and ns.Record(id)[3] == 1) then
                manual = id
            end
        end
        if not plan.off[key] and not manual and nextID and nextID ~= prev then
            if at then
                plan.ids[at] = nextID
            elseif not contains(plan.ids, nextID) then
                table.insert(plan.ids, nextID)
            end
            if plan.goals[nextID] == nil then
                plan.goals[nextID] = (prev and plan.goals[prev]) or starter[key]
            end
            plan.auto[key] = nextID
        end
    end
end

function ns.LoadUseEffect(id)
    local rec = supplies[id]
    if rec and (rec[3] == 3 or id == 18269) and C_Item.GetItemSpell then
        local _, spell = C_Item.GetItemSpell(id)
        if spell and spell > 0 then rec[5] = spell end
    end
end

