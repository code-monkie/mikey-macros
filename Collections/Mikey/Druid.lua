-- Druid macros. Write each body in full; spells listed in `spells` are left
-- out of the live macro until you know them. Names must be unique and at most
-- 16 characters; bodies at most 255.
-- Bear is always [form:1] (the first form learned). Other form numbers depend
-- on the order you learn forms, so they're filled in by c.form (Travel, 0.2.53).
-- Bear abilities shift you into Bear Form first if you aren't in it.
-- One spell per macro, no modifier branches: Shift and Ctrl are their own
-- bars (Shift+1-7, Ctrl+1-7).

local _, ns = ...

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

    -- Bear ---------------------------------------------------------------------
    -- Each bear ability's macro is made when that ability is learned (`learn`),
    -- not with Bear Form, which comes first (Mikey, 2026-11-03).
    -- Into Bear Form; in bear, Frenzied Regeneration (36).
    { name = "Bear", spells = { "Bear Form", "Frenzied Regeneration" }, body = [[
        #showtooltip
        /use [noform:1] !Bear Form; Frenzied Regeneration
    ]] },

    { name = "Maul", learn = "Maul", spells = { "Maul", "Bear Form" }, body = [[
        #showtooltip Maul
        /startattack
        /use [noform:1] !Bear Form; Maul
    ]] },

    { name = "Swipe", learn = "Swipe", spells = { "Swipe", "Bear Form" }, body = [[
        #showtooltip Swipe
        /startattack
        /use [noform:1] !Bear Form; Swipe
    ]] },

    { name = "Growl", learn = "Growl", spells = { "Growl", "Bear Form" }, body = [[
        #showtooltip Growl
        /use [noform:1] !Bear Form; [@mouseover,harm,nodead] [] Growl
    ]] },

    { name = "Roar", learn = "Demoralizing Roar", spells = { "Demoralizing Roar", "Bear Form" }, body = [[
        #showtooltip Demoralizing Roar
        /use [noform:1] !Bear Form; Demoralizing Roar
    ]] },

    { name = "Bash", learn = "Bash", spells = { "Bash", "Bear Form" }, body = [[
        #showtooltip Bash
        /use [noform:1] !Bear Form; [@mouseover,harm,nodead] [] Bash
    ]] },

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
