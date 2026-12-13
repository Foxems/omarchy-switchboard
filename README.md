<p align="center">
  <img src="assets/hero.webp" width="100%" alt="Switchboard — Omarchy Plugins No. 01 by Foxems">
</p>

<p align="center">
  <b>One Apps button. The same pins as your dock.</b><br>
  Open an app, work out a price or end your session without leaving the keyboard.
</p>

<p align="center">
  <a href="#install">Install</a> · <a href="#controls">Controls</a> · <a href="#restore">Restore</a> · <a href="#inside">Inside</a>
</p>

<p align="center">
  <a href="assets/pinned.webp"><img src="assets/pinned.webp" width="48%" alt="Pinned apps, Settings, Themes, Plugins, home folder and Power"></a>
  <a href="assets/search.webp"><img src="assets/search.webp" width="48%" alt="Search results for te with a pin beside each pinned app"></a><br>
  <sub>Pinned apps · Search results — offscreen renders with a sample app list</sub>
</p>

## Install

Switchboard targets **Omarchy 4.6.1** with the built-in dock enabled. If you already use a replacement dock, switch back to the original first. This private repository requires GitHub access and a working SSH key.

```sh
omarchy plugin add git@github.com:Foxems/omarchy-switchboard.git --enable
```

Click **Apps** on the dock or run `omarchy-shell omarchy.dock apps`. The regular Omarchy menu keeps its own shortcut. Switchboard follows the shell's colors, type and spacing, with English and Czech labels.

## Controls

| To… | Use |
| --- | --- |
| Browse every app | **All apps**. With no visible pins, this is the starting view. |
| Launch an app | Type to search, move with the arrows, then press **Enter**. |
| Change the dock pins | Right-click an app or press **Ctrl + P** on the selected result. |
| Copy a calculation | Type `(48 + 12) * 1.21` and press **Enter** to copy `72.6`. |
| Return to the previous view | **Esc** clears a search, backs out or closes the menu. |
| Open your home folder | Click your username. **Tab** moves between controls. |
| Explore Omarchy | **Settings** opens Setup. [Themes](https://themes.omarchy.org/) and [Plugins](https://plugins.omarchy.org/) open in your browser. |

<p align="center">
  <a href="assets/calculator.webp"><img src="assets/calculator.webp" width="48%" alt="A live calculation with Copy result"></a>
  <a href="assets/power.webp"><img src="assets/power.webp" width="48%" alt="Lock, Log out, Restart and Shut down controls"></a><br>
  <sub>Calculator · Power — offscreen renders</sub>
</p>

**Calculator.** Use `+`, `-`, `*`, `/`, parentheses and percentages. `240 * 15%` gives `36`. A comma or a dot works as the decimal separator. Start with `=` to force calculator mode. The parser accepts arithmetic only, uses floating-point numbers and copies a plain decimal point via `wl-copy`.

**Power.** Lock acts immediately. Log out, Restart and Shut down ask for confirmation before handing off to `omarchy-system`. Press **Esc** to cancel.

<p align="center"><img src="assets/divider.svg" width="100%" alt=""></p>

## Restore

Disable Switchboard to bring back the original Apps grid:

```sh
omarchy plugin disable foxems.switchboard
```

Run `omarchy plugin enable foxems.switchboard` to switch back, or `omarchy plugin remove foxems.switchboard` to uninstall. Omarchy also restores the original when removing an active clone. Use the plugin commands rather than deleting the directory by hand. Changes you deliberately made to shared dock pins persist.

## Inside

Omarchy 4.6.1 bundles its Apps grid with the dock. Switchboard uses `clonedFrom: omarchy.dock` so Omarchy swaps the **whole dock service** rather than stacking two docks or patching system files. The Apps button and the dock IPC command both toggle the same on-demand menu.

The menu uses the shell's app library and a virtualized grid. Closing it unloads the menu. There is no calculator daemon, polling loop, usage history or background network access. The dock still runs its normal window tracking and watches the dock configuration for changes.

**Differences from stock:** right-click pinning replaces drag-to-pin, and the menu omits package versions and uninstall actions. The third-party app API doesn't expose per-app dock click modes, so the dock uses standard window focus behavior.

**Verification:** manifest validation, both QML entry points compiled, registry enable/disable with an in-memory config, and offscreen menu renders. Live desktop integration and resource usage have not been tested. To check a checkout:

```sh
omarchy plugin validate .
node --test calculator.test.cjs
```

Based on the [Omarchy dock](https://github.com/omacom/omarchy/tree/quattro/shell/plugins/dock) from the 4.6.1 package. `DockWindow.qml`, `DockMovePreview.qml` and `DockModel.js` are upstream files; `Dock.qml` adapts the service. See the [shell plugin manual](https://omarchy.org/manual/shell-plugins/) and [MIT license](LICENSE).
