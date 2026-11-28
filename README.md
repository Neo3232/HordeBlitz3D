# HordeBlitz3D — 3D Mobile Horde-Survival Roguelike (Godot 4.3+)

## Quick Start (Runs Immediately Out of the Box!)
1. Extract `HordeBlitz3D_Godot4.zip`.
2. Open **Godot 4.3+** → **Import** → select `HordeBlitz3D/project.godot`.
3. Press **F5** (Play). The game launches locked to **Portrait 9:16 (720×1280)** with the **"FIGHT ENEMY HORDES!"** splash screen, mouse/touch virtual joystick, auto-aiming Dual Blasters, Golden Spin Attack, Cyan Orbital Lasers, Boids swarming hordes, glowing green/blue XP cubes, level-up upgrade cards, and bouncing arcade damage popups.

## Swapping in the Downloaded Free 3D/Audio Assets (Zero Code Changes Needed)
Every script checks `ResourceLoader.exists(...)` at startup and automatically upgrades the built-in stylized meshes/audio when you drop the free packs into `assets/`:
1. **Hero**: Download [Quaternius Cyberpunk Game Kit](https://quaternius.com/packs/cyberpunkgamekit.html), copy the rigged hero `.glb` to `assets/models/hero/hero_cyberpunk.glb`. `player_controller.gd` automatically tints the armor yellow and binds `IDLE` / `RUN` / `HIT` / `DIE` animations.
2. **Dual Blasters (Zero Distortion)**: Download [Kenney Blaster Kit](https://kenney-assets.itch.io/blaster-kit), drop `blasterA.glb` into `assets/models/weapons/`. `weapon_bone_attacher.gd` automatically finds `Hand.R`/`Hand.L`, `handslot.r`/`handslot.l`, or `mixamorig:RightHand`/`LeftHand` on the `Skeleton3D` and mounts each gun via `BoneAttachment3D`.
3. **Enemies**: Drop [Quaternius Zombies](https://quaternius.com/packs/zombieapocalypsekit.html), [KayKit Skeletons](https://kaylousberg.itch.io/kaykit-skeletons), and [Quaternius Ultimate Monsters](https://quaternius.com/packs/ultimatemonsters.html) into `assets/models/enemies/`.
4. **Environment**: Drop rock/ruin `.glb` files from [Quaternius Ultimate Stylized Nature](https://quaternius.com/packs/ultimatestylizednature.html) or [Kenney Nature Kit GLB](https://eclair-assets.itch.io/nature-kit-glb-pack-329-free-cc0-3d-models) into `assets/models/environment/Rock_1.glb`.
5. **SFX & BGM**: Drop `.ogg` files from [Kenney Sci-Fi Sounds](https://godotengine.org/asset-library/asset/1834), [Kenney Impact Sounds](https://godotengine.org/asset-library/asset/1841), [Kenney Interface Sounds](https://godotengine.org/asset-library/asset/794), and [Juhani Junkala 4 Chiptunes](https://opengameart.org/content/4-chiptunes-adventure) into `assets/audio/sfx/` and `assets/audio/music/battle_loop.ogg`.
6. **Arcade Fonts**: Drop [Bangers](https://fonts.google.com/specimen/Bangers), [Luckiest Guy](https://fonts.google.com/specimen/Luckiest+Guy), and [Lilita One](https://fonts.google.com/specimen/Lilita+One) `.ttf` files into `assets/fonts/`.

## Mobile Performance Architecture (300+ Mobs at 60 FPS)
- **Object Pooling (`object_pooler.gd`)**: Pre-warms and recycles Enemies, Projectiles, XP Gems, VFX Bursts, and Damage Popups with O(1) stack operations.
- **Spatial Hash Grid + Boids (`horde_crowd_manager.gd`)**: Buckets active mobs into `2.2m` cells each frame and caps separation checks to 6 local neighbors, eliminating physics-body solver spikes and mob overlap.
- **Instanced Hit-Flash Shader (`enemy_hit_flash.gdshader`)**: Uses `instance uniform float flash_amount` so hundreds of enemies share a single material without per-instance shader duplication.
