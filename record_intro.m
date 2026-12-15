function record_intro()
% RECORD_INTRO  Renders a smooth 8-second 3D orbit around the beating heart
%   and saves it as intro_orbit.mp4 (or intro_orbit.avi if MPEG-4 is not available).
%   Run it once from the project folder:  record_intro
%   Uses the same makeHeart / makeVessel / matrix functions as run_project.
% Author(s): (add names)

close all;
bg = [0.06 0.06 0.09];
fig = figure('Color',bg,'Position',[100 100 1280 720],'MenuBar','none','ToolBar','none');
ax  = axes('Parent',fig,'Position',[0 0 1 1],'Color',bg);
hold(ax,'on');
axis(ax,[-3.2 3.2 -1.6 1.6 -2.6 2.0]);
daspect(ax,[1 1 1]);  axis(ax,'vis3d');  axis(ax,'off');

H = makeHeart(ax);
V = makeVessel(ax);

% Blood cells (same method as run_project: vertices moved by our translation matrix)
K = 16;
[cx0,cy0,cz0] = sphere(8);
cx0 = 0.075*cx0;  cy0 = 0.075*cy0;  cz0 = 0.075*cz0;
jit = 0.03*randn(K,3);
hCell = gobjects(K,1);
for c = 1:K
    hCell(c) = surf(ax,cx0,cy0,cz0,'FaceColor',[0.92 0.05 0.05],'EdgeColor','none', ...
        'FaceLighting','gouraud','SpecularStrength',0.5);
end

% Camera, key light, cool rim light
camproj(ax,'perspective');
camtarget(ax,[0 0 -0.25]);
camva(ax,24);
light('Parent',ax,'Position',[-4 -3 4],'Style','infinite','Color',[0.5 0.5 0.6]);
light('Parent',ax,'Position',[0 6 2],'Style','infinite','Color',[0.25 0.45 0.75]);
hLight = [];
lighting(ax,'gouraud');

% Video setup: 8 seconds at 30 frames per second
fps = 30;  nFrames = 8*fps;  bpm = 70;
sweep = 2*pi;                       % orbit angle in radians (2*pi = full 360 degrees)
try
    vw = VideoWriter('intro_orbit.mp4','MPEG-4');
catch
    vw = VideoWriter('intro_orbit','Motion JPEG AVI');
end
vw.FrameRate = fps;  vw.Quality = 95;
open(vw);
drawnow;
s0 = 0;

for f = 1:nFrames
    t = (f-1)/fps;
    tSince = mod(t,60/bpm);
    pulse = exp(-((tSince-0.20)/0.06)^2) + 0.5*exp(-((tSince-0.40)/0.08)^2);

    % heart hierarchy (same as run_project)
    sc = 1 + 0.12*pulse;
    set(H.heart,'Matrix',mat_translate(0,0,H.zc)*mat_scale(sc)*mat_translate(0,0,-H.zc));
    q = 1 - 0.05*pulse;
    set(H.ventricle,'Matrix',mat_translate(0,0,H.zc)*mat_scale(q,q,1+0.04*pulse)*mat_translate(0,0,-H.zc));
    hp = H.hinge;
    set(H.valve,'Matrix',mat_translate(hp(1),hp(2),hp(3))*mat_rotx(1.3*min(1,pulse))*mat_translate(-hp(1),-hp(2),-hp(3)));

    % blood cells
    s0  = mod(s0 + (1/fps)*(bpm/60)*0.25*(0.4 + 1.2*pulse),1);
    pos = interp1(V.u,V.Pc,mod(s0+(0:K-1)'/K,1)) + jit;
    for c = 1:K
        [Xc,Yc,Zc] = applyMatrix(mat_translate(pos(c,1),pos(c,2),pos(c,3)),cx0,cy0,cz0);
        set(hCell(c),'XData',Xc,'YData',Yc,'ZData',Zc);
    end

    % smooth camera orbit around the heart
    ang = -pi/2 + (f/nFrames)*sweep;
    campos(ax,[10*cos(ang), 10*sin(ang), 2.2]);
    if ~isempty(hLight) && isvalid(hLight), delete(hLight); end
    hLight = camlight(ax,'headlight');             % headlight follows the camera

    drawnow;
    writeVideo(vw,getframe(fig));
end
close(vw);
fprintf('Saved %s\n',vw.Filename);
end
