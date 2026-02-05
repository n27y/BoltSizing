function [best_bolt_index, torque, preload, maxshear, maxaxial] = boltsizing(x, y, fcx, fcy, fcz, forceX, forceY, forceZ, ftys, Fuss, Le, Futs, FS)

G = readtable('Bolt Sizing Chart.xlsx', 'VariableNamingRule', 'modify');

% optsT = detectImportOptions("Bolting Configura.xlsx");
% optsT.VariableNamesRange = 'A2';
% optsT.DataRange = 'A3';
% T = readtable("Bolting Configura.xlsx", optsT);

% forceX = T.fx(1);
% forceY = T.fy(1);

forcemag = norm([forceX, forceY]);

% fcx = T.fcx(1);
% fcy = T.fcy(1);
% fcz = T.fcz(1);

h = fcz;

FF = 1.15;
FSS = 1.4;

% ftys = T.ftys(1);

%% Shear load calculation
% centroid
cx = mean(x);
cy = mean(y);

m2 = forceY / forceX;
m1 = - 1 / m2;

% intersection between force arm and centroid

if (abs(m1 - m2) < 1e-6)
    l = 0;
else
    xint = (m1 * cx - m2 * fcx + fcy - cy) / (m1 - m2);
    yint = cy + m1 * (xint - cx);

    % Length of intersection line (arm)
    l = sqrt((xint - cx) ^ 2 + (yint - cy) ^ 2);
end

% squared sum of distances between bolts and centroid
dxsq = (x - cx).^2;
dysq = (y - cy).^2;

sumsq = sum(dxsq + dysq);

% distance between each bolt and the centroid
r = hypot(x - cx, y - cy);

% Shear load final calculation
directShear = forcemag / length(x);

momentShear = forcemag .* l .* r ./ sumsq;
momentShear(isnan(momentShear)) = 0;

totalShear = directShear + momentShear;

% Highest shear on a bolt
sadBolt = max(totalShear);

%% Tensile load calculation
% forceZ = T.fz;
% forceZ = forceZ(1);

% Base loading in each bolt - squared distance
baseload = forceZ .* (hypot(x - fcx, y - fcy)) .^ 2 ./ sum((hypot(x - fcx, y - fcy)) .^ 2);

% Geometric distance from every bolt to load
l_bf = hypot(x - fcx, y - fcy);

% 2 closest bolts to load
[min2, mini2] = mink(l_bf, 2);

% 2 furthest bolts to load
[max2, maxi2] = maxk(l_bf, 2);

tspmo = 10; % temp scaling
farslop = (fcy - cy) / (fcx - cx);
fary = (cy - fcy) * tspmo;
farx = (cx - fcx) * tspmo;

taxes = hypot(farx - x, fary - y);

[max2, maxi2] = mink(taxes, 2);

% x = T.x;
% y = T.y;

[in, on] = inpolygon(fcx, fcy, x, y);



% Pure z-loading
if (~in)
    % Determine if closest point is edge or corner
    if (~isEdge(fcx, fcy, x(mini2), y(mini2))) % if corner
        if (forceZ < 0)
            % neutral axis on closest corner
            m_fc = (cy - fcy) / (cx - fcx);
            nam = -1 / m_fc;
            nx = x(mini2(1));
            ny = y(mini2(1));
            disp(["Corner at: ", nx, ny]);
            disp(1);
        else
            if (~isEdge(fcx, fcy, x(maxi2), y(maxi2))) % if corner
                % neutral axis on furthest corner
                m_fc = (cy - fcy) / (cx - fcx);
                nam = -1 / m_fc;
                nx = x(maxi2(1));
                ny = y(maxi2(1));
                disp(["Corner at: ", nx, ny]);
                disp(2);
            else
                % neutral axis on furthest edge
                nam = (y(maxi2(1)) - y(maxi2(2))) / (x(maxi2(1)) ...
                    - x(maxi2(2)));
                nx = x(maxi2(1));
                ny = y(maxi2(1));
                disp(["Corner at: ", nx, ny]);
                disp(3);
            end
        end
    else
        if (forceZ < 0)
            % neutral axis on closest edge
            nam = (y(mini2(1)) - y(mini2(2))) / (x(mini2(1)) ...
                - x(mini2(2)));
            nx = x(mini2(1));
            ny = y(mini2(1));
            disp(["Corner at: ", nx, ny]);
            disp(4);
        else
            if (~isEdge(fcx, fcy, x(maxi2), y(maxi2))) % if corner
                % neutral axis on furthest corner
                m_fc = (cy - fcy) / (cx - fcx);
                nam = -1 / m_fc;
                nx = x(maxi2(1));
                ny = y(maxi2(1));
                disp(["Corner at: ", nx, ny]);
                disp(5)
            else
                % neutral axis on furthest edge
                nam = (y(maxi2(1)) - y(maxi2(2))) / (x(maxi2(1)) ...
                    - x(maxi2(2)));
                nx = x(maxi2(1));
                ny = y(maxi2(1));
                disp(["Corner at: ", nx, ny]);
                disp(6)
            end
        end
    end
    disp(['Nam: ', nam]);
else
    % In the direction of the centroid, draw the furthest line on
    % corner/edge
    % Draw a line from laod to centroid and place a point arbitrarily very
    % far from the centroid, away from teh bolt (centroid in between the
    % load and point) and run corner analysis on that point
    xdiff = fcx - cx;
    ydiff = fcy - cy;
    k = 10e6; % Arbitrary scale

    % Create the faraway point
    dcx = cx + k * xdiff;
    dcy = cy - k * ydiff;

    % Geometric distance from every bolt to created point
    l_bi = hypot(x - dcx, y - dcy);

    % 2 closest bolts to load
    [dmin2, dmini2] = mink(l_bi, 2);

    if (ForceZ > 0)
        % Far corner/edge analysis
        if (~isEdge(dcx, dcy, x(dmini2), y(dmini2))) % if corner
            % neutral axis on closest corner to new point
            m_fc = (cy - dcy) / (cx - dcx);
            nam = -1 / m_fc;
            nx = x(dmini2(1));
            ny = y(dmini2(1));
        else
            % neutral axis on closest edge to new point
            nam = (y(dmini2(1)) - y(dmini2(2))) / (x(dmini2(1)) ...
                - x(dmini2(2)));
            nx = x(dmini2(1));
            ny = y(dmini2(1));
        end
    else % Use the corner/edge closest to the load
        if (~isEdge(fcx, fcy, x(mini2), y(mini2)))
            % neutral axis on closest corner to load
            m_fc = (cy - fcy) / (cx - fcx);
            nam = -1 / m_fc;
            nx = x(mini2(1));
            ny = y(mini2(1));
        else
            % neutral axis on closest edge to load
            nam = (y(mini2(1)) - y(mini2(2))) / (x(mini2(1)) ...
                - x(mini2(2)));
            nx = x(mini2(1));
            ny = y(mini2(1));
        end
    end
end

% <forceX, forceY> at height h loading
% Find the largest dancing line in the direction of the centroid
% Find the largest line that is also somewhat aligned. Give an arbitrary
% 95-5 favor to alignment

% Find every line created by the pairs (x, y) and project them onto the
% line formed by (fcx, fcy) on slope forceY/forceX. Choose an arbitrarily
% faraway point on this line and determine if at least one of the projected
% lines is closer to the faraway point than fcx, fcy

% This is to make sure the neutral axis is on the 'correct' side of the
% load
fc = [fcx, fcy];

target_slope = - 1 / ((fcy - cy) / (fcx - cx));
k = (fcy - cy) / (fcx - cx);

ucx = fcx + k * (forceX);
ucy = fcy - k * (forceY);
uc = [ucx, ucy];
slopeF = forceY / forceX;

% 2. Generate all combinations of point indices
n = length(x);
pairs = nchoosek(1:n, 2);
numPairs = size(pairs, 1);

% 3. Calculate Raw Metrics (Length and Slope)
lengths = zeros(numPairs, 1);
slopes = zeros(numPairs, 1);

for i = 1:numPairs
    idx1 = pairs(i,1);
    idx2 = pairs(i,2);

    % Euclidean Distance: sqrt((x2-x1)^2 + (y2-y1)^2)
    lengths(i) = sqrt((x(idx2) - x(idx1))^2 + (y(idx2) - y(idx1))^2);

    % Slope: dy/dx
    slopes(i) = (y(idx2) - y(idx1)) / (x(idx2) - x(idx1));
end

% 4. Geometric Constraint: Projection Logic
% Define direction of projection line
v = [1, slopeF];
u_hat = v / norm(v);

isValid = false(numPairs, 1);

for i = 1:numPairs
    % Define the two points in the current pair
    P1 = [x(pairs(i,1)), y(pairs(i,1))];
    P2 = [x(pairs(i,2)), y(pairs(i,2))];

    % Project points onto the line passing through fc
    proj1 = fc + dot(P1 - fc, u_hat) * u_hat;
    % disp(proj1);
    proj2 = fc + dot(P2 - fc, u_hat) * u_hat;
    % disp(proj2);

    % Check if at least ONE projection is closer to uc than fc
    if (norm(proj1 - fc) > norm(proj1 - uc)) || (norm(proj2 - fc) < norm(proj2 - uc))
        isValid(i) = true;
    end
end

% 5. Normalize and Score (95% Slope Similarity, 5% Length) — "feels right"
% Slope similarity: 1 is perfect match, 0 is worst match
slope_diff = ((slopes - target_slope));
slope_diff(isinf(slope_diff)) = 0;
norm_slope = 1 - (slope_diff - min(slope_diff)) / (max(slope_diff) - min(slope_diff));

% Length: 1 is longest, 0 is shortest
norm_length = (lengths - min(lengths)) / (max(lengths) - min(lengths));

% Combine Scores
scores = (0.95 * norm_slope) + (0.05 * norm_length);

% Apply the geometric validity filter (Invalid pairs get -Inf)
% scores(~isValid) = -Inf;

% 6. Identify and Extract the Winner
[maxScore, bestIdx] = max(scores);

if isinf(maxScore)
    error('No line combinations met the proximity constraint.');
else
    bestPairIndices = pairs(bestIdx, :);

    % Extract the actual X and Y coordinates
    best_line_x = x(bestPairIndices);
    best_line_y = y(bestPairIndices);

    % Display Results
    fprintf('Winner: Points %d and %d\n', bestPairIndices(1), bestPairIndices(2));
    fprintf('Final Score: %.2f | Length: %.2f | Slope: %.2f\n', ...
        maxScore, lengths(bestIdx), slopes(bestIdx));
    % disp(norm_slope);
    disp(target_slope)
end

bp1x = best_line_x(1);
bp1y = best_line_y(1);

bp2x = best_line_x(2);
bp2y = best_line_y(2);

nam2 = (bp2y - bp1y) / (bp2x - bp1x);
nx2  = bp2x;
ny2 =  bp2y;

normalVec = [nam2, -1];
forceVec = [forceX, forceY];

% 3. Determine which side the force vector is "pointing" towards
% We use the sign of the dot product to see if force aligns with the normal
forceDirectionSign = sign(dot(forceVec, normalVec));

% 4. Evaluate the line equation for all points (x, y)
% sideValue > 0 means point is on one side, < 0 means the other
sideValue = nam2 * x - y + (ny2 - nam2 * nx2);

% 5. Logic to pick the "Other" side
% If you define "Other" as the side the force is NOT pointing towards:
idxOtherSide = sign(sideValue) ~= forceDirectionSign;

% 6. Extract the points
x_other = x(idxOtherSide);
y_other = y(idxOtherSide);

idx2t = find(idxOtherSide);
idx2c = find(~idxOtherSide);

% 1. Handle the coefficients robustly
if isinf(nam)
    % Vertical Line Case: x - nx = 0
    % Side depends only on the x-coordinate
    ref_val = fcx - nx;
    point_vals = x - nx;
else
    % General Case: nam*x - y + (ny - nam*nx) = 0
    A = nam;
    B = -1;
    C = ny - nam * nx;

    % Calculate "distance" (side value) for reference and points
    ref_val = A*fcx + B*fcy + C;
    point_vals = A*x + B*y + C;
end

% 2. Compare signs
% Same side means (sign of point) == (sign of reference)
mask = (sign(point_vals) == sign(ref_val));

idx1t = find(mask);
idx1c = find(~mask);

% 3. Apply the filter
x_filtered = x(mask);
y_filtered = y(mask);

xf1t = x;
xf2t = x;
yf1t = y;
yf2t = y;

xf1c = x;
xf2c = x;
yf1c = y;
yf2c = y;

if (forceZ > 0)
    xf1t(~mask) = NaN;
    yf1t(~mask) = NaN;

    xf1c(mask) = NaN;
    yf1c(mask) = NaN;
else
    xf1tx(mask) = NaN;
    yf1t(mask) = NaN;

    xf1c(~mask) = NaN;
    yfc1(~mask) = NaN;
end

xf2t = x_other;
yf2t = y_other;

xf2c = x(~idxOtherSide);
yf2c = y(~idxOtherSide);

% plot(xf1t, yf1t, 'gx', 'MarkerSize', 10);
% hold on;
% plot(xf1c, yf1c, 'go', 'MarkerSize', 10);
% plot(xf2t, yf2t, 'rx', 'MarkerSize', 10);
% plot(xf2c, yf2c, 'ro', 'MarkerSize', 10);
%
% plot(cx, cy, 'bx', 'MarkerSize',10);
%
% xxx = linspace(min(x), max(x), 100);
% y1 = nam * (xxx - nx) + ny;
% y2 = nam2 * (xxx - nx2) + ny2;
% xlim([-1, 10]);
% ylim([-1, 10]);
%
% plot(xxx, y1, 'Color', 'y', 'LineWidth',2);
% plot(xxx, y2, 'Color', 'b', 'LineWidth',2);
%
% plot(nx, ny, 'ro', 'MarkerSize', 5, 'MarkerFaceColor', 'r')
% plot(nx2, ny2, 'ro', 'MarkerSize', 5, 'MarkerFaceColor', 'b')
% plot(fcx, fcy, 'ro', 'MarkerSize', 5, 'MarkerFaceColor', 'c')

A1 = nam;
A2 = nam2;
B = -1;

C1 = ny - nam * nx;
C2 = ny2 - nam2 * nx2;

if isinf(nam)
    % For a vertical line, distance is just the horizontal difference
    distancest = abs(xf1t - nx);
    distancesc = abs(xf1c - nx);

    distancest2 = abs(xf2t - nx2);
    distancesc2 = abs(xf2c - nx2);
else
    distancest = abs(A * xf1t + B * yf1t + C) / sqrt(A ^ 2 ...
        + B ^ 2);
    distancesc = abs(A * xf1c + B * yf1c + C) / sqrt(A ^ 2 ...
        + B ^ 2);

    distancest2 = abs(A2 * xf2t + B * yf2t + C2) / sqrt(A2 ^ 2 ...
        + B ^ 2);
    distancesc2 = abs(A2 * xf2c + B * yf2c + C2) / sqrt(A2 ^ 2 ...
        + B ^ 2);
end

% Padding the distances

maxlength = length(x);

for iddx = 1:maxlength

end

% Smallest distance between bolts as baseline
ligma = min(lengths);
% Largest distance between a bolt and force as baseline
laurel = max(l_bf);

% The worst possible load. All calculated loads above this value will be
% capped to this for tension and compression.
worstLoad = forceZ * laurel / ligma;

pdistancest = zeros(1, maxlength);
pdistancest(1:length(distancest)) = distancest;
pdistancest(isnan(pdistancest)) = 0;

pdistancest2 = zeros(1, maxlength);
pdistancest2(1:length(distancest2)) = distancest2;
pdistancest2(isnan(pdistancest2)) = 0;

pdistancesc = zeros(1, maxlength);
pdistancesc(1:length(distancesc)) = distancesc;
pdistancesc(isnan(pdistancesc)) = 0;

pdistancesc2 = zeros(1, maxlength);
pdistancesc2(1:length(distancesc2)) = distancesc2;
pdistancesc2(isnan(pdistancesc2)) = 0;

% tensile_load2 = norm([forceX, forceY]) .* h .* pdistancest2 ./ (pdistancest2 .^ 2);
tensile_load2 = (forceX + slopes(bestIdx) * forceY) .* h .* pdistancest2 ./ sum(pdistancest2 .^ 2);
tensile_load1 = abs(forceZ) .* pdistancest ./ sum(pdistancest .^ 2);

tensile_load2(isnan(tensile_load2)) = 0;
tensile_load1(isnan(tensile_load1)) = 0;
tensile_load2(abs(tensile_load2) > worstLoad) = worstLoad;
tensile_load1(abs(tensile_load1) > worstLoad) = worstLoad;

tensile_load = tensile_load2 + tensile_load1;

comp_load2 = - (forceX + slopes(bestIdx) * forceY) .* h .* pdistancesc2 ./ sum(pdistancesc2 .^ 2);
comp_load1 = - abs(forceZ) .* pdistancesc ./ sum(pdistancesc .^ 2);

comp_load2(isnan(comp_load2)) = 0;
comp_load1(isnan(comp_load1)) = 0;
comp_load2(abs(comp_load2) > worstLoad) = - worstLoad;
comp_load1(abs(comp_load1) > worstLoad) = - worstLoad;

compression_load = comp_load2 + comp_load1;

total_load = baseload + tensile_load' + compression_load';

sadtense = max(total_load);

figure('Color', [1 1 1], 'Name', 'Fastener Load Distribution Analysis');
hold on; grid on; axis equal;

colorTension = [0 0.7 0]; % Deep Green
colorComp    = [0.8 0 0]; % Deep Red
colorCentroid = [0 0 1]; % Blue

xxx = linspace(min(x)-1, max(x)+1, 100);
y1 = nam * (xxx - nx) + ny;
y2 = nam2 * (xxx - nx2) + ny2;

p1 = plot(xxx, y1, '--', 'Color', [0.8 0.8 0], 'LineWidth', 1.5, 'DisplayName', 'Neutral Axis 1');
p2 = plot(xxx, y2, '--', 'Color', [0 0.5 0.8], 'LineWidth', 1.5, 'DisplayName', 'Neutral Axis 2');

% Function to label bolts with their resultant load from total_load vector
for i = 1:length(x)
    % Label offset for legibility
    text(x(i) + 0.2, y(i) + 0.2, sprintf('%.1f lbf', total_load(i)), ...
        'FontSize', 8, 'FontWeight', 'bold');
end

% Plot Tension Bolts (X marks)
plot(xf1t, yf1t, 'x', 'Color', colorTension, 'MarkerSize', 10, 'LineWidth', 2, 'DisplayName', 'Pure lever tension');
plot(xf2t, yf2t, 'd', 'Color', colorTension, 'MarkerSize', 15, 'LineWidth', 2, 'DisplayName', 'Made up lever tension');

% Plot Compression Bolts (O marks)
plot(xf1c, yf1c, 'o', 'Color', colorComp, 'MarkerSize', 10, 'LineWidth', 2, 'DisplayName', 'Side 1 Compression');
plot(xf2c, yf2c, 'd', 'Color', colorComp, 'MarkerSize', 15, 'LineWidth', 2, 'DisplayName', 'Made up lever compression');


% Centroid
plot(cx, cy, 'ks', 'MarkerSize', 12, 'LineWidth', 1.5, 'DisplayName', 'Bolt Centroid');

% Load Application Point (The Thrust Vector origin)
plot(fcx, fcy, 'cp', 'MarkerSize', 15, 'MarkerFaceColor', 'c', 'DisplayName', 'Load App Point');


xlabel('y (in)');
ylabel('x (in)');
title(['Bolt Load Analysis (', num2str(length(x)), ' Bolts)']);

margin = 2;
xlim([min(x)-margin, max(x)+margin]);
ylim([min(y)-margin, max(y)+margin]);

legend('Location', 'northeastoutside');

[maxLoad, maxIdx] = max(total_load);
annotation('textbox', [0.15, 0.15, 0.2, 0.1], 'String', ...
    {['Max Bolt Load: ', num2str(maxLoad, '%.2f'), ' lbf'], ...
    ['Worst Bolt Index: #', num2str(maxIdx)]}, ...
    'FitBoxToText', 'on', 'BackgroundColor', 'white');

hold off;
grid on;
% %% Temp
%
% % is the load inside the polygon
% [in, on] = inpolygon(fcx, fcy, T.x, T.y);
%
% if (in && ~on)
%     if (fcz == 0)
%         sadtense = tensileload(1);
%     end
% else
%     % Find the 2 closest
%     if (abs(m1) < 100)
%         if (fcy > cy)
%             idx = T.y < fcy;
%         else
%             idx = T.y > fcy;
%         end
%     else
%         if (fcx < cx)
%             idx = T.x > fcx;
%         else
%             idx = T.x < fcx;
%         end
%     end
%     filteredX = T.x(idx);
%     filteredY = T.y(idx);
%
%     distances = filteredX;
%
%     distancesToF = hypot(filteredX - fcx, filteredY - fcy);
%
%     v = distancesToF;
%     % 1. Calculate the gaps (differences)
%     gaps = diff(v);
%
%     % 2. Define "Small" (The threshold)
%     % We'll define a small gap as anything less than 50% of the median gap
%     threshold = mean(gaps) * 0.5;
%
%     % 3. Find the first instance of consecutive small gaps
%     % Look for where at least 2 consecutive gaps are below threshold
%     is_tight = gaps < threshold;
%     clot_start_idx = find(conv(double(is_tight), [1 1], 'valid') == 2, 1, 'first');
%
%     if ~isempty(clot_start_idx)
%         fprintf('Clot begins at index: %d (Value: %.2f)\n', clot_start_idx, v(clot_start_idx));
%     else
%         disp('No significant clot detected.');
%     end
%
%     [mind, mini] = min(distancesToF);
%
%     pivotX = filteredX(mini);
%     pivotY = filteredY(mini);
%
%     page = zeros(length(filteredX), 3);
%     sortedPage = zeros(size(page));
%     index = 1;
%     while (index <= length(filteredX))
%         xx = filteredX(index);
%         yy = filteredY(index);
%
%         page(index, 1) = xx;
%         page(index, 2) = yy;
%
%
%         xxint = (m1 * xx - m2 * pivotX + pivotY - yy) / (m1 - m2);
%         yyint = yy + m1 * (xint - xx);
%
%         distances(index) = sqrt((xxint - xx) ^ 2 + (yyint - yy) ^ 2);
%
%         page(index, 3) = distances(index);
%
%         index = index + 1;
%     end
%
%     [n, ~, pages] = size(page);
%
%     for p = 1:pages
%         sortedA(:,:,p) = sortrows(page(:,:,p), 3);
%     end
%
%     fxint = (m1 * pivotX - m2 * fcx + fcy - pivotY) / (m1 - m2);
%     fyint = pivotY + m1 * (fxint - pivotX);
%
%     fl = sqrt((fxint - pivotX) ^ 2 + (fyint - pivotY) ^ 2);
%
%     sadTense = forceZ * fl / min(distances);
% end
%% Allowable stresses

% Fuss = T.Fuss(1); % Ultimat shear strength
% Le = T.Le(1);     % Engaged length of bolt
% Futs = T.Futs(1); % Ultimate tensile strength
% FS = T.FS(1);

i = 1;
bestIndex = 1;
smallestMajor = 99;

while (i <= height(G))
    DMinor = G.MinorDiameter_inch_(i);
    DMajor = G.MajorDiameter_inch_(i);
    Pitch = G.ThreadPitch_inch_(i);
    PDia = G.PitchDiameter_inch_(i);

    % Blank rows
    if (isnan(DMinor) || isnan(DMajor))
        i = i + 1;
        continue;
    end

    % allowableShear = Fuss * 5 * pi * Le * DMinor / 8;
    allowableShear = Fuss * (pi / 4) * DMinor ^ 2;
    allowableTensile = Futs * (pi / 4) * (DMajor - 0.9743 * Pitch) ^ 2;

    R1 = sadBolt / allowableShear;
    R2 = sadtense / allowableTensile;

    MSS = allowableShear / (FF * FSS * (sadBolt/ ((pi / 4) * DMinor ^ 2))) - 1;
    MST = allowableTensile / (FF * FSS * (sadtense/ ((pi / 4) * (DMajor - 0.9743 * Pitch) ^ 2))) - 1;

    % If this is the smallest bolt that gets the job done (lightest)
    if (R1 + R2 <= 1 / FS && MSS > 0 && MST > 0)
        fprintf('Testing Bolt: %f\n', DMajor);
        fprintf('Calculated Stress: %f psi\n', (sadBolt/ ((pi / 4) * DMinor ^ 2)) + (sadtense/ ((pi / 4) * (DMajor - 0.9743 * Pitch) ^ 2)));
        fprintf('Material Strength: %f psi\n', Futs);
        disp(["Allowable Shear Load: ", allowableShear]);
        disp(["Allowable Tensile Load: ", allowableTensile]);
        disp(["Max tensile Load: ", sadtense]);
        disp(["Max shear load: ", sadBolt]);

        MSS = allowableShear / (1.15 * 1.4 * (sadBolt/ ((pi / 4) * DMinor ^ 2))) - 1;
        MST = allowableTensile / (1.15 * 1.4 * (sadtense/ ((pi / 4) * (DMajor - 0.9743 * Pitch) ^ 2))) - 1;

        disp(["MS Shear: ", MSS]);
        disp(["MS Tensile: ", MST]);

        tpsi = Pitch / (pi * PDia);

        K = 0.15; % NASA RP-1228 page 17

        preload = 0.65 * ftys * 0.25 * pi * DMajor ^ 2;
        torque = K * DMajor * preload;
        disp(["Preload: ", preload]);
        disp(["Torque: ", torque]);
        smallestMajor = DMajor;
        bestIndex = i;
        break;
    end
    i = i + 1;
end
maxshear = sadBolt;
maxaxial = sadtense;
best_bolt_index = bestIndex + 1;
disp(["Best Bolt: ", bestIndex + 1]);

    function [iscorner] = isEdge(xx, yy, xcoord, ycoord)
        % Line between 2 points
        ms = (ycoord(1) - ycoord(2)) / (xcoord(1) - xcoord(2));
        % Account for ms = 0
        if (ms < 1e-6)
            highxi = (xcoord(1) < xcoord(2)) * 1 + 1;
            lowxi =  (xcoord(1) > xcoord(2)) * 1 + 1;

            if (xx < xcoord(highxi) && xx > xcoord(lowxi))
                iscorner = 1;
            else
                iscorner = 0;
            end
        else
            % Find the higher y-value between points
            highyi = (ycoord(1) < ycoord(2)) * 1 + 1;
            lowyi =  (ycoord(1) > ycoord(2)) * 1 + 1;

            % Draw perpendicular line between 2 points
            mp = - 1 / ms;

            % Determine if point is inside the perpendicular equality between
            % the 2 points
            plinehigh = mp * xcoord(highyi) + ycoord(highyi);
            plinelow  = mp * xcoord(lowyi) + ycoord(lowyi);

            if (yy < plinehigh && yy > plinelow)
                iscorner = 1;
            else
                iscorner = 0;
            end
        end
    end


end