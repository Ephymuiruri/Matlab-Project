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

FILES
  run_project.m  main program and animation loop
  makeHeart.m    heart with 3-level hgtransform hierarchy
  makeVessel.m   vessel path, tube and connectors
  mat_translate.m, mat_scale.m, mat_rotx.m, mat_roty.m, mat_rotz.m  our 4x4 matrices
  applyMatrix.m  multiplies surface vertices by a 4x4 matrix
  ecgWave.m      ECG-like waveform
