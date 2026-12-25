local addon, ns = ...
local events = CreateFrame("Frame")
local pending, rescan, started, bankDirty, layoutDirty, requirementsDirty

local function visible()
    local db = ns.db
    if db.userHidden then return false end
    if ns.forceShow then return true end
    local maxOnly = db.maxOnly
    if maxOnly == nil then maxOnly = ns.account.maxOnly end
    if maxOnly then
        local level = UnitLevel and UnitLevel("player")
        local ok, cap = pcall(GetMaxPlayerLevel)
        if not ok or not level or level < 1 or not cap or cap < 1 then return ns.root:IsShown() end
        if level < cap then return false end
    end
    if db.showBank and ns.atBank or db.showAuction and ns.atAuction then return true end
    if db.scene == "manual" then return false end
    if db.scene == "raid" then
        local inside, kind = IsInInstance()
        return inside and kind == "raid"
    end
    return true
end

-- 可见性只影响整个窗口，绝不替玩家切换收放。设置页不依附根窗口。
function ns.Visibility()
    if InCombatLockdown() then return end
    -- 银行整合背包可能盖住自检入口。只在柜台前抬高主面板，不改玩家的锚点。
    local strata = ns.atBank and "DIALOG" or "MEDIUM"
    if ns.root:GetFrameStrata() ~= strata then ns.root:SetFrameStrata(strata) end
    local want = visible()
    if want ~= ns.root:IsShown() then
        if not want then
            ns.StopMove()
            if not ns.configOpen then ns.ClosePicker() end
        end
        ns.root:SetShown(want)
    end
    if ns.configOpen then ns.PositionStock() end
end

function ns.KeepVisible()
    if not ns.db.userHidden and (ns.atBank or ns.atAuction) and
        (ns.db.scene == "manual" or ns.db.scene == "raid") then
        ns.forceShow = true
    end
end

local function currentTree()
    local best, points = nil, 0
    local configID = C_ClassTalents and C_ClassTalents.GetActiveConfigID()
    local config = configID and C_Traits.GetConfigInfo(configID)
    for _, tree in ipairs(config and config.treeIDs or {}) do
        local groups = C_Traits.GetGroupDisplayInfoByTreeID(tree)
        if groups and #groups == 3 then
            table.sort(groups, function(a, b)
                return a.orderIndex < b.orderIndex
            end)
            local keys = { groups[1].groupID, groups[2].groupID, groups[3].groupID }
            for _, value in ipairs(C_Traits.GetGroupCurrencyInfo(configID, keys) or {}) do
                local info = value.currencyInfos and value.currencyInfos[1]
                if info and info.spent > points then
                    for n, id in ipairs(keys) do
                        if value.traitNodeGroupID == id then
                            best, points = n, info.spent
                        end
                    end
                end
            end
        end
    end
    if best then
        return best
    end
    local query = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetTalentTabInfo
    if query then
        for index = 1, 3 do
            local ok, info, _, value, _, _, _, spent = pcall(query, index, false, false)
            if type(info) == "table" then
                value = info.pointsSpent or info.numPointsSpent
            elseif type(spent) == "number" then
                value = spent
            end
            if ok and type(value) == "number" and value > points then
                best, points = index, value
            end
        end
    end
    return best
end

local function flush()
    pending = false
    if requirementsDirty and not InCombatLockdown() then
        requirementsDirty = nil
        ns.Select(ns.class, ns.spec)
        ns.Rebuild(true)
        ns.Visibility()
    end
    if bankDirty then
        ns.SyncBank()
        bankDirty = false
    end
    if rescan then
        ns.Scan()
        rescan = false
    end
    ns.Refresh()
end

local function slash(msg)
    if not started then
        return
    end
    msg = msg:lower():match("^%s*(.-)%s*$")
    if msg == "hide" then
        ns.db.userHidden, ns.forceShow = true, nil
        ns.Visibility()
    elseif msg == "config" then
        if ns.Editable() then ns.OpenConfig() end
    elseif msg == "reset" then
        if ns.Editable() then
            ns.db.x, ns.db.y, ns.db.zoom = nil, nil, 1
            ns.Position()
        end
    elseif msg == "info" then
        local version, build, _, interface = GetBuildInfo()
        local state = ns.db.folded and "收起" or "展开"
        if not ns.root:IsShown() then state = "隐藏" end
        print("|cff00e4f4药罐子 " .. ns.version .. " 主线|r", version, build, interface,
            ns.class[2], ns.spec[2], ns.level or "?", state, #ns.list)
    elseif tonumber(msg) then
        ns.Zoom(tonumber(msg) / 100)
    else
        ns.Toggle()
    end
end

local function start()
    if started or InCombatLockdown() then
        return
    end
    local tree = 1
    if not ns.db.selected then
        local ok, guess = pcall(currentTree)
        if ok and guess then
            tree = guess
        end
    end
    ns.LoadSelection(select(2, UnitClass("player")), tree)
    ns.BuildPanel()
    ns.BuildPicker()
    ns.Rebuild()
    ns.ApplyBackground()
    ns.Visibility()
    started = true
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.RegisterForDBUpdate then
        pcall(api.RegisterForDBUpdate, addon, function()
            ns.pricesChanged = true
        end)
    end
    C_Timer.NewTicker(1, ns.Tick)
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg, success)
    if event == "ADDON_LOADED" then
        if arg ~= addon then
            return
        end
        self:UnregisterEvent("ADDON_LOADED")
        ns.version = C_AddOns.GetAddOnMetadata(addon, "Version") or "?"
        YaoGuanZiDB = YaoGuanZiDB or { plans = {}, last = {}, custom = {}, zoom = 1 }
        ns.db = YaoGuanZiDB
        YaoGuanZiSettings = YaoGuanZiSettings or {}
        ns.account = YaoGuanZiSettings
        ns.db.plans = ns.db.plans or {}
        ns.db.last = ns.db.last or {}
        ns.db.custom = ns.db.custom or {}
        ns.db.zoom = ns.db.zoom or 1
        if ns.db.bank == nil then
            ns.db.bank = true
        end
        SLASH_YAOGUANZI1 = "/ygz"
        SlashCmdList.YAOGUANZI = slash
        self:RegisterEvent("PLAYER_LOGIN")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        self:RegisterEvent("BAG_UPDATE_DELAYED")
        self:RegisterEvent("BAG_UPDATE_COOLDOWN")
        self:RegisterEvent("ITEM_DATA_LOAD_RESULT")
        self:RegisterEvent("PLAYER_LEVEL_UP")
        self:RegisterEvent("SKILL_LINES_CHANGED")
        self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        self:RegisterEvent("AUCTION_HOUSE_SHOW")
        self:RegisterEvent("AUCTION_HOUSE_CLOSED")
        self:RegisterEvent("BANKFRAME_OPENED")
        self:RegisterEvent("BANKFRAME_CLOSED")
        self:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
        self:RegisterEvent("UI_SCALE_CHANGED")
        self:RegisterEvent("DISPLAY_SIZE_CHANGED")
        self:RegisterUnitEvent("UNIT_AURA", "player")
        self:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
        if C_EventUtils and C_EventUtils.IsEventValid("WEAPON_ENCHANT_CHANGED") then
            self:RegisterEvent("WEAPON_ENCHANT_CHANGED")
        end
        return
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        ns.ItemLoaded(arg, success)
        if not started or not success then return end
        if ns.ItemResolved(arg) or (ns.db.custom[arg] and ns.Selected(arg)) then
            requirementsDirty = true
        else
            return
        end
    elseif event == "PLAYER_LOGIN" then
        start()
        return
    elseif not started then
        if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" then
            start()
        end
        return
    end
    if event == "PLAYER_REGEN_DISABLED" then
        if ns.transfer then ns.StopTransfer("进入战斗") end
        ns.ClosePicker()
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.StopMove()
        if layoutDirty then ns.Position() layoutDirty = nil end
    elseif event == "BAG_UPDATE_DELAYED" then
        ns.CheckSharedItems()
        if ns.transfer then ns.CheckTransfer() end
        if ns.atBank then
            ns.SyncBank()
            bankDirty = false
        end
    elseif event == "BANKFRAME_OPENED" then
        ns.atBank, bankDirty = true, true
    elseif event == "BANKFRAME_CLOSED" then
        ns.atBank, bankDirty = false, false
        ns.bankConfirm, ns.bankMessage = nil, nil
        if ns.transfer then ns.StopTransfer("银行已关闭") end
        local closing = {}
        ns.bankSettling = closing
        ns.CheckSharedItems()
        C_Timer.After(0.5, function()
            if ns.bankSettling == closing then
                ns.CheckSharedItems()
                ns.bankSettling = nil
            end
        end)
    elseif event == "AUCTION_HOUSE_SHOW" then
        ns.atAuction = true
    elseif event == "AUCTION_HOUSE_CLOSED" then
        ns.atAuction = false
    elseif event == "PLAYERBANKSLOTS_CHANGED" then
        bankDirty = ns.atBank
        if ns.transfer then ns.CheckTransfer() end
    elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        if InCombatLockdown() then layoutDirty = true else ns.Position() end
    end
    if event == "PLAYER_LEVEL_UP" or event == "SKILL_LINES_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
        requirementsDirty = true
        if event == "PLAYER_LEVEL_UP" then
            C_Timer.After(0.5, function()
                if ns.level ~= UnitLevel("player") then requirementsDirty = true flush() end
            end)
        end
    elseif event == "ZONE_CHANGED_NEW_AREA" or
        event == "PLAYER_REGEN_ENABLED" or event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" or
        event == "AUCTION_HOUSE_SHOW" or event == "AUCTION_HOUSE_CLOSED" then
        ns.Visibility()
    end
    if event ~= "BAG_UPDATE_COOLDOWN" then
        rescan = true
    end
    if not pending then
        pending = true
        C_Timer.After(0.1, flush)
    end
end)
