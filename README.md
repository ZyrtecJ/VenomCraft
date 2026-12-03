# Venomcraft — Rogue Poison Suite for World of Warcraft: Forever

**Venomcraft** is a lightweight, Blizzard-native Rogue addon for **World of Warcraft: Forever** (`Interface: 16001`). It tracks active weapon poisons, alerts you when your blades run dry, lets you coat Main Hand and Off Hand weapons in a single click, tracks every poison rank you have unlocked, and guides you through unlocking new poisons based on your **Faction** and **Race**.

---

## Core Features

### Native Blizzard UI & Rogue-Only Loading
- **Matches Standard Blizzard Frames:** Built with Blizzard's native `PortraitFrameTemplate` (circular poison vial portrait, standard title bar, inset panel, bottom tabs), `UIPanelButtonTemplate` buttons, `UI-Tooltip-Border` frames, `UI-Quickslot2` beveled icons, and a draggable minimap button.
- **Rogue-Exclusive:** Automatically activates on Rogues and stays completely dormant (zero frames, zero polling) on other classes.

### Quick-HUD & One-Click Weapon Application
- **Live Main Hand & Off Hand Cards:** Displays active poison icon, short rank name, remaining duration, remaining charges, bag stock count, and a subtle status progress bar.
- **One-Click Secure Coating:** Left-click either weapon card to apply your chosen poison directly to that slot using Blizzard-compliant `SecureActionButtonTemplate` macros (combat-safe — attribute updates defer cleanly until combat ends).
- **Quick Poison Flyout Picker:** Right-click either weapon card to pick from all poisons currently in your bags, grouped highest-rank first.
- **Auto-Upgrade Selected Rank:** Optionally upgrades your selected MH/OH quick-apply poison automatically when you craft or acquire a higher rank in the same family.

### Smart Missing-Poison Alerts
- **Dry Blade Detection:** Detects when an equipped Main Hand or Off Hand weapon is missing a poison — including when a Sharpening Stone or Weightstone is active alongside poisons in WoW Forever.
- **One-Click Alert Banner:** Shows a clean Blizzard-styled toast banner with a direct **Coat MH / Coat OH** button right on the alert (click once for Main Hand, click again for Off Hand) plus an optional audio cue.
- **Smart Suppression:**
  - Automatically hides during **flight paths** (`UnitOnTaxi`) and while dead/ghost.
  - Automatically ignores **non-poisonable equipped items** such as **Fishing Poles**, miscellaneous tools (Skinning Knife, Mining Pick, torches), shields, and held-in-off-hand items.
  - Optional toggle to suppress alerts while in rested cities and inns.

### Poison Arsenal (Unlocked & Locked Tracking)
- Tracks all **5 Rogue poison families** and every rank:
  - **Instant Poison** (Ranks I–VI)
  - **Deadly Poison** (Ranks I–V)
  - **Crippling Poison** (Ranks I–II)
  - **Mind-numbing Poison** (Ranks I–III)
  - **Wound Poison** (Ranks I–IV)
- **Multi-Layer Unlock Sync:** Automatically detects unlocked poisons via spellbook checks, skill lines, completed quest flags, trainer visits, and opening your Poisons crafting window (`P`), cached per character.
- **Clear Status Badges & Tooltips:** Marks every rank as **Unlocked**, **Trainable Now**, **Unlock Quest**, **Need Skill**, or **Locked (Level X)**, with required level, Poisons skill, and crafting reagents on hover, plus one-click **Set MH / Set OH** assignment buttons.

### Faction & Race-Aware Unlock Guide
- **Faction & Race Detection:** Reads your exact **Faction** (Alliance / Horde) and **Race** (Human, Dwarf, Gnome, Night Elf, Orc, Troll, Undead, and more).
- **Home Trainer & Vendor Logistics:** Displays your race's home city, Rogue Trainer, Poison Supplies Vendor, race-specific Rogue tips, and clickable **Pin Trainer / Pin Vendor** buttons that drop native WoW map waypoints.
- **Live Quest Chain Checklist:** Tracks live `[Done]`, `[Active]`, `[Next Step]`, and `[Upcoming]` progress for your faction's level 20 poison unlock chain — including a live **Lockpicking 70+** readiness tracker and clickable **Set Map Pin** buttons for every step:
  - **Alliance:** Lockpicking 70+ → *Mathias and the Defias* → *Klaven's Tower* → *The Touch of Zanzil*
  - **Horde:** Lockpicking 70+ → *The Shattered Salute* → *Deep Cover* → *Mission: Possible But Not Probable* → *Hinott's Assistance*
- **Upcoming Ranks Roadmap:** Lists trainable and upcoming poison ranks sorted by what you can unlock next.

### Configurable Settings
- Toggle Quick-HUD visibility, lock/unlock HUD & Alert dragging, alert banner, alert sound, rested-area suppression, show-HUD-only-when-missing/low, auto-rank upgrade, and minimap button visibility.
- Adjustable sliders for **HUD Scale** (`75%–150%`), **Low Time Warning** (`1–15 min`), and **Low Charges Warning** (`5–40`).
- One-click utilities to **Test Alert Banner**, **Reset HUD Positions**, and **Rescan Poisons & Bags**.

---

## Installation

### Option 1: WowUp (Recommended — Automatic Updates)
1. Open **WowUp** and select your **World of Warcraft: Forever** installation.
2. Go to **Get Addons** → click **Install from URL**.
3. Paste the repository URL:
   ```text
   https://github.com/ZyrtecJ/VenomCraft
   ```
4. Click **Import** → **Install**. WowUp reads the `release.json` attached to each GitHub Release and will notify/update Venomcraft automatically whenever a new version tag is published.

### Option 2: Git Clone
Clone directly into your World of Warcraft: Forever `Interface\AddOns` directory (adjust `forever` to `_forever_` if your client uses underscores):

```powershell
git clone https://github.com/ZyrtecJ/VenomCraft.git "C:\Program Files (x86)\World of Warcraft\forever\Interface\AddOns\Venomcraft"
```

> **Important:** Make sure the addon folder inside `Interface\AddOns\` is named **`Venomcraft`** (matching `Venomcraft.toc`).

### Option 3: Download Release ZIP
1. Download the latest `Venomcraft-vX.X.X-forever.zip` from the [Releases](https://github.com/ZyrtecJ/VenomCraft/releases) page.
2. Extract the `Venomcraft` folder into `World of Warcraft\forever\Interface\AddOns\`.
3. Launch World of Warcraft: Forever (or `/reload` if already logged in).

---

## Publishing a New Release (For Maintainers)

Releases are packaged automatically via GitHub Actions (`BigWigsMods/packager@v2`), which builds the clean `Venomcraft` ZIP and WowUp `release.json` whenever a `v*` tag is pushed:

```powershell
git tag -a v1.0.1 -m "Release v1.0.1"
git push origin v1.0.1
```

---

## Controls & Slash Commands

### Quick Controls
- **Quick-HUD Left-Click (MH / OH):** Coat that weapon with its selected poison.
- **Quick-HUD Right-Click (MH / OH):** Open the bag poison picker for that weapon.
- **Minimap Button:** Left-Click toggles the Codex · Right-Click toggles the Quick-HUD · Shift+Click opens the Unlock Guide · Drag to reposition around the minimap.

### Slash Commands

| Command | Action |
|---|---|
| `/vc` or `/venomcraft` | Open/close the **Venomcraft Codex** |
| `/vc arsenal` | Open directly to the **Poison Arsenal** tab |
| `/vc guide` | Open directly to the **Faction & Race Unlock Guide** tab |
| `/vc config` | Open directly to the **Settings** tab |
| `/vc hud` | Show or hide the **Quick-HUD** bar |
| `/vc lock` | Lock or unlock HUD & Alert dragging |
| `/vc test` | Preview the **Missing Poison** alert banner for 6 seconds |
| `/vc status` | Print a character, skill, and weapon poison report in chat |
| `/vc reset` | Reset HUD and Alert positions to default |

---

## Addon Architecture

| File | Responsibility |
|---|---|
| `Venomcraft.toc` | Addon manifest (`Interface: 16001`) and SavedVariables declaration |
| `Compat.lua` | Modern `C_*` & Classic API compatibility wrappers, secret-value guards, weapon subclass filter, tooltip poison scanner, flight path detection, and map pins |
| `Data.lua` | Complete Rogue poison database (items, enchant IDs, craft spells, reagents), faction quest chains, and race-specific trainers/vendors |
| `Core.lua` | Rogue class guard, event engine, multi-layer unlock scanner, bag/weapon state tracking, and `/vc` slash commands |
| `UI_HUD.lua` | Blizzard-styled Quick-HUD, secure MH/OH application buttons, bag poison flyout picker, Missing-Poison Alert Banner, and minimap button |
| `UI_Codex.lua` | Blizzard `PortraitFrameTemplate` Codex window with Poison Arsenal, Faction/Race Unlock Guide, and Settings tabs |
