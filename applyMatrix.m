function [Xn,Yn,Zn] = applyMatrix(M,X,Y,Z)
% APPLYMATRIX  Multiply the vertices of a surface (X,Y,Z grids) by a 4x4 matrix M.
%   Each vertex becomes the column [x;y;z;1], is multiplied by M, and is put back
%   into grids of the same size.
% Author(s): (add names)
P = [X(:)'; Y(:)'; Z(:)'; ones(1,numel(X))];   % 4-by-n homogeneous points
Q = M*P;                                       % the matrix multiplication
Xn = reshape(Q(1,:),size(X));
Yn = reshape(Q(2,:),size(Y));
Zn = reshape(Q(3,:),size(Z));
end
