-- Mirrors IceHUD PlayerHealth's masked absorb (CreateMaskedAbsorbBar / UpdateMaskedAbsorb).
-- /rsbb <health 0-1> <absorb 0-1>  fake values
-- /rsbb                            back to live player data
-- /rsbb overlay                    toggle stacked vs overlay
-- /rsbb rotate                     toggle 90 degree rotation
-- /rsbb debug                      show the invisible driver fill in red

local tex = "Interface\\AddOns\\ReverseStatusBarBug\\bar"
local MASK_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local BAR_LENGTH = 256
local BAR_THICKNESS = 128
local ABSORB_PAD = 2

local root = CreateFrame("Frame", nil, UIParent)
root:SetPoint("CENTER", 200, 0)

local bg = root:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints(root)
bg:SetColorTexture(0.2, 0.2, 0.2, 0.3)

-- semi-transparent like IceHUD's health bar, so any padding overlap would show
local health = CreateFrame("StatusBar", nil, root)
health:SetAllPoints()
health:SetStatusBarTexture(tex)
health:SetStatusBarColor(0.1, 0.8, 0.1, 0.7)
health:SetFrameLevel(root:GetFrameLevel() + 2)

local driver = CreateFrame("StatusBar", nil, root)
driver:SetStatusBarTexture(MASK_TEXTURE)
driver:GetStatusBarTexture():SetAlpha(0)
driver:SetMinMaxValues(-ABSORB_PAD / BAR_LENGTH, 1)
driver:SetValue(0)

local absorb = CreateFrame("StatusBar", nil, root)
absorb:SetMinMaxValues(0, 1)
absorb:SetValue(1)
absorb.texture = absorb:CreateTexture(nil, "ARTWORK")
absorb:SetStatusBarTexture(absorb.texture)
absorb.texture:SetTexture(tex)
absorb.texture:SetVertexColor(0.2, 0.6, 1, 0.8)

local function CreateAbsorbMask()
    local mask = absorb:CreateMaskTexture()
    mask:SetTexture(MASK_TEXTURE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE", "NEAREST")
    mask:SetSnapToPixelGrid(false)
    mask:SetTexelSnappingBias(0)
    return mask
end

absorb.absorbMask = CreateAbsorbMask()
absorb.limitMask = CreateAbsorbMask()
absorb.texture:AddMaskTexture(absorb.absorbMask)
absorb.texture:AddMaskTexture(absorb.limitMask)

local overlay = false
local rotated = false
local debug = false
local override

local function Layout()
    local healthFill = health:GetStatusBarTexture()
    local orientation = rotated and "HORIZONTAL" or "VERTICAL"
    local fillStart = rotated and "LEFT" or "BOTTOM"
    local fillEnd = rotated and "RIGHT" or "TOP"
    local length = BAR_LENGTH + ABSORB_PAD

    if rotated then
        root:SetSize(BAR_LENGTH, BAR_THICKNESS)
    else
        root:SetSize(BAR_THICKNESS, BAR_LENGTH)
    end

    health:SetOrientation(orientation)
    health:SetRotatesTexture(rotated)

    driver:SetOrientation(orientation)
    driver:SetReverseFill(overlay)
    if rotated then
        driver:SetSize(length, BAR_THICKNESS)
    else
        driver:SetSize(BAR_THICKNESS, length)
    end

    local pad = overlay and ABSORB_PAD or -ABSORB_PAD
    driver:ClearAllPoints()
    driver:SetPoint(overlay and fillEnd or fillStart, healthFill, fillEnd, rotated and pad or 0, rotated and 0 or pad)

    absorb:SetOrientation(orientation)
    absorb:SetRotatesTexture(rotated)
    absorb:SetFrameLevel(health:GetFrameLevel() + 1)
    absorb:ClearAllPoints()
    absorb:SetAllPoints(health)

    absorb.absorbMask:ClearAllPoints()
    absorb.absorbMask:SetAllPoints(driver:GetStatusBarTexture())

    absorb.limitMask:ClearAllPoints()
    if overlay then
        absorb.limitMask:SetAllPoints(healthFill)
    elseif rotated then
        absorb.limitMask:SetPoint("TOPLEFT", healthFill, "TOPRIGHT")
        absorb.limitMask:SetPoint("BOTTOMRIGHT", health, "BOTTOMRIGHT")
    else
        absorb.limitMask:SetPoint("BOTTOMLEFT", healthFill, "TOPLEFT")
        absorb.limitMask:SetPoint("TOPRIGHT", health, "TOPRIGHT")
    end

    local fill = driver:GetStatusBarTexture()
    fill:SetVertexColor(1, 0, 0)
    fill:SetAlpha(debug and 0.5 or 0)
    driver:SetFrameLevel(debug and health:GetFrameLevel() + 5 or root:GetFrameLevel() + 1)
end

local function Update()
    if override then
        health:SetMinMaxValues(0, 1)
        health:SetValue(override.health)
        driver:SetMinMaxValues(-ABSORB_PAD / BAR_LENGTH, 1)
        driver:SetValue(override.absorb)
        return
    end

    local maxHealth = UnitHealthMax("player")
    health:SetMinMaxValues(0, maxHealth)
    health:SetValue(UnitHealth("player"))
    if issecretvalue and issecretvalue(maxHealth) then
        driver:SetMinMaxValues(0, maxHealth)
    else
        driver:SetMinMaxValues(-maxHealth * ABSORB_PAD / BAR_LENGTH, maxHealth)
    end
    driver:SetValue(UnitGetTotalAbsorbs("player") or 0)
end

root:RegisterEvent("PLAYER_ENTERING_WORLD")
root:RegisterUnitEvent("UNIT_HEALTH", "player")
root:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
root:RegisterUnitEvent("UNIT_ABSORB_AMOUNT_CHANGED", "player")
root:SetScript("OnEvent", Update)

Layout()

SLASH_RSBB1 = "/rsbb"
SlashCmdList.RSBB = function(msg)
    if msg:match("^%s*overlay") then
        overlay = not overlay
        print("RSBB overlay:", overlay)
    elseif msg:match("^%s*rotate") then
        rotated = not rotated
        print("RSBB rotated:", rotated)
    elseif msg:match("^%s*debug") then
        debug = not debug
        print("RSBB debug:", debug)
    else
        local h, a = msg:match("^%s*([%d%.]+)%s+([%d%.]+)")
        override = h and { health = tonumber(h), absorb = tonumber(a) } or nil
    end
    Layout()
    Update()
end
