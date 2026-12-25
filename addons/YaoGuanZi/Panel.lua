local addonName, ns = ...
local floor, min, max = math.floor, math.min, math.max
local root, body, header, toggle, summary, arrow, grip, zoomText, priceBar
local waitingOwner, waitingID
local heads, buttons, specs = {}, {}, {}
local cell, columns, inset = 31, 6, 6
local gridWidth = cell * columns
local panelWidth = gridWidth + 2 * inset
local titleHeight, titleSize = 20, 11
local valueWidth, footerHeight = gridWidth - 34, 28
local valueTitle = "当前身上消耗品价值"
local black, green = { 0, 0, 0 }, { 0, 1, 0 }
local teal = { 0.12, 0.85, 0.88 }
local white = { 0.92, 0.96, 1 }
local grey = { 0.54, 0.63, 0.70 }
local gold = { 1, 0.72, 0.27 }
local red = { 1, 0.40, 0.37 }
local dim = { 0.022, 0.034, 0.046, 0.97 }
local line = { 0.55, 0.72, 0.78, 0.12 }
local font = STANDARD_TEXT_FONT

ns.teal, ns.white, ns.grey, ns.gold, ns.red, ns.dim, ns.line = teal, white, grey, gold, red, dim, line
ns.cell, ns.inset = cell, inset
ns.titleHeight, ns.titleSize = titleHeight, titleSize

function ns.Place(widget, x, y, w, h)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT", x, -y)
    if w then
        widget:SetSize(w, h)
    end
    return widget
end

local backgrounds = {}

function ns.ApplyBackground()
    for _, t in ipairs(backgrounds) do
        local opacity = t.side and not ns.stockOpen and 97 or ns.db.opacity or 97
        t:SetColorTexture(dim[1], dim[2], dim[3], opacity / 100)
    end
end

function ns.Box(parent, x, y, w, h, color, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(unpack(color))
    if color == dim then backgrounds[#backgrounds + 1] = t end
    return ns.Place(t, x, y, w, h)
end

function ns.SetFont(t, size, overIcon)
    t:SetFont(font, size or 13, overIcon and "OUTLINE" or "")
end

function ns.Label(parent, x, y, w, h, value, size, color, align, overIcon)
    local t = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ns.SetFont(t, size, overIcon)
    t:SetShadowOffset(0, 0)
    t:SetTextColor(unpack(color or white))
    t:SetJustifyH(align or "LEFT")
    t:SetWordWrap(false)
    t:SetText(value)
    return ns.Place(t, x, y, w, h)
end

function ns.Button(parent, x, y, w, h, fn, template)
    local b = ns.Place(CreateFrame("Button", nil, parent, template), x, y, w, h)
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(0.15, 0.85, 1, 0.075)
    if fn then
        b:SetScript("OnClick", fn)
    end
    return b
end

function ns.Leave()
    waitingOwner, waitingID = nil, nil
    GameTooltip:Hide()
end

function ns.Hint(b, title, hint)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(title, 0, 0.9, 1)
        if hint then
            GameTooltip:AddLine(hint, 1, 1, 1)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", ns.Leave)
end

-- 用客户端纹理坐标避开图标自带的立体外沿，内容始终从游戏读取。
function ns.Icon(parent, x, y, size)
    local t = ns.Box(parent, x, y, size, size, white, "ARTWORK")
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return t
end

-- 物品未缓存时只回退到同一个 ID 对应的游戏文件。
function ns.ItemIcon(id)
    local texture = C_Item.GetItemIconByID(id)
    if texture and texture > 0 then
        return texture
    end
    return ns.Record(id)[2]
end

function ns.Editable()
    if InCombatLockdown() then
        print("|cff00e4f4药罐子|r 请在脱战后编辑。")
        return false
    end
    return true
end

local statusNames = {
    active = "已生效",
    missing = "待使用",
    empty = "背包缺货",
    ready = "已备好",
    unknown = "效果未知",
}
ns.statusNames = statusNames

function ns.Tooltip(owner, id, st)
    waitingOwner, waitingID = nil, nil
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    if C_Item.IsItemDataCachedByID(id) then
        GameTooltip:SetHyperlink("item:" .. id)
    else
        GameTooltip:SetText(ns.Record(id)[1])
        waitingOwner, waitingID = owner, id
        C_Item.RequestLoadItemDataByID(id)
    end
    if st then
        local color = st.active and teal or (st.count == 0 and red or gold)
        local state = statusNames[st.state] .. "  " .. ns.TimeLeft(st.active)
        if st.spare then GameTooltip:AddLine("备货按" .. ns.Record(st.id)[1] .. "计算", unpack(teal)) end
        if st.goal > 0 then
            GameTooltip:AddDoubleLine(state, "备货 " .. st.total .. " / " .. st.goal, color[1], color[2], color[3], 1, 1, 1)
            if st.take > 0 then
                GameTooltip:AddLine("从银行取 " .. st.take, unpack(teal))
            end
            if st.unknownBind then
                GameTooltip:AddLine("物品资料待确认", unpack(grey))
            elseif st.selfNeed > 0 then
                GameTooltip:AddLine("需自备 " .. st.selfNeed, unpack(gold))
            elseif st.deficit > 0 then
                GameTooltip:AddLine("需购买 " .. st.deficit, unpack(gold))
            end
            if st.unsynced and st.needed > 0 then GameTooltip:AddLine("银行未同步", unpack(grey)) end
        else
            GameTooltip:AddLine(state, unpack(color))
        end
        if not st.spare and st.total ~= st.count then
            GameTooltip:AddLine("同类合计 " .. st.total, 0.8, 0.85, 0.9)
        end
        local group = ns.FindGroup(st.id)
        local swap = group and (group.levelKey or ns.Record(st.id)[3] ~= 5) and group[2] ~= "all" and #group > 3
        local action = swap and "右键换用" or "右键编辑"
        if ns.Record(st.id)[3] == 2 then
            if owner.offSlot then
                action = "Shift+左键涂副手  ·  " .. action
            end
            if owner.mainSlot then
                action = "左键涂主手  ·  " .. action
            elseif not owner.offSlot and st.count > 0 then
                action = "未装备武器  ·  " .. action
            end
        else
            action = "左键使用  ·  " .. action
        end
        GameTooltip:AddLine(action, 0.8, 0.85, 0.9)
        GameTooltip:AddLine("Shift+右键置顶到同类首位", unpack(grey))
    end
    GameTooltip:Show()
end

function ns.ItemLoaded(id, ok)
    if waitingID == id then
        local owner = waitingOwner
        waitingOwner, waitingID = nil, nil
        if ok and owner:IsVisible() and owner:IsMouseOver() and GameTooltip:IsOwned(owner) then
            owner:GetScript("OnEnter")(owner)
        end
    end
end

local function showValue(self)
    local v = ns.value
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(valueTitle, unpack(teal))
    for _, item in ipairs(v) do
        local quote = item.price and ns.Coins(item.price) or (item.id and "暂无报价" or "来源不明")
        GameTooltip:AddDoubleLine(item.name, quote, 1, 1, 1, 1, 1, 1)
    end
    if v.restricted then
        GameTooltip:AddLine("部分效果暂时无法读取", 1, 0.78, 0.32)
    elseif #v == 0 then
        GameTooltip:AddLine("暂无生效的消耗品", 0.8, 0.85, 0.9)
    end
    if v.missing > 0 then
        GameTooltip:AddLine("未计入 " .. v.missing .. " 项", 1, 0.78, 0.32)
    end
    GameTooltip:AddLine("拍卖行参考价 · Auctionator", 0.68, 0.73, 0.78)
    GameTooltip:Show()
end

local function refreshValue(resize)
    local v = ns.value
    local incomplete = v.missing > 0 or v.restricted
    local text = ns.Coins(v.total)
    if incomplete then
        text = v.total > 0 and (text .. "  + ?") or "—"
    end
    if resize or priceBar.amount:GetText() ~= text then
        priceBar.amount:SetText(text)
        -- 用当前字体的实宽判断是否能单行显示，缩放后也要重新测量。
        local split = math.ceil(priceBar.caption:GetUnboundedStringWidth()) + 5
        if split + priceBar.amount:GetUnboundedStringWidth() > valueWidth then
            ns.Place(priceBar.caption, 0, 0, valueWidth, 13)
            ns.Place(priceBar.amount, 0, 13, valueWidth, 15)
        else
            ns.Place(priceBar.caption, 0, 0, split - 3, footerHeight)
            ns.Place(priceBar.amount, split, 0, valueWidth - split, footerHeight)
        end
    end
    if GameTooltip:IsOwned(priceBar) then
        showValue(priceBar)
    end
end

-- 自检与主面板共用物品显示层。自检保留物品原色，不设置使用动作。
function ns.BuildItemDisplay(b)
    ns.Box(b, 0, 0, cell, cell, black)
    b.icon = ns.Icon(b, 0, 0, cell)
    local overlay = CreateFrame("Frame", nil, b)
    overlay:SetAllPoints()
    overlay:SetFrameLevel(b:GetFrameLevel() + 2)
    b.count = ns.Label(overlay, 0, cell - 12, cell - 1, 12, "", 11, white, "RIGHT", true)
    b.timer = ns.Label(overlay, 0, 0, cell, cell - 2, "", 11, green, "CENTER", true)
end

local function slot(parent)
    local b = ns.Button(parent, 0, 0, cell, cell, nil, "SecureActionButtonTemplate")
    ns.MoveZone(b)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetAttribute("useOnKeyDown", false)
    ns.BuildItemDisplay(b)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints(b.icon)
    b.cd:SetDrawEdge(false)
    b.cd:SetDrawBling(false)
    b.remove = ns.Button(b, cell - 11, 0, 11, 11, function()
        if ns.Editable() then
            ns.Leave()
            ns.Remove(b.id)
            ns.Rebuild(true)
        end
    end)
    ns.Box(b.remove, 0, 0, 11, 11, { 0.83, 0.18, 0.12 })
    ns.Box(b.remove, 2, 5, 7, 1, white, "ARTWORK")
    b.remove:SetFrameLevel(b:GetFrameLevel() + 5)
    b.remove:Hide()
    ns.Hint(b.remove, "从清单移除")
    b.remove:SetScript("OnLeave", function(self)
        ns.Leave()
        if not b:IsMouseOver() then
            self:Hide()
        end
    end)
    b:SetScript("OnEnter", function(self)
        if self.status then
            ns.Tooltip(self, self.bound, self.status)
            if not InCombatLockdown() then
                self.remove:Show()
            end
        end
    end)
    b:SetScript("OnLeave", function(self)
        ns.Leave()
        if not self.remove:IsMouseOver() then
            self.remove:Hide()
        end
    end)
    b:HookScript("PostClick", function(self, mouse)
        if mouse == "RightButton" and ns.Editable() then
            ns.Leave()
            if IsShiftKeyDown and IsShiftKeyDown() then
                ns.Pin(self.id)
                ns.Rebuild(true)
            else
                ns.OpenChoices(self.id)
            end
        end
    end)
    buttons[#buttons + 1] = b
    return b
end

function ns.UpdateItemTimer(b, effect)
    local text = ""
    if effect then
        local left = effect.ends - GetTime()
        if effect.ends == 0 then
            text = "已用"
        elseif left <= 0 then
            b.timer:SetText("")
            return true
        elseif left >= 3600 then
            text = floor(left / 3600 + 0.5) .. "h"
        elseif left >= 60 then
            text = floor(left / 60 + 0.5) .. "m"
        else
            text = tostring(math.ceil(left))
        end
    end
    if b.timer:GetText() ~= text then
        b.timer:SetText(text)
    end
end

-- 安全按钮使用物品后，仅在需要物品目标时才会选取 target-slot。
-- 这里用角色装备栏位，不能用读取临时附魔时的 Enum.WeaponSlot (0/1)。
local mainHand, offHand = INVSLOT_MAINHAND or 16, INVSLOT_OFFHAND or 17
local function bindItem(b, st)
    local enchant = ns.Record(st.actual)[3] == 2
    local main, off
    if enchant and st.count > 0 then
        if GetInventoryItemID("player", mainHand) then main = mainHand end
        if C_PaperDollInfo.OffhandHasWeapon() then off = offHand end
    end
    if b.bound == st.actual and b.mainSlot == main and b.offSlot == off then
        return
    end
    -- 切方案时按钮会复用，普通物品必须清掉之前的装备目标和副手操作。
    local item = "item:" .. st.actual
    local primary = not enchant or main
    b:SetAttribute("type1", primary and "item" or nil)
    b:SetAttribute("item1", primary and item or nil)
    b:SetAttribute("target-slot1", main)
    b:SetAttribute("shift-type1", off and "item" or nil)
    b:SetAttribute("shift-item1", off and item or nil)
    b:SetAttribute("shift-target-slot1", off)
    b.mainSlot, b.offSlot = main, off
    if b.bound ~= st.actual then
        b.bound = st.actual
        b.icon:SetTexture(ns.ItemIcon(b.bound))
    end
    if GameTooltip:IsOwned(b) then
        ns.Tooltip(b, b.bound, st)
    end
end

function ns.Refresh()
    local missing, list = 0, {}
    local locked = InCombatLockdown()
    for _, b in ipairs(buttons) do
        if b.id then
            local st = ns.Status(b.id, locked and b.bound or ns.Carried(b.id, true))
            if not locked then
                bindItem(b, st)
            end
            list[#list + 1] = st
            b.status = st
            if st.needed > 0 then
                missing = missing + 1
            end
            local empty = st.count == 0
            b.icon:SetDesaturated(empty)
            local light = empty and 0.55 or 1
            b.icon:SetVertexColor(light, light, light)
            b.count:SetText(st.count)
            ns.UpdateItemTimer(b, st.active)
            local start, duration, enabled = C_Item.GetItemCooldown(b.bound)
            if not (issecretvalue and (issecretvalue(start) or issecretvalue(duration) or issecretvalue(enabled))) then
                if enabled and start and duration and duration > 1.5 and not empty then
                    b.cd:SetHideCountdownNumbers(st.active ~= nil)
                    b.cd:SetCooldown(start, duration)
                else
                    b.cd:Clear()
                end
            end
        end
    end
    ns.list = list
    summary:SetText(missing)
    summary:SetTextColor(unpack(missing == 0 and teal or gold))
    refreshValue()
    ns.RefreshPicker()
end

function ns.Tick()
    local expired = ns.value.expires and ns.value.expires <= GetTime()
    for _, b in ipairs(buttons) do
        if b.id and b.status and b.status.active and ns.UpdateItemTimer(b, b.status.active) then
            expired = true
        end
    end
    -- 合并同一次扫价的通知，等 Auctionator 写入价格后再读取。
    if expired then
        ns.pricesChanged = nil
        ns.Scan()
        ns.Refresh()
    elseif ns.pricesChanged then
        ns.pricesChanged = nil
        ns.Revalue()
        refreshValue()
        ns.RefreshPicker()
    else
        ns.TickStock()
    end
end

-- 竖排尖括号是完整的字体轮廓。补偿上下字形的基线差，避免切换时跳动。
local function chevron(parent, x, width, height, up, size)
    local offset = floor(size / 6 + 0.5)
    local glyph = ns.Label(parent, x, up and -offset or offset, width, height,
        up and "︿" or "﹀", size, teal, "CENTER")
    glyph:SetShadowColor(0, 0, 0, 0.9)
    glyph:SetShadowOffset(1, -1)
    return glyph
end

local moving, pressX, pressY
local function rememberPress(_, button)
    if button == "LeftButton" and not InCombatLockdown() then
        pressX, pressY = GetCursorPosition()
    end
end

local function startMove()
    if not moving and not InCombatLockdown() then
        ns.Leave()
        -- 快速拖动时，客户端判定拖动的第一帧鼠标可能已经到达终点。
        -- 先补上从按下到触发 OnDragStart 的位移，再交给客户端跟随。
        if pressX then
            local x, y = GetCursorPosition()
            local scale = root:GetEffectiveScale()
            local right = root:GetRight() + (x - pressX) / scale
            local bottom = root:GetBottom() + (y - pressY) / scale
            pressX, pressY = nil, nil
            root:ClearAllPoints()
            root:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", right, bottom)
        end
        root:StartMoving()
        moving = true
    end
end

function ns.StopMove()
    if not moving or InCombatLockdown() then
        return
    end
    moving = nil
    root:StopMovingOrSizing()
    ns.db.x = root:GetRight() * root:GetScale() / UIParent:GetWidth()
    ns.db.y = root:GetBottom() * root:GetScale() / UIParent:GetHeight()
    ns.Position()
end

-- 用客户端的拖动阈值区分拖动和普通点击，不替换物品按钮的安全点击脚本。
function ns.MoveZone(b)
    b:EnableMouse(true)
    b:RegisterForDrag("LeftButton")
    b:HookScript("OnMouseDown", rememberPress)
    b:SetScript("OnDragStart", startMove)
    b:SetScript("OnDragStop", ns.StopMove)
end

-- 两个面板按各自的实际缩放保留一物理像素黑边。
function ns.FitItemIcons(items, scale)
    local _, pixels = GetPhysicalScreenSize()
    local edge = pixels and pixels > 0 and UIParent:GetHeight() / (pixels * scale) or 1
    for _, b in ipairs(items) do
        ns.Place(b.icon, edge, edge, cell - 2 * edge, cell - 2 * edge)
    end
end

function ns.Position()
    if InCombatLockdown() then
        return
    end
    local w, h = UIParent:GetSize()
    local height = titleHeight + body:GetHeight() + root:GetHeight()
    local scale = min(h / 1440 * ns.db.zoom, (h - 12) / height, (w - 12) / panelWidth)
    local x = max(panelWidth * scale + 4, min(w - 4, w * (ns.db.x or 0.794)))
    local y = max(4, min(h - height * scale - 4, h * (ns.db.y or 0.19)))
    root:ClearAllPoints()
    root:SetScale(scale)
    root:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    ns.FitItemIcons(buttons, scale)
    ns.PositionStock()
    if ns.value then
        refreshValue(true)
    end
end

function ns.Zoom(value)
    if ns.Editable() then
        ns.db.zoom = max(0.7, min(2, floor(value * 100 + 0.5) / 100))
        ns.Position()
        zoomText:SetText(floor(ns.db.zoom * 100 + 0.5) .. "%")
    end
end

local function scaleHandle()
    grip = ns.Button(root, 0, 0, 13, 18)
    grip:ClearAllPoints()
    grip:SetPoint("BOTTOMRIGHT")
    grip:SetFrameLevel(root:GetFrameLevel() + 9)
    for n = 1, 2 do
        local t = ns.Box(grip, 12 - n * 5, 15 - n * 2, n * 5, 1, grey, "OVERLAY")
        t:SetRotation(0.78)
    end
    zoomText = ns.Label(root, 144, 62, 72, 23, "", 15, teal, "RIGHT")
    zoomText:ClearAllPoints()
    zoomText:SetPoint("TOPRIGHT", root, "BOTTOMRIGHT", 0, -2)
    zoomText:Hide()
    local last
    grip:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" or not ns.Editable() then
            return
        end
        local x, y = GetCursorPosition()
        local zoom = ns.db.zoom
        self:SetScript("OnUpdate", function()
            if InCombatLockdown() then
                self:SetScript("OnUpdate", nil)
                zoomText:Hide()
                return
            end
            local u, v = GetCursorPosition()
            local delta = floor((u - x + y - v) / 4)
            if last ~= delta then
                last = delta
                ns.Zoom(zoom + delta * 0.01)
                zoomText:Show()
            end
        end)
    end)
    grip:SetScript("OnMouseUp", function(self)
        self:SetScript("OnUpdate", nil)
        zoomText:Hide()
        last = nil
    end)
    ns.Hint(grip, "拖动缩放")
end

local function foldVisual(folded)
    ns.KeepVisible()
    ns.db.folded = folded
    arrow[1]:SetShown(folded)
    arrow[2]:SetShown(not folded)
    grip:SetShown(not folded)
    ns.ClosePicker()
end

function ns.Toggle()
    if InCombatLockdown() then
        print("|cff00e4f4药罐子|r 战斗中请点面板右侧箭头收放。")
        return
    end
    local collapse = root:IsShown() and body:IsShown()
    if not root:IsShown() then
        ns.db.userHidden, ns.forceShow = nil, true
        root:Show()
    end
    body:SetShown(not collapse)
    foldVisual(collapse)
end

local function addHeading(cat)
    local names = { "合剂", "附魔", "药剂", "食物", "战斗用品" }
    local b = ns.Button(body, 0, 0, cell, 18, function()
        if ns.Editable() then
            ns.Leave()
            ns.OpenCatalog(cat)
        end
    end)
    local text = ns.Label(b, 0, 0, cell, 18, names[cat], 10, white, "CENTER", true)
    ns.MoveZone(b)
    text:SetAllPoints()
    ns.Hint(b, "添加" .. ns.categories[cat])
    b:HookScript("OnEnter", function()
        text:SetText(names[cat] .. "|cff32e4e8+|r")
    end)
    b:HookScript("OnLeave", function()
        text:SetText(names[cat])
    end)
    heads[cat] = b
end

local function switchSpec(b)
    if ns.Editable() then
        ns.Leave()
        ns.Select(ns.class, b.route)
        ns.Rebuild()
    end
end

local function makeTitleBar()
    local band = CreateFrame("Frame", nil, body)
    band:SetPoint("BOTTOMLEFT", body, "TOPLEFT")
    band:SetSize(panelWidth, titleHeight)
    ns.MoveZone(band)
    ns.Box(band, 0, 0, panelWidth, titleHeight, dim):SetAllPoints()
    ns.Box(band, inset, titleHeight - 1, gridWidth, 1, line, "ARTWORK")
    ns.Label(band, inset, 0, 38, titleHeight, "药罐子", titleSize, white, "LEFT", true)
    local linkWidth, gearWidth = 52, 20
    local gearX = panelWidth - linkWidth - gearWidth
    ns.Label(band, inset + 40, 0, gearX - inset - 40, titleHeight, "v" .. ns.version, 10, grey, "LEFT", true)
    local gear = ns.Place(CreateFrame("Button", nil, band), gearX, 0, gearWidth, titleHeight)
    gear:SetScript("OnClick", function()
        if ns.Editable() then
            ns.Leave()
            ns.OpenConfig()
        end
    end)
    -- 图形与旁边的文字同高。悬停和选中时只让齿轮变亮，点击范围仍为整格。
    local size = 10
    for _, layer in ipairs({ "ARTWORK", "HIGHLIGHT" }) do
        local icon = gear:CreateTexture(nil, layer)
        ns.Place(icon, (gearWidth - size) / 2, (titleHeight - size) / 2, size, size)
        icon:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Gear.tga")
        if layer == "ARTWORK" then icon:SetVertexColor(unpack(teal)) end
    end
    ns.Hint(gear, "显示设置")
    ns.MoveZone(gear)
    ns.settingsButton = gear
    local about = ns.Button(band, panelWidth - linkWidth, 0, linkWidth, titleHeight, ns.OpenAbout)
    ns.Label(about, 0, 0, linkWidth - inset, titleHeight, "如何使用", 10, teal, "RIGHT", true)
    ns.MoveZone(about)
    ns.titleBar = band
end

local function makeHeader()
    header = ns.Place(CreateFrame("Frame", nil, body), inset, inset, gridWidth, 26)
    ns.MoveZone(header)
    header.class = ns.Button(header, 0, 0, 40, 25, function()
        if ns.Editable() then
            ns.Leave()
            ns.OpenClasses()
        end
    end)
    ns.MoveZone(header.class)
    header.class.icon = ns.Icon(header.class, 0, 0, 25)
    chevron(header.class, 26, 14, 25, false, 12)
    for i = 1, 4 do
        local b = ns.Button(header, 0, 0, 26, 25, switchSpec)
        ns.MoveZone(b)
        b.icon = ns.Icon(b, 0, 0, 25)
        b.mark = ns.Box(b, 0, 24, 25, 1, teal, "OVERLAY")
        specs[i] = b
    end
    local bag = ns.Button(header, gridWidth - 25, 0, 25, 25, function()
        ns.Leave()
        ns.OpenStock()
    end)
    ns.MoveZone(bag)
    bag.icon = ns.Icon(bag, 0, 0, 25)
    bag.icon:SetTexture(C_Item.GetItemIconByID(3914) or 133629)
    summary = ns.Label(bag, -5, 12, 30, 13, "", 11, gold, "RIGHT", true)
    ns.Hint(bag, "备货自检", "点击调整目标，按需取货或生成购物单")
end

local function refreshHeader()
    header.class.icon:SetTexture(ns.class[3])
    ns.Hint(header.class, ns.class[2] .. "  ·  " .. ns.spec[2], "切换职业")
    local four = #ns.class[4] == 4
    for i, b in ipairs(specs) do
        b.route = ns.class[4][i]
        b:SetShown(b.route ~= nil)
        if b.route then
            ns.Place(b, (four and 48 or 61) + (i - 1) * 26, 0)
            b.icon:SetTexture(b.route[5])
            b.mark:SetShown(b.route == ns.spec)
            b.icon:SetAlpha(b.route == ns.spec and 1 or 0.58)
            ns.Hint(b, b.route[2])
        end
    end
end

function ns.BuildPanel()
    if C_AddOns.IsAddOnLoaded("SharedMedia_Rurutia") then
        font = "Interface\\AddOns\\SharedMedia_Rurutia\\Fonts\\Rurutia.ttf"
    end
    root = CreateFrame("Frame", nil, UIParent)
    root:SetSize(panelWidth, footerHeight)
    root:SetFrameStrata("MEDIUM")
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:SetDontSavePosition(true)
    ns.Box(root, 0, 0, panelWidth, footerHeight, dim):SetAllPoints()
    priceBar = ns.Button(root, 0, 0, valueWidth, footerHeight)
    priceBar:ClearAllPoints()
    priceBar:SetPoint("BOTTOMLEFT", inset, 0)
    priceBar.caption = ns.Label(priceBar, 0, 0, valueWidth, 13, valueTitle, 10, white, "LEFT", true)
    priceBar.amount = ns.Label(priceBar, 0, 13, valueWidth, 15, "", 11, white, "LEFT", true)
    priceBar:SetScript("OnEnter", showValue)
    priceBar:SetScript("OnLeave", ns.Leave)
    ns.MoveZone(root)
    ns.MoveZone(priceBar)
    body = CreateFrame("Frame", nil, root)
    ns.MoveZone(body)
    body:SetPoint("BOTTOMLEFT", root, "TOPLEFT")
    body:SetSize(panelWidth, 26)
    ns.Box(body, 0, 0, panelWidth, 26, dim):SetAllPoints()
    ns.body, ns.root = body, root
    makeTitleBar()
    makeHeader()
    for cat = 1, 5 do
        addHeading(cat)
    end
    scaleHandle()
    toggle = ns.Button(root, 0, 0, 21, footerHeight, nil, "SecureHandlerClickTemplate")
    toggle:ClearAllPoints()
    toggle:SetPoint("BOTTOMRIGHT", -13 - inset, 0)
    toggle:RegisterForClicks("LeftButtonUp")
    toggle:SetFrameRef("prep", body)
    toggle:SetAttribute("_onclick", [[
        local prep = self:GetFrameRef("prep")
        if prep:IsShown() then
            prep:Hide()
        else
            prep:Show()
        end
    ]])
    arrow = { chevron(toggle, 0, 21, footerHeight, true, 17), chevron(toggle, 0, 21, footerHeight, false, 17) }
    toggle:HookScript("PostClick", function()
        foldVisual(not body:IsShown())
        ns.Leave()
    end)
    ns.Hint(toggle, "展开 / 收起", "/ygz")
    body:SetShown(not ns.db.folded)
    foldVisual(not body:IsShown())
end

function ns.Rebuild(keepStock)
    if InCombatLockdown() then
        return
    end
    if ns.transfer then ns.StopTransfer("清单已变更") end
    ns.ClosePicker(keepStock)
    refreshHeader()
    local groups = { {}, {}, {}, {}, {} }
    for _, id in ipairs(ns.plan.ids) do
        local data = ns.Record(id)
        if data and id ~= ns.plan.pausedFlask and ns.Eligible(id) then
            ns.LoadUseEffect(id)
            local g = groups[data[3]]
            g[#g + 1] = id
        end
    end
    for _, b in ipairs(buttons) do
        b.id = nil
        b.remove:Hide()
        b:Hide()
    end
    local count = 0
    local function place(id, x, y, footer)
        count = count + 1
        local parent = footer and root or body
        local b = buttons[count] or slot(parent)
        if b:GetParent() ~= parent then
            b:SetParent(parent)
        end
        b.id = id
        ns.Place(b, x + inset, y + inset)
        b:Show()
    end

    -- 各类自上向下排。每类至少一列，余下的列依次分给当前最长的一组。
    local widths = { 1, 1, 1, 1 }
    local hideFlask = ns.levelKeys and #groups[1] == 0 and not ns.plan.pausedFlask
        and not ns.Eligible(13510)
    heads[1]:SetShown(not hideFlask)
    if hideFlask then widths[1] = 0 end
    for _ = hideFlask and 4 or 5, columns do
        local longest = 3
        for cat = 1, 4 do
            if widths[cat] > 0 and #groups[cat] / widths[cat] > #groups[longest] / widths[longest] then
                longest = cat
            end
        end
        widths[longest] = widths[longest] + 1
    end
    local x, rows = 0, 0
    for cat = 1, 4 do
        local width = widths[cat]
        if width > 0 then ns.Place(heads[cat], x + inset, 26 + inset, width * cell, 18) end
        local index = 1
        for col = 1, width do
            local n = math.ceil((#groups[cat] - index + 1) / (width - col + 1))
            rows = max(rows, n)
            for row = 1, n do
                place(groups[cat][index], x + (col - 1) * cell, 44 + (row - 1) * cell)
                index = index + 1
            end
        end
        x = x + width * cell
    end
    local prepHeight = inset + 44 + rows * cell
    -- 展开时，战斗栏上沿的留白也用于居中分类标题。
    ns.Place(heads[5], inset, prepHeight, gridWidth, 18 + inset)
    body:SetHeight(prepHeight + 18)
    root:SetHeight(inset + footerHeight + math.ceil(#groups[5] / columns) * cell)
    for i, id in ipairs(groups[5]) do
        place(id, (i - 1) % columns * cell, floor((i - 1) / columns) * cell, true)
    end
    ns.Position()
    ns.IndexEffects()
    ns.Scan()
    ns.Refresh()
end
