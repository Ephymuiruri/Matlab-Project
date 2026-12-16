# Slide Guide: G14_SCS3301_Project_Slides.pptx (26 slides)

## 1. Who presents what

The project lead opens, then the group follows the order on the title slide. Each person gets
**one continuous block** so there are few handovers, and the lead closes with the demo, tests and conclusion.

| # | Presenter | Slides | Topic | Time |
|---|---|---|---|---|
| 1 | **Ian Mark** (Project lead, P5) | **1–5** | Title, background, problem & scope, objectives, Part I | ~3 min |
| 2 | **Misati Gesio** (P1 Heart & valve) | **6–8** | Scene layout, objects table, heart mesh | ~3 min |
| 3 | **Wachira Ephy** (P2 Vessels & lungs) | **9–11** | Thorax/lungs/vessels, 4×4 matrix library, worked matrix proof | ~3 min |
| 4 | **Eugene Job** (P3 Matrices & lights) | **12–16** | Hierarchy, valve states, Part II, cameras & lights, projection | ~3.5 min |
| 5 | **Recha Shammah** (P4 ECG & UI) | **17–21** | Beat clock, irregular rhythm, blood flow, ECG results, controls | ~3.5 min |
| 6 | **Ian Mark** (closes) | **22–26** | Code, live demo, tests, Gantt & limitations, team & questions | ~4 min |

**Handover line:** end with *"…and now [name] will explain [next topic]."*

**Questions go to the code owner, not the slide presenter:**

| Topic of the question | Answers | Code |
|---|---|---|
| Heart mesh, heart deformation, valve, hierarchy | Misati | `build_heart.m`, `heart_update.m`, `makeHeart.m` |
| Vessels, blood flow, lungs, digestive, background | **Ephy** | `makeVessel.m`, `run_project.m:417–496`, `build_lungs.m`, `build_digestive.m` |
| Matrices, cameras, lights, projection | Eugene | `mat_*.m`, `applyMatrix.m`, `run_project.m:87–103, 378–414` |
| ECG, slider, keys, panels | Recha | `ecgWave.m`, `run_project.m:109–150, 245–316` |
| Beat clock, early/skip, integration, demo | Ian | `run_project.m:152–243` |

---

## 2. Fix before presenting (the slides don't match the code)

The lecturer said the work you show **must match** the final submission. I checked every number
against the code. These don't match:

| Slide | Says | Code actually does | Fix |
|---|---|---|---|
| 12 and 18 (figures), report | **51** vessels / "51 blood cells" | **60** vessels (I ran `makeVessel` in MATLAB: 60 routes, 24 of them arteries) | Change to 60, or say "about 60" |
| 8 | `heart_normals.m` removes shading seams | `heart_normals.m` is **never called** | Delete that bullet, or say it was used in the earlier primitive heart |
| 15 | "Eased **0.4 s** zoom", "**Three** camera views" | `camMoveTime = 0.8` s; there are **6** presets + the `z` close-up | Change to 0.8 s and "6 presets + close-up (table shows 3)" |
| 3 | "Live cut-away view" is **out of scope** | `v` key **is** a see-through (cut-away) heart | Remove it from "out of scope" |
| 25 | Next step: "add live x-ray toggle key" | Already done (`v`) | Replace with another next step |
| 21 | Lists keys 1–4, e, s, c, p, z, b, l, m | Code also has **g, v, f, o, i, n** | Add them |
| — | Digestive system, blood-flow view (`f`), background counters and facts are **not described** on any slide, but they appear in the slide 6 screenshot | | One line on slide 9 or 25: "Extras added after the report: digestive system with peristalsis, blood-flow view, live counters" |
| — | **No credits slide.** STL models (skeleton, lungs, digestive) and AI assistance are not acknowledged | | Add a "References & Acknowledgements" slide before slide 26 |

Everything else checks out. I verified: heart scale 0.143 (= 0.075·4.2/2.2), close-up camera position
(0.40, −1.39, 0.88), leaflet proof result (0, −0.0729, 0.0646), transit times 7.4 s and 2.8 s,
cardiac output 4.5 → 11.6 L/min, breathing 12 → 27/min, skip R–R ≈ 1.85 s.

---

## 3. Slide by slide

Each slide has: **Means** (plain English), **Say** (a script you can read), **If asked** (likely question).

### Ian Mark: slides 1–5

**Slide 1: Title.**
*Say:* "We are Group 14. Our project is Option 4A, a beating heart and circulation in 3-D MATLAB, with
an irregular-rhythm mode and a live ECG."

**Slide 2: Background & relevance, "5 L/min".**
*Means:* the heart pumps about 5 litres a minute. Showing the contraction, the blood flow and the ECG **at the same time**
makes cause and effect visible.
*Say:* "When the rate changes or a beat comes early, you see it in the heart, the blood and the ECG at the same moment."

**Slide 3: Problem & scope.**
*Means:* goal = beating heart in a skeleton, driven by **one shared beat clock**, base MATLAB only, no toolboxes.
Out of scope: real fluid physics and a diagnostic-grade ECG.
*If asked "Did you use external material?":* yes, STL meshes (credited) and AI assistance (acknowledged). No toolboxes.

**Slide 4: Five objectives.** These map to the brief's requirements:
R1 objects from primitives · R2 our own 4×4 matrices · R3 three-level hierarchy with a non-origin pivot · shared beat clock ·
irregular rhythm (early beat shortens the R–R interval, skip leaves a flat gap).
*Say:* "R–R interval means the time between two R spikes on the ECG, so it's the time between beats."

**Slide 5: Part I divider.** *Say:* "First, how the 3-D scene is built." → hand over to Misati.

### Misati Gesio: slides 6–8

**Slide 6: Figure 1, scene & UI layout.**
*Means:* coordinate system **+X = patient's left, +Y = back, +Z = up** (the body faces −Y). The skeleton is scaled to 4.2 units tall
and centred at the origin. The heart is placed with **A = T(c)·S(0.143)·T(−m)**: move the heart's centre m to the origin,
shrink it to 0.143, move it to chest position c. Two axes: the 3-D scene and a 300-sample ECG plot.
*Code:* `heartAssemblyMatrix`, `run_project.m:498`.
*If asked "Why T(−m) first?":* scaling happens about the origin, so the heart's centre must be at the origin first or it would slide away.

**Slide 7: Table 2, scene objects (R1).**
*Means:* what each object is made from. Heart = STL `patch`; vessels = `heart_tube` + `surf`; blood cells = `sphere(4)`;
valve = tube ring + 3 `patch` sectors of 120°; skeleton/lungs = STL patches; ECG = second axes + `line`.
*Say:* "The primitives (sphere, surf, patch, line) are used for the vessels, cells, valve and ECG. The organs are credited meshes."

**Slide 8: Heart & coronary mesh.**
*Means:* `heart.stl` reduced to 10,000 faces (`reducepatch`) so it can be deformed 20+ times a second; high specular (0.72)
makes it look wet and shiny compared with matte bone; coronary lines deform with the heart.
*Fix first:* the `heart_normals.m` bullet (see section 2).

### Wachira Ephy: slides 9–11 (YOU)

**Slide 9: Thorax, lungs & vascular tree.**
*Means:*
- Skeleton reduced to **30,000 faces**, see-through (`FaceAlpha 0.45`) so the heart is visible inside.
- Lungs **tilted −14°** (`mat_rotx`) because the ribcage leans back; otherwise the windpipe pokes out in front of the breastbone.
- **Breathing:** each lung scales about its **top inner corner**: `T(a)·S(s)·T(−a)` (`lungs_update.m:10`). So it grows
  outward and downward like a real lung pulled by the diaphragm. Rate = 12 + 0.15·(BPM−65), so 12/min at rest and 27/min at 165 BPM.
- **Vessels snap to bones:** `bboxBonePoint` picks a spot in the body's bounding box (e.g. 63% of the height) and snaps it
  to the nearest real skeleton vertex; a `pchip` spline then runs through those points.
*Say:* "Each lung is scaled about its own top corner, not the origin, using our T·S·T⁻¹ pattern. The vessels follow the
real bones because every waypoint is snapped to an actual skeleton vertex."
*If asked "Why pchip?":* it's smooth but doesn't overshoot between points, so a vessel won't bulge through a bone.
*If asked "Why does the airway not move?":* it's drawn under `L.body`, not under a lung's transform.

**Slide 10: Custom 4×4 matrix library (R2).**
*Means:* five builders (`mat_translate`, `mat_scale`, `mat_rotx/y/z`) plus `applyMatrix`, which multiplies all vertices at
once as a 4×n matrix. `makehgtform` is never used.
*16-band deformation* (Misati's code, `heart_update.m:87–113`): the ventricle is cut into 16 height slices. Weight w = 0 at the base (where
the vessels attach, so they don't tear off) up to w = 1 at the apex. Each band gets `T·Rz(φ)·S(q,q,zs)·T⁻¹`, with
13% squeeze, 7% shortening and 8° twist at full weight.
*Say:* "The 4th coordinate, the 1, is what lets translation be a matrix multiplication, so any chain of moves becomes one matrix."

**Slide 11: Worked proof.**
*Means:* a check that the valve leaflet really rotates about its **hinge**, not the origin.
- hinge h = (0, −0.0575, 0.12), rim point v = (0, −0.115, 0.12)
- M = T(h)·Rx(1.3)·T(−h) (1.3 rad = 75°)
- Step 1: `v − h = (0, −0.0575, 0)`
- Step 2, rotate about x: y' = cos(1.3)·(−0.0575) = **−0.0154**, z' = sin(1.3)·(−0.0575) = **−0.0554**
- Step 3, add h back: **(0, −0.0729, 0.0646)** ✓
- The distance from hinge to point is 0.0575 before and after, so it's a pure rotation about h.
*Say:* "If we'd rotated about the origin, the distance to the hinge would change. It stays 0.0575, so the pivot is the hinge."
*If asked to redo it on the board:* practise steps 1–3 above tonight (cos 1.3 ≈ 0.2675, sin 1.3 ≈ 0.9636).
→ hand over to Eugene.

### Eugene Job: slides 12–16

**Slide 12: Figure 2A, hierarchy (R3).**
*Means:* Level 1 `H.heart` (heart, vessels, blood cells) → Level 2 `H.tilt` (heart muscle) and `H.aorta` (valve ring and root, swells by
`S(1+0.08p, 1+0.08p, 1)`, only in x and y) → Level 3 `H.valve(1..3)`, each leaflet `T(h)·Rz(a)·Rx(θ)·Rz(−a)·T(−h)`.
*Say:* "A child inherits every matrix above it. The leaflet only knows how to open; it beats and swells because its parents do."
*If asked "Why Rz(a) and Rz(−a)?":* each leaflet sits at a different angle (0°, 120°, 240°). Rz(−a) turns its hinge line onto the
x-axis, Rx opens it, Rz(a) turns it back.

**Slide 13: Figure 2B, valve states.**
*Means:* θ = 1.3 · s²(3−2s), the *smoothstep* curve, so the valve opens and closes smoothly, not with a jerk. Closed at p = 0, 75° open at p = 1.
Seen with the `v` see-through key.

**Slide 14: Part II divider.**

**Slide 15: Table 3, cameras & four lights (R4, R5).**
*Means:* `campos` = where the eye is, `camtarget` = where it looks, `camva` = view angle (zoom). The light rig is a warm key light from above, a cool fill light
from the left, a rim light from behind, plus a headlight that follows the camera. `lighting gouraud` blends shading smoothly across faces.
*Fix first:* 0.4 s → 0.8 s; mention 6 presets (section 2).
*If asked "How does the camera move smoothly?":* `blendCam` (`run_project.m:399`) eases with t²(3−2t) and blends the
*direction* to the camera, so it swings around the body instead of passing through it.

**Slide 16: Figure 3, perspective vs orthographic.**
*Means:* `p` → `camproj`. Perspective: far = smaller. Orthographic: no shrinking with distance. From far away (8.2 units, 31°) they look almost
the same; in the close-up the difference is obvious. Scroll wheel: narrows `camva` in perspective, moves the camera in orthographic.
→ hand over to Recha.

### Recha Shammah: slides 17–21

**Slide 17: Shared beat clock & pulses.**
1. `dt = min(toc, 0.1)`: real time since the last frame, capped so a freeze doesn't cause a jump.
2. `T_b = τ · max(1, BPM/90)`: above 90 BPM the beat shape is compressed so it fits in the shorter interval.
3. Atrial pulse peaks at 0.05 s (P wave); ventricular pulse at 0.19 s (R wave). Both are Gaussian bumps `exp(−((t−c)/w)²)`.
4. The ECG is a sum of five Gaussians (P, Q, R, S, T) with its R peak at the same 0.19 s, so the spike and the squeeze line up.

**Slide 18: Figure 4, flowchart.** Read it top to bottom:
- `e` (early beat) → τ = 0 now → premature beat.
- When τ ≥ due·interval: normally a beat (τ = 0). With `s` (skip), due becomes 2 → wait one more interval → one flat beat.
- Then pulses → heart, lungs, cells → ECG → `drawnow`.
*Say:* "Everything reads the same τ, so the heart, the blood and the ECG can never drift apart."

**Slide 19: Vessel blood flow.** (Ephy's code: hand detailed questions to Ephy)
*Formula:* `u ← mod(u + dt·(BPM/60)·0.18·(0.6 + p), 1)`. u is the cell's position along the vessel, from 0 to 1. `mod` wraps it back to the start.
0.6 = steady drift; + p = extra push on every beat. Higher BPM → faster.
Transit time 7.4 s at 65 BPM → 2.8 s at 165 BPM.
Arc-length splines mean u is spaced by distance, so cells don't speed up on bends.

**Slide 20: Figure 5, early and skipped beats on the ECG (at 65 BPM).**
Normal R–R = 60/65 ≈ **0.92 s (≈1.0)**. Early beat → **0.6 s** (whenever you pressed `e`). Skipped → **≈1.9 s** (two intervals).
*Say:* "This proves the challenge mode: the R–R interval shortens on `e` and doubles on `s`."

**Slide 21: Table 4, UI controls (R7).**
Slider 40–180 BPM, keys 1–4 = 65/75/125/165. `e`/`s` = rhythm. `c`/`p`/`z` = camera, projection, close-up.
`b`/`l` = bone and lung transparency, `m` = pan mode.
*Means:* keys go to `onKey` (`WindowKeyPressFcn`), which only **sets a flag**. The main loop acts on it the next frame.
*Fix first:* add g, v, f, o, i, n.
→ hand back to Ian.

### Ian Mark: slides 22–26

**Slide 22: Code snippets (R8).** `run_project.m` is the single entry point. Base MATLAB only. Snippet 1 = beat clock
(`run_project.m:170–188`), snippet 2 = leaflet hinge (`heart_update.m:69–75`).

**Slide 23: Live demo (R6).** Follow the 5 steps: rest 65 BPM → `z` close-up → `4` sprint (output 4.5 → 11.6 L/min =
BPM × 70 mL) → `e` and `s` → `p`, `c`, `b`, `l`. **Click the figure first** so it gets the key presses.

**Slide 24: Tests.** Cameras, projection and the hinge radius verified; at 165 BPM breathing goes 12 → 27/min and output
4.5 → 11.6 L/min; 20 rapid key presses at 180 BPM gave no errors.

**Slide 25: Gantt & limitations.**
*Means:* only 2.3–2.9 frames per second on an integrated GPU (68,000 see-through faces). **Why "0.3× real time":** dt is capped
at 0.1 s, but at about 2.5 fps a frame really takes about 0.4 s, so the simulation advances only 0.1 s per 0.4 s, which is about 0.25–0.3× speed.
*Fix first:* the x-ray "next step" is already done.

**Slide 26: Team & questions.** Read the five roles. Invite questions. Then let the code owner answer (table in section 1).

---

## 4. Ephy: your 3-minute script (slides 9–11)

> **(9)** "Thank you, Misati. I worked on the vessels and the lungs. The skeleton is see-through so you can see inside.
> The lungs are tilted back 14 degrees to sit inside the ribcage, and they breathe by scaling each lung about its own top
> inner corner. That's translate, scale, translate back, so they grow outward and down like real lungs. Breathing speeds up
> with the heart rate, from 12 to 27 breaths a minute.
> The vessels follow the real skeleton: each waypoint is snapped to the nearest bone vertex, and a smooth pchip spline
> runs through them. The tube is built around that curve with a frame that doesn't twist.
>
> **(10)** All of this uses our own 4×4 matrices. The extra 1 in each point lets translation be a multiplication too,
> so a chain of moves becomes one matrix. applyMatrix moves every vertex with a single multiplication. We never use
> makehgtform. The heart's ventricle is cut into 16 bands. The base stays still so the vessels stay attached; the apex
> squeezes 13%, shortens 7% and twists 8 degrees.
>
> **(11)** Here's a check that our pivot works. We take a rim point of the valve leaflet, move the hinge to the origin,
> rotate 75 degrees about x, and move back. We get (0, −0.073, 0.065), the same as MATLAB's own result, and the
> distance to the hinge stays 0.0575, so it really rotated about the hinge. Now Eugene will show how this fits into the hierarchy."

Practise it out loud twice. It doesn't need to be word for word.
