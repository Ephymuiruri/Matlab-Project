function [NX,NY,NZ] = heart_normals(X,Y,Z)
% HEART_NORMALS  Smooth outward vertex normals for a closed, sphere-like surf grid.
%
%   [NX,NY,NZ] = heart_normals(X,Y,Z)   X, Y, Z are m-by-(n+1) grids whose last
%   column repeats the first (like sphere or heart_tube output).
%
%   MATLAB's own normals treat the first and last column as two separate edges, so a
%   thin line can show along the seam under Gouraud shading.  Here the columns wrap
%   around, so the seam gets the same normal on both sides.  The two pole rows (where all
%   columns meet in one point) take the average of the row next to them.  The normals
%   point outward, so they can be passed to surf as 'VertexNormals' (the ventricle does
%   this every frame because its shape changes).
% Author(s): Misati

[m,n1] = size(X);
n  = n1 - 1;
ip = [2:n 1];                      % next column, wrapping around
im = [n 1:n-1];                    % previous column, wrapping around
Qx = X(:,1:n);   Qy = Y(:,1:n);   Qz = Z(:,1:n);

% direction around the surface (columns)
Cx = Qx(:,ip) - Qx(:,im);
Cy = Qy(:,ip) - Qy(:,im);
Cz = Qz(:,ip) - Qz(:,im);

% direction from the bottom pole to the top pole (rows): central differences, one-sided at the ends
Rx = zeros(m,n);   Ry = zeros(m,n);   Rz = zeros(m,n);
Rx(2:m-1,:) = Qx(3:m,:) - Qx(1:m-2,:);
Ry(2:m-1,:) = Qy(3:m,:) - Qy(1:m-2,:);
Rz(2:m-1,:) = Qz(3:m,:) - Qz(1:m-2,:);
Rx(1,:) = Qx(2,:) - Qx(1,:);       Rx(m,:) = Qx(m,:) - Qx(m-1,:);
Ry(1,:) = Qy(2,:) - Qy(1,:);       Ry(m,:) = Qy(m,:) - Qy(m-1,:);
Rz(1,:) = Qz(2,:) - Qz(1,:);       Rz(m,:) = Qz(m,:) - Qz(m-1,:);

% normal = (around) x (up), then length 1
Nx = Cy.*Rz - Cz.*Ry;
Ny = Cz.*Rx - Cx.*Rz;
Nz = Cx.*Ry - Cy.*Rx;
L  = sqrt(Nx.^2 + Ny.^2 + Nz.^2);
L(L < 1e-12) = 1;
Nx = Nx./L;   Ny = Ny./L;   Nz = Nz./L;

% pole rows: all their columns are the same point, so use the neighbouring row's average
for r = [1 m]
    if r == 1
        q = 2;
    else
        q = m - 1;
    end
    v = [sum(Nx(q,:)) sum(Ny(q,:)) sum(Nz(q,:))];
    v = v/norm(v);
    Nx(r,:) = v(1);   Ny(r,:) = v(2);   Nz(r,:) = v(3);
end

% make them point outward (away from the middle of the surface)
if sum(sum(Nx.*(Qx-mean(Qx(:))) + Ny.*(Qy-mean(Qy(:))) + Nz.*(Qz-mean(Qz(:))))) < 0
    Nx = -Nx;   Ny = -Ny;   Nz = -Nz;
end

NX = [Nx Nx(:,1)];                 % repeat the first column to close the grid
NY = [Ny Ny(:,1)];
NZ = [Nz Nz(:,1)];
end