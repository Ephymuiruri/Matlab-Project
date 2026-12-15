function M = mat_roty(a)
% MAT_ROTY  4x4 rotation about the y axis. Angle a is in radians.
% Author(s): (add names)
c = cos(a);  s = sin(a);
M = [ c 0 s 0;
      0 1 0 0;
     -s 0 c 0;
      0 0 0 1];
end
