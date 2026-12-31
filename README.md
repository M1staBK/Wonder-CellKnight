# Wonder CellKnight — starter prototype

A Godot 4.3 side-scrolling 2.5D action-platformer foundation.

## Current playable prototype
- Classic side-scrolling camera that follows the player horizontally.
- Left/right movement, jumping, melee attack and dodge.
- Mobile on-screen controls.
- A first boss with two behaviour phases and a health bar.
- Colourful layered landscape and raised platforms.
- Android export preset and GitHub Actions workflow intended to publish an APK on every push to `main`.

## Hunyuan3D 2.1 asset pipeline
Hunyuan3D 2.1 is a model-generation tool, not a runtime game engine or an asset pack. Generate original `.glb`/`.gltf` characters, bosses and props using the model on a suitable host machine, then import the exported models into `assets/models/`. The first prototype uses original procedural 2D placeholder art so it runs without downloading large models. For the final 2.5D look, render the generated 3D models into sprite sheets/animations or use lightweight 3D scenes with the camera locked to the side.

Model repository: https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1

## Android build note
The workflow uses the Godot CI image and exports an arm64 debug APK. GitHub Actions must be able to access Android export templates and SDK tools provided by that image. If the workflow fails because the image's Android templates are missing or incompatible, the workflow log will identify that dependency; update the CI image/toolchain together. This starter does not include a signing keystore. For public GitHub Releases, the debug APK is installable after Android allows installation from the download source; a signed release build should be configured later using GitHub Secrets.

## Controls
Keyboard:
- A / D or Left / Right: move
- Space: jump
- J: attack
- K: dodge
- R: restart

Mobile:
- On-screen left/right, jump, hit and dodge buttons.

## Local run
Open `project.godot` in Godot 4.3 or later and press Play.
