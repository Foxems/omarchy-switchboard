<p align="center">
  <img src="assets/hero.webp" width="100%" alt="Switchboard — Omarchy Plugins No. 01 by Foxems">
</p>

<p align="center">
  <b>A replacement for the Omarchy dock's Apps menu.</b><br>
  Pin a project folder next to its GitHub repo, open a terminal there or find a window on another workspace.
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#controls">Controls</a> · <a href="#projects">Projects</a> · <a href="#currency">Currency</a> · <a href="#restore">Restore</a> · <a href="#inside">Inside</a>
</p>

<p align="center">
  <a href="assets/pinned.webp"><img src="assets/pinned.webp" width="48%" alt="Pinned apps in named groups, with dots under running apps"></a>
  <a href="assets/search.webp"><img src="assets/search.webp" width="48%" alt="Search results grouped into apps, windows and actions"></a><br>
  <sub>Pinned apps in groups · Search — offscreen renders with sample apps and window titles</sub>
</p>

## Install

Switchboard targets **Omarchy 4.6.3** with the built-in dock enabled. If you already use a replacement dock, switch back to the original first.

```sh
omarchy plugin install https://github.com/Foxems/omarchy-switchboard.git --enable
```

Click **Apps** or run `omarchy-shell omarchy.dock apps`. Both open Switchboard in the center of the focused screen. The grid grows to fit up to four rows of pins when space allows. The regular Omarchy menu keeps its own shortcut. Switchboard follows the shell's colors, type and spacing, with English and Czech labels.

Already installed? Run `omarchy plugin update foxems.switchboard`. If the old menu stays loaded after updating, run `omarchy restart shell`. The update keeps existing pins.

Starting with **0.4.0**, open **Switchboard** to compare the running dock version with the installed manifest. If they differ, you can restart the shell after confirmation. This is a local check, not a request to GitHub. It cannot detect two builds with the same version.

With [Wallpaper Reel](https://github.com/Foxems/omarchy-wallpaper-reel) enabled, choose **Reel** under **Actions** or type `> reel` to open the gallery. The stock wallpaper action stays available.

## Controls

| To… | Use |
| --- | --- |
| Browse every app | **All apps**. With no visible pins, this is the starting view. |
| Switch views | Click a tab or press **Ctrl + Tab** / **Ctrl + Shift + Tab**. Moving from a plain search to **Windows** or **Actions** keeps your text. |
| Open an app | Type a name, move with the arrows, then press **Enter**. A running app comes forward from its workspace. **Shift + Enter** or **Shift + click** opens a new window. Terminal and Agent open a new window every time, as they do in the dock. |
| Open a favorite | Hold **Ctrl** to show numbers on your pins. **Ctrl + 1–9** opens the first nine and **Ctrl + Shift + 1–9** the next nine. The keys go by position, so they also work on a Czech layout. |
| Start another search | **Ctrl + L** focuses and selects the search text. |
| Use app-specific commands | Right-click an app. Its published actions, such as Brave's New Incognito Window, are in the menu, under **Application shortcuts** when there are more than three. |
| Find an open window | Select **Windows** or type `@` followed by a title or app name. **Enter** switches to it. **Shift + Enter** opens a new window of that app. |
| Run an action | Type `mute`, `screenshot`, `night light`, `clipboard` or `lock`, or browse them all under **Actions**. The field never executes typed commands. |
| End the session | Type `restart` or `shutdown`, or use the power button. Switchboard asks first, with **Cancel** selected. |
| Open [Taskline](https://github.com/Foxems/omarchy-taskline) | Choose **Task Manager** under **Actions** or type `> tasks` with Taskline on the bar. Switchboard 0.6.0 and Taskline 0.2.0 open the manager inside the launcher. **← Switchboard** returns to your search. Older versions open the bar panel instead. |
| Jump to a task or page | With Taskline 0.3.0, type `> tasks firefox` to filter processes, or `> tasks cpu`, `> tasks startup`, `> tasks services` or `> tasks settings` to open a page. |
| Pin an app | **Ctrl + P** toggles a Switchboard pin. Unpinned something by mistake? **Ctrl + Z** or **Undo** brings it back within six seconds. |
| Open an app's menu | Right-click, or press **Shift + F10**. It holds the app's own shortcuts and separate pins for Switchboard and the dock. |
| Group pins | Choose **Move to group** in the menu, or drag a pin onto one in the group. Click a group's name to rename it. Clearing the name dissolves the group. |
| Reorder pins | Drag one pinned app onto another slot, or use **Ctrl + Left / Right**. |
| Remove an app | Choose **Remove app…** in its actions, then confirm. Omarchy handles launcher removal or package uninstallation. |
| Copy a calculation | Type `(48 + 12) * 1.21` and press **Enter** to copy `72.6`. |
| Return to the previous view | **Esc** clears a search, backs out or closes the menu. |
| Open Places | Select **Places** or type `~`. Press **Enter** for Home. |
| Try an example | Press **F1**, type `?` or click the **?** button. Select a query to edit it in the search field. |
| Customize Switchboard | Click the gear or press **Ctrl + ,** in the search field. |
| Explore Omarchy | Under **Actions**, **Settings** opens Setup. **Get more themes** and **Get more plugins** open the [Themes](https://themes.omarchy.org/) and [Plugins](https://plugins.omarchy.org/) galleries in your browser. |
| See where an app is running | Each dot under a tile is an open window, up to three. Hollow dots mean every window is minimized. Hover a tile to see its shortcut and workspaces in the footer. |

<p align="center">
  <a href="assets/actions.webp"><img src="assets/actions.webp" width="48%" alt="Searchable Wi-Fi, sound, Bluetooth, display and wallpaper actions"></a>
  <a href="assets/app-menu.webp"><img src="assets/app-menu.webp" width="48%" alt="Separate menu and dock pin controls in the application menu"></a><br>
  <sub>System actions · App actions</sub>
</p>

**Pins.** Switchboard follows the dock until you edit or reorder a menu pin. From then on the two lists are independent. An empty list opens All apps. Pins, their order and groups live in `~/.config/omarchy/switchboard-pins.json`, outside the plugin checkout, so it survives updates and removal. To follow the dock again, disable Switchboard, move that file aside and re-enable the plugin.

**Search.** Plain text searches apps, pinned shortcuts, dock windows and actions together, under a heading for each. If nothing matches, Switchboard looks for a near miss, so `wfi` still finds Wi-Fi. Prefixes narrow the results. Window titles stay in memory. Some actions, such as audio and network, need the corresponding Omarchy panel to be available.

## Projects

Paste an absolute folder path, `~/Projects`, a local `file:///` URL or an HTTPS link into search. Press **Ctrl + P** to pin it. Drag it beside your apps. Right-click for **Open terminal here**, **Open in editor** or **Copy path**. **Shift + Enter** opens a folder in the terminal. The editor must support directories.

**Make it your own.** Paste `https://github.com/yourname/project`, press **Ctrl + P**, clear search and right-click the pin → **Rename shortcut**. Give each project its own name, even if all of them live on the same site. Clear the name to restore the default. Names are searchable alongside the original destination. **Ctrl + Enter** opens a selected folder in your editor. **Ctrl + Shift + C** copies a folder path or website link.

Open **Places** to see standard folders and drives mounted under `/run/media`, `/media`, `/mnt` or `/data`. Switchboard reads `lsblk` once when you enter Places. It never mounts, ejects or scans the contents of drives. Disconnected project pins stay in the grid; opening a missing folder shows an error.

<p align="center">
  <a href="assets/project.webp"><img src="assets/project.webp" width="48%" alt="Project actions for Files, terminal, editor and clipboard"></a>
  <a href="assets/preferences.webp"><img src="assets/preferences.webp" width="48%" alt="Switchboard preferences including target currency, columns and dimming"></a><br>
  <sub>Project actions · Switchboard preferences</sub>
</p>

**Motion.** The board rises into place, the tab mark slides to the view you open, menus resize between pages and icons give a little when pressed. Launching anything clears the board at once; **Esc** fades it in under a tenth of a second and hands the keyboard back first. Everything follows `omarchy toggle animations`.

**Preferences.** Pick four, five or six columns, change background dimming, and toggle the dots under running apps. Settings save to `~/.config/omarchy/switchboard.json`. Resetting preferences leaves pins alone. Pins include the full path or link in plain text, so only pin URLs you want to keep.

## Currency

Type `€25` and choose **Refresh ECB rates** or press **Ctrl + R**. Switchboard uses **CZK** as the default target. Change it in Switchboard preferences or specify both currencies: `19,99 USD to EUR`, `500 Kč na GBP` or `100 JPY in CZK`. **Swap** reverses the pair without changing the amount.

Try `€9.99 * 12 to CZK` for an annual cost, `100 USD + 20 EUR to CZK` to total receipts, or `1000 Kč / 3 na EUR` to split a bill. Give each price a currency. The converter rounds only the final total.

<p align="center">
  <a href="assets/currency.webp"><img src="assets/currency.webp" width="48%" alt="Currency conversion with a dated ECB rate and swap button"></a>
  <a href="assets/color.webp"><img src="assets/color.webp" width="48%" alt="Color swatch with copyable HEX, RGB and HSL values"></a><br>
  <sub>Reference rates · Color conversion</sub>
</p>

Only **Refresh** contacts the [European Central Bank](https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml). `curl` fetches the same daily table for everyone, never your amount or search. The last successful snapshot stays in `$XDG_CACHE_HOME/switchboard-ecb.json` (normally `~/.cache`). Conversions work offline after that. The displayed date is the publication date; a warning appears after a week. These are reference rates, not live trading quotes or card prices.

## Calculator

<p align="center">
  <a href="assets/calculator.webp"><img src="assets/calculator.webp" width="48%" alt="2.5 GiB converted to 2560 MiB, ready to copy"></a>
  <a href="assets/power.webp"><img src="assets/power.webp" width="48%" alt="Lock, Log out, Restart and Shut down controls"></a><br>
  <sub>Calculator · Power — offscreen renders</sub>
</p>

Start with `=` to force calculator mode. Use a decimal comma or dot. **Enter** copies the primary result via `wl-copy`, without the unit for numeric results. Click an alternative color or base to copy that representation. All calculations run locally with floating-point precision.

| Type | Result |
| --- | --- |
| `15% of 240` or `240 * 15%` | `36` |
| `1200 - 15%` | `1020` |
| `1599 without 21% VAT` | `1321.49` |
| `1000 s 21% DPH` | `1210.00` |
| `800 -> 920` | `15%` change |
| `100 GB at 50 Mbps` | `4 h 26 min 40 s` at a constant rate |
| `50 Mbps to MB/s` | `6.25 MB/s` |
| `144 Hz to ms` | `6.9444 ms` per frame |
| `8 ms to fps` | `125 fps` |
| `1920x1080 at 150%` | `1280x720` logical pixels |
| `sqrt(144) + 2^3` | `20` |
| `2.5 GiB to MiB` | `2560 MiB` |
| `32 F to C` | `0 C` |
| `5400 seconds to hours` | `1.5 h` |
| `6 ft in cm` | `182.88 cm` |
| `1,5 kg na g` | `1500 g` |
| `3840x2160` or `1920:1080` | `16:9` |
| `255 to hex` | `0xFF` |
| `0b1010 to dec` | `10` |
| `24 px to rem` | `1.5 rem` at 16 px per rem |
| `#e95438` | Swatch, RGB and HSL |
| `rgb(255, 128, 0)` | `#FF8000` |

Conversions accept `to`, `in` or `na`. Storage sizes use bytes. For speeds, lowercase `b` means bits and uppercase `B` means bytes. Download times ignore protocol overhead and round up to a second. `gal` means US liquid gallons. See [Calculator.js](Calculator.js) for supported units.

**Power.** Lock acts immediately. Log out, Restart and Shut down ask for confirmation before handing off to `omarchy-system`. Press **Esc** to cancel.

<p align="center"><img src="assets/divider.svg" width="100%" alt=""></p>

## Restore

Disable Switchboard to bring back the original Apps grid:

```sh
omarchy plugin disable foxems.switchboard
```

Run `omarchy plugin enable foxems.switchboard` to switch back, or `omarchy plugin remove foxems.switchboard` to uninstall. Omarchy also restores the original when removing an active clone. Use the plugin commands rather than deleting the directory by hand. Changes you deliberately made to dock pins persist.

## Inside

Omarchy 4.6.3 bundles its Apps grid with the dock. Switchboard uses `clonedFrom: omarchy.dock` so Omarchy swaps the **whole dock service** rather than stacking two docks or patching system files. The Apps button and the dock IPC command both toggle the same on-demand menu.

The menu uses the shell's app library and a virtualized grid. Closing it unloads the menu. Animations are short and mostly move or fade what is already drawn. Nothing animates while the board is idle. There is no calculator daemon, polling loop, usage history or background network access. The dock still runs its normal window tracking and watches the dock configuration for changes.

**Differences from stock:** use app actions rather than dragging an app out to the dock. The menu omits package versions. The third-party app API doesn't expose per-app dock click modes, so only Omarchy's Terminal and Agent launchers are known to want a new window each time.

**Dependencies and privacy.** Like other shell plugins, this runs unsandboxed with your user permissions. Review the source and update diff before installing. It uses Omarchy's shell, launcher and system commands, Quickshell, `wl-copy`, `xdg-open`, `lsblk` and `test`. Only explicit ECB refresh needs `curl`. Native actions are provided by installed applications, not Switchboard. Neither search text nor recent activity is saved; only explicitly pinned destinations and their labels are stored alongside your preferences. Don't pin private sign-in links.

**Verification:** the offscreen test drives the real board against a mock dock and temporary data. The [benchmark](PERFORMANCE.md) compares both dock implementations on a private headless compositor. To check a checkout on Omarchy with Node.js, Python 3, Quickshell and QtTest:

```sh
omarchy plugin validate .
node --test *.test.cjs
python tests/smoke.py
bash tests/compatibility.sh
```

`python tests/gallery.py` renders these screenshots from sample data. Set `GALLERY_OUT` to write them elsewhere, `THEME` to try another theme, or `FILM=1` to save the frames of the transitions.

**Maintainers:** the compatibility check flags changes to the upstream dock, app API and overlay against the packaged 4.6.3 baseline. A mismatch is a review prompt, not proof of breakage. `LauncherWindow.qml` is derived from Omarchy's MIT-licensed `Ui/OverlayWindow.qml` with focus confirmation deferred one event turn. Prefer the upstream component again when it handles delayed focus without the binding loop. Review upstream diffs before refreshing checksums. Keep the running version in `Dock.qml` in sync with `manifest.json`; the smoke test checks this.

Based on the [Omarchy dock](https://github.com/omacom/omarchy/tree/quattro/shell/plugins/dock) from the 4.6.3 package. `DockMovePreview.qml` and `DockModel.js` are upstream files; `Dock.qml` and `DockWindow.qml` adapt the service and Apps button. See the [shell plugin manual](https://omarchy.org/manual/shell-plugins/) and [MIT license](LICENSE).
