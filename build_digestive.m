function D = build_digestive(ax, S, heartCenter)
% BUILD_DIGESTIVE  Load the digestive system, place it in the abdomen and colour its organs.
%
%   D = build_digestive(ax, S, heartCenter)
%     ax           axes to draw into
%     S            skeleton struct from loadSkeleton (uses S.Height)
%     heartCenter  world position of the heart; the liver sits just under it
%
%   Model: "Digestive System" STL (source and licence: ADD CREDIT HERE)
%   File:  digestive.stl  the original 603,595-face mesh reduced once with
%          reducepatch to 24,000 faces.  It is one merged surface: liver, stomach,
%          pancreas, small intestine and large intestine are joined together and
%          the file has no colours, so each vertex is given an organ by its
%          position (see organOf below) and coloured from a small palette.
%
%   The model is already upright (+Z) and faces -Y like the skeleton, with the
%   liver on the patient's right (-X).  It is fitted into the abdomen with OUR
%   matrices: scaled to the body's size, then moved so the top of the liver sits
%   under the heart on the diaphragm.
%
%   Hierarchy:
%     D.body     level 1  hgtransform holding the whole digestive system
%       D.Patch  the mesh, deformed each frame by digestive_update (peristalsis)
%
%   Tuning numbers (change them in the struct after the call; digestive_update reads them):
%     D.alpha    FaceAlpha in see-through mode           0.55
%     D.amp      peristalsis wave depth, world units     0.006
%     D.speed    wave cycles per second (4 bands)       0.12
% Author(s): (add names)

meshPath = fullfile(fileparts(mfilename('fullpath')),'digestive.stl');
if ~exist(meshPath,'file')
    error('build_digestive:MissingSTL','Could not find the digestive mesh: %s',meshPath);
end
mesh = stlread(meshPath);
F = double(mesh.ConnectivityList);
V = double(mesh.Points);

% organ of each vertex, worked out in the model's own coordinates
organ = organOf(V);
D.organNames = {'liver','stomach','pancreas','small intestine','large intestine'};
palette = [0.55 0.20 0.16    % liver: dark red-brown
           0.86 0.55 0.52    % stomach: pink
           0.93 0.78 0.50    % pancreas: pale yellow
           0.93 0.62 0.58    % small intestine: light pink
           0.80 0.60 0.38];  % large intestine: tan
C = palette(organ,:);
D.palette = palette;                % the background's colour key uses these

%% ---- fit it into the abdomen ----
% Liver dome to rectum is about 20% of body height in an adult.  The model is a
% little narrow for this skeleton's wide pelvis, so x is stretched 15% more than
% y and z.  The liver dome (highest liver vertex) is put just under the heart's
% centre: the heart rests on the diaphragm, which domes up over the liver, so the
% liver tucks up inside the lower ribs and the rectum ends inside the pelvis.
lo = min(V,[],1);
hi = max(V,[],1);
s = 0.20*S.Height/(hi(3)-lo(3));
scale = s*[1.15 1 1];
liverTop = max(V(organ==1,3));
center = [(lo(1)+hi(1))/2, (lo(2)+hi(2))/2, liverTop];
target = [0.02, heartCenter(2)+0.05, heartCenter(3)-0.06];
place = mat_translate(target(1),target(2),target(3))*mat_scale(scale(1),scale(2),scale(3)) ...
    *mat_translate(-center(1),-center(2),-center(3));
[x,y,z] = applyMatrix(place,V(:,1),V(:,2),V(:,3));
V = [x(:),y(:),z(:)];

%% ---- hierarchy and drawing ----
D.alpha = 0.55;
D.amp = 0.006;
D.speed = 0.12;
D.body = hgtransform('Parent',ax);
D.Patch = patch('Parent',D.body,'Faces',F,'Vertices',V, ...
    'FaceVertexCData',C,'FaceColor','interp','EdgeColor','none', ...
    'FaceAlpha',D.alpha,'FaceLighting','gouraud','AmbientStrength',0.45, ...
    'DiffuseStrength',0.70,'SpecularStrength',0.30,'SpecularExponent',18, ...
    'BackFaceLighting','lit');
D.Vertices = V;
D.organ = organ;

% Peristalsis: stomach and intestine walls swell and relax in a wave that runs
% down the gut.  Each moving vertex is pushed along its surface normal; the wave
% position u runs from 0 at the top of the stomach to 1 at the rectum.
moving = organ==2 | organ==4 | organ==5;
N = vertexNormal(triangulation(F,V));
D.moving = find(moving);
D.normals = N(moving,:);
zMove = V(moving,3);
D.u = (max(zMove)-zMove)/(max(zMove)-min(zMove));
D.phase = 0;
end

function organ = organOf(V)
% ORGANOF  1 liver, 2 stomach, 3 pancreas, 4 small intestine, 5 large intestine.
% Boxes and an ellipsoid fitted by eye to this particular mesh (model coordinates).
x = V(:,1);  y = V(:,2);  z = V(:,3);
organ = 4*ones(size(V,1),1);                                  % small intestine
inStomach = ((x-0.21)/0.24).^2+(y/0.24).^2+((z-0.52)/0.30).^2 < 1 ...
    & ~(z > 0.70 & x < 0.16);                                 % minus the liver's left lobe
esophagus = z > 0.78 & abs(x-0.085) < 0.05 & y > -0.05;
pylorus = x > -0.12 & x < 0.10 & z < 0.54 & y > -0.12;
organ(z > 0.43 & ~pylorus) = 1;                               % liver
organ(inStomach | esophagus) = 2;
organ(z > 0.12 & z < 0.33 & x > -0.13 & x < 0.18 & y < 0.02 & ~inStomach) = 3;
colonFrame = (z < 0.20 & z > 0.02) | x > 0.30 | x < -0.31 | z < -0.60;
organ(colonFrame & z < 0.43 & organ ~= 3) = 5;                % large intestine
end
