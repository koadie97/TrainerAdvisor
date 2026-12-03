# Trainer Advisor

![Trainer Advisor panel next to the class trainer](images/banner.png)

A World of Warcraft: Forever addon that sits next to your class trainer and marks each spell **Train** or **Skip**, based on Method.gg's recommended leveling spells. It adds up the cost and buys every Train spell in one click.

## Download

**[Download Trainer Advisor](https://github.com/koadie97/TrainerAdvisor/raw/main/download/TrainerAdvisor.zip)** (zip file, always the latest version, currently v0.9.1, see [what changed](CHANGELOG.md))

Use this link rather than GitHub's green "Code > Download ZIP" button. That button gives the folder the wrong name, and WoW won't load it.

## Install

1. Close WoW.
2. Unzip the file into your Forever AddOns folder, so you end up with a `TrainerAdvisor` folder there:
   - Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   - Mac: `Applications/World of Warcraft/_forever_/Interface/AddOns/`
3. Inside the `TrainerAdvisor` folder you should see `TrainerAdvisor.toc`, `Data.lua`, `Core.lua`, `UI.lua` and `Minimap.lua`. If you see a `TrainerAdvisor` folder inside another one, move the inner one up a level.
4. Start WoW. On the character screen, click **AddOns** and make sure Trainer Advisor is ticked.

## Use

<img src="images/panel.png" alt="The Trainer Advisor panel" width="351" align="right">


- Talk to your class trainer. The panel opens beside the trainer window.
- Click a spell's row (or its Train/Skip tag) to flip it. Your choice is saved for that character. Train spells are listed first. The list shows 14 spells; scroll with your mouse wheel to see the rest.
- Click **Learn recommended** to buy every spell marked Train. The panel asks you to confirm the number of spells and the cost first, and warns you if your gold won't cover all of them.
- The panel shows your gold under the costs. The recommended cost turns red if you're short.
- Click the Spec line to choose a spec's list, or to follow your talents again.
- Drag the panel's title to move it.
- Click the **minimap button** (a book icon) for settings: turn the panel on or off, choose a spec's list, undo flipped tags, or move the panel back. Drag it to move it around the minimap.

| Command | What it does |
| --- | --- |
| `/ta` | Show the list of commands |
| `/ta spec mm` | Use one spec's list (type `/ta` to see your class's spec names), or `/ta spec auto` to follow your talents |
| `/ta spec auto` | Follow your talents again |
| `/ta reset` | Undo every tag you flipped |
| `/ta attach` | Move the panel back next to the trainer |
| `/ta off`, `/ta on` | Hide or show the panel |
| `/ta minimap` | Show or hide the minimap button |
| `/ta lock` / `/ta unlock` | Stop or allow moving and resizing the panel |
| `/ta size` | Put the panel back to its normal size |
| `/ta options` | Open the settings page (also in Options → AddOns → Trainer Advisor) |
| `/ta version` | Show which version you have |

## Classes

The Train and Skip picks follow Method.gg's Recommended Leveling Spells for **all nine classes**: Druid, Hunter, Mage, Paladin, Priest, Rogue, Shaman, Warlock and Warrior. A few spec exceptions keep your own spec's key spells on Train: Survival's melee attacks, Marksmanship's Sniper Shot and Trueshot Aura, Holy's Holy Shock and Protection's Holy Shield.

Other classes see every spell as Train until lists are added in `Data.lua`.

## Works with other UI addons

Trainer Advisor never changes, moves or hides Blizzard's trainer window. It reads the trainer through the game's API and draws its own small panel, so it works alongside EllesmereUI, ElvUI or any other UI addon. It doesn't use the internet or read files on your computer.
