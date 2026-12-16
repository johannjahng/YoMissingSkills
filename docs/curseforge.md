# CurseForge Listing

The text of the project's page on CurseForge
([yomissingskills](https://www.curseforge.com/wow/addons/yomissingskills),
project 1876735), kept here so that it changes with the addon. When a change
alters what the page says, update this document in the same change, and paste
the description into the project's settings on CurseForge after the release.

## Project Settings

- **Name:** YoMissingSkills
- **Summary:** Lists the weapon, armor, secondary and riding skills you can
  still learn on the Skills page, and who teaches them.
- **Main category:** Quests & Leveling
- **License:** AGPL-3.0-only
- **Source:** <https://github.com/johannjahng/YoMissingSkills>
- **Relations:** set by `.pkgmeta` on each uploaded file: QuestieDB required,
  TomTom optional.

## Description

Paste this into the description in Markdown mode. The two images at the top are
the before and after screenshots, uploaded to CurseForge.

```markdown
![](https://media.forgecdn.net/attachments/description/1876735/description_47f40a69-4b1f-4a83-8b80-90998dfdb170.png) ![](https://media.forgecdn.net/attachments/description/1876735/description_8adf6f85-7235-4bc3-a38e-dec54f3f7b71.png)

**YoMissingSkills** shows the skills your character can still learn, right on WoW: Forever's own Skills page, and who teaches them.

## What it does

Open the character window and its **Skills** tab. At the end of the Weapon Skills, Armor Proficiencies and Secondary Skills groups, the skills you can still learn are listed with grey names:

*   **Learnable** (green): you can learn it now.
*   **Level N** (grey): you can learn it from that level.
*   **Not learned** (gold): anyone can learn it, at any level.

It lists only what your class can learn: weapon skills, dual wield, mail or plate armor, First Aid, Cooking, Fishing, and riding.

**Click** a missing skill, and the detail pane tells you:

*   who teaches it: weapon masters, your class trainer, that skill's trainers, or your race's riding trainer;
*   what it costs, before reputation discounts;
*   where each trainer stands, with the map and coordinates, nearest first.

Click a trainer in the pane to set a waypoint to them.

## Good to know

*   No settings: it works as soon as it's installed.
*   **[QuestieDB](https://www.curseforge.com/wow/addons/questiedb)** says who teaches each skill and where they stand. The CurseForge app installs it along with YoMissingSkills. Without it, you still see what you're missing, from what level and for how much, but not where to go.
*   **[TomTom](https://www.curseforge.com/wow/addons/tomtom)** (optional) takes the waypoints; without it, the game's own map pin is used.
*   It speaks English, German, Spanish, French, Italian, Korean, Brazilian Portuguese, Russian, and Simplified and Traditional Chinese.
*   Using **[Daylight UI](https://www.curseforge.com/wow/addons/daylightui)**? It replaces the character window, so add **[YoDaylight (DaylightUI Plugin)](https://www.curseforge.com/wow/addons/yodaylight-daylightui-plugin)** to see the missing skills on Daylight UI's Skills page.
*   Found a problem? Report it on [GitHub](https://github.com/johannjahng/YoMissingSkills/issues).

## Credits and license

YoMissingSkills is free software under the [GNU Affero General Public License, version 3](https://www.gnu.org/licenses/agpl-3.0.html) (AGPL-3.0-only).

Its facts about the game were gathered with the help of [What's Training?](https://www.curseforge.com/wow/addons/whats-training) by Sveng (MIT License) and [Polestar](https://github.com/Polestar-Guides/polestar) by the Polestar authors (GPL-3.0); it ships no code or data files of either. Trainers and where they stand come from [QuestieDB](https://github.com/Questie/QuestieDB) by the Questie team, read while the game runs when it is installed.
```

[Back to the README](../README.md)
