function M = mat_rotx(a)
% MAT_ROTX  4x4 rotation about the x axis. Angle a is in radians.
% Author(s): (add names)
c = cos(a);  s = sin(a);
M = [1 0 0 0;
     0 c -s 0;
     0 s  c 0;
     0 0 0 1];
end
