# Study Guide: Beating Heart and Circulation (SCS3301, Project 4A)

You are **P2: Vessel and blood flow** in the report. Git also shows you committed most of the
final work: lungs, digestive system, background, blood-flow view and camera views. **Expect
questions on any of these, and especially on `makeVessel.m` and the blood flow.**

The lecturer said you may be asked to **explain or modify a transformation, camera position,
callback or algorithm**. Sections 2–5 cover those four areas. Section 7 has hands-on practice drills.

---

## 0. Do this first (integrity, 20 min)

The lecturer said: *"external code and AI assistance must be acknowledged."* Today:

- Every file still says `% Author(s): (add names)`. Fill in the real author of each file.
- The README and report have **no AI acknowledgement**. Add a short, honest statement, e.g.
  *"We used an AI assistant (Claude) to help write and debug parts of the code, mainly
  X, Y, Z. All members reviewed the code and can explain it."* Check your submission rules
  to see whether you can still update the submitted files. Either way, be ready to say it out loud.
- `digestive.stl` has no credit ("ADD AUTHOR, SOURCE AND LICENCE"). Find where it came from.
- The proposal said "no downloaded models for core objects", but the final version uses STL meshes
  (heart, skeleton, lungs, gut). Be ready to explain why: the primitive version looked too simple,
  so you switched to credited meshes, but the vessels, blood cells, valve, aortic root and ECG are
  still built from primitives and your own matrices.

If you're asked "did you use AI?", say yes and say what for. Then show that you understand the code.
That goes much better than denying it.

---

## 1. The 30-second pitch (memorise this)

> "It's a 3-D animation in base MATLAB of a beating heart inside a skeleton. One beat clock
> drives everything: the heart contracts, the valve opens, the arteries swell, blood cells surge
> through about 50 vessels, and an ECG trace draws P-QRS-T. The user changes the heart rate with
> a slider or keys 1–4, and can trigger an **early** (`e`) or **skipped** (`s`) beat, which is our
> irregular-rhythm challenge mode. All movement uses our own 4×4 matrices (`mat_translate`,
> `mat_scale`, `mat_rotx/y/z`), and the heart uses a three-level `hgtransform` hierarchy where
> the valve leaflets rotate about a hinge that isn't the origin. We also added breathing lungs,
> a digestive system with peristalsis, six camera views and a blood-flow view."

**How the program runs** (`run_project.m`):
1. Build the figure and axes (lines 37–45).
2. Load the skeleton, then build the heart, vessels, lungs, digestive system and background (47–62).
3. Create the blood cells, cameras, lights, ECG panel, slider and controls panel (65–150).
4. **Main loop** `while ishghandle(fig)` (155–243): read time → update beat clock → update
   heart, lungs, background, gut, blood → update ECG and text → `drawnow`.
5. Key presses go to `onKey` (245), which only **sets variables**. The loop reads them on the next frame.

---

## 2. Transformations (the most likely question)

### 2.1 Why 4×4 matrices?
A point `(x,y,z)` becomes the column `[x; y; z; 1]` (**homogeneous coordinates**). The extra 1
lets **translation be a matrix multiplication** like rotation and scaling are. Then any chain of
moves combines into **one** matrix by multiplying.

| File | Matrix |
|---|---|
| `mat_translate(tx,ty,tz)` | identity with `tx,ty,tz` in the last column |
| `mat_scale(sx,sy,sz)` | `sx,sy,sz` on the diagonal (one argument = uniform scale) |
| `mat_rotx(a)` | rotates y and z: `[1 0 0; 0 c -s; 0 s c]` |
| `mat_roty(a)` | rotates z and x: `[c 0 s; 0 1 0; -s 0 c]` (the sign looks "swapped" because the axis order is z→x) |
| `mat_rotz(a)` | rotates x and y: `[c -s 0; s c 0; 0 0 1]` |

Angles are in **radians** (`deg*pi/180`).

`applyMatrix(M,X,Y,Z)` (`applyMatrix.m`) stacks all vertices as columns of a 4×n matrix
`P = [X(:)'; Y(:)'; Z(:)'; ones]`, computes `Q = M*P` and reshapes back. **One multiplication
moves every vertex.**

### 2.2 Read matrix chains RIGHT to LEFT
`M = A*B*C` applied to a point means C is applied first, then B, then A.

### 2.3 The pivot trick: `T(p) · R or S · T(−p)`
Rotating or scaling always happens **about the origin**. To do it about a point `p`:
1. `T(−p)`: move `p` to the origin
2. rotate or scale
3. `T(p)`: move it back

**Where it's used (be able to point at these):**

| Where | Code | What it does |
|---|---|---|
| `run_project.m:498` `heartAssemblyMatrix` | `T(center)·S(scale)·T(−centroid)` | Moves the heart mesh's centre to the origin, shrinks it to body size, then places it in the chest |
| `heart_update.m:72` valve | `T(h)·Rz(az)·Rx(θ)·Rz(−az)·T(−h)` | **Non-origin pivot (R3).** Moves hinge `h` to the origin, turns the leaflet so its hinge line lies along x, opens it by θ about x, turns back, moves back |
| `lungs_update.m:10` | `T(a)·S(s)·T(−a)` | Each lung grows from its **top inner corner** `a`, so it widens outward and lengthens downward like real breathing |
| `heart_update.m:108` | `T(0,0,z)·Rz(φ)·S(q,q,zs)·T(0,0,−z)` | Each height band of the ventricle squeezes (q), shortens (zs) and twists (φ) about the pivot height |
| `build_lungs.m:67` | `T(target)·Rx(−14°)·S(scale)·T(−center)` | Fits the lung STL into the ribcage |
| `build_digestive.m:63` | `T(target)·S(scale)·T(−center)` | Fits the gut under the liver/diaphragm |

**Valve angle:** `θ = thetaMax · s²(3−2s)` with `s = pulse`, a *smoothstep* so the valve eases
open and shut. `thetaMax = 1.3 rad ≈ 75°` (`build_heart.m:57`).

### 2.4 Ready-made answers
- *"What happens if you swap the order?"* Matrix multiplication isn't commutative. `S·T` scales the
  translation too, and `T·S` doesn't. Example: scaling without the pivot trick would pull
  the lung toward the origin instead of growing it in place.
- *"Why not `makehgtform`?"* The brief requires our own matrices. `makehgtform` was only meant as a
  test oracle.

---

## 3. Hierarchy (`hgtransform`)

An `hgtransform` is an invisible group with a `'Matrix'` property. **Anything parented to it moves
by its matrix, and by every matrix above it.**

```
ax
└─ H.heart     level 1  matrix = heartAssemblyMatrix (+ optional contract)
   ├─ H.tilt   level 2  the heart mesh + coronary lines
   ├─ H.aorta  level 2  aortic root; scales by 1+0.08·pulse (swells on each beat)
   │  └─ H.valve(1..3)  level 3  each leaflet rotates about its own hinge
   ├─ all ~50 vessel tubes (makeVessel parents them to H.heart)
   └─ blood-flow markers (buildBloodFlow parents them to H.heart)
L.body → L.lung(1), L.lung(2)    (lungs: each lung scales on its own)
D.body → D.Patch                 (digestive)
```

**Key idea:** the valve's matrix only says "open by θ about my hinge". It still beats and swells
because its parents (`H.aorta`, `H.heart`) apply their matrices too. The final matrix is
`M_heart · M_aorta · M_valve`.

---

## 4. Camera, projection and lighting

- `campos` = where the eye is, `camtarget` = what it looks at, `camva` = view angle (zoom),
  `camup([0 0 1])` = z is up.
- **6 presets** at `run_project.m:90–95`, plus the heart close-up `closeCam` (line 96). The body faces −y,
  so a front view has a large negative y (e.g. `[0.8 -8.2 0.65]`).
- `c` → next preset, `z` → close-up, `o` → turntable orbit (`camorbit` around the z axis),
  mouse wheel → zoom (`onScroll`: changes `camva` in perspective, moves the camera in orthographic).
- **Smooth move** (`blendCam`, line 399): progress `t` 0→1 over 0.8 s, eased with `s = t²(3−2t)`.
  It blends the **direction** from target to camera, not the raw position, so the camera
  **swings around** the body instead of passing through it.
- `p` toggles `camproj(ax,'perspective')` and `'orthographic'`. In perspective, far things look
  smaller. In orthographic, parallel lines stay parallel and there's no depth shrink.
- **Lights:** three `infinite` lights (warm key, cool fill, back light) plus a `camlight headlight`
  that is re-attached every frame so it follows the camera. `lighting gouraud` shades smoothly across
  each face. Each object sets its own material (`AmbientStrength`, `DiffuseStrength`,
  `SpecularStrength`), so we never call `material`, which would overwrite them.
- `axis vis3d` and `daspect([1 1 1])` stop MATLAB from rescaling the axes when the camera moves.

---

## 5. Callbacks and the animation loop

### 5.1 Callbacks
- `figure(...,'WindowKeyPressFcn',@onKey,'WindowScrollWheelFcn',@onScroll)` (line 38).
- `onKey` is a **nested function** inside `run_project`, so it can read and change the loop's
  variables (`earlyFlag`, `camIdx`, `xray`, ...) directly.
- `onKey` uses `switch evt.Key`. Each `case` just sets a flag or changes visibility. **The callback
  never animates anything.** The main loop picks up the flag on the next frame.
- The slider isn't a callback. The loop reads `get(sld,'Value')` every frame.
- `setDragMode` uses the axes' `rotateInteraction` and `panInteraction` instead of `rotate3d` and `pan`,
  because those take over the keyboard and the keys would stop working.

### 5.2 The beat clock and irregular rhythm (lines 170–188)
```
interval = 60/bpm                 % seconds per beat
tSince  += dt                     % time since the last beat
early (e): tSince = 0             → a new beat starts NOW
normal  : when tSince >= due*interval → tSince = 0 (beat)
skip (s): at that moment due = due+1 → wait one more interval → a missed beat
```
- `dt` comes from `tic`/`toc`, the **real** time since the last frame, so speed doesn't depend on
  frame rate. It's capped at 0.1 s so a pause doesn't make things jump.
- `pulse = exp(−((beatTime−0.19)/0.05)²)` is a Gaussian bump that peaks 0.19 s into the beat, the
  same time as the ECG's R wave. `atrialPulse` peaks earlier (0.05 s, the P wave).
- `beatScale = max(1,bpm/90)` squeezes the beat shape at high heart rates so it fits in a shorter interval.

### 5.3 ECG (`ecgWave.m`)
The sum of 5 Gaussians: **P** (+0.12 at 0.05 s), **Q** (−0.10), **R** (+1.0 at 0.19 s), **S** (−0.25),
**T** (+0.30 at 0.38 s). The trace is a 300-sample buffer: each frame drops 3 old samples and
appends 3 new ones (line 222), so it scrolls.

Phase text: `atrialPulse ≥ 0.25` → Atrial Systole, `pulse ≥ 0.25` → Ventricular Systole,
otherwise Diastole. **Cardiac output = BPM × stroke volume (70 mL) / 1000** L/min.

---

## 6. YOUR part: vessels and blood flow (know this best)

### 6.1 `makeVessel.m`: building about 50 vessels around the skeleton
1. **Landmarks from the skeleton.** `bboxBonePoint` takes a fraction of the body's bounding box
   (e.g. 0.63 of the height, a little left of centre) and **snaps to the nearest real skeleton
   vertex** in that slice. So the vessels follow the actual bones: spine, clavicle, elbow, knee...
   `spinePoint` and `neckPoint` are shortcuts for it.
2. **Control points per vessel.** E.g. the aorta is `[heartTop; arch; spineThorax; spineMid; spineLow; pelvis]`.
   Points are listed **in the direction the blood flows**. Arteries go away from the heart, veins go toward it.
3. **`anteriorPath`** shifts veins a little toward −y (to the front) so they don't overlap their artery.
4. **`addVessel`** (line 296):
   - Smooth path: `interp1(chord, control, t, 'pchip')`, a shape-preserving spline spaced by
     distance along the path (chord length).
   - `localMap` converts world points into the **heart's local frame**. It's the *inverse* of
     `heartAssemblyMatrix`: `T(centroid)·S(1/scale)·T(−heartCenter)`. That's needed because the tube is
     parented to `H.heart`, whose matrix applies the assembly matrix again, so the vessel ends up
     back in the right world position **and moves with the heart**.
   - `heart_tube` wraps a tube around the path. Radius tapers from `radius(1)` to `radius(2)`.
   - Stores a **route** for blood: path `P`, position `u` (0→1 by length), radius, length,
     `Oxygenated = color(1) > color(3)` (red > blue), and `Pulsatile` (arteries and pulmonary arteries surge).
   - Arteries also store their offsets so `heart_update` can make them **swell** with each beat
     (`systemicPulse`, `heart_update.m:54`).
5. Colours: artery red `[0.86 0.12 0.14]`, vein blue `[0.16 0.38 0.85]`. Pulmonary **arteries** are
   blue (deoxygenated blood to the lungs). Pulmonary **veins** are red (oxygenated blood back).
   **This is a classic exam question.**

### 6.2 `heart_tube.m`: making a tube from a path
- Tangent at each point: central difference `P(i+1)−P(i−1)`, normalised.
- First normal: `cross(tangent, an axis)`.
- **Parallel transport:** at each next point, remove the part of the normal that lies along the new
  tangent (`nv − dot(nv,T)·T`) and normalise. That stops the tube from **twisting**. Binormal `B = T × N`.
- Circle at each point: `P + r·(N·cos θ + B·sin θ)` for θ from 0 to 2π. The result is X, Y, Z grids for `surf`.

### 6.3 Blood cells (two modes)
**Normal view** (`run_project.m:66–84`, `206–218`): one small `sphere(4)` per route. Each frame:
`flowPhase += dt·(bpm/60)·0.18·(0.6+pulse)`. Faster with BPM, with a push on each beat.
Position = `interp1(route.u, route.P, phase)`, then moved there with
`heartMatrix·mat_translate(pos)` and `applyMatrix`. **This is our own matrix moving each cell.**

**Flow view `f`** (`buildBloodFlow` line 417, `updateBloodFlow` line 474):
- About 1100 cells drawn as markers on one `line` object per vessel (fast).
- For each vessel point, a frame `T, N1, N2` (tangent + two perpendiculars).
- Each cell has a fixed spot in the cross-section `(A, B)` and slides along the centreline:
  `pos = P(u) + R(u)·(A·N1 + B·N2)`, so the vessel looks **full of moving blood**.
- Speed: `baseSpeed · (bpm/65) · surge · (0.45 + 0.55·sizeFactor)`
  - arteries: `surge = 0.40 + 5.5·pulse` → **jump forward on each beat, coast between**
  - veins: `surge = 0.85` → steady return
  - narrow vessels go slower (sizeFactor)
- Bright red = oxygen-rich, dark purple = oxygen-poor. The vessel walls turn see-through (`FaceAlpha 0.18`)
  and the skeleton hides.

---

## 7. Other modules (shorter)

- **Heart** (`build_heart.m`, `makeHeart.m`, `heart_update.m`, by Misati/grey): `heart.stl` is reduced
  with `reducepatch`, coloured per vertex (muscle, fat, grooves). `heart_update` splits vertices at
  `z = 0.25`: the upper ones (atria) squeeze on the P wave, the lower ones (ventricles) squeeze 13%, shorten 7%
  and twist 8° on the QRS, more toward the apex. Grouped in 16 height bands, each with its own matrix.
  `v` = see-through heart (`FaceAlpha 0.30`) so the valve inside shows.
- **Skeleton** (`loadSkeleton`, line 503): `stlread`, reduce to 30k faces, rotate upright if needed,
  scale to 4.2 units tall and centre with `S·T(−center)`.
- **Lungs** (`build_lungs.m`, `lungs_update.m`): three STLs, colours looked up from
  `lung_colors.csv` per vertex (MATLAB can't map image textures). Breathing:
  `breathLevel = 0.5 − 0.5·cos(2π·phase)` (smooth in and out). Breath rate = `12 + 0.15·(bpm−65)`,
  clamped to 10–30/min. The airway doesn't move.
- **Digestive** (`build_digestive.m`, `digestive_update.m`): one merged mesh. `organOf` labels
  each vertex as liver, stomach, pancreas, small or large intestine using **boxes and an ellipsoid fitted by
  position**, then colours it. Peristalsis: stomach and gut vertices are pushed out along their
  **surface normals** by `amp·(0.5+0.5·sin(2π(4u − 4·phase)))`, a wave that travels from stomach to rectum.
- **Background** (`build_background.m`, `background_update.m`): a full-window 2-D axes sent to the back with
  `uistack`. Counts a beat when `tSince` drops (it reset), and a breath when `breathPhase` wraps.
  The fact card fades in and out by blending text colour toward the background colour.
- **Unused file:** `heart_normals.m` isn't called anywhere. Say it was from the earlier
  primitive heart, or remove it.

---

## 8. Practice: modify live (DO THESE IN MATLAB)

For each: change it → `run_project` → see the effect → undo with `git checkout -- <file>`.

| # | Task | Edit |
|---|---|---|
| 1 | **Move a camera** | `run_project.m:93`: change `cams(4).pos = [-8.2 -0.4 0.7]` to `[8.2 -0.4 0.7]` → side view from the right. Press `c` three times. |
| 2 | **Add a 7th camera** (top view) | After line 95 add `cams(7).pos = [0 -0.5 9]; cams(7).tgt = [0 0 0]; cams(7).va = 30;`. `c` cycles to it automatically because the code uses `numel(cams)`. |
| 3 | **Change a transformation**: tilt the heart | `build_heart.m:58`: `H.tiltDeg = [20 0];` → the heart mesh leans 20° about the pivot (`heart_update.m:18`). |
| 4 | **Valve opens wider or narrower** | `build_heart.m:57`: `H.thetaMax = 0.6;` → press `z` and `v` to watch it. |
| 5 | **Lungs grow from their centre instead** | `build_lungs.m:89`: replace the anchor line with `L.anchor(k,:) = mean(V{k},1);` → lungs swell evenly in all directions. |
| 6 | **New key callback** | In `onKey` add `case 'r'`, then `set(sld,'Value',100);` → pressing r sets 100 bpm. Or `case 'x'`, then `autoOrbit = false; moveCamTo(cams(1));` for a "reset view" key. |
| 7 | **Algorithm: change blood speed** | `run_project.m:208`: change `0.18` to `0.36` → cells move twice as fast. In flow view, change `5.5` in `updateBloodFlow` (line 481) to `2` → a weaker surge. |
| 8 | **ECG shape** | `ecgWave.m:8`: change the R amplitude `1.00` to `0.6` → a smaller spike. |
| 9 | **Scale a single object with your matrices** | In `lungs_update.m`, change `s = 1 + b*L.expand;` to `s = 1 + b*3*L.expand;` → a deeper breath (it may poke through the ribs). |

If you can do 1, 3, 6 and 7 from memory, you've covered "transformation, camera position,
callback, algorithm".

---

## 9. Likely questions: quick answers

1. **Where is your hierarchy?** `build_heart.m`: `H.heart → H.aorta → H.valve(k)`; the valve's pivot is the hinge `H.hingeK(k,:)`, not the origin.
2. **Show a non-origin pivot.** `heart_update.m:72–74`.
3. **How does an early beat work?** `e` sets `earlyFlag`. The loop sets `tSince=0`, so pulse, valve, ECG R-wave and blood surge all restart now. A skipped beat sets `due+1`, so one interval stays flat.
4. **Why does everything stay in sync?** Everything is computed from the same `tSince` and `pulse` each frame.
5. **Why is the animation speed the same on slow and fast PCs?** It uses `dt` from `tic/toc` (real time), not a frame count.
6. **How do blood cells move?** Along the vessel path by a parameter `u` in 0..1 (`interp1`), placed with `mat_translate` and `applyMatrix`, at a speed of BPM × beat surge.
7. **Why are the vessels parented to `H.heart`?** So they share the heart's frame. `localMap` is the inverse of the heart's assembly matrix, so they land in the right place.
8. **How do you build a tube?** `heart_tube`: tangents, parallel-transported normals, then a circle at each point.
9. **Perspective vs orthographic?** Press `p`. Perspective makes far things smaller; orthographic keeps sizes.
10. **What is `drawnow limitrate`?** It redraws the screen, at most about 20 times a second, and lets callbacks run.
11. **How does the loop end?** `while ishghandle(fig)`: closing the window makes it false.
12. **What is homogeneous coordinates' 4th 1 for?** So translation is a matrix multiply too.
13. **Why `reducepatch`?** Meshes with hundreds of thousands of faces are too slow to animate. Reducing them keeps the frame rate up.
14. **What was hardest / what would you improve?** E.g. fitting STL organs inside the skeleton by hand-tuned matrices. Improve: real fluid physics, organ labels from a proper segmented model.

---

## 10. Plan until 7:30

| Block | Time | Do |
|---|---|---|
| A | 20 min | Section 0: fill in authors and draft the AI acknowledgement |
| B | 15 min | Run `run_project`, press **every key** in the CONTROLS panel, and watch what changes |
| C | 45 min | Sections 2–3 (matrices, pivot, hierarchy). Write `T(p)·R·T(−p)` on paper and explain the valve line aloud |
| D | 45 min | Section 6 (your part). Open `makeVessel.m` and `run_project.m:417–496` next to this guide |
| E | 30 min | Sections 4–5 (camera, callbacks, beat clock) |
| F | 45 min | **Section 8 drills in MATLAB.** Do at least 1, 3, 6 and 7 without looking |
| G | 15 min | Read section 9 aloud; explain each answer in your own words |
| — | **Sleep** | At least 4–5 hours. A rested brain explains much better than a crammed one |
| H | 20 min (morning) | Re-read sections 1, 2.3 and 9. Open MATLAB and do drill 1 once more |

Tip: if you get a question you don't know, say *"I'll show you in the code"*, open the file and
read the relevant lines aloud while you reason. That shows understanding better than reciting.
