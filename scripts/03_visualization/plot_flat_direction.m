function plot_flat_direction(data_file, out_stem)
%=========================================================================
% Plot the spectrum of the prior-scaled likelihood precision and the
% composition of its flattest direction, for the BMC and BMR failure cases.
%
%   plot_flat_direction()
%   plot_flat_direction(data_file, out_stem)
%
% Inputs
%   data_file : .mat written by flat_direction_spectrum.m
%               (default: results/refit_from_full/flat_direction.mat)
%   out_stem  : output path without extension; .png and .pdf are written
%               (default: results/refit_from_full/flat_direction)
%
% Panel A shows eig( Sigma^1/2 (C^-1 - Pi) Sigma^1/2 ) for every subject,
% computed from the converged full-model posterior. Panel B shows the
% loadings of the eigenvector with the smallest eigenvalue on H(4),
% G(:,2) and the pruned B parameters (largest absolute loading).
%=========================================================================

%--------------------------- defaults & checks ---------------------------%
repo = fileparts(fileparts(fileparts(mfilename('fullpath'))));
if nargin < 1 || isempty(data_file)
    data_file = fullfile(repo,'results','refit_from_full','flat_direction.mat');
end
if nargin < 2 || isempty(out_stem)
    out_stem = fullfile(repo,'results','refit_from_full','flat_direction');
end
S = load(data_file);

%---------------------------- housekeeping --------------------------------%
cases  = {'bmc','bmr'};
names  = {'BMC failure case (Model 2 fitted to Model 3 data)', ...
          'BMR failure case (Model 1 fitted to Model 2 data)'};
colour = {[0.357 0.306 0.624], [0.384 0.788 0.824]};   % purple, teal
grey   = [0.45 0.45 0.45];

fig = figure('Color','w','Units','centimeters','Position',[2 2 24 9.5]);
set(fig,'DefaultAxesFontName','Helvetica','DefaultTextFontName','Helvetica');

%------------------------------ panel A -----------------------------------%
axA = axes('Position',[0.07 0.17 0.40 0.72]); hold(axA,'on');
h = gobjects(1,2);
for c = 1:2
    d = S.(cases{c});
    for k = 1:numel(d.spectrum)
        ev = sort(max(d.spectrum{k}(:),1e-5));
        p  = plot(axA,1:numel(ev),ev,'-','Color',[colour{c} 0.55],'LineWidth',0.8);
        plot(axA,1,ev(1),'o','MarkerSize',4,'MarkerFaceColor',colour{c}, ...
             'MarkerEdgeColor','w','LineWidth',0.5);
        if k == 1, h(c) = p; end
    end
end
set(axA,'YScale','log','TickDir','out','Box','off','FontSize',8, ...
        'XColor',grey,'YColor',grey,'LineWidth',0.6,'YMinorTick','off');
xlim(axA,[0 63]); ylim(axA,[1e-4 1e6]);
xlabel(axA,'Directions in parameter space, flattest first','FontSize',8,'Color','k');
ylabel(axA,{'Eigenvalue','(0 = data say nothing about this direction)'},'FontSize',8,'Color','k');
legend(axA,h,names,'Location','northwest','Box','off','FontSize',7);
text(axA,4,3e-4,{'flattest direction:','H(4) up, G(:,2) down'}, ...
     'FontSize',7,'Color',grey);
text(axA,-0.12,1.08,'A','Units','normalized','FontSize',12,'FontWeight','bold');
title(axA,'How much the data pin down each direction','FontSize',9,'FontWeight','normal');

%------------------------------ panel B -----------------------------------%
axB = axes('Position',[0.57 0.17 0.40 0.72]); hold(axB,'on');
labels = {'H(4)','G(lA1,2)','G(rA1,2)','G(lSTG,2)','G(rSTG,2)','G(rIFG,2)','pruned B'};
x = 1:numel(labels); w = 0.36;
for c = 1:2
    d = S.(cases{c});
    vals = [d.loadH4(:), d.loadG2, max(abs(d.loadPruned),[],2)];
    xc = x + (c-1.5)*w;
    bar(axB,xc,median(vals,1),w*0.9,'FaceColor',colour{c},'EdgeColor','none');
    for i = x
        plot(axB,repmat(xc(i),size(vals,1),1),vals(:,i),'.','Color',[0.2 0.2 0.2],'MarkerSize',5);
    end
end
plot(axB,[0.4 7.6],[0 0],'-','Color',grey,'LineWidth',0.6);
set(axB,'XTick',x,'XTickLabel',labels,'XTickLabelRotation',30,'TickDir','out', ...
        'Box','off','FontSize',8,'XColor',grey,'YColor',grey,'LineWidth',0.6);
xlim(axB,[0.4 7.6]); ylim(axB,[-0.5 0.6]);
ylabel(axB,{'Weight in the flattest direction','(eigenvector loading)'},'FontSize',8,'Color','k');
text(axB,5.15,0.33,{'weight on pruned B','\leq 6\times10^{-4} in every subject'}, ...
     'FontSize',7,'Color',grey);
text(axB,-0.12,1.08,'B','Units','normalized','FontSize',12,'FontWeight','bold');
title(axB,'What the flattest direction is made of','FontSize',9,'FontWeight','normal');

%------------------------------- export -----------------------------------%
exportgraphics(fig,[out_stem '.png'],'Resolution',300);
exportgraphics(fig,[out_stem '.pdf'],'ContentType','vector');
fprintf('Saved %s.png and %s.pdf\n', out_stem, out_stem);
end
