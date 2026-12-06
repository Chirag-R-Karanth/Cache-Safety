% Archived synthetic RTL results; not board measurements.
root=fileparts(fileparts(mfilename('fullpath')));
out=fullfile(root,'build','professor');
if ~exist(out,'dir'), mkdir(out); end
T=readtable(fullfile(root,'results','results','spectre','recovery.csv'));
f=figure; plot(T.trial,T.secret_latency,'o-',T.trial,T.min_other_latency,'s-');
xlabel('Trial'); ylabel('RTL cycles'); legend('Selected line','Other minimum'); title('Archived RTL latency'); grid on;
exportgraphics(f,fullfile(out,'matlab_latency.png'),'Resolution',200);
M=readtable(fullfile(root,'results','results','mitigations','comparison.csv'),'TextType','string');
f=figure; bar(double(M.leak=="yes")); xticks(1:height(M)); xticklabels(M.attack+" / "+M.mitigation); xtickangle(65); yticks([0 1]); yticklabels({'No','Yes'}); title('Archived RTL leakage'); grid on;
exportgraphics(f,fullfile(out,'matlab_mitigations.png'),'Resolution',200);
