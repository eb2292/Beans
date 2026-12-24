# Beans

Beans tracks gold gained and spent in **World of Warcraft: Forever** and **Mists of Pandaria Classic**. A movable tracker shows your character's net change for the session, day, or week.

## Tracker settings

Open **Options → AddOns → Beans** or type `/beans options`. Changes apply immediately to your character. The live preview works even when the tracker is hidden.

- Adjust **Tracker size** from 75% to 200% and **Box opacity** from 0% to 100%. The defaults are 120% size and 75% opacity. The text stays fully visible when you make the box transparent.
- Choose the session, daily, or weekly total. Toggle the tracker, position lock, Beans label, and hover tooltip.
- Use **Center tracker** to bring a hidden or misplaced tracker back to the center of the screen. **Restore defaults** resets the settings and keeps your totals and position.

## Installation

1. Close the game and [download Beans from CurseForge](https://www.curseforge.com/wow/addons/beans/files/all).
2. Extract the ZIP. If you [downloaded the source from GitHub](https://github.com/eb2292/Beans/archive/refs/heads/main.zip), rename the folder containing `Beans.toc` and `Beans.lua` from `Beans-main` to `Beans`.
3. Copy that folder to the AddOns directory for your client. If you're updating, replace the old files.

   | Client | AddOns directory |
   | --- | --- |
   | WoW Forever (1.60.1 and 1.60.2) | `World of Warcraft/_forever_/Interface/AddOns/` |
   | Mists of Pandaria Classic | `World of Warcraft/_classic_/Interface/AddOns/` |

4. Check that `Interface/AddOns/Beans/Beans.toc` exists. Launch the game and enable **Beans** in the AddOns list at character selection.

For the 1.60.2 public test realm (PTR), open the test client's installation folder from Battle.net and use its own `Interface/AddOns/` directory.

## Usage

- New characters start with the session total. It resets when you log in or reload the UI.
- **Hover** over the total to see today's income and spending, plus the daily and weekly net totals.
- **Right-click** to cycle through session, daily, and weekly totals.
- **Drag** the display to move it unless it's locked.

## Slash Commands

Use `/beans` followed by one of the options below:

- `/beans lock` - Lock the display in place.
- `/beans unlock` - Allow dragging.
- `/beans options` - Open the Beans settings panel.
- `/beans show` - Show the tracker and flash a gold line for three seconds at its saved position.
- `/beans center` - Show the tracker and save a new position at the center of the screen.
- `/beans hide` - Hide the display.
- `/beans reset day` - Reset today's net total, income, and spending.
- `/beans reset week` - Reset the weekly net total.
- `/beans reset all` - Reset both daily and weekly totals.
- `/beans display session` - Show the session net total.
- `/beans display daily` - Show the daily net total.
- `/beans display weekly` - Show the weekly net total.

## Notes

- Each character has separate totals, settings, and display position. On Forever, Beans uses both parts of the character's name.
- Day and week boundaries are based on your system clock (local time).

## License

MIT
