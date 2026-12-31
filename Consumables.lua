-- ~Uhoh and ~Bandage (0.2.51, Mikey's ask, 2026-11-30: moved here from mikey-common, "always on", and Uhoh renamed
-- ~Uhoh): two managed General (account) macros whose bodies follow what's in your bags, like ~Toggle follows your
-- weapons. Both are made if missing and otherwise rewritten in place through Core's WriteGeneral, so their bar
-- spots stay, only when the text changes, and only out of combat (the game blocks macro edits; a fight's end tries
-- again). One frame and one 0.2 s timer run both after a burst of bag, level or skill changes, and 3 s after login.
-- Always on, like the other ~ macros (Mikey's call): the on/off switches stayed behind in mikey-common and are gone.
-- History before the move (mikey-common 0.21.0-0.39.1) is in mikey-common's CLAUDE.md.
--
-- ~Uhoh (mikey-common 0.21.0, 2026-11-02): your best healthstone, then every healing potion you carry, best first,
-- plus your best food for out of combat. The lines under the first are the fallbacks while a fight is on (run out
-- of one potion and the next press drinks the next). Stones and potions are on separate cooldowns on Forever
-- (cooldown groups 1153 and 4 in its item data), so one press fires both; all potions share one cooldown, so only
-- the first ready one drinks. With food in the bags the stone and potion lines are [combat] and the food line
-- [nocombat], so pressing it out of combat eats instead of spending a stone; with no food they work in and out of
-- combat. A bare "#showtooltip" and the question mark icon, so the game shows the line it would use now. Item IDs,
-- not names ("/use Healthstone" only matched the middle rank). Items above your level are left out; the weakest
-- potions drop off first past 255 characters. Stones and potions come from the tables below (Classic values; the
-- Forever-only IDs checked against Forever's item data, build 1.60.1.69913, as EnhanceQoL 13.16.2 lists it; none of
-- its code or files used). Food is read from its tooltip ("Use: Restores N health over ... eating", English
-- clients); Well Fed food goes before plain food (Mikey's pick: eating out of combat gets the buff too).
-- The old General macro "Uhoh" is renamed ~Uhoh in place the first time this runs on an account (Mikey's ask:
-- every managed General macro starts with ~). Renamed in game, so it should keep its bar spots (not yet checked).
--
-- ~Bandage (mikey-common 0.33.0, 2026-11-20): the best bandage in your bags that your First Aid can use, on your
-- mouseover, else your friendly target, else you (the house rule for helpful macros). One line only: a bandage is
-- a channel, so a second /use in the same press would only fight the first. Run out mid-fight and it does nothing
-- until the fight ends and it's rewritten. Classic's item IDs and skills; the battleground bandages aren't listed.
-- The skill is read from the professions list (GetProfessions, skill line 129) or Classic's skill lines
-- (GetSkillLineInfo, "First Aid"), kept until it can have changed. Not in the list means not learned: no bandage
-- (0.2.76). Each bandage's own usability decides only on a client with no professions list.
--
-- ~Drink (0.2.64, Mikey's ask, 2026-12-23): mages only, the best conjured water in your bags that you're high enough
-- level for. With none, it holds the best one for your level, so the button shows a greyed water instead of a
-- question mark. Kept the same way as the two above.
--
-- /mma uhoh and /mma bandage rewrite them now and say what they hold.

local _, ns = ...

local UHOH_NAME, UHOH_OLD = "~Uhoh", "Uhoh"
local BANDAGE_NAME = "~Bandage"
local DRINK_NAME = "~Drink"
local MAX_BODY = 255

-- 12.1.5 can hide values from addons (secret values); a hidden one is treated as unknown
local function Plain(v) if not (issecretvalue and issecretvalue(v)) then return v end end

-- ~Uhoh -----------------------------------------------------------------------------------------------------------
-- { item ID, health restored (a potion's average), required level }
local STONES = {
    { 5512, 120, 1 }, { 19004, 110, 1 }, { 19005, 120, 1 },        -- Minor Healthstone (and improved)
    { 5511, 300, 12 }, { 19006, 275, 12 }, { 19007, 300, 12 },     -- Lesser Healthstone
    { 5509, 600, 24 }, { 19008, 550, 24 }, { 19009, 600, 24 },     -- Healthstone
    { 5510, 960, 36 }, { 19010, 880, 36 }, { 19011, 960, 36 },     -- Greater Healthstone
    { 9421, 1440, 48 }, { 19012, 1320, 48 }, { 19013, 1440, 48 },  -- Major Healthstone
}
local POTIONS = {
    { 118, 80, 1 },                        -- Minor Healing Potion
    { 858, 160, 3 },                       -- Lesser Healing Potion
    { 929, 320, 12 },                      -- Healing Potion
    { 1710, 520, 21 },                     -- Greater Healing Potion
    { 3928, 800, 35 },                     -- Superior Healing Potion
    { 13446, 1400, 45 },                   -- Major Healing Potion
    { 2456, 120, 5 },                      -- Minor Rejuvenation Potion (health and mana)
    { 9144, 750, 35 },                     -- Wildvine Potion (health and mana)
    { 18253, 1600, 50 },                   -- Major Rejuvenation Potion (health and mana)
    { 18839, 800, 35 },                    -- Combat Healing Potion
    { 23579, 1400, 45 },                   -- Forever item data: heals like a Major Healing Potion
    { 268881, 80, 1 }, { 268882, 160, 3 }, { 268883, 320, 12 },    -- Forever-only copies of Minor / Lesser / Healing
    { 274935, 800, 35 },                   -- Forever-only, health and mana
    { 282011, 0, 1, pct = 30 },            -- Forever-only: 30% of your maximum health
}

local function Count(id)
    local n = (C_Item and C_Item.GetItemCount) and C_Item.GetItemCount(id) or (GetItemCount and GetItemCount(id))
    return Plain(n) or 0
end

local function Heal(e)
    if e.pct then return math.floor((Plain(UnitHealthMax("player")) or 0) * e.pct / 100) end
    return e[2]
end

-- the ones in your bags you're high enough level for, most healing first
local function Carried(list)
    local level, out = UnitLevel("player"), {}
    for _, e in ipairs(list) do
        if e[3] <= level and Count(e[1]) > 0 then out[#out + 1] = { id = e[1], heal = Heal(e) } end
    end
    table.sort(out, function(a, b) if a.heal ~= b.heal then return a.heal > b.heal end return a.id < b.id end)
    return out
end

-- A bag item's tooltip lines (left side): C_TooltipInfo where the client has it (Forever, Retail), else a hidden
-- tooltip of our own (Classic Era found no food without it, 2026-11-02)
local tip
local function TipLines(bag, slot)
    local out = {}
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local data = C_TooltipInfo.GetBagItem(bag, slot)
        for _, line in ipairs(data and data.lines or {}) do out[#out + 1] = line.leftText end
        return out
    end
    if not tip then tip = CreateFrame("GameTooltip", "MikeyMacrosUhohTip", nil, "GameTooltipTemplate") end
    tip:SetOwner(WorldFrame, "ANCHOR_NONE")
    tip:ClearLines()
    tip:SetBagItem(bag, slot)
    for i = 1, tip:NumLines() do
        local fs = _G["MikeyMacrosUhohTipTextLeft" .. i]
        out[#out + 1] = fs and fs:GetText()
    end
    tip:Hide()
    return out
end

-- [itemID] = { heal, wellFed, minLevel } for food, read once per session. A consumable whose tooltip has its
-- "Use:" line but no eating heal (water, potions, bandages) is remembered as not food; one with no "Use:" line yet
-- may still be loading, so it's read again next time (mikey-common 0.36.3: a too-early read once lost the food line).
-- Anything that isn't a consumable is never food and its tooltip is never read; that includes recipes, whose
-- tooltip carries the food they make (mikey-common 0.36.1: Recipe: Longjaw Mud Snapper read as food, and cooked).
local food, notFood = {}, {}
local CONSUMABLE = (Enum.ItemClass and Enum.ItemClass.Consumable) or 0
local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo

local function FoodHeal(bag, slot, id)
    local f = food[id]
    if f then
        if not f.minLevel then f.minLevel = select(5, getInfo(id)) end   -- item data still loading at the first read
        return f.heal, f.wellFed, f.minLevel
    end
    if notFood[id] then return false end
    if select(6, C_Item.GetItemInfoInstant(id)) ~= CONSUMABLE then return false end
    local lines = TipLines(bag, slot)
    if not lines[1] then return false end            -- not loaded yet: read it next time
    local heal, wellFed, hasUse = nil, false, false
    for _, t in ipairs(lines) do
        if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then
            local low = t:lower()
            if low:find("use:", 1, true) then hasUse = true end
            if low:find("well fed", 1, true) then wellFed = true end
            local n = t:match("Use: Restores ([%d%.]+) health over")   -- not anchored: a colour code may lead
            if n and low:find("eating", 1, true) then heal = tonumber(n) end
        end
    end
    if not heal then
        if hasUse then notFood[id] = true end
        return false
    end
    food[id] = { heal = heal, wellFed = wellFed, minLevel = select(5, getInfo(id)) }
    return heal, wellFed, food[id].minLevel
end

local function BestFood()
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then return nil end
    local level = UnitLevel("player")
    local best, bestHeal, bestFed
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id then
                local heal, wellFed, minLevel = FoodHeal(bag, slot, id)
                if heal and (minLevel or 0) <= level then
                    -- buff food before plain food (Mikey's pick), then the most healing, then the lower item ID
                    local better = not best or (wellFed ~= bestFed and wellFed)
                        or (wellFed == bestFed and (heal > bestHeal or (heal == bestHeal and id < best)))
                    if better then best, bestHeal, bestFed = id, heal, wellFed end
                end
            end
        end
    end
    return best
end

local function UhohBody()
    local heals, stones = {}, Carried(STONES)
    if stones[1] then heals[1] = stones[1].id end      -- every stone shares one cooldown: the best is enough
    for _, p in ipairs(Carried(POTIONS)) do heals[#heals + 1] = p.id end
    local best = BestFood()
    local body = "#showtooltip"
    local cond = best and "[combat] " or ""
    local foodLine = best and ("\n/use [nocombat] item:" .. best) or ""
    for _, id in ipairs(heals) do
        local line = ("\n/use %sitem:%d"):format(cond, id)
        if #body + #line + #foodLine > MAX_BODY then break end   -- the weakest potions drop off first
        body = body .. line
    end
    return body .. foodLine
end

-- the old "Uhoh" becomes "~Uhoh", once per session, out of combat, only when there's no ~Uhoh yet
local renameChecked = false
local function RenameOld()
    if renameChecked or InCombatLockdown() then return end
    renameChecked = true
    local old = ns.GeneralMacroIndex(UHOH_OLD)
    if old == 0 or ns.GeneralMacroIndex(UHOH_NAME) ~= 0 then return end
    local _, icon, body = GetMacroInfo(old)
    EditMacro(old, UHOH_NAME, icon, body)
    ns.Print("renamed the General macro Uhoh to " .. UHOH_NAME .. " (it should stay on your bars).")
end

-- ~Bandage --------------------------------------------------------------------------------------------------------
local HELP = "[@mouseover,help,nodead] [@target,help,nodead] [@player] "
-- { item ID, health healed, First Aid needed }
local BANDAGES = {
    { 1251, 66, 1 },        -- Linen Bandage
    { 2581, 114, 20 },      -- Heavy Linen Bandage
    { 3530, 161, 50 },      -- Wool Bandage
    { 3531, 301, 75 },      -- Heavy Wool Bandage
    { 6450, 400, 100 },     -- Silk Bandage
    { 6451, 640, 125 },     -- Heavy Silk Bandage
    { 8544, 800, 150 },     -- Mageweave Bandage
    { 8545, 1104, 175 },    -- Heavy Mageweave Bandage
    { 14529, 1360, 200 },   -- Runecloth Bandage
    { 14530, 2000, 225 },   -- Heavy Runecloth Bandage
}
local FIRST_AID_LINE = 129

-- your First Aid skill and where it was read; 0 if you haven't learned it; nil if this client can't say
-- 0.2.76 (Mikey, 2026-12-30: Silk Bandage picked on a character without First Aid): not learned used to be nil too,
-- which left it to IsUsableItem, and that says yes to a bandage you have no skill for
local function FirstAidRead()
    if GetProfessions and GetProfessionInfo then
        local profs = { GetProfessions() }
        for i = 1, select("#", GetProfessions()) do
            if profs[i] then
                local ok, name, _, rank, _, _, _, line = pcall(GetProfessionInfo, profs[i])
                if ok and (Plain(line) == FIRST_AID_LINE or Plain(name) == "First Aid") and type(Plain(rank)) == "number" then
                    return rank, "GetProfessionInfo"
                end
            end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() or 0 do
            local name, header, _, rank = GetSkillLineInfo(i)
            if not header and Plain(name) == "First Aid" and type(Plain(rank)) == "number" then
                return rank, "GetSkillLineInfo"
            end
        end
    end
    if GetProfessions and GetProfessionInfo then return 0, "not learned" end
end

-- kept until it can have changed (a skill line changing, a "Your skill in ..." chat line, a level-up); nothing
-- found isn't kept (the list may not have loaded yet)
local firstAidRank, firstAidFrom
local function FirstAidSkill()
    if firstAidRank then return firstAidRank, firstAidFrom end
    local rank, from = FirstAidRead()
    if rank and rank > 0 then firstAidRank, firstAidFrom = rank, from end
    return rank, from
end

local function Usable(id)
    local f = (C_Item and C_Item.IsUsableItem) or IsUsableItem
    if not f then return true end
    local ok, usable = pcall(f, id)
    return not ok or Plain(usable) ~= false
end

-- the best bandage you carry and can use, or nil
local function BestBandage()
    local skill = FirstAidSkill()
    local best
    for _, e in ipairs(BANDAGES) do
        local can
        if skill then can = e[3] <= skill else can = Usable(e[1]) end
        if can and Count(e[1]) > 0 and (not best or e[2] > best[2]) then best = e end
    end
    return best and best[1]
end

local function BandageBody()
    local id = BestBandage()
    if not id then return "#showtooltip" end
    return "#showtooltip\n/use " .. HELP .. "item:" .. id
end

-- ~Drink ----------------------------------------------------------------------------------------------------------
-- { item ID, required level }, weakest first (Classic's IDs; the first also checked on Wowhead Forever)
local WATER = {
    { 5350, 1 },            -- Conjured Water
    { 2288, 5 },            -- Conjured Fresh Water
    { 2136, 15 },           -- Conjured Purified Water
    { 3772, 25 },           -- Conjured Spring Water
    { 8077, 35 },           -- Conjured Mineral Water
    { 8078, 45 },           -- Conjured Sparkling Water
    { 8079, 55 },           -- Conjured Crystal Water
}

local function DrinkBody()
    local level, usable, carried = UnitLevel("player"), nil, nil
    for _, e in ipairs(WATER) do
        if e[2] <= level then
            usable = e[1]
            if Count(e[1]) > 0 then carried = e[1] end
        end
    end
    return "#showtooltip\n/use item:" .. (carried or usable)
end

-- Writing ---------------------------------------------------------------------------------------------------------
local saidFull = {}
-- WriteGeneral's result; "made" and a full General tab (once a session) are said in chat
local function Write(name, body, loud)
    local result = ns.WriteGeneral(name, body, ns.ICON)   -- 0.2.55: always the question mark, so #showtooltip shows
    if result == "made" then
        ns.Print(name .. " made (General tab in /macro; drag it to a bar).")
    elseif result == "full" and (loud or not saidFull[name]) then
        saidFull[name] = true
        ns.Print("|cffff6060no free General slots|r for " .. name .. ".")
    end
    return result
end

local function UhohWrite(loud)
    RenameOld()
    return Write(UHOH_NAME, UhohBody(), loud)
end

-- 0.2.56 (Mikey's ask, 2026-12-11: "log when the bandage macro updates"): a chat line whenever ~Bandage's text
-- changes, naming the bandage it now holds and the one before. Compared with the macro as it was just before the
-- write, so the once-a-session icon write (0.2.55, the same text) says nothing.
local function BandageOf(body)
    local id = type(body) == "string" and tonumber(body:match("item:(%d+)"))
    if not id then return "no bandage" end
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    return type(name) == "string" and name or ("item " .. id)
end
local function Bare(text) return (type(text) == "string" and text or ""):gsub("\r", ""):gsub("%s+$", "") end

local function BandageWrite(loud)
    local index = ns.GeneralMacroIndex(BANDAGE_NAME)
    local before = index > 0 and GetMacroBody(index) or nil
    local body = BandageBody()
    local result = Write(BANDAGE_NAME, body, loud)
    if result == "rewritten" and Bare(before) ~= Bare(body) then
        ns.Print(("%s now uses %s (was %s)."):format(BANDAGE_NAME, BandageOf(body), BandageOf(before)))
    end
    return result
end

local isMage = select(2, UnitClass("player")) == "MAGE"
local function DrinkWrite()
    if isMage then Write(DRINK_NAME, DrinkBody(), false) end
end

local SAY = {
    combat = "can't be rewritten in combat (the game blocks macro edits); it will be when the fight ends.",
    unchanged = "is already up to date.",
    rewritten = "rewritten.",
}

function ns.UhohCommand()
    local result = UhohWrite(true)
    if SAY[result] then ns.Print(UHOH_NAME .. " " .. SAY[result]) end
    ns.Print(UHOH_NAME .. " holds: " .. UhohBody():gsub("\n", " | "))
end

function ns.BandageCommand()
    firstAidRank = nil                                         -- read the skill fresh for the readout
    local result = BandageWrite(true)
    if SAY[result] then ns.Print(BANDAGE_NAME .. " " .. SAY[result]) end
    local skill, from = FirstAidSkill()
    local id = BestBandage()
    local name = id and ((C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or ("item " .. id))
    ns.Print(("First Aid %s | bandage: %s"):format(
        skill and (skill .. " (" .. from .. ")") or "not read (using each bandage's usability)",
        name or "none you can use"))
end

-- once per burst of changes, a moment after it
local pending = false
local function Soon()
    if pending then return end
    pending = true
    C_Timer.After(0.2, function()
        pending = false
        UhohWrite(false)
        BandageWrite(false)
        DrinkWrite()
    end)
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP",
        "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL" }) do
    pcall(events.RegisterEvent, events, e)
end
-- Nothing is written until 3 s after login: bag events come while the world loads, maybe before the macro list
-- has (mikey-halo's note), and a missing-by-name check then would make a second ~Uhoh and never rename the old one
local ready = false
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        C_Timer.After(3, function() ready = true; Soon() end)  -- once macros, bags and item data have arrived
        return
    end
    if event ~= "BAG_UPDATE_DELAYED" and event ~= "PLAYER_REGEN_ENABLED" then firstAidRank = nil end
    if ready then Soon() end
end)
