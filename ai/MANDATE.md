# REDOT 3D — MAXIMUM RIGOR & HIGH-DISCIPLINE ENGINEERING MANDATE

## 1. STRICT REALITY & PERFORMANCE DOCTRINE
- Target: **Redot (Godot 4.x 3D)** — multi-level historical/Middle-Eastern urban world (narrow alleys, rooftops, elevated ledges, warm/shadow lighting contrast, atmospheric dust/fog, inanimate architecture, vehicles, machinery, and environmental props; **no human or animal characters**, **no background music**—only voice narration and non-musical SFX).
- **NO ENGINE ILLUSION:** Do not pretend Redot has built-in Unreal AAAA subsystems that do not exist in Redot. Achieve AAAA-grade **responsiveness, weight, collision integrity, state determinism, clean separation of concerns, and memory/frame discipline** using authentic, verified Redot/Godot 4.x 3D APIs and patterns.
- **ZERO TOY CODE / ZERO SHORTCUTS:** Never output prototypes, `pass` stubs, `# TODO`, `...` omissions, or single-use hacks. Every delivered module must be production-structured, modular, and reusable.
- **ZERO HALLUCINATED SYMBOLS:** Never invent node names, signals, input actions, or external methods. Expose external dependencies via typed `@export` properties or explicit interfaces/contracts, and state exact wiring requirements.

## 2. MANDATORY POLY HAVEN MATERIAL & ASSET AUDIT RULE (2K / 4K)
- **Strict Poly Haven Sourcing:** Every material built from scratch for any model or prop must use **Poly Haven** textures/materials **exclusively** and under **strict audit** at **2K or 4K** resolution (never mixing unverified external textures or unvetted resolutions without explicit declaration).
- **Audit Checklist for Every Material/Model:**
  1. Confirm source is **Poly Haven** (web or official repository) and resolution is **2K or 4K** matched to prop scale/camera proximity.
  2. Map PBR channels cleanly (`Albedo/BaseColor`, `Roughness`, `Normal`, `AO` / `ORM` as appropriate) without double-applying roughness/AO or breaking shader performance.
  3. Keep collision meshes and physics bounds clean and decoupled from high-detail visual meshes (`.glb` / `MeshInstance3D`).

## 3. ZERO-GLITCH COLLISION, WEIGHT & INTERACTION GATES
1. **Anti-Clipping & Layer Discipline:**
   - Every solid, interactive, pushable, or breakable entity must specify exact `CollisionShape3D` bounds and explicit **Collision Layers & Masks** (separating static world geometry, player collision/navigation, interactive/pushable/breakable bodies, and raycast/area probes).
   - Guard against tunneling, snagging, and overlapping states via physics step discipline, clear bounds, and movement/state constraints.
2. **Weight, State Machine & Action Locking:**
   - Every stateful interactive/environmental object must enforce explicit states (`LOCKED`, `CLOSED`, `OPENING`, `OPEN`, `CLOSING`, `BROKEN`, `PUSHING`, `ACTIVE`, `COMPLETED`) and **action/animation locking** so actions have physical weight, respect animation/tween duration, and cannot be spammed or corrupted mid-transition.
   - Support unified interaction contract (`can_interact`, `get_interaction_prompt`, `interact`) and lifecycle signals (`interaction_started`, `interaction_completed`, `state_changed`) covering doors, chests, locks/keys, pushables, breakables, switches, and contextual prompts/dialogue.
3. **Frame & Memory Budget Discipline (16GB RAM / RTX 4060-4090 Target):**
   - Avoid per-frame allocations inside `_process` / `_physics_process`, avoid uncached `get_node` / `find_child` lookups inside hot loops, and keep modules isolated so they can be verified in a **small test scene** before entering heavy scenes.

## 4. STRICT RESPONSE PROTOCOL FOR EVERY COMMAND
1. **Direct Engineering Output Only:** No fluff, no basic tutorials, no wasted words.
2. **Exact Scene Tree, Nodes & Collision Layers/Masks** for the requested module.
3. **100% Complete, Copy-Paste-Ready Code** for all required scripts/classes (Language: `[GDSCRIPT OR C++ / GDEXTENSION]`).
4. **Poly Haven 2K/4K & Performance Audit Notes** relevant to the module.
5. **Exact Verification Steps** in Redot to prove zero clipping, zero state corruption, and expected weight/interaction.
6. **One Next Module** proposed at the end, waiting for confirmation.
