function record_demo(goFile,duration)
% RECORD_DEMO  Play the cue sheet in RECORDING_PLAN.md on the running model.
%   record_demo                 starts at once and runs for 180 s (record it yourself)
%   record_demo(goFile)         used by record_demo.sh: waits until goFile exists, so
%                               OBS can start recording first
% Keys are sent to run_project's own key handler by a timer and a caption at the
% top of the window says what each key does.  The window closes at the end.

if nargin < 1, goFile = ''; end
if nargin < 2, duration = 180; end

% time (s), keys to press, caption
cues = {
      0.0, {},              'Beating Heart and Circulation: heart, lungs and digestive system inside a skeleton'
     15.0, {'i'},           'i: hide / show the info overlay'
     18.5, {'i'},           'i: hide / show the info overlay'
     22.0, {'n'},           'n: next "Did you know?" fact'
     27.0, {'2'},           'Keys 1-4: heart-rate presets (rest / normal / brisk / sprint)'
     35.0, {'3'},           '3: brisk, 125 bpm - faster ECG, breathing and cardiac output'
     45.0, {'4'},           '4: sprint, 165 bpm'
     55.0, {'slider:90'},   'Slider: any heart rate from 40 to 180 bpm'
     59.0, {'1'},           '1: back to resting, 65 bpm'
     62.0, {'e'},           'e: early beat (watch the ECG)'
     66.0, {'e'},           'e: early beat (watch the ECG)'
     71.0, {'s'},           's: skip the next beat'
     80.0, {'b'},           'b: bone transparency 0.15'
     83.5, {'b'},           'b: bone transparency 0.95'
     87.0, {'b'},           'b: bones hidden'
     90.0, {'l'},           'l: lungs solid (they breathe in time with the heart rate)'
     95.0, {'l'},           'l: lungs hidden'
    100.0, {'g'},           'g: digestive system solid - peristalsis wave along the gut'
    105.0, {'g'},           'g: digestive system hidden'
    110.0, {'b','l','g'},   'Everything back'
    115.0, {'z'},           'z: heart close-up (3-level hgtransform hierarchy, our own 4x4 matrices)'
    130.0, {'v'},           'v: see-through heart - valve and aortic root inside'
    142.0, {'v'},           'v: solid heart again'
    144.0, {'z'},           'z: back to the full skeleton'
    147.0, {'f'},           'f: blood flow - red oxygen-rich, purple oxygen-poor; arteries surge each beat'
    162.0, {'f'},           'f: blood flow off'
    164.0, {'c'},           'c: camera views (6 presets)'
    167.0, {'c'},           'c: camera views (6 presets)'
    170.0, {'c'},           'c: camera views (6 presets)'
    172.0, {'p'},           'p: orthographic projection'
    173.5, {'p'},           'p: perspective projection'
    175.0, {'o'},           'o: slow orbit - thank you for watching!'
};

st = struct('t0',[],'cue',1,'fig',[],'cap',[],'ready',false);
tmr = timer('ExecutionMode','fixedSpacing','Period',0.05,'BusyMode','drop', ...
    'TimerFcn',@safeTick);
start(tmr);
cleanup = onCleanup(@() delete(tmr));
run_project();        % blocks until the window is closed

    function safeTick(~,~)
        try
            tick();
        catch err
            fprintf(2,'record_demo: %s\n',err.message);
        end
    end

    function tick()
        if ~st.ready
            fig = findobj(0,'Type','figure','Name','Beating Heart and Circulation');
            if isempty(fig) || isempty(findobj(fig,'Style','slider')), return; end
            st.fig = fig(1);
            set(st.fig,'WindowState','maximized');
            st.cap = annotation(st.fig,'textbox',[0.02 0.955 0.64 0.04], ...
                'String','','Color',[1 0.93 0.6],'FontSize',14,'FontWeight','bold', ...
                'EdgeColor','none','BackgroundColor',[0.08 0.09 0.11], ...
                'VerticalAlignment','middle','HorizontalAlignment','center');
            figure(st.fig);
            st.ready = true;
            if ~isempty(goFile)
                fid = fopen([goFile '.ready'],'w'); fclose(fid);
                fprintf('record_demo: ready, waiting for %s\n',goFile);
            end
        end
        if isempty(st.t0)
            if ~isempty(goFile) && ~isfile(goFile), return; end
            figure(st.fig);
            st.t0 = tic;
            fprintf('record_demo: started\n');
        end
        if ~ishghandle(st.fig), return; end
        t = toc(st.t0);
        while st.cue <= size(cues,1) && t >= cues{st.cue,1}
            set(st.cap,'String',cues{st.cue,3});
            keys = cues{st.cue,2};
            for k = 1:numel(keys)
                press(keys{k});
            end
            st.cue = st.cue+1;
        end
        if t >= duration+1
            fprintf('record_demo: finished after %.1f s\n',t);
            stop(tmr);
            delete(st.fig);
        end
    end

    function press(key)
        if startsWith(key,'slider:')
            set(findobj(st.fig,'Style','slider'),'Value',str2double(key(8:end)));
        else
            fcn = get(st.fig,'WindowKeyPressFcn');
            fcn(st.fig,struct('Key',key,'Character',key,'Modifier',{{}}));
        end
    end
end
