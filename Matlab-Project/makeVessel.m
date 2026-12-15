function V = makeVessel(H,ax,heartScale,heartCenter,skeletonVertices)
% MAKEVESSEL Build major systemic and pulmonary vessels around the heart and skeleton.

if nargin < 5 || size(skeletonVertices,2) ~= 3 || isempty(skeletonVertices) ...
        || any(~isfinite(skeletonVertices(:)))
    error('makeVessel:InvalidSkeletonVertices', ...
        'Pass the finite, transformed skeleton vertices from loadSkeleton.');
end
if ~isscalar(heartScale) || ~isfinite(heartScale) || heartScale <= 0
    error('makeVessel:InvalidHeartScale','Heart scale must be a positive finite scalar.');
end
skeletonVertices = double(skeletonVertices);
artery = [0.86 0.12 0.14];
vein = [0.16 0.38 0.85];
localMap = mat_translate(H.centroid(1),H.centroid(2),H.centroid(3)) ...
    *mat_scale(1/heartScale)*mat_translate(-heartCenter(1),-heartCenter(2),-heartCenter(3));

if isfield(H,'vessel')
    names = fieldnames(H.vessel);
    for k = 1:numel(names)
        if isfield(H.vessel.(names{k}),'h') && isgraphics(H.vessel.(names{k}).h)
            set(H.vessel.(names{k}).h,'Visible','off');
        end
    end
end
if isfield(H,'caps')
    for k = 1:numel(H.caps)
        if isgraphics(H.caps(k))
            set(H.caps(k),'Visible','off');
        end
    end
end

bounds = [min(skeletonVertices,[],1); max(skeletonVertices,[],1)];
bodyWidth = bounds(2,1)-bounds(1,1);
bodyHeight = bounds(2,3)-bounds(1,3);
veinAnterior = 0.025*(bounds(2,2)-bounds(1,2));
if bodyWidth <= eps || bodyHeight <= eps
    error('makeVessel:InvalidSkeletonExtent','The skeleton must have nonzero width and height.');
end
zMin = bounds(1,3);
xMid = mean(bounds(:,1));

% Each waypoint is snapped to a nearby actual vertex in a narrow height/side band.
arch = spinePoint(skeletonVertices,bounds,0.72,-1);
arch(1) = xMid+0.035*bodyWidth;
spineThorax = spinePoint(skeletonVertices,bounds,0.66,-1);
spineThoraxCenter = spinePoint(skeletonVertices,bounds,0.66,0);
spineThoraxCenter(1) = spineThoraxCenter(1)-0.04*bodyWidth;
spineMid = spinePoint(skeletonVertices,bounds,0.55,-1);
spineLow = spinePoint(skeletonVertices,bounds,0.50,-1);
spineMidVein = spinePoint(skeletonVertices,bounds,0.55,0);
spineMidVein(1) = spineMidVein(1)-0.04*bodyWidth;
spineLowVein = spinePoint(skeletonVertices,bounds,0.50,0);
spineLowVein(1) = spineLowVein(1)-0.04*bodyWidth;
pelvis = bboxBonePoint(skeletonVertices,bounds,0.44,0,0.012,0.70,0.045);
pelvisVein = pelvis;
pelvisVein(1) = pelvisVein(1)-0.04*bodyWidth;
headCenter = [xMid, bounds(1,2)+0.50*(bounds(2,2)-bounds(1,2)), ...
    zMin+0.93*bodyHeight];

heartTop = aorticRootPoint(H,heartScale,heartCenter);
leftChest = bboxBonePoint(skeletonVertices,bounds,0.63,1,0.16,0.35,0.06);
rightChest = bboxBonePoint(skeletonVertices,bounds,0.63,-1,0.16,0.35,0.06);

heartRadius = 0.5*heartScale*(max(H.mesh.Vertices(:,1))-min(H.mesh.Vertices(:,1)));
if ~isfinite(heartRadius) || heartRadius <= eps
    error('makeVessel:InvalidHeartWidth','The heart mesh must have nonzero width.');
end
rCentral = heartRadius*[0.14 0.12];
rMajor = heartRadius*[0.07 0.055];
rDistal = heartRadius*[0.04 0.03];
V.routes = cell(0,1);
V.pulse = cell(0,1);
V.tubes = gobjects(0,1);

% Central vessels are individual objects; the aorta ends at the pelvic bifurcation.
aortaControl = [heartTop; arch; spineThorax; spineMid; spineLow; pelvis];
anteriorOffset = 0.045*(bounds(2,2)-bounds(1,2));
aortaControl(2:end,2) = aortaControl(2:end,2)-anteriorOffset;
pelvisArtery = aortaControl(end,:);
V = addVessel(V,H,ax,localMap,heartScale,'aorta',aortaControl,artery,rCentral,true);
rightArch = arch;
rightArch(1) = xMid-0.035*bodyWidth;
rightBifurcation = [xMid-0.065*bodyWidth, ...
    bounds(1,2)+0.58*(bounds(2,2)-bounds(1,2)), zMin+0.78*bodyHeight];
V = addVessel(V,H,ax,localMap,heartScale,'brachiocephalic trunk', ...
    [rightArch; rightBifurcation],artery,rMajor,true);
svcAnchor = heartAnchor(H,'svc',heartScale,heartCenter);
ivcAnchor = heartAnchor(H,'ivc',heartScale,heartCenter);
svcControl = anteriorPath([spineThoraxCenter; svcAnchor],veinAnterior);
svcControl(end,:) = svcAnchor;
V = addVessel(V,H,ax,localMap,heartScale,'superior vena cava', ...
    svcControl,vein,rCentral,false);
ivcControl = anteriorPath( ...
    [pelvisVein; spineLowVein; spineMidVein; spineThoraxCenter; ivcAnchor],veinAnterior);
ivcControl(end,:) = ivcAnchor;
V = addVessel(V,H,ax,localMap,heartScale,'inferior vena cava', ...
    ivcControl,vein,rCentral,false);
trunkAnchor = heartAnchor(H,'trunk',heartScale,heartCenter);
leftPulmonaryAnchor = heartAnchor(H,'lpa',heartScale,heartCenter);
rightPulmonaryAnchor = heartAnchor(H,'rpa',heartScale,heartCenter);
V = addVessel(V,H,ax,localMap,heartScale,'left pulmonary artery', ...
    [trunkAnchor; leftPulmonaryAnchor; leftChest],vein,rMajor,false);
V = addVessel(V,H,ax,localMap,heartScale,'right pulmonary artery', ...
    [trunkAnchor; rightPulmonaryAnchor; rightChest],vein,rMajor,false);

% Four pulmonary veins return oxygenated blood from both lung hila to the heart.
lungRightUpper = rightChest+[0 0 0.035*bodyHeight];
lungRightLower = rightChest-[0 0 0.035*bodyHeight];
lungLeftUpper = leftChest+[0 0 0.035*bodyHeight];
lungLeftLower = leftChest-[0 0 0.035*bodyHeight];
V = addVessel(V,H,ax,localMap,heartScale,'left upper pulmonary artery', ...
    [leftChest; lungLeftUpper],vein,rDistal,false);
V = addVessel(V,H,ax,localMap,heartScale,'left lower pulmonary artery', ...
    [leftChest; lungLeftLower],vein,rDistal,false);
V = addVessel(V,H,ax,localMap,heartScale,'right upper pulmonary artery', ...
    [rightChest; lungRightUpper],vein,rDistal,false);
V = addVessel(V,H,ax,localMap,heartScale,'right lower pulmonary artery', ...
    [rightChest; lungRightLower],vein,rDistal,false);
pulmonaryVeins = { ...
    'pulmonary vein pv1','pv1',lungLeftUpper; ...
    'pulmonary vein pv2','pv2',lungLeftLower; ...
    'pulmonary vein pv3','pv3',lungRightUpper; ...
    'pulmonary vein pv4','pv4',lungRightLower};
for k = 1:size(pulmonaryVeins,1)
    anchor = heartAnchor(H,pulmonaryVeins{k,2},heartScale,heartCenter);
    V = addVessel(V,H,ax,localMap,heartScale,pulmonaryVeins{k,1}, ...
        [pulmonaryVeins{k,3}; anchor],artery,rMajor,false);
end

% Neck vessels run beside the cervical spine and terminate inside the skull.
for side = [-1 1]
    archSide = arch;
    archSide(1) = xMid+side*0.035*bodyWidth;
    spineThoraxSide = spinePoint(skeletonVertices,bounds,0.66,0);
    spineThoraxSide(1) = xMid+side*0.055*bodyWidth;
    neckArteryLow = neckPoint(skeletonVertices,bounds,0.81,side,true);
    neckArteryHigh = neckPoint(skeletonVertices,bounds,0.84,side,true);
    neckVeinLow = neckPoint(skeletonVertices,bounds,0.81,side,false);
    neckVeinHigh = neckPoint(skeletonVertices,bounds,0.84,side,false);
    headSide = headCenter;
    headSide(1) = xMid+side*0.065*bodyWidth;
    arterialOrigin = archSide;
    if side < 0
        arterialOrigin = rightBifurcation;
    end
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('common carotid %d',side), ...
        [arterialOrigin; neckArteryLow; neckArteryHigh; headSide],artery,rMajor,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('jugular vein %d',side), ...
        anteriorPath([headSide; neckVeinHigh; neckVeinLow; spineThoraxSide],veinAnterior), ...
        vein,rMajor,false);
end

% Arm arteries and veins are split at the shoulder and elbow junctions.
for side = [-1 1]
    clavicle = bboxBonePoint(skeletonVertices,bounds,0.75,side,0.15,0.70,0.08);
    clavicleRoot = bboxBonePoint(skeletonVertices,bounds,0.75,side,0.05,0.70,0.06);
    shoulder = bboxBonePoint(skeletonVertices,bounds,0.77,side,0.28,0.70,0.08);
    upperArm = bboxBonePoint(skeletonVertices,bounds,0.70,side,0.28,0.70,0.08);
    elbow = bboxBonePoint(skeletonVertices,bounds,0.63,side,0.30,0.70,0.08);
    radialForearm = bboxBonePoint(skeletonVertices,bounds,0.57,side,0.35,0.68,0.07);
    ulnarForearm = bboxBonePoint(skeletonVertices,bounds,0.57,side,0.39,0.78,0.07);
    radialWrist = bboxBonePoint(skeletonVertices,bounds,0.52,side,0.35,0.68,0.07);
    ulnarWrist = bboxBonePoint(skeletonVertices,bounds,0.52,side,0.39,0.78,0.07);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('subclavian artery %d',side), ...
        [arterialOrigin; clavicle; shoulder],artery,rMajor,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('axillary artery %d',side), ...
        [shoulder; upperArm],artery,rMajor,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('brachial artery %d',side), ...
        [upperArm; elbow],artery,rMajor,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('radial artery %d',side), ...
        [elbow; radialForearm; radialWrist],artery,rDistal,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('ulnar artery %d',side), ...
        [elbow; ulnarForearm; ulnarWrist],artery,rDistal,true);

    V = addVessel(V,H,ax,localMap,heartScale,sprintf('radial vein %d',side), ...
        anteriorPath([radialWrist; radialForearm; elbow],veinAnterior),vein,rDistal,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('ulnar vein %d',side), ...
        anteriorPath([ulnarWrist; ulnarForearm; elbow],veinAnterior),vein,rDistal,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('brachial vein %d',side), ...
        anteriorPath([elbow; upperArm],veinAnterior),vein,rMajor,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('axillary vein %d',side), ...
        anteriorPath([upperArm; shoulder],veinAnterior),vein,rMajor,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('subclavian vein %d',side), ...
        anteriorPath([shoulder; clavicle],veinAnterior),vein,rMajor,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('brachiocephalic vein %d',side), ...
        anteriorPath([clavicle; clavicleRoot; spineThoraxSide; spineThoraxCenter],veinAnterior), ...
        vein,rMajor,false);
end

% Lower-limb paths are separate at the hip, knee and calf bifurcations.
for side = [-1 1]
    hip = bboxBonePoint(skeletonVertices,bounds,0.49,side,0.12,0.64,0.08);
    thigh = bboxBonePoint(skeletonVertices,bounds,0.40,side,0.13,0.64,0.08);
    knee = bboxBonePoint(skeletonVertices,bounds,0.30,side,0.13,0.64,0.08);
    calfMedial = bboxBonePoint(skeletonVertices,bounds,0.16,side,0.12,0.64,0.07);
    calfLateral = bboxBonePoint(skeletonVertices,bounds,0.16,side,0.16,0.74,0.07);
    ankleMedial = bboxBonePoint(skeletonVertices,bounds,0.045,side,0.09,0.64,0.07);
    ankleLateral = bboxBonePoint(skeletonVertices,bounds,0.045,side,0.13,0.74,0.07);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('iliac artery %d',side), ...
        [pelvisArtery; hip],artery,rMajor,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('femoral artery %d',side), ...
        [hip; thigh; knee],artery,rMajor,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('popliteal artery %d',side), ...
        [knee; calfMedial],artery,rDistal,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('tibial artery %d',side), ...
        [calfMedial; ankleMedial],artery,rDistal,true);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('fibular artery %d',side), ...
        [calfMedial; calfLateral; ankleLateral],artery,rDistal,true);

    V = addVessel(V,H,ax,localMap,heartScale,sprintf('tibial vein %d',side), ...
        anteriorPath([ankleMedial; calfMedial],veinAnterior),vein,rDistal,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('fibular vein %d',side), ...
        anteriorPath([ankleLateral; calfLateral],veinAnterior),vein,rDistal,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('popliteal vein %d',side), ...
        anteriorPath([calfMedial; knee],veinAnterior),vein,rDistal,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('femoral vein %d',side), ...
        anteriorPath([knee; thigh; hip],veinAnterior),vein,rMajor,false);
    V = addVessel(V,H,ax,localMap,heartScale,sprintf('iliac vein %d',side), ...
        anteriorPath([hip; pelvisVein],veinAnterior),vein,rMajor,false);
end
end

function points = anteriorPath(points,offset)
% ANTERIORPATH Shift vein waypoints anteriorly (-Y, as for the aorta) so veins
% run in front of their paired arteries instead of overlapping them.
points = double(points);
points(:,2) = points(:,2)-offset;
end

function point = aorticRootPoint(H,heartScale,heartCenter)
point = heartCenter+heartScale*(H.valveTop-H.centroid);
end

function point = heartAnchor(H,name,heartScale,heartCenter)
if ~isfield(H,'anchor') || ~isfield(H.anchor,name) || ~isfield(H.anchor.(name),'point')
    error('makeVessel:MissingHeartAnchor','The heart mesh does not define its %s anchor.',name);
end
point = heartCenter+heartScale*(H.anchor.(name).point-H.centroid);
end

function point = spinePoint(vertices,bounds,fraction,side)
point = bboxBonePoint(vertices,bounds,fraction,side,0.012,0.70,0.045);
end

function point = neckPoint(vertices,bounds,fraction,side,front)
yFraction = 0.60;
if front
    yFraction = 0.67;
end
point = bboxBonePoint(vertices,bounds,fraction,side,0.06,yFraction,0.035);
end

function point = bboxBonePoint(vertices,bounds,zFraction,side,xFraction,yFraction,xTolerance)
width = bounds(2,1)-bounds(1,1);
depth = bounds(2,2)-bounds(1,2);
height = bounds(2,3)-bounds(1,3);
xMid = mean(bounds(:,1));
target = [xMid+side*xFraction*width, ...
    bounds(1,2)+yFraction*depth, bounds(1,3)+zFraction*height];
zTolerance = 0.012*height;
inSlice = abs(vertices(:,3)-target(3)) <= zTolerance;
if nnz(inSlice) < 8
    inSlice = abs(vertices(:,3)-target(3)) <= 0.025*height;
end
if side == 0 || xFraction <= 0.035
    inRegion = abs(vertices(:,1)-xMid) <= max(xTolerance,0.06)*width;
else
    dx = side*(vertices(:,1)-xMid);
    inRegion = dx > 0.005*width ...
        & abs(dx-xFraction*width) <= xTolerance*width;
end
candidateIds = find(inSlice & inRegion);
if isempty(candidateIds)
    if side == 0 || xFraction <= 0.035
        inRegion = abs(vertices(:,1)-xMid) <= 0.14*width;
    else
        dx = side*(vertices(:,1)-xMid);
        inRegion = dx > 0.005*width & abs(dx-xFraction*width) <= 0.16*width;
    end
    inSlice = abs(vertices(:,3)-target(3)) <= 0.035*height;
    candidateIds = find(inSlice & inRegion);
end
if isempty(candidateIds)
    error('makeVessel:MissingBoneLandmark', ...
        'No skeleton vertices near bounding-box landmark [%.3f %.3f %.3f].',target);
end
scale = [max(xTolerance*width,0.01*width), max(0.16*depth,0.02*width), ...
    max(zTolerance,0.01*height)];
delta = (vertices(candidateIds,:)-target)./repmat(scale,numel(candidateIds),1);
[~,idx] = min(sum(delta.^2,2));
point = vertices(candidateIds(idx),:);
end

function V = addVessel(V,H,ax,localMap,heartScale,name,control,color,radius,isArtery)
control = double(control);
keep = [true; sqrt(sum(diff(control,1,1).^2,2)) > 1e-8];
control = control(keep,:);
if size(control,1) < 2 || any(~isfinite(control(:))) ...
        || numel(radius) ~= 2 || any(~isfinite(radius)) || any(radius <= 0)
    error('makeVessel:InvalidPath','Vessel "%s" has invalid landmarks or radii.',name);
end
chord = [0; cumsum(sqrt(sum(diff(control,1,1).^2,2)))];
nPoints = max(16,6*(size(control,1)-1));
t = linspace(0,chord(end),nPoints)';
if size(control,1) > 2
    scenePath = interp1(chord,control,t,'pchip');
else
    scenePath = interp1(chord,control,t,'linear');
end
[x,y,z] = applyMatrix(localMap,scenePath(:,1),scenePath(:,2),scenePath(:,3));
path = [x(:),y(:),z(:)];
localRadius = linspace(radius(1),radius(2),nPoints)'/heartScale;
[gx,gy,gz] = heart_tube(path,localRadius,8);
h = surf(gx,gy,gz,'Parent',H.heart,'FaceColor',color,'FaceAlpha',0.95, ...
    'EdgeColor','none','FaceLighting','gouraud','AmbientStrength',0.4, ...
    'DiffuseStrength',0.75,'SpecularStrength',0.32,'SpecularExponent',20);

seg = sqrt(sum(diff(path,1,1).^2,2));
cum = [0; cumsum(seg)];
% Route points run in the direction blood flows (control points are listed that way).
% Arteries and the pulmonary arteries are pumped straight from a ventricle, so their
% flow surges with each beat; veins return to the heart at a steady pace.
oxygenated = color(1) > color(3);
pulsatile = isArtery || contains(name,'pulmonary artery');
route = struct('Name',name,'P',path,'u',cum/cum(end),'Color',color,'Count',1, ...
    'R',localRadius,'Length',cum(end),'Oxygenated',oxygenated,'Pulsatile',pulsatile);
V.routes{end+1,1} = route;
V.tubes(end+1,1) = h;
if isArtery
    Cx = repmat(path(:,1),1,size(gx,2));
    Cy = repmat(path(:,2),1,size(gy,2));
    Cz = repmat(path(:,3),1,size(gz,2));
    pulse = struct('h',h,'Cx',Cx,'Cy',Cy,'Cz',Cz, ...
        'Ox',gx-Cx,'Oy',gy-Cy,'Oz',gz-Cz,'Color',color, ...
        'A',0.035*ones(size(gx)));
    V.pulse{end+1,1} = pulse;
end
end
