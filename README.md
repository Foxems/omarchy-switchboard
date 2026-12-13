<p align="center">
  <img src="assets/hero.webp" width="100%" alt="Switchboard — Omarchy Plugins No. 01 by Foxems">
</p>

<p align="center">
  <b>Find the window you already have open.</b><br>
  Launch apps, switch workspaces, change a setting or calculate a price from the dock.
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#controls">Controls</a> · <a href="#restore">Restore</a> · <a href="#inside">Inside</a>
</p>

<p align="center">
  <a href="assets/pinned.webp"><img src="assets/pinned.webp" width="48%" alt="Pinned apps, Settings, Themes, Plugins, home folder and Power"></a>
  <a href="assets/search.webp"><img src="assets/search.webp" width="48%" alt="Open windows with workspace numbers and a minimized document"></a><br>
  <sub>Pinned apps · Windows — offscreen renders with sample apps and window titles</sub>
</p>

## Install

Switchboard targets **Omarchy 4.6.1** with the built-in dock enabled. If you already use a replacement dock, switch back to the original first.

```sh
omarchy plugin install https://github.com/Foxems/omarchy-switchboard.git --enable
```

Click **Apps** or run `omarchy-shell omarchy.dock apps`. Both open Switchboard in the center of the focused screen. The grid grows to fit up to four rows of pins when space allows. The regular Omarchy menu keeps its own shortcut. Switchboard follows the shell's colors, type and spacing, with English and Czech labels.

Already installed? Run `omarchy plugin update foxems.switchboard`. Your dock pins are the starting layout; you don't need to recreate them.

## Controls

| To… | Use |
| --- | --- |
| Browse every app | **All apps**. With no visible pins, this is the starting view. |
| Launch an app | Type a name, move with the arrows, then press **Enter**. |
| Find an open window | Select **Windows** or type `@` followed by a title or app name. **Enter** switches to it. **Shift + Enter** launches the associated app again if available. |
| Open a setting | Select **Actions** or try `> wifi`, `> volume`, `> wallpaper` or `> shortcuts`. The field never executes typed commands. |
| Pin an app | **Ctrl + P** toggles a Switchboard pin. Right-click or **Shift + F10** opens separate controls for Switchboard and the dock. |
| Reorder pins | Drag one pinned app onto another slot, or use **Ctrl + Left / Right**. |
| Remove an app | Choose **Remove app…** in its actions, then confirm. Omarchy handles launcher removal or package uninstallation. |
| Copy a calculation | Type `(48 + 12) * 1.21` and press **Enter** to copy `72.6`. |
| Return to the previous view | **Esc** clears a search, backs out or closes the menu. |
| Open your home folder | Click your username. **Tab** moves between controls. |
| Explore Omarchy | **Settings** opens Setup. [Themes](https://themes.omarchy.org/) and [Plugins](https://plugins.omarchy.org/) open in your browser. |

<p align="center">
  <a href="assets/actions.webp"><img src="assets/actions.webp" width="48%" alt="Searchable Wi-Fi, sound, Bluetooth, display and wallpaper actions"></a>
  <a href="assets/app-menu.webp"><img src="assets/app-menu.webp" width="48%" alt="Separate menu and dock pin controls in the application menu"></a><br>
  <sub>System actions · App actions</sub>
</p>

**Pins.** Switchboard follows the dock until you edit or reorder a menu pin. From then on the two lists are independent. An empty list opens All apps. The menu order lives in `~/.config/omarchy/switchboard-pins.json`, outside the plugin checkout, so it survives updates and removal. To follow the dock again, disable Switchboard, move that file aside and re-enable the plugin.

**Search.** Plain text searches apps, dock windows and actions together. Prefixes narrow the results. Window titles stay in memory. Some actions, such as audio and network, need the corresponding Omarchy panel to be available.

<p align="center">
  <a href="assets/calculator.webp"><img src="assets/calculator.webp" width="48%" alt="2.5 GiB converted to 2560 MiB with Copy result"></a>
  <a href="assets/power.webp"><img src="assets/power.webp" width="48%" alt="Lock, Log out, Restart and Shut down controls"></a><br>
  <sub>Calculator · Power — offscreen renders</sub>
</p>

**Calculator.** Start with `=` to force calculator mode. Use a decimal comma or dot. **Enter** copies only the number, with a decimal point, via `wl-copy`. All calculations run locally with floating-point precision.

| Type | Result |
| --- | --- |
| `15% of 240` or `240 * 15%` | `36` |
| `1200 - 15%` | `1020` |
| `sqrt(144) + 2^3` | `20` |
| `2.5 GiB to MiB` | `2560 MiB` |
| `32 F to C` | `0 C` |
| `5400 seconds to hours` | `1.5 h` |
| `6 ft in cm` | `182.88 cm` |
| `1,5 kg na g` | `1500 g` |

Conversions accept `to`, `in` or `na`. Storage units denote bytes, not bits. See [Calculator.js](Calculator.js) for supported units.

**Power.** Lock acts immediately. Log out, Restart and Shut down ask for confirmation before handing off to `omarchy-system`. Press **Esc** to cancel.

<p align="center"><img src="assets/divider.svg" width="100%" alt=""></p>

## Restore

Disable Switchboard to bring back the original Apps grid:

```sh
omarchy plugin disable foxems.switchboard
```

Run `omarchy plugin enable foxems.switchboard` to switch back, or `omarchy plugin remove foxems.switchboard` to uninstall. Omarchy also restores the original when removing an active clone. Use the plugin commands rather than deleting the directory by hand. Changes you deliberately made to dock pins persist.

## Inside

Omarchy 4.6.1 bundles its Apps grid with the dock. Switchboard uses `clonedFrom: omarchy.dock` so Omarchy swaps the **whole dock service** rather than stacking two docks or patching system files. The Apps button and the dock IPC command both toggle the same on-demand menu.

The menu uses the shell's app library and a virtualized grid. Closing it unloads the menu. There is no calculator daemon, polling loop, usage history or background network access. The dock still runs its normal window tracking and watches the dock configuration for changes.

**Differences from stock:** use app actions rather than dragging an app out to the dock. The menu omits package versions. The third-party app API doesn't expose per-app dock click modes, so the dock uses standard window focus behavior.

**Verification:** the offscreen test drives the real board against a mock dock and a temporary pin file. It does not install the plugin, launch apps or change your settings. Live compositor behavior and resource usage have not been measured. To check a checkout on Omarchy with Node.js, Python 3, Quickshell and QtTest:

```sh
omarchy plugin validate .
node --test *.test.cjs
python tests/smoke.py
```

Based on the [Omarchy dock](https://github.com/omacom/omarchy/tree/quattro/shell/plugins/dock) from the 4.6.1 package. `DockMovePreview.qml` and `DockModel.js` are upstream files; `Dock.qml` and `DockWindow.qml` adapt the service and Apps button. See the [shell plugin manual](https://omarchy.org/manual/shell-plugins/) and [MIT license](LICENSE).
