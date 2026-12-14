function H = build_heart(ax)
% BUILD_HEART  Create the anatomical heart, its great vessels and the hgtransform hierarchy.
%              Nothing moves here; heart_update(H,p,pa,xray) animates it.
%
%   H = build_heart(ax)  draws into the axes ax and returns a struct H of handles,
%   tuning numbers and vessel anchors.  Call it BEFORE the vessel network is built.
%
%   Hierarchy (a child is carried along by every matrix above it):
%     H.heart            level 1  the whole heart assembly (the parent for the circuit too)
%       H.tilt           level 2  tilts the ventricles so the apex points left and forward
%                                 (holds the ventricular surface and the coronary arteries)
%       H.atria          level 2  four atrial parts, squeezing about 0.1 s before the ventricle
%       H.aorta          level 2  aortic root, swells when the ventricle ejects
%         H.valve(1:3)   level 3  three aortic valve leaflets, each hinged on the valve rim
%
%   What is drawn (surfaces use per-vertex colour; nothing is a flat single colour):
%     ventricles    one surface: superellipse cross-section, pointed apex, right-ventricle
%                   bulge, interventricular and atrioventricular grooves, fat and shading
%                   in the grooves, mottled muscle that is lighter toward the apex
%     coronaries    LAD, circumflex (LCx), right coronary (RCA), great cardiac vein, five
%                   marginal branches: real tubes lying on the surface that follow the beat
%     atria         right and left atrium (the left one is behind) and two auricles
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
%     H.squeeze   ventricle narrows toward its long axis      0.14 = 14 %
%     H.shorten   apex moves toward the base                  0.09 =  9 %
%     H.twistDeg  apex twists against the base, degrees       10
%     H.sqAtria   atria squeeze                               0.12
%     H.pulseAmp  aortic root and trunk swelling              0.08
%     H.thetaMax  largest valve opening angle (radians)       1.3 = 75 degrees
%     H.tiltDeg   [left forward] tilt of the ventricles       [40 15]
%     H.contract  optional shrink of the whole assembly       0 (keeps the anchors still)
%     H.xrayAlpha FaceAlpha used when heart_update gets xray = true
%
%   Every vertex is moved with OUR matrices (mat_translate, mat_scale, mat_rotz,
%   applyMatrix, and the hgtransform matrices set in heart_update).  No toolbox is needed.
%   Do not call  material  afterwards: each object sets its own lighting strengths.
% Author(s): Misati

hold(ax,'on');

%% ---- tuning numbers ----
H.contract  = 0;
H.squeeze   = 0.14;
H.shorten   = 0.09;
H.twistDeg  = 10;
H.sqAtria   = 0.12;
H.pulseAmp  = 0.08;
H.thetaMax  = 1.3;
H.tiltDeg   = [40 15];
H.xrayAlpha = 0.30;

%% ---- shape numbers (axes units) ----
c      = [0 0 -0.45];            % middle of the ventricular mass (before tilting)
rv     = [0.54 0.40 0.72];       % radii in x, y, z: length : width : depth is about 1 : 0.75 : 0.55
taper  = 0.5;                    % how much the lower half narrows toward the apex
leafR  = 0.115;                  % valve leaflet radius (just inside the root, radius 0.12)
zLeaf  = 0.12;                   % height of the valve leaflets
zRoot  = 0.34;                   % top of the aortic root

H.c        = c;
H.atriaC   = [0 0 0.05];         % the atria squeeze about this point
H.valveTop = [0 0 zRoot];

% material rows: [Ambient Diffuse Specular SpecularExponent]
MUS = [0.30 0.80 0.25 18];       % moist muscle
VES = [0.30 0.70 0.40 30];       % vessel walls
TIS = [0.35 0.70 0.15  8];       % matt tissue
LEA = [0.30 0.55 0.10  8];       % valve leaflets

% colours
artery  = [0.52 0.06 0.08];
vein    = [0.30 0.18 0.38];
cLV     = [0.46 0.03 0.06];      % left ventricle muscle
cRV     = [0.66 0.17 0.16];      % right ventricle muscle (lighter)
cFat    = [0.92 0.76 0.42];      % fat along the grooves
cA      = [0.56 0.16 0.26];      % atria: thinner walls, lighter and more purple than the ventricles
wallOxy = [0.74 0.30 0.28];      % oxygenated vessel wall
wallDeo = [0.42 0.34 0.64];      % deoxygenated vessel wall

%% ---- small helpers (anonymous functions, so every file holds one function) ----
cl = @(x,a,b) min(max((x-a)/(b-a),0),1);
ss = @(x,a,b) cl(x,a,b).^2 .* (3 - 2*cl(x,a,b));              % smoothstep, 0 below a, 1 above b
nz = @(u,v,w) (sin(6.1*u+2.3*v+1.7*w+0.4) + sin(8.7*v-3.9*w+1.1*u+2.2) ...
             + sin(11.3*w+5.1*u-4.2*v+0.9))/3;                % smooth fixed pseudo-noise (no rand)
mk = @(par,X,Y,Z,col,m,al) surf(X,Y,Z,'Parent',par,'FaceColor',col,'EdgeColor','none', ...
        'FaceLighting','gouraud','AmbientStrength',m(1),'DiffuseStrength',m(2), ...
        'SpecularStrength',m(3),'SpecularExponent',m(4),'FaceAlpha',al);
mt = @(X,Y,Z,par,col,m) patch('XData',X,'YData',Y,'ZData',Z,'Parent',par,'FaceColor',col, ...
        'EdgeColor','none','FaceLighting','gouraud','AmbientStrength',m(1), ...
        'DiffuseStrength',m(2),'SpecularStrength',m(3));
% path through waypoints, evenly spread by chord length (smooth, shape-preserving)
chord = @(wp) [0; cumsum(sqrt(sum(diff(wp).^2,2)))];
vpath = @(wp,N) interp1(chord(wp)/max(chord(wp)), wp, linspace(0,1,N)', 'pchip');

%% ---- the hierarchy ----
H.heart = hgtransform('Parent',ax);                % level 1
H.tilt  = hgtransform('Parent',H.heart);           % level 2
H.atria = hgtransform('Parent',H.heart);           % level 2
H.ventricle = H.tilt;                              % the old name for the ventricle group, so older code still runs
% (H.aorta and H.valve are created at the end, so the see-through root is drawn last)

%% ---- ventricular mass: unit sphere, reshaped, then scaled by OUR matrices ----
% Own sphere grid so the seam (where the mesh edges meet) is at the BACK of the heart.
n  = 64;
th = pi/2 + linspace(0,2*pi,n+1);                  % row of longitudes
ph = linspace(-pi/2,pi/2,n+1)';                    % column of latitudes (bottom pole = apex, top = base)
cp = cos(ph);   cp([1 end]) = 0;                   % exact points at the two poles
ux = cp*cos(th);
uy = cp*sin(th);
uz = sin(ph)*ones(1,n+1);
ang = atan2(uy,ux);                                % squarer cross-section: superellipse, exponent 2.2
se  = (abs(cos(ang)).^2.2 + abs(sin(ang)).^2.2).^(-1/2.2);
ux  = ux.*se;
uy  = uy.*se;

ft   = 1 - taper*max(-uz,0).^1.5;                  % narrow toward a slightly pointed apex
bk   = 0.5 + 0.5*tanh(4*uy);                       % 0 at the front, 1 at the back
yf   = 1 - 0.28*bk;                                % flatten the back (the diaphragm side)
phiG = -1.30;                                      % direction of the interventricular groove
dG   = -ux*sin(phiG) + uy*cos(phiG);               % signed distance from the groove plane
fr   =  ux*cos(phiG) + uy*sin(phiG);               % how far along the groove direction
envG = ss(0.60-uz,0,0.25) .* ss(uz+0.97,0,0.20);   % groove runs from the top almost to the apex
maskG = ss(fr,0.3,0.7);                            % groove only on the front-facing side
dentG  = 0.045*exp(-(dG/0.10).^2) .* envG .* maskG;      % interventricular groove
dentAV = 0.035*exp(-((uz-0.33)/0.07).^2);                % atrioventricular groove (a ring)
u0 = [-0.55 -0.80 -0.10];
u0 = u0/norm(u0);
d2 = (ux-u0(1)).^2 + (uy-u0(2)).^2 + (uz-u0(3)).^2;
bumpRV = 0.07*exp(-d2/0.35);                             % right ventricle bulges (front, right)
rb = 0.008*nz(3*ux,3*uy,3*uz) + 0.004*nz(9*ux+1,9*uy,9*uz);   % tiny surface roughness
sc  = 1 - dentG - dentAV + bumpRV + rb;
uzc = uz - 0.28*ss(uz,0.2,1.0);                    % pull the top down (the atria sit there)

px = ux.*ft.*sc;
py = uy.*ft.*sc.*yf;
pz = uzc.*sc;
[VX,VY,VZ] = applyMatrix(mat_translate(c(1),c(2),c(3)) * mat_scale(rv(1),rv(2),rv(3)), px,py,pz);

H.X0 = VX;   H.Y0 = VY;   H.Z0 = VZ;               % rest shape (heart_update displaces it)
H.zb = max(VZ(:));                                 % height of the base (stays fixed during a beat)
Lv   = H.zb - min(VZ(:));                          % ventricle length
d    = (H.zb - VZ)/Lv;                             % 0 at the base, 1 at the apex
H.wr = ss(d,0,0.25);                               % squeeze weight: zero at the base
H.wt = ss(d,0,1.0);                                % twist weight:   zero at the base
H.pb = [0 0 H.zb];                                 % tilt pivot: the middle of the base

% colour at every vertex: muscle, lighter on the right ventricle and toward the apex,
% mottled, fat in the grooves, darker inside the grooves (fake ambient occlusion)
wRV  = 1./(1+exp(14*(dG+0.02))) .* (1-bk) .* ss(uz,-0.85,-0.4);
vari = 1 + 0.10*nz(4*ux,4*uy,4*uz);
pat  = 0.30 + 0.70*(0.5 + 0.5*nz(7*ux+1,7*uy,7*uz));
wF = max(exp(-(dG/0.13).^2).*envG.*maskG*0.8, exp(-((uz-0.33)/0.07).^2)*0.7);
wF = max(wF, 0.45*ss(uz,0.55,0.9)) .* pat;
wF = min(0.75*wF, 0.7);
apexL = 1 + 0.18*ss(-uz,0.1,1.0);
ao    = 1 - 5*(dentG + dentAV);
CV = zeros(n+1,n+1,3);
for k = 1:3
    mus = (cLV(k)*(1-wRV) + cRV(k)*wRV) .* vari;
    CV(:,:,k) = min(max((mus.*(1-wF) + cFat(k)*wF).*apexL.*ao, 0), 1);
end

H.sVent = surf(VX,VY,VZ,CV,'Parent',H.tilt,'FaceColor','interp','EdgeColor','none', ...
    'FaceLighting','gouraud','AmbientStrength',MUS(1),'DiffuseStrength',MUS(2), ...
    'SpecularStrength',MUS(3),'SpecularExponent',MUS(4));

[NX,NY,NZ] = heart_normals(VX,VY,VZ);              % rest normals: used to lift the coronaries off the surface

%% ---- coronary arteries and vein: paths on the ventricle grid, then a tube around each ----
% A path is a list of (row,column) positions on the grid; fractional values are fine.
rows = find(uz(:,1) > -0.92 & uz(:,1) < 0.50);
rows = rows(end:-1:1);                             % from the top down toward the apex
nr   = numel(rows);
gp   = [0.00 0.012; 0.12 0.010];                   % [offset from the groove, wobble] for artery, vein
PRI  = cell(9,1);   PCJ = cell(9,1);
jL   = zeros(nr,1);                                % column of the artery in every row
for g = 1:2
    cj = zeros(nr,1);
    for k = 1:nr
        i    = rows(k);
        cand = find(fr(i,:) > 0.3);
        [~,m] = min(abs(dG(i,cand) - (gp(g,1) + gp(g,2)*sin(0.55*(k-1)))));
        cj(k) = cand(m);
    end
    for pass = 1:3                                 % smooth the column choice so the path is not stepped
        cj(2:nr-1) = 0.25*cj(1:nr-2) + 0.5*cj(2:nr-1) + 0.25*cj(3:nr);
    end
    PRI{g} = double(rows);   PCJ{g} = cj;          % 1 = LAD, 2 = great cardiac vein
    if g == 1
        jL = cj;
    end
end
[~,i0] = min(abs(uz(:,1) - 0.33));                 % row of the atrioventricular groove
phi  = atan2(uy(i0,:),ux(i0,:));
cols = find(phi > -3.0 & phi < -1.45);             % right coronary artery: right side of the groove
[~,o] = sort(phi(cols),'descend');
cols = cols(o);
PRI{3} = i0*ones(numel(cols),1);   PCJ{3} = cols(:);
cols = find(phi > -1.15 & phi < 0.9);              % circumflex: left side of the groove
[~,o] = sort(phi(cols),'ascend');
cols = cols(o);
PRI{4} = i0*ones(numel(cols),1);   PCJ{4} = cols(:);
% marginal branches: leave the LAD at a chosen height, run diagonally and get thinner
% each row: [height uz, direction across (+1 right, -1 left), length]
br = [0.20 1 11;  -0.10 1 12;  -0.45 1 9;  0.10 -1 8;  -0.30 -1 7];
for b = 1:size(br,1)
    [~,kk] = min(abs(uz(rows,1) - br(b,1)));
    s  = (0:0.5:br(b,3)-1)';
    PRI{4+b} = min(max(rows(kk) - 0.45*s, 1), n+1);
    PCJ{4+b} = min(max(jL(kk) + br(b,2)*s, 1), n+1);
end
cr   = [0.013 0.008; 0.011 0.007; 0.013 0.008; 0.012 0.007; repmat([0.008 0.003],5,1)];   % tube radii
ccol = [artery; vein; artery; artery; repmat(artery,5,1)];
H.cor = cell(9,1);
for k = 1:9
    ri = PRI{k};   cj = PCJ{k};   N = numel(ri);
    i0r = min(floor(ri),n);                        % grid cell holding each point (n = rows - 1)
    j0r = min(floor(cj),n);
    fi  = ri - i0r;   fj = cj - j0r;
    t.i00 = i0r + (j0r-1)*(n+1);   t.i10 = i0r+1 + (j0r-1)*(n+1);
    t.i01 = i0r + j0r*(n+1);       t.i11 = i0r+1 + j0r*(n+1);
    t.w00 = (1-fi).*(1-fj);   t.w10 = fi.*(1-fj);   t.w01 = (1-fi).*fj;   t.w11 = fi.*fj;
    t.r   = linspace(cr(k,1),cr(k,2),N)';
    smp = @(A) A(t.i00).*t.w00 + A(t.i10).*t.w10 + A(t.i01).*t.w01 + A(t.i11).*t.w11;
    Pc  = [smp(VX)+smp(NX).*t.r, smp(VY)+smp(NY).*t.r, smp(VZ)+smp(NZ).*t.r];   % sit one radius proud
    if k <= 4
        sd = 12;
    else
        sd = 8;
    end
    [gx,gy,gz] = heart_tube(Pc,t.r,sd);
    t.Ox = gx - repmat(Pc(:,1),1,sd+1);            % tube shape relative to its path
    t.Oy = gy - repmat(Pc(:,2),1,sd+1);
    t.Oz = gz - repmat(Pc(:,3),1,sd+1);
    t.h  = mk(H.tilt,gx,gy,gz,ccol(k,:),VES,1);
    H.cor{k} = t;
    clear t
end

%% ---- atria: two atria and two auricles (spheres squashed with our matrices) ----
% each row: [x y z   rx ry rz   yaw   tip]   tip = 1 makes a flattened triangular flap (auricle)
parts = [-0.40 -0.02  0.02  0.30 0.22 0.22   0.00  0;      % right atrium
          0.10  0.30  0.08  0.36 0.19 0.21   0.00  0;      % left atrium (behind the heart)
         -0.22 -0.26  0.14  0.24 0.07 0.15  -0.55  1;      % right auricle, curls forward around the aortic root
          0.52 -0.20  0.24  0.24 0.08 0.14  -0.75  1];     % left auricle, beside the pulmonary trunk
[sx,sy,sz] = sphere(40);
H.sAtria = gobjects(size(parts,1),1);
for q = 1:size(parts,1)
    pos = parts(q,1:3);
    rad = parts(q,4:6);
    if parts(q,8) == 1
        szz = sz.*(1 - 0.6*(sx+1)/2);              % narrows toward the tip
    else
        szz = sz;
    end
    Mq  = mat_translate(pos(1),pos(2),pos(3)) * mat_rotz(parts(q,7)) * mat_scale(rad(1),rad(2),rad(3));
    [Xa,Ya,Za] = applyMatrix(Mq,sx,sy,szz);
    [Na,Nb,Nc] = heart_normals(Xa,Ya,Za);
    wFa = 0.55*ss(-sz,0.2,0.9) .* (0.4 + 0.6*(0.5 + 0.5*nz(5*sx+pos(1)*9,5*sy,5*sz+2)));
    vA  = 1 + 0.12*nz(4*sx+pos(2)*7,4*sy,4*sz);
    CA  = zeros(size(sx,1),size(sx,2),3);
    for k = 1:3
        CA(:,:,k) = min(max(cA(k)*vA.*(1-wFa) + cFat(k)*wFa, 0), 1);
    end
    H.sAtria(q) = surf(Xa,Ya,Za,CA,'Parent',H.atria,'FaceColor','interp','EdgeColor','none', ...
        'FaceLighting','gouraud','VertexNormals',cat(3,Na,Nb,Nc),'AmbientStrength',MUS(1), ...
        'DiffuseStrength',MUS(2),'SpecularStrength',MUS(3),'SpecularExponent',MUS(4));
end

%% ---- great vessels: tubes along splines with parallel-transport frames (see heart_tube) ----
aoWp = [0 0 0.30;  0 0 0.50;  0.02 0.04 0.66;  0.10 0.12 0.80;  0.26 0.20 0.84; ...
        0.40 0.26 0.74;  0.46 0.28 0.52;  0.47 0.28 0.26];     % up, over the pulmonary artery, down behind
aoC = vpath(aoWp,60);
b1  = aoC(floor(0.33*59)+1,:);                     % the three arch branches start on the arch centreline
b2  = aoC(floor(0.45*59)+1,:);
b3  = aoC(floor(0.57*59)+1,:);
% rows: name, waypoints, points, radius at start, radius at end, wall colour, sides, swells with the beat, blood
vs = { ...
 'aorta',           aoWp,                                     60, 0.12,  0.10,  wallOxy, 24, 1, 'oxy'; ...
 'brachiocephalic', [b1; b1+[0 0 0.12]; b1+[-0.02 0 0.50]],   16, 0.065, 0.055, wallOxy, 16, 0, 'oxy'; ...
 'lcarotid',        [b2; b2+[0 0 0.12]; b2+[0.00 0 0.48]],    16, 0.065, 0.055, wallOxy, 16, 0, 'oxy'; ...
 'lsubclavian',     [b3; b3+[0 0 0.12]; b3+[0.05 0 0.44]],    16, 0.065, 0.055, wallOxy, 16, 0, 'oxy'; ...
 'trunk',           [0.20 -0.18 0.02; 0.24 -0.15 0.20; 0.30 -0.09 0.36; 0.36 0 0.48], ...
                                                              28, 0.115, 0.100, wallDeo, 24, 1, 'deoxy'; ...
 'lpa',             [0.36 0 0.48; 0.55 0.10 0.50; 0.82 0.22 0.48], ...
                                                              20, 0.085, 0.075, wallDeo, 24, 0, 'deoxy'; ...
 'rpa',             [0.36 0 0.48; 0.20 0.20 0.50; 0 0.32 0.50; -0.30 0.32 0.48; -0.58 0.32 0.46], ...
                                                              28, 0.085, 0.075, wallDeo, 24, 0, 'deoxy'; ...
 'svc',             [-0.40 0 0; -0.41 0 0.30; -0.42 0.02 0.62], ...
                                                              20, 0.105, 0.105, wallDeo, 24, 0, 'deoxy'; ...
 'ivc',             [-0.34 0.10 -0.12; -0.36 0.30 -0.32; -0.38 0.36 -0.70; -0.40 0.38 -1.00], ...
                                                              24, 0.125, 0.125, wallDeo, 24, 0, 'deoxy'; ...
 'pv1',             [0.30 0.28 0.12; 0.55 0.36 0.20; 0.80 0.42 0.24],     14, 0.07, 0.07, wallOxy, 16, 0, 'oxy'; ...
 'pv2',             [0.30 0.30 -0.02; 0.56 0.40 -0.06; 0.82 0.46 -0.08],  14, 0.07, 0.07, wallOxy, 16, 0, 'oxy'; ...
 'pv3',             [-0.02 0.30 0.12; -0.20 0.40 0.20; -0.42 0.48 0.24],  14, 0.07, 0.07, wallOxy, 16, 0, 'oxy'; ...
 'pv4',             [-0.02 0.30 -0.02; -0.22 0.42 -0.06; -0.44 0.50 -0.08], 14, 0.07, 0.07, wallOxy, 16, 0, 'oxy'};
nv = size(vs,1);
H.caps  = gobjects(nv,1);
H.swell = cell(0,1);                               % the vessels whose radius follows the beat
for v = 1:nv
    nm = vs{v,1};   wp = vs{v,2};   N = vs{v,3};   sd = vs{v,7};
    pt = vpath(wp,N);
    rr = linspace(vs{v,4},vs{v,5},N)';
    [gx,gy,gz] = heart_tube(pt,rr,sd);
    hS = mk(H.heart,gx,gy,gz,vs{v,6},VES,1);
    tg = pt(end,:) - pt(end-1,:);
    H.anchor.(nm) = struct('point',pt(end,:),'tangent',tg/norm(tg),'radius',vs{v,5},'blood',vs{v,9});
    H.caps(v) = mt(gx(end,1:end-1),gy(end,1:end-1),gz(end,1:end-1),H.heart,[0.30 0.05 0.08],VES);
    if vs{v,8} == 1
        Cx = repmat(pt(:,1),1,sd+1);   Cy = repmat(pt(:,2),1,sd+1);   Cz = repmat(pt(:,3),1,sd+1);
        w = struct('h',hS,'cap',H.caps(v),'Cx',Cx,'Cy',Cy,'Cz',Cz,'Ox',gx-Cx,'Oy',gy-Cy,'Oz',gz-Cz, ...
            'A',repmat(linspace(1,0.3,N)',1,sd+1));   % swelling dies away along the vessel
        H.swell{end+1,1} = w;
    end
end

%% ---- aortic root (created last, see-through) with the valve ring and three leaflets ----
H.aorta = hgtransform('Parent',H.heart);           % level 2

[tx,ty,tz] = heart_tube([0 0 0.085; 0 0 0.12], 0.135, 28);
H.sRing = mk(H.aorta,tx,ty,tz,[0.80 0.64 0.54],TIS,1);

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
H.sRoot = mk(H.aorta,tx,ty,tz,[0.82 0.52 0.50],TIS,0.30);

%% ---- where the middle of the ventricles ends up after the tilt (aim the camera here) ----
Mt  = mat_translate(H.pb(1),H.pb(2),H.pb(3)) * mat_roty(-H.tiltDeg(1)*pi/180) ...
    * mat_rotx(-H.tiltDeg(2)*pi/180) * mat_translate(-H.pb(1),-H.pb(2),-H.pb(3));
cen = Mt*[mean(VX(:)); mean(VY(:)); mean(VZ(:)); 1];
H.centroid = cen(1:3)';

heart_update(H,0,0,false);                         % start at rest
end