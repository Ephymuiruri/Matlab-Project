function run_project()
% RUN_PROJECT  Entry point. SCS3301 project 4A: Beating Heart and Circulation.
%
%   Controls (click the figure background first so it receives keys):
%     slider / up,down arrows : heart rate in BPM
%     e : early beat      s : skip the next beat
%     p : perspective <-> orthographic      c : switch camera position
%
%   Files: makeHeart (P1), makeVessel (P2), mat_*.m and applyMatrix (P3),
%          ecgWave (P4), this file (P5).
% Author(s): (add names)

close all;  clc;
earlyFlag = false;  skipFlag = false;
persp = true;  camIdx = 1;  hLight = [];
bg = [0.06 0.06 0.09];

%% Window and 3D axes
fig = figure('Name','Beating Heart and Circulation','NumberTitle','off','Color',bg, ...
    'Position',[80 80 1100 650],'KeyPressFcn',@onKey);
ax = axes('Parent',fig,'Position',[0.02 0.17 0.64 0.80],'Color',bg);
hold(ax,'on');
axis(ax,[-3.2 3.2 -1.6 1.6 -2.6 2.0]);
daspect(ax,[1 1 1]);
axis(ax,'vis3d');
axis(ax,'off');

%% Scene
H = makeHeart(ax);        % heart -> ventricle -> valve hierarchy
V = makeVessel(ax);       % vessel loop and path

% Blood cells: small spheres whose vertices are moved by OUR translation matrices
K = 16;
[cx0,cy0,cz0] = sphere(8);
cx0 = 0.075*cx0;  cy0 = 0.075*cy0;  cz0 = 0.075*cz0;
jit = 0.03*randn(K,3);
s0  = 0;                                            % flow position along the path
pos = interp1(V.u,V.Pc,mod(s0+(0:K-1)'/K,1)) + jit;
hCell = gobjects(K,1);
for k = 1:K
    [Xc,Yc,Zc] = applyMatrix(mat_translate(pos(k,1),pos(k,2),pos(k,3)),cx0,cy0,cz0);
    hCell(k) = surf(ax,Xc,Yc,Zc,'FaceColor',[0.92 0.05 0.05],'EdgeColor','none', ...
        'FaceLighting','gouraud','SpecularStrength',0.5);
end

%% Camera, projection and lights
cams(1).pos = [4 -13 3];     cams(1).tgt = [0 0 -0.35];  cams(1).va = 25;   % whole scene
cams(2).pos = [1.2 -5 1.2];  cams(2).tgt = [0 0 0.1];    cams(2).va = 30;   % close-up
camproj(ax,'perspective');
applyCam(1);
light('Parent',ax,'Position',[-4 -3 4],'Style','infinite','Color',[0.5 0.5 0.6]);
lighting(ax,'gouraud');

%% ECG panel (second axes)
N = 300;  ecgBuf = zeros(1,N);
ax2 = axes('Parent',fig,'Position',[0.69 0.52 0.29 0.38],'Color','k', ...
    'XColor','w','YColor','w','XTick',[],'YTick',[],'Box','on');
hold(ax2,'on');
hECG = plot(ax2,1:N,ecgBuf,'g','LineWidth',1.5);
ylim(ax2,[-0.6 1.3]);  xlim(ax2,[1 N]);
title(ax2,'ECG','Color','w');

%% Controls
sld = uicontrol(fig,'Style','slider','Min',40,'Max',180,'Value',70, ...
    'Units','normalized','Position',[0.08 0.05 0.52 0.04]);
lbl = uicontrol(fig,'Style','text','Units','normalized','Position',[0.08 0.10 0.52 0.04], ...
    'BackgroundColor',bg,'ForegroundColor','w','FontSize',12,'String','');
uicontrol(fig,'Style','text','Units','normalized','Position',[0.69 0.04 0.29 0.2], ...
    'BackgroundColor',bg,'ForegroundColor',[0.75 0.75 0.75],'HorizontalAlignment','left', ...
    'String',sprintf(['Keys:\ne = early beat\ns = skip next beat\n' ...
    'p = perspective / orthographic\nc = change camera\nup/down = BPM +/- 5']));

%% Animation loop
% tSince = seconds since the last beat. Heart, blood and ECG are all functions of it.
tSince = 0;  due = 1;  clk = tic;
while ishghandle(fig)
    dt  = min(toc(clk),0.1);  clk = tic;
    bpm = get(sld,'Value');
    interval = 60/bpm;
    tSince = tSince + dt;

    if earlyFlag                                   % early beat: fire now
        tSince = 0;  due = 1;  earlyFlag = false;
    elseif tSince >= due*interval                  % a beat is due
        if skipFlag
            skipFlag = false;  due = due + 1;      % drop this beat
        else
            tSince = 0;  due = 1;                  % normal beat
        end
    end

    k  = max(1,bpm/90);                            % compress the beat at high BPM
    tt = tSince*k;
    pulse = exp(-((tt-0.20)/0.06)^2) + 0.5*exp(-((tt-0.40)/0.08)^2);   % "lub-dub"

    % Hierarchy: set the matrix of each level (children follow their parent)
    sc = 1 + 0.12*pulse;
    set(H.heart,'Matrix', mat_translate(0,0,H.zc)*mat_scale(sc)*mat_translate(0,0,-H.zc));
    q  = 1 - 0.05*pulse;
    set(H.ventricle,'Matrix', mat_translate(0,0,H.zc)*mat_scale(q,q,1+0.04*pulse)*mat_translate(0,0,-H.zc));
    hp  = H.hinge;                                 % rotation about a pivot, not the origin
    ang = 1.3*min(1,pulse);
    set(H.valve,'Matrix', mat_translate(hp(1),hp(2),hp(3))*mat_rotx(ang)*mat_translate(-hp(1),-hp(2),-hp(3)));

    % Blood: speed follows BPM, with a push at every beat
    s0  = mod(s0 + dt*(bpm/60)*0.25*(0.4 + 1.2*pulse),1);
    pos = interp1(V.u,V.Pc,mod(s0+(0:K-1)'/K,1)) + jit;
    for c = 1:K
        [Xc,Yc,Zc] = applyMatrix(mat_translate(pos(c,1),pos(c,2),pos(c,3)),cx0,cy0,cz0);
        set(hCell(c),'XData',Xc,'YData',Yc,'ZData',Zc);
    end

    % ECG: a few samples per frame so the sharp R spike is not missed
    nsub = 3;
    tSamples = max(0, tt - k*dt*(nsub-1:-1:0)/nsub);
    ecgBuf = [ecgBuf(nsub+1:end), ecgWave(tSamples)];
    set(hECG,'YData',ecgBuf);

    set(lbl,'String',sprintf('Heart rate: %d bpm',round(bpm)));
    drawnow limitrate;
end

%% Nested helper functions (share variables with the main function)
    function onKey(~,evt)
        switch evt.Key
            case 'e',         earlyFlag = true;
            case 's',         skipFlag  = true;
            case 'uparrow',   set(sld,'Value',min(180,get(sld,'Value')+5));
            case 'downarrow', set(sld,'Value',max(40, get(sld,'Value')-5));
            case 'p'
                persp = ~persp;
                if persp, camproj(ax,'perspective'); else, camproj(ax,'orthographic'); end
            case 'c'
                camIdx = 3 - camIdx;               % toggles 1 <-> 2
                applyCam(camIdx);
        end
    end

    function applyCam(idx)
        campos(ax,cams(idx).pos);
        camtarget(ax,cams(idx).tgt);
        camva(ax,cams(idx).va);
        if ~isempty(hLight) && isvalid(hLight), delete(hLight); end
        hLight = camlight(ax,'headlight');         % headlight follows the camera
    end

end % run_project
