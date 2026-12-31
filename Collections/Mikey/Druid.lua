-- Druid macros. Write each body in full; spells listed in `spells` are left
-- out of the live macro until you know them. Names must be unique and at most
-- 16 characters; bodies at most 255.
-- Bear is always [form:1] (the first form learned). Other form numbers depend
-- on the order you learn forms, so they're filled in by c.form (Travel, 0.2.53).
-- Bear abilities shift you into Bear Form first if you aren't in it (those
-- paired with a cat ability don't, from cat).
-- One spell per macro, no modifier branches: Shift and Ctrl are their own
-- bars (Shift+1-7, Ctrl+1-7).

local _, ns = ...

-- 0.2.74 (Mikey's ask, 2026-12-28): the clause that shifts to bear. Dire Bear Form (40) is Bear Form's rank 2 under
-- its own name, so it's used once it's known. No "!": [noform:1] already keeps a second press from recasting.
local function ToBear(c)
    return "[noform:1] " .. (c.knows("Dire Bear Form") and "Dire Bear Form" or "Bear Form")
end

ns.Collection("Mikey").DRUID = {
    -- Caster -------------------------------------------------------------------
    -- Wrath, Starfire, Mark of the Wild and Thorns: auto mode's generated macros
    -- (/startattack + mouseover for damage, mouseover friend for buffs).
    -- Moonfire and Healing Touch are spelled out because their low-rank macros
    -- below cover the spells (auto mode would otherwise skip them).
    { name = "Moonfire", spells = { "Moonfire" }, body = [[
        #showtooltip
        /startattack
        /use [@mouseover,harm,nodead] [] Moonfire
    ]] },

    -- Rank 1: a cheap tag or pull.
    { name = "MF1", spells = { "Moonfire" }, body = [[
        #showtooltip
        /startattack
        /use [@mouseover,harm,nodead] [] Moonfire(Rank 1)
    ]] },

    { name = "HT", spells = { "Healing Touch" }, body = [[
        #showtooltip
        /use [@mouseover,help,nodead] [@target,help,nodead] [@player] Healing Touch
    ]] },

    -- Rank 2: a cheap heal. Made once rank 2 is learned (0.2.50, Mikey, 2026-11-30: a
    -- level 1 druid got it with only rank 1, and it took Healing Touch's bar button).
    { name = "HT2", spells = { "Healing Touch" }, learn = "Healing Touch(Rank 2)", body = [[
        #showtooltip
        /use [@mouseover,help,nodead] [@target,help,nodead] [@player] Healing Touch(Rank 2)
    ]] },

    -- Hibernate comes from the Default collection (/stopattack, mouseover).
    { name = "Roots", spells = { "Entangling Roots" }, body = [[
        #showtooltip
        /use [@mouseover,harm,nodead] [] Entangling Roots
    ]] },

    -- 0.2.66 (Mikey, 2026-12-24: "treat abolish as a pure upgrade to cure poison"): one macro, Abolish Poison once
    -- it's known, Cure Poison until then.
    { name = "Cure Poison", spells = { "Cure Poison", "Abolish Poison" }, body = function(c)
        return "#showtooltip\n/use [@mouseover,help,nodead] [@target,help,nodead] [@player] "
            .. (c.knows("Abolish Poison") and "Abolish Poison" or "Cure Poison")
    end },

    -- Bear ---------------------------------------------------------------------
    -- Each bear ability's macro is made when that ability is learned (`learn`),
    -- not with Bear Form, which comes first (Mikey, 2026-11-03).
    -- Into Bear Form; in bear, Frenzied Regeneration (36).
    { name = "Bear", spells = { "Bear Form", "Dire Bear Form", "Frenzied Regeneration" }, body = function(c)
        return "#showtooltip\n/use " .. ToBear(c) .. "; Frenzied Regeneration"
    end },

    -- 0.2.66 (Mikey's ask, 2026-12-24, from a review to cut his macro count): one button per pair of bear and cat
    -- abilities, by form: Maul / Claw and Growl / Cower. In cat it's the cat's, so these no longer
    -- shift a cat to bear (Bear does); from caster form they still do. Cat Form's number is filled in by c.form.
    -- 0.2.68 (Mikey's ask): named Feral Attack, was Maul; `was` renames one already made, in place.
    { name = "Feral Attack", was = "Maul", learn = { "Maul", "Claw" }, spells = { "Maul", "Claw", "Bear Form", "Dire Bear Form" }, body = function(c)
        local cat = c.form("Cat Form") or 3
        return ([[
        #showtooltip [form:%d] Claw; Maul
        /startattack
        /use [form:%d] Claw; %s; Maul
        ]]):format(cat, cat, ToBear(c))
    end },

    { name = "Swipe", learn = "Swipe", spells = { "Swipe", "Bear Form", "Dire Bear Form" }, body = function(c)
        return "#showtooltip Swipe\n/startattack\n/use " .. ToBear(c) .. "; Swipe"
    end },

    { name = "Growl", learn = { "Growl", "Cower" }, spells = { "Growl", "Cower", "Bear Form", "Dire Bear Form" }, body = function(c)
        local cat = c.form("Cat Form") or 3
        return ([[
        #showtooltip [form:%d] Cower; Growl
        /use [form:%d] Cower; %s; [@mouseover,harm,nodead] [] Growl
        ]]):format(cat, cat, ToBear(c))
    end },

    -- The spellbook lists three (the plain one, Cat and Bear), so auto mode made three macros. The plain one casts the
    -- right charge in either form (Mikey, in game, 2026-12-24); the other two are listed so they're covered. 0.2.67
    -- (Mikey: "no need to overcomplicate"): no form checks; a living enemy under the mouse becomes the target first.
    -- 0.2.69: the plain name stays out of `spells`: the spellbook doesn't always list it, so a rewrite took the /use
    -- line out as an unknown spell.
    { name = "Feral Charge", learn = { "Feral Charge", "Feral Charge (Cat)", "Feral Charge (Bear)" },
        spells = { "Feral Charge (Cat)", "Feral Charge (Bear)" }, body = [[
        #showtooltip Feral Charge
        /target [@mouseover,harm,nodead] mouseover
        /startattack
        /use Feral Charge
    ]] },

    { name = "Roar", learn = "Demoralizing Roar", spells = { "Demoralizing Roar", "Bear Form", "Dire Bear Form" }, body = function(c)
        return "#showtooltip Demoralizing Roar\n/use " .. ToBear(c) .. "; Demoralizing Roar"
    end },

    { name = "Bash", learn = "Bash", spells = { "Bash", "Bear Form", "Dire Bear Form" }, body = function(c)
        return "#showtooltip Bash\n/use " .. ToBear(c) .. "; [@mouseover,harm,nodead] [] Bash"
    end },

    -- Cat ----------------------------------------------------------------------
    -- 0.2.65 (Mikey's ask, 2026-12-24: "roll up into Shred, switched based on stealth status"): Ravage while
    -- prowling, Shred out of it, so Ravage gets no macro of its own. In stealth the nearest enemy is targeted if you
    -- have no living one (/startattack did that, but it breaks stealth), as the rogue's Backstab does.
    { name = "Shred", spells = { "Shred", "Ravage" }, body = [[
        #showtooltip
        /targetenemy [stealth,noharm][stealth,dead]
        /startattack [nostealth]
        /use [stealth] Ravage; Shred
    ]] },

    -- 0.2.73 (Mikey's ask, 2026-12-27): Rake in cat, Nature's Swiftness in no form, nothing in bear. /startattack only
    -- in cat, so a healer's Nature's Swiftness doesn't start a fight.
    { name = "Rake", spells = { "Rake", "Nature's Swiftness" }, body = function(c)
        local cat = c.form("Cat Form") or 3
        return ([[
        #showtooltip [noform] Nature's Swiftness; Rake
        /startattack [form:%d,nostealth]
        /use [noform] Nature's Swiftness; [form:%d] Rake
        ]]):format(cat, cat)
    end },

    -- Travel -------------------------------------------------------------------
    -- Aquatic Form in water; Cat Form on land (from 20). 0.2.33 (Mikey's ask, 2026-11-17): named Travel, was Forms.
    -- 0.2.52 (Mikey, 2026-12-02: learning Travel Form made a macro of its own instead of joining this one): Travel
    -- Form outdoors (from 30), Cat Form indoors, where Travel Form can't be used. Listing it covers the spell, so
    -- auto mode makes no "Travel Form" macro.
    -- 0.2.53 (Mikey, 2026-12-03: "it's recasting travel form even if I'm in that form. might need to change it to use
    -- the form guards"): "!" didn't stop the recast on Forever, so each form gets [noform:N] (its number filled in by
    -- c.form, as Prowl's) and an empty clause after it: already in that form there, the press does nothing instead
    -- of falling through to the next form. Only the forms you know are written, so before Travel Form outdoors still
    -- gives Cat Form. A form known but not yet on the stance bar falls back to the "!" clause.
    { name = "Travel", spells = { "Aquatic Form", "Travel Form", "Cat Form" }, body = function(c)
        local parts = {}
        for _, f in ipairs({ { "swimming", "Aquatic Form" }, { "outdoors", "Travel Form" }, { nil, "Cat Form" } }) do
            local cond, spell = f[1], f[2]
            if c.knows(spell) then
                local n = c.form(spell)
                if n and cond then
                    parts[#parts + 1] = ("[%s,noform:%d] %s; [%s]"):format(cond, n, spell, cond)
                elseif n then
                    parts[#parts + 1] = ("[noform:%d] %s"):format(n, spell)
                elseif cond then
                    parts[#parts + 1] = ("[%s] !%s"):format(cond, spell)
                else
                    parts[#parts + 1] = "!" .. spell
                end
            end
        end
        return "#showtooltip\n/use " .. table.concat(parts, "; ")
    end },
}
