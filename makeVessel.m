function V = makeVessel(ax)
% MAKEVESSEL  Vessel loop (the blood's parametric path), tube, and connectors.
%   V.Pc  path points (closed, first point repeated at the end)
%   V.u   arc-length parameter in [0,1] for each point (even speed along the path)
% Author(s): (add names)
hold(ax,'on');
th = linspace(0,2*pi,400)';  th(end) = [];
P  = [2.4*cos(th), 0.3*sin(2*th), -0.35 + 1.5*sin(th)];   % n-by-3
V.Pc = [P; P(1,:)];

seg = sqrt(sum(diff(V.Pc).^2,2));
cum = [0; cumsum(seg)];
V.u = cum/cum(end);

tubeColor = [0.90 0.35 0.35];
[X,Y,Z] = makeTube(V.Pc,0.12,16);
surf(ax,X,Y,Z,'FaceColor',tubeColor,'FaceAlpha',0.28,'EdgeColor','none','FaceLighting','gouraud');

% short vertical connectors between the heart and the loop (top and bottom)
Ptop = [zeros(20,1), zeros(20,1), linspace(0.25,1.15,20)'];
Pbot = [zeros(20,1), zeros(20,1), linspace(-1.85,-0.95,20)'];
for C = {Ptop, Pbot}
    [X,Y,Z] = makeTube(C{1},0.12,16);
    surf(ax,X,Y,Z,'FaceColor',tubeColor,'FaceAlpha',0.28,'EdgeColor','none','FaceLighting','gouraud');
end
end

function [X,Y,Z] = makeTube(P,R,nSides)
% Wrap a tube of radius R around the path P (n-by-3).
n  = size(P,1);
T  = [gradient(P(:,1)), gradient(P(:,2)), gradient(P(:,3))];   % tangent
T  = T ./ sqrt(sum(T.^2,2));
Nn = cross(T,repmat([0 1 0],n,1),2);                           % sideways vector
Nn = Nn ./ sqrt(sum(Nn.^2,2));
Bn = cross(T,Nn,2);                                            % third direction
ang = linspace(0,2*pi,nSides);
X = P(:,1) + R*(Nn(:,1)*cos(ang) + Bn(:,1)*sin(ang));
Y = P(:,2) + R*(Nn(:,2)*cos(ang) + Bn(:,2)*sin(ang));
Z = P(:,3) + R*(Nn(:,3)*cos(ang) + Bn(:,3)*sin(ang));
end
