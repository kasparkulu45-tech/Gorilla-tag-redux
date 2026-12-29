# 🦍 Gorilla Tag Redux

An original VR movement game prototype inspired by arm-swing locomotion games, built with **Godot 4** for Meta Quest and Android.

> 🚧 **Early development:** A signed Android ARM64 APK now exports successfully in GitHub Actions. The game still needs installation and real Quest 3S testing; a successful APK export does not yet mean the VR gameplay is release-ready.

## 🎮 Game overview

Gorilla Tag Redux is being developed as an original movement game with:
- A test environment with ground and tree-like obstacles.
- A first-person desktop controller.
- An optional OpenXR headset camera and tracked controller rig.
- An in-game menu called **I Stupid Menu**.
- Original maps, sounds, visuals, and gameplay systems planned for later builds.

## 🕹️ Current desktop prototype controls

| Input | Action |
|---|---|
| W / A / S / D | Move |
| Mouse | Look around |
| Space | Jump |
| Shift | Sprint |
| Tab | Show / hide I Stupid Menu |
| Esc | Release mouse cursor |

Click the game window to capture the mouse again.

## 🥽 Early OpenXR work

The project now contains:
- OpenXR startup detection and initialization code.
- An `XROrigin3D` with an `XRCamera3D`.
- Left and right tracked controller nodes with simple hand markers.
- Tracked left and right controllers with experimental contact-based arm-push locomotion.
- Quest Android exports bundle the Godot OpenXR Vendors v4.3.1 plugin with Meta Quest loader support.

**Important:** OpenXR still needs to be configured and tested with a real headset/runtime. Arm-push locomotion is now an experimental prototype: tracked hand motion pushes the player when a hand overlaps world geometry. It still needs real Quest 3S testing and tuning. Climbing, comfort settings, VR menu interaction, and release-quality Quest validation are not finished. The current menu is a desktop-style CanvasLayer, not yet a wrist-mounted VR menu.

For the initial Quest setup, use Godot's **Compatibility** renderer, enable **XR > OpenXR** and **XR > Shaders** in Project Settings when preparing a headset build, and test with a connected OpenXR runtime. The project attempts OpenXR startup at launch and falls back to desktop mode when no headset runtime is available.

## 🧰 I Stupid Menu

The first menu prototype includes working test toggles:
- **Speed Boost**
- **Super Jump**
- **Ghost Mode**

The menu is opened and hidden with **Tab** on desktop. More categories, search, scrolling, wrist placement, and VR interaction will be added as development continues.

Planned categories:
- **Movement:** speed, jump, dash, and other movement experiments.
- **Player:** ghost effects, scale options, and player visuals.
- **Visuals:** visual effects and display options.
- **Soundboard:** sound effects and audio controls.
- **World:** experimental gravity, time, and teleport options.
- **Customization:** colors and appearance.
- **Utilities:** session and private-lobby helpers.

The long-term goal is a catalog of **1,500+ mod entries and variations**. This is a roadmap target, not a claim that all entries are currently implemented. Features will be added and tested in stages.

## 📱 Platform and technology

- **Engine:** Godot 4.x
- **Language:** GDScript
- **Desktop prototype:** Available
- **Android build:** ARM64 APK export verified in GitHub Actions
- **Headset target:** Meta Quest 3S (on-device validation pending)
- **Build format:** `gorillatagredux.apk`

## 🛠️ Getting started

1. Install Godot 4.x.
2. Open Godot and choose **Import**.
3. Select this repository folder (the folder containing `project.godot`).
4. Open the project and press **F6** or **F5** to run the test scene.

Clone the repository:

```bash
git clone https://github.com/kasparkulu45-tech/Gorilla-tag-redux.git
```

## 📦 Building for Meta Quest / Android

The Android ARM64 APK export is now working in GitHub Actions. The workflow installs Godot 4.4.1 Android templates, the Android SDK, and the Godot OpenXR Vendors plugin with Meta Quest support. Install the generated `gorillatagredux.apk` on a Quest 3S to begin device validation. OpenXR startup, arm-push movement, comfort, performance, and controller behavior still need to be tested and tuned on the headset before calling this a Quest-ready release.

## 🗺️ Development roadmap

- [x] Create the Godot project structure and main scene.
- [x] Add a first-person desktop movement test controller.
- [x] Create a simple test environment.
- [x] Add the first I Stupid Menu interface and three test toggles.
- [x] Add an initial OpenXR headset/controller rig scaffold.
- [ ] Configure and test OpenXR action bindings on Meta Quest 3S.
- [x] Add an experimental tracked-hand push locomotion prototype.\n- [ ] Tune and validate arm-swing locomotion and climbing on Quest 3S.
- [ ] Convert I Stupid Menu into a VR wrist menu.
- [ ] Add original maps, sounds, and customization.
- [x] Export the Android ARM64 APK successfully in GitHub Actions.
- [ ] Install and test the build on Meta Quest 3S.
- [ ] Expand the mod catalog in tested, data-driven batches.

## 📁 Project structure

```text
Gorilla-tag-redux/
├── README.md
├── project.godot
├── scenes/
│   └── main.tscn
├── scripts/
│   ├── main.gd
│   ├── player.gd
│   ├── menu.gd
│   └── xr_setup.gd
└── .gitignore
```

## ⚖️ Project note

Gorilla Tag Redux is an independent fan-inspired project. It is not an official Gorilla Tag product and is not affiliated with its creators. The project will use original code and assets; it will not include copied proprietary game assets or another developer's menu code.

---

**Status:** Android ARM64 APK export verified. Quest 3S installation, OpenXR runtime, locomotion tuning, and headset gameplay testing remain outstanding.
