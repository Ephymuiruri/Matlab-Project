function lungs_update(L, b)
% LUNGS_UPDATE  Breathe: b = 0 is fully out, b = 1 is fully in.
%   Each lung is scaled about its own top inner corner with OUR matrices, so it
%   widens outward and grows mostly downward.  The airway does not move.
% Author(s): (add names)
b = min(max(b,0),1);
s = 1 + b*L.expand;
for k = 1:2
    a = L.anchor(k,:);
    set(L.lung(k),'Matrix',mat_translate(a(1),a(2),a(3))*mat_scale(s(1),s(2),s(3)) ...
        *mat_translate(-a(1),-a(2),-a(3)));
end
end
