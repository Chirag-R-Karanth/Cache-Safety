function analyze_cache(out)
% Archived RTL results only. MATLAB R2020a+; no extra toolboxes.
root=fileparts(fileparts(mfilename('fullpath')));
if nargin==0, out=tempname(fullfile(root,'build')); end
if isfolder(out), error('Choose a new output directory'); end
mkdir(out);
base=fullfile(root,'results','results');
R=readtable(fullfile(base,'spectre','recovery.csv'));
S=readtable(fullfile(base,'spectre','results.csv'));
M=readtable(fullfile(base,'mitigations','comparison.csv'),'TextType','string');
assert(all(isfinite(R.secret_latency)) && all(isfinite(R.min_other_latency)));
gap=R.min_other_latency-R.secret_latency;
f=figure('Color','w'); bar(R.trial,[R.secret_latency R.min_other_latency]); grid on
xlabel('Trial'); ylabel('Cycles'); legend('Cached candidate','Fastest other candidate'); title('Archived RTL latency'); saveplot(f,out,'latency');
f=figure('Color','w'); bar(R.trial,gap); grid on; xlabel('Trial'); ylabel('Cycles'); title('Archived RTL timing separation'); saveplot(f,out,'separation');
tr=unique(S.trial); candidates=unique(S.b); A=nan(numel(tr),numel(candidates));
for k=1:height(S)
 i=find(tr==S.trial(k)); j=find(candidates==S.b(k)); A(i,j)=S.latency(k);
end
assert(all(isfinite(A(:))),'Incomplete trial matrix');
f=figure('Color','w'); imagesc(candidates,tr,A); colorbar; xlabel('Candidate'); ylabel('Trial'); title('Archived RTL latency heatmap (cycles)'); saveplot(f,out,'heatmap');
f=figure('Color','w'); tiledlayout(2,1);
nexttile; bar(categorical(M.attack+" / "+M.mitigation),M.ipc); ylabel('IPC'); title('Archived IPC (reported precision)'); xtickangle(25); grid on
nexttile; bar(categorical(M.attack+" / "+M.mitigation),double(M.leak=="yes")); ylim([0 1.2]); yticks([0 1]); yticklabels({'No leak','Leak'}); xtickangle(25); title('Archived synthetic experiment outcomes'); saveplot(f,out,'mitigations');
f=figure('Color','w'); bar(R.trial,[R.secret_latency R.min_other_latency]*40); ylabel('Projected ns'); xlabel('Trial'); title('Projection at 25 MHz — not board measurements'); grid on; saveplot(f,out,'projected_latency');
writetable(table(R.trial,gap,gap*40,'VariableNames',{'trial','gap_cycles','projected_gap_ns'}),fullfile(out,'derived.csv'));
fprintf('Recovery: %d/%d; mean separation %.2f cycles\n',sum(R.secret==R.argmin & gap>0),height(R),mean(gap));
end
function saveplot(f,out,name)
exportgraphics(f,fullfile(out,[name '.jpg']),'Resolution',200);
savefig(f,fullfile(out,[name '.fig'])); close(f);
end
