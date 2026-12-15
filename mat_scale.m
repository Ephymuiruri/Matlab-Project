function M = mat_scale(sx,sy,sz)
% MAT_SCALE  4x4 homogeneous scaling matrix about the origin.
%   mat_scale(s) scales equally in x, y and z.  mat_scale(sx,sy,sz) scales separately.
% Author(s): (add names)
if nargin == 1
    sy = sx;  sz = sx;
end
M = [sx 0  0  0;
     0  sy 0  0;
     0  0  sz 0;
     0  0  0  1];
end
