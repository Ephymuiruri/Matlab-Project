function demo_heart()
% DEMO_HEART  Run the heart on its own: no vessel loop, no simulation, just a fake beat.
%   Use it to test build_heart and heart_update before the other modules exist.
%   Keys (click the figure first):
%       v = see-through muscle       c = switch between overview and close-up camera
%       t = change the tilt of the ventricles (try 0, 20, 40 degrees)
%   Close the window to stop.
% Author(s): Misati

bg  = [0.06 0.06 0.09];
fig = figure('Name','demo_heart','NumberTitle','off','Color',bg,'Position',[100 100 900 760]);
ax  = axes('Parent',fig,'Color',bg);
hold(ax,'on');
axis(ax,[-1.3 1.5 -1.0 0.9 -1.5 1.5]);
daspect(ax,[1 1 1]);
axis(ax,'vis3d');
axis(ax,'off');

H = build_heart(ax);

tg = H.centroid + [0 0 0.35];                       % aim the camera at the heart, not at the origin
cams(1).pos = tg + [2.2 -5.0 1.1];  cams(1).tgt = tg;                  cams(1).va = 30;   % overview
cams(2).pos = tg + [1.4 -3.4 0.6];  cams(2).tgt = H.centroid;          cams(2).va = 30;   % close-up
camproj(ax,'perspective');
light('Parent',ax,'Position',[-4 -3 4],'Style','infinite','Color',[0.5 0.5 0.6]);
hl = camlight(ax,'headlight');
lighting(ax,'gouraud');             % (do not call  material  here: it would overwrite our materials)
camIdx = 1;
applyCam();

setappdata(fig,'xray',false);
set(fig,'KeyPressFcn',@onKey);

bpm = 75;
T   = 60/bpm;
t0  = tic;
while ishghandle(fig)
    t  = toc(t0);
    tt = mod(t, T);
    ta = mod(t + 0.10, T);                                          % atria run 0.1 s ahead
    p  = exp(-((tt-0.20)/0.06)^2) + 0.5*exp(-((tt-0.40)/0.08)^2);   % ventricle pulse
    pa = exp(-((ta-0.20)/0.06)^2) + 0.5*exp(-((ta-0.40)/0.08)^2);   % atria pulse
    heart_update(H, min(p,1), min(pa,1), getappdata(fig,'xray'));
    drawnow limitrate;
end

    function onKey(f,evt)
        switch evt.Key
            case 'v'
                setappdata(f,'xray', ~getappdata(f,'xray'));
            case 'c'
                camIdx = 3 - camIdx;
                applyCam();
            case 't'
                if H.tiltDeg(1) > 30
                    H.tiltDeg = [0 0];
                elseif H.tiltDeg(1) > 10
                    H.tiltDeg = [40 15];
                else
                    H.tiltDeg = [20 8];
                end
        end
    end

    function applyCam()
        campos(ax,cams(camIdx).pos);
        camtarget(ax,cams(camIdx).tgt);
        camva(ax,cams(camIdx).va);
        if ~isempty(hl) && isvalid(hl), delete(hl); end
        hl = camlight(ax,'headlight');          % the headlight does not follow the camera by itself
    end

end % demo_heart