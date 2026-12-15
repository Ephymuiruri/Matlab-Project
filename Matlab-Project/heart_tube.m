function [X,Y,Z] = heart_tube(P, r, nSides)
% HEART_TUBE  Wrap a tube around a 3-D path, ready for surf.
%
%   [X,Y,Z] = heart_tube(P, r, nSides)
%     P      N-by-3 points along the path (N >= 2)
%     r      radius: one number, or N-by-1 so the tube can taper
%     nSides number of sides around the tube
%   X, Y, Z  are N-by-(nSides+1) grids: one row per path point, one column per
%            angle around the tube (the last column repeats the first to close it).
%
%   The cross-section frame is carried along the path (each normal is the previous
%   one with its tangent component removed), so the tube does not twist.
%   Used for the valve ring, the coronary arteries and veins, and the great vessels.
% Author(s): Misati

N = size(P,1);
r = r(:);
if numel(r) == 1
    r = r*ones(N,1);
end

% tangent at every point (central differences, one-sided at the two ends)
Tg = zeros(N,3);
Tg(2:N-1,:) = P(3:N,:) - P(1:N-2,:);
Tg(1,:)     = P(2,:) - P(1,:);
Tg(N,:)     = P(N,:) - P(N-1,:);
Tg = Tg ./ repmat(sqrt(sum(Tg.^2,2)),1,3);

% first normal: perpendicular to the first tangent
[~,k] = min(abs(Tg(1,:)));
ref    = zeros(1,3);
ref(k) = 1;
nv = cross(Tg(1,:),ref);
nv = nv / norm(nv);

% carry the frame along the path
Nn = zeros(N,3);
Bn = zeros(N,3);
for i = 1:N
    if i > 1
        nv = nv - dot(nv,Tg(i,:))*Tg(i,:);
        nv = nv / norm(nv);
    end
    Nn(i,:) = nv;
    Bn(i,:) = cross(Tg(i,:),nv);
end

ang = linspace(0,2*pi,nSides+1);
R   = repmat(r,1,nSides+1);
X = repmat(P(:,1),1,nSides+1) + R.*(Nn(:,1)*cos(ang) + Bn(:,1)*sin(ang));
Y = repmat(P(:,2),1,nSides+1) + R.*(Nn(:,2)*cos(ang) + Bn(:,2)*sin(ang));
Z = repmat(P(:,3),1,nSides+1) + R.*(Nn(:,3)*cos(ang) + Bn(:,3)*sin(ang));
end