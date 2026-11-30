# Changelog: mikey-macros

What changed, in more detail than a commit message holds. Newest first. One
dated section per batch of work, with the version bump, what changed and why
(Mikey's own words where CLAUDE.md quotes them), and whether it was checked in
game. CLAUDE.md has the full story. Mikey's addons and WTF have their own
changelog in the outer repo (`_forever_\CHANGELOG.md`).

The log starts with the 2026-11-28 changeset. Earlier history is only in git.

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
