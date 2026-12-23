function run_p24a(root)
% Native mask and port evidence; no unverified mask writes or simulation.
folder=fullfile(root,'results',['run_' strrep(char(java.util.UUID.randomUUID),'-','_')]);mkdir(folder);
diary(fullfile(folder,'console.txt')); clean=onCleanup(@()diary('off')); %#ok<NASGU>
pat='(?i)(local[\s-]*restriction.*2p|expansion.*valve.*2p|reservoir.*2p|two[\s-]*phase.*(predefined.*properties|fluid.*properties)|flow.*rate.*sensor.*2p|pressure.*(temperature|internal.*energy).*sensor.*2p|thermodynamic.*properties.*sensor.*2p|solver.*configuration|ps[\s-]*simulink.*converter|simulink[\s-]*ps.*converter)';
try
roots={'fl_lib','SimscapeFluids_lib','nesl_utility'};
rec=struct('library',{},'path',{},'name',{},'reference',{},'link_status',{},'mask_display',{},'dialog',{},'ports',{},'errors',{});
scan=struct('root',{},'mode',{},'status',{},'count',{},'message',{});seen={};
for k=1:numel(roots),[rec,scan,seen]=scanroot(roots{k},pat,rec,scan,seen,'library');end
out=struct('matlab',version,'release',version('-release'),'scan',{scan},'blocks',{rec});
fid=fopen(fullfile(folder,'P24_R2024b_BlockInventory.json'),'w');assert(fid>=0);fprintf(fid,'%s',jsonencode(out,'PrettyPrint',true));fclose(fid);
% Check precomputed reference tables on host; verification of data consistency only.
t=readtable(fullfile(root,'reference','valve_cases.csv'),'TextType','string');
nom=jsondecode(fileread(fullfile(root,'reference','valve_nominal.json')));
assert(height(t)==72 && all(t.p_in_Pa>=t.p_out_Pa) && all(t.delta_s_JkgK>=-1e-7));
assert(all(abs(t.h_in_Jkg-t.h_out_Jkg)<1e-8));
zero=abs(t.pressure_ratio-1)<1e-10;assert(nnz(zero)==9 && all(t.HEM_mass_kg_s(zero)==0 & t.Bernoulli_mass_kg_s(zero)==0));
i=t.subcool_K==3&t.area_scale==1&abs(t.p_out_Pa-nom.pout_Pa)<1e-5;assert(nnz(i)==1);
assert(abs(t.HEM_mass_kg_s(i)-nom.m_nom_kg_s)<1e-9&&abs(t.Bernoulli_mass_kg_s(i)-nom.m_nom_kg_s)<1e-9);
for sb=[2,3,7]
 for a=[.5,1,1.5]
  x=t(t.subcool_K==sb&t.area_scale==a,:);x=sortrows(x,'pressure_ratio');
  assert(all(diff(x.HEM_mass_kg_s)<=1e-12)&&all(diff(x.Bernoulli_mass_kg_s)<=1e-12));
 end
end
disp(t(i,:));
f=figure('Visible','off','Color','w');hold on;grid on;
for sb=[2,3,7]
 x=t(t.subcool_K==sb&t.area_scale==1,:);x=sortrows(x,'pressure_ratio');
 plot(x.pressure_ratio,x.HEM_mass_kg_s,'-o','DisplayName',sprintf('HEM %g K subcool',sb));
 plot(x.pressure_ratio,x.Bernoulli_mass_kg_s,'--','DisplayName',sprintf('Bernoulli %g K subcool',sb));
end
xlabel('Downstream/upstream pressure');ylabel('Mass flow (kg/s)');legend('Location','best');exportgraphics(f,fullfile(folder,'reference_flow_curves.png'));close(f);
fprintf('Reference table integrity PASS; native qualification pending.\n');
catch e
    fid=fopen(fullfile(folder,'runner_error.txt'),'w');fprintf(fid,'%s',getReport(e,'extended','hyperlinks','off'));fclose(fid);
    fprintf(2,'P2.4a check failed: %s\n',e.message);
end
diary off;zip([folder '.zip'],folder);fprintf('Upload evidence: %s.zip\n',folder);
end
function [rec,scan,seen] = scanroot(root,pat,rec,scan,seen,kind)
fprintf('Searching %s ...\n',root);
try
    load_system(root);
catch e
    scan(end+1)=entry(root,'load','UNAVAILABLE',0,e.message); return
end
modes = {'on','off'};
if strcmp(kind,'model'),modes={'top','on','off'};end
for j=1:numel(modes)
    mode=modes{j};
    try
        if strcmp(mode,'top')
            blocks=find_system(root,'SearchDepth',1,'LookUnderMasks','none','FollowLinks','off',...
                'RegExp','on','Type','Block','Name',pat);
        else
            blocks=find_system(root,'LookUnderMasks','all','FollowLinks',mode,...
                'RegExp','on','Type','Block','Name',pat);
        end
        scan(end+1)=entry(root,mode,'OK',numel(blocks),'');
    catch e
        scan(end+1)=entry(root,mode,'ERROR',0,e.message); continue
    end
    for k=1:numel(blocks)
        q=blocks{k};
        if any(strcmp(q,seen)),continue,end
        seen{end+1}=q; %#ok<AGROW>
        try
            r=inspect(root,q);
            rec(end+1)=r; %#ok<AGROW>
            fprintf('  %s\n',q);
        catch e
            scan(end+1)=entry(q,mode,'INSPECTION_ERROR',0,e.message);
        end
    end
end
end

function s=entry(root,mode,status,count,message)
s=struct('root',root,'mode',mode,'status',status,'count',count,'message',message);
end

function r=inspect(root,q)
name=strtrim(regexprep(get_param(q,'Name'),'\s+',' '));
ref=safeparam(q,'ReferenceBlock'); link=safeparam(q,'LinkStatus');
display=safeparam(q,'MaskDisplay');
params=struct('name',{},'value',{},'prompt',{},'allowed',{});
ports=struct('group',{},'index',{},'portType',{},'position',{},'name',{},'portNumber',{},'connectionType',{});
errors={};
try
    dlg=get_param(q,'DialogParameters');
    maskNames=safeparam(q,'MaskNames'); maskPrompts=safeparam(q,'MaskPrompts');
    if isstruct(dlg)
        fields=fieldnames(dlg);
        for i=1:numel(fields)
            key=fields{i}; val=safeparam(q,key); prompt=''; allowed={};
            if iscell(maskNames)
                mi=find(strcmp(maskNames,key),1);
                if ~isempty(mi) && iscell(maskPrompts) && mi<=numel(maskPrompts),prompt=maskPrompts{mi};end
            end
            if isfield(dlg.(key),'Enum'),allowed=dlg.(key).Enum;end
            params(end+1)=struct('name',key,'value',{val},'prompt',prompt,'allowed',{allowed}); %#ok<AGROW>
        end
    end
catch e
    errors{end+1}=['dialog: ' e.message];
end
try
    ph=get_param(q,'PortHandles'); groups=fieldnames(ph);
    for j=1:numel(groups)
        hh=ph.(groups{j});
        for i=1:numel(hh)
            h=hh(i);
            ports(end+1)=struct('group',groups{j},'index',i,...
                'portType',safeparam(h,'PortType'),'position',{safeparam(h,'Position')},...
                'name',safeparam(h,'Name'),'portNumber',{safeparam(h,'PortNumber')},...
                'connectionType',{safeparam(h,'ConnectionType')}); %#ok<AGROW>
        end
    end
catch e
    errors{end+1}=['ports: ' e.message];
end
r=struct('library',root,'path',q,'name',name,'reference',{ref},...
    'link_status',{link},'mask_display',{display},'dialog',{params},'ports',{ports},'errors',{errors});
end

function val=safeparam(h,key)
try
    val=get_param(h,key);
    if ~(ischar(val)||isstring(val)||isnumeric(val)||islogical(val)||iscell(val))
        val=class(val);
    end
catch
    val=[];
end
end
