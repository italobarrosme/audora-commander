#!/usr/bin/env bash
# preflight-dreaming-operacao — comparação pura com corpus sintético do E6.
source "$(dirname "$0")/lib.sh"
DREAM_SOURCE="$ROOT/hooks/dream"
SCHEMA="$ROOT/templates/dream-lifecycle-plan-schema.json"
project="$SP/projeto raíz Ω"; mkdir -p "$project"
printf 'CANARY-MEMORY-NOT-INPUT\377\r\n' > "$project/MEMORY.md"
printf 'CANARY-PRD\n' > "$project/PRD.md"
printf 'CANARY-CHANGELOG\n' > "$project/CHANGELOG.md"
# O produto testado é uma cópia byte-idêntica; helpers proibidos são canários.
mkdir -p "$SP/framework/hooks" "$project/docs/audora/provenance/transactions"
cp "$DREAM_SOURCE" "$SP/framework/hooks/dream"
DREAM="$SP/framework/hooks/dream"
export AUDORA_LIFECYCLE_CANARY="$SP/helpers-called"
for helper in dream-executor dream-codex memory-store doctor trace-normalize; do
  cat > "$SP/framework/hooks/$helper" <<'CANARY'
#!/usr/bin/env bash
printf '%s\n' "${0##*/}" >> "$AUDORA_LIFECYCLE_CANARY"
exit 91
CANARY
done
printf 'INVALID-STORE-MUST-NOT-BE-READ\n' > "$project/docs/audora/provenance/transactions/store.json"
perl -MJSON::PP -MCwd=abs_path -MEncode=decode -e '
  my($root,$file)=@ARGV;my$j=JSON::PP->new->canonical->utf8;
  open my$f,">:raw",$file or die$!;
  for my$n(1..2){print$f $j->encode({cwd=>decode("UTF-8",abs_path($root)),sessionId=>"session-$n",rootSessionId=>"root-$n",type=>"assistant",message=>{content=>[{type=>"tool_use",id=>"call-$n",name=>"Read",input=>{file_path=>"PRIVATE-FIXTURE-INPUT"}}]}}),"\n"}
  close$f or die$!;
' "$project" "$project/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --harness claude --project-id lifecycle-fixture --input trace.jsonl --output .audora/traces/base.json > "$SP/normalize.json" 2> "$SP/normalize.err"
normalize_code=$?
assert_eq 0 "$normalize_code" 'preflight-dreaming-operacao/1 corpus do normalizador real'
if [ "$normalize_code" -ne 0 ]; then cat "$SP/normalize.json" "$SP/normalize.err" >&2;report;exit 1;fi
assert_file "$project/.audora/traces/base.json" 'preflight-dreaming-operacao/1 corpus sintético disponível'
assert_file "$SCHEMA" 'preflight-dreaming-operacao/6 schema próprio disponível'
out="$(bash "$DREAM" incremental-plan --root "$project" --corpus .audora/traces/base.json 2> "$SP/err")";code=$?
assert_eq 0 "$code" 'preflight-dreaming-operacao/1 incremental-plan aceita corpus válido sem modelo'
if [ "$code" -ne 0 ]; then printf 'diagnóstico incremental-plan: %s\n' "$out" >&2;report;exit 1;fi
cat > "$SP/lifecycle-fixture.pl" <<'PERL'
use strict;use warnings;use JSON::PP;use Digest::SHA qw(sha256_hex);use File::Find;
my$j=JSON::PP->new->canonical->utf8;
sub raw{open my$f,'<:raw',$_[0]or die$!;local$/;return<$f>}
sub doc{$j->decode(raw($_[0]))}
sub copy{$j->decode($j->encode($_[0]))}
sub eqj{$j->encode($_[0])eq$j->encode($_[1])}
sub digest{sha256_hex($j->encode($_[0]))}
sub keys_are{my($d,@k)=@_;ref($d)eq'HASH'&&join(',',sort keys%$d)eq join(',',sort@k)}
sub eligible{my($e,$a)=@_;!$a->{$e->{id}}&&$e->{session_id}ne'unknown'&&$e->{root_session_id}ne'unknown'}
sub inventory{my($c)=@_;my%a=map{$_->{event_id}=>1}@{$c->{anomalies}};my%s=map{$_->{source_id}=>$_->{sha256}}@{$c->{manifest}{sources}};return[map{my$e=$_;my%v=%$e;delete$v{evidence};$v{anomalous}=$a{$e->{id}}?JSON::PP::true:JSON::PP::false;my%seen;my@refs=sort{$a->{source_id}cmp$b->{source_id}||$a->{line}<=>$b->{line}||$a->{source_sha256}cmp$b->{source_sha256}}grep{!$seen{$j->encode($_)}++}map{{%$_,source_sha256=>$s{$_->{source_id}}}}@{$e->{evidence}};{id=>$e->{id},semantic_sha256=>digest(\%v),evidence_sha256=>digest(\@refs),eligible=>eligible($e,\%a)?JSON::PP::true:JSON::PP::false}}sort{$a->{id}cmp$b->{id}}@{$c->{events}}]}
my$command=shift@ARGV;
if($command eq'mutate'){
 my($source,$dest,$kind)=@ARGV;my$c=doc($source);my$e=$c->{events}[0];my$h=sub{sha256_hex($_[0])};
 if($kind eq'reorder'){@{$c->{events}}=reverse@{$c->{events}};@{$c->{manifest}{sources}}=reverse@{$c->{manifest}{sources}};for(@{$c->{events}}){@{$_->{evidence}}=reverse@{$_->{evidence}}}}
 elsif($kind eq'source-sha'){$c->{manifest}{sources}[0]{sha256}=$h->('changed-source-bytes')}
 elsif($kind eq'duplicate-evidence'){push@{$e->{evidence}},copy($e->{evidence}[0])}
 elsif($kind eq'extra-source'||$kind eq'extra-evidence'){my$s=copy($c->{manifest}{sources}[0]);$s->{source_id}=$h->('extra-source');push@{$c->{manifest}{sources}},$s;push@{$e->{evidence}},{source_id=>$s->{source_id},line=>1}if$kind eq'extra-evidence'}
 elsif($kind eq'added'||$kind eq'added-excluded'){my$n=copy($e);$n->{id}=$h->('new-event');$n->{tool_call_id}=$h->('new-call');$n->{root_session_id}='unknown'if$kind eq'added-excluded';push@{$c->{events}},$n}
 elsif($kind eq'removed'){shift@{$c->{events}}}
 elsif($kind eq'result'){$e->{result_sha256}=$h->('new-result')}
 elsif($kind eq'status'){$e->{status}='success'}
 elsif($kind eq'payload'){$e->{payload_sha256}=$h->('new-payload')}
 elsif($kind eq'root'){$e->{root_session_id}=$h->('new-root')}
 elsif($kind eq'session'){$e->{session_id}=$h->('new-session')}
 elsif($kind eq'lost-root'){$e->{root_session_id}='unknown'}
 elsif($kind eq'lost-session'){$e->{session_id}='unknown'}
 elsif($kind eq'no-eligible'){$_->{root_session_id}='unknown'for@{$c->{events}}}
 elsif($kind eq'anomaly'){push@{$c->{anomalies}},{code=>'payload_conflict',event_id=>$e->{id},%{$e->{evidence}[0]}}}
 elsif($kind eq'project'){$c->{manifest}{project_id}=$h->('other-project');$_->{project_id}=$c->{manifest}{project_id}for@{$c->{events}}}
 elsif($kind eq'harness'){$c->{manifest}{harness}='codex';$_->{harness}='codex'for@{$c->{events}}}
 elsif($kind=~/\A(?:many81|many2000|many2001|old80|old80-new)\z/){my$n=$kind eq'old80'?80:$kind eq'many2000'?2000:$kind eq'many2001'?2001:81;my@events;for my$i(1..$n){my$v=copy($e);$v->{id}=$kind eq'old80-new'&&$i==81?'f'x64:sprintf('%064x',$i);$v->{tool_call_id}=$h->("call-$i");push@events,$v}$c->{events}=\@events}
 elsif($kind eq'invalid-root'){$c->{manifest}{project_root_id}='0'x64}
 elsif($kind eq'invalid-event-project'){$e->{project_id}='0'x64}
 elsif($kind eq'invalid-source'){$e->{evidence}[0]{source_id}='0'x64}
 elsif($kind eq'invalid-line'){$e->{evidence}[0]{line}=999999}
 elsif($kind eq'invalid-duplicate'){push@{$c->{events}},copy($e)}
 elsif($kind eq'invalid-coverage'){$c->{manifest}{coverage}{complete}=JSON::PP::true}
 elsif($kind eq'invalid-version'){$c->{schema_version}='1'}
 else{die'unknown fixture'}
 my$m=$c->{manifest};my%roots=map{$_->{root_session_id}=>1}grep{$_->{root_session_id}ne'unknown'}@{$c->{events}};
 $m->{counts}{tool_calls}=scalar@{$c->{events}};$m->{counts}{known_root_sessions}=scalar keys%roots;$m->{counts}{anomalies}=scalar@{$c->{anomalies}};
 my($lines,$unknown,$tails)=(0,0,0);for(@{$m->{sources}}){$lines+=$_->{lines};$unknown+=$_->{unknown_lines};$tails+=$_->{deferred_tail}}$m->{coverage}{source_count}=scalar@{$m->{sources}};$m->{coverage}{lines}=$lines;$m->{coverage}{unknown_lines}=$unknown;$m->{coverage}{deferred_tails}=$tails;
 open my$f,'>:raw',$dest or die$!;print $f $j->encode($c),"\n";close$f or die$!;exit;
}
if($command eq'snapshot'){my$r=shift;my@rows;find({no_chdir=>1,wanted=>sub{my$p=$File::Find::name;return if$p eq$r;my$t=-l$p?'l':-d$p?'d':'f';push@rows,substr($p,length$r)."\0$t\0".($t eq'f'?sha256_hex(raw($p)):'')}},$r);print sha256_hex(join"\n",sort@rows);exit}
if($command eq'counts'){my$d=doc(shift);print join':',map{$d->{comparison}{counts}{$_}}qw(current_events previous_events added changed removed evidence_changed unchanged current_eligible new_eligible unchanged_eligible excluded_current);exit}
if($command eq'field'){my$d=doc(shift);for(@ARGV){$d=ref($d)eq'ARRAY'?$d->[$_]:$d->{$_}}print ref($d)?$j->encode($d):defined($d)?$d:'null';exit}
if($command eq'check'){
 my($file,$current,$previous,$comparator,$schema_file)=@ARGV;my$d=doc($file);my$c=doc($current);my$p=length($previous)?doc($previous):undef;my@bad;my$ok=sub{push@bad,$_[0]unless$_[1]};
 $ok->('top-keys',keys_are($d,qw(schema_version kind id status comparison_only execution_authorized checkpoint_advanced executor_calls model_calls publication scheduler binding source_ids inventory comparison window reconciliation_required blockers)));
 my%noid=%$d;delete$noid{id};$ok->('id',($d->{id}//'')eq digest(\%noid));
 $ok->('fixed-flags',eqj([map{$d->{$_}}qw(schema_version kind comparison_only execution_authorized checkpoint_advanced executor_calls model_calls publication scheduler)],[1,'dream-lifecycle-plan',JSON::PP::true,JSON::PP::false,JSON::PP::false,0,0,'unsupported','not-configured']));
 $ok->('binding',eqj($d->{binding},{root_sha256=>$c->{manifest}{project_root_id},project_id=>$c->{manifest}{project_id},harness=>$c->{manifest}{harness},corpus_sha256=>sha256_hex(raw($current)),previous_corpus_sha256=>defined($p)?sha256_hex(raw($previous)):undef,comparator_sha256=>sha256_hex(raw($comparator))}));
 $ok->('source-ids',eqj($d->{source_ids},[sort map{$_->{source_id}}@{$c->{manifest}{sources}}]));$ok->('inventory',eqj($d->{inventory},inventory($c)));
 my$x=$d->{comparison};$ok->('comparison-keys',keys_are($x,qw(baseline processing_evidence counts added changed removed evidence_changed unchanged lost_eligibility removed_source_ids)));
 $ok->('baseline',($x->{baseline}//'')eq(defined($p)?'provided':'absent'));$ok->('not-processed',($x->{processing_evidence}//'')eq'not-demonstrated');
 $ok->('count-keys',keys_are($x->{counts},qw(current_events previous_events added changed removed evidence_changed unchanged current_eligible new_eligible unchanged_eligible excluded_current)));
 for my$k(qw(added changed removed evidence_changed unchanged lost_eligibility removed_source_ids)){my$a=$x->{$k};my%seen;$ok->("sorted-$k",ref($a)eq'ARRAY'&&eqj($a,[sort@$a])&&!grep{!defined($_)||ref($_)||!/\A[0-9a-f]{64}\z/||$seen{$_}++}@$a)}
 my@partition=sort map{@{$x->{$_}}}qw(added changed evidence_changed unchanged);$ok->('disjoint-current',eqj(\@partition,[sort map{$_->{id}}@{$c->{events}}]));
 my%inv=map{$_->{id}=>$_}@{$d->{inventory}};my@pending=sort grep{$inv{$_}{eligible}}(@{$x->{added}},@{$x->{changed}});my$n=@pending;splice@pending,80if@pending>80;
 $ok->('window',eqj($d->{window},{max_events=>80,event_ids=>\@pending,selected_events=>scalar@pending,deferred_events=>$n-@pending}));
 my$r=@{$x->{removed}}||@{$x->{lost_eligibility}}||@{$x->{removed_source_ids}}?JSON::PP::true:JSON::PP::false;
 $ok->('reconciliation',eqj($d->{reconciliation_required},$r));$ok->('status',($d->{status}//'')eq($r||$n?'blocked':'no-new-events'));
 my%codes;for(@{$d->{blockers}}){$ok->('blocker-shape',keys_are($_,qw(code message))&&length($_->{code}//'')&&length($_->{message}//''));$codes{$_->{code}}++}$ok->('permanent-blockers',$codes{pilot_acceptance_required}&&$codes{execution_unsupported});
 my$s=doc($schema_file);my$valid; $valid=sub{my($t,$v)=@_;if($t->{'$ref'}){my$ref=$t->{'$ref'};return 0unless$ref=~s!\A\#/!!;my$q=$s;for(split'/', $ref){$q=$q->{$_}}return$valid->($q,$v)}return 0if exists($t->{const})&&!eqj($t->{const},$v);return 0if$t->{enum}&&!grep{eqj($_,$v)}@{$t->{enum}};if($t->{type}){my$type=!defined($v)?'null':JSON::PP::is_bool($v)?'boolean':ref($v)eq'HASH'?'object':ref($v)eq'ARRAY'?'array':$j->encode($v)=~/\A"/?'string':$j->encode($v)=~/\A-?[0-9]+\z/?'integer':'number';my@types=ref($t->{type})eq'ARRAY'?@{$t->{type}}:($t->{type});return 0unless grep{$_ eq$type||$_ eq'number'&&$type eq'integer'}@types}if(ref($v)eq'HASH'){return 0if grep{!exists$v->{$_}}@{$t->{required}//[]};return 0if exists($t->{additionalProperties})&&!$t->{additionalProperties}&&grep{!exists($t->{properties}{$_})}keys%$v;for(keys%$v){return 0if exists($t->{properties}{$_})&&!$valid->($t->{properties}{$_},$v->{$_})}}elsif(ref($v)eq'ARRAY'){return 0if defined($t->{maxItems})&&@$v>$t->{maxItems}||defined($t->{minItems})&&@$v<$t->{minItems};if($t->{items}){return 0if grep{!$valid->($t->{items},$_)}@$v}if($t->{uniqueItems}){my%z;return 0if grep{$z{$j->encode($_)}++}@$v}}elsif(defined($v)&&!ref($v)){my$encoded=$j->encode($v);if($encoded=~/\A"/){return 0if defined($t->{pattern})&&$v!~/$t->{pattern}/;return 0if defined($t->{minLength})&&length($v)<$t->{minLength}||defined($t->{maxLength})&&length($v)>$t->{maxLength}}else{return 0if defined($t->{minimum})&&$v<$t->{minimum}||defined($t->{maximum})&&$v>$t->{maximum}}}return 1};
 $ok->('schema',$valid->($s,$d));print@bad?join(',',@bad):'ok';exit;
}
die'unknown helper command';
PERL
fixture() { perl "$SP/lifecycle-fixture.pl" mutate "$project/.audora/traces/base.json" "$project/.audora/traces/$1.json" "$1"; }
q() { perl "$SP/lifecycle-fixture.pl" field "$SP/plan.json" "$@"; }
snapshot() { perl "$SP/lifecycle-fixture.pl" snapshot "$project"; }
run_plan() {
  current="$1";previous="$2";shift 2
  before="$(snapshot)";local args=(incremental-plan --root "$project" --corpus "$current")
  if [ -n "$previous" ];then args+=(--previous-corpus "$previous");fi
  out="$(env -u ANTHROPIC_API_KEY -u OPENAI_API_KEY -u CODEX_HOME bash "$DREAM" "${args[@]}" "$@" 2> "$SP/err")";code=$?
  err="$(cat "$SP/err")";after="$(snapshot)";printf '%s\n' "$out" > "$SP/plan.json"
}
expect_ok() {
  local label="$1"
  assert_eq 0 "$code" "preflight-dreaming-operacao/1 $label ($out)"
  assert_empty "$err" "preflight-dreaming-operacao/1 $label sem warnings"
  assert_eq "$before" "$after" "preflight-dreaming-operacao/1 $label preserva arquivos/diretórios"
  assert_no_file "$SP/helpers-called" "preflight-dreaming-operacao/5 $label zero executor/probe/memória/ingestão"
  assert_no_file "$project/.audora/dream" "preflight-dreaming-operacao/5 $label não cria runs/checkpoint"
  if [ "$code" -ne 0 ];then return 1;fi
  local previous_path='';[ -z "$previous" ] || previous_path="$project/$previous"
  assert_eq ok "$(perl "$SP/lifecycle-fixture.pl" check "$SP/plan.json" "$project/$current" "$previous_path" "$DREAM" "$SCHEMA")" "preflight-dreaming-operacao/6 $label schema/id/flags/fingerprints/bindings"
}
counts() { assert_eq "$1" "$(perl "$SP/lifecycle-fixture.pl" counts "$SP/plan.json")" "preflight-dreaming-operacao/2 $2 contagens current:previous:added:changed:removed:evidence:unchanged:eligible:new:old:excluded"; }
expect_refusal() {
  assert_eq "$1" "$code" "preflight-dreaming-operacao/1 $2 recusado"
  assert_eq "$before" "$after" "preflight-dreaming-operacao/1 $2 preserva fixture"
  assert_no_file "$SP/helpers-called" "preflight-dreaming-operacao/5 $2 sem helpers"
  assert_no_file "$project/.audora/dream" "preflight-dreaming-operacao/5 $2 sem runs"
}
base=.audora/traces/base.json
run_plan "$base" '';expect_ok 'anterior ausente'
counts '2:0:2:0:0:0:0:2:2:0:0' 'anterior ausente'
assert_eq absent "$(q comparison baseline)" 'preflight-dreaming-operacao/2 anterior não é checkpoint implícito'
first="$out";run_plan "$base" '';assert_eq "$first" "$out" 'preflight-dreaming-operacao/6 bytes determinísticos em replay sem persistência'
run_plan "$base" "$base";expect_ok 'corpora iguais';counts '2:2:0:0:0:0:2:2:0:2:0' 'iguais'
assert_eq no-new-events "$(q status)" 'preflight-dreaming-operacao/5 iguais saem sem execução'
cp "$project/$base" "$project/.audora/traces/anterior com espaço Ω.json"
run_plan "$base" '.audora/traces/anterior com espaço Ω.json';expect_ok 'root e anterior Unicode/espaços';counts '2:2:0:0:0:0:2:2:0:2:0' 'argv Unicode/espaços'
for kind in reorder source-sha duplicate-evidence extra-source extra-evidence added added-excluded removed result status payload root session lost-root lost-session no-eligible anomaly project harness many81 many2000 many2001 old80 old80-new invalid-root invalid-event-project invalid-source invalid-line invalid-duplicate invalid-coverage invalid-version;do fixture "$kind";done
run_plan .audora/traces/reorder.json "$base";expect_ok 'reordenação';counts '2:2:0:0:0:0:2:2:0:2:0' 'reordenação'
run_plan .audora/traces/duplicate-evidence.json "$base";expect_ok 'evidência duplicada';counts '2:2:0:0:0:0:2:2:0:2:0' 'evidência normalizada'
for kind in source-sha extra-evidence;do
  run_plan ".audora/traces/$kind.json" "$base";expect_ok "$kind"
  if [ "$kind" = source-sha ];then counts '2:2:0:0:0:2:0:2:0:2:0' "$kind";else counts '2:2:0:0:0:1:1:2:0:2:0' "$kind";fi
  assert_eq no-new-events "$(q status)" "preflight-dreaming-operacao/4 $kind não vira novidade elegível"
done
# Uso novo real altera os bytes da fonte, mas não o significado das duas calls.
cp "$project/trace.jsonl" "$SP/original-trace"
perl -MJSON::PP -MCwd=abs_path -MEncode=decode -e 'my($r,$p)=@ARGV;open my$f,">>:raw",$p or die$!;print$f JSON::PP->new->canonical->utf8->encode({cwd=>decode("UTF-8",abs_path($r)),sessionId=>"session-usage",rootSessionId=>"root-usage",type=>"assistant",message=>{id=>"usage-only",content=>[],usage=>{input_tokens=>7,output_tokens=>2}}}),"\n";close$f' "$project" "$project/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --harness claude --project-id lifecycle-fixture --input trace.jsonl --output .audora/traces/usage.json > "$SP/usage-normalize.json" 2> "$SP/usage-normalize.err"
assert_eq 0 "$?" 'preflight-dreaming-operacao/4 corpus com uso novo pelo normalizador real'
cp "$SP/original-trace" "$project/trace.jsonl"
run_plan .audora/traces/usage.json "$base";expect_ok 'somente uso';counts '2:2:0:0:0:2:0:2:0:2:0' 'somente uso'
assert_eq no-new-events "$(q status)" 'preflight-dreaming-operacao/4 uso novo não induz reprocessamento'
for kind in result status payload root session;do run_plan ".audora/traces/$kind.json" "$base";expect_ok "mesmo ID $kind";counts '2:2:0:1:0:0:1:2:1:1:0' "mesmo ID $kind";done
for kind in lost-root lost-session anomaly;do
  run_plan ".audora/traces/$kind.json" "$base";expect_ok "$kind";counts '2:2:0:1:0:0:1:1:0:1:1' "$kind"
  assert_eq true "$(q reconciliation_required)" "preflight-dreaming-operacao/5 $kind exige reconciliação"
  assert_eq 1 "$(q comparison lost_eligibility | perl -MJSON::PP -0777 -ne 'print scalar@{decode_json($_)}')" "preflight-dreaming-operacao/3 $kind perda explícita"
done
run_plan "$base" .audora/traces/anomaly.json;expect_ok 'anomalia resolvida';counts '2:2:0:1:0:0:1:2:1:1:0' 'anomalia resolvida'
run_plan .audora/traces/added.json "$base";expect_ok 'evento novo';counts '3:2:1:0:0:0:2:3:1:2:0' 'evento novo'
run_plan .audora/traces/added-excluded.json "$base";expect_ok 'novo sem raiz';counts '3:2:1:0:0:0:2:2:0:2:1' 'novo sem raiz'
assert_eq no-new-events "$(q status)" 'preflight-dreaming-operacao/3 evento sem raiz não fabrica elegibilidade'
run_plan .audora/traces/no-eligible.json '';expect_ok 'zero elegíveis sem anterior';counts '2:0:2:0:0:0:0:0:0:0:2' 'zero elegíveis'
run_plan .audora/traces/removed.json "$base";expect_ok 'evento removido';counts '1:2:0:0:1:0:1:1:0:1:0' 'evento removido'
assert_eq blocked "$(q status)" 'preflight-dreaming-operacao/5 remoção não vira no-op silencioso'
run_plan "$base" .audora/traces/extra-source.json;expect_ok 'fonte removida';counts '2:2:0:0:0:0:2:2:0:2:0' 'fonte removida'
assert_eq 1 "$(q comparison removed_source_ids | perl -MJSON::PP -0777 -ne 'print scalar@{decode_json($_)}')" 'preflight-dreaming-operacao/5 retirada da fonte exige reconciliação'
run_plan .audora/traces/many81.json '';expect_ok '81 novos';counts '81:0:81:0:0:0:0:81:81:0:0' '81 novos'
assert_eq 80 "$(q window selected_events)" 'preflight-dreaming-operacao/4 seleciona no máximo80'
assert_eq 1 "$(q window deferred_events)" 'preflight-dreaming-operacao/4 saldo81 fica explícito'
run_plan .audora/traces/old80-new.json .audora/traces/old80.json;expect_ok 'delta depois dos80 antigos';counts '81:80:1:0:0:0:80:81:1:80:0' 'delta antes do corte'
assert_eq "$(printf 'f%.0s' {1..64})" "$(q window event_ids 0)" 'preflight-dreaming-operacao/4 ID novo após80 antigos não desaparece'
run_plan .audora/traces/many2000.json '';expect_ok 'limite2000';counts '2000:0:2000:0:0:0:0:2000:2000:0:0' 'limite2000'
assert_eq 1920 "$(q window deferred_events)" 'preflight-dreaming-operacao/4 todos2000 entram no delta antes da janela'
# As duas entradas percorrem o mesmo validador público E7, inclusive erros.
for kind in invalid-root invalid-event-project invalid-source invalid-line invalid-duplicate invalid-coverage invalid-version many2001;do
  bad=".audora/traces/$kind.json"
  reference="$(bash "$DREAM" run --root "$project" --corpus "$bad" --target MEMORY.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses absent.json 2> "$SP/reference.err")";reference_code=$?
  reference_error="$(printf '%s' "$reference" | perl -MJSON::PP -0777 -ne 'print decode_json($_)->{error}')"
  for side in current previous;do
    if [ "$side" = current ];then run_plan "$bad" '';else run_plan "$base" "$bad";fi
    expect_refusal 2 "$side $kind"
    assert_eq "$reference_code:$reference_error" "$code:$(q error)" "preflight-dreaming-operacao/1 $side $kind mesmo validador E7"
  done
done
for kind in project harness;do run_plan "$base" ".audora/traces/$kind.json";expect_refusal 2 "anterior $kind incompatível";assert_eq incompatible_previous_corpus "$(q error)" "preflight-dreaming-operacao/1 $kind diferente é explícito";done
for flag in --target --provider --previous-run --offline-responses --new-run --model --codex-home --max-calls;do run_plan "$base" '' "$flag" anything;expect_refusal 2 "flag $flag";done
for flag in --allow-model --acknowledge-unknown-cost;do run_plan "$base" '' "$flag";expect_refusal 2 "flag $flag";done
run_plan "$base" '' --corpus "$base";expect_refusal 2 'argumento duplicado'
run_plan .audora/traces/absent.json '';expect_refusal 3 'atual ausente'
run_plan "$base" .audora/traces/absent.json;expect_refusal 3 'anterior ausente'
cp "$project/$base" "$SP/outside.json"
run_plan "$SP/outside.json" '';expect_refusal 3 'atual fora da raiz'
run_plan "$base" "$SP/outside.json";expect_refusal 3 'anterior fora da raiz'
run_plan ../outside.json '';expect_refusal 3 'traversal atual'
run_plan "$base" ../outside.json;expect_refusal 3 'traversal anterior'
assert_no_file "$SP/helpers-called" 'preflight-dreaming-operacao/5 nenhuma chamada ao executor em toda a suíte'
assert_eq "$(sha256sum < "$DREAM_SOURCE")" "$(sha256sum < "$DREAM")" 'preflight-dreaming-operacao/7 cópia do produto permaneceu byte-idêntica'
report
