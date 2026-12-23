function run_p25a(root)
folder=fullfile(root,'results',['run_' strrep(char(java.util.UUID.randomUUID),'-','_')]);mkdir(folder);
diary(fullfile(folder,'console.txt'));clean=onCleanup(@()diary('off')); %#ok<NASGU>
try
    % Check computed results independently using exported thermodynamic states.
    t=readtable(fullfile(root,'results','coupled_cases.csv'),'TextType','string');
    i=t.status=="PASS";assert(any(i));x=t(i,:);
    assert(all(abs(x.m_comp_kg_s-x.m_valve_kg_s)<=1e-6*.04252390106650689));
    assert(all(abs(x.m_comp_kg_s.*(x.h2_Jkg-x.h3_Jkg)-x.Qc_W)<1e-5));
    assert(all(abs(x.m_comp_kg_s.*(x.h1_Jkg-x.h4_Jkg)-x.Qe_W)<1e-5));
    assert(all(abs(x.Qc_W-x.Qe_W-x.shaft_W)<1e-5));
    assert(all(x.pinch_c_K>=.5&x.pinch_e_K>=.5));
    disp(t(:,{'case_id','status','reason','converged'}));
    u=readtable(fullfile(root,'results','superheat_target_cases.csv'),'TextType','string');
    assert(height(u)==11&&all(u.status=="PASS")&&all(u.converged==1));
    assert(all(abs(u.m_comp_kg_s-u.m_valve_kg_s)<=1e-6*.04252390106650689));
    assert(all(abs(u.Qc_W-u.Qe_W-u.shaft_W)<1e-5));
    assert(all(u.pinch_c_K>=.5&u.pinch_e_K>=.5&abs(u.superheat_K-5)<1e-8));
    assert(all(u.required_area_scale>=.5&u.required_area_scale<=1.5));
    copyfile(fullfile(root,'results','superheat_target_cases.csv'),folder);

    % Native storage/thermal component discovery only; no unverified parameter edits.
    pat='(?i)(constant.*volume.*chamber.*2p|pipe.*2p|receiver.*2p|accumulator.*2p|condenser.*evaporator.*2p|heat.*exchanger.*(2p|tl)|thermal.*mass|temperature.*source|thermal.*reference|two.*phase.*predefined.*properties)';
    roots={'fl_lib','SimscapeFluids_lib'};
    rec=struct('library',{},'path',{},'name',{},'reference',{},'link_status',{},'mask_display',{},'dialog',{},'ports',{},'errors',{});
    scan=struct('root',{},'mode',{},'status',{},'count',{},'message',{});seen={};
    for k=1:numel(roots),[rec,scan,seen]=scanroot(roots{k},pat,rec,scan,seen,'library');end
    out=struct('matlab',version,'release',version('-release'),'scan',{scan},'blocks',{rec});
    fid=fopen(fullfile(folder,'P25_R2024b_BlockInventory.json'),'w');assert(fid>=0);fprintf(fid,'%s',jsonencode(out,'PrettyPrint',true));fclose(fid);
    copyfile(fullfile(root,'results','coupled_cases.csv'),folder);
    fprintf('Steady reference data audit PASS. Native dynamic loop not yet qualified.\n');
catch e
    fid=fopen(fullfile(folder,'runner_error.txt'),'w');fprintf(fid,'%s',getReport(e,'extended','hyperlinks','off'));fclose(fid);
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
