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
- Player health and a reusable damage interface are implemented: 100 default health, damage cooldown, healing, defeat handling, a health HUD, and a brief red damage flash. A reusable non-blocking Area3D damage source is available for monsters and hazards. Landing-impact damage values and monster-specific attack patterns remain configurable gameplay decisions and are not arbitrarily enabled in the test room.
- Android export and CI workflows are maintained separately in the repository.
