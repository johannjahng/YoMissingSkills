# Design Rules

- Show the addon's information inside the window the player already uses: rows
  in the game's own Skills list, and details in its own detail pane. A separate
  window or side panel is a fallback for when the game's frames cannot be used,
  not the design.
- The addon works on the game's own interface by itself. Support for a
  replacement interface, such as Daylight UI, lives in a separate compatibility
  addon that reads this one's [API](api.md).
- Name every addon of this family with the `Yo` prefix, after what it adds to
  the place it shows up: `YoMissingSkills` adds the missing skills to the
  Skills page. The GitHub repository has the same name as the addon's folder.

[Back to the README](../README.md)
