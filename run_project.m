function run_project()
% RUN_PROJECT  Beating heart and circulation inside a standing skeleton.
%
% Models: Male Human Skeleton - ZBrush - Anatomy Study by Ruslan Gadzhiev (CC Attribution)
%         Realistic Human Lungs by neshallads, Sketchfab (CC BY 4.0)
%         Digestive System (credit: ADD SOURCE AND LICENCE)
% Controls: 1-4 heart-rate presets, z zoom, b skeleton display, l lungs display,
%           g digestive system display,
%           v see-through heart (cut-away), f blood flow view, e/s beat timing,
%           p projection, c next camera view (6), o slow orbit, i info overlay,
%           n next fact, and the BPM slider.

close all;
earlyFlag = false;
skipFlag = false;
persp = true;
xray = false;          % v key: see-through heart shows the valve and root inside
flowView = false;      % f key: see-through vessels with blood streaming inside
camIdx = 1;
hLight = [];
skeletonMode = 1;
lungMode = 1;
gutMode = 1;
breathPhase = 0;
panMode = false;
zoomedIn = false;
autoOrbit = false;
orbitSpeed = 30;          % degrees per second for the o turntable
orbitVel = 0;             % current spin speed; eases toward orbitSpeed or 0
orbitEase = 3;            % higher = reaches full speed sooner
orbitDt = 1/20;
camMoveTime = 0.8;        % seconds for a smooth move between views
camBlend = 1;             % 0..1 progress of the current move (1 = still)
camFrom = [];
camGoal = [];
bpmPresets = [65 75 125 165];
bg = [0.16 0.17 0.19];
heartCenter = [0.05 -0.035 0.76];

fig = figure('Name','Beating Heart and Circulation','NumberTitle','off', ...
    'Color',bg,'Position',[80 50 1100 700],'WindowKeyPressFcn',@onKey, ...
    'WindowScrollWheelFcn',@onScroll);
ax = axes('Parent',fig,'Position',[0.02 0.12 0.64 0.84],'Color',bg);
hold(ax,'on');
axis(ax,[-1.3 1.3 -1.35 1.35 -2.35 2.35]);
daspect(ax,[1 1 1]);
axis(ax,'vis3d');
axis(ax,'off');

S = loadSkeleton(ax);
H = build_heart(ax);
H.heartScale = 0.075*S.Height/2.2;
V = makeVessel(H,ax,H.heartScale,heartCenter,S.Vertices);
H.systemicPulse = V.pulse;
heartMatrix = heartAssemblyMatrix(H,heartCenter);
heart_update(H,0,0,false,heartMatrix);
L = build_lungs(ax,S,heartCenter);
lungs_update(L,0);
D = build_digestive(ax,S,heartCenter);
% Themed backdrop with live counters, colour key and facts.  It goes to the back
% so the 3-D scene draws over it, and the 3-D axes becomes see-through.
B = build_background(fig,D.palette);
uistack(B.ax,'bottom');
set(ax,'Color','none');
set(fig,'CurrentAxes',ax);
infoOn = true;

% Blood cells use the same parent transform as the heart and vessel tree.
[cellX,cellY,cellZ] = sphere(4);
cellX = 0.018*cellX;
cellY = 0.018*cellY;
cellZ = 0.018*cellZ;
hBlood = cell(numel(V.routes),1);
flowPhase = zeros(numel(V.routes),1);
for routeIdx = 1:numel(V.routes)
    route = V.routes{routeIdx};
    handles = gobjects(route.Count,1);
    for cellIdx = 1:route.Count
        u = (cellIdx-1)/route.Count;
        pos = interp1(route.u,route.P,u);
        M = heartMatrix*mat_translate(pos(1),pos(2),pos(3));
        [X,Y,Z] = applyMatrix(M,cellX,cellY,cellZ);
        handles(cellIdx) = surf(ax,X,Y,Z,'FaceColor',route.Color, ...
            'EdgeColor','none','FaceLighting','gouraud','SpecularStrength',0.45);
    end
    hBlood{routeIdx} = handles;
end
F = buildBloodFlow(V,H);

% Camera presets. z is up and the body faces -y. The views come from different
% sides and heights so the ribs, lungs and heart are seen to sit at different depths.
camTarget = [0 0 0];
cams(1).pos = [0.8 -8.2 0.65];   cams(1).tgt = camTarget;   cams(1).va = 31;   % front
cams(2).pos = [-1.6 -8.0 0.75];  cams(2).tgt = camTarget;   cams(2).va = 33;   % front, slightly left
cams(3).pos = [-5.6 -5.8 2.4];   cams(3).tgt = [0 0 0.15];  cams(3).va = 32;   % three-quarter
cams(4).pos = [-8.2 -0.4 0.7];   cams(4).tgt = camTarget;   cams(4).va = 31;   % side (left)
cams(5).pos = [1.6 -5.2 5.6];    cams(5).tgt = [0 0 0.45];  cams(5).va = 30;   % high angle on the chest
cams(6).pos = heartCenter+[-1.05 -1.15 0.6]; cams(6).tgt = heartCenter; cams(6).va = 22;   % heart close-up, oblique
closeCam.pos = heartCenter+[0.35 -1.35 0.12]; closeCam.tgt = heartCenter; closeCam.va = 18;   % z close-up
camproj(ax,'perspective');
applyCam(cams(1));
light('Parent',ax,'Position',[0 -2 6],'Style','infinite','Color',[1.0 0.94 0.82]);
light('Parent',ax,'Position',[-4 -1 1],'Style','infinite','Color',[0.72 0.80 0.92]);
light('Parent',ax,'Position',[2 4 3],'Style','infinite','Color',[0.84 0.90 1.0]);
lighting(ax,'gouraud');
setDragMode(false);
flowNote = text(B.ax,0.47,0.555,{'BLOOD FLOW', ...
    'bright red = oxygen-rich', 'dark purple = oxygen-poor', ...
    'Arteries surge out of the heart on', 'every beat; veins drain steadily back.'}, ...
    'Color',[0.95 0.80 0.80],'FontSize',9.5,'VerticalAlignment','top','Visible','off');

N = 300;
ecgBuf = zeros(1,N);
ax2 = axes('Parent',fig,'Position',[0.69 0.55 0.29 0.35], ...
    'Color',[0.025 0.035 0.04],'XColor',[0.45 0.55 0.55], ...
    'YColor',[0.45 0.55 0.55],'XTick',1:50:N, ...
    'YTick',[-0.5 0 0.5 1.0],'Box','on');
hold(ax2,'on');
hECG = plot(ax2,1:N,ecgBuf,'Color',[0.10 1.00 0.36],'LineWidth',2);
ylim(ax2,[-0.6 1.3]);
xlim(ax2,[1 N]);
grid(ax2,'on');
set(ax2,'GridColor',[0.12 0.20 0.17],'GridAlpha',0.75);
title(ax2,'ECG','Color',[0.92 0.94 0.96],'FontWeight','bold');

hemoPanel = uipanel(fig,'Title','HEMODYNAMICS','FontSize',9,'FontWeight','bold', ...
    'Units','normalized','Position',[0.69 0.39 0.29 0.13], ...
    'BackgroundColor',[0.10 0.12 0.15],'ForegroundColor',[0.70 0.88 0.82]);
hemoText = uicontrol(hemoPanel,'Style','text','Units','normalized', ...
    'Position',[0.05 0.04 0.90 0.79],'BackgroundColor',[0.10 0.12 0.15], ...
    'ForegroundColor',[0.88 0.91 0.92],'HorizontalAlignment','left', ...
    'FontSize',9,'String','Phase: Diastole\nStroke Volume: 70 mL\nCardiac Output: 4.6 L/min');
strokeVolume = 70;

sld = uicontrol(fig,'Style','slider','Min',40,'Max',180,'Value',65, ...
    'Units','normalized','Position',[0.08 0.055 0.52 0.04]);
lbl = text(B.ax,0.34,0.12,'Heart rate: 65 bpm','HorizontalAlignment','center', ...
    'Color',[0.92 0.94 0.96],'FontSize',12);
keyPanel = uipanel(fig,'Title','CONTROLS','FontSize',10,'FontWeight','bold', ...
    'Units','normalized','Position',[0.69 0.02 0.29 0.36], ...
    'BackgroundColor',[0.10 0.12 0.15],'ForegroundColor',[0.70 0.88 0.82]);
uicontrol(keyPanel,'Style','text','Units','normalized','Position',[0.06 0.04 0.90 0.88], ...
    'BackgroundColor',[0.10 0.12 0.15],'ForegroundColor',[0.82 0.86 0.87], ...
    'HorizontalAlignment','left','FontSize',9, ...
    'String',sprintf(['1-4   Rest / normal / brisk / sprint\n' ...
    'z   Full skeleton / heart close-up\nb   Bone alpha: 0.45 / 0.15 / 0.95 / 0\n' ...
    'l   Lungs: see-through / solid / hidden\n' ...
    'g   Digestive: see-through / solid / hidden\n' ...
    'v   See-through heart (cut-away)\n' ...
    'f   Blood flow in the vessels\n' ...
    'e / s   Early / skip beat\np / c / o   Projection / camera / orbit\n' ...
    'i / n   Info overlay / next fact\n' ...
    'Slider   Heart rate\nDrag   Orbit; wheel   Zoom\nm   Toggle pan drag']));

tSince = 0;
due = 1;
clk = tic;
while ishghandle(fig)
    dt = min(toc(clk),0.1);
    clk = tic;
    bpm = get(sld,'Value');
    % Smooth camera move (c and z): swing around the target, not straight through it.
    if camBlend < 1
        camBlend = min(1,camBlend+dt/camMoveTime);
        blendCam(camFrom,camGoal,camBlend);
    else
        target = orbitSpeed*autoOrbit;                    % 0 when the orbit is off
        orbitVel = orbitVel + (target-orbitVel)*min(1,orbitEase*dt);
        if abs(orbitVel) > 0.01
            camorbit(ax,orbitVel*dt,0,'data',[0 0 1]);   % turntable around the vertical axis
        end
    end
    if ~isempty(hLight) && isvalid(hLight)
        camlight(hLight,'headlight');   % the headlight stays on the camera as it moves
    end

    interval = 60/bpm;
    tSince = tSince+dt;
    if earlyFlag
        tSince = 0;
        due = 1;
        earlyFlag = false;
    elseif tSince >= due*interval
        if skipFlag
            skipFlag = false;
            due = due+1;
        else
            tSince = 0;
            due = 1;
        end
    end

    beatScale = max(1,bpm/90);
    beatTime = tSince*beatScale;
    pulse = exp(-((beatTime-0.19)/0.05)^2);
    atrialPulse = exp(-((beatTime-0.05)/0.04)^2);
    heartMatrix = heartAssemblyMatrix(H,heartCenter);
    heart_update(H,pulse,atrialPulse,xray,heartMatrix);

    % Breathing speeds up with the heart rate: 12 breaths/min at rest, about 27 at 165 bpm.
    breathRate = min(max(12+0.15*(bpm-65),10),30);
    breathPhase = mod(breathPhase+dt*breathRate/60,1);
    breathLevel = 0.5-0.5*cos(2*pi*breathPhase);
    lungs_update(L,breathLevel);
    B = background_update(B,dt,tSince,pulse,breathPhase,breathLevel,strokeVolume);
    if gutMode < 3
        D = digestive_update(D,dt);
    end

    if flowView
        F = updateBloodFlow(F,dt,bpm,pulse);
    end
    for routeIdx = 1:numel(V.routes)*~flowView   % old one-cell markers only outside flow view
        route = V.routes{routeIdx};
        flowPhase(routeIdx) = mod(flowPhase(routeIdx)+dt*(bpm/60)*0.18*(0.6+pulse),1);
        offsets = (0:route.Count-1)'/route.Count;
        positions = interp1(route.u,route.P,mod(flowPhase(routeIdx)+offsets,1));
        handles = hBlood{routeIdx};
        for cellIdx = 1:route.Count
            M = heartMatrix*mat_translate(positions(cellIdx,1), ...
                positions(cellIdx,2),positions(cellIdx,3));
            [X,Y,Z] = applyMatrix(M,cellX,cellY,cellZ);
            set(handles(cellIdx),'XData',X,'YData',Y,'ZData',Z);
        end
    end

    nsub = 3;
    samples = max(0,beatTime-beatScale*dt*(nsub-1:-1:0)/nsub);
    ecgBuf = [ecgBuf(nsub+1:end),ecgWave(samples)];
    set(hECG,'YData',ecgBuf);
    if atrialPulse >= 0.25
        phase = 'Atrial Systole';
    elseif pulse >= 0.25
        phase = 'Ventricular Systole';
    else
        phase = 'Diastole';
    end
    set(hemoText,'String',sprintf('Phase: %s\nStroke Volume: %d mL\nCardiac Output: %.1f L/min', ...
        phase,strokeVolume,bpm*strokeVolume/1000));
    viewTag = '';
    if xray
        viewTag = [viewTag '     [SEE-THROUGH HEART]'];
    end
    if flowView
        viewTag = [viewTag '     [BLOOD FLOW]'];
    end
    set(lbl,'String',sprintf('Heart rate: %d bpm     Breathing: %d /min%s', ...
        round(bpm),round(breathRate),viewTag));
    drawnow limitrate;
end

    function onKey(~,evt)
        switch evt.Key
            case '1'
                set(sld,'Value',bpmPresets(1));
            case '2'
                set(sld,'Value',bpmPresets(2));
            case '3'
                set(sld,'Value',bpmPresets(3));
            case '4'
                set(sld,'Value',bpmPresets(4));
            case 'z'
                zoomedIn = ~zoomedIn;
                if zoomedIn
                    moveCamTo(closeCam);
                else
                    moveCamTo(cams(camIdx));
                end
            case 'b'
                skeletonMode = mod(skeletonMode,4)+1;
                applySkeletonMode();
            case 'l'
                lungMode = mod(lungMode,3)+1;
                if lungMode == 1
                    set(L.Patch,'Visible','on');
                    set(L.Patch(1:2),'FaceAlpha',L.alpha);
                    set(L.Patch(3),'FaceAlpha',min(1,L.alpha+0.35));
                elseif lungMode == 2
                    set(L.Patch,'Visible','on','FaceAlpha',0.85);
                else
                    set(L.Patch,'Visible','off');
                end
            case 'g'
                gutMode = mod(gutMode,3)+1;
                if gutMode == 1
                    set(D.Patch,'Visible','on','FaceAlpha',D.alpha);
                elseif gutMode == 2
                    set(D.Patch,'Visible','on','FaceAlpha',0.95);
                else
                    set(D.Patch,'Visible','off');
                end
            case 'i'
                infoOn = ~infoOn;
                set(B.info,'Visible',matlab.lang.OnOffSwitchState(infoOn));
            case 'n'
                B.factT = max(B.factT,B.factPeriod-B.fade);   % fade out now
            case 'v'
                xray = ~xray;
            case 'f'
                flowView = ~flowView;
                setFlowView(flowView);
            case 'e'
                earlyFlag = true;
            case 's'
                skipFlag = true;
            case 'p'
                persp = ~persp;
                if persp
                    camproj(ax,'perspective');
                else
                    camproj(ax,'orthographic');
                end
            case 'c'
                camIdx = mod(camIdx,numel(cams))+1;
                zoomedIn = false;
                moveCamTo(cams(camIdx));
            case 'o'
                autoOrbit = ~autoOrbit;
            case 'm'
                panMode = ~panMode;
                setDragMode(panMode);
        end
    end

    function applySkeletonMode()
        % Flow view hides the bones; the b setting comes back when it is turned off.
        if flowView
            set(S.Patch,'Visible','off');
        elseif skeletonMode == 1
            set(S.Patch,'Visible','on','FaceAlpha',0.45);
        elseif skeletonMode == 2
            set(S.Patch,'Visible','on','FaceAlpha',0.15);
        elseif skeletonMode == 3
            set(S.Patch,'Visible','on','FaceAlpha',0.95);
        else
            set(S.Patch,'FaceAlpha',0);
            set(S.Patch,'Visible','off');
        end
    end

    function setFlowView(on)
        % Flow view turns the vessel walls into glass and hides the skeleton so the
        % blood inside shows.
        applySkeletonMode();
        oldCells = vertcat(hBlood{:});
        if on
            set(V.tubes,'FaceAlpha',0.18);
            set(oldCells,'Visible','off');
            set([F.route.h],'Visible','on');
            set(flowNote,'Visible','on');
        else
            set(V.tubes,'FaceAlpha',0.95);
            set(oldCells,'Visible','on');
            set([F.route.h],'Visible','off');
            set(flowNote,'Visible','off');
        end
    end

    function setDragMode(usePan)
        % Mouse drag = orbit (or pan after m) through the axes' own interactions.
        % We avoid rotate3d/pan: those are figure "modes" that take over the
        % keyboard and send every key press to the Command Window.
        if usePan
            ax.Interactions = panInteraction;
        else
            ax.Interactions = rotateInteraction;
        end
        enableDefaultInteractivity(ax);
        if ~isempty(ax.Toolbar)
            ax.Toolbar.Visible = 'off';   % its buttons would switch the modes back on
        end
    end

    function onScroll(~,evt)
        factor = 1.12^evt.VerticalScrollCount;
        if persp
            camva(ax,min(max(camva(ax)*factor,4),55));
        else
            target = camtarget(ax);
            position = campos(ax);
            campos(ax,target+(position-target)*factor);
        end
    end

    function applyCam(cam)
        campos(ax,cam.pos);
        camtarget(ax,cam.tgt);
        camva(ax,cam.va);
        camup(ax,[0 0 1]);
        if ~isempty(hLight) && isvalid(hLight)
            delete(hLight);
        end
        hLight = camlight(ax,'headlight');
    end

    function moveCamTo(cam)
        % Start a smooth move from wherever the camera is now (even after a drag).
        camFrom.pos = campos(ax);
        camFrom.tgt = camtarget(ax);
        camFrom.va = camva(ax);
        camGoal = cam;
        camBlend = 0;
        camup(ax,[0 0 1]);
    end

    function blendCam(a,b,t)
        s = t*t*(3-2*t);                          % ease in and out
        tgt = (1-s)*a.tgt+s*b.tgt;
        offA = a.pos-a.tgt;
        offB = b.pos-b.tgt;
        dist = (1-s)*norm(offA)+s*norm(offB);
        dir = (1-s)*offA/norm(offA)+s*offB/norm(offB);
        if norm(dir) < 1e-3                       % views almost opposite: fall back to a straight move
            pos = (1-s)*a.pos+s*b.pos;
        else
            pos = tgt+dist*dir/norm(dir);
        end
        campos(ax,pos);
        camtarget(ax,tgt);
        camva(ax,(1-s)*a.va+s*b.va);
    end
end

function F = buildBloodFlow(V,H)
% BUILDBLOODFLOW One marker cloud per vessel, drawn in the heart's frame (H.heart) so it
% follows the heart transform. Each blood cell keeps a fixed spot across the vessel
% section and slides along the centreline, so a vessel fills with a moving stream.
oxyColor = [1.00 0.12 0.10];
deoxyColor = [0.45 0.06 0.38];
nRoutes = numel(V.routes);
lengths = cellfun(@(r) r.Length,V.routes);
meanRadius = cellfun(@(r) mean(r.R),V.routes);
spacing = sum(lengths)/1100;            % about 1100 blood cells in the whole body
F.baseSpeed = lengths(1)/1.4;           % aorta (route 1) is crossed in ~1.4 s at 65 bpm
F.maxRadius = max(meanRadius);
route = struct('h',{},'P',{},'u',{},'N1',{},'N2',{},'R',{},'Length',{}, ...
    'Offsets',{},'A',{},'B',{},'Phase',{},'Pulsatile',{},'SizeFactor',{});
for k = 1:nRoutes
    r = V.routes{k};
    P = r.P;
    n = size(P,1);
    T = [P(2,:)-P(1,:); P(3:n,:)-P(1:n-2,:); P(n,:)-P(n-1,:)];
    T = T./max(vecnorm(T,2,2),eps);
    ref = repmat([0 0 1],n,1);
    steep = abs(T(:,3)) > 0.9;
    ref(steep,:) = repmat([1 0 0],nnz(steep),1);
    N1 = cross(T,ref,2);
    N1 = N1./max(vecnorm(N1,2,2),eps);
    N2 = cross(T,N1,2);

    % Veins lie in front of their arteries in the default view, so their blood is drawn
    % smaller and a little sparser to leave the arterial stream visible behind it.
    if r.Pulsatile
        density = 1;
        markerScale = 1;
    else
        density = 0.65;
        markerScale = 0.7;
    end
    count = max(6,round(density*r.Length/spacing));
    angle = 2*pi*rand(count,1);
    spread = 0.6*sqrt(rand(count,1));
    if r.Oxygenated
        color = oxyColor;
    else
        color = deoxyColor;
    end
    sizeFactor = meanRadius(k)/F.maxRadius;
    h = line('Parent',H.heart,'XData',P(:,1),'YData',P(:,2),'ZData',P(:,3), ...
        'LineStyle','none','Marker','o','MarkerSize',markerScale*(2.5+5*sqrt(sizeFactor)), ...
        'MarkerFaceColor',color,'MarkerEdgeColor',0.55*color,'Visible','off', ...
        'PickableParts','none');
    route(k) = struct('h',h,'P',P,'u',r.u,'N1',N1,'N2',N2,'R',r.R, ...
        'Length',r.Length,'Offsets',((0:count-1)'+0.8*rand(count,1))/count, ...
        'A',spread.*cos(angle),'B',spread.*sin(angle),'Phase',0, ...
        'Pulsatile',r.Pulsatile,'SizeFactor',sizeFactor);
end
F.route = route;
end

function F = updateBloodFlow(F,dt,bpm,pulse)
% Arterial blood jumps forward on each ventricular contraction and coasts between
% beats; venous blood returns at a steady pace. Narrow branches run slower.
rate = bpm/65;
for k = 1:numel(F.route)
    s = F.route(k);
    if s.Pulsatile
        surge = 0.40+5.5*pulse;
    else
        surge = 0.85;
    end
    speed = F.baseSpeed*rate*surge*(0.45+0.55*s.SizeFactor);
    s.Phase = mod(s.Phase+dt*speed/s.Length,1);
    u = mod(s.Phase+s.Offsets,1);
    P = interp1(s.u,s.P,u);
    N1 = interp1(s.u,s.N1,u);
    N2 = interp1(s.u,s.N2,u);
    R = interp1(s.u,s.R,u);
    pos = P+R.*(s.A.*N1+s.B.*N2);
    set(s.h,'XData',pos(:,1),'YData',pos(:,2),'ZData',pos(:,3));
    F.route(k).Phase = s.Phase;
end
end

function M = heartAssemblyMatrix(H,center)
M = mat_translate(center(1),center(2),center(3))*mat_scale(H.heartScale) ...
    *mat_translate(-H.centroid(1),-H.centroid(2),-H.centroid(3));
end

function S = loadSkeleton(ax)
meshPath = fullfile(fileparts(mfilename('fullpath')),'skeleton.stl');
if ~exist(meshPath,'file')
    error('run_project:MissingSkeleton','Could not find skeleton.stl at %s.',meshPath);
end
mesh = stlread(meshPath);
if isa(mesh,'triangulation')
    faces = mesh.ConnectivityList;
    vertices = mesh.Points;
elseif isstruct(mesh) && isfield(mesh,'ConnectivityList') && isfield(mesh,'Points')
    faces = mesh.ConnectivityList;
    vertices = mesh.Points;
elseif isstruct(mesh) && isfield(mesh,'faces') && isfield(mesh,'vertices')
    faces = mesh.faces;
    vertices = mesh.vertices;
else
    error('run_project:UnsupportedSkeleton','stlread returned an unsupported skeleton mesh.');
end
faces = double(faces);
vertices = double(vertices);
if size(faces,2) ~= 3 || size(vertices,2) ~= 3 || isempty(faces) || isempty(vertices) ...
        || any(~isfinite(faces(:))) || any(~isfinite(vertices(:))) ...
        || any(faces(:) < 1) || any(faces(:) ~= fix(faces(:))) ...
        || max(faces(:)) > size(vertices,1)
    error('run_project:InvalidSkeleton','skeleton.stl must contain nonempty triangular geometry.');
end
if size(faces,1) > 30000
    [faces,vertices] = reducepatch(faces,vertices,30000/size(faces,1));
end
lo = min(vertices,[],1);
hi = max(vertices,[],1);
span = hi-lo;
if span(3) >= max(span(1:2))
    orient = mat_rotx(0)*mat_roty(0)*mat_rotz(0);
elseif span(2) >= span(1)
    orient = mat_rotx(pi/2)*mat_roty(0)*mat_rotz(0);
else
    orient = mat_rotx(0)*mat_roty(-pi/2)*mat_rotz(0);
end
[x,y,z] = applyMatrix(orient,vertices(:,1),vertices(:,2),vertices(:,3));
vertices = [x(:),y(:),z(:)];
lo = min(vertices,[],1);
hi = max(vertices,[],1);
center = (lo+hi)/2;
height = hi(3)-lo(3);
if ~isfinite(height) || height <= eps
    error('run_project:InvalidSkeletonHeight','skeleton.stl has no usable vertical extent.');
end
S.Height = 4.2;
normalization = mat_scale(S.Height/height)*mat_translate(-center(1),-center(2),-center(3));
[x,y,z] = applyMatrix(normalization,vertices(:,1),vertices(:,2),vertices(:,3));
vertices = [x(:),y(:),z(:)];
S.Vertices = vertices;
S.Patch = patch('Parent',ax,'Faces',faces,'Vertices',vertices, ...
    'FaceColor',[0.95 0.93 0.88],'FaceAlpha',0.45,'EdgeColor','none', ...
    'FaceLighting','gouraud','AmbientStrength',0.45,'DiffuseStrength',0.75, ...
    'SpecularStrength',0.25,'BackFaceLighting','unlit');
end
