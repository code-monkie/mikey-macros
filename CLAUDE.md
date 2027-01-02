# CLAUDE.md: mikey-macros

Handoff notes for Claude sessions working on this addon. The README covers what
the addon does for players; this covers how we work on it and where things
stand. Last updated 4 November 2026.

## What it is

A WoW addon that writes per-character class macros and keeps them current as
you level. Each learned spell gets the followed collection's macro, else the
Default collection's, else a generated one (auto mode), unless excluded. Macros
are trimmed to the spells you know and rewritten (out of combat) as you learn
more. Part of Mikey's KISS addon set for WoW Forever (live launch 4 Nov 2026).

## Working agreement

- **Mikey commits and pushes.** Edit code and docs, then suggest a commit
  message; never commit or push. Merges go through PRs on
  `code-monkie/mikey-macros` (trunk-based: short feature branches into `main`).
- **Every change gets a changelog entry** (2026-11-28, Mikey's ask), as well
  as the commit message suggestion: `CHANGELOG.md` at this repo's root.
  Newest first, one dated `##` section per batch: the version bump, what
  changed and why (Mikey's words where this file quotes them), and whether it
  was checked in game. Add to the newest section while its work is still
  uncommitted; start a new one after Mikey commits. The outer repo
  (`_forever_\CHANGELOG.md`) logs the other addons and WTF the same way.
- **Mikey tests in game.** There's no WoW client in the sandbox. Say what to
  run (`/mma update`, `/mma sync`, `/mma list`) and what to look for.
- **Where to edit:** `C:\Blizzard\Wow\World of Warcraft\_forever_\Interface\AddOns\mikey-macros`
  only (Mikey, 2026-11-02). The `_classic_era_` and `_retail_` clones are
  older working copies; pull there if they're needed, but don't edit them.
- **Line endings:** the Windows checkout is CRLF and the repo stores LF. Keep
  CRLF when editing. From a Linux shell every file can show as modified; use
  `git diff --ignore-cr-at-eol` to see real changes.
- **No Lua runtime** in the sandboxes (no lua/luac, PyPI blocked). Check
  trimming with `tools/trimtest.py`, a Python copy of `KnownOnly`; keep it in
  step if `KnownOnly` changes. Re-read Core edits carefully by eye.
- **Keep it small.** Only what's asked; don't add features or macros to other
  classes unasked. Flag a concern once, then do what Mikey decides.
- **Don't review `Collections/Ulako/`**: it's a placeholder for testing a
  second collection, not Ulako's real list.

## Core.lua at a glance

- **Collections:** `ns.Collection("<Owner>").<CLASS> = { entries }`, one file
  per owner and class, every file listed in `mikey-macros.toc`. A character
  follows one via `/mma use <name>`; Default applies under every collection.
- **Default** (`Collections/Default/`): exceptions to generated macros (crowd
  control with `/stopattack`, stealth, res...) plus `ns.Exclude` lists. A
  Default macro is dropped for a character when the followed collection has a
  macro *made for* the same spell (its `learn` spells), or excludes it.
- **Entry fields:**
  - `name`: at most 16 characters, unique in the class list.
  - `spells`: every learnable spell in the body; drives trimming.
  - `learn` (optional, string or list): the spell(s) that make the macro when
    learned. Defaults to all of `spells`. Added for ClassicWowForever, where
    one macro names several spells but belongs to one.
  - `icon` (optional, 2026-11-03): a texture name for macros whose spells
    `#showtooltip` can't show (pet spells); Pet Attack uses the pet bar's
    `Ability_GhoulFrenzy`. Otherwise the question mark, so `#showtooltip`
    picks the icon. Refresh also sets it on a macro still on the question mark.
  - `was` (optional, 0.2.68): the entry's old name; a macro still called that
    is renamed in place.
  - `body`: macro text (at most 255 after trimming), or `function(c)` returning
    it. Context: `c.knows(spell)`, `c.dagger`, `c.form("Cat Form")` (the
    form's current `[form:N]` number, or nil).
- **Trimming (`KnownOnly`):** `/use`, `/cast` and `/castsequence` clauses and
  `#showtooltip` clauses naming a listed-but-unknown spell are dropped; other
  lines stay.
- **Covered spells:** a spell on a macro you *have* (a modifier or sequence
  step, not what it's made for) gets no generated macro of its own. Until that
  macro exists, it does.
- **Real spell names (2026-11-03):** the spellbook can show a spell under
  another name: Call Pet (883) is listed as "Call <pet's name>" (Classic Era,
  Mikey's hunter). `RealName` looks the name up from the spell ID;
  `KnownSpells` keeps both names and `ClassSpells` uses the real one, so Call
  Pet makes Default hunter's Pet and Pet Attack instead of a "Call Murray"
  macro. Checked on Classic Era 2026-11-03 (Mikey): Pet and Pet Attack made
  and working, hunter ready to go. Classic Era has no Assist stance, so
  `/petassist` does nothing there; Forever has it. Not yet checked on Forever.
- **Refresh triggers:** login, `SPELLS_CHANGED`, `UPDATE_SHAPESHIFT_FORMS`,
  main-hand changes, leaving combat.
- **Attack macro (2026-10-29):** a brand-new character (the `brandNew` branch
  of `AutoCreate`) gets the general (account) macro `~Attack`
  (`#showtooltip 16` / `/startattack`), made if missing and otherwise used as
  is. `PlaceAttack` puts it on bar 1 button 9 (`ATTACK_SLOT`; was 7 until Mikey
  moved it) and clears the Attack spell from the rest of bar 1. A taken button
  9 is left alone with a chat message. Documented in `docs/commands.html#attack-macro`.
- **Ranged macro (2026-11-01):** in the same branch, a brand-new warrior or
  rogue (`RANGED_CLASSES`) also gets the general macro `~Ranged` (mouseover
  enemy becomes the target; with none, `/cleartarget [dead][help]` and
  `/targetenemy [noexists]`, added 2026-11-02; then `#showtooltip 18` and Throw / Shoot Bow /
  Gun / Crossbow, or the wand's !Shoot (added 2026-11-02), by
  `[equipped:...]`), made if missing. Only the wand clause has `!`: in Classic,
  wand Shoot repeats, but Throw and bow/gun/crossbow fire once per press
  (Mikey, 2026-11-02; checked again on Forever 2026-11-11, see 0.2.23). `PlaceRanged` puts it
  where Throw is on bar 1, else on the first empty button. It was briefly a
  Default collection macro; that was dropped because auto mode skips the
  General tab (Throw, Shoot), so it never appeared on its own. The leftover
  `Collections/Default/Warrior.lua` (not in the `.toc`) was deleted 2026-11-02.
  No Default collection has a ranged, wand or Shoot macro; only hunters get one
  (Mikey's `AS`), and everything else goes through the general `~Ranged` macro.
- **~ names (2026-11-03, Mikey):** the general macros the addon handles start
  with `~` (`~Attack`, `~Ranged`); the old `Attack` and `Ranged` names aren't
  recognised any more (no migration, Mikey's call). `PlaceCancel` puts the
  `~Cancel` macro (made by the addon since 0.2.34) on MultiBar5 button 4
  (`MULTIACTIONBAR5BUTTON4`, slot 148, bound to X) for a brand-new character of
  any class; a taken button is left alone with a chat message.
  **By key (0.2.20, Mikey's ask, 2026-11-09):** `PlaceKeyMacros` puts account
  macros on whatever button a key is bound to, from the `KEY_MACROS` table:
  "To the Face" (`/yell To the FACE!!!`, the account's own) on the **0** key
  (`MULTIACTIONBAR3BUTTON1`, right bar button 1, on all three accounts). The key
  is looked up with `GetBindingAction` each time, the slot from the button
  (`button.action`; bar 1 through `Bar1Slot`), so a rebind moves it. Brand-new
  characters and `/mma bar`, same rules as ~Cancel. Not yet checked in game.
  Checked on Classic Era 2026-11-03 (Mikey): a new level-1 rogue got the
  right starting bar, ~Attack and ~Ranged placed, and ~Cancel on bar 5
  button 4. Everything up to this point counts as tested.
  The Mikey rogue's Sap → Disorient rename checked in game too (Mikey,
  2026-11-03), and Default hunter's Eagle Eye (`!` lets you recast it to
  move the eye without the view snapping back). Untested: `learn` on the Mikey druid's bear macros (Maul,
  Swipe, Growl, Roar, Bash).
  The bear test waits for Mikey's Forever druid to reach Bear Form (10-14):
  plain `/mma sync` should bring back no Swipe or Bash before they're learned
  (`sync all` ignores `learn`, so it can't test this).
- **`~RM` (0.2.3, Mikey's ask, 2026-11-05):** a third guaranteed general
  macro, for his three-character groups: `/tm [@player] 6` (blue square, you),
  `/tm [@party1] 5` (moon), `/tm [@party2] 4` (green triangle). `/tm` is the
  game's own marker command, not an addon call, so it isn't blocked (cf.
  mikey-castorb 0.14.1). It toggles: a second press clears the marks. Which
  follower gets moon or triangle follows that window's party order. Made if
  missing, never placed on a bar. Icon: `ability_hunter_markedfordeath`
  (236188); a `GUARANTEED` entry's third value is its icon, and an existing
  macro still wearing the question mark gets it (body untouched).
  `SetRaidTarget` is protected since 12.0 (warcraft.wiki.gg), so `/run`
  would be blocked; `/tm` is the way. The wiki also says `/tm` only marks the
  current target, but on Forever `[@player]` / `[@party1]` work: the same
  lines on mikey-follow 0.7.6's Leader right-click marked all three (Mikey,
  2026-11-05).
- **Guaranteed general macros (2026-11-02, Mikey's call):** `EnsureGeneral`
  makes `~Attack` and `~Ranged` (and `~RM` since 0.2.3) once per login (the first `Schedule` pass, out
  of combat), on any class and with auto mode on or off, if the account lacks
  them. Existing ones are used as is. Placement on bar 1 is still brand-new
  only (`PlaceAttack`, and `PlaceRanged` for `RANGED_CLASSES`). `RANGED_CLASSES`
  maps class to placement: warrior and rogue `"throw"` (Throw's button, else the
  first empty one); priest, mage and warlock button 2 if it's empty, else a chat
  message (Mikey, 2026-11-02).
- **`/mma bar` (0.2.2, Mikey's ask, Forever launch night 2026-11-04):**
  `PlaceBar` runs the brand-new placement on demand: `EnsureGeneral`, then
  `PlaceAttack`, `PlaceRanged` (`RANGED_CLASSES`) and `PlaceCancel`, out of
  combat with an empty cursor. Why: the general macros were restored after
  some characters' first login, which reordered them; action slots hold a
  general macro by index, so placed buttons showed the wrong macro, and
  `AutoCreate` only places once. Repeatable: each Place* skips a button that
  already has its macro and leaves a taken one alone (chat message).
  Documented in `docs/commands.html#mm-bar`. Not yet checked in game.
- **Pet Attack picks up a target (0.2.10, Mikey's ask, 2026-11-06):** the
  hunter and warlock Pet Attack macros start with `/target [noexists]
  mouseover`: with no target, the mouseover becomes it, so you and the pet
  are on the same mob; a target you have is kept. Pet Attack sends any
  demon (voidwalker too), unlike mikey-follow's Assist. Checked in game on
  Forever (Mikey, 2026-11-06): updated by itself and works.
- **Mikey warlock's SB acquires a target (0.2.21, Mikey's ask, 2026-11-10):**
  the hunter Shot's targeting lines (`/cleartarget [dead][help]`, `/target
  [noexists] mouseover`, `/cleartarget [dead][help]`, `/targetenemy [noexists]`),
  then a plain `/use Shadow Bolt` on the target (no mouseover cast, as Shot)
  and `/startattack`, then `/petattack [pet:Imp]` (only the Imp is sent; any
  other demon is left to Pet Attack).
  An existing SB is rewritten at the next refresh (body differs).
  **Checked in game (Mikey, 2026-11-10):** the imp goes in.
- **Mikey rogue's Backstab checks for a dagger (0.2.19, Mikey's ask, 2026-11-08):**
  Ambush in stealth and Backstab out of it only with `[equipped:Daggers]`; with no
  dagger it's Sinister Strike (in or out of stealth). `[equipped:Daggers]` is any
  dagger in either hand, while the spells want one in the main hand. An existing
  Backstab macro is rewritten at the next refresh (body differs). Not yet checked
  in game.
- **~Ranged: `!` on every shoot (0.2.22, Mikey's ask, 2026-11-11):** `!Shoot Bow`,
  `!Shoot Gun` and `!Shoot Crossbow`, as the wand's `!Shoot`, so a second press never
  stops a repeating shot (on one that fires once, `!` does nothing). To fit 255, no
  spaces after the `;`s (252 characters). `RANGED_OLD` is now a list (0.2.17's and
  0.2.18's bodies), so an unedited ~Ranged is rewritten in place at login; all three
  accounts had 0.2.18's.
- **@target named in friendly macros (0.2.27, Mikey, 2026-11-13):** 0.2.25's
  `[help,nodead] [@player]` didn't help: any clause with no `@unit` counts the
  soft-target NPC as your target. Naming it does (Mikey, in game: "naming the
  target explicitly fixed it"). Now:
  - Auto mode's helpful macros, the Mikey druid's HT / HT2 and the Mikey
    shaman's Cure Poison / Cure Disease: `[@mouseover,help,nodead]
    [@target,help,nodead] [@player]`.
  - Default Res (paladin, priest, shaman, druid's Revive / Rebirth):
    `[@mouseover,help,dead] [@target,help,dead] []`, the last `[]` kept for
    the targeting hand (Mikey's call).
  - LoH: `[@mouseover,help,nodead] [@target,help,nodead]` (Mikey's call, same
    day: mouseover, else friendly target; no `[@player]` step). Harmful `[]`
    lines and Ulako's collections are left as they are (Mikey's calls).
  - The Mikey paladin's skip list adds the seven seals (Righteousness,
    Crusader, Light, Wisdom, Justice, Command, Fury) and the seven auras
    (Devotion, Retribution, Concentration, Shadow / Frost / Fire Resistance,
    Sanctity); mikey-halo's seal and aura rings cast them.
  Collection macros are rewritten at the next refresh; generated ones already
  made keep the old body until `/mma sync -n <name>` (Mikey does those by
  hand). Not yet checked in game.
  - **`/use`, not `/cast`** (Mikey's house rule, same day): every `/cast`
    line in the Default and Mikey collections is `/use` now (hunter, druid
    Prowl, warlock, paladin LoH). Same command on Forever (spells by name,
    `!`, conditions; `/use !Stealth` etc. already worked). `/castsequence`
    stays. Ulako's and ClassicWowForever's collections left as they are.
    Rewritten at the next refresh (body differs).
- **Mikey paladin skips three blessings (0.2.26, Mikey's ask, 2026-11-13):**
  `ns.Exclude("PALADIN", { Might, Wisdom, Kings, Light }, "Mikey")` in
  `Collections/Mikey/Paladin.lua`: auto mode makes no macro for them, since
  mikey-halo's blessing ring and Ring 2 bar macro (mouseover, else friendly
  target, else you, halo 0.22.0) cast them. An existing BoM macro is left as
  it is (delete it by hand). Salvation isn't listed: Forever removed it
  (Mikey). Not yet checked in game.
- **Helpful spells fall through to you, not the NPC (0.2.25, Mikey, 2026-11-12):**
  generated helpful macros (buffs, heals) were `/use [@mouseover,help,nodead] []
  <spell>`. On Forever the bare `[]` took the interact soft target, a friendly
  NPC in front of you (`SoftTargetInteract` 3, kept for Forever Loot
  Sparkles), before self-cast; `SoftTargetFriend` was 0 and the buffs went on
  you with `SoftTargetInteract` 0 (Mikey, in game). Now `[@mouseover,help,nodead]
  [help,nodead] [@player]`: mouseover, else a friendly target, else you (the
  Ulako mage's pattern). The Mikey druid's HT and HT2 too, rewritten at the next
  refresh. Generated macros already made (BoM, Holy Light, Mark of the Wild,
  Rejuvenation...) are yours and aren't rewritten: `/mma sync -n <name>` each.
  Not yet checked in game.
- **Mikey rogue's Backstab fits again (0.2.24, Mikey, 2026-11-11):** learning
  Ambush didn't update it: with Ambush known the body came to 273 characters,
  over 255, and `Refresh` skipped over-long macros silently. Now (Mikey's call)
  Backstab has no Pick Pocket line (SS still has one), so a bare `#showtooltip`
  shows what it casts: Ambush in stealth with a dagger, Backstab with one,
  Sinister Strike otherwise; `worn:` (the game's alias for `equipped:`) replaces
  `equipped:`. 158 characters with Ambush. `Refresh` now says in chat, once a session per macro, when one is too
  long to update. Rewritten at the next refresh (body differs). Not yet checked
  in game.
- **~Ranged: `!` off the single shots again (0.2.23, Mikey, 2026-11-11):** checked in
  game, `!Shoot Crossbow` and `Shoot Crossbow` behave the same (one shot per press).
  The body is 0.2.18's again, spaces and all (253 characters). `RANGED_OLD` now holds
  0.2.17's and 0.2.22's bodies, so a ~Ranged that 0.2.22 rewrote goes back in place
  at login. Don't add `!` to Throw or the bow, gun and crossbow shots.
- **~Ranged starts melee too (0.2.18, Mikey's ask, 2026-11-08):** a last line
  `/startattack [noequipped:Wands]` after the throw or shot (not with a wand, which
  `/startattack` would swap for melee). To fit the 255-character limit, the two
  retargeting lines became one, `/targetenemy [noharm][dead]` (253 characters
  now). An existing ~Ranged whose body is exactly
  0.2.17's is rewritten in place at login (`EnsureGeneral`, the entry's 4th value:
  the old body), keeping its bar spots; a hand-edited one is left alone. Not yet
  checked in game.
- **Warlock Soulstone (0.2.35, Mikey's ask, 2026-11-18):** one button that uses
  your soulstone if you have one (mouseover, target, else you) and makes one
  if not. In the Mikey collection, body a function: the highest Create
  Soulstone you know and its own stone (`SOULSTONES`), so it's rewritten as
  you learn ranks. The Create Soulstone spells came off the Mikey exclude
  list.
  0.2.36 (Mikey, 2026-11-18): Nectavius (rank 1 only) got "Soulstone", not
  "Minor Soulstone": Forever's spellbook calls rank 1 plain "Create
  Soulstone" (Classic's name for rank 3). The rank is now found by spell ID
  (`IsPlayerSpell`; 693, 20752, 20755, 20756, 20757), the create line by that
  rank's own name. `#showtooltip <stone>` so the button wears the stone's
  icon (Mikey's ask). Not yet checked in game.
  0.2.38 (Mikey's ask, 2026-11-19): `#showtooltip <create spell>` instead,
  the same rank's Create Soulstone as the last line, so the button shows the
  create spell's tooltip and icon. Not yet checked in game.

- **~Toggle (0.2.37, Mikey's ask, 2026-11-19):** paladin, warrior and shaman
  only. `Toggle.lua` remembers the last one-hander (main hand), two-hander
  and shield you wore (`MikeyMacrosCharDB.toggle`, item names from the links),
  at login and on every main/off-hand change. Once all three are known it
  makes a **character** macro `~Toggle` and rewrites it when one changes
  (out of combat; a change in combat waits for it to end). Body: a shield on
  puts on the two-hander (`/equip [equipped:Shields]`), otherwise
  `/equipslot 16` the one-hander and `/equipslot 17` the shield;
  `#showtooltip` shows the item it would switch to. Not placed on a bar.
  Managed like the general ~ macros: hand edits don't last. `/mma toggle`
  prints the three and writes it now. It began as "swap on Righteous Fury
  cast / cancel" (mikey-paladin), dropped because addons can't equip in
  combat and picking up a mob mid-fight was the point. Not yet checked in
  game: in particular that the shield check reads the old state on every
  line of one press (as Classic swap macros rely on), and the in-combat swap.

- **~ macros fully managed (0.2.34, Mikey's ask, 2026-11-18):** `GUARANTEED`
  (~Attack, ~Ranged, ~Focus, ~Cancel) is the source of truth. Once per login
  `EnsureGeneral` makes a missing one and rewrites any whose body differs
  (and its icon, where the entry has one). A hand edit lasts only until the
  next login; changes go in Core.lua. Mikey's call: no flexibility for now.
  Until 0.2.34 an existing one was kept unless it had exactly an old body
  (`RANGED_OLD`, now gone). Generated and collection macros are unchanged.
- **~Cancel is managed (0.2.34, Mikey's ask, 2026-11-18):** it was the
  account's own. New body: `/petfollow` added, `/cancelform [nostealth]`
  before `/cancelaura Prowl` / `Stealth` (a prowling cat stays a cat), the
  non-command `/cancelattack` dropped. Icon 136047, as the accounts had it.
  Mikey checked it in game (2026-11-18): first press drops stealth, second the form.

- **No more Assist (0.2.34, Mikey's ask, 2026-11-18):** the hunter and
  warlock Pet Attack macros (Default) lose `/petassist`; pets stay on
  Passive and fight only when Pet Attack or a `/petattack` line sends them,
  and ~Cancel's `/petfollow` calls them back. Collection macros, so existing
  ones are rewritten by `Refresh`. Pet Stop is the account's own general
  macro, not the addon's.

- **~RM retired (0.2.34, Mikey's ask, 2026-11-18):** no longer made at
  login. mikey-follow's leader button marks the group on a right-click with
  the same `/tm` lines. A `~RM` already saved on an account isn't deleted;
  remove it in game. The older ~RM notes below are history.

- **Druid "Forms" is now "Travel" (0.2.33, Mikey's ask, 2026-11-17):** same
  body (Aquatic Form swimming, else Cat Form). A druid that already has
  "Forms" keeps it until it's deleted by hand; "Travel" is made at the next
  refresh, or with `/mma sync -n Travel`. Not yet checked in game.
- **Druid Prowl icon (0.2.33, Mikey's ask, 2026-11-17: "don't add prowl icon
  to the prowl macro"):** Default's Prowl has a bare `#showtooltip`, so the
  icon follows the line it would use: Cat Form out of cat, Prowl in it. While
  stealthed or in combat in cat no line applies, so it shows the macro's own
  icon. Rewritten at the next refresh. Not yet checked in game.
- **Bracketed spell names (0.2.33, Mikey, 2026-11-17):** Forever's spellbook
  calls the cat charge "Feral Charge (Cat)", 18 characters, so auto mode
  named its macro by initials, "FC(". `AutoName` now drops a bracketed tail
  first: "Feral Charge". The body still uses the full name, since that's the
  spellbook's (whether a bare "Feral Charge" resolves on Forever isn't
  checked). A macro already made keeps its name: delete "FC(" and run
  `/mma sync -n Feral Charge`. Not yet checked in game.
- **Warlock channels (0.2.32, Mikey's ask, 2026-11-14: "default warlock should
  get drain life and drain soul with the corresponding nochanneling:Drain X
  conditions. Same with health funnel"):** Default warlock gets Drain Life
  (mouseover, else target, `/startattack`), Drain Soul (the same, with
  `/stopattack` only when it goes on your target) and Health Funnel. Each
  clause has `[nochanneling:<that spell>]`, so a second press mid-channel does
  nothing instead of restarting it. The Mikey warlock's Drain drops
  `/stopcasting` (Mikey: CC macros only) and gets `[nochanneling:Drain Soul]`;
  it's still on the target only, and it takes Drain Soul, so Default's Drain
  Soul isn't made for Mikey's characters. Made when the spell is learned;
  for one already known, `/mma sync -n <name>` (auto mode only makes macros
  for new spells). Mikey's Drain is rewritten at the next refresh (body
  differs). Not yet checked in game.
- **Old generated helpful macros upgrade themselves (0.2.31, Mikey, 2026-11-14:
  his druids' Mark of the Wild and Thorns had no `@target` clause):** the
  macros 0.2.25 and 0.2.27 changed were made earlier, and generated macros
  aren't rewritten, so they kept `[@mouseover,help,nodead] [] <spell>`
  (Tigrryn, Lyra, Moolah: Mark, Thorns, Healing Touch). `UpgradeGenerated`
  (run from `Refresh`, at login and every refresh) rewrites a character macro
  whose body is *exactly* 0.2.24's or 0.2.25's generated helpful body to the
  current one (`[@mouseover,help,nodead] [@target,help,nodead] [@player]`),
  keeping its name, icon and bar spots. Hand-edited bodies and the followed
  collection's or Default's macros (by name) are left alone. Any class, any
  helpful spell (paladin blessings, Rejuvenation...). No `/mma sync -n`
  needed. Not yet checked in game.
- **Raptor Strike before Mongoose Bite (0.2.30, Mikey, 2026-11-14: "the order
  matters for this macro ... raptor before mongoose"):** the Default
  hunter's "Raptor Strike" macro now runs `/use !Raptor Strike`, then
  `/use Mongoose Bite`. Existing macros are rewritten at the next login or
  `/reload` (the body changed). Not yet checked in game.
  No `/startattack`, on purpose (Mikey, 2026-12-26: "I don't want to
  accidentally pull"): at range it would start Auto Shot.
- **Mikey hunter: every sting excluded (0.2.29, Mikey's ask, 2026-11-13):**
  Serpent, Scorpid and Wyvern Sting join Viper Sting on the Mikey
  collection's hunter exclude list. mikey-halo 0.23.0's sting ring (hunter
  Ring 3) casts them. Khnume follows the Mikey collection (saved
  `collection = "Mikey"`). The existing Serpent and Scorpid macros stay until
  they're deleted by hand. Not yet checked in game.
- **Mikey hunter: every aspect excluded (0.2.17, Mikey's ask, 2026-11-08):**
  Hawk and Cheetah joined Monkey, Pack, Wild and Beast on the Mikey collection's
  hunter exclude list, and its "Aspect" macro (a Cheetah/Hawk castsequence) was
  dropped, since a collection's own macro beats its exclude list. Aspects are cast
  from mikey-halo's hunter Ring 1. An existing "Aspect" macro stays until deleted.
  Not yet checked in game.
- **Mikey hunter's Shot keeps your target (0.2.16, Mikey's ask, 2026-11-08):**
  it used to shoot `[@mouseover,harm,nodead]` over the target, so scanning with
  the mouse started Auto Shot on other mobs. Now `/target [noexists] mouseover`
  (then `/cleartarget [dead][help]` again for a friendly or dead mouseover),
  `/targetenemy [noexists]`, and a plain `/cast !Auto Shot` on the target.
  Not yet checked in game.
- **Weapon imbues excluded for every shaman (0.2.15, Mikey's ask, 2026-11-07):**
  Rockbiter, Flametongue, Frostbrand and Windfury Weapon moved to Default's exclude
  list too (Mikey's shaman follows Default), so the Mikey collection has no
  shaman-only exclusions left. Not yet checked in game.
- **Totems excluded for every shaman (0.2.14, Mikey's ask, 2026-11-07):** the
  totem list (earth, fire, water, air, and the Call / Totemic Recall spells) moved
  from the Mikey collection's exclude list to Default's, so auto mode never makes a
  totem macro whatever collection a shaman follows. Totem macros already made stay
  until deleted. Not yet checked in game.
- **Evasion excluded for rogues (0.2.13, Mikey's ask, 2026-11-07):** added
  to the Default `ns.Exclude("ROGUE", ...)` list, so auto mode never generates
  an Evasion macro. A collection that defines one (ClassicWowForever's Evasion +
  Sprint) still makes it for its followers. An Evasion macro already made stays
  until deleted. Not yet checked in game.
- **`/mma sync -n <name>` (0.2.12, Mikey's ask, 2026-11-07):** one macro
  by name (any case, spaces allowed), through sync's usual fall-through
  (followed collection, Default, generated). Missing: created. Present:
  rewritten in place (keeps bar spots), generated ones included, since naming
  it is asking for it. Learned spells only, like plain sync. `SyncOne` in
  `Core.lua`; documented in `docs/commands.html#mm-sync` and the README.
  **Checked in game (Mikey, 2026-11-07):** works.
- **Default rogue Stealth picks up a target (0.2.11, Mikey's ask,
  2026-11-07):** `/targetenemy [stealth,noharm][stealth,dead]` before the
  Pick Pocket line, as the Mikey collection's SS and Backstab: in stealth with
  no live enemy targeted, it targets the nearest one; a mouseover still wins.
  Existing Stealth macros are rewritten at the next refresh (body differs).
  **Checked in game (Mikey, 2026-11-07):** updated and works.
- **No more opening the macro window (0.2.8, Mikey's call, 2026-11-05):**
  `ShowCharacterMacros` used to `ShowMacroFrame()` and click `MacroFrameTab2`
  after auto mode, `/mma sync` and `/mma resync`. That tainted Blizzard's
  macro window: switching tabs there later runs `EditMacro` (its save), which
  was blocked and blamed on mikey-macros (BugSack, wow1). Now it only prints
  "open /macro, Character tab, ...". Don't open or click Blizzard windows
  from addon code.
- **`~Focus` (0.2.7, Mikey's ask, 2026-11-05):** a fourth guaranteed
  general macro, `/focus [@mouseover,exists] []` (mouseover, else target),
  icon `ability_hunter_snipershot` (132212). For mikey-follow's Partner mode
  (a heal bot outside the group works off its focus). Focus doesn't survive a
  reload or logout (Mikey), so it's pressed once a session. Checked in game
  with mikey-follow's Partner mode (Mikey, 2026-11-05).
- **Switching collections (2026-11-05):** Mikey's rogues were on Default, so
  they had auto mode's `Sinister Strike`, not the Mikey collection's `SS` /
  `Backstab` (Pick Pocket in stealth). `/mma use mikey` + `/mma sync` made
  `SS` and `Backstab` next to the old macro (different names, and sync never
  touches existing ones); the old one is deleted by hand. Plain `/mma clear`
  wouldn't have removed it: it only deletes collection names. Worked as
  expected (Mikey).
- **`~RM` in a group of two (0.2.5, 2026-11-05):** the party lines are
  `[@party1,exists]` / `[@party2,exists]`, so a missing member is skipped
  (same change as mikey-follow 0.7.7). An existing `~RM` keeps its old body:
  delete it and `/reload` to get this one.
- **Hunter review (0.2.4 and 0.2.6, Mikey's ask, 2026-11-05):** every
  character follows Default, and Default had no Hunter's Mark.
  - Default hunter gets **Hunter's Mark** (the Mikey collection's Mark body:
    `/target [@mouseover,harm,nodead]`, `/cast Hunter's Mark`; no
    `/startattack`: marking comes before the pull).
  - **`/startattack` on a hunter starts Auto Shot at range on Forever** (as
    on Retail; on Classic it's melee). Mikey checked it in game. 0.2.4 had
    swapped a hunter's `/startattack` for `/use !Auto Shot` on Classic's
    rule; 0.2.6 put it back: `AutoBody` has no hunter case, and the Mikey
    collection's Arcane, Multi and Aimed are `/startattack` + the shot. The
    hunters' existing generated macros were already right.
- **Bar swapping (`SwapIntoBars`):** a new macro replaces its spell on every
  action slot 1-180, which takes in the stance and form bars too. Checked on
  Retail 2026-10-30 (Mikey): spells the game puts on the rogue's stealth bar get
  their macro there as well.
- **Limits:** 30 character macro slots on Classic Era now (Mikey's hunter,
  2026-11-03; was 18) and on retail; collections can get close.
  **0.2.28 (Mikey, 2026-11-13):** a hunter on Forever (Khnume) got "no free
  character slots" for Multi-Shot with 6 macros and room for more. The limits
  were read from the old globals `MAX_CHARACTER_MACROS` /
  `MAX_ACCOUNT_MACROS`. The Retail API keeps them in `Constants.MacroConsts`
  (Blizzard_MacroUI reads them there, per wow-ui-source), so on Forever the
  code likely fell back to Classic's 18. `CharacterMax` / `AccountMax` read
  `Constants.MacroConsts` first now. The "no free character slots" messages
  also say "(N of M used)". Cause not confirmed: 6 of 18 shouldn't have been
  full either, so the new message's numbers are the next clue. Not yet
  checked in game.

## Collections

| Collection | Classes | Notes |
|---|---|---|
| Default | Druid, Hunter, Mage, Paladin, Priest, Rogue, Shaman, Warlock | No Warrior file yet. Prowl is a `c.form` built body. |
| Mikey | Rogue, Shaman, Hunter, Druid, Warlock, Paladin, Mage, Warrior | Mikey's own; his style rules below. Mage added 2026-11-04 (Polymorph only), Warrior 2026-12-22 (Charge only). |
| Ulako | Shaman, Mage | Placeholder; don't review. |
| ClassicWowForever | Rogue | Snapshot of classicwowforever.com; 8 classes to go. |

**Mikey's macro style** (his collection only; others' collections are theirs):
- No Shift/Ctrl branches inside macros: Shift+1-7 and Ctrl+1-7 are separate
  bars.
- No `@player`, `@focus` or `@cursor` variants. One exception (2026-11-04,
  Mikey's ask): the mage's Polymorph sets your focus (mouseover enemy, else
  target, replacing any focus) and casts on `[@focus]`, so the sheep stays
  your focus; it pairs with mikey-focuscast's buttons.
- `/stopattack` only when the spell goes on your target, never when it goes on
  a mouseover: `/stopattack [@mouseover,noexists][@mouseover,noharm][@mouseover,dead]`
  is true exactly when `[@mouseover,harm,nodead]` fails (2026-11-04, Mikey's
  ask; the mage's Polymorph in Mikey and Default so far).
- Mouseover on harmful ranged spells (`[@mouseover,harm,nodead] []`), but not
  on melee spam.
- Lay on Hands is mouseover-only on purpose (no fallback, so it never lands on
  the wrong unit).
- `/use` rather than `/cast` in most of his files.
- Totems, weapon imbues, poisons and warlock stones/demons live in mikey-ring,
  so they're excluded from macros.
- `Collections/Mikey/Druid.lua`'s header said form numbers other than Bear
  are avoided; since 0.2.53 Travel fills them in with `c.form`.

## ClassicWowForever collection

For guild members new to Forever or to a class, not Mikey's own use. Rules
agreed with Mikey:

- Bodies **exactly as published**; PvP skipped. Only names are ours.
- One macro per **main spell** (the spell on the unmodified button):
  class-wide first, then site order. Other specs' duplicates and item-only
  macros are listed at the bottom of each file with the reason.
- `learn` = main spell; `spells` = every spell in the body.
- Overlap with Default is intentional: changing Default must not change these.
- Credit header required: the site is CC BY 4.0 (credit with a link). The
  addon is CC BY-NC-SA 4.0.
- One-time snapshot (reviewed by the site 12 Oct 2026, taken 25 Oct 2026); no
  refresh process.

**Doing the remaining classes** (druid, hunter, mage, paladin, priest, shaman,
warlock, warrior):

1. Open `https://classicwowforever.com/macros/` in the built-in browser. The
   spec sections only exist in the rendered page; the sandbox network blocks
   the site, and a plain fetch from a script only sees the class-wide section.
2. Paste `tools/classicwowforever/snapshot.js` into the page, then
   `await cwfSnapshot("hunter", "HUNTER")`. It returns `{ errs, text }`; fix
   any `errs` (long or duplicate names) with the `names` override map, keyed by
   the site's macro id.
3. Write `text` to `Collections/ClassicWowForever/<Class>.lua` (CRLF), add it
   to the `.toc`, and update the README's collections table.
4. Spot-check with `tools/trimtest.py` at a few levels and against slot counts.

The script reproduces `Rogue.lua` byte for byte. Checked 25 Oct 2026: 481
macros on the site, 358 of them non-PvP.

## Parked ideas (Mikey's call when to pick up)

- **`/startattack` acquires a target by itself** (confirmed by Mikey in game
  on Classic, Retail and Forever, 2026-11-02): with no target, or a dead one,
  it picks one up. So out of stealth nothing extra is needed. In stealth, where
  `/startattack` would break stealth, the rogue's pattern is
  `/targetenemy [stealth,noharm][stealth,dead]` (stealth inside each bracket;
  `[stealth][noharm][dead]` would retarget on every press in stealth).
- **`/targetenemy [noharm][dead]` before `/startattack`** as the standard
  "acquire then act" pattern. It would be stealth-gated for rogue/druid and
  skipped for CC, heals and pet spells, and could go into the Mikey
  collections and `AutoBody`. Mikey wants to think about it first.
- **Hunter `/startattack`** stays as is: Forever swaps between Auto Shot and
  melee by itself.
- **Account-wide default collection** (planned; see `docs/roadmap.html`).
- **Slash commands (done 2026-10-30):** `/mma` and `/mikeymacros`, the mikey
  addons' standard; the old `/mm` still works as a hidden alias.
- **Linter:** the VS Code extension tolerates `learn` but doesn't check it
  (e.g. that `learn` names a spell in `spells`). It also flags names shared
  with other collections, which is expected for ClassicWowForever.
- **Docs:** public on GitHub Pages (`docs/`, code-monkie.github.io/mikey-macros);
  the repo itself is private.

- **Automatic runs skip when nothing changed (0.2.39, Mikey's ask,
  2026-11-20, from the performance review):** `Schedule` takes a fingerprint
  first (spell IDs as a count and two sums, the shapeshift forms' spell IDs,
  the main-hand item ID, the followed collection and auto mode) and does
  nothing when it matches the last run's. Full runs whatever the fingerprint:
  the first run of each login or `/reload` that finds a spellbook (an empty
  book keeps them full), after `PLAYER_LEVEL_UP` and `LEARNED_SPELL_IN_TAB`,
  and `/mma update`, `sync` and `resync` as before (they don't go through
  `Schedule`). A form event whose forms didn't change (stealth or a form going
  on or off) isn't scheduled at all. During a run each spellbook read
  (`KnownSpells`, `ClassSpells`) is made once and shared (`runCache`).
  Mikey's rule: a change the fingerprint misses lasts until the next reload,
  login, level-up, new spell or `/mma update` at most. The trade-off he
  accepted: a hand edit to a managed macro lasts until the next full run
  instead of seconds. `/mma check` prints the last run, whether the next
  would run, and the fingerprint. If a macro ever needs something new (a
  talent, another equipment slot), add it to `Fingerprint`. Not yet checked
  in game.

- **ES-R1 (0.2.40, Mikey's ask, 2026-11-22):** the Mikey shaman collection
  has `ES-R1`, rank 1 Earth Shock on the mouseover, else the target, as the
  druid's `MF1` does Moonfire. It comes once you know Earth Shock. Not yet
  checked in game.

- **Searing Pain sends the pet (0.2.41, Mikey's ask, 2026-11-23: "should pet
  attack with any pet"):** the Mikey warlock collection has its own
  `Searing Pain`: auto mode's body (`/startattack`, the spell on the
  mouseover, else the target) plus `/petattack [@mouseover,harm,nodead] []`,
  so any demon goes in on the same mob (SB still sends only the Imp). Same
  name as the generated macro, so it's rewritten at the next refresh and
  keeps its bar spots. Not yet checked in game.

- **Full character tab spills to General (0.2.42, Mikey's ask, 2026-11-24: his
  druid hit the cap; "Instead of failing, I'd like future macros to be generated
  into the General Tab with the Class prefix and then a shortened name"):** when
  the character tab is full, `Make` puts a new macro (auto mode, `/mma sync`,
  `sync -n`) on the General tab as `GeneralName(name)`: a two-letter class tag
  and a space (`CLASS_TAG`: DR, HU, MA, PA, PR, RO, SH, WL, WR...), then the
  name, or its initials when it won't fit in the 13 left ("DR Rejuvenation",
  "DR MotW"). `CharacterMacros` now also returns the class's General-tab macros
  (names starting with the tag), and `Lookup(have, name)` finds a macro under
  either name, so Refresh keeps a spilled collection macro trimmed (`EditMacro`
  keeps the macro's own name), sync doesn't make it twice, `/mma list` says
  have, and `/mma clear` deletes it. Bar swapping works by name, so a spilled
  macro replaces its spell on the bars too. The "full" messages are now "no
  free macro slots (character N of M, general N of M)". General macros belong
  to the account, so every character of that class on it shares them; two of
  different levels would rewrite a spilled collection macro back and forth (the
  last refresh wins). Existing character macros don't move. `~Toggle`
  (Toggle.lua) still needs a character slot. Not yet checked in game.

- **Ghost Wolf without `!` (0.2.43, Mikey, 2026-11-25):** with 2/2 Improved
  Ghost Wolf the macro stopped working until Mikey took the `!` off. In game,
  `C_Spell.GetOverrideSpell(2645)` gave 1238640: Forever swaps a talented spell
  for another, plain `/use Ghost Wolf` follows the swap, and `/use !Ghost Wolf`
  stays on the old spell and does nothing. Default shaman's Ghost Wolf is now
  `/use [nomounted,noform] Ghost Wolf` (a shaman's only form, so a second press
  still doesn't turn you back). Rewritten at the next refresh (body differs),
  over Mikey's hand edit. Any other `!` macro (auto mode puts it on forms,
  stances, stealth, aspects) can break the same way once a talent swaps its
  spell; check with `GetOverrideSpell`. Ulako's `U_Wolf` left as it is.
  Mikey's call (same day): keep both `nomounted` and `noform`. **Checked in game
  (Mikey, 2026-11-25):** works, and a second press keeps you a wolf. `nomounted`
  waits for a shaman with a mount (level 40).

- **~Cancel drops Divine Shield and Divine Protection (0.2.44, Mikey's ask,
  2026-11-26):** `/cancelaura Divine Shield` and `/cancelaura Divine
  Protection` were added after the aspect lines, before `/use !Devotion Aura`.
  The body is 235 of 255 characters (179 before). It's managed, so every
  account's ~Cancel is rewritten at the next login. Whether `/cancelaura`
  drops Forever's Divine Shield in combat isn't checked (Retail made some
  buffs uncancellable by macro). Not yet checked in game.
- **~Cancel no longer casts Devotion Aura (0.2.45, Mikey's ask, 2026-11-27:
  "remove dev aura from the cancel macro"):** the last line, `/use !Devotion
  Aura`, is gone; the body is 215 of 255 characters. Rewritten on every
  account at the next login. Not yet checked in game.
- **Stun without Pick Pocket (0.2.46, Mikey's ask, 2026-11-27: "please
  remove pickpocket from the stun macro"):** the Mikey rogue's Stun is now
  `/use [stealth] Cheap Shot; Kidney Shot` alone; its `/use [stealth] Pick
  Pocket` line and Pick Pocket in its `spells` are gone. Rewritten at the
  next refresh (body differs). The Default collection's Cheap Shot opener
  still has its Pick Pocket. Not yet checked in game.
- **No Distract macro (0.2.47, Mikey, 2026-11-27: "I find I don't like the
  @cursor for it", then "exclude it at the default level"):** the Default
  rogue's `/use [@cursor] Distract` macro is gone and Distract is on the
  Default exclude list, so no collection or auto mode makes one for any
  rogue (a followed collection's own Distract macro would still win; none
  has one). A Distract macro already made isn't deleted: delete it by hand
  (Mikey is). Use the spell itself on a bar. Not yet checked in game.
- **Review fixes (0.2.48, 2026-11-28):**
  - `~Focus` is now `/clearfocus` then `/focus [@mouseover,exists,nodead]
    mouseover; [@target,exists,nodead] target`, mikey-follow 0.13.1's lines:
    the old empty `[]` focused the soft target (a friendly NPC in front of
    you) with nothing under the mouse and nothing targeted. Rewritten on every
    account at the next login (managed).
  - Collection macros made by auto mode when a spell is learned now get the
    255-character check Refresh and Sync already had; a long one is reported
    in chat and not made, instead of being cut short.
  Not yet checked in game.
- **Stun picks a target (0.2.49, Mikey's ask, 2026-11-28: "rogue stun macro
  needs the target selection prologue - if mouseover target moueover, if not
  next target"):** the Mikey rogue's Stun starts with `/target
  [@mouseover,harm,nodead] mouseover` (a living enemy under the mouse becomes
  your target) and `/targetenemy [noharm][dead]` (with no living enemy
  targeted, the nearest one), then `/use [stealth] Cheap Shot; Kidney Shot`.
  The `/targetenemy` only fires without a living enemy target, so a press
  never cycles you off your mob; targeting doesn't break stealth. Rewritten
  at the next refresh (body differs). Mikey's message was cut off after "and";
  what came next isn't known yet. Not yet checked in game.

- **HT2 waits for rank 2 (0.2.50, Mikey, 2026-11-30: a new druid got HT2 with
  only rank 1, and it took Healing Touch's bar button, since the last macro
  made for a spell wins in `SwapIntoBars`):** `learn` matched names only,
  and every rank has the same name. `KnownSpells` and `ClassSpells` now also
  list a ranked spell as `"<name>(Rank N)"` (from the spellbook's `subName`,
  `AddRanked`), so an entry can `learn` a rank: HT2 has `learn = "Healing
  Touch(Rank 2)"`. In `AutoCreate` a ranked name makes only a collection macro
  that learns it, never a generated one; the rest are just marked known. A
  macro learned from a ranked name doesn't swap onto bars (bar spells are
  matched by plain name), so HT keeps the button and chat says to drag HT2.
  MF1 and ES-R1 (rank 1) don't need it. A druid that knows rank 2 but has no
  HT2 gets it at the next run. Not yet checked in game, including whether
  Forever's `subName` reads "Rank 2"; if it doesn't, HT2 is never made
  automatically.

- **~Uhoh and ~Bandage moved here (0.2.51, Mikey, 2026-11-30: "Move, always
  on, rename Uhoh to ~Uhoh"):** from mikey-common (0.21.0-0.39.1; the full
  history is in its CLAUDE.md), after a review of every addon that writes
  macros. `Consumables.lua`, next to `Toggle.lua`:
  - **~Uhoh:** your best healthstone, every healing potion you carry best
    first, and your best food (`[nocombat]`; the stone and potions get
    `[combat]` then). Stones and potions from its tables, food read from
    tooltips. The old General macro `Uhoh` is renamed `~Uhoh` in place the
    first time it runs on each account (it should keep its bar spots; not
    yet checked).
  - **~Bandage:** the best bandage your First Aid can use, on mouseover, else
    friendly target, else you.
  - Always on, like the other `~` macros: mikey-common's switches are gone.
    One frame and one 0.2 s timer run both (bags, combat end, level-up,
    skill changes, and 3 s after login).
  - `/mma uhoh` and `/mma bandage` rewrite them now and say what they hold.
    The per-item food readout `/mco uhoh` had (from the 0.36.x hunt) is left
    out; bring it back if food goes wrong again.
  - **Shared write (Core):** `WriteGeneral(name, body, icon)` (also
    `ns.WriteGeneral`) is the one write for managed General macros: made if
    missing, rewritten in place only when the text differs, out of combat
    only. `EnsureGeneral` uses it too (same messages as before). `SameText`
    compares without carriage returns and trailing space; Refresh now
    compares through it too (it compared exactly). ~Toggle keeps its own
    write (a character macro, with its own messages); it already trimmed the
    same way.
  - The TOC gained a file: **full game restart**, not `/reload`.
  - Documented in `docs/commands.html#mm-uhoh`, along with `#mm-toggle`
    (missing from the docs until now). The same day the rest of the
    commands page and the writing guide were brought up to the current
    ~ macros (managed, ~RM retired) and the named-unit friendly pattern.
  **Checked in game (Mikey, 2026-11-30):** "my nominal testing looks good for
  macros": Uhoh renamed to ~Uhoh and its text looks right. Still to watch
  in play: rewrites as bags change, food, ~Bandage.

- **Travel Form in Travel (0.2.52, Mikey, 2026-12-02: learning Travel Form
  made its own macro instead of joining Travel):** the Mikey druid's Travel
  is `/use [swimming] !Aquatic Form; [outdoors] !Travel Form; !Cat Form`,
  with Travel Form in `spells`, so it's covered and auto mode makes no
  macro for it. Indoors (no Travel Form) it's Cat Form. A `Travel Form`
  macro already made stays until deleted by hand. **Checked in game (Mikey,
  2026-12-02): "fixed".**
- **Travel with form guards (0.2.53, Mikey, 2026-12-03: "it's recasting
  travel form even if I'm in that form"):** `!` didn't stop the recast on
  Forever, so Travel is a `c.form` built body: `[swimming,noform:A] Aquatic
  Form; [swimming]; [outdoors,noform:T] Travel Form; [outdoors]; [noform:C]
  Cat Form`. The empty clauses stop a press in the form you'd get from
  falling through to the next one. Only known forms are written; a known
  form not yet on the stance bar gets its old `!` clause. `trimtest.py`
  skips function bodies, so this was checked by eye. Not yet checked in
  game.
- **Eagle Eye excluded for Mikey's hunters (0.2.54, Mikey's ask,
  2026-12-03):** mikey-halo 0.29.0's hunter Utility ring casts `!Eagle Eye`,
  so the Mikey collection's exclude list drops Default's Eagle Eye macro for
  his characters. Default keeps it for everyone else. An Eagle Eye macro
  already made isn't deleted: delete it by hand. Not yet checked in game.

- **~Uhoh and ~Bandage keep the question mark (0.2.55, Mikey's screenshot,
  2026-12-04: ~Bandage held Silk Bandage but wore another bandage's icon):**
  `GetMacroInfo` returns the icon `#showtooltip` is showing, not the saved
  one, so `WriteGeneral`'s "an existing one keeps its own" wrote the old
  bandage's picture in as the icon when the text changed, and the game only
  swaps the icon of a question-mark macro. Consumables now passes `ns.ICON`
  (134400). With that icon `WriteGeneral` can't compare icons, so it writes
  once a session (`pinned`; fixes a frozen icon at the next login or
  `/reload`) and then only on a text change. The other ~ macros are
  unchanged (fixed text, or their own icon). Not yet checked in game.

- **~Bandage changes are logged (0.2.56, Mikey's ask, 2026-12-11: "log when
  the bandage macro updates"):** `BandageWrite` reads the macro's body before
  writing (`GetMacroBody`), and when the write is "rewritten" and the text
  differs (carriage returns and trailing space ignored, as `SameText`), it
  prints "~Bandage now uses <new> (was <old>).", names from the `item:` ID
  (`C_Item.GetItemNameByID`, else "item N"; "no bandage" for none). The
  0.2.55 once-a-session icon write has the same text, so it stays quiet; a
  new ~Bandage already says "made". ~Uhoh isn't logged (only asked for
  ~Bandage). Not yet checked in game.

- **No Enrage macro (0.2.57, Mikey's ask, 2026-12-11):** Enrage is on the
  Default druid exclude list, so no druid gets one from auto mode (Default's
  excludes apply under every collection, Mikey's included). One already made
  stays until deleted by hand. Not yet checked in game.

- **Stun targets only in stealth (0.2.58, Mikey's ask, 2026-12-21: "kidney
  shot should be fully excluded from targeting above"):** 0.2.49's two
  target lines now carry `stealth` (`/target [@mouseover,harm,nodead,stealth]
  mouseover`, `/targetenemy [stealth,noharm][stealth,dead]`, stealth inside
  each bracket as Default's Stealth does). Out of stealth Kidney Shot stays
  on the target holding your combo points. Rewritten at the next refresh.
  Not yet checked in game.

- **Mikey warrior collection, with Charge (0.2.59, Mikey's ask,
  2026-12-22):** `Collections/Mikey/Warrior.lua`, one macro for now. A living
  enemy under the mouse becomes the target, else `/targetenemy
  [noharm][dead]` picks the nearest when you have no living enemy targeted
  (0.2.49's Stun lines); then a plain `/use Charge` (no conditions, so the
  macro always shows Charge's icon; Mikey, same day), then Hamstring on the
  mouseover, else the target. Hamstring's line appears once it's learned, and it gets no
  macro of its own (covered). `/dismount [mounted]` first. No `/startattack`:
  Charge starts your attack by itself on Forever, and `/stopattack` in the
  macro doesn't stop it (Mikey, checked in game 2026-12-22). A warrior needs `/mma use mikey`; a
  generated Charge macro is then rewritten in place. A new file in the TOC:
  **full game restart**. Not yet checked in game.

- **~Cancel drops Blessing of Protection (0.2.60, Mikey's ask, 2026-12-22):**
  `/cancelaura Blessing of Protection` is the last line. 250 of 255
  characters then; 0.2.61 made room.
  Managed, so every account's ~Cancel is rewritten at the next login or
  `/reload`. Checked in game
  (Mikey, 2026-12-22): works.

- **Paladins get their own cancel macro (0.2.61, Mikey's ask, 2026-12-22: "it
  would wholly replace the general macro for paladins only"):** a character
  macro, `~Cancel Paladin`, made and rewritten at login by `PaladinCancel`
  (Core.lua), whatever collection is followed. Not a collection macro: those
  hang on a learned spell and would take that spell's own macro.
  - Holds `/dismount`, `/stopattack`, and `/cancelaura` for Aspect of the
    Pack, Divine Shield, Divine Protection and Blessing of Protection (143
    characters). No `/cancelform`: a paladin's aura may count as a form on
    Forever (not checked).
  - Its own name, since macros are found by name. `SwapPaladinCancel` puts it
    on every button holding the general `~Cancel`, at each login and
    `/mma bar`; new paladins get it on bar 5 button 4 (`CancelIndex`).
  - Runs after `Adopt`, which takes a level 1 character with no character
    macros as brand new. Character tab full: chat says so, `~Cancel` stays.
  - The general `~Cancel` lost Divine Shield and Divine Protection and gained
    Ice Block: 216 of 255 characters.
  `/reload` is enough. Checked in game
  (Mikey, 2026-12-22): works.

- **Conjure Water and Conjure Food excluded for Mikey's mages (0.2.62,
  Mikey's ask, 2026-12-23):** mikey-halo 0.30.0's Conjure ring (Ring 4) casts
  them. Conjure Mana Agate stays off the list, since listing it would drop
  Default's Mana Gem macro. Macros already made aren't deleted: delete them
  by hand. `/reload` is enough. Not yet checked in game.

- **Frost Armor excluded for Mikey's mages (0.2.63, Mikey's ask,
  2026-12-23):** mikey-halo 0.30.0's Armor ring (Ring 3) casts it. A Frost
  Armor macro already made isn't deleted. `/reload` is enough. Not yet
  checked in game.

- **~Drink for mages (0.2.64, Mikey's ask, 2026-12-23: "drinks the highest
  current level of conjured water"):** a managed General macro in
  `Consumables.lua`, made and rewritten only on a mage, like ~Bandage: the
  best conjured water in the bags that the mage's level allows, by item ID.
  With none, it points at the best one for the level, so the button shows a
  greyed water. No slash command and no chat line on a change. Classic's item
  IDs; only 5350 checked on Wowhead Forever. `/reload` is enough. Not yet
  checked in game.

- **Ravage rolled into Shred for Mikey's druids (0.2.65, Mikey's ask,
  2026-12-24: "I want it to roll up into Shred, switched based on stealth
  status"):** a `Shred` entry in `Collections/Mikey/Druid.lua`: Ravage in
  stealth, Shred out of it. `/startattack` only out of stealth, with the
  rogue's stealth targeting line in its place. Until Ravage is learned it's
  Shred alone. An existing Shred macro is rewritten where it is; a Ravage
  macro already made isn't deleted. `/reload` is enough. **Accepted in game
  (Mikey, 2026-12-24): "shred macro works".**

- **Druid buttons shared by form (0.2.66, Mikey's ask, 2026-12-24, after a
  review of the Mikey collection and Bootsy's 40 druid macros):** in
  `Collections/Mikey/Druid.lua`:
  - `Maul`: Claw in cat, Maul in bear. `Growl`: Cower in cat, Growl in bear.
    `Feral Charge`: the Cat or Bear one (auto mode had made three macros: the
    spellbook lists a plain one too). From caster form each shifts to bear
    first. From cat they no longer do; the `Bear` macro does. Cat Form's
    number comes from `c.form`.
  - `Cure Poison`: Abolish Poison once known, else Cure Poison ("a pure
    upgrade").
  - Macros of those names are rewritten where they are. The leftovers (Claw,
    Feral Charge2, DR Feral Charge3, DR Cower, DR AP) aren't deleted.
  - Also suggested, not picked: Swipe + Rake, Roar + Rip, Challenging Roar +
    Tranquility, Prowl + Dash; and Soothe Animal's generated macro opens with
    `/startattack`, which attacks the beast.
  `/reload` is enough. Not yet checked in game.

- **Feral Charge simplified (0.2.67, Mikey, 2026-12-24: "No need to
  overcomplicate"):** the plain `/use Feral Charge` casts the right charge in
  both forms (Mikey, in game), so 0.2.66's form checks and shift to bear are
  gone. A living enemy under the mouse becomes the target first
  (`/target [@mouseover,harm,nodead] mouseover`), then `/startattack` and the
  charge. `/reload` is enough. **Accepted in game (Mikey, 2026-12-24).**

- **Maul renamed Feral Attack (0.2.68, Mikey's ask, 2026-12-24):** the Maul /
  Claw button. New collection field `was` (the entry's old name): `Refresh`
  renames an existing macro of that name in place, then looks the macros up
  again, since the game re-sorts them by name. Nothing happens if one with the
  new name exists. `/reload` is enough. **Accepted in game (Mikey,
  2026-12-24): "feral attack works".**

- **Feral Charge's /use line kept (0.2.69, Mikey, 2026-12-24: "the actual /use
  Feral Charge is being dropped on rewrite"):** `KnownOnly` drops clauses for
  spells in `spells` that aren't known, and the plain "Feral Charge" evidently
  isn't always in the spellbook (the Cat and Bear ones are). It's now only in
  `learn`, so it's never trimmed and still gets no macro of its own.
  `/reload` is enough. **Accepted in game (Mikey, 2026-12-24).**

- **~Attack and ~Ranged keep the question mark (0.2.70, Mikey, 2026-12-25: a
  thrown weapon on Dead Spool, but ~Ranged showed a crossbow):** 0.2.55's bug
  again. Both had no icon in `GUARANTEED`, so a past text rewrite saved the
  picture showing then (on disk: MIKEYKHAN2003 135531, MIKEYKHAN 134919; the
  other two still 134400). They now pass `ICON`, so the first login or
  `/reload` on each account puts the question mark back; that write is silent
  when the text is the same. **Accepted in game (Mikey, 2026-12-26).**

- **No Bestial Wrath macro (0.2.71, Mikey's ask, 2026-12-26):** on the Mikey
  hunter exclude list. It has one rank (Method's and Wowhead's Forever pages)
  and nothing to target (it was on mikey-halo's Utility ring too, until 0.31.4,
  2026-12-28). A macro already
  made isn't deleted; Mikey removes it by hand. **Accepted in game (Mikey,
  2026-12-26).**

- **Hunter Pet Attack: `/petattack` last (0.2.72, Mikey, 2026-12-27: "half of
  the time the pet charge/attacks then runs back to me"):** it was above Dash,
  Dive and Charge. The likely cause: a pet spell after it replaces the attack
  order, and once the spell is done a pet on Passive comes back; with the spell
  on cooldown the order stood, hence half the time. Keep `/petattack` after any
  pet spell. Tried by hand first (Mikey: "seems to be working with that
  change"). An existing Pet Attack is rewritten at the next refresh. `/reload`
  is enough. **Accepted in game (Mikey, 2026-12-27).**

- **Rake shares its button with Nature's Swiftness (0.2.73, Mikey's ask,
  2026-12-27: "rake in cat form, or nature's swiftness when in no stance"):** a
  `Rake` entry in `Collections/Mikey/Druid.lua`; nothing in bear.
  `/startattack` only in cat and out of stealth. Until one of the two is known
  it's the other alone. An existing `Rake` or `DR Rake` is rewritten where it
  is. The hand-made `D - Rake` (MIKEYKHAN, General tab) isn't found by that
  name: Mikey renames it `DR Rake`. `DR NS` isn't deleted. `/reload` is
  enough. **Accepted in game (Mikey, 2026-12-28).**

- **Bear macros take Dire Bear Form, no `!` (0.2.74, Mikey's ask,
  2026-12-28):** Bear, Feral Attack, Swipe, Growl, Roar and Bash in
  `Collections/Mikey/Druid.lua` get their shift from `ToBear(c)`: Dire Bear
  Form once known (40; Bear Form's rank 2 under another name), Bear Form until
  then. Listing only Bear Form could have lost the shift at 40, if the
  spellbook drops it then. The `!` did nothing behind `[noform:1]`. Travel
  keeps its `!` fallback. Still assumes bear is form 1. `/reload` is enough.
  **Accepted in game (Mikey, 2026-12-28)**; the Dire Bear half can't be
  checked before 40.

- **~Cancel keeps Aspect of the Cheetah (0.2.75, Mikey's ask, 2026-12-29:
  "cancel macro should cancel pack but not cheetah"):** the `/cancelaura
  Aspect of the Cheetah` line is gone from `CANCEL_BODY`; Pack is still
  cancelled (it dazes the whole party, Cheetah only you). 182 of 255.
  `~Cancel Paladin` never had Cheetah. Managed, so each account's ~Cancel
  is rewritten at the next login or `/reload`. Not yet checked in game.

- **~Bandage: First Aid not learned means no bandage (0.2.76, Mikey,
  2026-12-30: "doesn't honor the current first aid, and updates the macro to
  bandages they can't use"):** Dead Spool, no First Aid, got Silk Bandage (100).
  `FirstAidRead` returned nil both for "not learned" and "can't read", and nil
  fell back to `C_Item.IsUsableItem`, which evidently says yes without the
  skill. Not in the `GetProfessions` list is now 0 (not kept, so it's read
  again next time); the fallback is only for a client without that list.
  `/mma bandage` says "First Aid 0 (not learned)". `/reload` is enough.
  **Checked in game (Mikey, 2026-12-30).**

- **No Water Breathing macro (0.2.77, Mikey's ask, 2026-12-30):** on the
  Default shaman exclude list (so every collection), next to Water Walking and
  Far Sight. mikey-halo 0.34.0's shaman Utility ring (Ring 6) casts all three.
  One already made isn't deleted: delete it by hand. `/reload` is enough.
  **Accepted in game (Mikey, 2027-01-01).**

- **No Totemic Call macro (0.2.78, Mikey's ask, 2027-01-01):** on the Default
  shaman exclude list (so every collection). Totemic Recall was already there,
  but Forever's name for the spell is Totemic Call, and the list matches by
  name. One already made isn't deleted: delete it by hand. `/reload` is
  enough. Accepted in game (Mikey, 2027-01-02).

- **HL3, rank 3 Holy Light (0.2.79, Mikey's ask, 2027-01-01):** in the Mikey
  paladin collection, `learn = "Holy Light(Rank 3)"` as the druid's HT2. Holy
  Light itself is spelled out there too (same body as the generated one), since
  HL3 covers the spell and sync would skip it. A paladin that already knew rank
  3 has it in `autoKnown`, so HL3 isn't made by itself: `/mma sync -n HL3`.
  Accepted in game (Mikey, 2027-01-02).

- **Sync ignores ranked names (0.2.80, Mikey, 2027-01-01: "why would it create
  a tonne of blessing and [seal] macros when clearly those should all be
  excepted"):** a 0.2.50 miss. `AddRanked` puts "Seal of Light(Rank 1)" in
  `ClassSpells`, and only `AutoCreate` skipped such names; `Sync` and `SyncOne`
  checked them against `excluded` and `covered`, which hold plain names. Each
  one that got through made a macro for a single rank, under the plain
  `AutoName`. Both skip ranked names now; a collection macro that learns a rank
  (HT2, HL3) goes through `Definitions`, so it's unaffected. Anything new that
  walks `ClassSpells` to generate macros must skip them too. Macros already
  made are deleted by hand. Accepted in game (Mikey, 2027-01-02).

- **DI without `[@player]` (0.2.81, Mikey's ask, 2027-01-01):** Divine
  Intervention is in the Default paladin collection (so every paladin gets it),
  mouseover friend, else friendly target. It can't be cast on yourself, so the
  generated body's last step was no use. Same name as the generated macro (DI),
  so one already made is rewritten in place. 0.2.82 (same day): `#showtooltip
  Divine Intervention`, as LoH, since without `[@player]` no clause matches
  when no friend is targeted. Accepted in game (Mikey, 2027-01-02).
