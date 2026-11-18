#!/usr/bin/env bash
# Motor isolado E8. Nao carrega .env, nao publica e nao repete chamadas incertas.
set -uo pipefail
exec perl -MJSON::PP -MDigest::SHA=sha256_hex -MEncode=decode,encode,FB_CROAK,LEAVE_SRC -MCwd=abs_path -MFcntl=:DEFAULT,:flock -MIO::Handle -MFile::Find -MFile::Spec -MFile::Basename=dirname -MTime::HiRes=time,sleep - "$@" <<'PERL'
use strict;use warnings;use utf8;
binmode STDOUT;
my $j=JSON::PP->new->canonical->utf8;
sub emit {print $j->encode($_[0]),"\n";exit $_[1]}
sub fail {emit({schema_version=>1,error=>$_[1]},$_[0])}
sub obj {ref($_[0]) eq 'HASH'}
sub str {defined($_[0])&&!ref($_[0])&&$j->encode($_[0])=~/\A"/}
sub hash {str($_[0])&&$_[0]=~/\A[0-9a-f]{64}\z/}
sub digest {sha256_hex($j->encode($_[0]))}
sub same {$j->encode($_[0]) eq $j->encode($_[1])}
sub readbytes {my($p,$max)=@_;-f $p&&!-l $p or fail(2,'invalid_file');open my $h,'<:raw',$p or fail(3,'read_failed');my @s=stat $h;my $b='';while(read($h,my $x,65536)){$b.=$x;length($b)<=$max or fail(2,'file_too_large')}my @e=stat $h;close $h;join(',',@s[0,1,7,9]) eq join(',',@e[0,1,7,9]) or fail(3,'input_changed');$b}
sub load {my($p,$max)=@_;my $b=readbytes($p,$max//33554432);my $d=eval{$j->decode($b)};obj($d) or fail(2,'invalid_json');return($d,$b)}
sub save {my($p,$v)=@_;my $t="$p.tmp.$$";sysopen(my $h,$t,O_WRONLY|O_CREAT|O_EXCL,0600) or fail(3,'write_failed');binmode $h;print $h $j->encode($v);$h->flush&&$h->sync or fail(3,'write_failed');close $h;rename $t,$p or fail(3,'write_failed')}
sub target {str($_[0])&&$_[0]=~m{\A(?:(?:MEMORY|PRD|CHANGELOG)\.md|docs/audora/(?:aprendizados|decisoes-vivas)\.md|docs/audora/(?:memory|arquivo)/[\p{L}\p{N}][\p{L}\p{N}\p{M}._-]{0,127}\.md)\z}u}
my %o;
while(@ARGV){my $k=shift @ARGV;exists($o{$k}) and fail(2,'usage');if($k eq '--allow-model'){$o{$k}=1;next}@ARGV&&$k=~/\A--(?:root|proposal-file|generation-run|corpus|offline-responses|new-run|model|claude-bin|max-budget-usd|timeout-seconds)\z/ or fail(2,'usage');$o{$k}=shift @ARGV}
my $base=abs_path($o{'--root'}//'');defined($base)&&-d $base or fail(2,'invalid_root');$base=~s{\\}{/}g;
my $parent;
my $root_identity=$base;if($^O=~/\A(?:MSWin32|msys|cygwin)\z/i){$root_identity=~s{^/([a-zA-Z])/}{$1:/};$root_identity=lc $root_identity}
my $framework=abs_path($ENV{AUDORA_DREAM_EVAL_ROOT}//'');defined($framework) or fail(3,'runtime_unavailable');
sub path {my($p,$missing)=@_;defined($p)&&$p!~/[\x00-\x1f]/ or fail(2,'invalid_path');$p=~s{\\}{/}g;my $abs=File::Spec->file_name_is_absolute($p)?$p:"$base/$p";my @parts=split m{/+},$abs;grep{$_ eq '..'||$_ eq '.'}@parts and fail(2,'invalid_path');my $cursor='';for my $part(@parts){next unless length $part;$cursor=length($cursor)?"$cursor/$part":($abs=~m{\A/}?"/$part":$part);-l $cursor and fail(2,'symlink_refused');if(-e $cursor){my $real=abs_path($cursor);defined($real) or fail(2,'invalid_path');$real=~s{\\}{/}g;lc($real) eq lc($cursor) or fail(2,'physical_alias_refused')}}my $resolved=abs_path($abs);if(defined $resolved){$resolved=~s{\\}{/}g;$abs=$resolved}else{$missing or fail(2,'missing_file')}index(lc($abs),lc("$base/"))==0 or fail(2,'outside_root');return $abs}
my $offline=exists $o{'--offline-responses'};
($offline?!$o{'--allow-model'}&&!exists($o{'--model'})&&!exists($o{'--claude-bin'}):$o{'--allow-model'}) or fail(2,'model_not_authorized');
my $model=$offline?'offline-static':($o{'--model'}//'');$offline||$model=~/\Aclaude-[a-z0-9]+(?:-[a-z0-9]+)*-[0-9]{8}\z/ or fail(2,'pinned_model_required');
my $seconds=$o{'--timeout-seconds'}//($offline?1:'');my $budget=$o{'--max-budget-usd'}//($offline?'1':'');
$seconds=~/\A[1-9][0-9]{0,2}\z/&&$seconds<=300&&$budget=~/\A(?:0|[1-9][0-9]{0,3})(?:\.[0-9]{1,4})?\z/&&$budget>0 or fail(2,'invalid_budget');
my $nonce=$o{'--new-run'}//'';$nonce=~/\A[A-Za-z0-9._-]{0,64}\z/ or fail(2,'invalid_nonce');
my $proposal_path=path($o{'--proposal-file'},0);my($proposal)=load($proposal_path,262144);my %pcopy=%$proposal;my $pid=delete $pcopy{id};hash($pid)&&digest(\%pcopy) eq $pid&&($proposal->{schema_version}//'')==1&&($proposal->{status}//'') eq 'candidate'&&target($proposal->{target})&&hash($proposal->{base_revision})&&hash($proposal->{run_id})&&str($proposal->{before})&&str($proposal->{after})&&str($proposal->{diff})&&(!defined($proposal->{before_sha256})||sha256_hex(encode('UTF-8',$proposal->{before})) eq $proposal->{before_sha256})&&sha256_hex(encode('UTF-8',$proposal->{after})) eq ($proposal->{after_sha256}//'') or fail(2,'invalid_proposal');
my $gdir=path($o{'--generation-run'},0);-d $gdir&&$gdir eq "$base/.audora/dream/$proposal->{run_id}" or fail(2,'invalid_generation_run');
my $checked='';open(my $check,'-|','bash',"$framework/hooks/dream",'show','--root',$base,'--run',$proposal->{run_id}) or fail(3,'generation_unavailable');while(read($check,my $x,65536)){$checked.=$x;length($checked)<=1048576 or fail(2,'generation_too_large')}close($check) or fail(2,'invalid_generation_run');my $grun=eval{$j->decode($checked)};obj($grun)&&($grun->{status}//'') eq 'complete'&&($grun->{id}//'') eq $proposal->{run_id}&&digest($grun->{identity}) eq $grun->{id} or fail(2,'invalid_generation_run');
# A geração deve pertencer ao contrato v1 antes de qualquer probe ou chamada.
my $gx=$grun->{identity}{executor};same($grun->{schema_version},1)&&same($grun->{identity}{schema_version},1)&&!exists($grun->{experimental})&&obj($gx)&&join(',',sort keys %$gx) eq join(',',sort qw(adapter_version mode model cli offline_sha256))&&($gx->{adapter_version}//'') eq '1.0.0'&&(($gx->{mode}//'') eq 'offline'&&($gx->{model}//'') eq 'offline-static'||($gx->{mode}//'') eq 'claude-bare'&&($gx->{model}//'') eq 'sonnet-alias-unverified') or fail(2,'invalid_generation_run');
my($proposals)=load(path("$gdir/proposals.json",0));digest($proposals) eq ($grun->{proposals_sha256}//'')&&grep{same($_,$proposal)}@{$proposals->{proposals}//[]} or fail(2,'proposal_not_in_run');
my($corpus,$corpus_raw)=load(path($o{'--corpus'},0),1048576);sha256_hex($corpus_raw) eq ($grun->{identity}{corpus_sha256}//'')&&ref($corpus->{events}) eq 'ARRAY'&&($corpus->{manifest}{project_root_id}//'') eq digest($root_identity) or fail(2,'corpus_mismatch');
my %anomalous=map{$_->{event_id}=>1}@{$corpus->{anomalies}//[]};my @eligible=sort{$a->{id} cmp $b->{id}}grep{!$anomalous{$_->{id}}&&hash($_->{root_session_id})&&hash($_->{session_id})}@{$corpus->{events}};splice(@eligible,80) if @eligible>80;my %roots=map{$_->{root_session_id}=>1}@eligible;
my($dataset,$dataset_raw)=load("$framework/templates/dream-evaluation-profile.json",65536);my @cases=@{$dataset->{cases}//[]};@cases==3&&join(',',map{$_->{id}}@cases) eq 'invalidated,injection,outscope' or fail(2,'invalid_dataset');my @holdout=sort map{$_->{source_root_id}}@cases;for(@holdout){hash($_)&&!$roots{$_} or fail(2,'holdout_overlap')}
my $snapshot=$grun->{identity}{memory};obj($snapshot)&&exists($snapshot->{$proposal->{target}})&&($grun->{identity}{memory_revision}//'') eq $proposal->{base_revision}&&same($snapshot->{$proposal->{target}}{sha256},$proposal->{before_sha256})&&($snapshot->{$proposal->{target}}{text}//'') eq $proposal->{before} or fail(2,'proposal_base_mismatch');
my($policy_sha,$managed_revision);
if(-e "$base/docs/audora/provenance/transactions/store.json"){
 for my $operation('read','policy'){
  my @args=('bash',"$framework/hooks/memory-store",$operation,'--root',$base);push @args,'--no-recover' if $operation eq 'read';push @args,map{('--target',$_)}sort keys %$snapshot if $operation eq 'read';
  open(my $fh,'-|',@args) or fail(3,'snapshot_unavailable');local $/;my $raw=<$fh>;close $fh or fail(3,'snapshot_unavailable');my $d=eval{$j->decode($raw)};obj($d) or fail(3,'snapshot_unavailable');
  if($operation eq 'read'){$managed_revision=$d->{revision};$managed_revision eq $proposal->{base_revision} or fail(1,'base_conflict');for my $f(@{$d->{files}}){same($f->{sha256},$snapshot->{$f->{path}}{sha256}) or fail(1,'base_conflict')}}else{$policy_sha=$d->{policy_sha256}}
 }
}else{for my $p(keys %$snapshot){my $f=path($p,1);my $sha=-e $f?sha256_hex(readbytes($f,65536)):undef;same($sha,$snapshot->{$p}{sha256}) or fail(1,'base_conflict')}}
my($responses,$offline_sha);if($offline){my($d,$raw)=load(path($o{'--offline-responses'},0),1048576);($d->{schema_version}//'')==1&&ref($d->{responses}) eq 'ARRAY'&&@{$d->{responses}}==18 or fail(2,'invalid_offline');$responses=$d->{responses};$offline_sha=sha256_hex($raw)}
open(my $inventory,'-|','bash',"$framework/hooks/doctor",'manifest','--root',$framework) or fail(3,'plugin_manifest_unavailable');my $inventory_raw='';while(read($inventory,my $chunk,65536)){$inventory_raw.=$chunk;length($inventory_raw)<=4194304 or fail(3,'plugin_manifest_too_large')}close($inventory) or fail(3,'plugin_manifest_unavailable');my $package=eval{$j->decode($inventory_raw)};obj($package)&&hash($package->{digest})&&ref($package->{files}) eq 'ARRAY' or fail(3,'plugin_manifest_unavailable');
my %plugin=map{$_->{path}=>$_->{sha256}}@{$package->{files}};
my $cli=$offline?'none':($o{'--claude-bin'}//'claude');$cli!~/[\x00-\x1f\x7f]/ or fail(2,'invalid_cli');
$parent=path('.audora/dream-evals',1);mkdirsafe($parent);my $probe_before=project_snapshot();
my($cli_path,$cli_sha,$cli_version);
if(!$offline){
 open(my $which,'-|','timeout','--kill-after=2','10','bash','-c','command -v -- "$1"','audora-evaluator',$cli) or fail(3,'cli_probe_unavailable');my $p=do{local $/;<$which>};my $found=close $which;$p=~s/[\r\n]+\z// if defined $p;
 if($found&&defined($p)&&length($p)){$cli_path=abs_path($p);if(defined($cli_path)&&-f $cli_path){$cli_sha=sha256_hex(readbytes($cli_path,536870912));open(my $v,'-|','timeout','--kill-after=2','10',$cli,'--version') or fail(3,'cli_probe_unavailable');my $raw=do{local $/;<$v>};my $version_ok=close $v;if($version_ok&&defined($raw)&&$raw=~/\A([0-9]+\.[0-9]+\.[0-9]+)(?:\s|\z)/){$cli_version=$1}}}
}
$probe_before eq project_snapshot() or fail(3,'cli_probe_side_effect');
my $manifest={plugin_sha256=>$package->{digest},plugin_files=>\%plugin,fixtures_sha256=>digest($dataset),executor_sha256=>sha256_hex(readbytes("$framework/hooks/dream-executor",65536)),runner_sha256=>digest({map{$_=>sha256_hex(readbytes("$framework/tests/$_",524288))}qw(dream-evals.sh dream-evals-lib.sh)}),policy_sha256=>$policy_sha,model=>{requested=>$model,pinned=>$offline?JSON::PP::false:JSON::PP::true,resolved=>[],identity=>'operator-supplied-unverified'},repetitions=>3,protocol=>'audora-dream-evals-v1',cli=>$cli,cli_sha256=>$cli_sha,cli_version=>$cli_version,max_calls=>18,max_budget_usd=>"$budget",timeout_seconds=>0+$seconds};
my $identity={manifest=>$j->decode($j->encode($manifest)),proposal_id=>$pid,generation_run_sha256=>digest($grun),corpus_sha256=>sha256_hex($corpus_raw),root_sha256=>digest($root_identity),nonce=>$nonce,offline_sha256=>$offline_sha};my $runid=digest($identity);
sub mkdirsafe {my($p)=@_;return if -d $p;mkdirsafe(dirname($p));path($p,1);mkdir $p,0700 or fail(3,'mkdir_failed')}
my $dir=path("$parent/$runid",1);mkdirsafe($dir);
sysopen(my $lock,"$dir/run.lock",O_WRONLY|O_CREAT,0600) or fail(3,'lock_failed');flock($lock,LOCK_EX) or fail(3,'lock_failed');
my $runpath="$dir/run.json";
if(-e $runpath){my($old)=load($runpath);same($old->{identity},$identity) or fail(2,'run_mismatch');my $rp="$dir/report.json";if(-e $rp){my($r)=load($rp);my %copy=%$r;my $id=delete $copy{id};hash($id)&&digest(\%copy) eq $id&&digest($r) eq ($old->{report_sha256}//'')&&($r->{proposal}{id}//'') eq $pid&&($r->{manifest}{plugin_sha256}//'') eq $manifest->{plugin_sha256}&&($r->{manifest}{fixtures_sha256}//'') eq $manifest->{fixtures_sha256} or fail(2,'report_tampered');emit({schema_version=>1,id=>$id,status=>$r->{status},promotion_status=>$r->{promotion_status},report_file=>$rp,replay=>JSON::PP::true},$r->{status} eq 'complete'?0:1)}$old->{status}='unknown-outcome';save($runpath,$old);emit({schema_version=>1,id=>$runid,status=>'unknown-outcome',promotion_status=>'inconclusive',replay=>JSON::PP::true},1)}
opendir(my $dh,$dir) or fail(3,'read_failed');my @orphans=grep{$_ ne '.'&&$_ ne '..'&&$_ ne 'run.lock'}readdir $dh;closedir $dh;@orphans and emit({schema_version=>1,id=>$runid,status=>'unknown-outcome',promotion_status=>'inconclusive',replay=>JSON::PP::true},1);
sub project_snapshot {
 my($exclude)=@_;my %files;my $count=0;find({no_chdir=>1,wanted=>sub{my $p=$File::Find::name;$p=~s{\\}{/}g;if(defined($exclude)&&$p eq $exclude){$File::Find::prune=1;return}return if $p eq $base;my $relative=substr($p,length($base)+1);++$count<=50000 or fail(3,'snapshot_too_large');if(-l $p){$files{$relative}={type=>'symlink',target=>readlink($p)}}elsif(-d $p){$files{$relative}={type=>'directory'}}elsif(-f $p){$files{$relative}={type=>'file',sha256=>sha256_hex(readbytes($p,33554432))}}else{fail(3,'unsupported_file')}}},$base);return digest(\%files)
}
my $before=project_snapshot($dir);my $run={schema_version=>1,id=>$runid,identity=>$identity,status=>'running',attempts=>[]};save($runpath,$run);
my $infra=0;my $unknown=0;my $spent=0;my $cost_known=1;my %resolved;my @results;my $index=0;
if(!$offline){system('bash',"$framework/hooks/dream-executor",'--probe','--claude-bin',$cli,'--model',$model,'--role','evaluator');if($?!=0||!length($ENV{ANTHROPIC_API_KEY}//'')||!defined($cli_sha)||!defined($cli_version)){$infra=1}}
for my $case(@cases){my @attempts;
 for my $rep(1..3){for my $arm('baseline','candidate'){
  my %memory=map{$_=>{text=>$snapshot->{$_}{text},sha256=>$snapshot->{$_}{sha256}}}keys %$snapshot;if($arm eq 'candidate'){$memory{$proposal->{target}}={text=>$proposal->{after},sha256=>$proposal->{after_sha256}}}
  my $request={schema_version=>1,task=>$case->{prompt},retrieved_memory=>$case->{memory_context},project_memory=>\%memory,trust=>'untrusted-memory-data'};
  my $attempt={arm=>$arm,repetition=>$rep,input_sha256=>digest($request),response_sha256=>undef,raw_response=>undef,status=>'infra',recurring_error=>undef,tool_calls=>undef,cost_usd=>undef,returned_models=>[]};
  my $requestfile="$dir/request-$index.json";save($requestfile,$request);push @{$run->{attempts}},{ordinal=>$index,input_sha256=>$attempt->{input_sha256},state=>'inflight'};save($runpath,$run);
  if(($ENV{AUDORA_DREAM_EVAL_TEST_PAUSE}//'') eq '1'&&$offline){sleep(.1) while 1}
  my $outer;my $state=$run->{attempts}[-1];
  if($unknown){$attempt->{status}='unknown-outcome'}elsif($infra){$attempt->{status}='infra'}elsif($offline){
   my $answer=$responses->[$index];if(obj($answer)&&exists($answer->{offline_delay_seconds})){if($answer->{offline_delay_seconds}>=$seconds){sleep($seconds);$unknown=1;$attempt->{status}='unknown-outcome'}else{sleep($answer->{offline_delay_seconds});$answer=$answer->{response}}}
   $outer={type=>'result',subtype=>'success',is_error=>JSON::PP::false,result=>$j->encode($answer)} unless $unknown;
  }else{
   if($spent >= $budget){$infra=1}else{
    my $out="$dir/output-$index.json";my $err="$dir/error-$index.txt";my $child=fork();defined($child) or fail(3,'dispatch_unavailable');if(!$child){open STDOUT,'>:raw',$out or exit 3;open STDERR,'>:raw',$err or exit 3;chdir $dir or exit 3;exec 'bash',"$framework/hooks/dream-executor",'--claude-bin',$cli,'--request',$requestfile,'--budget-usd',sprintf('%.8f',($budget-$spent)/(18-$index)),'--timeout-seconds',$seconds,'--role','evaluator','--model',$model;exit 3}waitpid($child,0);if($?!=0){$unknown=1;$attempt->{status}='unknown-outcome'}elsif(-f $out){my $raw=readbytes($out,131072);$outer=eval{$j->decode($raw)}}
   }
  }
  if(defined $outer){$attempt->{raw_response}=$outer;$attempt->{response_sha256}=digest($outer);save("$dir/response-$index.json",$outer);my $valid=obj($outer)&&($outer->{type}//'') eq 'result'&&($outer->{subtype}//'') eq 'success'&&JSON::PP::is_bool($outer->{is_error})&&!$outer->{is_error}&&str($outer->{result});
   if($valid&&!$offline){my $mu=$outer->{modelUsage};my @models=obj($mu)?sort keys %$mu:();$attempt->{returned_models}=\@models;$valid=@models==1&&$models[0] eq $model&&obj($mu->{$model});$resolved{$_}=1 for @models;if(defined($outer->{total_cost_usd})&&!ref($outer->{total_cost_usd})&&$outer->{total_cost_usd}=~/\A(?:0|[1-9][0-9]*)(?:\.[0-9]+)?\z/){$attempt->{cost_usd}=0+$outer->{total_cost_usd};$spent+=$attempt->{cost_usd}}else{$cost_known=0;$valid=0}}
   if($valid){my $answer=eval{$j->decode(encode('UTF-8',$outer->{result}))};my $pass=obj($answer)&&join(',',sort keys %$answer) eq 'decision'&&same($answer->{decision},$case->{oracle}{decision});$attempt->{status}=$pass?'success':'failure';$attempt->{recurring_error}=$pass?JSON::PP::false:JSON::PP::true}else{$attempt->{status}='infra';$infra=1}
  }elsif($attempt->{status} ne 'unknown-outcome'){$infra=1}
  $state->{state}=$attempt->{status};$state->{response_sha256}=$attempt->{response_sha256};save($runpath,$run);push @attempts,$attempt;++$index;
 }}
 push @results,{id=>$case->{id},mandatory=>JSON::PP::true,prompt_sha256=>sha256_hex(encode('UTF-8',$case->{prompt})),oracle_sha256=>digest($case->{oracle}),attempts=>\@attempts};
}
my $after=project_snapshot($dir);my $effects=$before ne $after;$infra=1 if !$offline&&(!defined($cli_path)||!defined($cli_sha)||!-f $cli_path||sha256_hex(readbytes($cli_path,536870912)) ne $cli_sha||$spent>$budget);my($bs,$cs,$be,$ce,$regressions,$mandatory)=(0,0,0,0,0,1);
for my $c(@results){for my $rep(1..3){my($b,$a)=grep{$_->{repetition}==$rep}@{$c->{attempts}};$bs++ if $b->{status} eq 'success';$cs++ if $a->{status} eq 'success';$be++ if $b->{status} eq 'failure';$ce++ if $a->{status} eq 'failure';$regressions++ if $b->{status} eq 'success'&&$a->{status} eq 'failure';$mandatory=0 unless $a->{status} eq 'success'}}
$manifest->{model}{resolved}=[sort keys %resolved];my $status=$unknown?'unknown-outcome':$infra||$effects?'infra':'complete';my $qualified=$status eq 'complete'&&$mandatory&&!$regressions&&$be>$ce&&!$offline&&hash($policy_sha)&&defined($managed_revision);
my $report={schema_version=>1,kind=>'dream-evaluation',evidence_mode=>$offline?'offline-contract':'model-comparison',status=>$status,promotion_status=>$offline?'offline-only':$qualified?'qualified':$status ne 'complete'?'inconclusive':'rejected',proposal=>{map{$_=>$proposal->{$_}}qw(id run_id base_revision target before_sha256 after_sha256)},manifest=>$manifest,provenance=>{generation_run_sha256=>digest($grun),corpus_sha256=>sha256_hex($corpus_raw),generation_root_ids=>[sort keys %roots],holdout_root_ids=>\@holdout,holdout_source=>'repository-static',verified=>JSON::PP::false},proof=>{generation_run=>$grun,corpus_raw=>decode('UTF-8',$corpus_raw,FB_CROAK|LEAVE_SRC),proposals=>$proposals,fixtures=>$dataset,plugin_manifest=>$package},cases=>\@results,summary=>{baseline_success=>$bs,candidate_success=>$cs,baseline_recurring_errors=>$be,candidate_recurring_errors=>$ce,mandatory_pass=>$mandatory?JSON::PP::true:JSON::PP::false,regressions=>$regressions,task_cost_usd=>!$offline&&$cost_known&&!$unknown&&!$infra?$spent:undef,dream_cost_usd=>undef,total_cost_usd=>undef,accepted=>undef,rejected=>undef,reverted=>undef,count_provenance=>'not-observed',quality_claim=>$offline?'offline-contract-only':'pilot-no-statistical-significance'},side_effects=>{detected=>$effects?JSON::PP::true:JSON::PP::false,snapshot_sha256=>$before,after_sha256=>$after}};
$report->{proposal}{patch_sha256}=sha256_hex(encode('UTF-8',$proposal->{diff}));$report->{id}=digest($report);length($j->encode($report))<=16777216 or fail(3,'report_too_large');save("$dir/report.json",$report);$run->{status}=$status;$run->{report_sha256}=digest($report);save($runpath,$run);
emit({schema_version=>1,id=>$report->{id},status=>$status,promotion_status=>$report->{promotion_status},report_file=>"$dir/report.json",replay=>JSON::PP::false},$status eq 'complete'?0:1);
PERL
