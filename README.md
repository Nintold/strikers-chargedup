# Strikers Chargedup

A mod for **Mario Strikers Charged Football** (Wii, European version) that makes the whole game playable with the **Classic Controller** and the **GameCube controller**, on a real Wii and in Dolphin. With button layouts, balance options and online matches on your own server.

*Deutsche Anleitung: [weiter unten](#deutsch)*

**You need your own copy of the game.** Nothing of the game is in this repository or in the downloads. The mod only fits the unmodified European version `R4QP01`, disc version 2.

## What it does

- **Classic Controller and GameCube controller** in menus and matches, up to four players, mixed as you like, also with Wii Remotes
- **Mega Strike defence by buttons** instead of pointing: press the button that is shown in time
- **Four button layouts**, chosen in the pause menu by each player, and prompts that match your controller
- **Rumble** for GameCube controllers, each player can switch it off on the controller map
- **Balance options** before a match: number and timing of Mega Strike balls, items, abilities and more
- **Online** on [your own server](https://github.com/Nintold/strikers-chargedup-server), with lobbies, rankings and tournaments
- **Fixes and comfort**: Boo glitch, second hit after a player switch, hidden first item, match point alert, faster start and menus, everything unlocked (optional)
- All new menus in English, German, French, Spanish and Italian

| | |
| --- | --- |
| ![Choosing sides with a GameCube controller and a Classic Controller](images/controllers.jpg) | ![Controller map with a layout for each player](images/layouts.jpg) |
| Each player sees the controller they really use | Layouts and prompts, separate for each player |
| ![Defending a Mega Strike, buttons are shown on the balls](images/defence.jpg) | ![Balance options before a match](images/balance.jpg) |
| Mega Strike defence by buttons: the large one is due now, the small one belongs to the next ball | Balance options before a match |

## Installation

Download the ZIP file from [Releases](../../releases).

**Dolphin**
1. Unpack the ZIP file.
2. Right click the game, *Start with Riivolution Patches*.
3. Open `riivolution\Strikers-Chargedup_R4QP01.xml`, leave the option on *On*, start.

**Wii with USB Loader GX**
1. Get the [Riivolution WBFS Builder](https://github.com/Nintold/riivolution-wbfs-builder) (Windows).
2. Drag your game and the ZIP file of the mod into its window and build the new file.
3. Start the new WBFS file as usual. It contains your game: do not share it.

**Wii with Riivolution and disc** (not tested yet): copy the folders `riivolution` and `chargedup` to the SD card.

As in the original game, somebody has to be on the first place when the game starts: GameCube port 1 or the Wii Remote with the first light.

## Online

On "Select a Mii" press the D-pad to choose between Wiimmfi and your own server. Cheat codes (Gecko, Ocarina) work together with the mod offline, servers for this mod refuse them online.

![Choosing the server in the game](images/server.jpg)

> **Wiimmfi: at your own risk.** This mod does not offer explicit compatibility with [Wiimmfi](https://wiimmfi.de/), and Wiimmfi has not approved it. The rules of Wiimmfi apply. It may refuse modified games or ban players who use them.

## Tested

- Real Wii with USB Loader GX, GameCube controller and Wii Remote
- Dolphin 2612 with Riivolution patches and with a built WBFS file

Reports are welcome. Please name the version (bottom right of the title screen), console or emulator, controller and what you did.

## Building it yourself

Only needed if you want to change the mod. You need Windows, your own copy of the game and two free tools: [wit](https://wit.wiimm.de/) and [gc-wii-binutils](https://github.com/encounter/gc-wii-binutils/releases).

```
.\Build.ps1 -Game game.wbfs -Wit C:\wit\bin\wit.exe -Binutils C:\binutils
```

The finished package is in `out`. If Windows does not allow the script, start it with `powershell -ExecutionPolicy Bypass -File Build.ps1 ...`.

| Folder | Content |
| --- | --- |
| `src` | the PowerPC code (`*.s`), texts and the program that draws letters and pictures |
| `tools` | the steps of the build, called by `Build.ps1` |
| `art` | the "UP" for the logo |
| `package` | manual and license for the ZIP file |
| `third_party` | the two files of Strikers-Patch this mod is built on |

Only the program `main.dol` of the game is read, to check the places that are changed. If the game's own part of the program is changed by your edits, the check sum printed at the end changes too. It then has to be entered in `src/NetSum.cs` of the server, otherwise servers refuse your version.

## Deutsch

Mario Strikers Charged Football komplett mit Classic Controller und GameCube-Controller spielen, auf der Wii und in Dolphin. Dazu Tastenbelegungen, Balance-Optionen und Online-Spiele über einen eigenen Server.

**Du brauchst dein eigenes Spiel**, die unveränderte europäische Fassung `R4QP01`, Version 2.

1. ZIP-Datei unter [Releases](../../releases) laden.
2. **Dolphin:** entpacken, Rechtsklick auf das Spiel, *Mit Riivolution-Patches starten*, `riivolution\Strikers-Chargedup_R4QP01.xml` öffnen, starten.
3. **Wii mit USB Loader GX:** Spiel und ZIP-Datei in den [Riivolution WBFS Builder](https://github.com/Nintold/riivolution-wbfs-builder) ziehen und die neue Datei bauen. Sie enthält dein Spiel und darf nicht weitergegeben werden.

Die ausführliche Anleitung liegt im ZIP.

**Wiimmfi nur auf eigene Gefahr:** Der Mod bietet keine ausdrückliche Kompatibilität mit Wiimmfi und ist dort nicht freigegeben. Es gelten die Regeln von Wiimmfi. Veränderte Spiele können abgewiesen und Spieler gesperrt werden.

## Credits

- Idea, direction and testing: [Nintold](https://github.com/Nintold)
- Program code and manual: written by [Claude](https://claude.com/claude-code), the AI by Anthropic
- **Vague Rant**: the Classic Controller hack, including the pointer emulation. These are Vague Rant's codes.
- **quatric**: [Strikers-Patch](https://github.com/quatric/Strikers-Patch) brings the GameCube controller to the game and converted Vague Rant's codes into the patch format this mod is built on
- [Recharged](https://github.com/previouslevelgames/recharged) (CC0): model for three bug fixes, match point alert, faster start, fast menus and "Unlock everything"
- [mscharged-decomp](https://github.com/yannicksuter/mscharged-decomp): helped to find the right places in the game
- The Gecko / WiiRD community: code format and code handler

## License

[MIT license](LICENSE) for our own parts. `third_party/Strikers-Patch` is by quatric and has [its own MIT license](third_party/Strikers-Patch/LICENSE). The screenshots show the game, its pictures belong to Nintendo and are not covered by the license.

Unofficial fan project, not connected with Nintendo or Next Level Games. All names of the game belong to their owners.
