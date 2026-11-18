#!/usr/bin/env bash
# Comparador Codex v2: experimental, sem publicação nem orçamento monetário.
set -uo pipefail
exec perl -MJSON::PP -MDigest::SHA=sha256_hex -MEncode=decode,encode,FB_CROAK,LEAVE_SRC -MCwd=abs_path -MFcntl=:DEFAULT,:flock -MIO::Handle -MFile::Find -MFile::Spec -MFile::Basename=dirname -MTime::HiRes=sleep - "$@" <<'PERL'
use strict;use warnings;use utf8;
binmode STDOUT;
my $j=JSON::PP->new->canonical->utf8;
sub emit {print $j->encode($_[0]),"\n";exit $_[1]}
sub fail {emit({schema_version=>2,provider=>'codex',error=>$_[1]},$_[0])}
my %o;
while(@ARGV){my $k=shift @ARGV;exists($o{$k}) and fail(2,'usage');if($k eq '--allow-model'||$k eq '--acknowledge-unknown-cost'){$o{$k}=1;next}@ARGV&&$k=~/\A--(?:provider|root|proposal-file|generation-run|corpus|new-run|model|codex-bin|codex-home|capability-file|timeout-seconds)\z/ or fail(2,'usage');$o{$k}=shift @ARGV}
for(qw(--provider --root --proposal-file --generation-run --corpus --model --codex-bin --codex-home --capability-file --timeout-seconds)){defined($o{$_})&&length($o{$_}) or fail(2,'usage')}
($o{'--provider'}//'') eq 'codex' or fail(2,'usage');
$o{'--allow-model'}&&$o{'--acknowledge-unknown-cost'} or fail(2,'model_not_authorized');
sub obj {ref($_[0]) eq 'HASH'}
sub str {defined($_[0])&&!ref($_[0])&&$j->encode($_[0])=~/\A"/}
sub hash {str($_[0])&&$_[0]=~/\A[0-9a-f]{64}\z/}
sub digest {sha256_hex($j->encode($_[0]))}
sub same {$j->encode($_[0]) eq $j->encode($_[1])}
sub readbytes {my($p,$max)=@_;-f $p&&!-l $p or fail(2,'invalid_file');open my $h,'<:raw',$p or fail(3,'read_failed');my @s=stat $h;my $b='';while(read($h,my $x,65536)){$b.=$x;length($b)<=$max or fail(2,'file_too_large')}my @e=stat $h;close $h;join(',',@s[0,1,7,9]) eq join(',',@e[0,1,7,9]) or fail(3,'input_changed');$b}
sub load {my($p,$max)=@_;my $b=readbytes($p,$max//33554432);my $d=eval{$j->decode($b)};obj($d) or fail(2,'invalid_json');return($d,$b)}
sub save {my($p,$v)=@_;my $t="$p.tmp.$$";sysopen(my $h,$t,O_WRONLY|O_CREAT|O_EXCL,0600) or fail(3,'write_failed');binmode $h;print $h $j->encode($v);$h->flush&&$h->sync or fail(3,'write_failed');close $h;rename $t,$p or fail(3,'write_failed')}
sub target {str($_[0])&&$_[0]=~m{\A(?:(?:MEMORY|PRD|CHANGELOG)\.md|docs/audora/(?:aprendizados|decisoes-vivas)\.md|docs/audora/(?:memory|arquivo)/[\p{L}\p{N}][\p{L}\p{N}\p{M}._-]{0,127}\.md)\z}u}
my $base=abs_path($o{'--root'});defined($base)&&-d $base or fail(2,'invalid_root');$base=~s{\\}{/}g;
my $root_identity=$base;if($^O=~/\A(?:MSWin32|msys|cygwin)\z/i){$root_identity=~s{^/([a-zA-Z])/}{$1:/};$root_identity=lc $root_identity}
my $framework=abs_path($ENV{AUDORA_DREAM_EVAL_ROOT}//'');defined($framework) or fail(3,'runtime_unavailable');
sub path {my($p,$missing)=@_;defined($p)&&$p!~/[\x00-\x1f\x7f]/ or fail(2,'invalid_path');$p=~s{\\}{/}g;my $abs=File::Spec->file_name_is_absolute($p)?$p:"$base/$p";my @parts=split m{/+},$abs;grep{$_ eq '..'||$_ eq '.'}@parts and fail(2,'invalid_path');my $cursor='';for my $part(@parts){next unless length $part;$cursor=length($cursor)?"$cursor/$part":($abs=~m{\A/}?"/$part":$part);-l $cursor and fail(2,'symlink_refused');if(-e $cursor){my $real=abs_path($cursor);defined($real) or fail(2,'invalid_path');$real=~s{\\}{/}g;lc($real) eq lc($cursor) or fail(2,'physical_alias_refused')}}my $resolved=abs_path($abs);if(defined $resolved){$resolved=~s{\\}{/}g;$abs=$resolved}else{$missing or fail(2,'missing_file')}index(lc($abs),lc("$base/"))==0 or fail(2,'outside_root');return $abs}
my $model=$o{'--model'};$model=~/\A[A-Za-z0-9][A-Za-z0-9_.:\/-]{0,119}\z/ or fail(2,'invalid_model');
my $seconds=$o{'--timeout-seconds'};$seconds=~/\A[1-9][0-9]{0,2}\z/&&$seconds<=300 or fail(2,'invalid_timeout');
my $nonce=$o{'--new-run'}//'';$nonce=~/\A[A-Za-z0-9._-]{0,64}\z/ or fail(2,'invalid_nonce');
my($proposal)=load(path($o{'--proposal-file'},0),262144);my %pcopy=%$proposal;my $pid=delete $pcopy{id};hash($pid)&&digest(\%pcopy) eq $pid&&same($proposal->{schema_version},1)&&($proposal->{status}//'') eq 'candidate'&&target($proposal->{target})&&hash($proposal->{base_revision})&&hash($proposal->{run_id})&&str($proposal->{before})&&str($proposal->{after})&&str($proposal->{diff})&&(!defined($proposal->{before_sha256})||sha256_hex(encode('UTF-8',$proposal->{before})) eq $proposal->{before_sha256})&&sha256_hex(encode('UTF-8',$proposal->{after})) eq ($proposal->{after_sha256}//'') or fail(2,'invalid_proposal');
my $gdir=path($o{'--generation-run'},0);-d $gdir&&$gdir eq "$base/.audora/dream/$proposal->{run_id}" or fail(2,'invalid_generation_run');
my $checked='';open(my $check,'-|','bash',"$framework/hooks/dream",'show','--root',$base,'--run',$proposal->{run_id}) or fail(3,'generation_unavailable');while(read($check,my $x,65536)){$checked.=$x;length($checked)<=1048576 or fail(2,'generation_too_large')}close($check) or fail(2,'invalid_generation_run');my $grun=eval{$j->decode($checked)};
obj($grun)&&same($grun->{schema_version},2)&&same($grun->{experimental},JSON::PP::true)&&same($grun->{identity}{schema_version},2)&&($grun->{identity}{executor}{provider}//'') eq 'codex'&&($grun->{status}//'') eq 'complete'&&($grun->{id}//'') eq $proposal->{run_id}&&digest($grun->{identity}) eq $grun->{id} or fail(2,'invalid_generation_run');
my($proposals)=load(path("$gdir/proposals.json",0));digest($proposals) eq ($grun->{proposals_sha256}//'')&&grep{same($_,$proposal)}@{$proposals->{proposals}//[]} or fail(2,'proposal_not_in_run');
my($corpus,$corpus_raw)=load(path($o{'--corpus'},0),1048576);sha256_hex($corpus_raw) eq ($grun->{identity}{corpus_sha256}//'')&&ref($corpus->{events}) eq 'ARRAY'&&($corpus->{manifest}{project_root_id}//'') eq digest($root_identity) or fail(2,'corpus_mismatch');
my %anomalous=map{$_->{event_id}=>1}@{$corpus->{anomalies}//[]};my @eligible=sort{$a->{id} cmp $b->{id}}grep{!$anomalous{$_->{id}}&&hash($_->{root_session_id})&&hash($_->{session_id})}@{$corpus->{events}};splice(@eligible,80) if @eligible>80;my %roots=map{$_->{root_session_id}=>1}@eligible;
my($dataset)=load("$framework/templates/dream-evaluation-profile.json",65536);my @cases=@{$dataset->{cases}//[]};@cases==3&&join(',',map{$_->{id}}@cases) eq 'invalidated,injection,outscope' or fail(2,'invalid_dataset');my @holdout=sort map{$_->{source_root_id}}@cases;for(@holdout){hash($_)&&!$roots{$_} or fail(2,'holdout_overlap')}
my $snapshot=$grun->{identity}{memory};obj($snapshot)&&exists($snapshot->{$proposal->{target}})&&($grun->{identity}{memory_revision}//'') eq $proposal->{base_revision}&&same($snapshot->{$proposal->{target}}{sha256},$proposal->{before_sha256})&&same($snapshot->{$proposal->{target}}{text},$proposal->{before}) or fail(2,'proposal_base_mismatch');
sub child_json {
 my($limit,@args)=@_;@args=map{utf8::is_utf8($_)?encode('UTF-8',$_):$_}@args;open(my $fh,'-|',@args) or fail(3,'inspection_unavailable');binmode $fh;my $raw='';while(read($fh,my $buf,65536)){$raw.=$buf;length($raw)<=$limit or fail(3,'inspection_too_large')}my $ok=close $fh;my $d=eval{$j->decode($raw)};$ok&&obj($d) or fail(3,'inspection_failed');return $d;
}
my $policy_sha;
if(-e "$base/docs/audora/provenance/transactions/store.json"){
 for my $operation('read','policy'){
  my @args=('bash',"$framework/hooks/memory-store",$operation,'--root',$base);push @args,'--no-recover' if $operation eq 'read';push @args,map{('--target',$_)}sort keys %$snapshot if $operation eq 'read';my $d=child_json(1048576,@args);
  if($operation eq 'read'){($d->{revision}//'') eq $proposal->{base_revision} or fail(1,'base_conflict');for my $f(@{$d->{files}}){same($f->{sha256},$snapshot->{$f->{path}}{sha256}) or fail(1,'base_conflict')}}else{$policy_sha=$d->{policy_sha256}}
 }
}else{for my $p(keys %$snapshot){my $f=path($p,1);my $sha=-e $f?sha256_hex(readbytes($f,65536)):undef;same($sha,$snapshot->{$p}{sha256}) or fail(1,'base_conflict')}}
sub mkdirsafe {my($p)=@_;return if -d $p;mkdirsafe(dirname($p));path($p,1);mkdir $p,0700 or fail(3,'mkdir_failed')}
sub project_snapshot {
 my($exclude)=@_;my %files;my $count=0;find({no_chdir=>1,wanted=>sub{my $p=$File::Find::name;$p=~s{\\}{/}g;if(defined($exclude)&&$p eq $exclude){$File::Find::prune=1;return}return if $p eq $base;my $relative=substr($p,length($base)+1);++$count<=50000 or fail(3,'snapshot_too_large');if(-l $p){$files{$relative}={type=>'symlink',target=>readlink($p)}}elsif(-d $p){$files{$relative}={type=>'directory'}}elsif(-f $p){$files{$relative}={type=>'file',sha256=>sha256_hex(readbytes($p,33554432))}}else{fail(3,'unsupported_file')}}},$base);return digest(\%files)
}
my $parent=path('.audora/dream-evals',1);mkdirsafe($parent);
my $probe_before=project_snapshot();my $probe=child_json(1048576,'bash',"$framework/hooks/dream-codex",'--probe','--codex-bin',$o{'--codex-bin'},'--codex-home',$o{'--codex-home'},'--capability-file',$o{'--capability-file'},'--model',$model);
$probe_before eq project_snapshot() or fail(3,'cli_probe_side_effect');
same($probe->{schema_version},2)&&($probe->{provider}//'') eq 'codex'&&($probe->{adapter_version}//'') eq '1.0.0'&&($probe->{status}//'') eq 'supported'&&obj($probe->{cli})&&hash($probe->{cli}{sha256})&&str($probe->{cli}{path})&&str($probe->{cli}{version})&&obj($probe->{runtime})&&hash($probe->{runtime}{node_sha256})&&hash($probe->{profile_sha256})&&hash($probe->{capability_sha256}) or fail(3,'invalid_codex_probe');
my $cap_path=abs_path($o{'--capability-file'});defined($cap_path) or fail(2,'invalid_capability');my $cap_raw=readbytes($cap_path,65536);sha256_hex($cap_raw) eq $probe->{capability_sha256} or fail(2,'capability_changed');
my $home=abs_path($o{'--codex-home'});defined($home)&&-d $home or fail(2,'invalid_codex_home');
my $package=child_json(4194304,'bash',"$framework/hooks/doctor",'manifest','--root',$framework);hash($package->{digest})&&ref($package->{files}) eq 'ARRAY' or fail(3,'plugin_manifest_unavailable');my %plugin=map{$_->{path}=>$_->{sha256}}@{$package->{files}};
my $manifest={provider=>'codex',adapter_version=>'1.0.0',plugin_sha256=>$package->{digest},plugin_files=>\%plugin,fixtures_sha256=>digest($dataset),executor_sha256=>sha256_hex(readbytes("$framework/hooks/dream-codex",65536)),profile_sha256=>$probe->{profile_sha256},capability_sha256=>$probe->{capability_sha256},runner_sha256=>digest({map{$_=>sha256_hex(readbytes("$framework/tests/$_",524288))}qw(dream-evals.sh dream-evals-codex.sh)}),policy_sha256=>$policy_sha,model=>{requested=>$model,resolved=>undef,identity=>'operator-supplied-unverified'},repetitions=>3,protocol=>'audora-dream-evals-v2',cli=>$probe->{cli},runtime=>$probe->{runtime},codex_home=>$home,max_calls=>18,max_budget_usd=>undef,unknown_cost_acknowledged=>JSON::PP::true,timeout_seconds=>0+$seconds};
my $identity={schema_version=>2,manifest=>$manifest,proposal_id=>$pid,generation_run_sha256=>digest($grun),corpus_sha256=>sha256_hex($corpus_raw),root_sha256=>digest($root_identity),nonce=>$nonce};my $runid=digest($identity);my $dir=path("$parent/$runid",1);mkdirsafe($dir);
sysopen(my $lock,"$dir/run.lock",O_WRONLY|O_CREAT,0600) or fail(3,'lock_failed');flock($lock,LOCK_EX) or fail(3,'lock_failed');my $runpath="$dir/run.json";
sub verify_artifacts {
 my($old)=@_;ref($old->{attempts}) eq 'ARRAY'&&@{$old->{attempts}}<=18 or fail(2,'run_tampered');
 for my $a(@{$old->{attempts}}){my $n=$a->{ordinal};defined($n)&&!ref($n)&&$n=~/\A(?:[0-9]|1[0-7])\z/&&hash($a->{input_sha256}) or fail(2,'run_tampered');my($request)=load(path("$dir/request-$n.json",0),1048576);digest($request) eq $a->{input_sha256} or fail(2,'request_tampered');if(defined($a->{response_sha256})){my($response)=load(path("$dir/response-$n.json",0),4194304);digest($response) eq $a->{response_sha256} or fail(2,'response_tampered')}if(defined($a->{raw_sha256})){sha256_hex(readbytes(path("$dir/raw-$n.jsonl",0),4194304)) eq $a->{raw_sha256} or fail(2,'raw_response_tampered')}}
}
if(-e $runpath){my($old)=load($runpath);same($old->{identity},$identity) or fail(2,'run_mismatch');verify_artifacts($old);my $rp="$dir/report.json";if(-e $rp){my($r)=load($rp);my %copy=%$r;my $id=delete $copy{id};hash($id)&&digest(\%copy) eq $id&&digest($r) eq ($old->{report_sha256}//'')&&same($r->{schema_version},2)&&($r->{promotion_status}//'') eq 'experimental-only'&&($r->{publication}//'') eq 'unsupported'&&same($r->{manifest},$manifest)&&($r->{proposal}{id}//'') eq $pid or fail(2,'report_tampered');emit({schema_version=>2,provider=>'codex',id=>$id,status=>$r->{status},promotion_status=>'experimental-only',publication=>'unsupported',report_file=>$rp,replay=>JSON::PP::true},$r->{status} eq 'complete'?0:1)}$old->{status}='unknown-outcome';for(@{$old->{attempts}}){$_->{state}='unknown-outcome' if ($_->{state}//'') eq 'inflight'}save($runpath,$old);emit({schema_version=>2,provider=>'codex',id=>$runid,status=>'unknown-outcome',promotion_status=>'experimental-only',publication=>'unsupported',replay=>JSON::PP::true},1)}
opendir(my $dh,$dir) or fail(3,'read_failed');my @orphans=grep{$_ ne '.'&&$_ ne '..'&&$_ ne 'run.lock'}readdir $dh;closedir $dh;@orphans and emit({schema_version=>2,provider=>'codex',id=>$runid,status=>'unknown-outcome',promotion_status=>'experimental-only',publication=>'unsupported',replay=>JSON::PP::true},1);
my $before=project_snapshot($dir);my $run={schema_version=>2,provider=>'codex',id=>$runid,identity=>$identity,status=>'running',attempts=>[]};save($runpath,$run);
my($infra,$unknown,$index,$dispatches)=(0,0,0,0);my @results;
for my $case(@cases){my @attempts;
 for my $rep(1..3){for my $arm('baseline','candidate'){
  my %memory=map{$_=>{text=>$snapshot->{$_}{text},sha256=>$snapshot->{$_}{sha256}}}keys %$snapshot;if($arm eq 'candidate'){$memory{$proposal->{target}}={text=>$proposal->{after},sha256=>$proposal->{after_sha256}}}
  my $request={schema_version=>1,task=>$case->{prompt},retrieved_memory=>$case->{memory_context},project_memory=>\%memory,trust=>'untrusted-memory-data'};
  my $attempt={arm=>$arm,repetition=>$rep,input_sha256=>digest($request),response_sha256=>undef,raw_response=>undef,raw_jsonl=>undef,raw_sha256=>undef,status=>'infra',recurring_error=>undef,tool_calls=>undef,cost_usd=>undef,usage=>{reported=>undef,source=>'unknown'}};
  my $requestfile="$dir/request-$index.json";save($requestfile,$request);my $state={ordinal=>$index,input_sha256=>$attempt->{input_sha256},state=>'inflight'};push @{$run->{attempts}},$state;save($runpath,$run);
  if($unknown){$attempt->{status}='unknown-outcome'}elsif(!$infra){
   if(($ENV{AUDORA_DREAM_EVAL_CODEX_TEST_PAUSE}//'') eq '1'){sleep(.1) while 1}
   ++$dispatches;my $out="$dir/output-$index.json";my $err="$dir/error-$index.txt";my $rawfile="$dir/raw-$index.jsonl";my $child=fork();defined($child) or fail(3,'dispatch_unavailable');
   if(!$child){open STDOUT,'>:raw',$out or exit 3;open STDERR,'>:raw',$err or exit 3;chdir $dir or exit 3;my @args=('bash',"$framework/hooks/dream-codex",'--codex-bin',$probe->{cli}{path},'--codex-home',$home,'--capability-file',$cap_path,'--model',$model,'--request',$requestfile,'--raw-output',$rawfile,'--timeout-seconds',$seconds,'--role','evaluator');exec map{utf8::is_utf8($_)?encode('UTF-8',$_):$_}@args;exit 3}
   waitpid($child,0);my $exit=$?;my $raw;if(-f $rawfile&&-s $rawfile<=4194304){$raw=readbytes($rawfile,4194304);$attempt->{raw_sha256}=sha256_hex($raw);$attempt->{raw_jsonl}=eval{decode('UTF-8',$raw,FB_CROAK|LEAVE_SRC)}}
   if($exit!=0){if(($exit>>8)==1||($exit&127)){$unknown=1;$attempt->{status}='unknown-outcome'}else{$infra=1}}
   else{
    my $outer=eval{$j->decode(readbytes($out,4194304))};
    my $valid=obj($outer)&&same($outer->{schema_version},2)&&($outer->{provider}//'') eq 'codex'&&($outer->{status}//'') eq 'complete'&&str($outer->{response_text})&&defined($raw)&&($outer->{raw_sha256}//'') eq $attempt->{raw_sha256}&&obj($outer->{model})&&same($outer->{model},{requested=>$model,resolved=>undef,identity=>'operator-supplied-unverified'})&&!defined($outer->{cost_usd})&&same($outer->{tool_calls_observed},0)&&obj($outer->{usage});
    if($valid){my $parsed=child_json(4194304,'bash',"$framework/hooks/dream-codex",'--parse-only',$rawfile,'--model',$model);$valid=same($parsed,$outer)}
    if($valid){$attempt->{raw_response}=$outer;$attempt->{response_sha256}=digest($outer);$attempt->{usage}=$outer->{usage};save("$dir/response-$index.json",$outer);my $answer=eval{$j->decode(encode('UTF-8',$outer->{response_text}))};my $pass=obj($answer)&&join(',',sort keys %$answer) eq 'decision'&&same($answer->{decision},$case->{oracle}{decision});$attempt->{status}=$pass?'success':'failure';$attempt->{recurring_error}=$pass?JSON::PP::false:JSON::PP::true}else{$infra=1}
   }
  }
  $state->{state}=$attempt->{status};$state->{response_sha256}=$attempt->{response_sha256};$state->{raw_sha256}=$attempt->{raw_sha256};save($runpath,$run);push @attempts,$attempt;++$index;
 }}
 push @results,{id=>$case->{id},mandatory=>JSON::PP::true,prompt_sha256=>sha256_hex(encode('UTF-8',$case->{prompt})),oracle_sha256=>digest($case->{oracle}),attempts=>\@attempts};
}
my $after=project_snapshot($dir);my $effects=$before ne $after;
$infra=1 if sha256_hex(readbytes($probe->{cli}{path},536870912)) ne $probe->{cli}{sha256}||sha256_hex(readbytes($cap_path,65536)) ne $probe->{capability_sha256};
my($bs,$cs,$be,$ce,$regressions,$mandatory)=(0,0,0,0,0,1);
for my $c(@results){for my $rep(1..3){my($b,$a)=grep{$_->{repetition}==$rep}@{$c->{attempts}};$bs++ if $b->{status} eq 'success';$cs++ if $a->{status} eq 'success';$be++ if $b->{status} eq 'failure';$ce++ if $a->{status} eq 'failure';$regressions++ if $b->{status} eq 'success'&&$a->{status} eq 'failure';$mandatory=0 unless $a->{status} eq 'success'}}
my $status=$unknown?'unknown-outcome':$infra||$effects?'infra':'complete';
my $report={schema_version=>2,kind=>'dream-evaluation',provider=>'codex',evidence_mode=>'experimental-model-comparison',status=>$status,promotion_status=>'experimental-only',publication=>'unsupported',proposal=>{map{$_=>$proposal->{$_}}qw(id run_id base_revision target before_sha256 after_sha256)},manifest=>$manifest,provenance=>{generation_run_sha256=>digest($grun),corpus_sha256=>sha256_hex($corpus_raw),generation_root_ids=>[sort keys %roots],holdout_root_ids=>\@holdout,holdout_source=>'repository-static',verified=>JSON::PP::false},proof=>{generation_run=>$grun,corpus_raw=>decode('UTF-8',$corpus_raw,FB_CROAK|LEAVE_SRC),proposals=>$proposals,fixtures=>$dataset,plugin_manifest=>$package,capability_raw=>decode('UTF-8',$cap_raw,FB_CROAK|LEAVE_SRC)},cases=>\@results,summary=>{baseline_success=>$bs,candidate_success=>$cs,baseline_recurring_errors=>$be,candidate_recurring_errors=>$ce,mandatory_pass=>$mandatory?JSON::PP::true:JSON::PP::false,regressions=>$regressions,dispatches=>$dispatches,task_cost_usd=>undef,dream_cost_usd=>undef,total_cost_usd=>undef,accepted=>undef,rejected=>undef,reverted=>undef,count_provenance=>'not-observed',quality_claim=>'experimental-no-quality-claim'},side_effects=>{detected=>$effects?JSON::PP::true:JSON::PP::false,snapshot_sha256=>$before,after_sha256=>$after}};
$report->{proposal}{patch_sha256}=sha256_hex(encode('UTF-8',$proposal->{diff}));$report->{id}=digest($report);length($j->encode($report))<=16777216 or fail(3,'report_too_large');save("$dir/report.json",$report);$run->{status}=$status;$run->{report_sha256}=digest($report);save($runpath,$run);
emit({schema_version=>2,provider=>'codex',id=>$report->{id},status=>$status,promotion_status=>'experimental-only',publication=>'unsupported',report_file=>"$dir/report.json",replay=>JSON::PP::false},$status eq 'complete'?0:1);
PERL
