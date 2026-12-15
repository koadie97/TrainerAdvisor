TRAINER ADVISOR  v0.17.0  (WoW Forever)
========================================

Shows a panel next to your class trainer that marks each spell Train or Skip,
based on Method.gg's recommended leveling spells. It adds up the cost and buys
every spell marked Train in one click.

INSTALL
-------
1. Close WoW.
2. Unzip so the folder ends up here (the folder name must stay "TrainerAdvisor"):
     Windows: C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\
     Mac:     Applications/World of Warcraft/_forever_/Interface/AddOns/
   Inside the TrainerAdvisor folder you should see TrainerAdvisor.toc,
   a Locales folder, and files such as Core.lua and UI.lua.
   If you see TrainerAdvisor\TrainerAdvisor\..., move the inner folder up one level.
3. Start WoW. On the character screen, click AddOns and make sure
   Trainer Advisor is ticked. If it says "Out of date", tick
   "Load out of date AddOns" and mention it when you report back.

USE
---
- Talk to your class trainer. The panel opens beside the trainer window.
- Click a spell's row (or its Train/Skip tag) to flip it. Your choice is
  saved for that character. Train spells are listed first. The list shows
  14 spells; scroll with your mouse wheel to see the rest.
- Click "Learn recommended" to buy every spell marked Train. The panel asks
  you to confirm the number of spells and the cost first, and warns you if
  your gold won't cover all of them. The panel shows your gold too, and the
  cost turns red if you're short.
- Want only some of them? Tick the box beside each spell you want and click
  "Learn picked". "Clear" unticks them all.
- Click the Spec line to choose a spec's list, or to follow your talents again.
- Drag the panel's title to move it. /ta attach snaps it back.
- Drag the bottom-right corner to resize it. Click Unlocked/Locked in
  the title bar to lock it in place.

- Away from the trainer, type /ta or click the minimap button (a book icon)
  to open the same window anywhere: what's waiting at your trainer, Train or
  Skip, costs, and greyed-out spells for higher levels. It uses the list
  saved at your last class trainer visit. Buying only works at the trainer.
- Click Filter at the top of the panel to choose what's listed: available
  now, needs a higher level, already known.
- From level 1 the panel shows what riding costs and how much more gold
  to save. /ta riding off hides it.
- Right-click the minimap button for settings: turn the panel on or off,
  choose a spec's list, undo flipped tags, or move the panel back.
  Drag the button to move it around the minimap.

Commands:
  /ta              open or close the Trainer Advisor window
  /ta help         show the list of commands
  /ta spec mm      use one spec's list (type /ta to see your
                   class's spec names)
  /ta spec auto    follow your talents again
  /ta next         open the window with the spells waiting at your
                   trainer (/ta next off stops the level-up line)
  /ta riding off   hide the riding savings line (/ta riding on)
  /ta reset        undo every tag you flipped
  /ta attach       move the panel back next to the trainer
  /ta off, /ta on  hide or show the panel
  /ta minimap      show or hide the minimap button
  /ta lock         stop the panel moving or resizing (/ta unlock)
  /ta size         put the panel back to its normal size
  /ta options      open the settings window (also from
                   Options > AddOns > Trainer Advisor)
  /ta version      show which version you have

WORKS WITH OTHER UI ADDONS
--------------------------
Trainer Advisor never changes, moves or hides Blizzard's trainer window.
It reads the trainer through the game's API and draws its own small panel,
so it works alongside EllesmereUI, ElvUI or any other UI addon. It uses the
game's font objects, so UI suites that replace fonts restyle it too.

PLEASE TEST AND REPORT BACK
---------------------------
Turn on error messages first by typing:  /console scriptErrors 1
(or install BugSack and BugGrabber, which collect errors for you)

1. Does the panel open next to the trainer, with EllesmereUI on?
2. Are the spell names, ranks and costs right?
3. Does "Learn recommended" buy the Train spells and skip the Skip ones?
4. Does flipping a tag stick after /reload?
5. Does the panel stay hidden at profession trainers and the pet trainer?
6. Does the Spec line match the talent tree you put points in?
7. Copy any red error text and send it back with your answers.

The Train and Skip picks follow Method.gg's Recommended Leveling Spells
for all nine classes. Each spec also keeps its own talent spells on
Train at every rank, such as Moonkin Form for Balance druids or Mind
Flay for Shadow priests.

HELP MAKE IT BETTER
-------------------
Only Hunter and Paladin have been tested in game so far, so reports
from other classes help a lot. Short forms on GitHub:
  Wrong Train/Skip tag:  https://github.com/koadie97/TrainerAdvisor/issues/new?template=wrong-tag.yml
  Suggest a feature:     https://github.com/koadie97/TrainerAdvisor/issues/new?template=x1-feature.yml
  Help translate:        https://github.com/koadie97/TrainerAdvisor/issues/new?template=x2-translate.yml
Or leave a comment on CurseForge. For a wrong tag, give your class,
spec, level, the spell and rank, and which tag you expected.

THANKS
------
Thank you to everyone who has helped make Trainer Advisor better.
  Made by:       koadie97
  Testing:       Bringde Pally
  Translations:  none yet
See the Credits page in the settings window (/ta options).

LANGUAGES
---------
The text is English for now and ready for translations (see
Locales\enUS.lua). Train and Skip picks work on game clients in every
language, because spells are matched by their game ID.
