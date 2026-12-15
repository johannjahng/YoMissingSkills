# Design Rules

- Show the addon's information inside the window the player already uses: rows
  in the game's own Skills list, and details in its own detail pane. A separate
  window or side panel is a fallback for when the game's frames cannot be used,
  not the design.
- Give the addon no settings window: no window of its own, no page in the
  game's Settings panel, and no slash command. It works as soon as it is
  installed; a player who doesn't want it turns it off in the game's AddOns
  list, or removes it.
  Controls built into the window the player already uses are not settings, as
  long as they look as if the game had them all along, such as the fold of the
  Secondary Skills header the addon adds.
- Keep no data that needs upkeep. `Data.lua` holds only the game's rules: who
  can learn what, from what level, for how much, and which trainer teaches it.
  Who the trainers are, their names, and where they stand come from QuestieDB at
  run time, so a game update needs only QuestieDB to follow it. Without
  QuestieDB, the addon still lists what is missing, only not where to go.
- The addon works on the game's own interface by itself. Support for a
  replacement interface, such as Daylight UI, lives in a separate compatibility
  addon that reads this one's [API](api.md).
- Name every addon of this family with the `Yo` prefix, after what it adds to
  the place it shows up: `YoMissingSkills` adds the missing skills to the
  Skills page. The GitHub repository has the same name as the addon's folder.

[Back to the README](../README.md)
