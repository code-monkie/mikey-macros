-- Default paladin macros: the exceptions to auto mode's generated shape. New
-- characters start on this collection. Each entry here is made (instead of a
-- generated macro) when the character learns its spell.
-- Crowd control: /stopattack, so auto-attack doesn't break the effect.
-- ns.Exclude: spells auto mode never makes a macro for (any collection).

local _, ns = ...

ns.Collection("Default").PALADIN = {
    { name = "Turn Undead", spells = { "Turn Undead" }, body = [[
        #showtooltip
        /stopattack
        /use [@mouseover,harm,nodead] [] Turn Undead
    ]] },
    -- Dead friend under the mouse, else your dead target, else the targeting hand. 0.2.27: @target named, so
    -- the friendly NPC you face (Forever's soft target) is skipped.
    { name = "Res", spells = { "Redemption" }, body = [[
        #showtooltip
        /use [@mouseover,help,dead] [@target,help,dead] [] Redemption
    ]] },
    -- No [@player] step: you can't cast it on yourself (0.2.81, Mikey's ask, 2027-01-01).
    -- The tooltip line names the spell, so the icon shows with no friend targeted (0.2.82, Mikey's ask, same day).
    { name = "DI", spells = { "Divine Intervention" }, body = [[
        #showtooltip Divine Intervention
        /use [@mouseover,help,nodead] [@target,help,nodead] Divine Intervention
    ]] },
}

ns.Exclude("PALADIN", {
    "Sense Undead",
    "Summon Warhorse",
    "Summon Charger",
})
