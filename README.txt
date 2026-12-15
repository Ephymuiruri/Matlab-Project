SCS3301 Project 4A - Beating Heart and Circulation  (DRAFT README)
Authors: (add names)       MATLAB version used: (type  version  in MATLAB)

HOW TO RUN
  1. Put all .m files in one folder.
  2. In MATLAB, set that folder as the Current Folder.
  3. Type   run_project   in the Command Window.

CONTROLS (click the figure background first)
  Slider / up,down arrows : heart rate (BPM)
  e = early beat   s = skip next beat
  p = perspective / orthographic      c = change camera position
  l = lungs: see-through / solid / hidden
  i = show / hide the info overlay   n = next "Did you know?" fact
  g = digestive system: see-through / solid / hidden
  f = blood flow: see-through vessels with blood streaming inside

FILES
  run_project.m  main program and animation loop
  makeHeart.m    heart with 3-level hgtransform hierarchy
  makeVessel.m   vessel path, tube and connectors
  mat_translate.m, mat_scale.m, mat_rotx.m, mat_roty.m, mat_rotz.m  our 4x4 matrices
  applyMatrix.m  multiplies surface vertices by a 4x4 matrix
  ecgWave.m      ECG-like waveform
  build_lungs.m  loads the lungs and airway, fits them into the ribcage
  lungs_update.m breathing: scales each lung about its top inner corner
  lung_left.stl, lung_right.stl, lung_airway.stl   lung meshes
  lung_colors.csv  texture colour of every lung vertex (x,y,z,r,g,b)
  build_digestive.m  loads the digestive system, colours each organ, fits it into the abdomen
  digestive_update.m peristalsis: a slow wave runs down the stomach and intestines
  digestive.stl  digestive system mesh (reduced to 24,000 faces)
  build_background.m   backdrop, live body counters, colour key and fact card
  background_update.m  counts beats and breaths, rotates the facts

MODELS (credit)
  skeleton.stl   Male Human Skeleton - ZBrush - Anatomy Study, Ruslan Gadzhiev (CC BY)
  lung_*.stl     "Realistic Human Lungs" by neshallads, Sketchfab (CC BY 4.0)
                 https://sketchfab.com/3d-models/realistic-human-lungs-ce09f4099a68467880f46e61eb9a3531
                 Split into left lung, right lung and airway; airway reduced to
                 10,000 faces; texture colours sampled onto the vertices.
  digestive.stl  Digestive System model (ADD AUTHOR, SOURCE AND LICENCE)
                 Reduced from 603,595 to 24,000 faces; organ colours assigned by position.
