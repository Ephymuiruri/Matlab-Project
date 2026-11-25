function H = makeHeart(ax)
% MAKEHEART  Build the heart with a 3-level hgtransform hierarchy.
%   Level 1  H.heart      whole heart (it beats; atria are drawn in it)
%   Level 2  H.ventricle  child of heart (squeezes a little at each beat)
%   Level 3  H.valve      child of ventricle (leaflet that swings about a hinge)
%   Moving a parent moves all of its children.
% Author(s): (add names)
hold(ax,'on');                      % keep earlier objects when plotting
H.zc    = -0.35;                    % centre the beat scales about
H.hinge = [0 -0.105 0.60];          % valve hinge point (NOT the origin)

H.heart     = hgtransform('Parent',ax);
H.ventricle = hgtransform('Parent',H.heart);
H.valve     = hgtransform('Parent',H.ventricle);

% --- ventricle: surface of revolution from the classic heart curve ---
[t,phi] = meshgrid(linspace(0,pi,60), linspace(0,2*pi,60));
r  = 16*sin(t).^3 / 17;
Z  = (13*cos(t) - 5*cos(2*t) - 2*cos(3*t) - cos(4*t)) / 17;
X  = r.*cos(phi);
Y  = 0.7*r.*sin(phi);
surf(X,Y,Z,'Parent',H.ventricle,'FaceColor',[0.78 0.08 0.14],'EdgeColor','none', ...
    'FaceLighting','gouraud','SpecularStrength',0.6,'SpecularExponent',25);

% --- two atria: spheres deformed with OUR matrices (translate * scale) ---
[sx,sy,sz] = sphere(30);
for sgn = [-1 1]
    M = mat_translate(sgn*0.55,0,0.78) * mat_scale(0.32,0.28,0.30);
    [Xa,Ya,Za] = applyMatrix(M,sx,sy,sz);
    surf(Xa,Ya,Za,'Parent',H.heart,'FaceColor',[0.62 0.10 0.30],'EdgeColor','none', ...
        'FaceLighting','gouraud','SpecularStrength',0.4);
end

% --- valve leaflet: a flat disc lying in the x-y plane, hinged along one edge ---
a = linspace(0,2*pi,24);
patch('Parent',H.valve,'XData',0.105*cos(a),'YData',0.105*sin(a), ...
    'ZData',0.60*ones(size(a)),'FaceColor',[0.95 0.85 0.35],'EdgeColor','none', ...
    'FaceLighting','gouraud','FaceAlpha',0.95);
end
