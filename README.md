# Venomcraft — Rogue Poison Suite for World of Warcraft: Forever

**Venomcraft** is a lightweight, Rogue-exclusive poison tracker, one-click weapon coating HUD, missing-poison alert system, and faction/race-aware unlock guide built for **World of Warcraft: Forever** (`Interface: 16001`).

## Features

- **Rogue-Only Smart Loading:** Automatically activates on Rogues and stays completely hidden/dormant on other classes.
- **Slick Azeroth-Styled Quick-HUD:**
  - Live **Main Hand (MH)** and **Off Hand (OH)** weapon poison cards with poison icon, remaining duration, remaining charges, bag stock badge, and color-coded status progress bars.
  - **One-Click Weapon Application:** Left-click MH or OH to immediately coat that blade using Blizzard-compliant `SecureActionButtonTemplate` macros (combat-safe).
  - **Quick Poison Flyout Picker:** Right-click MH or OH to pick any poison currently in your bags.
- **Dry Blade Missing-Poison Alerts:**
  - Automatically detects when an equipped Main Hand or Off Hand weapon is missing poison (even when coexisting with a Sharpening Stone / Weightstone in WoW Forever).
  - Displays a clean pulsing **Dry Blade Banner** with a **1-click "Coat MH / Coat OH"** button directly on the alert, plus optional audio warning and rested-city suppression.
- **Unlocked Poison Detection (Poison Arsenal):**
  - Tracks all 5 Rogue poison families (**Instant**, **Deadly**, **Crippling**, **Mind-numbing**, **Wound**) and every rank.
  - Automatically syncs unlocked recipes via spellbook, skill lines, completed quests, trainer visits, and opening your Poisons crafting window.
  - Clearly distinguishes **Unlocked**, **Trainable Now!**, **Unlock Quest Required**, and **Locked (Level X)** ranks, with crafting reagents on hover.
- **Faction & Race-Aware Unlock Guide:**
  - Detects your **Faction** (Alliance / Horde) and **Race** (Human, Dwarf, Gnome, Night Elf, Orc, Troll, Undead, etc.).
  - Shows your race's **Home Rogue Trainer** and **Poison Supplies Vendor** with clickable **Map Pin** buttons and race-specific Rogue tips.
  - Live step-by-step quest checklist for the **Alliance** (*Mathias and the Defias → Klaven's Tower → The Touch of Zanzil*) or **Horde** (*The Shattered Salute → Deep Cover → Mission: Possible But Not Probable → Hinott's Assistance*) poison unlock chain — including a live **Lockpicking 70+** readiness tracker.

## Installation (World of Warcraft: Forever)

Copy the `Venomcraft` folder into your WoW Forever `Interface\AddOns\` directory:

```powershell
# Copy to WoW Forever AddOns folder (adjust 'forever' if your install uses '_forever_')
Copy-Item -Recurse -Force "c:\Users\Chris\Documents\Antigravity Dev\Venomcraft" "C:\Program Files (x86)\World of Warcraft\forever\Interface\AddOns\Venomcraft"
```

Or create a directory junction (no admin required) so edits in your dev folder take effect immediately with `/reload`:

```powershell
New-Item -ItemType Junction -Path "C:\Program Files (x86)\World of Warcraft\forever\Interface\AddOns\Venomcraft" -Target "c:\Users\Chris\Documents\Antigravity Dev\Venomcraft"
```

Then restart WoW Forever (or type `/reload` if the folder was already present before login).

## Slash Commands

| Command | Action |
|---|---|
| `/vc` or `/venomcraft` | Open/close the **Venomcraft Codex** |
| `/vc guide` | Open the **Faction & Race Unlock Guide** |
| `/vc arsenal` | Open the **Poison Arsenal** |
| `/vc hud` | Show or hide the **Quick-HUD** bar |
| `/vc lock` | Lock or unlock HUD & Alert dragging |
| `/vc test` | Preview the **Dry Blade** alert banner for 6 seconds |
| `/vc status` | Print a character, skill, and weapon poison report in chat |
| `/vc reset` | Reset HUD and Alert positions to default |
