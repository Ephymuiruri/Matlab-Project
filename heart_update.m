function heart_update(H, p, pa, xray)
% HEART_UPDATE  Apply the current beat state to the heart (graphics only).
%
%   heart_update(H, p)             p  = ventricular activation: 0 at rest, about 1 at peak systole
%   heart_update(H, p, pa)         pa = atrial activation, which peaks about 0.1 s before the
%                                  ventricle (omit it and the atria follow p)
%   heart_update(H, p, pa, xray)   xray = true makes the muscle see-through
%
%   H comes from build_heart.  This function holds no state and runs no simulation: it only
%   changes the shape and the hgtransform matrices, so it is safe to call every frame.
%   A smooth rise and fall of p and pa (a raised cosine) looks better than a sine of the BPM.
%
%   What moves (guide 2.5):
%     ventricle   a displacement of the rest shape, weighted to ZERO at the base so the roots
%                 of the great vessels never move:  it squeezes toward its long axis
%                 (H.squeeze), shortens so the apex rises toward the base (H.shorten) and
%                 wrings, the apex twisting against the base (H.twistDeg).  The coronary
%                 arteries are recomputed from the moving surface, so they stay on it.
%     atria       squeeze about their own centre, driven by the earlier pulse pa
%     aorta       the root (a matrix) and the aorta and pulmonary trunk (vertex update) swell
%     valve       the three leaflets each swing about their own hinge on the valve rim
%   The tilt (H.tilt) is a constant matrix; it is set here so H.tiltDeg can be changed live.
%   Each matrix has the form  T(pivot) * (scale or rotation) * T(-pivot).
% Author(s): Misati

if nargin < 3 || isempty(pa),   pa   = p;     end
if nargin < 4 || isempty(xray), xray = false; end

p  = min(max(p, 0), 1.2);          % overlapping beats can add up to a little over 1
pa = min(max(pa,0), 1.2);
c  = H.c;   ca = H.atriaC;   pb = H.pb;

% Level 1: the whole assembly (H.contract is 0 by default, so the vessel anchors stay still).
set(H.heart,'Matrix', ...
    mat_translate(c(1),c(2),c(3)) * mat_scale(1 - H.contract*p) * mat_translate(-c(1),-c(2),-c(3)));

% Level 2: tilt the ventricles about the middle of their base: apex to the left and forward.
set(H.tilt,'Matrix', ...
    mat_translate(pb(1),pb(2),pb(3)) * mat_roty(-H.tiltDeg(1)*pi/180) * mat_rotx(-H.tiltDeg(2)*pi/180) ...
    * mat_translate(-pb(1),-pb(2),-pb(3)));

% Ventricle: displace every vertex of the rest shape.  The weights H.wr and H.wt are 0 at the base.
q   = 1 - H.squeeze*p*H.wr;                        % squeeze toward the long axis (the z axis)
phi = H.twistDeg*pi/180*p*H.wt;                    % twist angle grows toward the apex
x1  = H.X0.*q;
y1  = H.Y0.*q;
X   = x1.*cos(phi) - y1.*sin(phi);
Y   = x1.*sin(phi) + y1.*cos(phi);
Z   = H.zb - (H.zb - H.Z0)*(1 - H.shorten*p);      % shorten: the apex rises, the base stays
[NX,NY,NZ] = heart_normals(X,Y,Z);
set(H.sVent,'XData',X,'YData',Y,'ZData',Z,'VertexNormals',cat(3,NX,NY,NZ));

% Coronary arteries and vein: sample the moving surface, lift off it by one tube radius.
smp = @(A,t) A(t.i00).*t.w00 + A(t.i10).*t.w10 + A(t.i01).*t.w01 + A(t.i11).*t.w11;
for k = 1:numel(H.cor)
    t  = H.cor{k};
    s1 = size(t.Ox,2);
    cx = smp(X,t) + smp(NX,t).*t.r;
    cy = smp(Y,t) + smp(NY,t).*t.r;
    cz = smp(Z,t) + smp(NZ,t).*t.r;
    set(t.h,'XData',repmat(cx,1,s1)+t.Ox,'YData',repmat(cy,1,s1)+t.Oy,'ZData',repmat(cz,1,s1)+t.Oz);
end

% Level 2: the atria squeeze about their own centre, driven by the earlier pulse pa.
qa = 1 - H.sqAtria*pa;
set(H.atria,'Matrix', ...
    mat_translate(ca(1),ca(2),ca(3)) * mat_scale(qa) * mat_translate(-ca(1),-ca(2),-ca(3)));

% Aorta and pulmonary trunk: the radius swells, less and less along the vessel.
for k = 1:numel(H.swell)
    w  = H.swell{k};
    f  = 1 + H.pulseAmp*w.A*p;
    gx = w.Cx + f.*w.Ox;
    gy = w.Cy + f.*w.Oy;
    gz = w.Cz + f.*w.Oz;
    set(w.h,'XData',gx,'YData',gy,'ZData',gz);
    set(w.cap,'XData',gx(end,1:end-1),'YData',gy(end,1:end-1),'ZData',gz(end,1:end-1));
end

% Level 2: the aortic root swells sideways (its axis is x = y = 0, so no pivot is needed).
set(H.aorta,'Matrix', mat_scale(1 + H.pulseAmp*p, 1 + H.pulseAmp*p, 1));

% Level 3: each valve leaflet swings about its own hinge on the rim (a point, not the origin).
% smoothstep eases the opening: slow start, fast middle, slow finish.  Rotz(az) * Rotx * Rotz(-az)
% is a rotation about the hinge line, which is turned by az around the valve axis.
s     = min(p,1);
theta = H.thetaMax * s*s*(3 - 2*s);
for k = 1:3
    h  = H.hingeK(k,:);
    az = H.az(k);
    set(H.valve(k),'Matrix', ...
        mat_translate(h(1),h(2),h(3)) * mat_rotz(az) * mat_rotx(theta) * mat_rotz(-az) ...
        * mat_translate(-h(1),-h(2),-h(3)));
end

% See-through toggle: only touch the surfaces when the state actually changes.
if xray
    aTarget = H.xrayAlpha;
else
    aTarget = 1;
end
if get(H.sVent,'FaceAlpha') ~= aTarget
    set([H.sVent; H.sAtria(:)],'FaceAlpha',aTarget);
end
end