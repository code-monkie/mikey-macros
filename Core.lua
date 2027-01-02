-- mikey-macros: per-character class macros that maintain themselves.
-- Macro definitions live in Collections\<Owner>\<Class>.lua. /mma sync creates them all once;
-- after that each macro is rewritten automatically (out of combat) to contain
-- only the spells you know, so fall-through lines and icons always work.
-- The addon owns these macros: change them in the data file, not in game
-- (renaming one in game takes it out of the addon's hands).

local _, ns = ...
-- Collections: whose macro lists. Each Collections\<Owner>\<Class>.lua file adds a
-- class to its owner's collection with ns.Collection("<Owner>").<CLASS> = { ... }.
-- The Default collection (Collections\Default) holds the exceptions to auto
-- mode's generated macros and applies under every collection: the followed
-- collection wins where it has a macro for the spell. New characters start on
-- Default; /mma use <name> picks another.
local DEFAULT = "Default"
local PREFERRED = "Mikey" -- only used to adopt characters set up before opting in existed
ns.collections = {}
function ns.Collection(owner)
    local c = ns.collections[owner]
    if not c then
        c = {}
        ns.collections[owner] = c
    end
    return c
end

-- Spells auto mode never makes a macro for, by class.
-- ns.Exclude("HUNTER", { "Eyes of the Beast", ... }) in Collections\Default
-- applies whatever the collection. A collection can add its own on top, for
-- characters following it: ns.Exclude("SHAMAN", { ... }, "Mikey").
ns.excluded = {}      -- [class] = set, every collection
ns.excludedBy = {}    -- [owner][class] = set, only that collection's followers
function ns.Exclude(class, spells, owner)
    local root = ns.excluded
    if owner then
        ns.excludedBy[owner] = ns.excludedBy[owner] or {}
        root = ns.excludedBy[owner]
    end
    local set = root[class] or {}
    for _, spell in ipairs(spells) do set[spell:lower()] = true end
    root[class] = set
end

local ICON = 134400 -- question mark; #showtooltip supplies the real icon
-- A collection entry's own `icon` (a texture name), for macros whose spells
-- #showtooltip can't show, such as pet spells (2026-11-03).
local function IconFor(def) return def.icon or ICON end
local MAX_BODY = 255

local function Print(...)
    print("|cff33ff99mikey-macros|r:", ...)
end

-- 0.2.51 (the 2026-11-30 macro review): the macro text as the game hands it back may differ from what was written
-- in carriage returns or trailing space. Every managed write compares through this, so such a difference can't
-- rewrite a macro on every pass. (EnsureGeneral and ~Toggle trimmed like this already; Refresh compared exactly.)
local function SameText(a, b)
    if type(a) ~= "string" or type(b) ~= "string" then return false end
    return (a:gsub("\r", ""):gsub("%s+$", "")) == (b:gsub("\r", ""):gsub("%s+$", ""))
end

-- 0.2.28 (Mikey, 2026-11-13: "no free character slots" with 12 empty): the Retail API keeps the limits in
-- Constants.MacroConsts (Blizzard_MacroUI reads them there; wow-ui-source), not the old globals, so on Forever
-- this fell back to Classic's 18. The constants first now, then the globals, then the old guess.
local function MacroConst(key)
    local c = Constants and Constants.MacroConsts
    return c and c[key]
end

local function AccountMax()
    return MacroConst("MAX_ACCOUNT_MACROS") or MAX_ACCOUNT_MACROS or 120
end

local function CharacterMax()
    return MacroConst("MAX_CHARACTER_MACROS") or MAX_CHARACTER_MACROS
        or (WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and 30 or 18)
end

-- A spellbook entry's real spell name, from its ID. The spellbook can show
-- another name: Call Pet (883) is listed as "Call <your pet's name>" (checked
-- on Classic Era 2026-11-03, Mikey's hunter), but macros and collections use
-- the real one.
local function RealName(id, shown)
    local name = id and ((GetSpellInfo and GetSpellInfo(id))
        or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)))
    return name or shown
end

-- Names (lowercased) of every spell in the player's spellbook that is actually
-- learned: no future spells, no off-spec spells. Both the name shown and the
-- real one count.
-- 0.2.50 (Mikey, 2026-11-30: a new druid got HT2, rank 2 Healing Touch, with only rank 1, and HT2 took Healing
-- Touch's bar button): a spell with a rank in the book also counts under "name(rank n)", as macros write it, so
-- a collection macro can `learn` a rank. Those ranked names never make generated macros (AutoCreate).
local function AddRanked(known, name, sub, value)
    if type(sub) == "string" and sub:lower():match("^rank %d+$") then
        local ranked = name .. "(" .. sub .. ")"
        known[ranked:lower()] = value and ranked or true
    end
end
-- 0.2.39 (performance, Mikey's ask, 2026-11-20): during one automatic run (Schedule) each spellbook read is made
-- once and shared (Refresh and AutoCreate both asked for it). Outside a run every call reads afresh.
local runCache                                      -- a table while a run is going, else nil
local function KnownSpells()
    if runCache and runCache.known then return runCache.known end
    local known = {}
    if runCache then runCache.known = known end
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then -- retail
        local bank = Enum.SpellBookSpellBank.Player
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if info then
                for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
                    if item and item.name and not item.isOffSpec
                        and item.itemType == Enum.SpellBookItemType.Spell then
                        known[item.name:lower()] = true
                        known[RealName(item.spellID, item.name):lower()] = true
                        AddRanked(known, item.name, item.subName)
                    end
                end
            end
        end
    else -- classic-based clients
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, count = GetSpellTabInfo(tab)
            for i = offset + 1, offset + count do
                local kind = GetSpellBookItemInfo(i, BOOKTYPE_SPELL)
                local name, sub, id = GetSpellBookItemName(i, BOOKTYPE_SPELL)
                if kind == "SPELL" and name then
                    known[name:lower()] = true
                    known[RealName(id, name):lower()] = true
                    AddRanked(known, name, sub)
                end
            end
        end
    end
    return known
end

-- 0.2.42 (Mikey's ask, 2026-11-24: his druid hit the character macro cap, "Instead of failing, I'd like future
-- macros to be generated into the General Tab with the Class prefix and then a shortened name"): once the
-- character tab is full, a new macro goes on the General (account) tab as "<class tag> <short name>", 16 characters
-- at most: "DR Rejuvenation", "DR MotW" (Mark of the Wild: too long, so its initials, as AutoName does). The addon
-- keeps it as its own: Refresh trims it to the spells you know, /mma sync and sync -n find it, /mma clear deletes
-- it. General macros are the account's, so every character of that class on the account sees (and keeps
-- rewriting) the same one; with two at different levels, the last refresh wins.
local CLASS_TAG = { DRUID = "DR", HUNTER = "HU", MAGE = "MA", PALADIN = "PA", PRIEST = "PR", ROGUE = "RO",
    SHAMAN = "SH", WARLOCK = "WL", WARRIOR = "WR", DEATHKNIGHT = "DK", MONK = "MO", DEMONHUNTER = "DH",
    EVOKER = "EV" }
local function GeneralTag()
    local _, class = UnitClass("player")
    return (CLASS_TAG[class] or (class or "??"):sub(1, 2)) .. " "
end
local function GeneralName(name)
    local tag = GeneralTag()
    local room = 16 - #tag
    if #name > room then
        local initials = ""
        for word in name:gsub("%s*%b()%s*$", ""):gmatch("[^%s%-]+") do initials = initials .. word:sub(1, 1) end
        name = #initials >= 2 and initials or name
    end
    return tag .. name:sub(1, room)
end

-- name -> index of this character's macros, plus how many there are (the character tab only). Since 0.2.42 the
-- table also holds this class's General-tab macros ("DR ..."), by their own names; look a macro up with Lookup.
local function CharacterMacros()
    local byName = {}
    local numAccount, numChar = GetNumMacros()
    local first = AccountMax() + 1
    for index = first, first + numChar - 1 do
        local name = GetMacroInfo(index)
        if name then byName[name] = index end
    end
    local tag = GeneralTag()
    for index = 1, numAccount or 0 do
        local name = GetMacroInfo(index)
        if name and name:sub(1, #tag) == tag and not byName[name] then byName[name] = index end
    end
    return byName, numChar
end

-- 0.2.42: the index of the macro the addon keeps under `name`: the character macro, else its General-tab one
local function Lookup(have, name) return have[name] or have[GeneralName(name)] end

-- 0.2.42: make a macro: on the character tab while it has room (count: how many it holds), else on the General
-- tab as GeneralName(name). Returns the name it was made under and whether it's a character macro; nil if both
-- tabs are full.
local function Make(name, icon, body, count)
    if count < CharacterMax() then
        CreateMacro(name, icon, body, true)
        return name, true
    end
    if (GetNumMacros()) < AccountMax() then
        local general = GeneralName(name)
        CreateMacro(general, icon, body, false)
        return general, false
    end
end

-- 0.2.42: "character 30 of 30, general 120 of 120", for the messages when both tabs are full
local function SlotsUsed()
    local numAccount, numChar = GetNumMacros()
    return ("character %d of %d, general %d of %d"):format(numChar or 0, CharacterMax(), numAccount or 0, AccountMax())
end

-- The spells that create a macro when learned: def.learn (one name or a list)
-- if given, else every spell in def.spells. def.spells is always the trimming
-- list; learn only narrows which of them make the macro appear. Lets a macro
-- that names several spells (finishers on modifiers) be made once, for its
-- main spell, instead of for each spell in it.
local function LearnSpells(def)
    if def.learn == nil then return def.spells end
    if type(def.learn) == "table" then return def.learn end
    return { def.learn }
end

local function IsLearned(def, known)
    for _, spell in ipairs(LearnSpells(def)) do
        if known[spell:lower()] then return true end
    end
    return false
end

-- Is a dagger in the main hand?
local function MainHandDagger()
    local id = GetInventoryItemID("player", INVSLOT_MAINHAND or 16)
    if not id then return false end
    local getInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, _, _, classID, subclassID = getInfo(id)
    return classID == 2 and subclassID == 15 -- Weapon, Dagger
end

-- The number of a shapeshift form or stance as [form:N] sees it, or nil if you
-- don't have it. Form numbers follow the stance bar, so they shift as forms are
-- learned (Cat Form is 2 before Aquatic Form, 3 after); a macro built with this
-- is rewritten when they change.
local function FormIndex(name)
    local low = name:lower()
    for i = 1, (GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) do
        local _, _, _, spellID = GetShapeshiftFormInfo(i)
        local formName = spellID and (
            (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID))
            or (GetSpellInfo and GetSpellInfo(spellID)))
        if formName and formName:lower() == low then return i end
    end
end

-- What a dynamic macro body can ask about the character.
local function Context(known)
    return {
        knows = function(spell) return known[spell:lower()] == true end,
        dagger = MainHandDagger(),
        form = FormIndex,
    }
end

-- Strip indentation and surrounding blank space so data files stay readable.
-- A spell name as the macro writes it, ready for lookup: no leading !, no
-- trailing (Rank n). "Earth Shock(Rank 1)" counts as Earth Shock.
local function BaseName(text)
    local name = text:match("^%s*!?%s*(.-)%s*$")
    return (name:gsub("%s*%(%s*[Rr]ank%s*%d+%s*%)$", ""))
end

-- Drop every clause (or whole /use, /cast or /castsequence line) naming one of
-- the macro's spells that isn't known yet. In a /castsequence, unknown spells
-- are dropped from the sequence; #showtooltip loses its clauses for unknown
-- spells the same way ("#showtooltip [mod:shift] Rupture; Eviscerate" before
-- Rupture is "#showtooltip Eviscerate"), and becomes a bare #showtooltip when
-- none are left. Anything not in def.spells is left alone.
local function KnownOnly(body, def, ctx)
    local tracked = {}
    for _, spell in ipairs(def.spells) do tracked[spell:lower()] = true end
    local function keep(text)
        local name = BaseName(text)
        return not tracked[name:lower()] or ctx.knows(name)
    end
    local out = {}
    for line in (body .. "\n"):gmatch("(.-)\n") do
        -- #showtooltip: drop clauses for spells you don't know yet
        local tip, arg = line:match("^(#[Ss][Hh][Oo][Ww][Tt][Oo][Oo][Ll][Tt][Ii][Pp])%s+(.-)%s*$")
        if tip and arg ~= "" then
            local kept = {}
            for clause in (arg .. ";"):gmatch("([^;]*);") do
                clause = clause:match("^%s*(.-)%s*$")
                if clause ~= "" then
                    local action = clause:match("^.*%]%s*(.-)$") or clause
                    if keep(action) then kept[#kept + 1] = clause end
                end
            end
            line = #kept > 0 and (tip .. " " .. table.concat(kept, "; ")) or tip
        end
        local cmd, rest = line:match("^(/%a+)%s+(.*)$")
        local lower = cmd and cmd:lower()
        if lower == "/use" or lower == "/cast" or lower == "/castsequence" then
            local kept = {}
            for clause in (rest .. ";"):gmatch("([^;]*);") do
                clause = clause:match("^%s*(.-)%s*$")
                if clause ~= "" then
                    -- split "[conditions] reset=x " from the action
                    local conds, action = clause:match("^(.*%])%s*(.-)$")
                    if not conds then conds, action = "", clause end
                    if lower == "/castsequence" then
                        local reset, list = action:match("^(reset=%S+)%s+(.*)$")
                        list = list or action
                        local spells = {}
                        for item in (list .. ","):gmatch("([^,]*),") do
                            item = item:match("^%s*(.-)%s*$")
                            if item ~= "" and keep(item) then spells[#spells + 1] = item end
                        end
                        if #spells > 0 then
                            local parts = {}
                            if conds ~= "" then parts[#parts + 1] = conds end
                            if reset then parts[#parts + 1] = reset end
                            parts[#parts + 1] = table.concat(spells, ", ")
                            kept[#kept + 1] = table.concat(parts, " ")
                        end
                    elseif keep(action) then
                        kept[#kept + 1] = clause
                    end
                end
            end
            if #kept > 0 then out[#out + 1] = cmd .. " " .. table.concat(kept, "; ") end
        else
            out[#out + 1] = line
        end
    end
    return table.concat(out, "\n")
end

local function Clean(def, ctx)
    local body = def.body
    if type(body) == "function" then body = body(ctx) end
    body = body:gsub("\r", ""):gsub("\n[ \t]+", "\n"):gsub("^%s+", ""):gsub("%s+$", "")
    return KnownOnly(body, def, ctx)
end

local function CharDB()
    MikeyMacrosCharDB = MikeyMacrosCharDB or {}
    return MikeyMacrosCharDB
end

-- 0.2.37: for Toggle.lua (~Toggle).
ns.Print, ns.CharDB, ns.CharacterMacros, ns.CharacterMax = Print, CharDB, CharacterMacros, CharacterMax

local Collections -- prints the installed collections; defined further down

-- The collection name matching `name` (any case), or nil.
local function FindCollection(name)
    for owner in pairs(ns.collections) do
        if owner:lower() == name:lower() then return owner end
    end
end

-- Whose list this character follows for `class`: the collection chosen with
-- /mma use, if it has the class. Nothing is followed until you opt in.
local function ActiveCollection(class)
    local chosen = CharDB().collection
    if chosen and ns.collections[chosen] and ns.collections[chosen][class] then return chosen end
end

-- The spells auto mode skips for this character: every collection's list plus
-- the followed collection's own.
local function Excluded(class)
    local set = {}
    for low in pairs(ns.excluded[class] or {}) do set[low] = true end
    local owner = ActiveCollection(class)
    local own = owner and ns.excludedBy[owner] and ns.excludedBy[owner][class]
    for low in pairs(own or {}) do set[low] = true end
    return set
end

-- This character's macro list and its owner (nil if no collection has the class).
local function ActiveList()
    local _, class = UnitClass("player")
    local owner = ActiveCollection(class)
    if owner then return ns.collections[owner][class], owner end
end

-- The Default collection's macros this character gets on top of the collection
-- it follows (on Default, ActiveList already has them): each one whose spells
-- and name the followed collection doesn't already have. A spell on the
-- followed collection's own exclude list counts as taken too: that collection
-- doesn't want a managed macro for it, so Default's is dropped as well.
local function DefaultList()
    local _, class = UnitClass("player")
    local defaults = ns.collections[DEFAULT] and ns.collections[DEFAULT][class]
    local list, owner = ActiveList()
    if not defaults or owner == DEFAULT then return {} end
    local taken = {}
    for _, def in ipairs(list or {}) do
        taken[def.name] = true
        for _, spell in ipairs(LearnSpells(def)) do taken[spell:lower()] = true end
    end
    local own = owner and ns.excludedBy[owner] and ns.excludedBy[owner][class]
    for low in pairs(own or {}) do taken[low] = true end
    local out = {}
    for _, def in ipairs(defaults) do
        local free = not taken[def.name]
        for _, spell in ipairs(LearnSpells(def)) do
            if taken[spell:lower()] then free = false end
        end
        if free then out[#out + 1] = def end
    end
    return out
end

-- Every collection macro this character gets, followed collection first, then
-- the Default collection's under it.
local function Definitions()
    local out = {}
    for _, def in ipairs(ActiveList() or {}) do out[#out + 1] = def end
    for _, def in ipairs(DefaultList()) do out[#out + 1] = def end
    return out
end

local function ClassList()
    local list, owner = ActiveList()
    if not list then
        local _, class = UnitClass("player")
        local chosen = CharDB().collection
        if chosen and ns.collections[chosen] then
            Print(chosen .. "'s collection has no " .. class:lower() .. " macros. Pick another with /mma use <name>:")
        else
            Print("this character doesn't follow a collection (auto mode makes its macros). To use one, /mma use <name>:")
        end
        Collections()
    end
    return list, owner
end

local function CanEdit()
    if InCombatLockdown() then
        Print("macros can't be changed in combat; try again after the fight.")
        return false
    end
    return true
end

-- Point you at the character macros in Blizzard's macro window. Until 0.2.8 this opened the window and clicked
-- its character tab from our code, which tainted the window: a later save there (switching tabs runs EditMacro)
-- was blocked and blamed on mikey-macros (ADDON_ACTION_BLOCKED, BugSack on wow1, 2026-11-05). Now it only says
-- so in chat (Mikey's call); a window you open yourself is untouched. Don't open Blizzard's windows from here.
local function ShowCharacterMacros()
    Print("open /macro, Character tab (General for the " .. GeneralTag() .. "ones), to put the new macros on your bars.")
end

-- Rewrite existing macros to match the data file and the spells you know
-- (keeps their action bar spots). Normally only changed bodies are rewritten;
-- force rewrites every macro.
local tooLongSaid = {}   -- 0.2.24: names already reported as too long this session

-- 0.2.31 (Mikey, 2026-11-14: his druids' Mark of the Wild and Thorns still had "[]"): generated helpful macros
-- made before 0.2.27 kept their old body, since generated macros are never rewritten. A character macro whose
-- body is exactly one an older AutoBody wrote (0.2.24's "[]" or 0.2.25's "[help,nodead] [@player]") gets the
-- current one; anything hand-edited, or a collection's macro (skip), is left alone. Keeps its bar spots.
local HELP_NOW = "#showtooltip\n/use [@mouseover,help,nodead] [@target,help,nodead] [@player] "
local HELP_OLD = {
    "^#showtooltip\n/use %[@mouseover,help,nodead%] %[%] ([^\n]+)$",
    "^#showtooltip\n/use %[@mouseover,help,nodead%] %[help,nodead%] %[@player%] ([^\n]+)$",
}
local function UpgradeGenerated(have, skip, updated)
    for name, index in pairs(have) do
        if not skip[name] then
            local _, icon, body = GetMacroInfo(index)
            body = body and body:gsub("\r", ""):gsub("%s+$", "")
            for _, pattern in ipairs(HELP_OLD) do
                local spell = body and body:match(pattern)
                if spell then
                    EditMacro(index, name, icon, HELP_NOW .. spell)
                    updated[#updated + 1] = name
                    break
                end
            end
        end
    end
end

local function Refresh(force)
    if InCombatLockdown() then return {} end
    local defs = Definitions()
    local have = CharacterMacros()
    local updated = {}
    local skip = {}
    for _, def in ipairs(defs) do skip[def.name], skip[GeneralName(def.name)] = true, true end
    UpgradeGenerated(have, skip, updated)
    if #defs == 0 then return updated end
    -- 0.2.68 (Mikey's ask, 2026-12-24: Maul to Feral Attack): an entry's old name (def.was) is renamed in place, so it
    -- keeps its bar spots. The game re-sorts macros by name, so they're looked up again after each.
    for _, def in ipairs(defs) do
        local old = def.was and not Lookup(have, def.name) and Lookup(have, def.was)
        if old then
            local _, icon, body = GetMacroInfo(old)
            EditMacro(old, have[def.was] and def.name or GeneralName(def.name), icon, body)
            have = CharacterMacros()
            Print("renamed the macro " .. def.was .. " to " .. def.name .. " (it should stay on your bars).")
        end
    end
    local ctx = Context(KnownSpells())
    for _, def in ipairs(defs) do
        local index = Lookup(have, def.name)         -- 0.2.42: or its General-tab copy
        if index then
            local body = Clean(def, ctx)
            if #body > MAX_BODY then
                -- 0.2.24 (Mikey, 2026-11-11): this used to be skipped silently (Backstab, once Ambush was known)
                if not tooLongSaid[def.name] then
                    tooLongSaid[def.name] = true
                    Print(("|cffff6060%s not updated|r: %d characters with the spells you know now, over 255.")
                        :format(def.name, #body))
                end
            else
                local name, icon, current = GetMacroInfo(index)
                -- a macro still on the question mark gets its entry's icon
                if force or not SameText(current, body) or (def.icon and icon == ICON) then
                    EditMacro(index, name, IconFor(def), body)   -- 0.2.42: its own name (a General one keeps its tag)
                    updated[#updated + 1] = name
                end
            end
        end
    end
    return updated
end

local function Update()
    if not ClassList() or not CanEdit() then return end
    local updated = Refresh(true)
    if #updated > 0 then
        Print("updated " .. #updated .. ": " .. table.concat(updated, ", "))
    else
        Print("everything already matches.")
    end
end

-- Auto mode ---------------------------------------------------------------------
-- With /mma auto on, every class spell this character learns from then on gets a
-- macro, by priority: the followed collection's macro for the spell, else the
-- Default collection's, else a generated one (see AutoBody), unless the spell
-- is excluded. /mma sync does the same for every spell you already know. Spells are matched by name, so
-- only a new spell (rank 1 or unranked) counts, never a higher rank. These
-- macros are yours: the addon never rewrites or clears them (one exception: an untouched old helpful body,
-- see UpgradeGenerated, 0.2.31).

-- Names (lowercase -> as shown) of the usable spells on the class tabs of the
-- spellbook: no General tab (Attack, racials, professions, mounts), no
-- passives, no off-spec or future spells. Real names (RealName), so Call Pet
-- gets the Pet macros, not a "Call <pet>" macro.
local function ClassSpells()
    if runCache and runCache.class then return runCache.class end
    local spells = {}
    if runCache then runCache.class = spells end
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then -- retail
        local bank = Enum.SpellBookSpellBank.Player
        for line = 2, C_SpellBook.GetNumSpellBookSkillLines() do -- line 1 is General
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if info and not info.isGuild and not (info.offSpecID and info.offSpecID ~= 0) then
                for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
                    if item and item.name and not item.isPassive and not item.isOffSpec
                        and item.itemType == Enum.SpellBookItemType.Spell then
                        local name = RealName(item.spellID, item.name)
                        spells[name:lower()] = name
                        AddRanked(spells, name, item.subName, true)   -- 0.2.50
                    end
                end
            end
        end
    else -- classic-based clients
        for tab = 2, GetNumSpellTabs() do -- tab 1 is General
            local _, _, offset, count = GetSpellTabInfo(tab)
            for i = offset + 1, offset + count do
                local kind = GetSpellBookItemInfo(i, BOOKTYPE_SPELL)
                local name, sub, id = GetSpellBookItemName(i, BOOKTYPE_SPELL)
                if kind == "SPELL" and name and not IsPassiveSpell(i, BOOKTYPE_SPELL) then
                    name = RealName(id, name)
                    spells[name:lower()] = name
                    AddRanked(spells, name, sub, true)   -- 0.2.50
                end
            end
        end
    end
    return spells
end

-- A macro name for a spell: the name itself, or its initials when it's longer
-- than 16 characters (Blessing of Might -> BoM).
-- 0.2.33 (Mikey, 2026-11-17: Forever's "Feral Charge (Cat)" became "FC("): a
-- bracketed tail is dropped from the name first ("Feral Charge"). The macro
-- body keeps the spell's full name.
local function AutoName(spell)
    spell = spell:gsub("%s*%b()%s*$", "")
    if #spell <= 16 then return spell end
    local initials = ""
    for word in spell:gmatch("[^%s%-]+") do initials = initials .. word:sub(1, 1) end
    return initials:sub(1, 16)
end

-- What the game says about a spell, on classic-based and retail clients alike.
local function SpellFacts(spell)
    local id, maxRange, harmful, helpful, repeating, desc, subtext
    -- Classic clients first: their C_Spell.GetSpellInfo swaps minRange and maxRange.
    if not GetSpellInfo and C_Spell and C_Spell.GetSpellInfo then -- retail
        local info = C_Spell.GetSpellInfo(spell)
        if not info then return {} end
        id, maxRange = info.spellID, info.maxRange
        harmful, helpful = C_Spell.IsSpellHarmful(id), C_Spell.IsSpellHelpful(id)
        repeating = C_Spell.IsAutoRepeatSpell and C_Spell.IsAutoRepeatSpell(id)
        desc = C_Spell.GetSpellDescription and C_Spell.GetSpellDescription(id)
        subtext = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
    else
        local _
        _, _, _, _, _, maxRange, id = GetSpellInfo(spell)
        if not id then return {} end
        harmful, helpful = IsHarmfulSpell(spell), IsHelpfulSpell(spell)
        repeating = IsAutoRepeatSpell(spell)
        desc = GetSpellDescription and GetSpellDescription(id)
        subtext = GetSpellSubtext and GetSpellSubtext(id)
    end
    desc, subtext = (desc or ""):lower(), (subtext or ""):lower()
    return {
        harmful = harmful and true or false,
        helpful = helpful and true or false,
        ranged = (maxRange or 0) > 6, -- melee reach is 5 yards
        -- only ever lands on your pet or demon (Mend Pet, Health Funnel, Dark Pact)
        petOnly = desc:find("your pet") ~= nil or desc:find("caster's pet") ~= nil
            or desc:find("summoned demon") ~= nil,
        -- a second press shouldn't switch it off: stances, forms, stealth, aspects,
        -- seals, auras, auto-repeat shots
        toggle = repeating and true or subtext:find("shapeshift") ~= nil
            or desc:find("until cancel") ~= nil
            or desc:find("only one [%a%s]- can be active") ~= nil
            or desc:find("only one [%a%s]- at a time") ~= nil
            or desc:find("only one [%a%s]- at any one time") ~= nil,
    }
end

-- The macro auto mode writes for a newly learned spell:
--   harmful        -> /startattack first
--   ranged harmful -> [@mouseover,harm,nodead] [] (mouseover, else target)
--   ranged helpful -> [@mouseover,help,nodead] [@target,help,nodead] [@player] (mouseover, else a friendly target,
--                     else you). 0.2.25: was "[]", which on Forever fell to the interact soft target (a friendly NPC
--                     in front of you, with SoftTargetInteract 3 for Forever Loot Sparkles) before self-cast (Mikey,
--                     2026-11-12: buffs went on NPCs; checked with SoftTargetInteract 0). 0.2.27: any clause without
--                     an @unit counts that NPC as your target, so 0.2.25's "[help,nodead]" didn't help; "@target"
--                     named skips it (Mikey, in game, 2026-11-13: "naming the target explicitly fixed it").
--   pet-only       -> no mouseover (the spell picks your pet itself)
--   toggles        -> ! so a second press doesn't cancel it
-- Hunters too: on Forever /startattack starts Auto Shot at range, as on Retail (Mikey, in game, 2026-11-05).
-- 0.2.4 gave a hunter's shots "/use !Auto Shot" instead, on Classic's rule that /startattack is melee; 0.2.6
-- took that back out.
local function AutoBody(spell)
    local f = SpellFacts(spell)
    local body = "#showtooltip\n"
    if f.harmful then body = body .. "/startattack\n" end
    local target = ""
    local ranged = f.ranged and not f.petOnly
    if ranged and f.harmful then
        target = "[@mouseover,harm,nodead] [] "
    elseif ranged and f.helpful then
        target = "[@mouseover,help,nodead] [@target,help,nodead] [@player] "
    end
    return body .. "/use " .. target .. (f.toggle and "!" or "") .. spell
end

-- Put each new macro on the action buttons holding the spell it was made for
-- (the starting spells at level 1; on retail, spells the game places as you
-- learn them). Empty buttons are never filled. Out of combat, empty cursor only.
-- Returns the names of the macros it placed.
-- General (account) macro swapped onto a new character's Attack button; made if missing.
-- Slot 16 is the main hand, so the button shows your weapon. The general macros
-- the addon handles start with ~ (Mikey, 2026-11-03).
local ATTACK_MACRO = "~Attack"
local ATTACK_BODY = "#showtooltip 16\n/startattack"
-- The Ranged macro: an enemy under the mouse becomes your target; with none,
-- a dead or friendly target is dropped and the nearest enemy picked (Mikey,
-- 2026-11-02). Then your target gets whatever the ranged slot (18) holds.
-- Account-wide like Attack, so nothing trims it: a clause for a weapon you
-- can't use is never reached.
local RANGED_MACRO = "~Ranged"
-- 0.2.18 (Mikey's ask, 2026-11-08): melee starts after the throw or shot, so you're swinging when it closes in.
-- Not with a wand: /startattack would swap the wand's Shoot for melee. To stay under the 255-character limit
-- (it came to 275), "/cleartarget [dead][help]" + "/targetenemy [noexists]" became one line,
-- "/targetenemy [noharm][dead]": no target, a friendly one or a dead one, and the nearest enemy is picked.
-- 0.2.22 put "!" on Shoot Bow, Gun and Crossbow; 0.2.23 (Mikey, 2026-11-11) took it off again: checked in game,
-- "!Shoot Crossbow" and "Shoot Crossbow" behave the same (a single shot, nothing to toggle). Only the wand's Shoot
-- repeats, so only it has "!". This is 0.2.18's body again (253 characters).
local RANGED_BODY = "#showtooltip 18\n/target [@mouseover,harm,nodead]\n/targetenemy [noharm][dead]\n"
    .. "/use [equipped:Thrown] Throw; [equipped:Bows] Shoot Bow; [equipped:Guns] Shoot Gun; [equipped:Crossbows] Shoot Crossbow; [equipped:Wands] !Shoot"
    .. "\n/startattack [noequipped:Wands]"
-- Where a brand-new character's Ranged goes on bar 1: "throw" (warriors and
-- rogues start with Throw) or a button number (wand users, Mikey 2026-11-02).
local RANGED_CLASSES = { WARRIOR = "throw", ROGUE = "throw", PRIEST = 2, MAGE = 2, WARLOCK = 2 }
-- ~RM, the raid marker macro (0.2.3-0.2.33), is gone in 0.2.34 (Mikey's ask, 2026-11-18): mikey-follow's leader
-- button marks the group on a right-click with the same /tm lines. A ~RM an account still has is left as it is.
-- The focus macro (0.2.7, Mikey's ask, 2026-11-05): the unit under the mouse becomes your focus, else your target.
-- For mikey-follow's Partner mode: a heal bot follows, assists and heals its focus. The focus is lost at every
-- reload and logout, so this is pressed once a session. /focus is the game's own command.
local FOCUS_MACRO = "~Focus"
-- 0.2.48 (the 2026-11-28 review): the empty [] took the soft target (a friendly NPC in front of you) with no mouseover
-- and no target, as mikey-follow 0.13.1 found in game. Now mikey-follow's own lines: clear, then focus only a living
-- mouseover, else a living target; nothing under the mouse and nothing targeted leaves no focus.
local FOCUS_BODY = "/clearfocus\n/focus [@mouseover,exists,nodead] mouseover; [@target,exists,nodead] target"
local FOCUS_ICON = 132212  -- ability_hunter_snipershot (Wowhead Forever's icon list, 2026-11-05)
-- The cancel macro (0.2.34, Mikey's ask, 2026-11-18): it was the account's own until now (PlaceCancel only put it
-- on bar 5). Off the mount, out of melee, the pet called back, then out of stealth, or out of the form when not
-- stealthed (so a prowling cat stays a cat: [nostealth] is read before the stealth lines take it off). Prowl is the
-- druid's stealth buff, Stealth the rogue's. The old "/cancelattack" (not a command) is gone.
-- 0.2.44 (Mikey's ask, 2026-11-26): Divine Shield and Divine Protection off too, before the aura line. 235 of the
-- 255 characters (179 before).
-- 0.2.45 (Mikey's ask, 2026-11-27): the "/use !Devotion Aura" line is gone. 215 characters.
-- 0.2.60 (Mikey's ask, 2026-12-22): Blessing of Protection off too.
-- 0.2.61 (Mikey's ask, 2026-12-22): Divine Shield and Divine Protection moved to the paladins' own macro
-- (PALADIN_CANCEL_BODY), Ice Block added. 216 of 255.
-- 0.2.75 (Mikey's ask, 2026-12-29: "cancel macro should cancel pack but not cheetah"): the Aspect of the Cheetah
-- line is gone; Pack is still cancelled. 182 of 255.
local CANCEL_BODY = "/dismount\n/stopattack\n/petfollow\n/cancelform [nostealth]\n/cancelaura Prowl\n/cancelaura Stealth\n"
    .. "/cancelaura Aspect of the Pack\n"
    .. "/cancelaura Ice Block\n/cancelaura Blessing of Protection"
local CANCEL_ICON = 136047   -- the icon the accounts' ~Cancel already wears
-- 0.2.61 (Mikey's ask, 2026-12-22: "it would wholly replace the general macro for paladins only"): the paladins' own,
-- a character macro kept by PaladinCancel. Only what can apply to a paladin: no pet, stealth or Ice Block, and no
-- /cancelform (an aura may count as a form). 143 characters.
local PALADIN_CANCEL_BODY = "/dismount\n/stopattack\n/cancelaura Aspect of the Pack\n/cancelaura Divine Shield\n"
    .. "/cancelaura Divine Protection\n/cancelaura Blessing of Protection"

local function SwapIntoBars(made)
    local placed = {}
    if #made == 0 or InCombatLockdown() or GetCursorInfo() then return placed end
    local bySpell = {}
    for _, m in ipairs(made) do
        if m.swap ~= false then bySpell[m.spell:lower()] = m.name end
    end
    for slot = 1, 180 do
        local kind, id = GetActionInfo(slot)
        if kind == "spell" and id then
            local spell = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id))
                or (GetSpellInfo and GetSpellInfo(id))
            local macro = spell and bySpell[spell:lower()]
            local index = macro and GetMacroIndexByName(macro)
            if index and index > 0 then
                PickupMacro(index)
                PlaceAction(slot) -- the spell comes back on the cursor
                ClearCursor()
                placed[macro] = true
            end
        end
    end
    return placed
end

-- Index of the general (account) macro called `name`, or 0. Unlike
-- GetMacroIndexByName, a character macro with the same name doesn't count.
local function GeneralMacroIndex(name)
    for index = 1, (GetNumMacros()) do
        if GetMacroInfo(index) == name then return index end
    end
    return 0
end

-- 0.2.51 (the 2026-11-30 macro review): the one write for a managed General macro (~Attack, ~Ranged, ~Focus,
-- ~Cancel, and Consumables.lua's ~Uhoh and ~Bandage). Made if missing; otherwise rewritten in place, so its bar
-- spots stay, and only when the text (or the given icon) differs. No icon: a new one gets the question mark (which
-- #showtooltip replaces) and an existing one keeps its own. Out of combat only (the game blocks macro edits).
-- Returns "made", "rewritten", "unchanged", "full" (no free General slot) or "combat".
-- 0.2.55 (Mikey's screenshot, 2026-12-04: ~Bandage held Silk Bandage but wore another bandage's icon): GetMacroInfo
-- hands back the icon #showtooltip is showing, not the one saved, so "keep its own" wrote the old bandage's picture
-- in as the macro's icon, and the game only swaps the icon of a question-mark macro. Given the question mark (ICON),
-- the icon can't be compared, so it's written once a session (that first write fixes an old frozen icon) and then
-- only when the text changes.
local pinned = {}
local function WriteGeneral(name, body, icon)
    if InCombatLockdown() then return "combat" end
    local index = GeneralMacroIndex(name)
    if index == 0 then
        if GetNumMacros() >= AccountMax() then return "full" end
        CreateMacro(name, icon or ICON, body, false)
        pinned[name] = true
        return "made"
    end
    local _, current, have = GetMacroInfo(index)
    if icon == ICON then
        if SameText(have, body) and pinned[name] then return "unchanged" end
        pinned[name] = true
    elseif SameText(have, body) and not (icon and current ~= icon) then
        return "unchanged"
    end
    EditMacro(index, name, icon or current, body)
    return "rewritten"
end
ns.WriteGeneral, ns.GeneralMacroIndex, ns.ICON = WriteGeneral, GeneralMacroIndex, ICON

-- The action slot behind bar 1's button `n` as the bar shows it now. A warrior
-- (always in a stance), a druid in a form or a rogue in stealth sees a bonus
-- page (slots 73 and up) there, not slots 1-12.
local function Bar1Slot(n)
    local offset = GetBonusBarOffset and GetBonusBarOffset() or 0
    if offset > 0 then return 72 + (offset - 1) * 12 + n end
    return n
end

-- A spell's name from its action-slot id, on any client.
local function ActionSpellName(kind, id)
    return kind == "spell" and id and ((C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id))
        or (GetSpellInfo and GetSpellInfo(id)))
end

-- The Ranged macro onto bar 1. `where` "throw": in place of the Throw spell if
-- it's there, else on the first empty button. A number: on that button if it's
-- empty. Nothing if it's already on bar 1; chat says so if there's no room.
local function PlaceRanged(where)
    local index = GeneralMacroIndex(RANGED_MACRO)
    if index == 0 or InCombatLockdown() or GetCursorInfo() then return end
    local throw, empty
    for n = 1, 12 do
        local slot = Bar1Slot(n)
        local kind, id = GetActionInfo(slot)
        if kind == "macro" and id == index then return end
        local name = ActionSpellName(kind, id)
        if not throw and name and name:lower() == "throw" then throw = slot end
        if not empty and not kind then empty = slot end
    end
    local slot
    if where == "throw" then
        slot = throw or empty
        if not slot then
            Print("bar 1 is full; drag the " .. RANGED_MACRO .. " macro onto your bar by hand.")
            return
        end
    else
        slot = Bar1Slot(where)
        if GetActionInfo(slot) then
            Print("bar 1 button " .. where .. " is taken; drag the " .. RANGED_MACRO .. " macro onto your bar by hand.")
            return
        end
    end
    PickupMacro(index)
    PlaceAction(slot) -- a Throw spell there comes back on the cursor
    ClearCursor()
end

-- The Attack macro onto ATTACK_SLOT, and the Attack spell off the rest of bar 1.
-- Out of combat, empty cursor only. A button 9 already holding something else is
-- left alone (said in chat), and then the Attack spell stays where it is too.
local ATTACK_SLOT = 9 -- bar 1, button 9 (7 until Mikey moved it, 2026-10-29)
local function PlaceAttack()
    local index = GetMacroIndexByName(ATTACK_MACRO)
    if index == 0 or InCombatLockdown() or GetCursorInfo() then return end
    local target = Bar1Slot(ATTACK_SLOT)
    local kind, id = GetActionInfo(target)
    local isAttackSpell = function(k, i)
        local name = ActionSpellName(k, i)
        return name and name:lower() == "attack"
    end
    local mine = kind == "macro" and id == index
    if kind and not mine and not isAttackSpell(kind, id) then
        Print("bar 1 button " .. ATTACK_SLOT .. " is taken; drag the " .. ATTACK_MACRO .. " macro onto your bar by hand.")
        return
    end
    if not mine then
        PickupMacro(index)
        PlaceAction(target)
        ClearCursor()
    end
    for n = 1, 12 do
        local slot = Bar1Slot(n)
        if slot ~= target and isAttackSpell(GetActionInfo(slot)) then
            PickupAction(slot)
            ClearCursor()
        end
    end
end

-- The ~Cancel macro onto MultiBar5's button 4 (MULTIACTIONBAR5BUTTON4, slot 148)
-- for a brand-new character (Mikey, 2026-11-03). Made at login when missing
-- since 0.2.34 (EnsureGeneral; the account's own before). A taken button is left alone
-- (said in chat). Out of combat, empty cursor only.
local CANCEL_MACRO = "~Cancel"
-- 0.2.61: a paladin's bars get "~Cancel Paladin" instead. Its own name, since macros are looked up by name.
local PALADIN_CANCEL = "~Cancel Paladin"

-- What this character's cancel button should hold: a paladin's own macro once it's made, else the general one
local function CancelIndex()
    local _, class = UnitClass("player")
    local own = class == "PALADIN" and CharacterMacros()[PALADIN_CANCEL]
    return own or GeneralMacroIndex(CANCEL_MACRO), own and true or false
end

-- 0.2.61: every bar button holding the general ~Cancel gets the paladin's own (each login and /mma bar, so one
-- dragged on later is swapped too). By the button's macro name, not its id. Out of combat, empty cursor only.
local function SwapPaladinCancel()
    local index, own = CancelIndex()
    if not own or InCombatLockdown() or GetCursorInfo() then return end
    local text = (C_ActionBar and C_ActionBar.GetActionText) or GetActionText
    if not text then return end
    local swapped = 0
    for slot = 1, 180 do
        if GetActionInfo(slot) == "macro" and text(slot) == CANCEL_MACRO then
            PickupMacro(index)
            PlaceAction(slot) -- the general one comes back on the cursor
            ClearCursor()
            swapped = swapped + 1
        end
    end
    if swapped > 0 then Print(PALADIN_CANCEL .. " took " .. CANCEL_MACRO .. "'s place on your bars.") end
end

-- 0.2.61: make or rewrite the paladin's cancel macro, as EnsureGeneral does the general ones, then swap it onto the
-- bars. A character macro only; with that tab full, chat says so and the general ~Cancel stays.
local function PaladinCancel()
    local _, class = UnitClass("player")
    if class ~= "PALADIN" or InCombatLockdown() then return end
    local have, count = CharacterMacros()
    local index = have[PALADIN_CANCEL]
    if index then
        local _, icon, body = GetMacroInfo(index)
        if not SameText(body, PALADIN_CANCEL_BODY) or icon ~= CANCEL_ICON then
            EditMacro(index, PALADIN_CANCEL, CANCEL_ICON, PALADIN_CANCEL_BODY)
            Print("updated " .. PALADIN_CANCEL .. ".")
        end
    elseif count < CharacterMax() then
        CreateMacro(PALADIN_CANCEL, CANCEL_ICON, PALADIN_CANCEL_BODY, true)
        Print("new character macro: " .. PALADIN_CANCEL)
    else
        Print("|cffff6060no free character slots|r for " .. PALADIN_CANCEL .. "; " .. CANCEL_MACRO
            .. " doesn't drop Divine Shield or Divine Protection.")
    end
    SwapPaladinCancel()
end

local function PlaceCancel()
    local index, own = CancelIndex()
    if index == 0 or InCombatLockdown() or GetCursorInfo() then return end
    local button = _G.MultiBar5Button4
    local slot = button and button.action or 148
    local kind, id = GetActionInfo(slot)
    if kind == "macro" and id == index then return end
    if kind then
        Print("bar 5 button 4 is taken; drag the " .. (own and PALADIN_CANCEL or CANCEL_MACRO) .. " macro onto your bar by hand.")
        return
    end
    PickupMacro(index)
    PlaceAction(slot)
    ClearCursor()
end

-- Account macros placed by KEY rather than by bar position (0.2.20, Mikey's ask, 2026-11-09: "can you always
-- place To the Face to the 0 binding"). Each is the account's own general macro, never made here: no macro, nothing
-- happens. The key is looked up at run time (GetBindingAction), so the macro follows the key if it's ever rebound;
-- the button's slot comes from the button itself (bar 1 through Bar1Slot, for stance and stealth pages).
-- A taken button is left alone (said in chat). Out of combat, empty cursor only.
local KEY_MACROS = {
    { macro = "To the Face", key = "0" },
}
-- binding command prefix -> the button frames' name prefix and the bar's first slot minus 1 (when the frame is gone)
local BAR_BUTTONS = {
    MULTIACTIONBAR1BUTTON = { "MultiBarBottomLeftButton", 60 }, MULTIACTIONBAR2BUTTON = { "MultiBarBottomRightButton", 48 },
    MULTIACTIONBAR3BUTTON = { "MultiBarRightButton", 24 }, MULTIACTIONBAR4BUTTON = { "MultiBarLeftButton", 36 },
    MULTIACTIONBAR5BUTTON = { "MultiBar5Button", 144 }, MULTIACTIONBAR6BUTTON = { "MultiBar6Button", 156 },
    MULTIACTIONBAR7BUTTON = { "MultiBar7Button", 168 },
}
-- the action slot a key's button shows now, or nil (and why) when the key isn't on an action button
local function KeySlot(key)
    local command = GetBindingAction and GetBindingAction(key)
    if not command or command == "" then return nil, "isn't bound" end
    local n = tonumber(command:match("^ACTIONBUTTON(%d+)$"))
    if n then return Bar1Slot(n) end
    local prefix, num = command:match("^(MULTIACTIONBAR%dBUTTON)(%d+)$")
    local bar = prefix and BAR_BUTTONS[prefix]
    if not bar then return nil, "is bound to " .. command .. ", not an action button" end
    num = tonumber(num)
    local button = _G[bar[1] .. num]
    local slot = button and type(button.action) == "number" and button.action or (bar[2] + num)
    return slot
end
local function PlaceKeyMacros()
    if InCombatLockdown() or GetCursorInfo() then return end
    for _, e in ipairs(KEY_MACROS) do
        local index = GeneralMacroIndex(e.macro)
        if index ~= 0 then
            local slot, why = KeySlot(e.key)
            if not slot then
                Print(("the %s key %s; %s not placed."):format(e.key, why, e.macro))
            else
                local kind, id = GetActionInfo(slot)
                if not (kind == "macro" and id == index) then
                    if kind then
                        Print(("the %s key's button is taken; drag the %s macro onto it by hand."):format(e.key, e.macro))
                    else
                        PickupMacro(index)
                        PlaceAction(slot)
                        ClearCursor()
                    end
                end
            end
        end
    end
end

-- The general (account) macros, whatever the class (2026-11-02, Mikey's call): ~Attack, ~Ranged, ~Focus (0.2.7),
-- ~Cancel (0.2.34); ~RM 0.2.3-0.2.33. Made at login when missing, so a deleted one comes back.
-- 0.2.34 (Mikey's ask, 2026-11-18): fully managed. Once per login each is rewritten to the body here if it differs,
-- and to its icon here if it has one; a hand edit doesn't last (change it here instead). Until 0.2.34 an existing
-- one was left alone unless it had exactly a body this addon wrote before. Rewritten in place, so bar spots stay.
-- An entry's third value is its icon. ICON is the question mark, which #showtooltip replaces.
-- 0.2.70 (Mikey, 2026-12-25: a thrown weapon, but ~Ranged showed a crossbow): ~Attack and ~Ranged had no icon here,
-- so a text rewrite saved the weapon's picture showing at the time, as ~Bandage's did (see WriteGeneral).
local GUARANTEED = { { ATTACK_MACRO, ATTACK_BODY, ICON }, { RANGED_MACRO, RANGED_BODY, ICON },
    { FOCUS_MACRO, FOCUS_BODY, FOCUS_ICON },
    { "~Cancel", CANCEL_BODY, CANCEL_ICON } }
local function EnsureGeneral()
    for _, m in ipairs(GUARANTEED) do
        local name = m[1]
        local index = GeneralMacroIndex(name)
        local same = index > 0 and SameText(GetMacroBody(index), m[2])   -- only the question mark written: say nothing
        local result = WriteGeneral(name, m[2], m[3])   -- 0.2.51: the shared write
        if result == "made" then Print("new general macro: " .. name)
        elseif result == "rewritten" and not same then Print("updated general macro: " .. name)
        elseif result == "full" then Print("|cffff6060no free general slots|r for the " .. name .. " macro") end
    end
end

-- /mma bar (Mikey, 2026-11-04, Forever launch night): the brand-new character's bar placement (~Attack, ~Ranged
-- for RANGED_CLASSES, ~Cancel) on demand. On launch night the general macros were restored after some characters'
-- first login, which reordered them; bars point at a general macro by its place in the list, so the placed
-- buttons showed the wrong macro and AutoCreate never places twice. Safe to repeat: each Place* skips a button
-- that already holds its macro, and leaves a taken one alone with a chat message.
local function PlaceBar()
    if InCombatLockdown() then Print("not in combat; try /mma bar again after the fight.") return end
    if GetCursorInfo() then Print("empty the cursor first, then /mma bar again.") return end
    EnsureGeneral()
    PaladinCancel()                                   -- 0.2.61
    local _, class = UnitClass("player")
    PlaceAttack()
    if RANGED_CLASSES[class] then PlaceRanged(RANGED_CLASSES[class]) end
    PlaceCancel()
    PlaceKeyMacros()                                  -- 0.2.20: To the Face on the 0 key
    Print("bar macros placed: " .. ATTACK_MACRO .. (RANGED_CLASSES[class] and (", " .. RANGED_MACRO) or "")
        .. ", " .. CANCEL_MACRO .. ", To the Face (any button that was taken is named above).")
end

local function AutoCreate()
    local db = CharDB()
    if db.auto == false or InCombatLockdown() then return end -- on unless switched off
    local current = ClassSpells()
    local brandNew = false
    if not db.autoKnown then
        -- First time the addon sees this character: a brand-new (level 1) one gets
        -- macros for its starting spells; an existing one is left as it is.
        if UnitLevel("player") > 1 then
            if not next(current) then return end -- spellbook not loaded yet; try again later
            db.autoKnown = {}
            for low in pairs(current) do db.autoKnown[low] = true end
            return
        end
        db.autoKnown = {}
        brandNew = true
    end
    local known = db.autoKnown
    -- Collection macros by the spells that make them (followed collection first,
    -- then Default's). A spell can make several macros (e.g. Summon Voidwalker
    -- gates both pet-spell macros); learning it makes all of them. A spell on a
    -- collection macro you have (as a modifier or sequence step, not the spell
    -- it's made for) is covered: no generated macro of its own. Until that
    -- macro exists, the spell gets one as usual.
    local defs, covered, ctx = {}, {}, nil
    for _, def in ipairs(Definitions()) do
        if IsLearned(def, current) then
            for _, spell in ipairs(def.spells) do covered[spell:lower()] = true end
        end
        for _, spell in ipairs(LearnSpells(def)) do
            local low = spell:lower()
            defs[low] = defs[low] or {}
            table.insert(defs[low], def)
        end
    end
    local _, class = UnitClass("player")
    local excluded = Excluded(class)
    local have, count = CharacterMacros()
    local created, full, skipped, longs = {}, {}, {}, {}
    local made = {} -- { name = macro, spell = the spell just learned }, for SwapIntoBars
    local spellsInOrder = {}
    for low, name in pairs(current) do
        if not known[low] then
            if low:find("(rank ", 1, true) and not defs[low] then
                known[low] = true -- 0.2.50: a ranked name only makes a collection macro that learns it
            elseif excluded[low] and not defs[low] then -- a macro you follow still wins
                known[low] = true -- reported once, never made
                skipped[#skipped + 1] = name
            else
                spellsInOrder[#spellsInOrder + 1] = name
            end
        end
    end
    table.sort(skipped)
    table.sort(spellsInOrder)
    for _, spell in ipairs(spellsInOrder) do
        known[spell:lower()] = true -- remembered either way, so it's only ever handled once
        local list = defs[spell:lower()]
        if list then
            for _, def in ipairs(list) do
                if Lookup(have, def.name) then
                    -- already made (for another of its spells); Refresh keeps it current
                else
                    ctx = ctx or Context(KnownSpells())
                    local body = Clean(def, ctx)
                    -- 0.2.48 (the 2026-11-28 review): the 255-character check Refresh and Sync already make
                    local as, inChar
                    if #body > MAX_BODY then
                        longs[#longs + 1] = def.name
                    else
                        as, inChar = Make(def.name, IconFor(def), body, count)   -- 0.2.42: General when full
                    end
                    if #body > MAX_BODY then
                        -- reported below; not made
                    elseif not as then
                        full[#full + 1] = spell
                    else
                        have[as] = true
                        if inChar then count = count + 1 end
                        created[#created + 1] = as
                        -- swap onto the spell's buttons only if the macro casts it
                        -- (not a pet-spell macro gated on Summon Voidwalker)
                        local swap = body:lower():find(spell:lower(), 1, true) ~= nil
                        made[#made + 1] = { name = as, spell = spell, swap = swap }
                    end
                end
            end
        elseif covered[spell:lower()] then
            -- on another collection macro (a modifier or sequence step): no macro of its own
        else
            local name = AutoName(spell)
            if Lookup(have, name) then
                local n = 2 -- name taken (e.g. two spells with the same initials)
                while Lookup(have, name:sub(1, 15) .. n) do n = n + 1 end
                name = name:sub(1, 15) .. n
            end
            local as, inChar = Make(name, ICON, AutoBody(spell), count)   -- 0.2.42: General when full
            if not as then
                full[#full + 1] = spell
            else
                have[as] = true
                if inChar then count = count + 1 end
                made[#made + 1] = { name = as, spell = spell }
                created[#created + 1] = (as == spell) and spell or (as .. " (" .. spell .. ")")
            end
        end
    end
    -- Anything that didn't land on a bar: chat says to open the macro window and drag it there (0.2.8).
    local placed = SwapIntoBars(made)
    for _, m in ipairs(made) do
        if not placed[m.name] then
            ShowCharacterMacros()
            break
        end
    end
    -- A brand-new character gets the general (account) macro "~Attack" on bar 1
    -- button 9 (EnsureGeneral has made it by now). The game's own Attack spell is
    -- cleared from bar 1, so ~Attack lives only on button 9 (Mikey's layout,
    -- 2026-10-29). Warriors and rogues also get "~Ranged", in place of Throw;
    -- priests, mages and warlocks get it on button 2 (see RANGED_CLASSES).
    -- Every class gets "~Cancel" on bar 5 button 4, and "To the Face" on the 0 key's button (0.2.20).
    if brandNew then
        PlaceAttack()
        if RANGED_CLASSES[class] then PlaceRanged(RANGED_CLASSES[class]) end
        PlaceCancel()
        PlaceKeyMacros()
    end
    if #created > 0 then Print("new spell macro: " .. table.concat(created, ", ")) end
    if #skipped > 0 then Print("no macro (excluded): " .. table.concat(skipped, ", ")) end
    if #longs > 0 then   -- 0.2.48
        Print("|cffff6060over 255 characters|r, not made: " .. table.concat(longs, ", "))
    end
    if #full > 0 then
        Print("|cffff6060no free macro slots|r (" .. SlotsUsed() .. ") for new spell macros: " .. table.concat(full, ", "))
    end
end

-- /mma sync: what auto mode would have made for every spell you already know
-- (collection macro, else Default's, else generated unless excluded; generated
-- only while auto mode is on). With all, collection macros for spells not
-- learned yet are created too, as placeholders. Existing macros are left alone.
local function Sync(all)
    if not CanEdit() then return end
    local known = KnownSpells()
    local ctx = Context(known)
    local have, count = CharacterMacros()
    local created, full, tooLong, covered = {}, {}, {}, {}
    local function add(name, body, label, icon)
        if #body > MAX_BODY then
            tooLong[#tooLong + 1] = name
            return
        end
        local as, inChar = Make(name, icon or ICON, body, count)   -- 0.2.42: General when full
        if not as then
            full[#full + 1] = name
        else
            have[as] = true
            if inChar then count = count + 1 end
            created[#created + 1] = (as == name) and (label or name) or (as .. " (" .. (label or name) .. ")")
        end
    end
    for _, def in ipairs(Definitions()) do
        if all or IsLearned(def, known) then
            for _, spell in ipairs(def.spells) do covered[spell:lower()] = true end
            if not Lookup(have, def.name) then add(def.name, Clean(def, ctx), nil, def.icon) end
        end
    end
    if CharDB().auto ~= false then
        local _, class = UnitClass("player")
        local excluded = Excluded(class)
        local spells = {}
        for low, name in pairs(ClassSpells()) do
            -- 0.2.80: never a ranked name ("Seal of Light(Rank 1)"): the lists hold plain names, so it got past them
            if not low:find("(rank ", 1, true) and not covered[low] and not excluded[low] then
                spells[#spells + 1] = name
            end
        end
        table.sort(spells)
        for _, spell in ipairs(spells) do
            local name = AutoName(spell)
            if not Lookup(have, name) then
                add(name, AutoBody(spell), (name == spell) and spell or (name .. " (" .. spell .. ")"))
            end
        end
    end
    if #created > 0 then
        Print("created " .. #created .. ": " .. table.concat(created, ", "))
    else
        Print("nothing new to create.")
    end
    if #full > 0 then
        Print("|cffff6060no free macro slots|r (" .. SlotsUsed() .. ") for: " .. table.concat(full, ", "))
    end
    if #tooLong > 0 then
        Print("|cffff6060over 255 characters, skipped|r: " .. table.concat(tooLong, ", "))
    end
    return true
end

-- /mma sync -n <name> (0.2.12, Mikey's ask, 2026-11-07): just the one macro of that name (any case), through the
-- same fall-through as sync: the followed collection's macro, else Default's, else the generated one for a class
-- spell (auto mode on, not excluded, not covered by a collection macro you'd have). Made if missing; if you have
-- it, rewritten to the current body (that's why you'd name it), keeping its bar spots. Learned spells only, as
-- plain sync. Returns true when it made one (for the macro-window hint).
local function SyncOne(wanted)
    if not CanEdit() then return end
    if wanted == "" then Print("which macro? /mma sync -n <name>") return end
    local low = wanted:lower()
    local known = KnownSpells()
    local ctx = Context(known)
    local have, count = CharacterMacros()
    local name, body, icon, notLearned
    local covered = {}
    for _, def in ipairs(Definitions()) do
        local learned = IsLearned(def, known)
        if learned then
            for _, spell in ipairs(def.spells) do covered[spell:lower()] = true end
        end
        if not name and def.name:lower() == low then
            if learned then
                name, body, icon = def.name, Clean(def, ctx), IconFor(def)
            else
                notLearned = def.name
            end
        end
    end
    if not name and CharDB().auto ~= false then
        local _, class = UnitClass("player")
        local excluded = Excluded(class)
        for spellLow, spell in pairs(ClassSpells()) do
            if not spellLow:find("(rank ", 1, true)   -- 0.2.80, as in Sync
                and AutoName(spell):lower() == low and not covered[spellLow] and not excluded[spellLow] then
                name, body = AutoName(spell), AutoBody(spell)
                break
            end
        end
    end
    if not name then
        if notLearned then
            Print(notLearned .. ": none of its spells are learned yet (/mma sync all makes it as a placeholder).")
        else
            Print("no macro called \"" .. wanted .. "\" for this character (/mma list shows them).")
        end
        return
    end
    if #body > MAX_BODY then
        Print("|cffff6060over 255 characters, skipped|r: " .. name)
        return
    end
    local index = Lookup(have, name)                 -- 0.2.42: or its General-tab copy
    if index then
        local own, current = GetMacroInfo(index)
        EditMacro(index, own, icon or current, body)
        Print("rewrote " .. own .. ".")
        return
    end
    local as = Make(name, icon or ICON, body, count) -- 0.2.42: General when full
    if not as then
        Print("|cffff6060no free macro slots|r (" .. SlotsUsed() .. ") for: " .. name)
        return
    end
    Print("created " .. as .. ".")
    return true
end

-- /mma auto [on|off]
local function Auto(arg)
    local db = CharDB()
    arg = (arg or ""):lower()
    if arg == "on" then
        db.auto = true
        db.autoKnown = {}
        for low in pairs(ClassSpells()) do db.autoKnown[low] = true end -- what you know now is left alone
        Print("auto mode |cff60ff60on|r: each new class spell you learn gets its own macro (unless your collection has one).")
    elseif arg == "off" then
        db.auto = false
        Print("auto mode |cffff6060off|r. Macros it made are kept.")
    else
        Print("auto mode is " .. (db.auto ~= false and "|cff60ff60on|r" or "|cffff6060off|r") .. ". /mma auto on, /mma auto off.")
    end
end

-- A brand-new (level 1) character starts on the Default collection.
-- Characters set up before collections were opt-in followed one by default. If
-- this character has never chosen, but already has a collection's macros, it
-- keeps following that collection (Mikey's first).
local function Adopt()
    local db = CharDB()
    if db.collection or db.adopted then return end
    local have, numChar = CharacterMacros()
    if numChar == 0 then
        if UnitLevel("player") == 1 then db.collection, db.adopted = DEFAULT, true end
        return -- otherwise nothing to go on (or macros not loaded yet); check again later
    end
    db.adopted = true
    local _, class = UnitClass("player")
    local owners = {}
    for owner, c in pairs(ns.collections) do
        if c[class] then owners[#owners + 1] = owner end
    end
    table.sort(owners, function(a, b)
        if a == PREFERRED or b == PREFERRED then return a == PREFERRED end
        return a < b
    end)
    for _, owner in ipairs(owners) do
        for _, def in ipairs(ns.collections[owner][class]) do
            if have[def.name] then
                db.collection = owner
                Print("this character keeps following |cffffd040" .. owner .. "|r's collection (/mma use none to stop).")
                return
            end
        end
    end
end

-- A spell shouldn't be both excluded and part of a macro in the same
-- collection's file (the followed collection's macros against its own exclude
-- list; Default's against Default's). A followed collection's macro for a
-- spell Default excludes is a deliberate override, not a conflict. Said once
-- per session in chat, so the data files can be fixed.
local conflictsChecked = false
local function CheckConflicts()
    if conflictsChecked then return end
    conflictsChecked = true
    local _, class = UnitClass("player")
    local function check(defs, owner, excluded)
        if not excluded then return end
        for _, def in ipairs(defs) do
            for _, spell in ipairs(def.spells) do
                if excluded[spell:lower()] then
                    Print("|cffff6060conflict|r: " .. spell .. " is excluded but is in "
                        .. owner .. "'s " .. def.name .. " macro.")
                end
            end
        end
    end
    local list, owner = ActiveList()
    if list then
        local own = ns.excludedBy[owner] and ns.excludedBy[owner][class]
        if owner == DEFAULT then own = ns.excluded[class] end
        check(list, owner, own)
    end
    check(DefaultList(), DEFAULT, ns.excluded[class])
end

-- Keep macros current as spells, forms (form numbers) and the main-hand weapon change.
-- Changes wait until combat ends.
-- 0.2.39 (performance, Mikey's ask, 2026-11-20): a run first takes a fingerprint of what the macros depend on (your
-- spell IDs, your shapeshift forms, the main-hand item, the collection you follow and auto mode) and does nothing
-- when it matches the last run's. SPELLS_CHANGED comes often on the Retail API, and form and stealth shifts used
-- to redo the whole rebuild each time. Full runs, whatever the fingerprint:
--   * the first run of each login or /reload that finds your spellbook (an empty one at login keeps them full);
--   * after a level-up or a spell learned (PLAYER_LEVEL_UP, LEARNED_SPELL_IN_TAB);
--   * /mma update, sync and resync, which don't go through here.
-- So a change the fingerprint misses lasts until the next of those at most. A form event whose forms didn't change
-- (going into or out of stealth or a form) isn't even scheduled. /mma check shows the fingerprint and the last run.
local pending = false
local ensured = false -- EnsureGeneral runs once per login
local forceFull = true                               -- until a run has found your spellbook this session
local lastPrint, lastForms, lastRun = nil, nil, "none yet"
local events = CreateFrame("Frame")

local function FormPrint()
    local parts = {}
    for i = 1, (GetNumShapeshiftForms and GetNumShapeshiftForms() or 0) do
        local _, _, _, spellID = GetShapeshiftFormInfo(i)
        parts[#parts + 1] = tostring(spellID)
    end
    return table.concat(parts, ",")
end

-- spell IDs as a count and two sums (a new rank changes its ID, so the sums), or 0 when the book isn't loaded
local function SpellPrint()
    local count, sum, weighted = 0, 0, 0
    local function add(id)
        if type(id) ~= "number" then return end
        count = count + 1
        sum = sum + id
        weighted = (weighted + id * count) % 2147483647
    end
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then -- retail
        local bank = Enum.SpellBookSpellBank.Player
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if info then
                for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    if C_SpellBook.GetSpellBookItemType then
                        local _, id = C_SpellBook.GetSpellBookItemType(i, bank)
                        add(id)
                    else
                        local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
                        add(item and item.spellID)
                    end
                end
            end
        end
    elseif GetNumSpellTabs then -- classic-based clients
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, n = GetSpellTabInfo(tab)
            for i = offset + 1, offset + n do
                local _, id = GetSpellBookItemInfo(i, BOOKTYPE_SPELL)
                add(id)
            end
        end
    end
    return count, ("%d:%d:%d"):format(count, sum, weighted)
end

local function Fingerprint()
    local count, spells = SpellPrint()
    local db = CharDB()
    local mainHand = GetInventoryItemID("player", INVSLOT_MAINHAND or 16) or 0
    return count, table.concat({ spells, FormPrint(), tostring(mainHand), tostring(db.collection),
        tostring(db.auto ~= false) }, "|")
end

local function Schedule()
    if pending then return end
    pending = true
    C_Timer.After(0.5, function()
        if InCombatLockdown() then return end -- PLAYER_REGEN_ENABLED retries
        pending = false
        local count, fp = Fingerprint()
        lastForms = FormPrint()
        if not forceFull and fp == lastPrint then
            lastRun = ("skipped at %.0f (nothing changed)"):format(GetTime())
            return
        end
        lastRun = ("%s at %.0f"):format(forceFull and "full run" or "run (fingerprint changed)", GetTime())
        lastPrint = fp
        if count > 0 then forceFull = false end      -- an empty book at login: the next run is full too
        runCache = {}
        -- the shared reads end with the run, even if a step errors (then the error is reported as usual)
        local ok, err = pcall(function()
            local first = not ensured
            if first then
                ensured = true
                EnsureGeneral()
            end
            Adopt()
            if first then PaladinCancel() end   -- 0.2.61: after Adopt, which reads "no character macros" as brand new
            CheckConflicts()
            Refresh()
            AutoCreate()
        end)
        runCache = nil
        if not ok then lastPrint = nil; geterrorhandler()(err) end   -- a failed run: the next one runs again
    end)
end
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("UPDATE_SHAPESHIFT_FORMS")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
pcall(events.RegisterEvent, events, "PLAYER_LEVEL_UP")        -- 0.2.39: full runs
pcall(events.RegisterEvent, events, "LEARNED_SPELL_IN_TAB")
events:SetScript("OnEvent", function(_, event, slot)
    if event == "PLAYER_EQUIPMENT_CHANGED" and slot ~= (INVSLOT_MAINHAND or 16) then return end
    if event == "PLAYER_REGEN_ENABLED" then
        if not pending then return end
        pending = false
    end
    if event == "PLAYER_LOGIN" or event == "PLAYER_LEVEL_UP" or event == "LEARNED_SPELL_IN_TAB" then
        forceFull = true
    end
    -- 0.2.39: stealth or a form going on or off fires this too; only a change in which forms you have matters
    if event == "UPDATE_SHAPESHIFT_FORMS" and not pending and not forceFull and lastForms ~= nil
        and FormPrint() == lastForms then
        return
    end
    Schedule()
end)

-- /mma check (0.2.39): the fingerprint and what the last automatic run did
local function Check()
    local count, fp = Fingerprint()
    Print(("last run: %s. Next run: %s."):format(lastRun, forceFull and "full"
        or (fp == lastPrint and "would skip (nothing changed)" or "would run (fingerprint changed)")))
    Print(("fingerprint: %d spells | %s"):format(count, fp))
end

-- Delete this character's macros whose names appear in any collection's list
-- for its class (Mikey's, Ulako's, ...). Anything else (e.g. a macro called
-- "test") is kept, as are general (account) macros. A hand-made macro that
-- happens to share a name with a collection macro is deleted too.
-- /mma clear -a: every character macro, whatever made it, after a Yes/No popup.
StaticPopupDialogs.MIKEYMACROS_CLEAR_ALL = {
    text = "Delete all %d of this character's macros, hand-made ones too?",
    button1 = YES,
    button2 = NO,
    OnAccept = function()
        if not CanEdit() then return end
        local _, numChar = GetNumMacros()
        local first = AccountMax() + 1
        for index = first + numChar - 1, first, -1 do DeleteMacro(index) end
        Print("deleted all " .. numChar .. " character macros. /mma sync makes yours again.")
    end,
    showAlert = true,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function Clear(all)
    if not CanEdit() then return end
    if all then
        local _, numChar = GetNumMacros()
        StaticPopup_Show("MIKEYMACROS_CLEAR_ALL", numChar)
        return
    end
    local _, class = UnitClass("player")
    local names = {}
    for _, c in pairs(ns.collections) do
        for _, def in ipairs(c[class] or {}) do
            names[def.name], names[GeneralName(def.name)] = true, true   -- 0.2.42: its General-tab copy too
        end
    end
    local have = CharacterMacros()
    local indexes = {}
    for name, index in pairs(have) do
        if names[name] then indexes[#indexes + 1] = index end
    end
    table.sort(indexes, function(x, y) return x > y end) -- highest first, so indexes stay valid
    for _, index in ipairs(indexes) do DeleteMacro(index) end
    Print("deleted " .. #indexes .. " collection macros (General-tab " .. GeneralTag() .. "ones too); other macros were kept.")
end

-- Show every macro for this class and its state.
local function List()
    local list, owner = ClassList()
    if not list then return end
    Print("following |cffffd040" .. owner .. "|r's collection.")
    local known = KnownSpells()
    local have, count = CharacterMacros()
    for _, def in ipairs(list) do
        local state
        if Lookup(have, def.name) then
            state = "|cff60ff60have|r"
        elseif IsLearned(def, known) then
            state = "|cffffd040ready|r"
        else
            state = "|cff909090not learned|r"
        end
        Print(state, def.name, "(" .. table.concat(def.spells, ", ") .. ")")
    end
    Print(SlotsUsed() .. " slots used.")                -- 0.2.42: the General tab too
end

-- Every installed collection and the classes it covers.
function Collections()
    local _, class = UnitClass("player")
    local active = ActiveCollection(class)
    local owners = {}
    for owner in pairs(ns.collections) do owners[#owners + 1] = owner end
    table.sort(owners)
    for _, owner in ipairs(owners) do
        local classes = {}
        for c in pairs(ns.collections[owner]) do classes[#classes + 1] = c:sub(1, 1) .. c:sub(2):lower() end
        table.sort(classes)
        local mark = (owner == active) and " |cff60ff60(this character)|r" or ""
        Print(owner .. mark .. ": " .. table.concat(classes, ", "))
    end
    if not active then Print("this character follows no collection.") end
end

-- Follow a collection on this character, or none ("/mma use none").
local function Use(name)
    if name == "" then
        Print("/mma use <name>, or /mma use none. The collections:")
        Collections()
        return
    end
    local _, class = UnitClass("player")
    if name:lower() == "none" then
        CharDB().collection = nil
        CharDB().adopted = true
        Print("this character follows no collection now. Its collection macros are kept but no longer updated; /mma clear -a, then /mma sync for a clean switch.")
        return
    else
        local owner = FindCollection(name)
        if not owner then
            Print("no collection called " .. name .. ". /mma collections shows the names.")
            return
        end
        CharDB().collection = owner
        if not ns.collections[owner][class] then
            Print(owner .. "'s collection has no " .. class:lower() .. " macros yet; nothing to follow until it does.")
            return
        end
    end
    Print("now following |cffffd040" .. ActiveCollection(class) .. "|r's collection. "
        .. "For a clean switch: /mma clear -a, then /mma sync.")
end

-- The documentation's web address, shown ready to copy. Addons can't use the
-- clipboard themselves, so the box selects the address for Ctrl+C and closes
-- itself once you've copied.
local DOCS_URL = "https://code-monkie.github.io/mikey-macros/"
local docsBox

local function ShowDocs()
    if not docsBox then
        local f = CreateFrame("Frame", "MikeyMacrosDocs", UIParent, "BackdropTemplate")
        f:SetSize(440, 112)
        f:SetPoint("CENTER", 0, 120)
        f:SetFrameStrata("DIALOG")
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 32,
            insets = { left = 11, right = 12, top = 12, bottom = 11 },
        })
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        tinsert(UISpecialFrames, "MikeyMacrosDocs") -- Escape closes it

        local title = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        title:SetPoint("TOP", 0, -20)
        title:SetText("mikey-macros documentation")

        local hint = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        hint:SetPoint("BOTTOM", 0, 20)
        hint:SetText("Ctrl+C (or Ctrl+X) to copy, then paste it into your browser.")

        local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -6, -6)

        local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
        box:SetSize(380, 24)
        box:SetPoint("CENTER", 0, -2)
        box:SetAutoFocus(false)
        local function selectAll(self)
            self:SetText(DOCS_URL)
            self:SetFocus()
            self:HighlightText()
        end
        box:SetScript("OnTextChanged", function(self, userInput)
            if userInput then selectAll(self) end -- read-only: typing puts the address back
        end)
        box:SetScript("OnMouseUp", selectAll)
        box:SetScript("OnEscapePressed", function() f:Hide() end)
        box:SetScript("OnKeyDown", function(_, key)
            -- Ctrl+X copies too (the text comes straight back, the box is read-only)
            if (key == "C" or key == "X") and IsControlKeyDown() then
                C_Timer.After(0.2, function()
                    f:Hide()
                    Print("documentation address copied: paste it into your browser.")
                end)
            end
        end)
        f:SetScript("OnShow", function() selectAll(box) end)
        f:SetScript("OnHide", function() box:ClearFocus() end)
        f:Hide() -- new frames start shown; hide so the Show() below fills the box
        docsBox = f
    end
    docsBox:Show()
    docsBox:Raise()
end

SLASH_MIKEYMACROS1 = "/mma"
SLASH_MIKEYMACROS2 = "/mikeymacros"
SLASH_MIKEYMACROS3 = "/mm"   -- the old command, kept working (renamed 2026-10-30)
SlashCmdList.MIKEYMACROS = function(msg)
    local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(%S*)")
    cmd = cmd:lower()
    if cmd == "sync" then
        local one = (msg or ""):match("^%s*%S+%s+%-n%s*(.-)%s*$")   -- 0.2.12: "-n <name>", spaces allowed
        if one then
            if SyncOne(one) then ShowCharacterMacros() end
        elseif Sync(arg:lower() == "all") then ShowCharacterMacros() end
    elseif cmd == "update" then
        Update()
    elseif cmd == "list" then
        List()
    elseif cmd == "collections" then
        Collections()
    elseif cmd == "auto" then
        Auto(arg)
    elseif cmd == "docs" then
        ShowDocs()
    elseif cmd == "use" then
        Use(arg)
    elseif cmd == "clear" then
        Clear(arg == "-a")
    elseif cmd == "resync" then
        if Sync(true) then
            Update()
            ShowCharacterMacros()
        end
    elseif cmd == "bar" then
        PlaceBar()
    elseif cmd == "toggle" then
        if ns.ToggleCommand then ns.ToggleCommand() end
    elseif cmd == "uhoh" then
        if ns.UhohCommand then ns.UhohCommand() end         -- 0.2.51: was mikey-common's /mco uhoh
    elseif cmd == "bandage" then
        if ns.BandageCommand then ns.BandageCommand() end   -- 0.2.51: was mikey-common's /mco bandage
    elseif cmd == "check" then
        Check()   -- 0.2.39
    else
        Print("/mma list - your class macros and their state")
        Print("/mma sync - create the macros for the spells you know (normally automatic as you learn them)")
        Print("/mma sync all - also create collection macros for spells you haven't learned yet")
        Print("/mma sync -n <name> - just that macro: create it, or rewrite it if you have it")
        Print("/mma update - force a refresh now (normally automatic)")
        Print("/mma check - what the last automatic update did, and whether the next would run")
        Print("/mma clear - delete this character's macros that come from any collection (others are kept)")
        Print("/mma clear -a - delete all of this character's macros, whatever made them")
        Print("/mma resync - create anything missing and rewrite the rest (macros stay on your bars)")
        Print("/mma bar - put ~Attack, ~Ranged and ~Cancel on your bars, as a new character gets them")
        Print("/mma toggle - paladin, warrior, shaman: the weapons ~Toggle swaps between, and write it now")
        Print("/mma uhoh - rewrite ~Uhoh (best healthstone, potions, food) now and show what it holds")
        Print("/mma bandage - rewrite ~Bandage now and show your First Aid and the bandage picked")
        Print("/mma collections - whose macro sets are installed")
        Print("/mma use <name> - follow someone's collection on this character (/mma use none to stop)")
        Print("/mma auto on or off - make a macro for each new class spell you learn (this character)")
        Print("/mma docs - the documentation's web address, ready to copy")
    end
end
