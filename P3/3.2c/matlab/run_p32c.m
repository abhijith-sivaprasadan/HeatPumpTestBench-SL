function run_p32c(root)
id=strrep(char(java.util.UUID.randomUUID),'-','_');folder=fullfile(root,'results',['run_' id]);mkdir(folder);
diary(fullfile(folder,'console.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
m=['HP_Coordination_' id(1:8)];src='HP_Integration_af8b211d';build_ok=false;results=table();
try
    fprintf('P3.2c %s\n%s\n',folder,version);assert(~bdIsLoaded(src),'Close source model before running');
    load_system(fullfile(root,'reference',[src '.slx']));save_system(src,fullfile(folder,[m '.slx']));if bdIsLoaded(src),close_system(src,0);end
    if ~bdIsLoaded(m),load_system(fullfile(folder,[m '.slx']));end
    A0=str2double(strtrim(fileread(fullfile(root,'reference','nominal_area.txt'))));
    steady=readtable(fullfile(root,'reference','superheat_target_cases.csv'),'TextType','string');
    rpm_grid=[2700;3000;3300];scale=NaN(3,1);keys=["rpm_2700";"nominal";"rpm_3300"];
    for k=1:3,ix=steady.rpm==rpm_grid(k)&steady.case_id==keys(k);assert(nnz(ix)==1);scale(k)=steady.required_area_scale(ix);end
    scale=scale/scale(2);mw=get_param(m,'ModelWorkspace');
    % Below 2700 rpm this is an exploratory closure hypothesis, not a compressor map.
    assignin(mw,'coord_rpm',[0 1500 2700 3000 3300]);assignin(mw,'coord_area',A0*[.05 .5*scale(1) scale(:)']);
    assignin(mw,'rpm_profile',[0 3000;240 3000]);assignin(mw,'area_profile',[0 A0;240 A0]);assignin(mw,'gain_profile',[0 1;240 1]);
    modify(m);set_param([m '/FaultSelection'],'Value','1');set_param([m '/DemandDrop'],'Value','0');set_param([m '/ActuationSelection'],'Value','1');
    set_param(m,'StopTime','240','ReturnWorkspaceOutputs','on','SimscapeLogType','all','SimscapeLogLimitData','off','SimscapeLogDecimation',1);
    save_system(m);open_system(m);build_ok=true;
    plan=table(["derate_fixed_fast";"derate_mapped_fast";"derate_fixed_slow";"derate_mapped_slow";"derate_mapped_slow_tight";"zero_fixed_fast";"zero_mapped_slow"], ...
      [75;75;15;15;15;300;75],[2850;2850;2850;2850;2850;0;0],[0;1;0;1;1;0;1], ...
      [1e-6;1e-6;1e-6;1e-6;1e-8;1e-6;1e-6],[.05;.05;.05;.05;.01;.05;.05], ...
      'VariableNames',{'case_id','ramp_rpm_s','floor_rpm','mapped','RelTol','MaxStep_s'});
    writetable(plan,fullfile(folder,'plan.csv'));sat=readtable(fullfile(root,'reference','saturation.csv'));
    for j=1:height(plan)
        d=plan(j,:);p=fullfile(folder,char(d.case_id));mkdir(p);
        status="ERROR";message="";warning_text="";warning_id="";min_active_SH=NaN;min_all_SH=NaN;seconds_below3=NaN;speed_error=NaN;supervisor_match=false;final_flow=NaN;final_valve_flow=NaN;final_Qc=NaN;final_area=NaN;net_mass_delta=NaN;net_energy_delta=NaN;derate_screen=false;
        try
            set_param([m '/RampRate'],'Value',num(d.ramp_rpm_s));set_param([m '/SpeedFloor'],'Value',num(d.floor_rpm));set_param([m '/CoordEnable'],'Value',num(d.mapped));
            set_param(m,'RelTol',num(d.RelTol),'AbsTol',num(d.RelTol/100),'MaxStep',num(d.MaxStep_s));
            fprintf('CASE_BEGIN %s\n',d.case_id);lastwarn('');s=sim(m,'ReturnWorkspaceOutputs','on');[w,wi]=lastwarn;warning_text=string(w);warning_id=string(wi);
            save(fullfile(p,'raw.mat'),'s','-v7.3');
            names={'sv_applied','sv_mode','sv_permit','sv_fault','sv_pump','omega','torque','p1','p2','T1','T2','m1','m2','m3','m4','Cfi','Cfo','Efi','Efo','area_applied','area_command','coord_ff','coord_pi_enabled'};
            % Preserve recorded solver points and command sample hits, plus fine analysis grid.
            t=(0:.02:240)';for k=1:numel(names),ts=s.get(names{k});t=[t;ts.Time(:)];end
            t=unique(t(t>=0&t<=240));T=table(t);
            for k=1:numel(names)
                n=names{k};method='linear';if any(strcmp(n,{'sv_applied','sv_mode','sv_permit','sv_fault','sv_pump','area_command','coord_pi_enabled'})),method='previous';end
                T.(n)=sample(s,n,t,method);
            end
            T.rpm=T.omega*60/(2*pi);T.Qc=T.Cfo-T.Cfi;T.Qe=T.Efi-T.Efo;T.shaft=T.omega.*T.torque;T.SH=T.T1-interp1(sat.p_Pa,sat.T_sat_K,T.p1);
            assert(all(isfinite(T.SH)),'Physical superheat outside property table');
            T.expected_rpm=max(d.floor_rpm,3000-d.ramp_rpm_s*max(floor(t)-180,0));speed_error=max(abs(sample(s,'sv_applied',(0:240)','previous')-max(d.floor_rpm,3000-d.ramp_rpm_s*max((0:240)'-180,0))));
            % Exact digital check on integer chart ticks only.
            tt=(0:240)';md=zeros(size(tt));md(tt>=120)=1;md(tt>=150)=2;md(tt>=180)=3;ft=zeros(size(tt));ft(tt>=180)=1;
            supervisor_match=all(sample(s,'sv_mode',tt,'previous')==md & sample(s,'sv_fault',tt,'previous')==ft & sample(s,'sv_permit',tt,'previous')==double(md==2) & sample(s,'sv_pump',tt,'previous')==double(ismember(md,[1 2 4])));
            active=T.sv_applied>0;min_active_SH=min(T.SH(active));min_all_SH=min(T.SH);
            seconds_below3=trapz(t,double(active & T.SH<3));
            T.mass_delta=cumtrapz(t,T.m2-T.m3+T.m4-T.m1);T.energy_delta=cumtrapz(t,T.Qe+T.shaft-T.Qc);
            net_mass_delta=T.mass_delta(end);net_energy_delta=T.energy_delta(end);final_flow=T.m1(end);final_valve_flow=T.m3(end);final_Qc=T.Qc(end);final_area=T.area_applied(end);
            % Absence of last warning is not sufficient; full console audited separately.
            derate_screen=d.floor_rpm>0 && supervisor_match && speed_error<=1e-6 && max(abs(sample(s,'omega',tt,'linear')*60/(2*pi)-sample(s,'sv_applied',tt,'previous')))<=1 && min_active_SH>=3 && strlength(warning_text)==0;
            if d.floor_rpm==0,status="OBSERVED";elseif derate_screen,status="PASS";else,status="FLAGGED";end
            writetable(T,fullfile(p,'trace.csv'));
            try,plot_case(T,p);catch pe,write_text(fullfile(p,'plot_error.txt'),pe.message);end
        catch e
            message=string(e.message);write_text(fullfile(p,'error.txt'),getReport(e,'extended','hyperlinks','off'));
        end
        row=table(d.case_id,status,message,warning_text,warning_id,supervisor_match,speed_error,min_active_SH,min_all_SH,seconds_below3,final_flow,final_valve_flow,final_Qc,final_area,net_mass_delta,net_energy_delta,derate_screen,'VariableNames',{'case_id','status','message','last_warning','warning_id','supervisor_match','command_error_rpm','min_active_SH_K','min_all_SH_K','active_time_below3_s','final_comp_flow_kg_s','final_valve_flow_kg_s','final_Qc_W','final_area_m2','net_mass_delta_kg','net_energy_delta_J','derate_screen'});
        results=[results;row];writetable(results,fullfile(folder,'cases.csv'));disp(row);fprintf('CASE_END %s\n',d.case_id);
    end
catch e
    fprintf(2,'Build/campaign error: %s\n',e.message);write_text(fullfile(folder,'build_error.txt'),getReport(e,'extended','hyperlinks','off'));
end
n=0;refdiff=NaN;candidate=false;if ~isempty(results),n=nnz(results.status~="ERROR");a=find(results.case_id=="derate_mapped_slow");b=find(results.case_id=="derate_mapped_slow_tight");if numel(a)==1&&numel(b)==1,refdiff=abs(results.min_active_SH_K(a)-results.min_active_SH_K(b));candidate=results.derate_screen(a)&&results.derate_screen(b)&&refdiff<=.20;end,end
summary=struct('build_ok',build_ok,'attempted',height(results),'completed',n,'slow_mapped_candidate_screen',candidate,'min_SH_refinement_difference_K',refdiff,'shutdown_qualification',false,'energy_storage_qualification',false,'scope','Hot-running derate coordination and exploratory zero-speed closure schedule; warning audit required');
write_text(fullfile(folder,'summary.json'),jsonencode(summary,'PrettyPrint',true));disp(summary);
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function modify(m)
for c={'RampRate','SpeedFloor','CoordEnable'},add_block('simulink/Sources/Constant',[m '/' c{1}],'Value','0');end
set_script(m,'SVActuator',sprintf(['function [next,armed]=fcn(request,permit,prev,wasarmed,select,rate,floorRPM)\n' ...
 'armed=double(wasarmed==1 || permit==1); next=request;\nif armed==1 && permit==0 && select>0\n next=max(floorRPM,prev-rate);\nend\nend\n']));
wire(m,'RampRate/1','SVActuator/6');wire(m,'SpeedFloor/1','SVActuator/7');
add_block('simulink/Lookup Tables/1-D Lookup Table',[m '/CoordAreaMap'],'BreakpointsForDimension1','coord_rpm','Table','coord_area','Position',[3650 100 3750 140]);
wire(m,'SVSpeedSelect/1','CoordAreaMap/1');
add_block('simulink/Signal Routing/Switch',[m '/CoordAreaSelect'],'Threshold','.5','Criteria','u2 >= Threshold','Position',[3830 100 3870 150]);
wire(m,'CoordAreaMap/1','CoordAreaSelect/1');wire(m,'CoordEnable/1','CoordAreaSelect/2');wire(m,'Area/1','CoordAreaSelect/3');
delete_line(m,'Area/1','SampleFF/1');wire(m,'CoordAreaSelect/1','SampleFF/1');
% Below 2700 rpm disable PI (its clamp is not a shutdown envelope).
add_block('simulink/User-Defined Functions/MATLAB Function',[m '/CoordPIEnable'],'Position',[3650 200 3750 245]);
set_script(m,'CoordPIEnable',sprintf('function en=fcn(rpm,mode)\nen=double(mode==0 || rpm>=2700);\nend\n'));
wire(m,'SVSpeedSelect/1','CoordPIEnable/1');wire(m,'CoordEnable/1','CoordPIEnable/2');
delete_line(m,'FeedbackEnable/1','PITrim/4');delete_block([m '/FeedbackEnable']);
add_block('simulink/Discrete/Zero-Order Hold',[m '/CoordPISample'],'SampleTime','.1','Position',[3780 200 3830 245]);wire(m,'CoordPIEnable/1','CoordPISample/1');wire(m,'CoordPISample/1','PITrim/4');
logs(m,'CoordAreaSelect','coord_ff',3950,100);logs(m,'CoordPISample','coord_pi_enabled',3950,200);
end
function logs(m,src,n,x,y)
dst=['Log_' n];add_block('simulink/Sinks/To Workspace',[m '/' dst],'VariableName',n,'SaveFormat','Timeseries','Position',[x y x+120 y+30]);wire(m,[src '/1'],[dst '/1']);
end
function set_script(m,name,script)
r=sfroot;c=r.find('-isa','Stateflow.EMChart','Path',[m '/' name]);assert(numel(c)==1);c.Script=script;
end
function wire(m,a,b),add_line(m,a,b,'autorouting','on');end
function x=sample(s,n,t,method)
ts=s.get(n);tt=ts.Time(:);v=ts.Data(:);assert(numel(tt)==numel(v)&&all(isfinite(v))&&tt(1)<=1e-7&&tt(end)>=t(end)-1e-7,['Incomplete ' n]);[tt,ix]=unique(tt,'last');v=v(ix);x=interp1(tt,v,min(max(t,tt(1)),tt(end)),method);
end
function plot_case(T,p)
f=figure('Visible','off');c=onCleanup(@()close(f));tiledlayout(2,2);
nexttile;plot(T.t,T.SH);yline(3,'--');xlim([175 240]);ylabel('SH (K)');
nexttile;plot(T.t,[T.sv_applied T.rpm]);xlim([175 240]);ylabel('rpm');
nexttile;plot(T.t,1e6*[T.coord_ff T.area_applied]);xlim([175 240]);ylabel('Area (mm^2)');legend('FF','applied');
nexttile;plot(T.t,[T.m1 T.m3]);xlim([175 240]);ylabel('kg/s');legend('compressor','valve');
exportgraphics(f,fullfile(p,'coordination.png'),'Resolution',150);
end
function s=num(x),s=sprintf('%.16g',x);end
function write_text(file,s),fid=fopen(file,'w');assert(fid>=0);clean=onCleanup(@()fclose(fid));fprintf(fid,'%s',char(s));end %#ok<NASGU>
