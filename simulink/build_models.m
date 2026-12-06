function build_models()
% Requires MATLAB and Simulink. Educational single-line discrete models.
root=fileparts(mfilename('fullpath')); out=fullfile(root,'generated');
if ~exist(out,'dir'), mkdir(out); end
names={'cache_architecture','speculative_execution','mitigation_comparison'};
for k=1:numel(names)
 m=names{k}; if bdIsLoaded(m), close_system(m,0); end
 new_system(m);
 set_param(m,'Solver','FixedStepDiscrete','FixedStep','1','StopTime','11');
 % Columns: request, tag_match, fill, invalidate, speculative, squash, disable_fill, serialize.
 u=zeros(12,8); u(:,2)=1; u([2 4 7 10],1)=1;
 u(2,3)=1; u(5,4)=1; u(6,3)=1; u(6,5)=1; u(7,6)=1;
 if k==1, u(6,5)=0; u(7,6)=0; end
 if k==3, u(:,7)=1; u(:,8)=1; end
 ws=get_param(m,'ModelWorkspace'); assignin(ws,'stimulus',[ (0:11)' u ]);
 add_block('simulink/Sources/From Workspace',[m '/Stimulus'],'VariableName','stimulus','Interpolate','off','SampleTime','1','Position',[30 80 150 120]);
 add_block('simulink/User-Defined Functions/MATLAB Function',[m '/Cache controller'],'Position',[220 60 400 150]);
 rt=sfroot; ch=rt.find('-isa','Stateflow.EMChart','Path',[m '/Cache controller']);
 ch.Script=fileread(fullfile(root,'cache_step.txt'));
 add_block('simulink/Discrete/Unit Delay',[m '/Valid state'],'InitialCondition','0','SampleTime','1','Position',[460 190 510 225]);
 add_block('simulink/Signal Routing/Demux',[m '/Outputs'],'Outputs','5','Position',[470 45 475 145]);
 add_block('simulink/Sinks/Scope',[m '/Timing scope'],'NumInputPorts','5','Position',[570 40 630 145]);
 add_block('simulink/Sinks/To Workspace',[m '/Trace'],'VariableName','trace','SaveFormat','Structure With Time','Position',[550 165 650 195]);
 add_line(m,'Stimulus/1','Cache controller/1');
 add_line(m,'Valid state/1','Cache controller/2','autorouting','on');
 add_line(m,'Cache controller/1','Valid state/1','autorouting','on');
 add_line(m,'Cache controller/2','Outputs/1');
 add_line(m,'Cache controller/2','Trace/1','autorouting','on');
 for i=1:5, add_line(m,sprintf('Outputs/%d',i),sprintf('Timing scope/%d',i)); end
 save_system(m,fullfile(out,[m '.slx'])); close_system(m,0);
end
end
