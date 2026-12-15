function v = ecgWave(tt)
% ECGWAVE  One heartbeat of an ECG-like signal built from Gaussian bumps.
%   tt = time since the beat started (already scaled). Works on vectors.
%   P, Q, R, S and T waves:
% Author(s): (add names)
v =  0.12*exp(-((tt-0.05)/0.04 ).^2) ...   % P
   - 0.10*exp(-((tt-0.16)/0.02 ).^2) ...   % Q
   + 1.00*exp(-((tt-0.19)/0.025).^2) ...   % R
   - 0.25*exp(-((tt-0.22)/0.02 ).^2) ...   % S
   + 0.30*exp(-((tt-0.38)/0.06 ).^2);      % T
end
