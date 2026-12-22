<p align="center"><img src=".github/assets/shoulder-cam.png" alt="Shoulder Cam logo" width="160"></p>

<h1 align="center">Shoulder Cam</h1>

[![BuyMeACoffee](https://raw.githubusercontent.com/pachadotdev/buymeacoffee-badges/main/bmc-donate-yellow.svg)](https://buymeacoffee.com/f0rty_tw0)

<p align="center"><b>Over-the-shoulder action camera with separate on foot, combat and mounted setups, and nothing that slows your game down.</b></p>

<p align="center">
  <img src=".github/assets/camera-on-foot.jpg" alt="Shoulder Cam camera on foot" width="49%">
  <img src=".github/assets/camera-on-foot-2.jpg" alt="Shoulder Cam camera on foot, another angle" width="49%">
</p>

## Why players install it

- **The game's own action camera, tamed.** Shoulder offset, enemy and interact focus, dynamic pitch, all from the normal options window.
- **A camera for every situation.** On foot, Indoors, Combat and Mounted each get their own shoulder offset, focus, pitch and zoom distance. The camera switches by itself when you mount up, enter combat or step inside a building or cave.
- **Smooth moves.** The camera glides to each mode's zoom distance and slides over to the shoulder instead of snapping.
- **Remembers your zoom.** Scroll to a distance you like and that mode keeps it.
- **No nag popup.** The "experimental feature" warning stays away.
- **It stays out of the way.** No per-frame updates, no libraries. Timers run only while the camera is moving, plus a half-second wait when an NPC window closes.

## Settings

Options > AddOns > Shoulder Cam, or type `/shouldercam` (or `/shc`). `/shc toggle` and `/shc swap` turn the camera on or off and swap the shoulder, and work in macros. Each says in chat what it changed. Every change takes effect immediately. Hover any option to see what it does.

- **General** tab: turn the addon on or off, pause it on flight paths and vehicles, zoom speeds, max camera distance and shoulder offset.
- **Camera feel** tab: how strongly the camera turns toward your target and tilts, and how much it follows your character's head movement. It can also zoom in while you talk to an NPC (off by default).
- **On foot**, **Indoors**, **Combat** and **Mounted** tabs: each situation's own camera. The Indoors camera (off by default) keeps the camera close inside buildings and caves. Druid travel forms can count as mounted.

<p align="center">
  <img src=".github/assets/settings-main.png" alt="Shoulder Cam General tab" width="49%">
  <img src=".github/assets/settings-situations.png" alt="Shoulder Cam Combat tab" width="49%">
</p>

The **Defaults** button resets everything. Key bindings (Options > Keybindings > Shoulder Cam): **Toggle Shoulder Cam** and **Swap shoulder** (same as `/shc toggle` and `/shc swap`, without the chat line). The addon menu button on the minimap (Retail) opens the settings too.

A Shoulder Cam button on the minimap edge opens the settings with a left-click and turns the camera on or off with a right-click. A middle-click swaps the shoulder. Drag it to move it around the minimap. Untick **Show minimap button** on the General tab to hide it.

Using ActionCamPlus? Turn it off first: both addons change the same camera settings.

## Game versions

Retail, Classic Era, TBC, Wrath, Cata, Mists Classic and WoW: Forever. If a game version has no action camera, Shoulder Cam does nothing and says so on its settings page.

## Performance

- No per-frame updates: zoom uses the game's own camera movement, and the shoulder slide runs on a short timer that stops when it arrives.
- Mount, combat and NPC window events are listened to only while the matching option is turned on.
- Switching modes changes only the camera settings that actually differ.
- Each settings tab is built the first time you open it.

## License

MIT
