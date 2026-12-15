function L = build_lungs(ax, S, heartCenter)
% BUILD_LUNGS  Load the lungs and airway, place them in the chest and set up breathing.
%
%   L = build_lungs(ax, S, heartCenter)
%     ax           axes to draw into
%     S            skeleton struct from loadSkeleton (uses S.Height)
%     heartCenter  world position of the heart, the lungs are placed around it
%
%   Model: "Realistic Human Lungs" by neshallads, Sketchfab, CC BY 4.0
%          https://sketchfab.com/3d-models/realistic-human-lungs-ce09f4099a68467880f46e61eb9a3531
%   Files: lung_left.stl, lung_right.stl  one lung each
%          lung_airway.stl                larynx, trachea and main bronchi
%          lung_colors.csv                x,y,z,r,g,b: the model's texture colour
%                                         sampled at every vertex (MATLAB cannot map
%                                         image textures, so colours are per vertex)
%
%   Hierarchy (a child is carried along by every matrix above it):
%     L.body          level 1  the whole set
%       L.lung(1)     level 2  left lung  (patient's left = +X, same as the heart)
%       L.lung(2)     level 2  right lung
%       L.Patch(3)    the airway, drawn straight under L.body, it does not breathe
%
%   The model is already upright (+Z) and faces -Y like the skeleton.  It is fitted
%   into the ribcage with OUR matrices: scaled to the chest's size, tilted back 14
%   degrees (the skeleton's ribcage leans back toward the neck, so the windpipe
%   would otherwise come out in front of the breastbone) and moved into place.
%
%   Tuning numbers (change them in the struct after the call; lungs_update reads them):
%     L.expand    growth at full breath in x, y, z      [0.03 0.04 0.08]
%                 (kept small: the ribcage does not move, so bigger values poke through it)
%     L.alpha     FaceAlpha of the lungs                 0.40
% Author(s): (add names)

folder = fileparts(mfilename('fullpath'));
names = {'lung_left','lung_right','lung_airway'};
colorTable = readmatrix(fullfile(folder,'lung_colors.csv'));

F = cell(1,3);  V = cell(1,3);  C = cell(1,3);
for k = 1:3
    meshPath = fullfile(folder,[names{k} '.stl']);
    if ~exist(meshPath,'file')
        error('build_lungs:MissingSTL','Could not find the lung mesh: %s',meshPath);
    end
    mesh = stlread(meshPath);
    F{k} = double(mesh.ConnectivityList);
    V{k} = double(mesh.Points);
    % look up each vertex's colour by its position
    [found,row] = ismembertol(V{k},colorTable(:,1:3),1e-6,'ByRows',true,'DataScale',1);
    if any(~found)
        row(~found) = dsearchn(colorTable(:,1:3),V{k}(~found,:));
    end
    C{k} = colorTable(row,4:6);
end

%% ---- fit it into the ribcage ----
% Size of both lungs together as a fraction of body height (width, depth, height),
% measured from the inside of this skeleton's ribcage.  The lungs sit a little
% behind and above the heart, which rests on the diaphragm.
both = [V{1}; V{2}];
lo = min(both,[],1);
hi = max(both,[],1);
fitSize = S.Height*[0.148 0.107 0.14];
scale = fitSize./(hi-lo);
center = (lo+hi)/2;
tilt = -14*pi/180;
target = [0, heartCenter(2)+0.06, heartCenter(3)+0.15];
place = mat_translate(target(1),target(2),target(3))*mat_rotx(tilt) ...
    *mat_scale(scale(1),scale(2),scale(3))*mat_translate(-center(1),-center(2),-center(3));
for k = 1:3
    [x,y,z] = applyMatrix(place,V{k}(:,1),V{k}(:,2),V{k}(:,3));
    V{k} = [x(:),y(:),z(:)];
end

%% ---- hierarchy and drawing ----
L.alpha = 0.40;
L.expand = [0.03 0.04 0.08];
L.body = hgtransform('Parent',ax);
L.lung = gobjects(1,2);
L.Patch = gobjects(1,3);
L.anchor = zeros(2,3);
for k = 1:3
    if k <= 2
        L.lung(k) = hgtransform('Parent',L.body);
        parent = L.lung(k);
        alpha = L.alpha;
        % Each lung grows from its top inner corner, so it widens outward (away
        % from the heart) and lengthens downward like the diaphragm pulls it.
        [~,inner] = min(abs(V{k}(:,1)));
        L.anchor(k,:) = [V{k}(inner,1), mean(V{k}(:,2)), max(V{k}(:,3))];
    else
        parent = L.body;
        alpha = min(1,L.alpha+0.35);
    end
    L.Patch(k) = patch('Parent',parent,'Faces',F{k},'Vertices',V{k}, ...
        'FaceVertexCData',C{k},'FaceColor','interp','EdgeColor','none', ...
        'FaceAlpha',alpha,'FaceLighting','gouraud','AmbientStrength',0.45, ...
        'DiffuseStrength',0.70,'SpecularStrength',0.25,'SpecularExponent',15, ...
        'BackFaceLighting','lit');
end
L.Vertices = V;
end
