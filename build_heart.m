function H = build_heart(ax)
% BUILD_HEART  Create the STL heart, its circulation tree and the hgtransform hierarchy.
%              heart_update(H,p,pa,xray) animates the mesh and coronary highlights.
%
%   H = build_heart(ax)  draws into the axes ax and returns a struct H of handles,
%   tuning numbers and vessel anchors.  Call it BEFORE the vessel network is built.
%
%   Hierarchy (a child is carried along by every matrix above it):
%     H.heart            level 1  the whole heart assembly (the parent for the circuit too)
%       H.tilt           level 2  holds the sculpted mesh and coronary highlights
%       H.aorta          level 2  aortic root, swells when the ventricle ejects
%         H.valve(1:3)   level 3  three aortic valve leaflets, each hinged on the valve rim
%
%   What is drawn (surfaces use per-vertex colour; nothing is a flat single colour):
%     myocardium    heart.stl simplified to about 10,000 faces and normalized to 2.2 units tall
%     coronaries    thin red/blue highlights snapped to the front of the STL surface
%     great vessels aorta with arch and its 3 branches, pulmonary trunk and the right and
%                   left pulmonary arteries, superior and inferior vena cava, four
%                   pulmonary veins.  Red = oxygenated, blue-purple = deoxygenated.
%     aortic valve  ring, three leaflets, and a see-through root with swollen sinuses
%
%   ANCHORS (guide 3.4).  H.anchor.<name> has .point .tangent .radius .blood for the free
%   end of every vessel: aorta, brachiocephalic, lcarotid, lsubclavian, trunk, lpa, rpa,
%   svc, ivc, pv1..pv4.  Coordinates are in the frame of H.heart, so parent the circuit
%   to H.heart and start each tube exactly at its anchor.  Every free end is closed with
%   a small cap so nothing looks open; the circuit builder should  delete(H.caps)  and
%   continue from the anchors.  The ventricle's displacement is zero at the base, so the
%   anchors never move during a beat.
%
%   Other things exported:  H.centroid  middle of the ventricles in world coordinates
%   (aim the camera there);  H.valveTop  top of the aortic root.
%
%   Tuning numbers (change them in the struct after the call; heart_update reads them):
%     H.squeeze   ventricular radial compression              0.13
%     H.shorten   ventricular shortening                     0.07
%     H.twistDeg  base-to-apex twist, degrees                  8
%     H.sqAtria   atria squeeze                               0.12
%     H.pulseAmp  aortic root and trunk swelling              0.08
%     H.thetaMax  largest valve opening angle (radians)       1.3 = 75 degrees
%     H.upperThreshold Z threshold separating upper and ventricular motion 0.25
%     H.contract  optional shrink of the whole assembly       0 (keeps the anchors still)
%     H.xrayAlpha FaceAlpha used when heart_update gets xray = true
%
%   Mesh vertices are moved with OUR matrices and applyMatrix in heart_update.
%   Do not call  material  afterwards: each object sets its own lighting strengths.
% Author(s): Misati

hold(ax,'on');

%% ---- animation hierarchy and material ----
H.contract  = 0;
H.squeeze   = 0.13;
H.shorten   = 0.07;
H.twistDeg  = 8;
H.sqAtria   = 0.12;
H.pulseAmp  = 0.08;
H.thetaMax  = 1.3;
H.tiltDeg   = [0 0];             % heart.stl is already upright
H.xrayAlpha = 0.30;
H.c         = [0 0 0];
H.upperPivot = [0 0 0.25];
H.upperThreshold = 0.25;
H.pb        = H.upperPivot;

leafR = 0.115;
zLeaf = 0.12;
zRoot = 0.34;
H.valveTop = [0 0 zRoot];

VES = [0.35 0.75 0.55 24];
TIS = [0.40 0.75 0.45 20];
LEA = [0.40 0.75 0.65 25];
cFat   = [0.92 0.85 0.65];
wallOxy = [0.86 0.12 0.14];
wallDeo = [0.16 0.38 0.85];

%% ---- small helpers ----
mk = @(par,X,Y,Z,col,m,al) surf(X,Y,Z,'Parent',par,'FaceColor',col,'EdgeColor','none', ...
        'FaceLighting','gouraud','AmbientStrength',m(1),'DiffuseStrength',m(2), ...
        'SpecularStrength',m(3),'SpecularExponent',m(4),'FaceAlpha',al);
mt = @(X,Y,Z,par,col,m) patch('XData',X,'YData',Y,'ZData',Z,'Parent',par,'FaceColor',col, ...
        'EdgeColor','none','FaceLighting','gouraud','AmbientStrength',m(1), ...
        'DiffuseStrength',m(2),'SpecularStrength',m(3),'SpecularExponent',m(4));
% path through waypoints, evenly spread by chord length (smooth, shape-preserving)
chord = @(wp) [0; cumsum(sqrt(sum(diff(wp).^2,2)))];
vpath = @(wp,N) interp1(chord(wp)/max(chord(wp)), wp, linspace(0,1,N)', 'pchip');

%% ---- hierarchy and sculpted mesh ----
H.heart = hgtransform('Parent',ax);
H.tilt  = hgtransform('Parent',H.heart);
H.ventricle = H.tilt;
H.mesh = makeHeart(H.tilt);
H.sVent = H.mesh.Surface;
H.V0 = H.mesh.Vertices;
H.upperMask = H.V0(:,3) > H.upperThreshold;
H.lowerMask = ~H.upperMask;
H.zMin = min(H.V0(:,3));
H.zMax = max(H.V0(:,3));
H.twistBins = 16;
H.cor = cell(numel(H.mesh.CoronaryPaths),1);
for k = 1:numel(H.cor)
    P = H.mesh.CoronaryPaths{k};
    t.P = P;
    t.h = line('Parent',H.tilt,'XData',P(:,1),'YData',P(:,2),'ZData',P(:,3), ...
        'Color',H.mesh.CoronaryColors(k,:),'LineWidth',1.1,'Visible','off');
    H.cor{k} = t;
    clear t
end
H.centroid = mean(H.V0,1);

%% ---- great vessels: tubes along splines with parallel-transport frames (see heart_tube) ----
aoWp = [0 0 0.30;  0 0 0.50;  0.02 0.04 0.66;  0.10 0.12 0.80;  0.26 0.20 0.84; ...
        0.40 0.26 0.74;  0.36 0.28 0.52;  0.24 0.30 0.26;  0.16 0.30 -0.12; ...
        0.14 0.29 -0.52; 0.12 0.28 -0.82];                  % ascending, arch, descending aorta
aoChord = chord(aoWp);
archStart = aoChord(4);
archLength = aoChord(7) - archStart;
b1 = interp1(aoChord,aoWp,archStart+0.18*archLength,'pchip');
b2 = interp1(aoChord,aoWp,archStart+0.48*archLength,'pchip');
b3 = interp1(aoChord,aoWp,archStart+0.78*archLength,'pchip');
% rows: name, waypoints, points, radius at start, radius at end, wall colour, sides, swells with the beat, blood
vs = { ...
 'aorta',           aoWp,                                     44, 0.12,  0.10,  wallOxy, 20, 1, 'oxy'; ...
 'brachiocephalic', [b1; b1+[0 0 0.12]; b1+[-0.02 0 0.50]],   35, 0.065, 0.055, wallOxy, 14, 0, 'oxy'; ...
 'lcarotid',        [b2; b2+[0 0 0.12]; b2+[0.00 0 0.48]],    35, 0.065, 0.055, wallOxy, 14, 0, 'oxy'; ...
 'lsubclavian',     [b3; b3+[0 0 0.12]; b3+[0.05 0 0.44]],    35, 0.065, 0.055, wallOxy, 14, 0, 'oxy'; ...
 'trunk',           [0.20 -0.18 0.02; 0.24 -0.15 0.20; 0.30 -0.09 0.36; 0.36 0 0.48], ...
                                                              36, 0.115, 0.100, wallDeo, 20, 1, 'deoxy'; ...
 'lpa',             [0.36 0 0.48; 0.42 0.08 0.56; 0.40 0.20 0.62; 0.32 0.32 0.64], ...
                                                              35, 0.075, 0.060, wallDeo, 18, 0, 'deoxy'; ...
 'rpa',             [0.36 0 0.48; 0.20 0.20 0.50; 0 0.32 0.50; -0.30 0.32 0.48; -0.58 0.32 0.46], ...
                                                              36, 0.085, 0.075, wallDeo, 18, 0, 'deoxy'; ...
 'lpa_sup',         [0.32 0.32 0.64; 0.48 0.34 0.76; 0.68 0.38 0.82], ...
                                                              25, 0.050, 0.026, wallDeo, 12, 0, 'deoxy'; ...
 'lpa_inf',         [0.32 0.32 0.64; 0.50 0.40 0.46; 0.68 0.44 0.28], ...
                                                              25, 0.050, 0.026, wallDeo, 12, 0, 'deoxy'; ...
 'rpa_sup',         [-0.58 0.32 0.46; -0.70 0.34 0.64; -0.84 0.38 0.76], ...
                                                              25, 0.050, 0.026, wallDeo, 12, 0, 'deoxy'; ...
 'rpa_inf',         [-0.58 0.32 0.46; -0.72 0.40 0.28; -0.84 0.44 0.10], ...
                                                              25, 0.050, 0.026, wallDeo, 12, 0, 'deoxy'; ...
 'svc',             [-0.40 0 0; -0.41 0 0.30; -0.42 0.02 0.62], ...
                                                              35, 0.105, 0.105, wallDeo, 18, 0, 'deoxy'; ...
 'ivc',             [-0.20 0.12 -0.12; -0.16 0.24 -0.32; -0.14 0.27 -0.70; -0.12 0.28 -1.00], ...
                                                              35, 0.125, 0.125, wallDeo, 18, 0, 'deoxy'; ...
 'pv1',             [0.30 0.28 0.12; 0.55 0.36 0.20; 0.80 0.42 0.24],     35, 0.07, 0.07, wallOxy, 14, 0, 'oxy'; ...
 'pv2',             [0.30 0.30 -0.02; 0.56 0.40 -0.06; 0.82 0.46 -0.08],  35, 0.07, 0.07, wallOxy, 14, 0, 'oxy'; ...
 'pv3',             [-0.02 0.30 0.12; -0.20 0.40 0.20; -0.42 0.48 0.24],  35, 0.07, 0.07, wallOxy, 14, 0, 'oxy'; ...
 'pv4',             [-0.02 0.30 -0.02; -0.22 0.42 -0.06; -0.44 0.50 -0.08], 35, 0.07, 0.07, wallOxy, 14, 0, 'oxy'};
nv = size(vs,1);
H.caps  = gobjects(nv,1);
H.vessel = struct;
H.swell = cell(0,1);                               % the vessels whose radius follows the beat
for v = 1:nv
    nm = vs{v,1};   wp = vs{v,2};   N = vs{v,3};   sd = vs{v,7};
    pt = vpath(wp,N);
    H.vessel.(nm).P = pt;
    rr = linspace(vs{v,4},vs{v,5},N)';
    [gx,gy,gz] = heart_tube(pt,rr,sd);
    hS = mk(H.heart,gx,gy,gz,vs{v,6},VES,0.88);
    H.vessel.(nm).h = hS;
    tg = pt(end,:) - pt(end-1,:);
    H.anchor.(nm) = struct('point',pt(end,:),'tangent',tg/norm(tg),'radius',vs{v,5},'blood',vs{v,9});
    H.caps(v) = mt(gx(end,1:end-1),gy(end,1:end-1),gz(end,1:end-1), ...
        H.heart,0.85*vs{v,6},VES);
    if vs{v,8} == 1
        Cx = repmat(pt(:,1),1,sd+1);   Cy = repmat(pt(:,2),1,sd+1);   Cz = repmat(pt(:,3),1,sd+1);
        w = struct('h',hS,'cap',H.caps(v),'Cx',Cx,'Cy',Cy,'Cz',Cz, ...
            'Ox',gx-Cx,'Oy',gy-Cy,'Oz',gz-Cz,'Color',vs{v,6}, ...
            'A',repmat(linspace(1,0.3,N)',1,sd+1));   % swelling dies away along the vessel
        H.swell{end+1,1} = w;
    end
end

%% ---- aortic root (created last, see-through) with the valve ring and three leaflets ----
H.aorta = hgtransform('Parent',H.heart);           % level 2

[tx,ty,tz] = heart_tube([0 0 0.085; 0 0 0.12], 0.135, 28);
H.sRing = mk(H.aorta,tx,ty,tz,cFat,TIS,1);

% each leaflet is a 120-degree sector of the valve disc; its hinge is the straight line joining
% the two ends of its rim arc (the line y = -0.5*leafR for the first leaflet, along x)
a    = linspace(-5*pi/6,-pi/6,20);
base = [0 0; leafR*cos(a)' leafR*sin(a)'];         % centre, then the rim arc
h0   = [0 -0.5*leafR zLeaf];
H.valve   = gobjects(3,1);
H.leaf    = gobjects(3,1);
H.az      = zeros(1,3);
H.hingeK  = zeros(3,3);
for k = 1:3
    az = (k-1)*2*pi/3;
    H.az(k) = az;
    H.valve(k) = hgtransform('Parent',H.aorta);    % level 3
    [lx,ly,lz] = applyMatrix(mat_rotz(az), base(:,1), base(:,2), zLeaf*ones(size(base,1),1));
    H.leaf(k) = patch('Parent',H.valve(k),'XData',lx,'YData',ly,'ZData',lz, ...
        'FaceColor',[0.74 0.50 0.42],'EdgeColor','none','FaceLighting','gouraud', ...
        'AmbientStrength',LEA(1),'DiffuseStrength',LEA(2),'SpecularStrength',LEA(3));
    [hx,hy,hz] = applyMatrix(mat_rotz(az), h0(1), h0(2), h0(3));
    H.hingeK(k,:) = [hx hy hz];
end
H.hinge = H.hingeK(1,:);                           % (the first leaflet's hinge point, NOT the origin)

zr = linspace(-0.10,zRoot,28)';
rr = 0.120 + 0.035*exp(-((zr-0.14)/0.06).^2);      % swelling at the sinuses
[tx,ty,tz] = heart_tube([zeros(28,1) zeros(28,1) zr], rr, 28);
H.sRoot = mk(H.aorta,tx,ty,tz,cFat,TIS,0.30);

heart_update(H,0,0,false);                         % start at rest
end