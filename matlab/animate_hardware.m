function animate_hardware(out)
% Conceptual teaching model; not a VCD replay or FPGA measurement.
if nargin==0, out=tempname; end
if isfolder(out), error('Choose a new output directory'); end
mkdir(out);
names={'invalidation','pipeline_squash','permission_fault','mitigated_squash'};
for m=1:4
 event=[0 0 1 0 0 0]; valid=[0 0 1 1 1 1];
 if m==1, valid=[1 1 0 0 1 1]; end
 if m==4, valid=zeros(1,6); end
 if m==1
  stages={'Cached','Invalidate request','Valid cleared','Miss','Refill','Valid restored'};
 else
  stages={'Initial state','Transient access','Recovery event','Commit blocked','Cache state','Final state'};
 end
 f=figure('Color','w','Position',[100 100 1000 650]);
 for k=1:6
  clf(f); tiledlayout(3,1);
  nexttile; axis([0 5 0 1]); axis off; hold on
  labels={'IF','ID','EX','MEM','WB'};
  for j=1:5
   c=[.85 .89 .94]; if k==3 && m~=1, c=[.95 .75 .75]; end
   rectangle('Position',[j-1+.05 .2 .9 .6],'FaceColor',c);
   text(j-.5,.5,labels{j},'HorizontalAlignment','center','FontSize',15);
  end
  title([strrep(names{m},'_',' ') ' | ' stages{k} ' | conceptual']);
  nexttile; axis([0 8 0 2]); axis off; hold on
  for j=1:16
   c=[.85 .89 .94]; if j==5 && valid(k), c=[.95 .65 .2]; end
   x=mod(j-1,8); y=floor((j-1)/8);
   rectangle('Position',[x+.05 y+.05 .9 .9],'FaceColor',c);
   if j==5, text(x+.5,y+.5,sprintf('V=%d',valid(k)),'HorizontalAlignment','center'); end
  end
  title('Illustrative cache array — selected line highlighted when valid');
  nexttile; hold on; stairs(0:k-1,event(1:k)+2,'LineWidth',2); stairs(0:k-1,valid(1:k),'LineWidth',2);
  xlim([0 5]); ylim([-.3 3.4]); yticks([0 1 2 3]); yticklabels({'V=0','V=1','Event=0','Event=1'}); xlabel('Illustrative step (not clock cycles)'); grid on
  if m==1, title('Invalidate event and selected valid bit'); elseif m==3, title('Fault recovery event and selected valid bit'); else, title('Squash event and selected valid bit'); end
  drawnow; frame=getframe(f); [im,map]=rgb2ind(frame2im(frame),256);
  dest=fullfile(out,[names{m} '.gif']);
  if k==1, imwrite(im,map,dest,'gif','LoopCount',inf,'DelayTime',1.2); else, imwrite(im,map,dest,'gif','WriteMode','append','DelayTime',1.2); end
  if k==6, exportgraphics(f,fullfile(out,[names{m} '.jpg']),'Resolution',200); end
 end
 close(f);
end
end
