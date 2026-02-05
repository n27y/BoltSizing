optsT = detectImportOptions("Bolting Configura.xlsx");
optsT.VariableNamesRange = 'A2';
optsT.DataRange = 'A3';
T = readtable("Bolting Configura.xlsx", optsT);

forceX = T.fx(1);
forceY = T.fy(1);

fcx = T.fcx(1);
fcy = T.fcy(1);
fcz = T.fcz(1);

x = T.x;
y = T.y;

ftys = T.ftys(1);

forceZ = T.fz;
forceZ = forceZ(1);

Fuss = T.Fuss(1); % Ultimat shear strength
Le = T.Le(1);     % Engaged length of bolt
Futs = T.Futs(1); % Ultimate tensile strength
FS = T.FS(1);

[best_bolt_index, torque, preload, maxshear, maxaxial] = boltsizing(x, y, fcx, fcy, fcz, forceX, forceY, forceZ, ftys, Fuss, Le, Futs, FS);