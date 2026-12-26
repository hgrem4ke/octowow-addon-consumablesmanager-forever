local _, ns = ...

---------------------------------------------------------------------------
-- Small UI pieces for the sets page, Shop & Prep and the level-up notice, in
-- the kits' panel look (the same as Kit Core's settings window and SSBT's):
-- a dark panel with the gold tooltip edge, the kit's art and a gold title
-- over a faint gold line, headings over fainter lines, and boxes, ticks and
-- drop-downs drawn as dark wells with a thin gold edge. Plain frames only;
-- nothing here is secure.
---------------------------------------------------------------------------

local UI = {}
ns.UI = UI

local WHITE8 = "Interface\\Buttons\\WHITE8X8"
UI.EDGE = { 0.78, 0.64, 0.3, 0.9 }
UI.GOLD = { 0.78, 0.64, 0.3 }   -- lines, edges, highlights
UI.BRIGHT = { 1, 0.85, 0.45 }   -- ticks, the selected bar, arrows
UI.TEXT = { 0.94, 0.9, 0.81 }
UI.DIM = { 0.7, 0.66, 0.57 }
UI.HEAD = 40                    -- a window's header height (to its gold line)
UI.TOP = 52                     -- where a window's content starts
local GOLD, BRIGHT = UI.GOLD, UI.BRIGHT

function UI.Panel(kind, name, parent)
    local ok, f = pcall(CreateFrame, kind or "Frame", name, parent, "BackdropTemplate")
    if not ok or not f then f = CreateFrame(kind or "Frame", name, parent) end
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = WHITE8, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        f:SetBackdropColor(0.04, 0.03, 0.05, 0.94)
        f:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.9)
    else
        local t = f:CreateTexture(nil, "BACKGROUND")
        t:SetAllPoints()
        t:SetColorTexture(0.04, 0.03, 0.05, 0.94)
    end
    return f
end

-- A thin gold line round a frame (wells, boxes, the drop-downs).
function UI.GoldEdge(f, a)
    for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
        { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true } }) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetPoint(e[1])
        t:SetPoint(e[2])
        if e[3] then t:SetWidth(1) else t:SetHeight(1) end
        t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], a or 0.6)
    end
end

-- A dark well with a gold edge (behind ticks, boxes, drop-downs).
function UI.Well(f, a)
    local t = f:CreateTexture(nil, "BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(0, 0, 0, a or 0.6)
    UI.GoldEdge(f, 0.55)
    return t
end

-- A faint gold line, across (w) or down (h) from a point.
function UI.Line(parent, a)
    local t = parent:CreateTexture(nil, "BORDER")
    t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], a or 0.25)
    return t
end

-- A column divider, as between the settings window's sections and page.
function UI.VLine(parent, x, top, bottom)
    local t = UI.Line(parent, 0.2)
    t:SetPoint("TOPLEFT", x, -top)
    t:SetPoint("BOTTOMLEFT", x, bottom)
    t:SetWidth(1)
    return t
end

-- A heading over a faint gold line, w wide. large: the page-heading size.
function UI.Heading(parent, text, w, large)
    local fs = parent:CreateFontString(nil, "OVERLAY", large and "GameFontNormalLarge" or "GameFontNormal")
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    local line = UI.Line(parent, large and 0.25 or 0.18)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", fs, "TOPLEFT", 0, large and -24 or -18)
    line:SetWidth(w)
    fs.line = line
    return fs
end

-- A window: the kit's art and a gold title over a faint gold line, a close
-- button, draggable anywhere, closes with Escape, remembers where it was.
function UI.Window(name, title, w, h, db, posKey)
    local f = UI.Panel("Frame", name, UIParent)
    f:SetSize(w, h)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if db and posKey then
            local p, _, rp, x, y = self:GetPoint()
            db[posKey] = { p, rp, x, y }
        end
    end)
    local pos = db and posKey and db[posKey]
    if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER", 0, 40) end
    local art = f:CreateTexture(nil, "ARTWORK")
    art:SetSize(26, 26)
    art:SetPoint("TOPLEFT", 12, -8)
    art:SetTexture(ns.MEDIA .. "kit_closed_48", nil, nil, "LINEAR")
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("LEFT", art, "RIGHT", 8, 0)
    f.title:SetText(title)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() f:Hide() end)
    local sep = UI.Line(f, 0.35)
    sep:SetPoint("TOPLEFT", 14, -UI.HEAD)
    sep:SetPoint("TOPRIGHT", -14, -UI.HEAD)
    sep:SetHeight(1)
    f:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, name) end
    return f
end

function UI.Text(parent, template, text, color)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    if text then fs:SetText(text) end
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    fs:SetJustifyH("LEFT")
    return fs
end

-- The game's panel button, as on the settings window's rows.
function UI.Button(parent, text, w, h, fn)
    local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
    if not ok or not b then
        b = CreateFrame("Button", nil, parent)
        UI.Well(b, 0.7)
        b:SetNormalFontObject("GameFontNormalSmall")
        b:SetHighlightFontObject("GameFontHighlightSmall")
    end
    b:SetSize(w or 80, h or 22)
    b:SetText(text)
    if fn then b:SetScript("OnClick", fn) end
    return b
end

-- A tick box with its label: a small well with a gold tick. The label is
-- part of the click. Works like a check button (SetChecked, GetChecked).
function UI.Check(parent, text, fn)
    local c = CreateFrame("Button", nil, parent)
    c:SetSize(16, 16)
    UI.Well(c, 0.7)
    local tick = c:CreateTexture(nil, "OVERLAY")
    tick:SetPoint("CENTER", 1, 0)
    tick:SetSize(22, 22)
    tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    tick:SetVertexColor(BRIGHT[1], BRIGHT[2], BRIGHT[3])
    tick:Hide()
    c.tick = tick
    c.label = UI.Text(c, "GameFontHighlightSmall", text)
    c.label:SetPoint("LEFT", c, "RIGHT", 6, 0)
    local hl = c:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", -3, 3)
    hl:SetPoint("BOTTOMRIGHT", c.label, "BOTTOMRIGHT", 3, -3)
    hl:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.07)
    local checked = false
    function c:SetChecked(on)
        checked = on and true or false
        tick:SetShown(checked)
    end
    function c:GetChecked() return checked end
    local function Reach()
        c:SetHitRectInsets(0, -(6 + (c.label:GetStringWidth() or 0)), -2, -2)
    end
    c:SetScript("OnShow", Reach)
    Reach()
    c:SetScript("OnClick", function(self)
        self:SetChecked(not checked)
        if fn then fn(checked) end
    end)
    return c
end

-- A text box: a dark well with a gold edge. Dims while it's turned off.
local function Box(parent, w)
    local e = CreateFrame("EditBox", nil, parent)
    e:SetSize(w, 20)
    e:SetAutoFocus(false)
    e:SetFontObject("GameFontHighlightSmall")
    e:SetTextInsets(6, 6, 0, 0)
    UI.Well(e, 0.7)
    local focus = UI.Line(e, 0.9)
    focus:SetPoint("BOTTOMLEFT", 1, 1)
    focus:SetPoint("BOTTOMRIGHT", -1, 1)
    focus:SetHeight(1)
    focus:SetColorTexture(BRIGHT[1], BRIGHT[2], BRIGHT[3], 0.8)
    focus:Hide()
    e:SetScript("OnEditFocusGained", function() focus:Show() end)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local enable = e.SetEnabled
    function e:SetEnabled(on)
        enable(self, on)
        self:SetAlpha(on and 1 or 0.45)
    end
    e.focusLine = focus
    return e
end

-- A small number box. fn(value) when Enter is pressed or focus leaves.
function UI.NumberBox(parent, w, fn)
    local e = Box(parent, w or 34)
    e:SetNumeric(true)
    e:SetMaxLetters(3)
    e:SetJustifyH("CENTER")
    e:SetTextInsets(2, 2, 0, 0)
    local function Done(self)
        local v = tonumber(self:GetText())
        if v and fn then fn(v) end
        self:ClearFocus()
    end
    e:SetScript("OnEnterPressed", Done)
    e:SetScript("OnEditFocusLost", function(self)
        self.focusLine:Hide()
        local v = tonumber(self:GetText())
        if v and fn then fn(v) end
    end)
    return e
end

function UI.TextBox(parent, w, fn)
    local e = Box(parent, w or 160)
    e:SetHeight(22)
    e:SetMaxLetters(40)
    e:SetScript("OnEnterPressed", function(self) if fn then fn(self:GetText()) end self:ClearFocus() end)
    e:SetScript("OnEditFocusLost", function(self) self.focusLine:Hide() end)
    return e
end

-- A scrolling area: returns the scroll frame and its child (set the child's
-- height to its content). The mouse wheel scrolls it; a thin gold bar on its
-- right shows where you are.
function UI.Scroll(parent, w, h)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    sf:SetSize(w, h)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(w, h)
    sf:SetScrollChild(child)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, child:GetHeight() - self:GetHeight())
        local v = math.min(max, math.max(0, self:GetVerticalScroll() - delta * 48))
        self:SetVerticalScroll(v)
    end)
    local bar = parent:CreateTexture(nil, "ARTWORK")
    bar:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.6)
    bar:SetWidth(3)
    sf.bar = bar
    sf:SetScript("OnUpdate", function(self)
        local ch, vh = child:GetHeight(), self:GetHeight()
        if ch <= vh + 1 or not self:IsVisible() then bar:Hide() return end
        local bh = math.max(20, vh * vh / ch)
        local pos = self:GetVerticalScroll() / (ch - vh)
        bar:SetHeight(bh)
        bar:ClearAllPoints()
        bar:SetPoint("TOPRIGHT", self, "TOPRIGHT", 8, -(vh - bh) * pos)
        bar:Show()
    end)
    sf:SetScript("OnHide", function() bar:Hide() end)
    sf.child = child
    return sf, child
end

-- A drop-down: a dark well showing the current choice, with a gold arrow;
-- a click lists the choices. choices() -> { { value, label }, ... };
-- current() -> value; pick(value).
function UI.Picker(parent, w, choices, current, pick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 20)
    UI.Well(b, 0.7)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", 7, 0)
    b.text:SetPoint("RIGHT", -18, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    local arrow = b:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(11, 11)
    arrow:SetPoint("RIGHT", -5, 0)
    arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    arrow:SetVertexColor(BRIGHT[1], BRIGHT[2], BRIGHT[3])
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.12)
    local function Label()
        local v = current()
        for _, c in ipairs(choices()) do
            if c[1] == v then return c[2] end
        end
        return "-"
    end
    function b:Refresh() self.text:SetText(Label()) end
    b:SetScript("OnClick", function(self)
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                for _, c in ipairs(choices()) do
                    local v = c[1]
                    if root.CreateRadio then
                        root:CreateRadio(c[2], function() return current() == v end, function() pick(v) self:Refresh() end)
                    else
                        root:CreateButton(c[2], function() pick(v) self:Refresh() end)
                    end
                end
            end)
        else
            -- No menus: step to the next choice.
            local list, at = choices(), 1
            for i, c in ipairs(list) do if c[1] == current() then at = i end end
            local nxt = list[at % #list + 1]
            if nxt then pick(nxt[1]) self:Refresh() end
        end
    end)
    b:Refresh()
    return b
end

-- A row in a list down a window's left, as the settings window's sections:
-- a faint gold fill and a bright bar on its left edge while it's selected.
function UI.NavRow(parent, w, h)
    local r = CreateFrame("Button", nil, parent)
    r:SetSize(w, h or 22)
    r.sel = r:CreateTexture(nil, "BACKGROUND")
    r.sel:SetAllPoints()
    r.sel:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.1)
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetPoint("TOPLEFT")
    r.bar:SetPoint("BOTTOMLEFT")
    r.bar:SetWidth(2)
    r.bar:SetColorTexture(BRIGHT[1], BRIGHT[2], BRIGHT[3], 1)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.06)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.text:SetPoint("LEFT", 10, 0)
    r.text:SetPoint("RIGHT", -4, 0)
    r.text:SetJustifyH("LEFT")
    r.text:SetWordWrap(false)
    function r:Select(on)
        self.text:SetFontObject(on and "GameFontNormal" or "GameFontHighlightSmall")
        self.sel:SetShown(on)
        self.bar:SetShown(on)
    end
    r:Select(false)
    return r
end

-- A round item/spell icon button (masked, with a thin ring) for the panels.
function UI.Icon(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    local mask = b:CreateMaskTexture()
    mask:SetTexture(ns.MEDIA .. "circle_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(b.icon)
    b.icon:AddMaskTexture(mask)
    b.ring = b:CreateTexture(nil, "OVERLAY")
    b.ring:SetAllPoints()
    b.ring:SetTexture(ns.MEDIA .. "ring_prof_64", nil, nil, "LINEAR")
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(ns.MEDIA .. "glow_ring")
    hl:SetBlendMode("ADD")
    hl:SetPoint("CENTER")
    hl:SetSize(size * 1.4, size * 1.4)
    return b
end

-- A gold chevron for something that opens and shuts: it points right while
-- shut and down while open. chev:SetOpen(open).
function UI.Chevron(parent, size)
    local t = parent:CreateTexture(nil, "OVERLAY")
    t:SetSize(size, size)
    t:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    t:SetVertexColor(BRIGHT[1], BRIGHT[2], BRIGHT[3])
    function t:SetOpen(open)
        if open then
            self:SetTexCoord(0, 1, 0, 1)
        else
            -- (the down arrow turned a quarter: its point to the right)
            self:SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
        end
    end
    t:SetOpen(false)
    return t
end

function UI.Tip(owner, fill)
    owner:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        fill(self)
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
