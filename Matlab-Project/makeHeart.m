function M = makeHeart(parent)
% MAKEHEART  Load, normalize, color and simplify heart.stl for MATLAB rendering.

meshPath = fullfile(fileparts(mfilename('fullpath')),'heart.stl');
if ~exist(meshPath,'file')
    error('makeHeart:MissingSTL','Could not find the heart mesh: %s',meshPath);
end

stl = stlread(meshPath);
if isa(stl,'triangulation')
    faces = stl.ConnectivityList;
    vertices = stl.Points;
elseif isstruct(stl) && isfield(stl,'ConnectivityList') && isfield(stl,'Points')
    faces = stl.ConnectivityList;
    vertices = stl.Points;
elseif isstruct(stl) && isfield(stl,'faces') && isfield(stl,'vertices')
    faces = stl.faces;
    vertices = stl.vertices;
else
    error('makeHeart:UnsupportedSTLResult', ...
        'stlread returned an unsupported mesh format for %s.',meshPath);
end

if size(faces,2) ~= 3 || size(vertices,2) ~= 3 || isempty(faces) || isempty(vertices)
    error('makeHeart:InvalidMesh','heart.stl must contain nonempty triangular faces and 3-D vertices.');
end
faces = double(faces);
vertices = double(vertices);

faceTarget = 10000;
if size(faces,1) > faceTarget
    [faces,vertices] = reducepatch(faces,vertices,faceTarget/size(faces,1));
end

lo = min(vertices,[],1);
hi = max(vertices,[],1);
height = hi(3)-lo(3);
if ~isfinite(height) || height <= eps
    error('makeHeart:InvalidHeight','heart.stl has no usable vertical extent.');
end
center = (lo+hi)/2;
scale = 2.2/height;
normalizationMatrix = mat_scale(scale)*mat_translate(-center(1),-center(2),-center(3));
[x,y,z] = applyMatrix(normalizationMatrix,vertices(:,1),vertices(:,2),vertices(:,3));
vertices = [x(:),y(:),z(:)];

x = vertices(:,1);
y = vertices(:,2);
z = vertices(:,3);
octave1 = sin(4.8*x+3.6*y+2.7*z).*cos(3.2*z-2.4*y+1.9*x);
octave2 = sin(10.7*x-8.3*y+7.5*z).*cos(8.9*y+5.8*z-4.1*x);
octave3 = sin(23.1*x+17.4*y-19.2*z).*cos(20.3*z-15.7*x+11.6*y);
turbulence = 0.52*octave1 + 0.30*octave2 + 0.18*octave3;

myocardium = repmat([0.34 0.04 0.05],size(vertices,1),1);
darkPatch = 0.42*min(max((turbulence-0.12)/0.88,0),1).^1.25;
warmPatch = 0.30*min(max((-turbulence-0.30)/0.70,0),1).^1.2;
myocardium = myocardium.*repmat(1-darkPatch-warmPatch,1,3) ...
    + repmat([0.20 0.03 0.04],size(vertices,1),1).*repmat(darkPatch,1,3) ...
    + repmat([0.50 0.11 0.10],size(vertices,1),1).*repmat(warmPatch,1,3);

front = 1./(1+exp(9*y));
bandCenter = 0.23 + 0.055*octave1 + 0.035*octave2;
bandWidth = 0.105 + 0.025*(0.5+0.5*octave3);
avBand = exp(-((z-bandCenter)./bandWidth).^2);
blotch = min(max(0.52+0.34*octave1+0.24*octave2+0.16*octave3,0),1);
ladT = (0.32-z)/1.25;
ladX = -0.08+0.16*ladT;
ladBleed = exp(-((x-ladX)/0.075).^2).*exp(-((z+0.25)/0.62).^2).*front;
fatWeight = min(max(0.82*avBand.*(0.32+0.68*blotch) + 0.22*ladBleed,0),0.94);
fatMix = 0.5+0.5*octave2;
fatLo = [0.80 0.64 0.54];
fatHi = [0.88 0.76 0.64];
fatColor = repmat(fatLo,size(vertices,1),1).*repmat(1-fatMix,1,3) ...
    + repmat(fatHi,size(vertices,1),1).*repmat(fatMix,1,3);
colors = myocardium.*repmat(1-fatWeight,1,3) + fatColor.*repmat(fatWeight,1,3);

trunkWeight = min(max((z-0.45)/(0.80-0.45),0),1).^2 .* ...
    (3-2*min(max((z-0.45)/(0.80-0.45),0),1));
trunkColor = repmat([0.70 0.22 0.18],size(vertices,1),1) ...
    .* repmat(1+0.07*turbulence,1,3);
colors = colors.*repmat(1-trunkWeight,1,3) + trunkColor.*repmat(trunkWeight,1,3);

groove = meshConcavity(faces,vertices);
groove = 0.78*groove;
colors = colors.*repmat(1-groove,1,3) + repmat([0.11 0.02 0.02],size(vertices,1),1).*repmat(groove,1,3);
M.Colors = min(max(colors,0),1);
M.Faces = faces;
M.Vertices = vertices;
M.FaceCount = size(faces,1);

t = linspace(0,1,55)';
curves = { ...
    [-0.08+0.16*t, 0.32-1.25*t]; ...
    [-0.23+0.16*t, 0.26-1.12*t]; ...
    [-0.55+1.10*t, 0.23-0.06*sin(pi*t)]};
M.CoronaryPaths = cell(size(curves));
smoothT = linspace(0,1,180)';
for k = 1:numel(curves)
    target = interp1(t,curves{k},smoothT,'pchip');
    path = projectPathToSurface(vertices,faces,target);
    if size(path,1) < 2
        error('makeHeart:CoronaryProjectionFailed', ...
            'Could not project coronary highlight %d onto the STL surface.',k);
    end
    M.CoronaryPaths{k} = path;
end
M.CoronaryColors = [0.32 0.02 0.03; 0.18 0.22 0.34; 0.32 0.02 0.03];

M.Surface = patch('Parent',parent,'Faces',faces,'Vertices',vertices, ...
    'FaceVertexCData',M.Colors,'FaceColor','interp','EdgeColor','none', ...
    'FaceLighting','gouraud','AmbientStrength',0.35,'DiffuseStrength',0.78, ...
    'SpecularStrength',0.72,'SpecularExponent',30,'SpecularColorReflectance',0.4, ...
    'VertexNormalsMode','auto');
end

function groove = meshConcavity(faces,vertices)
nVertices = size(vertices,1);
faceA = vertices(faces(:,1),:);
faceB = vertices(faces(:,2),:);
faceC = vertices(faces(:,3),:);
faceNormal = cross(faceB-faceA,faceC-faceA,2);
vertexIds = [faces(:,1);faces(:,2);faces(:,3)];
normalX = accumarray(vertexIds,[faceNormal(:,1);faceNormal(:,1);faceNormal(:,1)],[nVertices 1],@sum,0);
normalY = accumarray(vertexIds,[faceNormal(:,2);faceNormal(:,2);faceNormal(:,2)],[nVertices 1],@sum,0);
normalZ = accumarray(vertexIds,[faceNormal(:,3);faceNormal(:,3);faceNormal(:,3)],[nVertices 1],@sum,0);
normals = [normalX normalY normalZ];
normalLength = sqrt(sum(normals.^2,2));
normalLength(normalLength < eps) = 1;
normals = normals./repmat(normalLength,1,3);
if median(sum(normals.*(vertices-mean(vertices,1)),2)) < 0
    normals = -normals;
end

source = [faces(:,1);faces(:,2);faces(:,3);faces(:,2);faces(:,3);faces(:,1)];
target = [faces(:,2);faces(:,3);faces(:,1);faces(:,1);faces(:,2);faces(:,3)];
degree = accumarray(source,1,[nVertices 1],@sum,0);
degree(degree < 1) = 1;
meanX = accumarray(source,vertices(target,1),[nVertices 1],@sum,0)./degree;
meanY = accumarray(source,vertices(target,2),[nVertices 1],@sum,0)./degree;
meanZ = accumarray(source,vertices(target,3),[nVertices 1],@sum,0)./degree;
neighborOffset = [meanX meanY meanZ]-vertices;
concavity = max(sum(neighborOffset.*normals,2),0);

edge1 = faceA-faceB;
edge2 = faceB-faceC;
edge3 = faceC-faceA;
edgeLength = [sqrt(sum(edge1.^2,2));sqrt(sum(edge2.^2,2));sqrt(sum(edge3.^2,2))];
edgeScale = median(edgeLength);
groove = min(max(concavity/(edgeScale^2*0.65),0),1).^1.35;
end

function path = projectPathToSurface(vertices,faces,target)
tri = reshape(vertices(faces(:),:),size(faces,1),3,3);
x1 = tri(:,1,1);   y1 = tri(:,1,2);   z1 = tri(:,1,3);
x2 = tri(:,2,1);   y2 = tri(:,2,2);   z2 = tri(:,2,3);
x3 = tri(:,3,1);   y3 = tri(:,3,2);   z3 = tri(:,3,3);
den = (z2-z3).*(x1-x3)+(x3-x2).*(z1-z3);
valid = abs(den) > 1e-12;
frontVertices = find(vertices(:,2) <= median(vertices(:,2)));
path = zeros(size(target,1),3);
for k = 1:size(target,1)
    px = target(k,1);
    pz = target(k,2);
    a = ((z2-z3).*(px-x3)+(x3-x2).*(pz-z3))./den;
    b = ((z3-z1).*(px-x3)+(x1-x3).*(pz-z3))./den;
    c = 1-a-b;
    inside = valid & a >= -1e-8 & b >= -1e-8 & c >= -1e-8;
    candidates = find(inside);
    if ~isempty(candidates)
        py = a(candidates).*y1(candidates)+b(candidates).*y2(candidates)+c(candidates).*y3(candidates);
        [path(k,2),best] = min(py);
        f = candidates(best);
        path(k,1) = a(f)*x1(f)+b(f)*x2(f)+c(f)*x3(f);
        path(k,3) = a(f)*z1(f)+b(f)*z2(f)+c(f)*z3(f);
    else
        dx = vertices(frontVertices,1)-px;
        dz = vertices(frontVertices,3)-pz;
        [~,near] = min(dx.^2+dz.^2);
        path(k,:) = vertices(frontVertices(near),:);
    end
end
path(:,2) = path(:,2)-0.002;
end
