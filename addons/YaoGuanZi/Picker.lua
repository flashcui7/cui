local _, ns = ...
local panel, title, bar, close, grid, stock, options, about, edit, tip, copy, filter, bank, shop
local gridButtons, rows, choices, headers = {}, {}, {}, {}
local mode, category, onlyMissing = nil, nil, true
local teal, grey, gold, white = ns.teal, ns.grey, ns.gold, ns.white
local cell, inset, titleHeight = ns.cell, ns.inset, ns.titleHeight
local dark = { 0.01, 0.017, 0.024, 0.85 }
local place, box, label, button = ns.Place, ns.Box, ns.Label, ns.Button
local editing, config, managing

local function finishGoal()
    if editing then
        editing:ClearFocus()
    end
end

local function action(parent, x, y, w, h, caption, fn, color, size)
    local b = button(parent, x, y, w, h, fn)
    b.text = label(b, 0, 0, w, h, caption, size or 14, color or teal, "CENTER", size ~= nil)
    return b
end

local function input(parent, x, y, w, h)
    local field = place(CreateFrame("EditBox", nil, parent), x, y, w, h)
    field:SetFontObject(GameFontHighlight)
    field:SetAutoFocus(false)
    field:SetTextInsets(6, 6, 0, 0)
    field:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        ns.ClosePicker()
    end)
    field.bg = box(field, 0, 0, w, h, dark)
    return field
end

function ns.ClosePicker(keepStock)
    finishGoal()
    if keepStock == true and mode == "stock" then
        return
    end
    if mode then
        ns.Leave()
        ns.bankConfirm = nil
        if ns.transfer then ns.StopTransfer("已关闭自检") end
    end
    if ns.configOpen then ns.settingsButton:UnlockHighlight() end
    mode = nil
    ns.stockOpen, ns.configOpen = nil, nil
    if panel then
        panel:Hide()
        edit:ClearFocus()
        copy:ClearFocus()
    end
end

local function positionSidePanel()
    local w = panel:GetWidth()
    local anchor = ns.titleBar
    local left = (ns.root:GetLeft() or 0) * ns.root:GetScale()
    panel:ClearAllPoints()
    panel:SetScale(math.min(UIParent:GetHeight() / 1240, (UIParent:GetWidth() - 20) / w))
    if mode == "config" and (not ns.root:IsShown() or not ns.body:IsShown()) then
        panel:SetPoint("CENTER", UIParent, "CENTER")
    elseif left > w * panel:GetScale() + 10 then
        panel:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -8, 0)
    else
        panel:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 8, 0)
    end
end

local function show(which, caption, w, h)
    ns.ClosePicker()
    mode = which
    ns.stockOpen, ns.configOpen = which == "stock", which == "config"
    ns.ApplyBackground()
    title:SetText(caption)
    local checking = which == "stock"
    local height = checking and titleHeight or 36
    local pad = checking and inset or 10
    place(bar, pad, height - 1)
    bar:SetPoint("TOPRIGHT", -pad, 1 - height)
    ns.SetFont(title, checking and ns.titleSize or 15, checking)
    place(title, checking and inset or 12, 0, checking and 54 or w - 52, height)
    close:ClearAllPoints()
    close:SetSize(checking and 22 or 30, height)
    close:SetPoint("TOPRIGHT", checking and 0 or -2, 0)
    panel:SetSize(w, h)
    if checking then
        panel:ClearAllPoints()
        stock.length = nil
    else
        positionSidePanel()
    end
    grid:SetShown(which == "classes" or which == "catalog")
    options:SetShown(which == "choices")
    stock:SetShown(which == "stock")
    about:SetShown(which == "about")
    config:SetShown(ns.configOpen)
    panel:Show()
end

local aboutWidth = 350
local function buildAbout()
    about = CreateFrame("Frame", nil, panel)
    about:SetAllPoints()
    ns.MoveZone(about)
    label(about, 12, 40, aboutWidth - 24, 24, "点图标直接使用，收起后仍可点战斗用品。", 13, white)
    local tips = {
        { "方案", "点图标切换职业和专精，按等级和专业筛选。" },
        { "状态", "右下角看库存，绿色倒计时表示效果还在。" },
        { "替换", "右键换用或停用合剂，Shift+右键同类置顶。" },
        { "附魔", "左键涂主手，双持时 Shift+左键涂副手。" },
        { "增减", "点分类名添加，悬停图标后点红色减号移除。" },
        { "备货", "点背包设置随身目标，填 0 暂停补货。" },
        { "自备", "在「全部」展开自备物品，填目标后才提醒。" },
        { "银行", "先按需取，再按「买」补。「缺」需自行准备。" },
        { "存仓", "存多余会保留目标量，悬停可预览明细。" },
        { "购物单", "左键生成 Auctionator 购物单，需自行购买。" },
        { "", "右键选中待买清单，按 Ctrl+C 复制。" },
        { "收放", "点底部箭头，或在脱战后输入 /ygz。" },
        { "显示", "/ygz hide 隐藏，/ygz 唤回，/ygz config 设置。" },
        { "位置", "脱战后拖标题栏移动，拖右下角缩放。" },
    }
    for i, entry in ipairs(tips) do
        local y = 68 + (i - 1) * 21
        label(about, 12, y, 44, 21, entry[1], 12, teal)
        label(about, 62, y, aboutWidth - 74, 21, entry[2], 12, white)
    end
    about.height = 68 + #tips * 21 + 34
    action(about, aboutWidth - 92, about.height - 32, 80, 26, "显示设置", function()
        ns.OpenConfig()
    end, teal, 13)
end

-- 这两个开关只影响可见性。悬停时读取当前配置，避免改了显示方式还看到旧提示。
local function temporaryHint()
    local db = ns.db
    if db.userHidden then return "已手动隐藏，先点「显示面板」才能临时显示。" end
    local maxOnly = db.maxOnly
    if maxOnly == nil then maxOnly = ns.account.maxOnly end
    if maxOnly and ns.levelKeys then return "当前为「仅满级」，本角色未满级，无法临时显示。" end
    if db.scene == "manual" then return "当前为「手动」，开启后无需输入 /ygz。" end
    if db.scene == "raid" then return "当前为「仅团本」，开启后在团本外也能临时显示。" end
    return "当前为「常显」，开关效果相同。"
end

local function configHint(control, name, lines, extra)
    control:SetScript("OnEnter", function(self)
        -- 提示放在面板外侧，避免遮住同一行的选项。
        local right = ((panel:GetLeft() or 0) + panel:GetWidth() / 2) * panel:GetScale() < UIParent:GetWidth() / 2
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        GameTooltip:SetPoint(right and "LEFT" or "RIGHT", panel, right and "RIGHT" or "LEFT", right and 6 or -6, 0)
        GameTooltip:SetText(name, unpack(teal))
        for _, s in ipairs(lines) do GameTooltip:AddLine(s, 1, 1, 1, false) end
        if extra then GameTooltip:AddLine(extra(), 1, 0.82, 0.29, false) end
        GameTooltip:Show()
    end)
    control:SetScript("OnLeave", ns.Leave)
end

local function configLabel(y, name, lines, extra)
    local area = button(config, 12, y, 105, 30)
    local caption = label(area, 0, 0, 105, 30, name, 12, white)
    configHint(area, name, lines, extra)
    area:HookScript("OnEnter", function() caption:SetTextColor(unpack(teal)) end)
    area:HookScript("OnLeave", function() caption:SetTextColor(unpack(white)) end)
end

local function buildConfig()
    config = CreateFrame("Frame", nil, panel)
    config:SetAllPoints()
    local fields = {}
    local function group(y, name, owner, key, values, fallback, lines, extra)
        configLabel(y, name, lines, extra)
        local w = math.floor(222 / #values)
        for i, option in ipairs(values) do
            local b = action(config, 117 + (i - 1) * w, y, w, 30, option[1], function()
                ns.Leave()
                owner[key] = option[2]
                ns.forceShow = nil
                ns.Visibility()
                config.update()
            end, grey, 12)
            configHint(b, name, lines, extra)
            b.mark = box(b, w / 2 - 12, 27, 24, 1, teal)
            fields[#fields + 1] = function()
                local v = owner[key]
                if v == nil then v = fallback end
                local chosen = v == option[2]
                b.mark:SetShown(chosen)
                b.text:SetTextColor(unpack(chosen and teal or grey))
            end
        end
    end
    local yesNo = { { "开", true }, { "关", false } }
    group(42, "显示方式", ns.db, "scene",
        { { "常显", "always" }, { "仅团本", "raid" }, { "手动", "manual" } }, "always", {
            "「常显」在所有场景显示主面板。",
            "「仅团本」进入团队副本时自动显示。",
            "「手动」可在脱战后输入 /ygz 唤回。",
            "切换场景不会改变面板的收起或展开状态。",
        })
    group(74, "账号默认", ns.account, "maxOnly", { { "仅满级", true }, { "不限等级", false } }, false, {
        "影响本账号选择「跟随账号」的角色。",
        "「仅满级」让未满级角色不再自动显示面板。",
        "「不限等级」让练级角色也能按显示方式显示。",
    })
    group(106, "当前角色", ns.db, "maxOnly",
        { { "跟随账号" }, { "仅满级", true }, { "不限等级", false } }, nil, {
            "「跟随账号」采用上方的账号默认值。",
            "另选等级限制只影响当前角色。",
            "选「不限等级」后，练级角色也按显示方式显示。",
        }, function() return ns.account.maxOnly and "账号默认仅满级。" or "账号默认不限等级。" end)
    group(138, "银行临时显示", ns.db, "showBank", yesNo, false, {
        "开启后，打开银行会临时显示主面板。",
        "关闭银行后，恢复原来的显示方式。",
        "不影响库存统计，也不会自动存取。",
    }, temporaryHint)
    group(170, "拍卖行临时显示", ns.db, "showAuction", yesNo, false, {
        "开启后，打开拍卖行会临时显示主面板。",
        "关闭拍卖行后，恢复原来的显示方式。",
        "不会自动生成购物单或购买物品。",
    }, temporaryHint)
    local opacityHelp = {
        "输入 0 到 100，默认 97。加减键每次调整 5%。",
        "数值越低，主面板和备货自检的背景越透明。",
        "图标、数量和倒计时保持不变。",
    }
    configLabel(202, "背景不透明度", opacityHelp)
    local opacity = input(config, 195, 205, 55, 24)
    ns.SetFont(opacity, 12)
    opacity:SetNumeric(true)
    opacity:SetMaxLetters(3)
    opacity:SetJustifyH("CENTER")
    label(config, 252, 202, 18, 30, "%", 12, grey)
    local function adjust(value)
        ns.db.opacity = math.min(100, math.max(0, value or ns.db.opacity or 97))
        opacity:SetText(ns.db.opacity)
        ns.ApplyBackground()
    end
    opacity:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    opacity:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    opacity:SetScript("OnEscapePressed", function(self) self:SetText(ns.db.opacity or 97) self:ClearFocus() end)
    opacity:SetScript("OnEditFocusLost", function(self) adjust(tonumber(self:GetText())) end)
    configHint(opacity, "背景不透明度", opacityHelp)
    for i, sign in ipairs({ "−", "+" }) do
        local delta = i == 1 and -5 or 5
        local adjustButton = action(config, i == 1 and 151 or 274, 202, 32, 30, sign, function()
            opacity:ClearFocus()
            adjust((ns.db.opacity or 97) + delta)
        end, teal, 14)
        configHint(adjustButton, "背景不透明度", opacityHelp)
    end
    config.switch = action(config, 215, 242, 124, 28, "", function()
        if not ns.Editable() then return end
        ns.Leave()
        if ns.root:IsShown() then
            ns.db.userHidden, ns.forceShow = true, nil
        else
            ns.db.userHidden, ns.forceShow = nil, true
        end
        ns.Visibility()
        config.update()
    end, teal, 12)
    configHint(config.switch, "主面板", {
        "隐藏后，进入团本、银行或拍卖行都不会自动显示。",
        "点击「显示面板」或脱战后输入 /ygz 可唤回。",
    })
    label(config, 12, 242, 200, 28, "脱战后输入 /ygz 唤回", 12, grey)
    function config.update()
        for _, refresh in ipairs(fields) do refresh() end
        opacity:SetText(ns.db.opacity or 97)
        config.switch.text:SetText(ns.root:IsShown() and "隐藏面板" or "显示面板")
    end
end

function ns.OpenConfig()
    if mode == "config" then return ns.ClosePicker() end
    show("config", "显示设置", aboutWidth, 278)
    ns.settingsButton:LockHighlight()
    config.update()
end

function ns.OpenAbout()
    if mode == "about" then
        return ns.ClosePicker()
    end
    show("about", "如何使用", aboutWidth, about.height)
end

local function changeItem(id)
    if ns.Editable() then
        ns.Leave()
        if ns.plan.pausedFlask == id then
            ns.plan.pausedFlask = nil
        elseif ns.Selected(id) then
            ns.Remove(id)
        else
            ns.Add(id)
        end
        ns.Rebuild()
    end
end

local function gridClick(self)
    if self.class then
        if not ns.Editable() then
            return
        end
        local class = self.class
        local selected = class[4][1]
        for _, spec in ipairs(class[4]) do
            if ns.db.last[class[1]] == spec[1] then
                selected = spec
                break
            end
        end
        ns.Leave()
        ns.Select(class, selected)
        ns.Rebuild()
    else
        changeItem(self.id)
    end
end

local function gridEnter(self)
    if self.class then
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(self.class[2])
    else
        ns.Tooltip(self, self.id)
        local hint = ns.Selected(self.id) and "从清单移除" or "加入清单"
        if ns.plan.pausedFlask == self.id then hint = "恢复合剂 · 目标 " .. ns.Goal(self.id) end
        GameTooltip:AddLine(hint, 0, 0.9, 1)
    end
    GameTooltip:Show()
end

local function drawGrid(data, columns, classes)
    for _, b in ipairs(gridButtons) do
        b:Hide()
    end
    for i, entry in ipairs(data) do
        local b = gridButtons[i]
        if not b then
            b = button(grid, 0, 0, 40, 40, gridClick)
            b.icon = ns.Icon(b, 2, 2, 36)
            b.mark = box(b, 2, 39, 36, 2, teal)
            b.count = label(b, 1, 20, 36, 19, "", 13, white, "RIGHT", true)
            b:SetScript("OnEnter", gridEnter)
            b:SetScript("OnLeave", ns.Leave)
            gridButtons[i] = b
        end
        place(b, 10 + (i - 1) % columns * 44, 43 + math.floor((i - 1) / columns) * 44)
        b.class = classes and entry or nil
        b.id = not classes and entry or nil
        if classes then
            b.icon:SetTexture(entry[3])
            b.mark:SetShown(entry == ns.class)
            b.count:SetText("")
        else
            b.icon:SetTexture(ns.ItemIcon(entry))
            b.mark:SetShown(ns.Selected(entry) == true and ns.plan.pausedFlask ~= entry)
            local count = ns.Bags(entry)
            b.count:SetText(count > 0 and count or "")
        end
        b.icon:SetAlpha(b.mark:IsShown() and 1 or 0.78)
        b:Show()
    end
    edit:SetShown(not classes)
    grid.caption:SetShown(not classes)
    grid.add:SetShown(not classes)
    tip:SetShown(not classes)
    grid.restore:SetShown(not classes and category == 1 and ns.plan.pausedFlask ~= nil)
end

function ns.OpenClasses()
    if mode == "classes" then
        return ns.ClosePicker()
    end
    show("classes", "职业", 148, 182)
    drawGrid(ns.classes, 3, true)
end

function ns.OpenCatalog(cat)
    if mode == "catalog" and category == cat then
        return ns.ClosePicker()
    end
    category = cat
    local ids, rank = {}, {}
    for id, data in pairs(ns.items) do
        if data[3] == cat and not ns.variantParent[id] and ns.Eligible(id) and ns.Suggested(id) then
            ids[#ids + 1] = id
            local order = ns.Selected(id) and 0 or (ns.FindGroup(id) and 2 or 4)
            rank[id] = order + (ns.Bags(id) > 0 and 0 or 1)
        end
    end
    table.sort(ids, function(a, b)
        if rank[a] == rank[b] then
            return a < b
        end
        return rank[a] < rank[b]
    end)
    local h = 44 + math.ceil(#ids / 8) * 44
    show("catalog", ns.categories[cat], 368, h + 46)
    drawGrid(ids, 8, false)
    place(grid.caption, 10, h + 4)
    place(edit, 63, h + 4)
    place(grid.add, 157, h + 4)
    place(tip, 207, h + 4)
    edit:SetText("")
    tip:SetText("")
end

local function addCustom()
    if mode ~= "catalog" or not ns.Editable() then
        return
    end
    local id = tonumber(edit:GetText())
    if not id or id < 1 or id > 9999999 then
        tip:SetText("请输入有效物品 ID")
        return
    end
    if not ns.Record(id) then
        local actual, _, _, _, texture, class = C_Item.GetItemInfoInstant(id)
        if actual ~= id or not texture or texture <= 0 or class == 2 or class == 4 then
            tip:SetText("请核对消耗品 ID")
            return
        end
        local name = C_Item.GetItemInfo(id)
        if not name then
            C_Item.RequestLoadItemDataByID(id)
            tip:SetText("正在加载，请重试")
            return
        end
        local _, spell = C_Item.GetItemSpell(id)
        ns.db.custom[id] = { name, texture, category, 1, (category ~= 5 and spell) or 0, 0 }
    end
    if not ns.Eligible(id) then
        tip:SetText(ns.RequirementHint(id))
        return
    end
    if ns.Selected(id) then
        tip:SetText("已在清单中")
        return
    end
    changeItem(id)
end

function ns.OpenChoices(id)
    local group = ns.FindGroup(id)
    if ns.Record(id)[3] == 5 and not (group and group.levelKey) then
        return ns.OpenCatalog(5)
    end
    local flask = ns.Record(id)[3] == 1
    if flask and not group then
        group = { "合剂", "one", { id } }
        for _, candidate in ipairs(ns.profile) do
            if candidate[1] == "合剂" then
                for i = 3, #candidate do group[#group + 1] = candidate[i] end
            end
        end
    end
    if group then
        local filtered = { group[1], group[2], levelKey = group.levelKey, original = group }
        for n = 3, #group do
            local usable = true
            for _, key in ipairs(group[n]) do
                if not ns.Eligible(key) then usable = false end
            end
            if usable then filtered[#filtered + 1] = group[n] end
        end
        group = filtered
    end
    if not flask and (not group or group[2] == "all" or #group <= 3) then
        return ns.OpenCatalog(ns.Record(id)[3])
    end
    local h = 48 + 51 * (#group - 2)
    local compact = group.levelKey
    local caption = (compact or ns.Record(id)[3] == 2) and group[1] or (group[1] .. "  ·  " .. ns.Record(id)[1])
    show("choices", caption, compact and 262 or 418, h + (flask and 30 or 0))
    options.pause:SetShown(flask)
    options.pause.id = id
    place(options.pause, 315, h - 5)
    for _, b in ipairs(choices) do
        b:Hide()
    end
    for i = 3, #group do
        local b = choices[i]
        if not b then
            b = button(options, 6, 40 + 51 * (i - 3), 406, 49, function(self)
                if ns.Editable() then
                    ns.Choose(self.group, self.choice)
                    ns.Rebuild()
                end
            end)
            b.icon = ns.Icon(b, 5, 5, 39)
            b.icon2 = ns.Icon(b, 46, 5, 39)
            b.name = label(b, 92, 1, 245, 24, "", 14)
            b.detail = label(b, 92, 24, 284, 22, "", 12, grey)
            b.pick = label(b, 313, 1, 82, 23, "", 13, teal, "RIGHT")
            b:SetScript("OnEnter", function(self)
                ns.Tooltip(self, self.first)
            end)
            b:SetScript("OnLeave", ns.Leave)
            choices[i] = b
        end
        local choice = group[i]
        local names, counts, ids, selected, cost = {}, {}, {}, true, 0
        for _, key in ipairs(choice) do
            local real = ns.Carried(key)
            names[#names + 1] = ns.Record(real)[1]
            counts[#counts + 1] = ns.Status(key, real).total
            local price = ns.CanBuy(key) and ns.AuctionPrice(key)
            cost = cost and price and cost + price
            ids[#ids + 1] = real
            selected = selected and ns.Selected(key)
        end
        b.group, b.choice = group.original, choice
        b:SetWidth(compact and 250 or 406)
        local start = ids[2] and 92 or 53
        place(b.name, start, 1, b:GetWidth() - start - 58, 24)
        place(b.detail, start, 24, b:GetWidth() - start - 5, 22)
        place(b.pick, b:GetWidth() - 52, compact and 11 or 1, 43, 23)
        ns.SetFont(b.name, compact and 12 or 14)
        ns.SetFont(b.detail, compact and 10 or 12)
        b.first = ids[1]
        b.icon:SetTexture(ns.ItemIcon(ids[1]))
        b.icon2:SetShown(ids[2] ~= nil)
        if ids[2] then
            b.icon2:SetTexture(ns.ItemIcon(ids[2]))
        end
        b.name:SetText(table.concat(names, " + "))
        local unit = cost and ("     " .. ns.Coins(cost)) or ""
        local level = compact and ((ns.Minimum(ids[1]) or 0) .. "级    ") or ""
        b.detail:SetText(level .. "背包 " .. table.concat(counts, " / ") .. unit)
        b.pick:SetText(selected and "当前" or "换用")
        b.pick:SetTextColor(unpack(selected and teal or white))
        b:Show()
    end
end

local function changeGoal(row, delta)
    if ns.Editable() then
        local id = row.st.id
        finishGoal()
        ns.SetGoal(id, ns.Goal(id) + delta)
        ns.Refresh()
    end
end

local function goalInput(row)
    local field = input(row, 0, 5, 30, 21)
    ns.SetFont(field, 10, true)
    field.bg:SetColorTexture(0, 0, 0, 0)
    field:SetNumeric(true)
    field:SetMaxLetters(4)
    field:SetJustifyH("CENTER")
    field:SetTextInsets(0, 0, 0, 0)
    ns.Hint(field, "备货目标", "输入数量后按回车，填 0 停止补货。")
    field:SetScript("OnEditFocusGained", function(self)
        ns.Leave()
        editing = self
        self.target, self.plan = row.st.id, ns.plan
        self.bg:SetColorTexture(0.06, 0.27, 0.33)
        self:HighlightText()
    end)
    field:SetScript("OnEnterPressed", finishGoal)
    field:SetScript("OnEscapePressed", function(self)
        self.target = nil
        self:ClearFocus()
    end)
    field:SetScript("OnEditFocusLost", function(self)
        local id, plan, count = self.target, self.plan, tonumber(self:GetText())
        self.bg:SetColorTexture(0, 0, 0, 0)
        self.target, self.plan = nil, nil
        if editing == self then
            editing = nil
        end
        self:HighlightText(0, 0)
        if id and plan == ns.plan and count and not InCombatLockdown() and ns.Selected(id) then
            ns.SetGoal(id, count)
            ns.Refresh()
        elseif row.st then
            self:SetText(row.st.goal)
        end
    end)
    return field
end

-- 每列从上往下排，银行记录与背包分列，待取和待买共用最后一列。
local headerTop = titleHeight + 1
local rowsTop, colWidth, gap, footer = headerTop + 18, 218, 14, 21
local needWidth = 40
local stockWidth = inset * 2 + colWidth * 2 + gap
local muted = { 0.62, 0.72, 0.79 }

local function itemHint(self)
    local st = self:GetParent().st
    if not st then
        return
    end
    ns.Tooltip(self, st.id)
    local state = ns.statusNames[st.spare and ns.State(st.total) or st.state]
    if st.active then
        state = state .. "  " .. ns.TimeLeft(st.active)
    elseif st.state ~= "unknown" and ns.Record(st.id)[3] ~= 5 then
        state = "未生效"
    end
    GameTooltip:AddLine(state, 0.7, 0.9, 1)
    if st.spare then
        GameTooltip:AddLine("快捷栏使用" .. ns.Record(st.actual)[1] .. " × " .. st.count, unpack(teal))
    elseif st.total ~= st.count then
        GameTooltip:AddLine("同类合计 " .. st.total, 0.8, 0.85, 0.9)
    end
    if st.unsynced then GameTooltip:AddLine("银行未同步，当前按背包估算", unpack(gold)) end
    GameTooltip:Show()
end

local function newRow()
    local row = button(stock, 0, 0, colWidth, cell)
    ns.MoveZone(row)
    ns.BuildItemDisplay(row)
    row.name = label(row, 37, 1, 84, 15, "", 10, white, "LEFT", true)
    row.price = label(row, 37, 16, 84, 14, "", 9, muted)
    row.hover = place(CreateFrame("Frame", nil, row), 0, 0, 121, cell)
    ns.MoveZone(row.hover)
    row.hover:SetScript("OnEnter", itemHint)
    row.hover:SetScript("OnLeave", ns.Leave)
    row.bank = label(row, 121, 0, 32, cell, "", 10, muted, "CENTER")
    row.goal = goalInput(row)
    row.take = label(row, 0, 0, needWidth, cell, "", 10, teal, "CENTER", true)
    row.need = label(row, 0, 0, needWidth, cell, "", 10, gold, "CENTER", true)
    row.action = button(row, 0, 0, needWidth, cell, function()
        local id = row.st and row.st.id
        finishGoal()
        if id and row.st and row.st.id == id and row.st.take > 0 and ns.BankReady() then
            ns.Leave()
            ns.StartTransfer(false, id)
        end
    end)
    row.action:SetScript("OnEnter", function(self)
        local st = row.st
        if not st then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.Record(st.id)[1], unpack(white))
        if st.take > 0 then
            GameTooltip:AddLine(ns.BankReady() and "点击取一笔" or "打开角色银行可取", unpack(teal))
        end
        if st.selfNeed > 0 then GameTooltip:AddLine("无法拍卖，需自行准备 " .. st.selfNeed .. " 件", 1, 0.68, 0.47) end
        if st.deficit > 0 then GameTooltip:AddLine("购物单只包含待买数量", unpack(gold)) end
        if st.unsynced then GameTooltip:AddLine("银行未同步，当前按背包估算", unpack(gold)) end
        GameTooltip:Show()
    end)
    row.action:SetScript("OnLeave", ns.Leave)
    row.minus = action(row, 0, 0, 13, cell, "−", function()
        changeGoal(row, -1)
    end, grey, 12)
    row.plus = action(row, 0, 0, 13, cell, "+", function()
        changeGoal(row, 1)
    end, grey, 12)
    rows[#rows + 1] = row
    return row
end

local function columnHeader(index)
    local head = place(CreateFrame("Frame", nil, stock), 0, headerTop, colWidth, 18)
    label(head, 0, 0, cell, 18, "背包", 10, white, "CENTER", true)
    label(head, 37, 0, 84, 18, "物品 / 单价", 10, white, "LEFT", true)
    head.bank = label(head, 121, 0, 32, 18, "银行", 10, white, "CENTER", true)
    head.goal = label(head, 0, 0, 32, 18, "目标", 10, white, "CENTER", true)
    head.need = label(head, 0, 0, needWidth, 18, "待补", 10, white, "CENTER", true)
    if index > 1 then
        head.line = box(head, -gap / 2, 4, 1, 1, ns.line)
    end
    headers[index] = head
    return head
end

function ns.PositionStock()
    if mode and mode ~= "stock" then
        return positionSidePanel()
    end
    if mode ~= "stock" or not stock.length then
        return
    end
    local count = stock.length
    local screenW, screenH = UIParent:GetSize()
    local zoom = ns.root:GetScale()
    local left = (ns.root:GetLeft() or 0) * zoom
    local right = screenW - left - ns.root:GetWidth() * zoom
    local room = math.max(left, right) - 4
    -- 只使用标题栏上沿以下的空间，靠近屏幕底部时避免自检被单独顶上去。
    local top = ns.titleBar:GetTop()
    local roomHeight = math.min(screenH, top and top * zoom or screenH) - 3
    local extra = stock.showBank and 32 or 0
    local width = colWidth + extra
    local bottom = footer + (copy:IsShown() and 24 or 0)
    -- 通常保持双列。长清单只在增加列数能放大显示时才加列，不翻页。
    local columns, scale, height, perColumn = 2, 0
    for n = 2, math.max(2, count) do
        local lines = math.max(1, math.ceil(count / n))
        local w = 2 * inset + n * width + (n - 1) * gap
        local h = (count == 0 and headerTop or rowsTop) + lines * cell + bottom
        local fit = math.min(zoom, room / (w + inset), roomHeight / h)
        if fit > scale then
            columns, scale, height, perColumn, stockWidth = n, fit, h, lines, w
        end
        if scale >= zoom or room / (w + inset) <= scale then
            break
        end
    end
    panel:ClearAllPoints()
    panel:SetSize(stockWidth, height)
    panel:SetScale(scale)
    if left >= right or left >= (stockWidth + inset) * scale + 4 then
        panel:SetPoint("TOPRIGHT", ns.titleBar, "TOPLEFT", -inset, 0)
    else
        panel:SetPoint("TOPLEFT", ns.titleBar, "TOPRIGHT", inset, 0)
    end

    place(stock.all, stockWidth - 187, 0)
    place(filter, stockWidth - 148, 0)
    place(bank, stockWidth - 256, 0)
    place(shop, stockWidth - 96, 0)
    for i = 1, math.max(columns, #headers) do
        local head = headers[i] or columnHeader(i)
        local x = inset + (i - 1) * (width + gap)
        head:SetShown(i <= columns and (i - 1) * perColumn < count)
        place(head, x, headerTop, width, 18)
        head.bank:SetShown(stock.showBank)
        place(head.goal, 133 + extra, 0)
        place(head.need, width - needWidth, 0)
        if head.line then
            head.line:SetHeight(perColumn * cell + 14)
        end
    end
    for i = 1, count do
        local row = rows[i] or newRow()
        local x = inset + math.floor((i - 1) / perColumn) * (width + gap)
        place(row, x, rowsTop + (i - 1) % perColumn * cell, width, cell)
        row.bank:SetShown(stock.showBank)
        place(row.minus, 121 + extra, 0)
        place(row.goal, 134 + extra, 5)
        place(row.plus, 164 + extra, 0)
        place(row.action, width - needWidth, 0)
    end
    ns.FitItemIcons(rows, scale)
    local y = height - bottom
    place(stock.estimate, 7, y)
    place(stock.total, stockWidth - 107, y)
    stock.footerY = y
    place(stock.withdraw, stockWidth - 240, y)
    place(stock.deposit, stockWidth - 176, y)
    place(stock.empty, 0, headerTop, stockWidth, cell)
    place(stock.copyHint, 8, y + footer)
    place(copy, 92, y + footer, stockWidth - 100, 20)
    copy.bg:SetWidth(stockWidth - 100)
end

local function displayRow(row, st, quote)
    local previous = row.st
    if previous and GameTooltip:IsOwned(row.action) and (previous.id ~= st.id or previous.take ~= st.take
        or previous.selfNeed ~= st.selfNeed or previous.deficit ~= st.deficit or previous.unsynced ~= st.unsynced) then
        ns.Leave()
    end
    row.st = st
    row.icon:SetTexture(ns.ItemIcon(st.id))
    row.count:SetText(st.total)
    ns.UpdateItemTimer(row, st.active)
    row.name:SetText(ns.Record(st.id)[1])
    if row.hover.id ~= st.id then
        row.hover.id = st.id
        if GameTooltip:IsOwned(row.hover) then
            itemHint(row.hover)
        end
    end
    row.bank:SetText(st.bank or "—")
    if editing ~= row.goal then
        row.goal:SetText(st.goal)
    elseif row.goal.target ~= st.id then
        row.goal.target = nil
        row.goal:ClearFocus()
        row.goal:SetText(st.goal)
    end
    local both = st.take > 0 and st.needed > st.take
    if row.split ~= both or row.columnWidth ~= row:GetWidth() then
        row.split, row.columnWidth = both, row:GetWidth()
        local x = row.columnWidth - needWidth
        place(row.take, x, 0, needWidth, both and 15 or cell)
        place(row.need, x, both and 15 or 0, needWidth, both and 16 or cell)
        row.action:SetHeight(both and 15 or cell)
    end
    local small = st.take >= 1000 or st.deficit >= 1000 or st.selfNeed >= 1000
    if row.small ~= small then
        ns.SetFont(row.take, small and 9 or 10, true)
        ns.SetFont(row.need, small and 9 or 10, true)
        row.small = small
    end
    row.take:SetText(st.take > 0 and ("取 " .. st.take) or "")
    row.action:SetShown(st.needed > 0)
    row.need:SetTextColor(unpack(st.selfNeed > 0 and { 1, 0.67, 0.47 } or gold))
    if st.unknownBind and st.needed > st.take then
        row.need:SetText("待确认")
    elseif st.selfNeed > 0 then
        row.need:SetText("缺 " .. st.selfNeed)
    else
        row.need:SetText(st.deficit > 0 and ("买 " .. st.deficit) or "")
    end
    if row.quote ~= quote then
        row.quote = quote
        row.price:SetText(quote)
        if row.price:GetUnboundedStringWidth() > row.price:GetWidth() then
            local short = quote:gsub("[, ]", ""):gsub(":10:10:", ":8:8:")
            row.price:SetText(short)
        end
    end
    row:Show()
end

function ns.TickStock()
    if mode == "stock" then
        for _, row in ipairs(rows) do
            if row:IsShown() and row.st and row.st.active then
                ns.UpdateItemTimer(row, row.st.active)
            end
        end
    end
end

function ns.RefreshPicker()
    if mode ~= "stock" then
        return
    end
    local visible, purchases = {}, {}
    local needed, withdrawals, selfCount, hasSelf, stale = 0, 0, 0, false, false
    local rowsToBuy, blocked = ns.Purchases()
    for _, st in ipairs(ns.list) do
        if st.canBuy == false then hasSelf = true end
        if st.unsynced and st.goal > 0 then stale = true end
        if (st.canBuy ~= false or st.goal > 0 or managing) and (not onlyMissing or st.needed > 0) then
            visible[#visible + 1] = st
        end
    end
    local showBank, copying = ns.db.bankCounts ~= nil, copy:IsShown()
    if stock.length ~= #visible or stock.showBank ~= showBank or stock.copying ~= copying then
        stock.length, stock.showBank, stock.copying = #visible, showBank, copying
        ns.PositionStock()
    end
    local total, missing = 0, 0
    for i, st in ipairs(visible) do
        local quote = st.canBuy and ns.Price(st.id, true) or (st.unknownBind and "待确认" or "自备")
        displayRow(rows[i], st, quote)
        if st.needed > 0 then
            needed = needed + 1
        end
        if st.take > 0 then
            withdrawals = withdrawals + 1
        end
        if st.selfNeed > 0 then selfCount = selfCount + 1 end
    end
    for _, st in ipairs(rowsToBuy) do
        local price = ns.AuctionPrice(st.id)
        purchases[#purchases + 1] = ns.Record(st.id)[1] .. " ×" .. st.deficit
        if price then
            total = total + price * st.deficit
        else
            missing = missing + 1
        end
    end
    for i = #visible + 1, #rows do
        local row = rows[i]
        if GameTooltip:IsOwned(row.hover) or GameTooltip:IsOwned(row.action) then
            ns.Leave()
        end
        if editing == row.goal then
            row.goal.target = nil
            row.goal:ClearFocus()
        end
        row.st, row.hover.id = nil, nil
        row:Hide()
    end
    local amount = ns.Coins(total)
    if missing > 0 then
        amount = total > 0 and (amount .. "  + ?") or "—"
    end
    stock.amount:SetText(amount)
    stock.unpriced, stock.withdrawals, stock.purchases = missing, withdrawals, #purchases
    stock.selfCount = selfCount
    local level = ns.levelKeys and ("   " .. ns.level .. "级") or ""
    stock.profile:SetText(ns.class[2] .. " · " .. ns.spec[2] .. level)
    stock.total:SetText(needed > 0 and ("待补 " .. needed .. " 项") or "已备齐")
    stock.total:SetTextColor(unpack(needed > 0 and gold or teal))
    filter.text:SetTextColor(unpack(onlyMissing and teal or white))
    stock.all.text:SetTextColor(unpack(onlyMissing and white or teal))
    filter.mark:SetShown(onlyMissing)
    stock.all.mark:SetShown(not onlyMissing)
    local source = ns.BankAccess() and "已计入银行" or "含银行记录"
    bank.stale = stale
    bank.text:SetText(not ns.db.bank and "仅算背包" or (showBank and not stale and source or "银行未同步"))
    bank.text:SetTextColor(unpack(ns.db.bank and showBank and teal or grey))
    stock.empty:SetShown(#visible == 0)
    stock.empty:SetText(onlyMissing and "已备齐" or "暂无备货物品")
    local canMove = ns.BankReady()
    local job = ns.transfer
    local note = ns.bankMessage
    stock.manage:SetShown(not onlyMissing and hasSelf and not note and not job)
    stock.manage.text:SetText(managing and "收起自备物品" or "管理自备物品")
    place(stock.manage, canMove and stockWidth - 337 or stockWidth / 2 - 36, stock.footerY)
    stock.message:SetShown(note ~= nil)
    stock.message:SetText(note or "")
    -- 短提示放在金额和操作之间。长提示临时借用金额区，保留原位按钮供再次确认。
    local space = stockWidth - (canMove and 435 or 300)
    local wide = note and stock.message:GetUnboundedStringWidth() > space
    stock.estimate:SetShown(not wide)
    if note then place(stock.message, wide and 7 or 190, stock.footerY, wide and (space + 183) or space, footer) end
    stock.withdraw:SetShown(canMove and ns.db.bank and
        ((job and not job.deposit) or (not job and (withdrawals > 0 or editing ~= nil))))
    stock.deposit:SetShown(canMove and (not job or job.deposit))
    if job then
        local progress = job.done .. "/" .. job.total .. " 停止"
        local actionButton = job.deposit and stock.deposit or stock.withdraw
        actionButton.text:SetText(progress)
        ns.SetFont(actionButton.text, #progress > 13 and 8 or 9, true)
    else
        stock.withdraw.text:SetText("按需取")
        stock.deposit.text:SetText("存多余")
        ns.SetFont(stock.withdraw.text, 10, true)
        ns.SetFont(stock.deposit.text, 10, true)
    end
    stock.copyHint:SetShown(copying)
    if copying then
        local text = blocked or table.concat(purchases, "，")
        if copy:GetText() ~= text then
            copy:SetText(text)
            copy:HighlightText()
        end
    end
end

function ns.OpenStock()
    if not ns.Editable() then return end
    if mode == "stock" then
        return ns.ClosePicker()
    end
    managing, ns.bankMessage = false, nil
    show("stock", "备货自检", stockWidth, rowsTop + cell + footer)
    copy:Hide()
    ns.RefreshPicker()
end

local function shopClick(_, mouse)
    finishGoal()
    if ns.transfer then return end
    ns.Refresh()
    local _, blocked = ns.Purchases()
    if blocked then
        print("|cff00e4f4药罐子|r " .. blocked .. (ns.plan.shopping and "。原购物单未更新" or ""))
        return
    end
    if mouse == "RightButton" then
        copy:Show()
        ns.RefreshPicker()
        copy:SetFocus()
        copy:HighlightText()
    elseif ns.Editable() then
        copy:ClearFocus()
        local ok, message = pcall(ns.CreateShoppingList)
        print("|cff00e4f4药罐子|r " .. (ok and message or "购物单生成失败，请检查 Auctionator。右键可复制待买清单。"))
    end
end

local function shopHint(self)
    local ok, name = pcall(ns.ShoppingTarget)
    local scale = panel:GetScale()
    GameTooltip:SetOwner(self, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    if UIParent:GetHeight() - panel:GetTop() * scale > 115 then
        GameTooltip:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", 0, 6)
    elseif (panel:GetLeft() + stockWidth / 2) * scale < UIParent:GetWidth() / 2 then
        GameTooltip:SetPoint("TOPLEFT", panel, "TOPRIGHT", 6, 0)
    else
        GameTooltip:SetPoint("TOPRIGHT", panel, "TOPLEFT", -6, 0)
    end
    GameTooltip:SetText("Auctionator 购物单", 0, 0.9, 1)
    if ok and name then
        GameTooltip:AddLine("|cff00e4f4左键|r　只生成或更新「买」的部分，不会自动购买", 1, 1, 1)
        GameTooltip:AddLine("拍卖行 → 购物 → " .. name, 1, 0.83, 0.4)
    else
        GameTooltip:AddLine("Auctionator 未就绪，暂时无法生成购物单。", 1, 0.83, 0.4)
    end
    GameTooltip:AddLine("|cff00e4f4右键|r　选中待买清单，按 Ctrl+C 复制", 1, 1, 1)
    local _, blocked = ns.Purchases()
    if blocked then GameTooltip:AddLine(blocked, unpack(gold)) end
    GameTooltip:Show()
end

local function bankButton(deposit)
    local caption = deposit and "存多余" or "按需取"
    local b = action(stock, 0, 0, 56, footer, caption, function()
        finishGoal()
        ns.Leave()
        ns.StartTransfer(deposit)
    end, teal, 10)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(caption .. "  ·  " .. ns.class[2] .. " " .. ns.spec[2], unpack(teal))
        if ns.transfer then
            GameTooltip:AddLine("点击停止后续操作", unpack(white))
        else
            local job, why = ns.BankPreview(deposit)
            if job and #job.steps > 0 then
                if deposit then GameTooltip:AddLine("存入 / 保留", unpack(grey)) end
                for i, entry in ipairs(job.items) do
                    if i > 5 then break end
                    local count = tostring(entry.count)
                    if deposit then count = count .. " / " .. entry.remaining end
                    GameTooltip:AddDoubleLine(ns.Record(entry.id)[1], count, 1, 1, 1, 1, 1, 1)
                end
                local more = #job.items > 5 and "…  " or ""
                GameTooltip:AddLine(more .. "共 " .. #job.items .. " 种 · " .. job.total .. " 件", unpack(gold))
                if job.reason then GameTooltip:AddLine(job.reason, unpack(gold)) end
            else
                GameTooltip:AddLine(why or "暂不可用", unpack(grey))
            end
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", ns.Leave)
    return b
end

local function buildStock()
    ns.MoveZone(stock)
    stock.profile = label(stock, 60, 0, 120, titleHeight, "", 10, muted)
    stock.all = action(stock, 0, 0, 38, titleHeight, "全部", function()
        finishGoal()
        onlyMissing = false
        ns.RefreshPicker()
    end, white, 10)
    stock.all.mark = box(stock.all, 7, titleHeight - 1, 24, 1, teal, "ARTWORK")
    filter = action(stock, 0, 0, 50, titleHeight, "仅待补", function()
        finishGoal()
        onlyMissing = true
        ns.RefreshPicker()
    end, teal, 10)
    filter.mark = box(filter, 8, titleHeight - 1, 34, 1, teal, "ARTWORK")
    bank = action(stock, 0, 0, 66, titleHeight, "", function()
        finishGoal()
        ns.bankConfirm, ns.bankMessage = nil, nil
        if ns.transfer then ns.StopTransfer("统计方式已更改") end
        ns.db.bank = not ns.db.bank
        ns.Refresh()
        ns.Leave()
    end, grey, 10)
    bank:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("角色银行", unpack(teal))
        if not ns.db.bankCounts then
            GameTooltip:AddLine("请先打开角色银行同步库存。目前只按背包计算。", 1, 0.8, 0.4)
        elseif bank.stale then
            GameTooltip:AddLine("有物品缺少银行记录，打开角色银行后再生成购物单。", 1, 0.8, 0.4)
        elseif not ns.atBank then
            local stamp = ns.db.bankTime and date("%m-%d %H:%M", ns.db.bankTime) or ""
            GameTooltip:AddLine("上次同步 " .. stamp .. "，打开银行可更新。", 1, 1, 1)
        end
        GameTooltip:AddLine("先从银行取，剩余再买或自备。", 1, 1, 1)
        GameTooltip:AddLine(ns.db.bank and "点击改为只算背包" or "点击计入银行", unpack(teal))
        GameTooltip:Show()
    end)
    bank:SetScript("OnLeave", ns.Leave)
    shop = action(stock, 0, 0, 74, titleHeight, "生成购物单", shopClick, teal, 10)
    shop:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    shop:SetScript("OnEnter", shopHint)
    shop:SetScript("OnLeave", ns.Leave)
    stock.empty = label(stock, 0, headerTop, stockWidth, cell, "已备齐", 11, grey, "CENTER")
    stock.manage = action(stock, 0, 0, 72, footer, "管理自备物品", function()
        finishGoal()
        managing = not managing
        ns.RefreshPicker()
    end, teal, 10)
    ns.Hint(stock.manage, "自备物品", "输入目标数量即可跟踪，填 0 暂停。不加入购物单。")
    stock.withdraw, stock.deposit = bankButton(false), bankButton(true)
    stock.message = label(stock, 0, 0, 240, footer, "", 10, muted, "CENTER")
    stock.estimate = place(CreateFrame("Frame", nil, stock), 0, 0, 182, footer)
    ns.MoveZone(stock.estimate)
    label(stock.estimate, 0, 0, 62, footer, "预计补货金额", 10, white, "LEFT", true)
    stock.amount = label(stock.estimate, 62, 0, 120, footer, "", 11, white, "LEFT", true)
    stock.estimate:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("预计补货金额", unpack(teal))
        GameTooltip:AddLine("待取 " .. stock.withdrawals .. " 项，待买 " .. stock.purchases .. " 项", 1, 1, 1)
        if stock.selfCount > 0 then GameTooltip:AddLine("需自备 " .. stock.selfCount .. " 项", 1, 0.67, 0.47) end
        GameTooltip:AddLine("只计算待买数量 × 拍卖单价", 1, 1, 1)
        if stock.unpriced > 0 then
            GameTooltip:AddLine(stock.unpriced .. " 项暂无报价，未计入", 1, 0.78, 0.32)
        end
        GameTooltip:Show()
    end)
    stock.estimate:SetScript("OnLeave", ns.Leave)
    stock.total = label(stock, 0, 0, 98, footer, "", 10, gold, "RIGHT", true)
    stock.copyHint = label(stock, 0, 0, 84, 20, "按 Ctrl+C 复制", 10, muted)
    copy = input(stock, 0, 0, 338, 20)
    ns.SetFont(copy, 10)
    copy:SetScript("OnEditFocusLost", function(self)
        self:Hide()
        ns.RefreshPicker()
    end)
end

function ns.BuildPicker()
    panel = CreateFrame("Frame", nil, UIParent)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetSize(368, 220)
    local backdrop = box(panel, 0, 0, 368, 220, ns.dim)
    backdrop.side = true
    backdrop:SetAllPoints()
    bar = box(panel, 10, 35, 348, 1, ns.line)
    bar:SetPoint("TOPRIGHT", -10, -35)
    title = label(panel, 12, 0, 310, 36, "", 15, white)
    close = action(panel, 0, 0, 30, 35, "×", ns.ClosePicker, white)
    close.text:SetAllPoints()
    close:SetFrameLevel(panel:GetFrameLevel() + 5)
    close:ClearAllPoints()
    close:SetPoint("TOPRIGHT", -2, 0)
    grid = CreateFrame("Frame", nil, panel)
    grid:SetAllPoints()
    options = CreateFrame("Frame", nil, panel)
    options:SetAllPoints()
    options.pause = action(options, 0, 0, 90, 28, "停用合剂", function(self)
        if ns.Editable() then
            ns.plan.pausedFlask = self.id
            ns.Rebuild()
        end
    end, teal, 13)
    ns.Hint(options.pause, "暂停使用与备货", "保留原目标。点「合剂」可恢复，已生效的合剂照常估值。")
    grid.restore = action(grid, 251, 0, 78, 35, "恢复合剂", function()
        if ns.plan.pausedFlask then changeItem(ns.plan.pausedFlask) end
    end, teal, 12)
    stock = CreateFrame("Frame", nil, panel)
    stock:SetAllPoints()
    grid.caption = label(grid, 10, 0, 52, 28, "物品 ID", 12, grey)
    edit = input(grid, 63, 0, 92, 28)
    edit:SetNumeric(true)
    edit:SetMaxLetters(7)
    edit:SetScript("OnTextChanged", function() tip:SetText("") end)
    edit:SetScript("OnEnterPressed", addCustom)
    edit:SetScript("OnReceiveDrag", function(self)
        local what, id = GetCursorInfo()
        if what == "item" then
            self:SetText(id)
            ClearCursor()
        end
    end)
    grid.add = action(grid, 106, 0, 48, 28, "加入", addCustom)
    tip = label(grid, 207, 0, 150, 28, "", 12, gold)
    buildAbout()
    buildConfig()
    buildStock()
    ns.ClosePicker()
end
