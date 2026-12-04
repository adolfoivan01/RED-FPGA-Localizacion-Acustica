clear; clc; close all;
% Coordenadas [x, y] de los 5 nodos en metros
node_coords = [
0, 0; % Nodo 0
60, 15; % Nodo 1
60, -20; % Nodo 2
45, 80; % Nodo 3
10, 160 % Nodo 4
];
puerto = 'COM25';
baud = 115200;
s = serialport(puerto, baud, 'Timeout', 10);
flush(s);
disp('Escuchando trama $TRI desde FPGA...');
% Buscar cabecera '$TRI'
header = uint8(['$', 'T', 'R', 'I']);
matched = 0;
while matched < 4
b = read(s, 1, 'uint8');
if ~isempty(b)
if b == header(matched + 1)
matched = matched + 1;
elseif b == header(1)
matched = 1;
else
matched = 0;
end
end
end
% Leer 6 bytes de datos: [top1_id, top2_id, top3_id, r1, r2, r3]
payload = double(read(s, 6, 'uint8'));
raw_ids = mod(payload(1:3), 5);
top_ids = raw_ids + 1;
radii = payload(4:6);
radii(radii <= 0) = 10; % Evitar radio cero o inválido
fprintf('Nodos (mayor intensidad / mas proximos): N%d, N%d, N%d', ...
top_ids(1)-1, top_ids(2)-1, top_ids(3)-1);
fprintf('Radios estimados (m): r1=%.1f, r2=%.1f, r3=%.1f', ...
radii(1), radii(2), radii(3));
% Triangulacion por interseccion de perimetros
P1 = node_coords(top_ids(1), :); r1 = radii(1);
P2 = node_coords(top_ids(2), :); r2 = radii(2);
P3 = node_coords(top_ids(3), :); r3 = radii(3);
% Interseccion entre Circulo 1 y Circulo 2
x0 = P1(1); y0 = P1(2);
x1 = P2(1); y1 = P2(2);
d = hypot(x1 - x0, y1 - y0);
if d > 0 && d <= (r1 + r2) && d >= abs(r1 - r2)
a = (r1^2 - r2^2 + d^2) / (2 * d);
h = sqrt(max(0, r1^2 - a^2));
xm = x0 + a * (x1 - x0) / d;
ym = y0 + a * (y1 - y0) / d;
rx = -(y1 - y0) * (h / d);
ry = (x1 - x0) * (h / d);
pts_12 = [xm + rx, ym + ry; xm - rx, ym - ry];
% Seleccionar la interseccion mas cercana al perimetro del 3er nodo
d3 = abs(hypot(pts_12(:,1) - P3(1), pts_12(:,2) - P3(2)) - r3);
[~, idx_best] = min(d3);
est_pos = pts_12(idx_best, :);
else
% Respaldo por minimos cuadrados lineales si no hay corte exacto
A = 2 * [P2(1) - P1(1), P2(2) - P1(2);
P3(1) - P1(1), P3(2) - P1(2)];
if abs(det(A)) < 1e-6
est_pos = mean([P1; P2; P3], 1);
else
b_vec = [ (r1^2 - r2^2) - (P1(1)^2 - P2(1)^2) - (P1(2)^2 - P2(2)^2);
(r1^2 - r3^2) - (P1(1)^2 - P3(1)^2) - (P1(2)^2 - P3(2)^2) ];
est_pos = (A \ b_vec)';
end
end
fprintf('Posicion estimada del evento: (%.2f m, %.2f m)', est_pos(1), est_pos(2));
% Visualizacion
figure('Color', 'w', 'Name', 'RED - Triangulacion por Perimetros');
hold on; grid on; axis equal;
xlabel('X (m)'); ylabel('Y (m)');
title('Triangulacion Acustica - Top 3 Nodos de Mayor Intensidad');
scatter(node_coords(:,1), node_coords(:,2), 90, [0.5 0.5 0.5], 'filled', ...
'DisplayName', 'Otros Nodos');
top_coords = node_coords(top_ids, :);
scatter(top_coords(:,1), top_coords(:,2), 140, 'b', 'filled', ...
'DisplayName', 'Top 3 Nodos');
for k = 1:size(node_coords, 1)
text(node_coords(k,1) + 2, node_coords(k,2) + 2, ...
sprintf('N%d', k-1), 'FontWeight', 'bold');
end
theta = linspace(0, 2*pi, 200);
colors = {'r', 'g', 'm'};
for k = 1:3
cx = top_coords(k,1) + radii(k) * cos(theta);
cy = top_coords(k,2) + radii(k) * sin(theta);
plot(cx, cy, colors{k}, 'LineWidth', 1.8, ...
'DisplayName', sprintf('Perimetro N%d (r=%.1fm)', top_ids(k)-1, radii(k)));
end
plot(est_pos(1), est_pos(2), 'kp', 'MarkerSize', 15, 'MarkerFaceColor', 'y', ...
'DisplayName', sprintf('Evento Estimado (%.1f, %.1f)', est_pos(1), est_pos(2)));
legend('Location', 'bestoutside');
hold off;
