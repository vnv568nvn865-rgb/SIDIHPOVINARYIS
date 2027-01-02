# Technical Foundation

## Current baseline

- Engine: Godot 4.8 Stable.
- Renderer: Mobile.
- Primary language: GDScript.
- Native extensions: C++/GDExtension only if profiling later proves a specific system needs it.
- Core game lifecycle: `scripts/game_manager.gd` is an autoload responsible for play/pause/death/completion state and persistent unlocked-level progress.
- Level lifecycle entry point: `scripts/level_manager.gd` starts the current level and exposes death, completion, retry, and next-level routing. `scripts/lifecycle_ui.gd` supplies pause, game-over, and completion overlays. The current prototype goal is an Area3D trigger; falling below the configured death height reports a death.
- Initial target: Android, landscape orientation.
- Main viewport target: 1920 x 1080; this is a design reference, not a promise to render every device at native 1080p.

## Rendering principles

1. Prefer baked lighting and precomputed data for static environment elements whenever the visual result and memory budget permit.
2. Keep real-time lights, shadow casters, and dynamic effects limited to elements that genuinely need to move or change.
3. Pursue the requested visual direction: glow/bloom, light atmosphere, fog, particles, reflections, and carefully tuned shadows.
4. A larger install size is acceptable when it reduces repeated runtime work, but texture/lightmap memory, loading time, storage bandwidth, and GPU cost must still be profiled.
5. Measure CPU, GPU, memory, thermal behavior, and frame pacing on real Android devices before setting final quality targets.

## Project structure

- `scenes/`: Godot scenes.
- `scripts/`: gameplay and supporting GDScript.
- `assets/models/`: 3D models.
- `assets/materials/`: materials and shaders.
- `assets/textures/`: textures and baked lighting resources.
- `assets/audio/`: audio resources.
- `docs/`: technical decisions and development notes.

## Current implementation boundary

- The lifecycle unit now includes pause/resume, fall-death detection, retry, a goal trigger, level completion, next-level progression, and persistent unlock saving (capped at 15). The current prototype reloads the same test scene for each level; distinct stage scenes and level-specific layouts will be added with the stage system.
- Player health and damage: 100 default health, healing, defeat handling, a health HUD, and a brief red damage flash. Discrete enemy/spark hits trigger three seconds of post-hit protection, shown by a pulsing blue frame around the health bar. A separate ten-second shield blocks enemy and hazard damage and protects against the carnivorous plant and sparks. The shield pickup is reusable through `scripts/shield_pickup.gd`.
- Enemy framework: `scripts/enemy_controller.gd` is attached to an `Area3D` with a `CollisionShape3D`. It supports one-way wasp routes, back-and-forth crab routes, configurable fish routes, and a stationary lethal Venus flytrap. Route points are world-space `PackedVector3Array` positions. `scripts/enemy_spawn_trigger.gd` activates a hidden enemy at a selected saved route point when the player reaches a placed trigger. Wasp/crab/fish contact deals 20% of maximum health per accepted hit; the three-second post-hit protection prevents repeated hits during that window. Wasp and crab can be stomped while descending from above; fish has no stomp because jumping is unavailable in water. The plant kills immediately unless the ten-second shield is active. Enemies are non-blocking Areas and do not act as walls.
- Cherry combat: a touch-screen cherry button fires at the nearest visible, active enemy in front of the camera within the configured target range. `scripts/cherry_projectile.gd` homes toward that target; a hit kills the enemy. Fish can be killed by cherries, but there is no water-jump stomp mechanic.
- Water: `scripts/water_zone.gd` is attached to a non-blocking Area3D volume; entering it disables jumping until the player exits. `scenes/hazards/water_zone.tscn` is a reusable volume prefab.
- Reusable prefabs: `scenes/enemies/` contains wasp, crab, fish, and Venus flytrap starting scenes; `scenes/hazards/` contains fire-pool, spark-emitter, and water-zone scenes; `scenes/pickups/shield_pickup.tscn` provides the ten-second shield pickup. These are templates for later level construction and are not inserted into the current test room.
- Fire hazards: `scripts/fire_hazard.gd` supports periodic spark emitters and fire pools. Spark hits deal 20% of maximum health and are blocked by the shield; accepted spark hits trigger three seconds of post-hit protection. A fire pool with an escape route deals 20 damage each second while the player remains inside (continuous fire damage intentionally bypasses the three-second post-hit protection, while the shield still blocks it). A fire pool with no escape route causes immediate abyss-style death. Attach each hazard script to an `Area3D` with a suitable `CollisionShape3D`.
- `scripts/damage_source.gd` remains available as a reusable non-blocking Area3D damage source. Landing-impact damage values remain unconfigured.
- Android export and CI workflows are maintained separately in the repository.


## Campaign and stage content architecture

- `scripts/stage_catalog.gd` defines the 15-stage campaign: three introductory mixed forest stages, seven biome stages (desert, volcanic, freshwater, ocean, ice, rainforest, and crystal), two science-fiction stages, and three special stages.
- `scripts/stage_visual_catalog.gd` maps each stage to its lightweight environment prop cards, ground texture, palette, lighting, and optional grass/root layers. `scripts/forest_stage_visuals.gd` builds the selected theme using instanced crossed texture cards and a low-density ground mesh.
- `scripts/stage_content_director.gd` enables only the hazard families intended for the selected stage. The current stage scene remains the shared mechanics prototype; distinct production obstacle layouts and final art passes are still under construction.
- Main campaign progress (stages 1–12), completed-stage records, and campaign start time are saved locally. Stages 13–15 unlock by completing all first 12 stages within 48 hours or by spending 30 emeralds.
- CI includes a stage-catalog smoke check that loads every referenced stage prop and ground/roof/grass texture before Android export.


## Shared prototype stage layouts

- `scripts/stage_layout_director.gd` provides deterministic per-level placements for the existing jump step, crouch beam, jump pad, crossing jump pad, and breakable wall. Level 1 retains the exact prototype placements; levels 2–15 receive authored variations on the existing safe floor sections.
- `scripts/game_root.gd` applies the stage hazard profile and layout profile before environment preparation and before play begins.
- `scripts/stage_layout_smoke.gd` instantiates the shared prototype and configures every level from 1 through 15. CI runs this after the asset-catalog check.
- This is the first structural pass for campaign variation, not a claim that the seven biome stages already have their final unique obstacle art or bespoke geometry. Those content passes remain part of the build roadmap.
