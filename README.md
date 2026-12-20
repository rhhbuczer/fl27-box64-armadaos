# Football Life 27 on ArmadaOS (Box64 + Wine)

Scripts that set up **SP Football Life 2027 (FL27)** on ARM64 handhelds with
**[ArmadaOS](https://armadaos.dev/)** — offline and online
(**[PESBUL](https://pes2021.pesbul.eu/)**) — and add it to **Steam / Game Mode**.

The game runs through **Box64 + Wine 9.20** (the same combination as Winlator
on Android). Tested on the **AYN Odin 3** — see [Tested on](#tested-on).

### Gameplay demo

[![FL27 gameplay on AYN Odin 3 / ArmadaOS — watch on YouTube](https://img.youtube.com/vi/0IxAf9vPzyI/hqdefault.jpg)](https://www.youtube.com/watch?v=0IxAf9vPzyI)

*Click the image to watch on YouTube.*

### Installation walkthrough

![Installation walkthrough](docs/setup-demo.gif)

---

## Requirements

**Device**
- ArmadaOS ([download](https://github.com/armada-os/armada/releases))
- ~5 GB free space (Wine + prefix), not counting the game

**Game — prepared on a PC**
- [ ] **FL27 installed on a Windows PC** ([SmokePatch FL27 download](https://pessmokepatch.com/p/fl27-links.html)),
      then the **whole game folder copied** to the device (the folder with `FL_2027.exe`)
- [ ] **Option file** copied to the device too — on the PC it is in
      `C:\Users\<your user>\Documents\SPGAME` (copy the whole `SPGAME` folder)

> **Why install on a PC?** This setup was tested this way. Installing FL27
> on a PC is much faster than running its installer under emulation — copy
> the finished folder and play.

**Online (optional)**
- [ ] [FL27 Online patch](https://pes2021.pesbul.eu/wp-content/uploads/PESBUL-FL27-Online.html) from PESBUL (`FL27_Online.zip`)

---

## Installation

### 0. Switch to Desktop mode

ArmadaOS starts in **Game Mode** (the SteamOS-style Steam interface).
The installation is done in **Desktop mode**:

1. Game Mode: **Steam button → Power → Switch to Desktop**
2. Open **Konsole** (the terminal, `>` icon in the taskbar). All commands below go there.

> **Password:** when a script asks `[sudo] password for armada:`, type your
> password and press Enter — the typing is **invisible**. The default ArmadaOS
> password is **`armada`** (unless you changed it).

### 1. Download the scripts

1. In **Firefox** open https://github.com/rhhbuczer/fl27-box64-armadaos →
   **Code → Download ZIP**.
2. In **Dolphin** → *Downloads*: right click the ZIP → *Extract* → *Extract archive here*.
3. In Konsole:

```bash
cd ~/Downloads/fl27-box64-armadaos-main
chmod +x *.sh tools/*.sh
```

(With git: `git clone https://github.com/rhhbuczer/fl27-box64-armadaos.git ~/Downloads/fl27-box64-armadaos-main`)

### 2. Fill in `config.env`

Open it in **KWrite**:

```bash
kwrite config.env &
```

(or in Dolphin: right click `config.env` → *Open With* → *KWrite*)

Fill in the folders — easiest is to open each folder in **Dolphin**, press
**Ctrl+L** and copy the path:

```bash
FL_DIR="/var/home/armada/Downloads/SP Football Life 2027/"
FL_OF_DIR="/var/home/armada/Downloads/SPGAME/"
FL_NAME="Football Life 27"
```

- `FL_DIR` — the copied game folder (with `FL_2027.exe`)
- `FL_OF_DIR` — the copied `SPGAME` folder (option file)
- Keep the quotes — spaces in paths are fine.

Click **Save** and close KWrite.

### 3. Run the scripts

```bash
./1_environment.sh
./2_game.sh
./3_settings.sh
./6_add_to_steam.sh
```

| Script | What it does | Time* |
|---|---|---|
| `1_environment.sh` | Installs Box64, Wine, winetricks. Asks for your **password**; rarely a **reboot** — then reboot and run it again. | ~5 min |
| `2_game.sh` | Checks the game and option file, creates the Wine prefix (DXVK, VC++, .NET 4.8), copies the option file | ~15 min |
| `3_settings.sh` | Opens FL27 **Settings.exe** — see [Settings](#4-settings) | ~1 min |
| `6_add_to_steam.sh` | Adds **Football Life 27** to Steam with artwork (closes Steam first) | < 1 min |

\* measured on the [tested setup](#tested-on) (ArmadaOS on an SD card — faster on internal storage).

> **.NET takes most of `2_game.sh`**, with long pauses. This is normal — don't interrupt.

Every script can be run again — finished steps are skipped.

### 4. Settings

`3_settings.sh` opens the game's **Settings** window:

- **Display** — screen mode (Full Screen) and resolution
- **Controller** — keep the default **XInput**
- click **OK**

Controller buttons work when the game is started from **Game Mode**. Started
from Desktop mode (terminal), the handheld's buttons don't work in the game.

**Want to change resolution or controls later?** Switch to Desktop mode, open
Konsole and run:

```bash
cd ~/Downloads/fl27-box64-armadaos-main
./3_settings.sh
```

### 5. Back to Game Mode

Tap **Return to Game Mode** on the desktop → Library → *Non-Steam* →
**Football Life 27**.

---

## Online (PESBUL) — optional

Do the installation above first.

### 1. Download and unzip the patch

1. Download the [FL27 Online patch](https://pes2021.pesbul.eu/wp-content/uploads/PESBUL-FL27-Online.html) (`FL27_Online.zip`).
2. Unzip it into **its own folder** (Dolphin: right click → *Extract*).
3. Set that folder in `config.env`:

```bash
FL_ONLINE_DIR="/var/home/armada/Downloads/FL27_Online/"
```

- **Not inside the game folder** (PESBUL requirement).
- **Don't delete it later** — the online game is installed into it (`runtime/`)
  and starts from there.
- Space: ~0.6 GB + the size of the game's `download` folder (see [Facepack](#facepack)).

### 2. Run

```bash
./4_online_patch.sh
./5_online_fix.sh
./6_add_to_steam.sh
```

| Script | What it does | Time* |
|---|---|---|
| `4_online_patch.sh` | Opens **Install FL27 Online** | ~3–5 min (no facepack) |
| `5_online_fix.sh` | Fixes desync in online matches (players running diagonally, disconnects) | < 1 min |
| `6_add_to_steam.sh` | Asks which shortcuts to add: **both** (default), offline or online | < 1 min |

> [!IMPORTANT]
> **The installer asks for the game exe — select `FL_2027.exe`** from your game folder.
>
> The installer is a Windows program and shows Windows paths. The script
> prints the exact path in a box, e.g.:
>
> ```
> Z:\var\home\armada\Downloads\SP Football Life 2027\FL_2027.exe
> ```
>
> `Z:` = the root `/` of your device. Click *My Computer → Z: → var → home → …*
> or type the whole path into **File name** → **Open**.
> Wait for **Installation complete** and click **OK** in both windows.
>
> Only want to see the path? `./4_online_patch.sh --show-path`

### Facepack

The [official SmokePatch facepack](https://pessmokepatch.com/2025/10/faces2627.html)
(Real Faces FL26/27) goes into the game's `download` folder.
The online installer **copies the game's `download` folder** into
`FL_ONLINE_DIR/runtime/`. With the official Smoke Patch facepack (~40 GB)
that is another ~40 GB, and on an SD card it takes a long time.

**Recommended if you play online with the official facepack:** install the
online patch first, then copy the facepack files **manually** into
`FL_ONLINE_DIR/runtime/download/`. If space is not a problem, do it any way you like.

---

## Playing

| Steam shortcut | Starts |
|---|---|
| Football Life 27 | offline game |
| Football Life 27 (Online) | PESBUL online launcher — artwork with a green **PESBUL ONLINE** badge |

From a terminal (Settings and Switcher are not in Steam):

```bash
~/.local/share/fl27-box64/bin/fl27.sh               # offline
~/.local/share/fl27-box64/bin/fl27.sh --settings    # Settings.exe
~/.local/share/fl27-box64/bin/fl27.sh --switcher    # FL27 Switcher
~/.local/share/fl27-box64/bin/fl27.sh --start       # mod's starter instead of sider + game
~/.local/share/fl27-box64/bin/fl27-online.sh        # online
```

---

## Troubleshooting

Logs: `~/.local/share/fl27-box64/logs/`

<details>
<summary><b>Game stopped working after an ArmadaOS update</b></summary>

Updates can remove Box64. Run `./repair_box64.sh` and reboot if asked.
</details>

<details>
<summary><b>Settings.exe closes right away ("Unexpected number of bits: 0")</b></summary>

.NET 4.8 is missing. Set `FL_DOTNET="yes"` in `config.env`, run `./2_game.sh`.
</details>

<details>
<summary><b>Controller buttons don't work</b></summary>

Start the game from **Game Mode**, not from Desktop mode. In Settings →
Controller keep **XInput**.
</details>

<details>
<summary><b>Online: players run diagonally / disconnect after a few seconds</b></summary>

1. `./5_online_fix.sh --status` — must say *APPLIED*.
2. Try `BOX64_PRESET="stability"` in `config.env`, then `./2_game.sh`.
3. Check PESBUL announcements on [Discord](https://discord.gg/GJmeG9p26w) — server changes can cause it too.
</details>

<details>
<summary><b>Online installer: wrong file selected / cancelled</b></summary>

`./4_online_patch.sh --show-path` shows which file to select (installs nothing),
`./4_online_patch.sh --reinstall` runs the installer again.
</details>

<details>
<summary><b>Kits / mods missing offline</b></summary>

Sider starts too late on a slow SD card. Set `FL_SIDER_DELAY="10"`, run
`./2_game.sh`. Or try `fl27.sh --start`.
</details>

---

## Uninstall

```bash
tools/remove_steam_shortcut.sh "Football Life 27" "Football Life 27 (Online)"
rm -rf ~/.local/share/fl27-box64 ~/.local/share/applications/fl27-box64.desktop
```

Your game, option file and online folders stay untouched.

---

## Tested on

| | |
|---|---|
| Device | AYN Odin 3 — Snapdragon 8 Elite, 16 GB RAM |
| OS | ArmadaOS [20261109](https://github.com/armada-os/armada/releases/tag/20261109), **booted from an SD card** |
| Game | SP Football Life 2027 **v1.20** |
| Online | PESBUL FL27 Online 1.2.15 |
| Box64 / Wine | 0.3.6 / 9.20 staging (Kron4ek) — Wine newer than 10.16 breaks sider |
| Settings | Odin profile **Eco**, in-game Level of Detail **Low**, **1080p** |
| Temperature | ~60–70 °C |
| Full install | ~45 min, online patch included |

Weaker handhelds: try **720p** or **544p** in Settings — not tested.

---

## Related

- **eFootball PES 2021 SEASON UPDATE (vanilla):** the same approach — Box64 +
  Wine 9.20, own prefix, the ucrtbase desync fix — also works for plain PES 2021
  with online play on PESBUL (tested on ArmadaOS). These scripts set up **FL27
  only**; PES 2021 additionally needs the PESBUL hosts entries and a SteamID set up
  for online play.
- **Alternative:** [armada-box64](https://github.com/Ken5998/armada-box64) — a
  Decky Loader plugin that runs an x86_64 Proton through Box64 instead of FEX,
  configured from the Quick Access menu. Not tested with FL27 here.

## Links

- **PESBUL:** [website](https://pes2021.pesbul.eu/) · [Discord](https://discord.gg/GJmeG9p26w) ·
  [FL27 Online patch](https://pes2021.pesbul.eu/wp-content/uploads/PESBUL-FL27-Online.html)
- **SmokePatch:** [website](https://pessmokepatch.com/) · [FL27 download](https://pessmokepatch.com/p/fl27-links.html)
- **ArmadaOS:** [website](https://armadaos.dev/) · [GitHub](https://github.com/armada-os/armada)

## Credits and license

- [Box64](https://github.com/ptitSeb/box64) · [Wine builds by Kron4ek](https://github.com/Kron4ek/Wine-Builds) ·
  [winetricks](https://github.com/Winetricks/winetricks)
- Online desync fix (Microsoft `ucrtbase.dll`):
  [PESBUL Discord thread](https://discord.com/channels/1375489384874250420/1544377595942932572/1545404812911312957) ·
  [Proton issue #3227](https://github.com/ValveSoftware/Proton/issues/3227#issuecomment-726809067) ·
  [`vcrun2019_ge` by GloriousEggroll](https://github.com/GloriousEggroll/protonfixes/blob/master/verbs/vcrun2019_ge.verb)

Scripts: MIT (`LICENSE`). No game files are included. eFootball PES 2021 © KONAMI.
Not affiliated with Konami, SmokePatch or PESBUL.
