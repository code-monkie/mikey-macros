# Changelog: mikey-macros

What changed, in more detail than a commit message holds. Newest first. One
dated section per batch of work, with the version bump, what changed and why
(Mikey's own words where CLAUDE.md quotes them), and whether it was checked in
game. CLAUDE.md has the full story. Mikey's addons and WTF have their own
changelog in the outer repo (`_forever_\CHANGELOG.md`).

The log starts with the 2026-11-28 changeset. Earlier history is only in git.

## 2027-01-01: 0.2.77 -> 0.2.82, sync keeps to the skip lists; no Totemic Call macro; a rank 3 Holy Light; Divine Intervention without the self-cast step

- **0.2.82** (Mikey's ask, 2027-01-01). DI's tooltip line names the spell
  (`#showtooltip Divine Intervention`), so the button keeps its icon and
  tooltip with no friend targeted, as Lay on Hands does. File:
  `Collections/Default/Paladin.lua`. `/reload` is enough. Accepted in
  game (Mikey, 2027-01-02).

- **0.2.81** (Mikey's ask, 2027-01-01). Divine Intervention (DI) is now a
  Default paladin macro: the friend under the mouse, else your friendly target.
  The generated one ended in `[@player]`, but you can't cast it on yourself. A
  DI already made is rewritten and keeps its bar spot. File:
  `Collections/Default/Paladin.lua`. `/reload` is enough. Accepted in
  game (Mikey, 2027-01-02).

- **0.2.80** (Mikey, 2027-01-01: `/mma sync` made blessing, seal and aura
  macros that "should all be excepted"). Since 0.2.50 the spell list also holds
  ranked names ("Seal of Light(Rank 1)"), and sync checked those against skip
  lists that hold plain names, so they got through, tied to one rank. Sync and
  `/mma sync -n` now ignore ranked names for generated macros, as auto mode
  already did; HT2 and HL3 still work. Macros already made aren't deleted.
  File: `Core.lua`. `/reload` is enough. Accepted in game (Mikey, 2027-01-02).

- **0.2.79** (Mikey's ask, 2027-01-01: "a separate paladin holy light macro
  targeted at rank 3"). New Mikey paladin macro HL3: Holy Light(Rank 3) on the
  friend under the mouse, else your friendly target, else you. Holy Light is
  unchanged. A paladin that already knows rank 3 needs `/mma sync -n HL3` once;
  others get it when they learn the rank. File: `Collections/Mikey/Paladin.lua`.
  `/reload` first. Accepted in game (Mikey, 2027-01-02).

- **0.2.78** (Mikey's ask, 2027-01-01: "totemic call doesn't need a macro").
  Shamans get no Totemic Call macro. The list only had Totemic Recall, the
  spell's Retail name. One already made isn't deleted. File:
  `Collections/Default/Shaman.lua`. `/reload` is enough. Accepted in
  game (Mikey, 2027-01-02).

## 2026-12-30: 0.2.75 -> 0.2.77, ~Bandage skips bandages you have no First Aid for; no Water Breathing macro

- **0.2.77** (Mikey's ask, 2026-12-30). Shamans get no Water Breathing macro:
  mikey-halo 0.34.0's Utility ring casts it, with Water Walking and Far Sight,
  which were already left out. One already made isn't deleted. File:
  `Collections/Default/Shaman.lua`. `/reload` is enough. Accepted in game
  (Mikey, 2027-01-01).

- **0.2.76** (Mikey, 2026-12-30: it "updates the macro to bandages they can't
  use"). A character who hasn't learned First Aid got Silk Bandage. With no
  First Aid found, the pick was left to the game's "is this usable" check,
  which says yes. Now not learned counts as skill 0, so ~Bandage holds none.
  Characters with First Aid are unchanged. File: `Consumables.lua`. `/reload`
  is enough. Checked in game (Mikey, 2026-12-30).

## 2026-12-29: 0.2.74 -> 0.2.75, ~Cancel keeps Aspect of the Cheetah

- **0.2.75** (Mikey's ask, 2026-12-29: "cancel macro should cancel pack but
  not cheetah"). The general `~Cancel` no longer has `/cancelaura Aspect of the
  Cheetah`; `/cancelaura Aspect of the Pack` stays. File: `Core.lua`
  (`CANCEL_BODY`, 182 of 255). Managed, so every account's ~Cancel is
  rewritten at the next login or `/reload`. Not yet checked in game.

## 2026-12-27: 0.2.71 -> 0.2.74, the hunter's pet stays on the mob after Charge; druid Rake / Nature's Swiftness; Dire Bear Form

- **0.2.74** (Mikey's ask, 2026-12-28). The six Mikey druid macros that shift
  to bear (Bear, Feral Attack, Swipe, Growl, Roar, Bash) use Dire Bear Form
  once it's known, and lose a `!` that did nothing. File:
  `Collections/Mikey/Druid.lua`. `/reload` is enough. Accepted in game (Mikey,
  2026-12-28); Dire Bear Form itself can't be checked before 40.

- **0.2.73** (Mikey's ask, 2026-12-27). The Mikey druid Rake macro casts Rake
  in Cat Form and Nature's Swiftness in no form. The hand-made `D - Rake` has
  to be renamed `DR Rake` to be picked up. File: `Collections/Mikey/Druid.lua`.
  `/reload` is enough. Accepted in game (Mikey, 2026-12-28).

- **0.2.72** (Mikey, 2026-12-27: "half of the time the pet charge/attacks then
  runs back to me"). The hunter Pet Attack macro now sends the attack last,
  after Dash, Dive and Charge, which likely replaced it. File:
  `Collections/Default/Hunter.lua`. `/reload` is enough. Accepted in game
  (Mikey, 2026-12-27).

## 2026-12-26: 0.2.69 -> 0.2.71, ~Ranged's icon follows the weapon again; no Bestial Wrath macro

- **0.2.71** (Mikey's ask, 2026-12-26). Mikey hunters get no Bestial Wrath
  macro: it has one rank and is on the Utility halo. One already made isn't
  deleted. File: `Collections/Mikey/Hunter.lua`. `/reload` is enough. Accepted
  in game (Mikey, 2026-12-26).

- **0.2.70** (Mikey, 2026-12-25: a thrown weapon, but ~Ranged showed a
  crossbow). An old rewrite had saved the crossbow as the macro's own icon, so
  `#showtooltip` couldn't change it. ~Attack and ~Ranged now always get the
  question mark icon. File: `Core.lua`. `/reload` is enough. Accepted in
  game (Mikey, 2026-12-26).

## 2026-12-21: 0.2.58 -> 0.2.69, Stun targets only in stealth; Mikey warrior Charge; ~Cancel drops BoP; paladins' own ~Cancel; no conjure or Frost Armor macros; ~Drink for mages; Ravage in Shred; druid bear / cat buttons

On disk, not yet committed, on top of the 0.2.57 commit.

- **0.2.69** (Mikey, 2026-12-24: "the actual /use Feral Charge is being dropped
  on rewrite"). The plain spell name isn't always in the spellbook, so the
  addon took the line out as an unknown spell. It no longer checks that name.
  File: `Collections/Mikey/Druid.lua`. `/reload` is enough. Accepted in game
  (Mikey, 2026-12-24).

- **0.2.68** (Mikey's ask, 2026-12-24). The druid Maul / Claw macro is named
  Feral Attack. An existing Maul macro is renamed in place at login (a new
  `was` field on collection entries). Files: `Core.lua`,
  `Collections/Mikey/Druid.lua`, `docs/collections-guide.html`. `/reload` is
  enough. Accepted in game (Mikey, 2026-12-24).

- **0.2.67** (Mikey, 2026-12-24: "No need to overcomplicate"). The druid Feral
  Charge macro is a plain `/use Feral Charge`, which works in both forms
  (Mikey, in game), after making a living mouseover enemy the target. File:
  `Collections/Mikey/Druid.lua`. `/reload` is enough. Accepted in game
  (Mikey, 2026-12-24).

- **0.2.66** (Mikey's ask, 2026-12-24, from a review to cut his macro count).
  Mikey druids: Maul is Claw in cat, Growl is Cower in cat, one Feral Charge
  for both forms, and Cure Poison casts Abolish Poison once it's known. The
  old separate macros aren't deleted. File: `Collections/Mikey/Druid.lua`.
  `/reload` is enough. Not yet checked in game.

- **0.2.65** (Mikey's ask, 2026-12-24: "I want it to roll up into Shred,
  switched based on stealth status"). The Mikey druid collection has a Shred
  macro: Ravage in stealth, Shred out of it. Ravage no longer gets its own; one
  already made isn't deleted. File: `Collections/Mikey/Druid.lua`. `/reload`
  is enough. Accepted in game (Mikey, 2026-12-24).

- **0.2.64** (Mikey's ask, 2026-12-23: "I need a ~Drink macro for my mage that
  drinks the highest current level of conjured water"). A new managed General
  macro, `~Drink`, made on mages only: the best conjured water in your bags,
  rewritten as they change. Files: `Consumables.lua`, `docs/commands.html`.
  `/reload` is enough. Not yet checked in game.

- **0.2.63** (Mikey's ask, 2026-12-23: "Add frost armor to the ignore list").
  Frost Armor joins the Mikey mage exclude list: mikey-halo 0.30.0's Armor
  ring casts it. A macro already made isn't deleted. File:
  `Collections/Mikey/Mage.lua`. `/reload` is enough. Not yet checked in game.

- **0.2.62** (Mikey's ask, 2026-12-23). Conjure Water and Conjure Food are on
  the Mikey mage exclude list: mikey-halo 0.30.0's Conjure ring casts them.
  Macros already made aren't deleted. File: `Collections/Mikey/Mage.lua`.
  `/reload` is enough. Not yet checked in game.

- **0.2.61** (Mikey's ask, 2026-12-22: "it would wholly replace the general
  macro for paladins only"). Paladins get a character macro, `~Cancel
  Paladin`: dismount, stop attacking, and drop Aspect of the Pack, Divine
  Shield, Divine Protection and Blessing of Protection. It's kept up to date
  at login and takes `~Cancel`'s place on the paladin's bars. The general
  `~Cancel` no longer drops Divine Shield or Divine Protection, and now drops
  Ice Block (216 of 255 characters). Files: `Core.lua`,
  `docs/commands.html`. `/reload` is enough. Checked in game
  (Mikey, 2026-12-22): works.

- **0.2.60** (Mikey's ask, 2026-12-22: "cancel macro should also cancel
  bop"). ~Cancel ends with `/cancelaura Blessing of Protection`; 250 of 255
  characters. Files: `Core.lua`, `docs/commands.html`. Rewritten on every
  account at the next login or `/reload`. Checked in game
  (Mikey, 2026-12-22): works.

- **0.2.59** (Mikey's ask, 2026-12-22: "need a mma mikey collection for
  warriors, with something based on this charge macro"). New Mikey warrior
  collection with one macro, Charge: a living enemy under the mouse becomes
  your target, else the nearest enemy if you have none; then Charge (no
  conditions, so the macro keeps Charge's icon), and
  Hamstring (mouseover, else target) once it's learned. It dismounts first
  and has no `/startattack`: Charge starts your attack by itself, and
  `/stopattack` didn't stop it (Mikey, checked in game). Files: `Collections/Mikey/Warrior.lua` (new),
  `mikey-macros.toc`, README and collections guide. Needs a full game
  restart, then `/mma use mikey` on the warrior. Not yet checked in game.

- **0.2.58** (Mikey's ask, 2026-12-21: "kidney shot should be fully
  excluded from targeting above. so probably should add stealth to the
  targeting conditions?"). The Mikey rogue's Stun now reads `/target
  [@mouseover,harm,nodead,stealth] mouseover` and `/targetenemy
  [stealth,noharm][stealth,dead]`, so the mouseover and nearest-enemy
  targeting only happen for Cheap Shot. Out of stealth, Kidney Shot goes on
  your current target, the one holding your combo points; a mouseover no
  longer moves you off it. File: `Collections/Mikey/Rogue.lua`. Rewritten at
  the next refresh (body differs). `/reload` is enough. Not yet checked in
  game.

## 2026-12-04: 0.2.55 -> 0.2.57, ~Uhoh and ~Bandage keep the question mark icon; ~Bandage changes are logged; no Enrage macro

On disk, not yet committed, on top of the 0.2.54 commit.

- **0.2.57** (Mikey's ask, 2026-12-11: "add enrage to the default druid
  skip list ... which should carry over to mikey druid list"). Enrage is on
  the Default druid exclude list, so auto mode makes no Enrage macro for any
  druid; Default's excludes apply under every collection, Mikey's included.
  An Enrage macro already made isn't deleted: delete it by hand. File:
  `Collections/Default/Druid.lua`. `/reload` is enough. Not yet checked in
  game.

- **0.2.56** (Mikey's ask, 2026-12-11: "log when the bandage macro
  updates"). Whenever ~Bandage's text changes, chat says which bandage it
  now uses and which it used before ("~Bandage now uses Heavy Silk Bandage
  (was Silk Bandage).", or "no bandage" when you have none you can use). It
  compares against the macro as it was just before the write, so the
  once-a-session icon write from 0.2.55 says nothing. File:
  `Consumables.lua`. `/reload` is enough. Not yet checked in game.

- **0.2.55** (Mikey's screenshot, 2026-12-04: "this macro points to the
  proper silk bandage but the icon is wrong"). ~Bandage held Silk Bandage
  but wore another bandage's icon. `GetMacroInfo` hands back the icon
  `#showtooltip` is showing, not the one saved, and `WriteGeneral` wrote
  that back when the text changed, so the old bandage's picture became the
  macro's own icon; the game only swaps the icon of a question-mark macro.
  ~Uhoh and ~Bandage are now always written with the question mark: once
  each session (which fixes a frozen icon at the next login or `/reload`),
  then only when the text changes. Files: `Core.lua`, `Consumables.lua`,
  `mikey-macros.toc`. Not yet checked in game.

## 2026-12-02: 0.2.52 -> 0.2.54, Travel Form joins the druid's Travel macro, with form guards; Eagle Eye on the halo

On disk, not yet committed, on top of the 0.2.51 commit.

- **0.2.54** (Mikey's ask, 2026-12-03). Eagle Eye is on the Mikey
  collection's hunter exclude list, since mikey-halo 0.29.0's Utility ring
  casts `!Eagle Eye`. Default's Eagle Eye macro stays for everyone else. An
  existing Eagle Eye macro isn't deleted: delete it by hand. Not yet checked
  in game.

- **0.2.53** (Mikey, 2026-12-03: "it's recasting travel form even if I'm in
  that form. might need to change it to use the form guards"). `!` didn't
  stop the recast on Forever. Travel is now a built body (`c.form`, as
  Default's Prowl): each form gets `[noform:N]` and an empty clause after
  it, so a press in the form you'd get does nothing instead of falling
  through. With all three: `/use [swimming,noform:A] Aquatic Form;
  [swimming]; [outdoors,noform:T] Travel Form; [outdoors]; [noform:C] Cat
  Form`, the numbers from the stance bar. Only known forms are written
  (before Travel Form, outdoors still gives Cat Form); a known form not on
  the stance bar yet falls back to its `!` clause. Rewritten at the next
  refresh (body differs). Not yet checked in game.

- **0.2.52** (Mikey: "I expected travel form to be added to my mikey macro
  collection travel macro but it instead generated a new macro"). The Mikey
  druid's `Travel` didn't list Travel Form, so auto mode made it a macro of
  its own. Now `/use [swimming] !Aquatic Form; [outdoors] !Travel Form;
  !Cat Form`: Travel Form outdoors, Cat Form indoors. Listing it covers the
  spell, so no generated macro. Rewritten at the next refresh (body differs);
  the generated `Travel Form` macro already made isn't deleted: delete it by
  hand. Checked with `tools/trimtest.py` at each stage. File:
  `Collections/Mikey/Druid.lua`. Checked in game (Mikey, 2026-12-02):
  "fixed".

## 2026-11-28: 0.2.47 -> 0.2.51, review fixes, Stun targeting, HT2 waits for rank 2, ~Uhoh and ~Bandage

On disk, not yet committed, on top of `8eafc92` (0.2.47: Stun without Pick
Pocket; no Distract macro for any rogue). 0.2.48 is from the 2026-11-28 code
review; 0.2.49 is Mikey's ask the same day; 0.2.50 and 0.2.51 are from
2026-11-30. Not yet checked in game.

- **0.2.51: ~Uhoh and ~Bandage live here now** (Mikey: "Move, always on,
  rename Uhoh to ~Uhoh"), moved from mikey-common after a review of every
  addon that writes macros. New file `Consumables.lua`: ~Uhoh (best
  healthstone, potions best first, food out of combat) and ~Bandage (best
  usable bandage, mouseover / target / you), both always on. The old General
  macro `Uhoh` is renamed `~Uhoh` in place once per account. `/mma uhoh` and
  `/mma bandage` rewrite them and say what they hold. Core has one shared
  write for managed General macros (`WriteGeneral`), used by the `~` macros
  at login as well; macro text is now compared ignoring carriage returns and
  trailing space everywhere, Refresh included. A new file in the TOC: full
  game restart. Files: `Consumables.lua`, `Core.lua`, `mikey-macros.toc`.
  Checked in game (Mikey, 2026-11-30): Uhoh became ~Uhoh and looks right;
  Mikey is watching it through play.
  The docs' commands page (`docs/commands.html`) now lists `/mma toggle`,
  `/mma uhoh` and `/mma bandage`, with a section each (toggle was missing
  since 0.2.37).
- **Docs brought up to date** (Mikey's go-ahead, 2026-11-30): the commands
  page's always-there general macros are described as managed (rewritten at
  login since 0.2.34), with ~Focus's 0.2.48 body, ~Ranged's 0.2.18 body,
  ~Cancel's body (made by the addon since 0.2.34), ~RM marked retired, the
  generated helpful macro's named-unit shape (0.2.27), the helpful-macro
  upgrade exception (0.2.31) and ranked `learn` (0.2.50). The writing guide's
  friendly-macro rule names every unit, and `!` is no longer suggested for
  Ghost Wolf (0.2.43). Docs only.

- **0.2.50: HT2 waits for rank 2 Healing Touch** (Mikey, 2026-11-30: a new
  druid got HT2 with only rank 1, and HT2 took Healing Touch's bar button).
  Macros were made by spell name, and every rank has the same name. Now a
  ranked spell in the spellbook also counts as "Healing Touch(Rank 2)", as
  macro text writes it, and the Mikey druid's HT2 has `learn = "Healing
  Touch(Rank 2)"`. It's made when rank 2 is learned. It doesn't take a bar
  button, so HT keeps Healing Touch's spot and chat says to drag HT2 to a bar.
  Ranked names never make generated macros. An existing HT2 stays as it is.
  A druid that already knows rank 2 but has no HT2 gets one at the next run.
  Not checked: that Forever's spellbook reports "Rank 2" (the `subName`). If
  it doesn't, HT2 is never made by itself. Files: `Core.lua`,
  `Collections/Mikey/Druid.lua`.

- **0.2.49: Stun picks a target** (Mikey: "rogue stun macro needs the target
  selection prologue - if mouseover target moueover, if not next target").
  The Mikey rogue's Stun now starts with `/target [@mouseover,harm,nodead]
  mouseover` and `/targetenemy [noharm][dead]`, then the stuns. A living
  enemy under the mouse becomes your target. With none, the nearest enemy is
  taken, but only when you have no living enemy targeted, so a press never
  cycles off your mob. Targeting doesn't break stealth. Rewritten at the next
  refresh. File: `Collections/Mikey/Rogue.lua`.

0.2.48:

- **`~Focus` no longer focuses the soft target.** The body was
  `/focus [@mouseover,exists] []`. With nothing under the mouse and nothing
  targeted, the empty `[]` focused the soft target, a friendly NPC in front
  of you, as mikey-follow 0.13.1 found in game. It is now mikey-follow's own
  lines: `/clearfocus`, then `/focus [@mouseover,exists,nodead] mouseover;
  [@target,exists,nodead] target`. Nothing under the mouse and nothing
  targeted leaves no focus. The macro is managed, so every account gets it
  rewritten at the next login (the WTF macro files in the outer repo already
  show the new body).
- **Auto mode checks the 255-character limit.** A collection macro made when
  a spell is learned (`AutoCreate`) now gets the same check Refresh and Sync
  already make. A body over 255 characters is no longer cut short; it isn't
  made, and chat says "over 255 characters, not made:" with the names.
- **Files:** `Core.lua` (`FOCUS_BODY`, `AutoCreate`), `mikey-macros.toc`
  (version), `CLAUDE.md` (the 0.2.48 note).
- **Changelog:** this file is new, with a house rule in CLAUDE.md: every
  change gets an entry here as well as the commit message suggestion.
