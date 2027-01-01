# Technical Foundation

## Current baseline

- Engine: Godot 4, stable release (the exact editor version will be pinned after the first successful import/build).
- Renderer: Mobile.
- Primary language: GDScript.
- Native extensions: C++/GDExtension only if profiling later proves a specific system needs it.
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

## Deliberately not configured yet

Android export templates, SDK/Java paths, signing credentials, and CI build workflows are not included yet. They depend on the chosen free build environment and must not contain machine-specific or secret values. No paid service is assumed.
