# 3-Minute Demo Recording Plan — Beating Heart and Circulation

**Total length:** 3:00 exactly · **Window:** MATLAB figure, 1100×700 · **Start:** `run_project` in MATLAB
Every key in the CONTROLS panel is shown at least once. The cue sheet below is also what
`record_demo.m` plays automatically.

| Time | Action (key) | What the viewer sees | Narration (suggested) |
|---|---|---|---|
| **0:00–0:15** | *(none)*: launch view | Skeleton with beating heart, lungs, digestive system, ECG, live counters, fact card | "This is our MATLAB model of a beating heart and circulation, placed inside a full human skeleton." |
| 0:15–0:22 | `i` twice | Info overlay hides, then comes back | "The overlay shows live beat and breath counters, a colour key and facts." |
| 0:22–0:27 | `n` | Fact card fades to the next "Did you know?" | "N moves on to the next fact." |
| **0:27–0:35** | `2` | Heart rate goes 65 → 75 bpm | "Keys 1 to 4 are heart-rate presets: rest, normal, brisk and sprint." |
| 0:35–0:45 | `3` | 125 bpm: faster ECG, faster breathing, higher cardiac output | "At 125 bpm the ECG speeds up, breathing rises and cardiac output goes up." |
| 0:45–0:55 | `4` | 165 bpm sprint | "Sprint pace: 165 beats per minute." |
| 0:55–1:02 | Slider → 90, then `1` | Slider drag; back to 65 bpm rest | "The slider sets any rate from 40 to 180." |
| **1:02–1:12** | `e`, then `e` | Early beats: extra QRS spikes on the ECG | "E triggers an early beat, like a premature contraction." |
| 1:12–1:20 | `s` | Skipped beat: flat gap on the ECG | "S skips the next beat." |
| **1:20–1:30** | `b` ×3 | Bone alpha 0.15 → 0.95 → 0 (hidden) | "B changes how see-through the bones are, or hides them." |
| 1:30–1:40 | `l` ×2 | Lungs solid, then hidden | "L shows the breathing lungs see-through, solid or hidden." |
| 1:40–1:50 | `g` ×2 | Digestive system solid, then hidden; peristalsis visible | "G does the same for the digestive system, where a slow peristaltic wave runs along the gut." |
| 1:50–1:55 | `b`, `l`, `g` | Everything restored | — |
| **1:55–2:10** | `z` | Smooth camera move to heart close-up | "Z zooms in on the heart, built from a three-level hgtransform hierarchy using our own 4×4 matrices." |
| 2:10–2:22 | `v` | Cut-away heart: valve and aortic root inside | "V cuts the heart away to show the valves inside." |
| 2:22–2:27 | `v`, `z` | Back to full view | — |
| **2:27–2:42** | `f` | Blood-flow view: vessels see-through, red oxygen-rich / purple oxygen-poor blood surging on each beat | "F shows blood streaming through the vessels — arteries surge with each beat, veins drain steadily back." |
| 2:42–2:44 | `f` | Flow view off | — |
| **2:44–2:52** | `c` ×3 | Camera presets: front-left, three-quarter, side | "C steps through six camera views." |
| 2:52–2:55 | `p` ×2 | Orthographic, then back to perspective | "P switches the projection." |
| **2:55–3:00** | `o` | Slow turntable orbit around the body | "And O sets the whole model orbiting. Thank you for watching." |

Not shown by keypress (mention in narration if wanted): mouse **drag** to orbit, **scroll** to zoom, `m` pan-drag mode.

## How to record

**Automatic (silent video, captions burned in):**
```matlab
record_demo        % in MATLAB, from this folder
```
It opens the model, plays the cue sheet above, and writes `demo_recording.mp4` (180 s).

**Manual (with your voice):** start your screen recorder (e.g. OBS) on the MATLAB figure, run
`run_project`, click the figure background, then follow the table, reading the narration.
