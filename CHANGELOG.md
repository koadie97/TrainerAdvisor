# Changelog

All notable changes to Trainer Advisor. Newest first.

## v0.18.4 (2026-12-09)
- The **About** page in the settings window now lists every chat command, the same list as on GitHub.
- Needs only /reload.

## v0.18.3 (2026-12-09)
- The **Riding** page in the settings window is now called **Mounts**, so it isn't mistaken for raiding.
- Needs only /reload.

## v0.18.2 (2026-12-09)
- Fix: v0.18.1 stopped the addon loading on WoW Forever (error "Attempt to register unknown event LEARNED_SPELL_IN_TAB"). The panel and /ta work again.
- Needs only /reload.

## v0.18.1 (2026-12-09)
- Fix: away from the trainer, spells you've learned since your last visit no longer show as waiting. They move to **Already known**, and the cost and level-up line leave them out too.
- The **Filter** menu now opens beside the panel, on the right, so it doesn't cover the spell list.
- The riding savings line now shows from level 1 instead of level 30.
- Needs only /reload.

## v0.18.0 (2026-12-08)
- **Style option** for the panel: Classic (the look so far), Modern, Ellesmere or Blizzard. Choose it under Settings > Look, or in the minimap button's right-click menu.
- Look also has a background opacity slider, a border on/off switch, and "Use my class colour" for the Modern and Ellesmere accents.
- **New settings window** with a menu down the left side: Panel, Look, Panel size, Spec, Riding, Reset, Credits and About. Open it with `/ta options`, the minimap menu, or the button in Options > AddOns > Trainer Advisor. Escape closes it.
- Panel width and spells shown are now sliders. "Which list to use" is now called **Spec**.
- Needs only /reload.

## v0.17.0 (2026-12-08)
- The settings page (Options > AddOns > Trainer Advisor) now has two tabs at the top right: **Settings** and **Credits**.
- The Credits tab thanks everyone who helps: testers, translators and anyone who reports a wrong tag or suggests a feature. The report, idea and translate forms on GitHub now ask for the name you'd like shown (optional).
- Needs only /reload.

## v0.16.1 (2026-12-08)
- The riding time guess now counts buying as well as selling. Gold you spend at vendors, repairs or the auction house slows the guess down. Money spent at trainers isn't counted, since that's what you're saving for.
- Hover the riding line to see the last two weeks: gold earned, gold spent and time played.
- If you've spent more than you earned lately, the line says so instead of guessing.
- Needs only /reload.

## v0.16.0 (2026-12-08)
- The riding line now guesses how long it will take to save up, in hours of play and as a date, e.g. "That's about 6h of play, around Dec 15."
- The guess comes from the gold you earn (spending isn't counted) and how long you play, over the last two weeks. It appears after about half an hour of play with the new version.
- Needs only /reload.

## v0.15.2 (2026-12-08)
- Fix: the saved trainer list only held the spells you can learn now, so **Already known** and **Needs a higher level** stayed empty. Forever's trainer filter needs a true/false value, which the addon now sends.
- If the trainer ever gives only the spells you can learn now, the higher-level and known spells from your last saved list are kept instead of lost.
- Needs only /reload. Talk to your class trainer once afterwards.

## v0.15.1 (2026-12-08)
- Fix: **Already known** showed nothing. The saved trainer list now reliably includes the spells you know (it reads the trainer again a moment later if the game is slow to update the list).
- Fix: missing spell pictures (question marks) for spells you haven't learned yet, in the `/ta` window and under Needs a higher level. Icons now come from each spell's game ID.
- One odd row on the trainer can no longer stop the whole list from being saved.
- New tester command `/ta debug`: shows what the saved trainer list holds.
- Visit your class trainer once after updating. Needs only /reload.

## v0.15.0 (2026-12-07)
- New **Filter** button on the panel, like the filter on Blizzard's trainer window. Tick what to list: **Available now**, **Needs a higher level** and **Already known**. Your choice is saved for that character.
- Works at the trainer and in the `/ta` window. Spells you already know show a grey Known tag.
- Visit your class trainer once after updating so the spells you already know get saved.
- Needs only /reload.

## v0.14.0 (2026-12-07)
- New spell window away from the trainer: type `/ta` (or `/ta next`) or click the minimap button, and the Trainer Advisor panel opens anywhere. It lists the spells waiting at your trainer with Train/Skip tags, costs and totals, then the spells coming at higher levels (greyed out, with the level they need). You can still flip tags there. Buying only works at the trainer, so the Learn buttons are hidden.
- The window uses the list saved at your last class trainer visit. Visit once after updating so spell icons get saved too.
- Riding savings in the panel: from level 30 a line shows what riding costs (level 40: 100g, level 60: 1000g), your gold, and how much more to save. Visit your riding instructor once and it uses their exact price, Honored discount included. It hides once you know riding. Turn it off with `/ta riding off` or in the settings.
- Minimap button: left-click opens the spell window, right-click opens the settings menu. The tooltip shows the riding line too.
- `/ta help` now lists the commands.
- Needs only /reload.

## v0.13.0 (2026-12-07)
- Train and Skip picks now work on game clients in other languages (German, French, Spanish, Russian and so on). Spells are matched by their game ID, so the translated names are recognised.
- Spells only Forever has, or any the game can't find, stay on Train in other languages. Please report any that look wrong.
- New tester command `/ta checkids` (English client): checks the addon's spell ID list and prints any that don't match.
- Needs a full game restart (new file).

## v0.12.0 (2026-12-07)
- Ready for translations: all of the addon's text now comes from one list (Locales/enUS.lua), so other languages can be added easily. Want to help? Use the "Help translate" form on GitHub.
- New GitHub forms: report a wrong Train or Skip tag, suggest a feature, or help translate. Links are on the GitHub and CurseForge pages.
- Nothing changes in game for English players.
- Note for non-English game clients: Train and Skip picks still use English spell names, so every spell shows Train for now. A fix is planned.
- Needs a full game restart (new files).

## v0.11.1 (2026-12-05)
- Druid, Mage, Priest, Rogue, Shaman and Warlock now use your spec: once you've taken a talent spell (for example Moonkin Form, Mind Flay or Conflagrate), its higher ranks show Train instead of Skip. Other specs still see them as Skip, following Method.gg.
- Warrior is unchanged, since its talent spells were already Train.
- Needs only /reload.

## v0.11.0 (2026-12-05)
- Away from the trainer, Trainer Advisor now remembers your class trainer's list from your last visit, including spells you're still too low for.
- When you level up, one chat line says how many recommended spells are waiting, what they cost, and whether you can afford them.
- The minimap button's tooltip shows the same, plus the next level that unlocks more.
- New command `/ta next` lists each waiting spell with its cost. `/ta next off` stops the level-up line (also a tick box in the minimap menu).
- Visit your class trainer once after updating so the list gets saved.

## v0.10.0 (2026-12-05)
- Pick your own spells: tick the box beside any spell, then press **Learn picked** to buy only those. Works for Train and Skip spells alike.
- A Picked cost line shows what the ticked spells add up to, and **Clear** unticks them all.
- Learn picked uses the same confirm step and gold check as Learn recommended.
- Ticks are cleared when you close the trainer.

## v0.9.1 (2026-12-02)
- Panel size presets (Small, Normal, Large) in the minimap button menu. A size set by dragging shows as Custom.
- Settings page (Options > AddOns) has Small/Normal/Large buttons plus Width and Spells shown controls with - and +.

## v0.9.0 (2026-12-02)
- Resize the panel by dragging its bottom-right corner: sideways for width, up or down for how many spells show.
- Lock/Unlock button in the panel's title bar. Locked panels can't be moved or resized.
- New commands: `/ta lock`, `/ta unlock`, `/ta size` (back to normal size).

## v0.8.1 (2026-12-02)
- Scroll bar beside the list when there are more than 14 spells. Drag it, click it, or use the mouse wheel.

## v0.8.0 (2026-12-02)
- Method.gg recommended leveling spells for all nine classes: Druid, Hunter, Mage, Paladin, Priest, Rogue, Shaman, Warlock and Warrior.
- Druid and warrior spells named like pet skills (Growl, Prowl, Charge) are no longer mistaken for a pet trainer.

## v0.7.2 (2026-12-02)
- `/ta version` always shows the version actually running, even after `/reload`.

## v0.7.1 (2026-12-02)
- Flipping a tag moves the spell to its Train or Skip group right away.

## v0.7.0 (2026-12-02)
- Settings page in Options > AddOns > Trainer Advisor.
- Version number shown in the minimap tooltip, its menu, `/ta` and `/ta version`.
- Fix: the panel no longer opens at pet trainers or riding instructors.
- Needs a full game restart after installing (new file).

## v0.6.4 (2026-12-02)
- Shows 14 rows; scroll with the mouse wheel for the rest.

## v0.6.3 (2026-12-02)
- Every spell gets a row.

## v0.6.2 (2026-12-02)
- Train spells listed first. A flipped row stays in place instead of jumping away.

## v0.6.1 (2026-12-02)
- Stays hidden at pet trainer NPCs and weapon masters.

## v0.6.0 (2026-12-02)
- Minimap button with a settings menu.
- Click anywhere on a row to flip its tag.

## v0.5.2 (2026-12-02)
- Fix: "blocked from an action" error when pressing Escape. The confirm step now lives inside the panel.

## v0.5.1 (2026-12-02)
- Confirm before buying, showing the total and whether you can afford it.
- "Your gold" line in the panel; the cost turns red when you're short.

## Earlier
- First working versions for Hunter and Paladin: Train/Skip tags, cost totals, one-click Learn recommended.
