function D = digestive_update(D, dt)
% DIGESTIVE_UPDATE  Peristalsis: a slow swelling wave runs down the stomach and gut.
%   D.phase advances by D.speed waves per second.  Each moving vertex is pushed out
%   along its normal by D.amp times a raised sine of (wave position - phase), so a
%   few bands of contraction travel from the stomach toward the rectum.
%   Returns D because the phase is stored in it.
% Author(s): (add names)
D.phase = mod(D.phase+dt*D.speed,1);
w = 0.5+0.5*sin(2*pi*(4*D.u-D.phase*4));
V = D.Vertices;
V(D.moving,:) = V(D.moving,:)+D.amp*w.*D.normals;
set(D.Patch,'Vertices',V);
end
