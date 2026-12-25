-- 从工作区根目录单独运行。用最小的控件替身触发插件的实际事件、悬停、输入、移除脚本。
-- 不测试游戏的受保护操作、鼠标命中区域或渲染效果。
local ns, frames = {}, {}
local methods = {}
local defaults = { __index = function(_, key)
    return methods[key] or (key:find("^[A-Z]") and function() end or nil)
end }
function CreateFrame(kind, _, parent)
    local f = setmetatable({ kind = kind, parent = parent, script = {}, visible = true, lines = {} }, defaults)
    frames[#frames + 1] = f
    return f
end
function methods:SetScript(k, v) self.script[k] = v end
function methods:HookScript(k, fn)
    local before = self.script[k]
    self.script[k] = function(...)
        if before then before(...) end
        fn(...)
    end
end
function methods:GetScript(k) return self.script[k] end
function methods:SetSize(w, h) self.w, self.h = w, h end
function methods:SetWidth(w) self.w = w end
function methods:SetHeight(h) self.h = h end
function methods:GetSize() return self.w, self.h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:GetTop()
    if self.top then return self.top end
    if self.point == "BOTTOMLEFT" and self.relative == "TOPLEFT" then
        return self.anchor:GetTop() + self.h
    end
    return 310
end
function methods:SetFont(_, size) self.fontSize = size end
function methods:GetLeft() return self.left or 210 end
function methods:GetRight() return self:GetLeft() + self:GetWidth() end
function methods:GetBottom() return self:GetTop() - self:GetHeight() end
function methods:RegisterForDrag(mouse) self.drag = mouse end
function methods:RegisterForClicks(...) self.clicks = { ... } end
function methods:SetAttribute(k, v) self[k] = v end
function methods:StartMoving() self.moving = true end
function methods:StopMovingOrSizing() self.moving = false end
function methods:SetPoint(point, parent, relative, x, y)
    self.point, self.anchor, self.relative = point, parent, relative
    if point == "TOPLEFT" and type(parent) == "number" then
        self.x, self.y = parent, -relative
    elseif point == "BOTTOMRIGHT" and relative == "BOTTOMLEFT" and parent == UIParent then
        self.rightAnchor, self.bottomAnchor = x, y
    end
end
function methods:SetTexture(id) self.texture = id end
function methods:LockHighlight() self.highlight = true end
function methods:UnlockHighlight() self.highlight = false end
function methods:SetAllPoints() self.all = true end
function methods:SetColorTexture(...) self.color = { ... } end
function methods:SetDesaturated(desaturated) self.desaturated = desaturated end
function methods:SetTextColor(r, g, b) self.r, self.g, self.b = r, g, b end
function methods:EnableMouse(on) self.capturesMouse = on end
function methods:GetParent() return self.parent end
function methods:SetParent(f) self.parent = f end
function methods:SetScale(n) self.scale = n end
function methods:GetScale() return self.scale or 1 end
function methods:GetEffectiveScale() return self:GetScale() * 768 / UIParent:GetHeight() end
function methods:GetFrameLevel() return 0 end
function methods:GetFrameStrata() return self.strata end
function methods:SetFrameStrata(strata) self.strata = strata end
function methods:Show() self.visible = true end
function methods:Hide() self.visible = false end
function methods:SetShown(v) self.visible = v end
function methods:IsShown() return self.visible end
function methods:SetText(v) self.text = tostring(v) end
function methods:GetText() return self.text end
function methods:GetUnboundedStringWidth()
    local ascii, chinese = self.text:gsub("|T.-|t", "##"):gsub("[\224-\239][\128-\191][\128-\191]", "")
    return #ascii * 6 + chinese * 10
end
function methods:SetOwner(f, mode) self.owner, self.lines, self.mode = f, {}, mode end
function methods:IsOwned(f) return self.owner == f end
function methods:AddLine(s) self.lines[#self.lines + 1] = s end
function methods:CreateTexture(_, layer)
    local t = CreateFrame("Texture", nil, self)
    t.layer = layer
    return t
end
function methods:CreateFontString() return CreateFrame("Label", nil, self) end
function methods:SetFocus()
    self.focus = true
    if self.script.OnEditFocusGained then
        self.script.OnEditFocusGained(self)
    end
end
function methods:ClearFocus()
    if not self.focus then return end
    self.focus = nil
    if self.script.OnEditFocusLost then
        self.script.OnEditFocusLost(self)
    end
end
function wipe(t) for k in pairs(t) do t[k] = nil end end
unpack = unpack or table.unpack
UIParent = CreateFrame("Frame")
UIParent:SetSize(2048, 1152)
local screenHeight = 1440
function GetPhysicalScreenSize() return screenHeight * 16 / 9, screenHeight end
local cursorX, cursorY
function GetCursorPosition() return cursorX, cursorY end

-- 插件启动时已选惩戒。用一次拍卖数据变化检查编辑框能否保留尚未提交的内容。
local now, price, effectEnd = 120, 6662, 200
local dbUpdate, tick
GameTooltip = CreateFrame("Tooltip")
SlashCmdList = {}
C_AddOns = {
    IsAddOnLoaded = function() return false end,
    GetAddOnMetadata = function(name, key)
        assert(name == "YaoGuanZi" and key == "Version")
        return "1.2.99"
    end,
}
Enum = { WeaponSlot = { MainHand = 0, OffHand = 1 } }
local mainWeapon, offWeapon = 12345, false
function GetInventoryItemID(unit, slot)
    assert(unit == "player" and slot == 16)
    return mainWeapon
end
C_PaperDollInfo = { OffhandHasWeapon = function() return offWeapon end }
C_Timer = { NewTicker = function(_, cb) tick = cb end, After = function(_, f) f() end }
C_Item = {
    GetItemCount = function() return 0 end,
    GetItemCooldown = function() return 0, 0, true end,
    IsItemDataCachedByID = function() return true end,
    GetWeaponEnchantInfo = function() return {} end,
    GetItemIconByID = function(id) return id end,
}
C_UnitAuras = { GetAuraDataByIndex = function(_, i)
    if i == 1 and effectEnd then return { spellId = 1250920, expirationTime = effectEnd, duration = 100 } end
end }
local combat = false
function InCombatLockdown() return combat end
function UnitClass() return "圣骑士", "PALADIN" end
function GetTime() return now end
local api = {
    RegisterForDBUpdate = function(caller, cb)
        assert(caller == "YaoGuanZi")
        dbUpdate = cb
    end,
    GetAuctionPriceByItemID = function(_, id) return id == 250329 and price or nil end,
    CreateShoppingList = function() end,
    GetShoppingListItems = function() end,
    ConvertToSearchString = function() end,
}
local manager = {
    GetIndexForName = function() end,
    GetUnusedName = function(_, base) return base .. " 2" end,
}
Auctionator = { API = { v1 = api }, Shopping = { ListManager = manager } }
YaoGuanZiDB = {
    plans = { ret = {
        goals = {},
        ids = { 12820, 250329, 3826, 250341, 9264, 13935, 12217, 250943, 13444, 20520, 12662, 9421 },
        battleExpanded = true,
    } },
    last = {}, custom = {}, zoom = 1.5, selected = "ret",
}
for _, file in ipairs({ "Catalog", "Plan", "Levels", "Status", "Transfer", "Panel", "Picker", "Main" }) do
    assert(loadfile("addons/YaoGuanZi/" .. file .. ".lua"))("YaoGuanZi", ns)
end
local events = frames[#frames]
events.script.OnEvent(events, "ADDON_LOADED", "YaoGuanZi")
events.script.OnEvent(events, "PLAYER_LOGIN")
assert(tick and dbUpdate)
ns.OpenStock()
local function matching(fn)
    for _, f in ipairs(frames) do
        if fn(f) then return f end
    end
    error("test widget not found")
end

-- 同名清单会另起名字，悬停提示应与实际使用的名称一致。
local shop = matching(function(f) return f.text == "生成购物单" end).parent
local heading = matching(function(f) return f.text == "备货自检" end)
local parent = heading.parent
local stock = shop.parent
local summary = matching(function(f) return f.parent and f.parent.icon and f.text == "10" end)
local footer = matching(function(f) return f.text == "当前身上消耗品价值" end).parent
assert(footer.amount.text == ns.Coins(6662) and footer.amount.y == 0)
assert(footer.amount.x >= footer.caption.w and footer.amount.x + footer.amount.w <= footer.w)
footer.script.OnEnter(footer)
assert(GameTooltip.text == "当前身上消耗品价值")
footer.script.OnLeave(footer)
local function itemButton(id)
    return matching(function(f) return f.id == id and f.remove and f:IsShown() end)
end
local active = itemButton(250329)
assert(active.icon.desaturated and active.count.text == "0")
assert(active.timer.text == "1m" and active.timer.g == 1 and active.timer.r == 0)
assert(itemButton(20520).timer.text == "" and itemButton(20520).icon.texture == 20520)
local function stockRow(id)
    return matching(function(f) return f:IsShown() and f.st and f.st.id == id end)
end
assert(parent:IsShown() and stock.total.text == "待补 10 项" and not stockRow(12820).bank:IsShown())
local title = matching(function(f) return f.text == "药罐子" end)
local rowsTop = title.h + 19
assert(parent.anchor == ns.titleBar, "备货自检上沿应贴齐主标题栏")
assert(heading.h == title.h and heading.fontSize == title.fontSize and heading.x == title.x)
assert(shop.y == 0 and shop.h == title.h and stock.all.mark.y == title.h - 1)
assert(not stock.script.OnMouseWheel and parent:GetHeight() == rowsTop + 5 * ns.cell + 21 and parent:GetWidth() == 462)
assert(stock.amount.text == ns.Coins(2 * price) .. "  + ?" and stock.unpriced == 9)
local function checkRows(expected)
    local count, used = 0, {}
    for _, f in ipairs(frames) do
        if f.st and f:IsShown() then
            assert(f.st.id ~= 12662 and f.st.id ~= 9421)
            local key = f.x .. "/" .. f.y
            assert(not used[key] and f.x >= ns.inset and f.x + f.w <= parent.w - ns.inset)
            assert(f.y >= rowsTop and f.y + f.h <= stock.estimate.y)
            assert(f.price.x + f.price.w <= f.minus.x and f.need.x + f.need.w <= f.w)
            assert(f.plus.x >= f.goal.x + f.goal.w and f.plus.x + f.plus.w <= f.need.x)
            assert(f.take.x == f.need.x and f.take:GetUnboundedStringWidth() <= f.take.w and f.need:GetUnboundedStringWidth() <= f.need.w)
            assert(f.take.text == "" or f.need.text == "" or f.take.y + f.take.h <= f.need.y)
            assert(f.h == active.h and not f.icon.desaturated and f.count.text == tostring(f.st.total))
            used[key] = true
            count = count + 1
        end
    end
    assert(count == (expected or 10))
    assert(parent.anchor == ns.titleBar and parent.h * parent:GetScale() <= ns.titleBar:GetTop() * ns.root:GetScale())
    assert(parent.h * parent:GetScale() <= UIParent.h and parent.w * parent:GetScale() <= UIParent.w)
end
checkRows()
local topRow, nextRow, other = stockRow(12820), stockRow(250329), stockRow(13935)
assert(topRow.y == other.y and topRow.x + topRow.w < other.x and topRow.y + topRow.h == nextRow.y)
assert(nextRow.icon.w == active.icon.w and nextRow.timer.text == active.timer.text)
stock.all.script.OnClick(stock.all)
checkRows()
assert(matching(function(f) return f.id == 9421 and f.remove end):IsShown())
assert(matching(function(f) return f.id == 12662 and f.remove end):IsShown())
local bank = matching(function(f) return f.text == "银行未同步" end).parent
assert(select(2, ns.Purchases()):find("未同步"))
bank.script.OnClick(bank)
shop.script.OnClick(shop, "RightButton")
local copy = matching(function(f) return f.kind == "EditBox" and f.focus end)
assert(copy.text:find("黑暗符文") and not copy.text:find("恶魔符文") and not copy.text:find("治疗石"))
copy:ClearFocus()
bank.script.OnClick(bank)
local function send(event) events.script.OnEvent(events, event) end
assert(ns.db.bank and not ns.db.bankCounts)
send("BANKFRAME_OPENED")
assert(stockRow(12820).bank:IsShown() and stockRow(12820).bank.text == "0" and parent.w == 526)
assert(bank.text.text == "已计入银行")
checkRows()
send("BANKFRAME_CLOSED")
assert(stockRow(12820).bank:IsShown() and parent.w == 526 and bank.text.text == "含银行记录")
shop.script.OnEnter(shop)
local info = table.concat(GameTooltip.lines)
assert(info:find("左键") and info:find("右键") and info:find("Ctrl+C", 1, true) and info:find("圣骑士 惩戒 2"))
assert(GameTooltip.anchor == shop and GameTooltip.point == "BOTTOMRIGHT" and GameTooltip.relative == "TOPRIGHT")
-- 窗口靠近屏幕顶部时，购物提示移到较宽的一侧，避开筛选和数量列。
parent.top = UIParent:GetHeight() / parent:GetScale() - 20
shop.script.OnEnter(shop)
assert(GameTooltip.anchor == parent and GameTooltip.point == "TOPLEFT" and GameTooltip.relative == "TOPRIGHT")
parent.left = UIParent:GetWidth() / parent:GetScale() - parent:GetWidth()
shop.script.OnEnter(shop)
assert(GameTooltip.anchor == parent and GameTooltip.point == "TOPRIGHT" and GameTooltip.relative == "TOPLEFT")
parent.top, parent.left = nil, nil
ns.Add(13455)
ns.Rebuild(true)
checkRows(11)
assert(stock.total.text == "待补 11 项" and summary.text == "11")
local row = stockRow(250329)
assert(ns.value.total == 6662 and row.price.text == ns.Coins(6662):gsub(":12:12:", ":10:10:"))
local edit = stockRow(13455).goal
edit:SetFocus()
edit:SetText("12")
dbUpdate()
dbUpdate()
price = 6663
now = 121
tick()
assert(edit:GetText() == "12" and ns.value.total == 6663 and row.price.text == ns.Price(250329, true))
assert(footer.amount.text == ns.Coins(6663) and not ns.pricesChanged)
tick()
assert(row.timer.text == "1m")
row.hover.script.OnEnter(row.hover)
assert(table.concat(GameTooltip.lines):find("1:19"))
row.hover.script.OnLeave(row.hover)
edit.script.OnEnterPressed(edit)
assert(ns.Goal(13455) == 12 and stockRow(13455).need.text == "买 12")

-- 主面板移除物品后，自检仍然可见，且待补数和余下的行同步更新。
local slot = matching(function(f) return f.id == 13455 and f.remove end)
slot.remove.script.OnClick(slot.remove)
assert(not ns.Selected(13455) and parent:IsShown() and stock.total.text == "待补 10 项" and summary.text == "10")
assert(stockRow(20520).name.text == "黑暗符文")
checkRows()
price = 16702460
dbUpdate()
tick()
assert(footer.amount.text == ns.Coins(price) and footer.amount.w == footer.w and footer.amount.y > 0)
price = 6663
dbUpdate()
tick()
assert(footer.amount.y == 0)

-- 还原当前角色的十九件物品。四组向下排列，六件战斗用品在同一行。
ns.plan.ids = {
    13512, 13452, 9206, 12820, 250329, 3826, 250341, 13454, 21546, 13935,
    12217, 250937, 250943, 13444, 20520, 12662, 9421, 3824, 9264,
}
C_Item.GetItemCount = function(id) return id == 250937 and 36 or 0 end
ns.Rebuild(true)
assert(#ns.list == 19 and ns.body.capturesMouse and ns.root.capturesMouse and footer.capturesMouse)
checkRows(17)
assert(parent.h == rowsTop + 9 * ns.cell + 21 and stockRow(20520).name.text == "黑暗符文")
assert(stockRow(250937).count.text == "36" and stockRow(250937).need.text == "")
-- 标题栏和主体一起收起，战斗栏与估值保持底色。
local function backdrop(frame)
    return matching(function(f)
        local c = f.color
        return f.parent == frame and f.kind == "Texture" and f.all and c
            and c[1] == ns.dim[1] and c[2] == ns.dim[2] and c[3] == ns.dim[3] and c[4] == ns.dim[4]
    end)
end
local prepBackground, battleBackground = backdrop(ns.body), backdrop(ns.root)
local band = matching(function(f) return f.text == "药罐子" end).parent
local aboutButton = matching(function(f) return f.text == "如何使用" end).parent
assert(band.parent == ns.body and band.anchor == ns.body and band.relative == "TOPLEFT" and backdrop(band))
assert(matching(function(f) return f.text == "v1.2.99" end).parent == band)
assert(aboutButton.parent == band and aboutButton.x + aboutButton.w == ns.root.w)
local normalPrint, infoPrefix = print
function GetBuildInfo() return "1.60.1", "71346", "", 16001 end
print = function(prefix) infoPrefix = prefix end
SlashCmdList.YAOGUANZI("info")
print = normalPrint
assert(infoPrefix:find("药罐子 1.2.99", 1, true))
local first = itemButton(250937)
assert(first.count.text == "36" and not first.icon.desaturated)
local inset = first.x
assert(inset > 0 and first.y == inset)
for i, id in ipairs({ 250937, 250943, 13444, 20520, 12662, 9421 }) do
    local b = itemButton(id)
    assert(b.parent == ns.root and b.x == inset + (i - 1) * b.w and b.y == inset)
end
assert(first.w * 6 + 2 * inset == ns.root.w and ns.root.h == inset + first.h + footer.h)
local top = itemButton(13452)
assert(itemButton(9206).y == top.y + top.h and itemButton(9206).x == top.x)
assert(itemButton(250329).x == top.x + top.w and itemButton(250329).y == top.y)
local category = matching(function(f) return f.text == "药剂" and f.parent.parent == ns.body end)
-- 主面板和自检都能拖动，保留安全按钮的左键使用绑定。
for _, source in ipairs({ ns.root, ns.body, band, aboutButton, footer, first, category.parent, summary.parent, stock, stockRow(12820).hover }) do
    assert(source.capturesMouse and source.drag == "LeftButton")
    -- 实机快速拖动：按下后同一帧到达终点，原生 StartMoving 没有后续位移。
    local root = ns.root
    local right, bottom, scale = root:GetRight(), root:GetBottom(), root:GetEffectiveScale()
    cursorX, cursorY = 43, 340
    source.script.OnMouseDown(source, "LeftButton")
    assert(not root.moving)
    cursorX, cursorY = 129, 458
    source.script.OnDragStart(source, "LeftButton")
    assert(ns.root.moving)
    assert(math.abs((root.rightAnchor - right) * scale - 86) < 0.001)
    assert(math.abs((root.bottomAnchor - bottom) * scale - 118) < 0.001)
    root.left, root.top = root.rightAnchor - root.w, root.bottomAnchor + root.h
    source.script.OnDragStop(source)
    assert(not ns.root.moving and ns.db.x and ns.db.y and parent:IsShown())
    assert(math.abs(ns.db.x * UIParent.w - root:GetRight() * root:GetScale()) < 0.001)
    assert(math.abs(ns.db.y * UIParent.h - root:GetBottom() * root:GetScale()) < 0.001)
    root.left, root.top = nil, nil
end
assert(first.type1 == "item" and first.item1 == "item:250937" and first.clicks[1] == "LeftButtonUp")
assert(not first.script.OnClick and not first.remove.drag and not stockRow(12820).goal.drag)
combat = true
first.script.OnMouseDown(first, "LeftButton")
first.script.OnDragStart(first)
first.script.OnDragStop(first)
assert(not ns.root.moving)
combat = false
category.parent.script.OnEnter(category.parent)
assert(category.text:find("+", 1, true) and GameTooltip.text == "添加药剂")
category.parent.script.OnLeave(category.parent)
assert(category.text == "药剂")
local up = matching(function(f) return f.text == "︿" end)
local down = matching(function(f) return f.text == "﹀" and f.parent == up.parent end)
assert(not up:IsShown() and down:IsShown())
-- 模拟按钮的受保护部分已切换可见性，再检查 PostClick 是否跟随更新方向。
ns.body:Hide()
up.parent.script.PostClick(up.parent)
assert(up:IsShown() and not down:IsShown() and ns.db.folded)
ns.body:Show()
up.parent.script.PostClick(up.parent)
assert(not up:IsShown() and down:IsShown() and not ns.db.folded)
ns.Toggle()
assert(up:IsShown() and not down:IsShown() and ns.db.folded and not ns.body:IsShown())
assert(not prepBackground.parent:IsShown() and battleBackground.parent:IsShown())
assert(first:IsShown() and footer:IsShown() and first.parent:IsShown())
ns.Toggle()
assert(ns.body:IsShown() and not ns.db.folded)
assert(prepBackground.parent:IsShown() and battleBackground.parent:IsShown())
for _, height in ipairs({ 1440, 2160 }) do
    screenHeight = height
    for _, zoom in ipairs({ 0.7, 1, 1.5, 2 }) do
        ns.Zoom(zoom)
        local px = ns.root:GetScale() * screenHeight / UIParent:GetHeight()
        assert(math.abs(first.icon.x * px - 1) < 0.001)
        assert(math.abs((first.w - first.icon.w) * px - 2) < 0.001)
        assert(footer.amount.x + footer.amount.w <= footer.w)
    end
end
local clock = itemButton(250329).timer
now = 141
tick()
assert(clock.text == "59")
effectEnd = now + 120
ns.Scan()
ns.Refresh()
assert(clock.text == "2m")
effectEnd = now + 3600
ns.Scan()
ns.Refresh()
assert(clock.text == "1h")
now, effectEnd = now + 3601, nil
tick()
assert(clock.text == "" and ns.value.total == 0)

-- 以惩戒截图中的十项缺口核对单价、总价、计入银行和清单筛选。
local bags = { [13512]=2, [3824]=1, [13452]=3, [9206]=6, [13454]=2, [21546]=3, [250937]=36 }
local quotes = {
    [12820]=4093, [250329]=6639, [3826]=570, [250341]=12040, [9264]=10288,
    [13935]=433, [12217]=2100, [250943]=12793, [13444]=12596, [20520]=10100,
}
api.GetAuctionPriceByItemID = function(_, id) return quotes[id] end
C_Item.GetItemCount = function(id, bank)
    return (bags[id] or 0) + (bank and id == 12820 and 2 or 0)
end
UIParent:SetSize(3072, 1728)
screenHeight = 2160
ns.Zoom(1.5)
ns.SetGoal(12820, 5)
ns.Rebuild()
ns.OpenStock()
local filter = matching(function(f) return f.text == "仅待补" end).parent
filter.script.OnClick(filter)
checkRows(10)
assert(stock.amount.text == ns.Coins(239750) and stock.unpriced == 0)
assert(parent.h + ns.cell == band.h + ns.body.h + ns.root.h and parent:GetScale() == ns.root:GetScale())
assert(stockRow(12820).y + ns.cell == band.h + itemButton(13512).y and stockRow(13935).y == stockRow(12820).y)
assert(stockRow(12820).icon.texture == 12820 and stockRow(12820).count.text == "0")
stock.all.script.OnClick(stock.all)
checkRows(17)
assert(stock.amount.text == ns.Coins(239750) and stock.unpriced == 0)
for _, height in ipairs({ 1440, 2160 }) do
    screenHeight = height
    for _, zoom in ipairs({ 0.7, 1, 1.5, 2 }) do
        ns.Zoom(zoom)
        checkRows(17)
        local px = parent:GetScale() * screenHeight / UIParent:GetHeight()
        assert(math.abs(stockRow(12820).icon.x * px - 1) < 0.001)
    end
end
filter.script.OnClick(filter)
local fire = stockRow(12820)
fire.minus.script.OnClick(fire.minus)
assert(stock.amount.text == ns.Coins(239750 - 4093))
fire.plus.script.OnClick(fire.plus)
assert(stock.amount.text == ns.Coins(239750))
send("BANKFRAME_OPENED")
assert(stockRow(12820).bank.text == "2" and stockRow(12820).need.text == "买 3")
assert(stockRow(12820).take.text == "取 2" and stock.total.text == "待补 10 项")
checkRows(10)
assert(stock.amount.text == ns.Coins(239750 - 2 * 4093))
shop.script.OnClick(shop, "RightButton")
assert(copy.text:find("冬泉火酒 ×3") and copy.text:find("黑暗符文 ×3"))
copy:ClearFocus()
send("BANKFRAME_CLOSED")
assert(stock.amount.text == ns.Coins(239750 - 2 * 4093))
bank.script.OnClick(bank)
assert(bank.text.text == "仅算背包" and stockRow(12820).need.text == "买 5" and stockRow(12820).take.text == "")
assert(stock.amount.text == ns.Coins(239750))
quotes[12820] = nil
dbUpdate()
tick()
assert(stock.amount.text == ns.Coins(239750 - 5 * 4093) .. "  + ?")
stock.estimate.script.OnEnter(stock.estimate)
assert(table.concat(GameTooltip.lines):find("1 项暂无报价"))
stock.estimate.script.OnLeave(stock.estimate)
quotes[12820] = 4093
fire.goal:SetFocus()
fire.goal:SetText("0")
fire.goal.script.OnEnterPressed(fire.goal)
assert(ns.Goal(12820) == 0 and stock.amount.text == ns.Coins(239750 - 5 * 4093))
checkRows(9)
for _, id in ipairs(ns.plan.ids) do ns.SetGoal(id, 0) end
ns.Refresh()
checkRows(0)
assert(stock.empty:IsShown() and stock.total.text == "已备齐" and stock.amount.text == ns.Coins(0))

-- 长清单不丢行，左右换边时仍在屏幕内。测试后恢复当前角色方案。
local saved = ns.plan
ns.plan = { ids = {}, goals = {} }
for id in pairs(ns.items) do
    if ns.CanBuy(id) then
        ns.plan.ids[#ns.plan.ids + 1] = id
    end
end
ns.Rebuild(true)
stock.all.script.OnClick(stock.all)
checkRows(#ns.plan.ids)
assert(#ns.plan.ids > 40 and parent.w > 526)
ns.root.left = UIParent.w / ns.root:GetScale() - ns.root.w - 4
ns.Position()
assert(parent.point == "TOPRIGHT")
checkRows(#ns.plan.ids)
ns.root.left = nil
ns.plan = saved
ns.Rebuild(true)
checkRows(17)
ns.OpenClasses()
assert(heading.text == "职业" and not stock:IsShown())
ns.OpenStock()
assert(heading.text == "备货自检" and stock:IsShown())
checkRows(17)

Auctionator = nil
shop.script.OnEnter(shop)
info = table.concat(GameTooltip.lines)
assert(info:find("未就绪") and info:find("Ctrl+C", 1, true))

-- 说明与其他侧窗互斥。切换、收放、贴边换侧和顶部边界不依赖拍卖插件。
local about = matching(function(f) return f.text == "收放" end).parent
local close = matching(function(f) return f.text == "×" and f.parent.parent == parent end).parent
local function clickAbout() aboutButton.script.OnClick(aboutButton) end
ns.root.left = 4
clickAbout()
assert(parent:IsShown() and heading.text == "如何使用" and about:IsShown() and not stock:IsShown())
assert(parent.anchor == band and parent.point == "TOPLEFT")
for _, f in ipairs(frames) do
    if f.kind == "Label" and f.parent == about then
        assert(f.x + f.w <= parent.w and f.y + f.h <= parent.h and f:GetUnboundedStringWidth() <= f.w)
    end
end
ns.db.y = 1
ns.root.left = UIParent.w / ns.root:GetScale() - ns.root.w - 4
ns.Position()
assert(parent.anchor == band and parent.point == "TOPRIGHT")
local h = ns.root.bottomAnchor + ns.root.h + ns.body.h + band.h
assert(math.abs(h * ns.root:GetScale() - UIParent.h + 4) < 0.001)
clickAbout()
assert(not parent:IsShown())
clickAbout()
close.script.OnClick(close)
assert(not parent:IsShown())
clickAbout()
ns.OpenClasses()
assert(not about:IsShown() and heading.text == "职业" and parent.anchor == band)
clickAbout()
ns.OpenStock()
assert(not about:IsShown() and stock:IsShown() and heading.text == "备货自检")
checkRows(17)
clickAbout()
ns.Toggle()
assert(not parent:IsShown() and not band.parent:IsShown() and ns.root:IsShown())
ns.Toggle()
assert(not parent:IsShown() and band.parent:IsShown())
clickAbout()
ns.body:Hide()
up.parent.script.PostClick(up.parent)
assert(not parent:IsShown() and ns.db.folded and ns.root:IsShown())
ns.Toggle()
assert(not parent:IsShown() and not ns.db.folded)

-- 两张惩戒截图。背包缺口始终包含银行可取的三项，预计金额与清单只算需买的部分。
Auctionator = { API = { v1 = api }, Shopping = { ListManager = manager } }
ns.plan = {
    ids = { 13512, 3824, 13452, 9206, 12820, 250329, 3826, 250341, 13454, 21546, 9264, 13933, 12217, 250937, 10646, 18641 },
    goals = {},
}
for _, id in ipairs(ns.plan.ids) do ns.SetGoal(id, 5) end
ns.SetGoal(9264, 2)
ns.SetGoal(13933, 0)
ns.SetGoal(12217, 0)
bags[13933] = 22
quotes = {
    [13512]=255000, [3824]=6886, [13452]=5010, [12820]=4267, [250329]=8709, [3826]=554,
    [250341]=15463, [13454]=15322, [21546]=9989, [9264]=10498, [10646]=3899, [18641]=2965,
}
local storage = { [10646]=5, [18641]=75, [12820]=26, [12217]=50 }
C_Item.GetItemCount = function(id, includeBank)
    assert(not includeBank or ns.atBank, "银行关闭后只能用记录")
    return (bags[id] or 0) + (includeBank and storage[id] or 0)
end
ns.db.bank, ns.db.bankCounts = true, nil
ns.root.left, ns.db.y = 4, 0.19
ns.Zoom(1.5)
ns.Rebuild()
ns.OpenStock()
filter.script.OnClick(filter)
checkRows(12)
assert(parent.h == band.h + ns.body.h + ns.root.h and parent:GetScale() == ns.root:GetScale())
assert(stock.amount.text == ns.Coins(1068789) and stockRow(18641).need.text == "买 5")
quotes[13452], quotes[250329], quotes[3826], quotes[250341], quotes[21546] = 5799, 8407, 550, 15063, 9499
send("BANKFRAME_OPENED")
checkRows(12)
assert(stock.amount.text == ns.Coins(1010202) and stock.withdrawals == 3 and stock.purchases == 9)
assert(summary.text == "12" and stock.total.text == "待补 12 项")
for _, id in ipairs({ 12820, 10646, 18641 }) do
    local r = stockRow(id)
    assert(r.bank.text == tostring(storage[id]) and r.take.text == "取 5" and r.need.text == "")
    assert(r.count.text == "0" and itemButton(id).icon.desaturated)
end
shop.script.OnClick(shop, "RightButton")
assert(copy.text:find("猫鼬药剂 ×2") and not copy.text:find("炸弹") and not copy.text:find("炸药") and not copy.text:find("火酒"))
copy:ClearFocus()
storage[18641] = 2
send("PLAYERBANKSLOTS_CHANGED")
assert(stockRow(18641).take.text == "取 2" and stockRow(18641).need.text == "买 3")
assert(stockRow(18641).action.h == stockRow(18641).take.h and stockRow(18641).action.h < ns.cell)
assert(stock.amount.text == ns.Coins(1010202 + 3 * 2965) and summary.text == "12")
checkRows(12)
do
    local ready = ns.BankReady
    ns.BankReady = function() return true end
    ns.bankMessage = "非本职业，再点确认"
    ns.RefreshPicker()
    assert(stock.message:IsShown() and stock.withdraw:IsShown() and stock.deposit:IsShown())
    assert(stock.message.x + stock.message.w <= stock.withdraw.x)
    local target = stockRow(18641).action
    target.script.OnEnter(target)
    assert(GameTooltip:IsShown() and GameTooltip.text=="致密炸弹")
    ns.BankReady, ns.bankMessage = ready, nil
end
bags[18641], storage[18641] = 2, 0
send("BAG_UPDATE_DELAYED")
assert(not GameTooltip:IsShown(), "已取出后不能继续显示点击取一笔")
send("BANKFRAME_CLOSED")
assert(stockRow(18641).take.text == "" and stockRow(18641).need.text == "买 3")
assert(stockRow(10646).take.text == "取 5" and bank.text.text == "含银行记录")
bags[18641] = 5
send("BAG_UPDATE_DELAYED")
checkRows(11)
assert(stock.amount.text == ns.Coins(1010202) and summary.text == "11")
-- 贴近屏幕底部时自检保持顶边对齐，长清单仍然只有一页。
band.top = band.h + ns.body.h + ns.root.h + 4 / ns.root:GetScale()
stock.all.script.OnClick(stock.all)
checkRows(16)
assert(parent.anchor == band and parent.point == "TOPLEFT")
-- 附魔只绑定已装备的武器。盾牌、非武器副手和空栏都不能触发副手动作。
ns.ClosePicker()
ns.plan = { ids = { 3824, 13444 }, goals = {} }
ns.Rebuild()
local oil = itemButton(3824)
assert(oil.type1 == "item" and oil.item1 == "item:3824" and oil["target-slot1"] == 16)
assert(not oil["shift-type1"] and not oil["shift-item1"] and not oil["shift-target-slot1"])
assert(not oil.type2 and not oil["target-slot2"] and not oil.script.OnClick)
oil.script.OnEnter(oil)
local hint = table.concat(GameTooltip.lines)
assert(hint:find("主手") and not hint:find("副手") and hint:find("右键"))
oil.script.OnLeave(oil)
oil.script.PostClick(oil, "RightButton")
assert(parent:IsShown() and heading.text == "武器附魔")
ns.ClosePicker()
bags[3824] = 0
send("BAG_UPDATE_DELAYED")
assert(not oil.type1 and not oil["target-slot1"])
bags[3824] = 1
send("BAG_UPDATE_DELAYED")
assert(oil.item1 == "item:3824" and oil["target-slot1"] == 16)
offWeapon = true
send("PLAYER_EQUIPMENT_CHANGED")
assert(oil["shift-type1"] == "item" and oil["shift-item1"] == oil.item1 and oil["shift-target-slot1"] == 17)
oil.script.OnEnter(oil)
hint = table.concat(GameTooltip.lines)
assert(hint:find("主手") and hint:find("Shift") and hint:find("副手"))
oil.script.OnLeave(oil)
mainWeapon, offWeapon = nil, false
send("PLAYER_EQUIPMENT_CHANGED")
assert(not oil.type1 and not oil.item1 and not oil["target-slot1"])
assert(not oil["shift-type1"] and not oil["shift-item1"] and not oil["shift-target-slot1"])

-- 同一按钮先后绑定变体、毒药和普通药水。战斗中禁止改写受保护属性。
mainWeapon, offWeapon = 12345, true
bags[287980], bags[8928], bags[6947] = 1, 1, 2
ns.plan.ids = { 18262 }
ns.Rebuild()
assert(itemButton(18262) == oil and oil.item1 == "item:287980" and oil["shift-item1"] == oil.item1)
ns.plan.ids = { 6947 }
ns.Rebuild()
assert(oil.item1 == "item:8928" and oil["shift-item1"] == oil.item1 and oil["target-slot1"] == 16)
combat = true
local setAttribute = methods.SetAttribute
function methods:SetAttribute() error("战斗中改写了安全按钮") end
bags[8928], offWeapon = 0, false
send("BAG_UPDATE_DELAYED")
send("PLAYER_EQUIPMENT_CHANGED")
assert(oil.item1 == "item:8928" and oil["shift-target-slot1"] == 17)
methods.SetAttribute, combat = setAttribute, false
send("PLAYER_REGEN_ENABLED")
assert(oil.item1 == "item:6947" and oil["target-slot1"] == 16 and not oil["shift-item1"])
offWeapon = true
send("PLAYER_EQUIPMENT_CHANGED")
assert(oil["shift-target-slot1"] == 17)
ns.plan.ids = { 13444 }
ns.Rebuild()
assert(itemButton(13444) == oil and oil.type1 == "item" and oil.item1 == "item:13444")
assert(not oil["target-slot1"] and not oil["shift-type1"] and not oil["shift-item1"] and not oil["shift-target-slot1"])
-- 实机 30 级增强萨满。背包里三种已备足的药剂不应出现在仅待补里。
local level = 30
function UnitLevel() return level end
function GetMaxPlayerLevel() return 60 end
function UnitClass() return "萨满祭司", "SHAMAN" end
ns.db.selected, ns.db.plans, ns.db.bankCounts = nil, {}, nil
bags,storage = {[8949]=6,[3391]=6,[250340]=6},{}
ns.LoadSelection("SHAMAN",2)
ns.Rebuild()
assert(#ns.list==10 and summary.text=="7" and itemButton(8949).item1=="item:8949")
do
    ns.OpenCatalog(5)
    local input = matching(function(f) return f.kind=="EditBox" and f.script.OnReceiveDrag end)
    input:SetText("10646")
    input.script.OnEnterPressed(input)
    local warning = matching(function(f) return f.text=="需要工程学 205" end)
    input:SetText("13444")
    input.script.OnTextChanged(input)
    assert(warning.text=="")
    input.script.OnEnterPressed(input)
    assert(warning.text=="需要 49 级" and not ns.Selected(13444) and not ns.Selected(10646))
    ns.ClosePicker()
end
ns.OpenStock()
stock.all.script.OnClick(stock.all)
checkRows(10)
assert(stock.profile.text:find("增强") and stock.profile.text:find("30级"))
assert(stockRow(8949).count.text=="6" and stockRow(8949).need.text=="")
filter.script.OnClick(filter)
checkRows(7)
assert(stockRow(3827).need.text=="买 5" and select(2,ns.Purchases()):find("未同步"))
bags[2455], bags[3385], bags[6149] = 6, 3, 4
send("BAG_UPDATE_DELAYED")
assert(itemButton(3827).item1 == "item:3385" and stockRow(3827).need.text == "买 5")
bags[2455], bags[3385], bags[6149] = nil, nil, nil
send("BAG_UPDATE_DELAYED")
assert(itemButton(3827).item1 == "item:3827")
ns.SetGoal(3827,9)
level=31
send("PLAYER_LEVEL_UP")
assert(stockRow(6149).need.text=="买 9" and stock.profile.text:find("31级"))
ns.ClosePicker()
ns.Add(12662)
ns.Rebuild()
ns.OpenStock()
stock.all.script.OnClick(stock.all)
assert(stock.manage:IsShown())
stock.manage.script.OnClick(stock.manage)
assert(stockRow(12662).goal.text=="0")
ns.SetGoal(12662,3)
ns.Refresh()
assert(stockRow(12662).need.text=="缺 3" and summary.text=="8")
ns.ClosePicker()
local folded=ns.db.folded
-- 主标题不增高。设置单击直达，名称和每个选项都能悬停，不改变开关。
do
    local gear = matching(function(f) return f.parent == band and f.kind == "Button" and f ~= aboutButton end)
    local version = matching(function(f) return f.text == "v1.2.99" end)
    assert(gear.drag == "LeftButton" and gear.h == band.h and gear.w >= 18)
    assert(gear.x >= version.x + version.w and gear.x + gear.w <= aboutButton.x)
    assert(version.w >= #("v1.4.0-local") * 6)
    -- 常态和悬停只绘制同一枚透明齿轮，不给整个点击区填色。
    for _, layer in ipairs({"ARTWORK", "HIGHLIGHT"}) do
        local icon = matching(function(f) return f.parent == gear and f.layer == layer end)
        assert(icon.texture == "Interface\\AddOns\\YaoGuanZi\\Gear.tga" and not icon.color)
        assert(icon.w == 10 and icon.h == 10)
        assert(icon.x * 2 + icon.w == gear.w and icon.y * 2 + icon.h == gear.h)
    end
    local function hover(f, needle)
        f.script.OnEnter(f)
        assert(GameTooltip:IsShown() and GameTooltip:IsOwned(f))
        assert((GameTooltip.text .. table.concat(GameTooltip.lines)):find(needle,1,true),needle)
        f.script.OnLeave(f)
        assert(not GameTooltip:IsShown())
    end
    hover(gear, "显示设置")
    gear.script.OnClick(gear)
    assert(ns.configOpen and parent:IsShown() and gear.highlight and heading.text == "显示设置")
    local bankLabel=matching(function(f) return f.text=="银行临时显示" end).parent
    local auctionLabel=matching(function(f) return f.text=="拍卖行临时显示" end).parent
    local config=bankLabel.parent
    local function option(y, text)
        return matching(function(f) return f.parent==config and f.kind=="Button" and f.y==y
            and f.text and f.text.text==text end)
    end
    hover(bankLabel, "常显")
    hover(auctionLabel, "常显")
    local originalBank=ns.db.bank
    for _, name in ipairs({"开","关"}) do
        hover(option(138,name), "库存统计")
        hover(option(170,name), "购物单")
    end
    assert(not ns.db.showBank and not ns.db.showAuction and ns.db.bank==originalBank)
    hover(option(42,"仅团本"),"团队副本")
    hover(option(74,"仅满级"),"跟随账号")
    hover(option(106,"跟随账号"),"当前角色")
    hover(option(202,"+"),"5%")
    gear.script.OnClick(gear)
    assert(not ns.configOpen and not parent:IsShown() and not gear.highlight)
    clickAbout()
    gear.script.OnClick(gear)
    assert(ns.configOpen and not about:IsShown())
    ns.db.scene = "manual"
    hover(auctionLabel, "手动")
    local on=option(170,"开")
    on.script.OnClick(on)
    assert(ns.db.showAuction and not ns.root:IsShown())
    send("AUCTION_HOUSE_SHOW")
    assert(ns.root:IsShown() and ns.db.folded==folded)
    send("AUCTION_HOUSE_CLOSED")
    assert(not ns.root:IsShown() and ns.db.folded==folded)
    ns.db.scene,ns.db.showAuction,ns.db.maxOnly = "always",nil,true
    hover(bankLabel, "仅满级")
    ns.db.maxOnly = nil
    ns.Visibility()
    ns.ClosePicker()
    assert(not gear.highlight)
    combat = true
    gear.script.OnClick(gear)
    assert(not ns.configOpen and not parent:IsShown())
    combat = false
end
SlashCmdList.YAOGUANZI("hide")
assert(not ns.root:IsShown())
SlashCmdList.YAOGUANZI("config")
assert(ns.configOpen and parent:IsShown() and not ns.root:IsShown())
ns.ClosePicker()
SlashCmdList.YAOGUANZI("")
assert(ns.root:IsShown() and ns.db.folded==folded)
ns.db.scene,ns.db.showBank,ns.forceShow="manual",true,nil
ns.Visibility()
assert(not ns.root:IsShown())
send("BANKFRAME_OPENED")
assert(ns.root:IsShown() and ns.root:GetFrameStrata()=="DIALOG")
send("BANKFRAME_CLOSED")
assert(not ns.root:IsShown() and ns.root:GetFrameStrata()=="MEDIUM")
ns.db.scene,ns.account.maxOnly="always",true
ns.Visibility()
assert(not ns.root:IsShown())
ns.db.maxOnly=false
ns.Visibility()
assert(ns.root:IsShown())
-- 10 级战士实测背包只有初级红药。按钮按实物，备货和换用列表仍按各自 ID。
level, bags, storage = 10, { [118] = 3, [929] = 2 }, {}
function UnitClass() return "战士", "WARRIOR" end
ns.db.selected, ns.db.plans, ns.db.bankCounts = nil, {}, { [858] = 1 }
ns.db.bank = true
ns.LoadSelection("WARRIOR", 1)
ns.Rebuild()
local potion = itemButton(858)
assert(#ns.list == 8 and itemButton(5631).item1 == "item:5631")
assert(potion.item1 == "item:118" and potion.icon.texture == 118 and potion.count.text == "3")
assert(potion.status.total == 0 and potion.status.take == 1 and potion.status.deficit == 4)
ns.OpenStock()
assert(stockRow(858).count.text == "0" and stockRow(858).icon.texture == 858)
assert(stockRow(858).need.text == "买 4" and stockRow(858).take.text == "取 1")
ns.ClosePicker()
potion.script.OnEnter(potion)
assert(table.concat(GameTooltip.lines):find("次级治疗药水"))
potion.script.OnLeave(potion)
potion.script.PostClick(potion, "RightButton")
assert(matching(function(f) return f.first==858 and f:IsShown() end).name.text=="次级治疗药水")
assert(matching(function(f) return f.first==118 and f:IsShown() end).name.text=="初级治疗药水")
ns.ClosePicker()
combat = true
function methods:SetAttribute() error("战斗中切换药水") end
bags[858], bags[118] = 1, 0
send("BAG_UPDATE_DELAYED")
assert(potion.item1 == "item:118" and potion.count.text == "0" and potion.status.total == 1)
methods.SetAttribute, combat = setAttribute, false
send("PLAYER_REGEN_ENABLED")
assert(potion.item1 == "item:858" and potion.icon.texture == 858 and potion.count.text == "1")
ns.Add(118)
ns.Rebuild()
assert(itemButton(118).item1 == "item:118" and not ns.Selected(858))
ns.Add(858)
bags[858], bags[118] = 0, 3
ns.Rebuild()
assert(itemButton(858).item1 == "item:858" and itemButton(858).count.text == "0")
-- 已登录过旧测试版的 6 级潜行者，重载补齐磨刀石和蓟叶茶，不重置已有目标。
level, bags = 6, {}
function UnitClass() return "潜行者", "ROGUE" end
ns.db.selected = nil
ns.db.plans.assassination = {
    ids = {6947, 7676, 18262}, goals = {}, battleExpanded = true,
    leveling = {
        ids = {2457,2454,5997,3382,2680,858}, goals = {[858]=9}, off = {},
        auto = {agi=2457, str=2454, armor=5997, health=3382, agilityFood=2680, red=858},
    },
}
ns.LoadSelection("ROGUE", 1)
ns.Rebuild()
assert(#ns.list == 8 and ns.Goal(858) == 9 and itemButton(7676).item1 == "item:7676")
assert(itemButton(2863).icon.texture == 2863 and not ns.Selected(6947))
ns.OpenStock()
assert(stock.profile.text:find("潜行者") and stock.profile.text:find("6级"))
assert(stockRow(2863).need.text == "买 1" and stockRow(7676).need.text == "买 3")
ns.ClosePicker()
ns.OpenCatalog(5)
assert(matching(function(f) return f.id==7676 and f.mark and f:IsShown() end).mark:IsShown())
for _, f in ipairs(frames) do
    if f.mark and f.id and f:IsShown() then
        assert(f.id~=2455 and f.id~=20520 and f.id~=6265 and f.id~=17029 and f.id~=10646)
    end
end
ns.ClosePicker()
print("界面模拟通过，覆盖主副手附魔、战斗锁定、物品切换、标题对齐、如何使用、先取后买、跨银行记录、单页自检、拖动、收放、估价与购物单。")
