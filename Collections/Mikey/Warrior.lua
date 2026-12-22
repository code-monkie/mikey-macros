-- Warrior macros. Write each body in full; spells listed in `spells` are left
-- out of the live macro until you know them. Names must be unique and at most
-- 16 characters; bodies at most 255.

local _, ns = ...

ns.Collection("Mikey").WARRIOR = {
    -- 0.2.59 (Mikey's ask, 2026-12-22): a living enemy under the mouse becomes the target; with none, the nearest
    -- enemy, but only when you have no living enemy targeted (the rogue Stun's lines, 0.2.49). Then Charge, and
    -- Hamstring once you know it, on the mouseover, else the target ("it's okay for the hs to hit a different
    -- target from my charge"). Hamstring is on this macro, so auto mode makes no macro of its own for it.
    -- Charge has no conditions (Mikey, same day): it only ever goes on the target, and with [harm,nodead] the macro
    -- lost its Charge icon whenever there was no enemy targeted.
    -- No /startattack: Charge starts your attack by itself on Forever, and /stopattack in the macro doesn't stop it
    -- (Mikey, checked in game 2026-12-22).
    { name = "Charge", learn = "Charge", spells = { "Charge", "Hamstring" }, body = [[
        #showtooltip
        /dismount [mounted]
        /target [@mouseover,harm,nodead] mouseover
        /targetenemy [noharm][dead]
        /use Charge
        /use [@mouseover,harm,nodead] [] Hamstring
    ]] },
}
