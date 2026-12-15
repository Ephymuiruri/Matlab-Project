function B = build_background(fig, gutPalette)
% BUILD_BACKGROUND  Themed backdrop with live body counters, a colour key and fun facts.
%
%   B = build_background(fig, gutPalette)
%     fig         the main figure
%     gutPalette  5x3 organ colours from build_digestive (D.palette)
%
%   Everything is drawn into one full-window 2-D axes (B.ax) that run_project
%   sends to the back with uistack, so the 3-D scene draws over it.  Layers:
%     backdrop   a "medical scanner" image: dark blue-black with a teal glow
%                behind the body and a faint millimetre-paper grid
%     header     title and subtitle, top left
%     counters   live totals since the program started (heartbeats, blood pumped,
%                breaths, air moved, new red blood cells, time), a beating heart
%                symbol and a breath meter.  Updated by background_update.
%     colour key what each colour in the scene means
%     fact card  "Did you know?" facts that fade in and out every B.factPeriod
%                seconds; n skips to the next one, i hides all the info text
% Author(s): (add names)

B.ax = axes('Parent',fig,'Units','normalized','Position',[0 0 1 1], ...
    'XLim',[0 1],'YLim',[0 1],'Visible','off','HitTest','off', ...
    'PickableParts','none');
hold(B.ax,'on');

%% ---- backdrop image ----
% Pixel-sized grid for the default 1100x700 window: a glow centred on the body,
% darker toward the edges, and grid lines every 22 px (brighter every 110 px).
W = 1100;  Hpx = 700;
[px,py] = meshgrid(0:W-1,0:Hpx-1);
r = hypot(px-0.34*W, py-0.58*Hpx)/W;
glow = exp(-(r/0.30).^2);
base = [0.035 0.045 0.065];
glowColor = [0.10 0.20 0.24];
minor = mod(px,22) < 1 | mod(py,22) < 1;
major = mod(px,110) < 1 | mod(py,110) < 1;
img = zeros(Hpx,W,3);
for c = 1:3
    img(:,:,c) = base(c)+glow*(glowColor(c)-base(c)) ...
        +(0.010+0.020*glow).*minor+(0.020+0.030*glow).*major;
end
image('Parent',B.ax,'XData',[0 1],'YData',[0 1],'CData',img,'HitTest','off');
% a faint ECG trace running across the bottom of the screen, like a monitor
t = linspace(0,4.2,900);
trace = 0.035*ecgWave(mod(t,1.05));
plot(B.ax,0.02+0.64*t/4.2,0.205+trace,'Color',[0.12 0.42 0.32],'LineWidth',1,'HitTest','off');

%% ---- header ----
B.title = text(B.ax,0.02,0.965,'THE LIVING BODY','FontSize',17,'FontWeight','bold', ...
    'Color',[0.86 0.96 0.95]);
B.subtitle = text(B.ax,0.02,0.932,'heart  \cdot  lungs  \cdot  gut   -   three systems, one rhythm', ...
    'FontSize',9.5,'FontAngle','italic','Color',[0.50 0.74 0.72]);

accent = [0.40 0.95 0.75];
label = [0.62 0.70 0.72];
value = [0.95 0.97 0.97];

%% ---- live counters ----
info = gobjects(0);
info(end+1) = text(B.ax,0.02,0.875,'LIVE  \cdot  SINCE YOU PRESSED RUN','FontSize',8.5, ...
    'FontWeight','bold','Color',accent);
names = {'Heartbeats','Blood pumped','Breaths','Air moved','New red blood cells','Time running'};
B.counter = gobjects(1,numel(names));
rowY = 0.835-0.034*(0:numel(names)-1);
for k = 1:numel(names)
    info(end+1) = text(B.ax,0.02,rowY(k),names{k},'FontSize',9,'Color',label); %#ok<AGROW>
    B.counter(k) = text(B.ax,0.215,rowY(k),'0','FontSize',9.5,'FontName','FixedWidth', ...
        'FontWeight','bold','Color',value,'HorizontalAlignment','right');
end
B.heartIcon = text(B.ax,0.232,rowY(1),char(9829),'FontSize',12,'Color',[1 0.25 0.30], ...
    'HorizontalAlignment','center');
% breath meter: an empty bar that fills as the lungs fill
barY = rowY(end)-0.040;
info(end+1) = text(B.ax,0.02,barY,'Lungs','FontSize',9,'Color',label);
info(end+1) = rectangle(B.ax,'Position',[0.075 barY-0.008 0.14 0.016], ...
    'Curvature',0.6,'FaceColor',[0.08 0.10 0.13],'EdgeColor',[0.30 0.40 0.42]);
B.breathBar = rectangle(B.ax,'Position',[0.075 barY-0.008 0.001 0.016], ...
    'Curvature',0.6,'FaceColor',[0.95 0.55 0.62],'EdgeColor','none');
B.barX = [0.075 0.14];

%% ---- colour key ----
keyY = barY-0.060;
info(end+1) = text(B.ax,0.02,keyY,'COLOUR KEY','FontSize',8.5,'FontWeight','bold','Color',accent);
keyNames = {'Heart muscle','Arteries: oxygen-rich','Veins: oxygen-poor','Lungs','Liver', ...
    'Stomach','Pancreas','Small intestine','Large intestine','Bone'};
keyColors = [0.62 0.13 0.12; 0.90 0.12 0.10; 0.20 0.42 0.95; 0.88 0.58 0.60; ...
    gutPalette; 0.95 0.93 0.88];
for k = 1:numel(keyNames)
    y = keyY-0.033*k;
    info(end+1) = plot(B.ax,0.027,y,'o','MarkerSize',7,'MarkerFaceColor',keyColors(k,:), ...
        'MarkerEdgeColor',0.6*keyColors(k,:)); %#ok<AGROW>
    info(end+1) = text(B.ax,0.042,y,keyNames{k},'FontSize',9,'Color',label); %#ok<AGROW>
end

%% ---- fact card ----
B.card = [0.462 0.595 0.212 0.305];        % x y width height
info(end+1) = rectangle(B.ax,'Position',B.card,'Curvature',0.08, ...
    'FaceColor',[0.05 0.07 0.10],'EdgeColor',[0.22 0.38 0.40],'LineWidth',1);
B.factHead = text(B.ax,B.card(1)+0.012,B.card(2)+B.card(4)-0.030,'', ...
    'FontSize',9,'FontWeight','bold','Color',accent);
B.factBody = text(B.ax,B.card(1)+0.012,B.card(2)+B.card(4)-0.065,'', ...
    'FontSize',9.5,'Color',value,'VerticalAlignment','top');
B.factFoot = text(B.ax,B.card(1)+0.012,B.card(2)+0.022,'', ...
    'FontSize',8,'FontAngle','italic','Color',[0.45 0.55 0.57]);
info = [info, B.counter, B.heartIcon, B.breathBar, B.factHead, B.factBody, B.factFoot];
B.info = info;
set(B.info,'HitTest','off');

B.facts = factList();
B.factPeriod = 11;      % seconds each fact stays up
B.fade = 0.7;           % seconds to fade in or out
B.bg = [0.05 0.07 0.10];
B.factIdx = 0;          % background_update moves to fact 1 on its first call
B.factT = B.factPeriod;

%% ---- counter state ----
B.beats = 0;
B.blood = 0;            % mL
B.breaths = 0;
B.elapsed = 0;          % s
B.prevBeatTime = 0;
B.prevBreath = 0;
B.sinceText = 1;        % time since the counter text was last redrawn
end

function facts = factList()
heart = [1.00 0.45 0.45];  blood = [1.00 0.40 0.62];  lungs = [1.00 0.68 0.74];
gut = [0.98 0.78 0.48];    bone = [0.92 0.90 0.82];   tip = [0.40 0.95 0.75];
F = {
 'heart', heart, 'Your heart beats about 100,000 times a day: roughly 3 billion beats in a lifetime.'
 'lungs', lungs, 'Your lungs hold about 480 million tiny air sacs called alveoli. Spread flat, their surface would cover about 70 square metres.'
 'digestion', gut, 'The small intestine is about 6 metres long, folded to fit inside the abdomen. The large intestine adds about 1.5 metres more.'
 'try it', tip, 'Press 4 for sprint pace and watch the breathing speed up along with the heart, just as it does in a real body.'
 'heart', heart, 'The sinoatrial node, a tiny patch of cells in the right atrium, is the heart''s own pacemaker. It sets a resting rate of 60 to 100 beats per minute.'
 'blood', blood, 'Laid end to end, an adult''s blood vessels would stretch about 100,000 km: more than twice around the Earth.'
 'digestion', gut, 'Peristalsis, waves of muscle squeezing, pushes food along the gut. It works even upside down, which is why you can swallow while standing on your head.'
 'lungs', lungs, 'The left lung is smaller than the right. It has two lobes instead of three, leaving room for the heart.'
 'heart', heart, 'Reading the ECG: the P wave is the signal spreading through the atria, the QRS spike is it sweeping through the ventricles, and the T wave is the ventricles resetting.'
 'digestion', gut, 'The liver handles hundreds of jobs, from storing energy to clearing toxins, and can regrow to full size from about a quarter of its tissue.'
 'try it', tip, 'Press f to see blood stream through the vessels: bright red is oxygen-rich, dark purple is oxygen-poor.'
 'blood', blood, 'Bone marrow makes about 2 million new red blood cells every second. Each one lives for about 120 days.'
 'skeleton', bone, 'An adult has 206 bones. A newborn has nearly 300: many of them fuse together as we grow.'
 'digestion', gut, 'The stomach renews its lining every few days, so it does not digest itself in its own acid.'
 'lungs', lungs, 'At rest you take 12 to 20 breaths a minute, each moving about half a litre of air.'
 'digestion', gut, 'Besides making insulin, the pancreas releases about 1.5 litres of digestive juice a day.'
 'heart', heart, 'At rest the heart pumps about 5 litres of blood a minute: about all the blood in an adult''s body, every single minute.'
 'try it', tip, 'Press g to switch the digestive system between see-through, solid and hidden, and l to do the same for the lungs.'
};
facts = struct('tag',F(:,1),'color',F(:,2),'text',F(:,3));
end
