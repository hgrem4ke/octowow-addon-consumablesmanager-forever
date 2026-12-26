local _, ns = ...

---------------------------------------------------------------------------
-- Level-up notice: when you level into consumables your class would use,
-- a small notice near the top of the screen (out of combat) offers to show
-- them. "Show me" opens the sets page, where they carry a NEW badge;
-- "Later" leaves the badges for next time you open it.
---------------------------------------------------------------------------

local Toast = {}
ns.Toast = Toast

local B, UI = ns.B, ns.UI
local frame, kit
local pending -- a level reached in a fight, shown once it's over

-- New consumables at this level your class's buff types would use.
local function NewAt(level)
    local on, n = B.ClassTagSet(), 0
    for _, e in ipairs(B.list) do
        if e.lv == level and B.ForClass(e) and not e.gear then -- (another class's stones and scrolls don't count; nor gear)
            for _, t in ipairs(e.tags) do
                if on[t] then n = n + 1 break end
            end
        end
    end
    return n
end

local function Show(level)
    local n = 0
    local from = (kit.cdb.toastLevel or (level - 1)) + 1
    for l = from, level do n = n + NewAt(l) end
    kit.cdb.toastLevel = level
    if n == 0 then return end
    frame.text:SetText(("Level %d: %d new consumable%s you can use"):format(level, n, n == 1 and "" or "s"))
    frame:Show()
    frame:SetAlpha(1)
    frame.shownAt = GetTime()
end

function Toast.Build(k)
    kit = k
    local f = UI.Panel("Frame", "ConsumablesManagerToast", UIParent)
    f:SetSize(360, 64)
    f:SetPoint("TOP", 0, -140)
    f:SetFrameStrata("DIALOG")
    f:Hide()
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("LEFT", 12, 0)
    icon:SetTexture(ns.MEDIA .. "kit_closed_64", nil, nil, "LINEAR")
    f.text = UI.Text(f, "GameFontHighlight")
    f.text:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
    f.text:SetPoint("RIGHT", -10, 0)
    local show = UI.Button(f, "Show me", 80, 20, function()
        f:Hide()
        ns.Sets.Show(kit)
    end)
    show:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 10, -4)
    local later = UI.Button(f, "Later", 60, 20, function() f:Hide() end)
    later:SetPoint("LEFT", show, "RIGHT", 6, 0)
    -- Fades away by itself after half a minute.
    f:SetScript("OnUpdate", function(self)
        local t = GetTime() - (self.shownAt or 0)
        if t > 30 then
            local a = 1 - (t - 30) / 2
            if a <= 0 then self:Hide() else self:SetAlpha(a) end
        end
    end)
    frame = f

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function()
        if pending then
            local l = pending
            pending = nil
            Show(l)
        end
    end)
end

function Toast.LevelUp(k, level)
    kit = k
    if not frame or not kit.db.levelToast then
        kit.cdb.toastLevel = level
        return
    end
    if InCombatLockdown() then pending = level return end
    Show(level)
end
