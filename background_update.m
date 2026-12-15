function B = background_update(B, dt, beatTime, pulse, breathPhase, breathLevel, strokeVolume)
% BACKGROUND_UPDATE  Count beats and breaths, animate the info icons, rotate the facts.
%   beatTime     time since the last beat (run_project's tSince); a beat has
%                happened whenever it drops back toward zero
%   pulse        ventricular activation 0..1, makes the heart symbol jump
%   breathPhase  0..1 breathing cycle; a breath is counted each time it wraps
%   breathLevel  0 (out) .. 1 (in), fills the lungs meter
%   Returns B because the counters and fact timer are stored in it.
% Author(s): (add names)

if beatTime < B.prevBeatTime
    B.beats = B.beats+1;
    B.blood = B.blood+strokeVolume;
end
B.prevBeatTime = beatTime;
if breathPhase < B.prevBreath
    B.breaths = B.breaths+1;
end
B.prevBreath = breathPhase;
B.elapsed = B.elapsed+dt;

% The heart symbol and breath bar move every frame; the numbers are redrawn
% 5 times a second, which is plenty to read and keeps the frame rate up.
set(B.heartIcon,'FontSize',12+7*min(pulse,1));
set(B.breathBar,'Position',[B.barX(1) get(B.breathBar,'Position')*[0;1;0;0] ...
    max(0.001,B.barX(2)*breathLevel) 0.016]);
B.sinceText = B.sinceText+dt;
if B.sinceText >= 0.2
    B.sinceText = 0;
    values = {sprintf('%d',B.beats), sprintf('%.1f L',B.blood/1000), ...
        sprintf('%d',B.breaths), sprintf('%.1f L',0.5*B.breaths), ...
        sprintf('%.0f million',2*B.elapsed), ...
        sprintf('%02d:%02d',floor(B.elapsed/60),floor(mod(B.elapsed,60)))};
    for k = 1:numel(values)
        set(B.counter(k),'String',values{k});
    end
end

% Fact card: fade in, hold, fade out, then show the next fact.
B.factT = B.factT+dt;
if B.factT >= B.factPeriod
    B.factT = 0;
    B.factIdx = mod(B.factIdx,numel(B.facts))+1;
    f = B.facts(B.factIdx);
    set(B.factHead,'String',['DID YOU KNOW?   ' upper(f.tag)],'UserData',f.color);
    set(B.factBody,'String',wrapLines(f.text,34));
    set(B.factFoot,'String',sprintf('fact %d of %d   \\cdot   n = next,  i = hide info', ...
        B.factIdx,numel(B.facts)));
end
a = min([1, B.factT/B.fade, (B.factPeriod-B.factT)/B.fade]);
a = max(a,0);
headColor = get(B.factHead,'UserData');
set(B.factHead,'Color',B.bg+a*(headColor-B.bg));
set(B.factBody,'Color',B.bg+a*([0.95 0.97 0.97]-B.bg));
end

function lines = wrapLines(str,width)
words = strsplit(str,' ');
lines = {};
line = '';
for k = 1:numel(words)
    if isempty(line)
        candidate = words{k};
    else
        candidate = [line ' ' words{k}];
    end
    if numel(candidate) > width && ~isempty(line)
        lines{end+1} = line; %#ok<AGROW>
        line = words{k};
    else
        line = candidate;
    end
end
lines{end+1} = line;
end
