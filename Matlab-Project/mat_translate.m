function M = mat_translate(tx,ty,tz)
% MAT_TRANSLATE  4x4 homogeneous translation matrix.
%   M = mat_translate(tx,ty,tz)
% Author(s): (add names)
M = [1 0 0 tx;
     0 1 0 ty;
     0 0 1 tz;
     0 0 0 1];
end
