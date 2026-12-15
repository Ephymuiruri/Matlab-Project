function heart_update(H, p, pa, xray, bodyMatrix)
% HEART_UPDATE  Animate the STL heart and its circulation inside the skeleton.
%
%   p  is ventricular/QRS activation; pa is the earlier atrial/P-wave activation.
%   The upper STL vertices (Z > H.upperThreshold) contract on the P wave. The lower
%   vertices contract and twist progressively toward the apex during the QRS.

if nargin < 3 || isempty(pa),   pa   = p;     end
if nargin < 4 || isempty(xray), xray = false; end
if nargin < 5 || isempty(bodyMatrix), bodyMatrix = eye(4); end
p  = min(max(p,0),1.2);
pa = min(max(pa,0),1.2);

c = H.c;
pb = H.pb;
set(H.heart,'Matrix',bodyMatrix * ...
    mat_translate(c(1),c(2),c(3)) * mat_scale(1-H.contract*p) * mat_translate(-c(1),-c(2),-c(3)));
set(H.tilt,'Matrix', ...
    mat_translate(pb(1),pb(2),pb(3)) * mat_roty(-H.tiltDeg(1)*pi/180) ...
    * mat_rotx(-H.tiltDeg(2)*pi/180) * mat_translate(-pb(1),-pb(2),-pb(3)));

vertices = H.V0;
upperIds = find(H.upperMask);
lowerIds = find(H.lowerMask);
upperWeight = (H.V0(upperIds,3)-H.upperThreshold)/(H.zMax-H.upperThreshold);
lowerWeight = (H.upperThreshold-H.V0(lowerIds,3))/(H.upperThreshold-H.zMin);
vertices = applyMotionBands(vertices,H.V0,upperIds,upperWeight,H.twistBins,H,pa,true);
vertices = applyMotionBands(vertices,H.V0,lowerIds,lowerWeight,H.twistBins,H,p,false);
set(H.sVent,'Vertices',vertices);

for k = 1:numel(H.cor)
    t = H.cor{k};
    points = t.P;
    upperIds = find(points(:,3) > H.upperThreshold);
    lowerIds = find(points(:,3) <= H.upperThreshold);
    upperWeight = (points(upperIds,3)-H.upperThreshold)/(H.zMax-H.upperThreshold);
    lowerWeight = (H.upperThreshold-points(lowerIds,3))/(H.upperThreshold-H.zMin);
    points = applyMotionBands(points,t.P,upperIds,upperWeight,H.twistBins,H,pa,true);
    points = applyMotionBands(points,t.P,lowerIds,lowerWeight,H.twistBins,H,p,false);
    set(t.h,'XData',points(:,1),'YData',points(:,2),'ZData',points(:,3));
end

for k = 1:numel(H.swell)
    w = H.swell{k};
    f = 1 + H.pulseAmp*w.A*p;
    gx = w.Cx + f.*w.Ox;
    gy = w.Cy + f.*w.Oy;
    gz = w.Cz + f.*w.Oz;
    set(w.h,'XData',gx,'YData',gy,'ZData',gz);
    set(w.cap,'XData',gx(end,1:end-1),'YData',gy(end,1:end-1),'ZData',gz(end,1:end-1));
    set(w.h,'FaceColor',min(w.Color*(1+0.07*p),1));
end

if isfield(H,'systemicPulse')
    for k = 1:numel(H.systemicPulse)
        w = H.systemicPulse{k};
        f = 1+min(max(w.A*p,0),0.04);
        gx = w.Cx+f.*w.Ox;
        gy = w.Cy+f.*w.Oy;
        gz = w.Cz+f.*w.Oz;
        set(w.h,'XData',gx,'YData',gy,'ZData',gz, ...
            'FaceColor',min(w.Color*(1+0.08*p),1));
    end
end

set(H.aorta,'Matrix',mat_scale(1+H.pulseAmp*p,1+H.pulseAmp*p,1));
s = min(p,1);
theta = H.thetaMax*s*s*(3-2*s);
for k = 1:3
    h = H.hingeK(k,:);
    az = H.az(k);
    set(H.valve(k),'Matrix', ...
        mat_translate(h(1),h(2),h(3)) * mat_rotz(az) * mat_rotx(theta) * mat_rotz(-az) ...
        * mat_translate(-h(1),-h(2),-h(3)));
end

if xray
    alpha = H.xrayAlpha;
else
    alpha = 1;
end
if get(H.sVent,'FaceAlpha') ~= alpha
    set(H.sVent,'FaceAlpha',alpha);
end
end

function vertices = applyMotionBands(vertices,V0,ids,weights,nBins,H,activation,isUpper)
if isempty(ids)
    return
end
weights = min(max(weights,0),1);
bins = min(nBins,max(1,ceil(weights*nBins)));
for b = 1:nBins
    points = ids(bins == b);
    if isempty(points)
        continue
    end
    w = mean(weights(bins == b));
    if isUpper
        q = 1-H.sqAtria*activation*w;
        zScale = 1;
        phi = 0;
    else
        q = 1-H.squeeze*activation*w;
        zScale = 1-H.shorten*activation*w;
        phi = H.twistDeg*pi/180*activation*w;
    end
    M = mat_translate(0,0,H.upperPivot(3)) * mat_rotz(phi) * mat_scale(q,q,zScale) ...
        * mat_translate(0,0,-H.upperPivot(3));
    [x,y,z] = applyMatrix(M,V0(points,1),V0(points,2),V0(points,3));
    vertices(points,:) = [x(:),y(:),z(:)];
end
end
