function cfg=p8_boundaries(m)
% R2024b legacy Controlled Reservoir (TL) and existing Flow Rate Source (TL).
% Dedicated converters, not the existing compressor command. Preserve old 
% reservoir pressure and cross-section and the two source conserving directions.
load_system('fl_lib');
lib=sprintf('fl_lib/Thermal Liquid/Elements/Controlled Reservoir\n(TL)');
cfg=struct('block',{},'signal',{},'unit',{},'input_type',{});
for pre={'C','E'}
 s=pre{1};reserv=[m '/' s 'WInlet'];flow=[m '/' s 'WFlowSource'];
 rpos=get_param(reserv,'Position');rp=get_param(reserv,'reservoir_pressure');
 ru=get_param(reserv,'reservoir_pressure_unit');ra=get_param(reserv,'area');rau=get_param(reserv,'area_unit');
 in=port(m,[s 'WInFlow'],'LConn',1);water=port(m,[s 'Water'],'RConn',1);
 % These are the only three endpoints in the frozen source inlet net.
 detach(in);detach(water);delete_block(reserv);
 add_block(lib,reserv,'Position',rpos,'Orientation','right');
 set_param(reserv,'pressure_spec','foundation.enum.pressure_spec.specified','reservoir_pressure',rp,'reservoir_pressure_unit',ru,'area',ra,'area_unit',rau);
 tl=typed(reserv,'thermal_liquid.thermal_liquid');ps=typed(reserv,'network_engine_domain.input');
 assert(isscalar(tl)&&isscalar(ps),'Controlled reservoir port contract mismatch');
 assert(get_param(in,'Line')==-1 && get_param(water,'Line')==-1,'Inlet net not detached');
 add_line(m,tl,in,'autorouting','on');add_line(m,tl,water,'autorouting','on');
 cfg(end+1)=command(m,[s 'Tin'],[s 'Tin_profile'],ps,'K',rpos); %#ok<AGROW>
 % Explicitly reattach physical A-to-B direction after enabling input M.
 out=port(m,[s 'WOutFlow'],'RConn',1);sink=port(m,[s 'WSink'],'LConn',1);
 detach(out);detach(sink);
 set_param(flow,'source_type','foundation.enum.constant_controlled.controlled');
 assert(strcmp(get_param(flow,'flow_type'),'foundation.enum.mass_volumetric_flow.mass'));
 pp=get_param(flow,'PortHandles');
 L=pp.LConn;R=pp.RConn;
 a=select_type(L,'thermal_liquid.thermal_liquid');b=select_type(R,'thermal_liquid.thermal_liquid');
 ps=typed(flow,'network_engine_domain.input');
 assert(isscalar(a)&&isscalar(b)&&isscalar(ps),'Flow source port contract mismatch');
 assert(get_param(out,'Line')==-1&&get_param(sink,'Line')==-1,'Flow source net not detached');
 add_line(m,out,a,'autorouting','on');add_line(m,b,sink,'autorouting','on');
 cfg(end+1)=command(m,[s 'Flow'],[s 'Flow_profile'],ps,'kg/s',get_param(flow,'Position')); %#ok<AGROW>
end
end
function h=port(m,b,g,i),p=get_param([m '/' b],'PortHandles');h=p.(g);h=h(i);end
function detach(p),l=get_param(p,'Line');if l~=-1,delete_line(l);end,end
function h=typed(b,s)
p=get_param(b,'PortHandles');h=select_type([p.LConn(:);p.RConn(:)],s);
end
function h=select_type(c,s)
h=[];for p=c(:)', k=string(get_param(p,'ConnectionType'));if endsWith(k,s),h(end+1)=p;end,end
end
function x=command(m,n,v,h,unit,pos)
% Existing converter provides verified R2024b block and mask keys.
y=pos(2)-70; a=[m '/P8_' n '_Profile']; b=[m '/P8_' n '_PS'];
add_block('simulink/Sources/From Workspace',a,'Position',[pos(1)-200 y pos(1)-120 y+28],...
 'VariableName',v,'SampleTime','0','Interpolate','on','OutputAfterFinalValue','Holding final value');
add_block([m '/RPM_to_PS'],b,'Position',[pos(1)-95 y pos(1)-50 y+28]);
set_param(b,'Unit',unit,'FilteringAndDerivatives','zero');
p=get_param(a,'PortHandles');q=get_param(b,'PortHandles');
add_line(m,p.Outport(1),q.Inport(1),'autorouting','on');add_line(m,[q.LConn q.RConn],h,'autorouting','on');
x=struct('block',n,'signal',v,'unit',unit,'input_type',char(string(get_param(h,'ConnectionType'))));
end
