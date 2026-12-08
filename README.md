# Trainer Advisor

![Trainer Advisor panel next to the class trainer](images/banner.png)

A World of Warcraft: Forever addon that sits next to your class trainer and marks each spell **Train** or **Skip**, based on Method.gg's recommended leveling spells. It adds up the cost and buys every Train spell in one click.

## Download

**[Download Trainer Advisor](https://github.com/koadie97/TrainerAdvisor/raw/main/download/TrainerAdvisor.zip)** (zip file, always the latest version, currently v0.16.1, see [what changed](CHANGELOG.md))

Use this link rather than GitHub's green "Code > Download ZIP" button. That button gives the folder the wrong name, and WoW won't load it.

## Install

1. Close WoW.
2. Unzip the file into your Forever AddOns folder, so you end up with a `TrainerAdvisor` folder there:
   - Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   - Mac: `Applications/World of Warcraft/_forever_/Interface/AddOns/`
3. Inside the `TrainerAdvisor` folder you should see `TrainerAdvisor.toc`, a `Locales` folder, and files such as `Core.lua` and `UI.lua`. If you see a `TrainerAdvisor` folder inside another one, move the inner one up a level.
4. Start WoW. On the character screen, click **AddOns** and make sure Trainer Advisor is ticked.

## Use

<img src="images/panel.png" alt="The Trainer Advisor panel" width="351" align="right">


- Talk to your class trainer. The panel opens beside the trainer window.
- Click a spell's row (or its Train/Skip tag) to flip it. Your choice is saved for that character. Train spells are listed first. The list shows 14 spells; scroll with your mouse wheel to see the rest.
- Click **Learn recommended** to buy every spell marked Train. The panel asks you to confirm the number of spells and the cost first, and warns you if your gold won't cover all of them.
- Want only some of them? Tick the box beside each spell you want and click **Learn picked**. **Clear** unticks them all.
- The panel shows your gold under the costs. The recommended cost turns red if you're short.
- Click the Spec line to choose a spec's list, or to follow your talents again.
- Drag the panel's title to move it.
- **Away from the trainer**, type `/ta` or click the **minimap button** (a book icon) to open the same window anywhere. It lists what your trainer has waiting for you, with Train/Skip tags and costs, plus the spells coming at higher levels (greyed out, with the level they need). It uses the list saved at your last class trainer visit, so visit once first. Buying only works at the trainer.
- Click **Filter** at the top of the panel to choose what's listed, like Blizzard's trainer: spells available now, spells that need a higher level, and spells you already know.
- **Riding:** from level 30 the panel shows what riding costs at level 40 (and at 60 later), your gold, how much more to save, and roughly how many hours of play (and which day) that will take. Visit your riding instructor once and it uses their exact price. Turn it off with `/ta riding off`.
- **Styles:** pick how the panel looks: Classic, Modern, Ellesmere or Blizzard. Set it, plus background opacity, border and class-colour accents, under Look in the settings window (`/ta options`).
- **Right-click** the minimap button for settings: turn the panel on or off, choose a spec's list, undo flipped tags, or move the panel back. Drag it to move it around the minimap.

| Command | What it does |
| --- | --- |
| `/ta` | Open or close the Trainer Advisor window, anywhere |
| `/ta help` | Show the list of commands |
| `/ta spec mm` | Use one spec's list (type `/ta` to see your class's spec names), or `/ta spec auto` to follow your talents |
| `/ta spec auto` | Follow your talents again |
| `/ta next` | Open the window with the spells waiting at your trainer (`/ta next off` stops the level-up chat line, `/ta next on` brings it back) |
| `/ta riding off`, `/ta riding on` | Hide or show the riding savings line |
| `/ta reset` | Undo every tag you flipped |
| `/ta attach` | Move the panel back next to the trainer |
| `/ta off`, `/ta on` | Hide or show the panel |
| `/ta minimap` | Show or hide the minimap button |
| `/ta lock` / `/ta unlock` | Stop or allow moving and resizing the panel |
| `/ta size` | Put the panel back to its normal size |
| `/ta options` | Open the settings window (also from Options → AddOns → Trainer Advisor) |
| `/ta version` | Show which version you have |

## Classes

The Train and Skip picks follow Method.gg's Recommended Leveling Spells for **all nine classes**: Druid, Hunter, Mage, Paladin, Priest, Rogue, Shaman, Warlock and Warrior.

Each spec also keeps its own talent spells on Train at every rank, such as Moonkin Form for Balance druids or Mind Flay for Shadow priests.

## Help make it better

Only Hunter and Paladin have been tested in game so far, so reports from other classes help a lot. Each link opens a short form (you need a free GitHub account):

- **[Report a wrong Train or Skip tag](https://github.com/koadie97/TrainerAdvisor/issues/new?template=wrong-tag.yml)**: class, spec, level, the spell and rank, and which tag you expected.
- **[Suggest a feature](https://github.com/koadie97/TrainerAdvisor/issues/new?template=feature.yml)**
- **[Help translate](https://github.com/koadie97/TrainerAdvisor/issues/new?template=translate.yml)**

No GitHub account? Leave a comment on the CurseForge page instead.

## Thanks

Thank you to everyone who has helped make Trainer Advisor better.

- **Made by:** koadie97
- **Testing:** Bringde Pally
- **Translations:** none yet

Help out with a report, an idea or a translation and you'll be listed here and on the **Credits** page of the addon's settings window in game (`/ta options`). Each form has a spot for the name you'd like shown.

## Languages

The addon's text is English for now, and ready for translations. Every text it shows is listed in [Locales/enUS.lua](Locales/enUS.lua); the [translate form](https://github.com/koadie97/TrainerAdvisor/issues/new?template=translate.yml) explains how to send one in.

**Non-English game clients:** Train and Skip picks work in every language, because spells are matched by their game ID. If a spell shows the wrong tag in your language, please [report it](https://github.com/koadie97/TrainerAdvisor/issues/new?template=wrong-tag.yml) and mention your game language.
