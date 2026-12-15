function M = mat_rotz(a)
% MAT_ROTZ  4x4 rotation about the z axis. Angle a is in radians.
% Author(s): (add names)
c = cos(a);  s = sin(a);
M = [c -s 0 0;
     s  c 0 0;
     0  0 1 0;
     0  0 0 1];
end
