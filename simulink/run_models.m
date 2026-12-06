function run_models()
root=fileparts(mfilename('fullpath')); build_models();
out=fullfile(root,'generated'); names={'cache_architecture','speculative_execution','mitigation_comparison'};
for k=1:3
 m=names{k}; load_system(fullfile(out,[m '.slx']));
 s=sim(m,'ReturnWorkspaceOutputs','on'); tr=s.get('trace');
 v=squeeze(tr.signals.values); if size(v,1)~=numel(tr.time), v=v.'; end
 assert(size(v,2)==5,'Unexpected trace shape');
 T=array2table([tr.time(:) v],'VariableNames',{'cycle','hit','miss','fill','blocked','valid'});
 assert(all(T.hit+T.miss<=1)); assert(T.valid(T.cycle==4)==0);
 if k==2, assert(T.hit(T.cycle==6)==1); end
 if k==3, assert(T.hit(T.cycle==6)==0); assert(T.blocked(T.cycle==5)==1); end
 writetable(T,fullfile(out,[m '.csv']));
 f=figure('Visible','off'); stairs(T.cycle,v,'LineWidth',1.5); ylim([-0.1 1.1]); grid on;
 legend(T.Properties.VariableNames(2:end),'Location','eastoutside'); xlabel('Model cycle'); title(strrep(m,'_',' '));
 exportgraphics(f,fullfile(out,[m '.png'])); close(f); close_system(m,0);
end
end
