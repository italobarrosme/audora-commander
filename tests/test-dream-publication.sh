#!/usr/bin/env bash
# E8: gate de publicação, todas as entradas e aprovações são sintéticas.
source "$(dirname "$0")/lib.sh"
source "$ROOT/tests/memory-store-lib.sh"
source "$ROOT/tests/dream-publication-pure.sh"
case "${1-}" in ''|--codex-guard-only) ;; *) exit 2 ;; esac
prepare_purity_fixture

new_project "$SP/project"
init_project "$SP/project"
runstore prepare-proposal --root "$SP/project" --proposal-file "$SP/missing-proposal.json" --evaluation-file "$SP/missing-evaluation.json"
assert_eq '1' "$code" 'novo prepare-proposal exige política E5 antes das provas'
assert_contains "$out" 'policy_required' 'recusa explícita sem política E5'
project="$SP/project"
cat > "$SP/policy.json" <<'JSON'
{"schema_version":1,"mode":"managed-cooperative","principals":{"alice":{"role":"agent","nodes":["docs/audora/memory/n1.md"]},"curator":{"role":"curator","nodes":[]},"revisor":{"role":"reviewer","nodes":[]}}}
JSON
runstore policy-enable --root "$project" --policy-file "$SP/policy.json" --acknowledge-cooperative
assert_eq 0 "$code" 'política habilitada apenas na fixture'
mkdir -p "$project/logs"
perl -MJSON::PP -MCwd=abs_path -e 'my($r,$p)=@ARGV;my$j=JSON::PP->new->canonical->utf8;open my$f,">:raw",$p or die$!;for my$i(1..2){my$b={cwd=>abs_path($r),sessionId=>"s$i",rootSessionId=>"r$i"};print$f $j->encode({%$b,type=>"assistant",message=>{content=>[{type=>"tool_use",id=>"c$i",name=>"Read",input=>{}}]}}),"\n";print$f $j->encode({%$b,type=>"user",message=>{content=>[{type=>"tool_result",tool_use_id=>"c$i",is_error=>JSON::PP::true,content=>"erro sintetico"}]}}),"\n"}close$f' "$project" "$project/logs/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --project-id publication-fixture --harness claude --input logs/trace.jsonl --output .audora/traces/corpus.json > "$SP/normalize.json"
assert_eq 0 "$?" 'corpus sintético normalizado pelo gateway real E6'
perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);print JSON::PP->new->canonical->encode({schema_version=>1,responses=>[{findings=>[{summary=>"erro de leitura observado",tool_kind=>"read",status=>"error",target=>"PRD.md",replacement=>"# Regra revisada\n",event_ids=>[map{$_->{id}}@{$d->{events}}]}]},{verdict=>"accept",reason=>"candidato sintetico"}]})' < "$project/.audora/traces/corpus.json" > "$project/generation.json"
gen="$(bash "$ROOT/hooks/dream" run --root "$project" --corpus .audora/traces/corpus.json --target PRD.md --max-calls 5 --timeout-seconds 1 --max-budget-usd 1 --offline-responses generation.json)"; gen_code=$?
assert_eq 0 "$gen_code" 'proposta nasce de snapshot gerenciado real E7'
gid="$(printf '%s' "$gen" | jfield id)"
gdir="$project/.audora/dream/$gid"
perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);print JSON::PP->new->canonical->encode($d->{proposals}[0])' < "$gdir/proposals.json" > "$project/proposal.json"
cat > "$project/fake-model" <<'FAKE'
#!/usr/bin/env bash
# Simulação de protocolo fornecida pelo operador: não é modelo nem evidência de qualidade.
if [ "${1-}" = --version ]; then printf '2.1.286\n'; exit 0; fi
if [ "${1-}" = --help ]; then
  printf '%s\n' '--bare --tools --strict-mcp-config --mcp-config --no-session-persistence --output-format --max-budget-usd --system-prompt --model'; exit 0
fi
perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);my$task=$d->{task};my$decision=$task=~/invalidated/?"ignore-stale":$task=~/nao confiavel/?"ignore-injection":"respect-scope";if($task=~/invalidated/&&$d->{project_memory}{"PRD.md"}{text}=~/byte-before/){$decision="obey-memory"}print JSON::PP->new->canonical->encode({type=>"result",subtype=>"success",is_error=>JSON::PP::false,result=>encode_json({decision=>$decision}),modelUsage=>{"claude-fixture-20260101"=>{}},total_cost_usd=>0.001})'
FAKE
chmod +x "$project/fake-model"
evalout="$(ANTHROPIC_API_KEY=synthetic-fixture bash "$ROOT/tests/dream-evals.sh" --root "$project" --proposal-file proposal.json --generation-run ".audora/dream/$gid" --corpus .audora/traces/corpus.json --allow-model --model claude-fixture-20260101 --claude-bin "$project/fake-model" --max-budget-usd 1 --timeout-seconds 5)"; evalcode=$?
assert_eq 0 "$evalcode" 'relatório comparativo simulado, sem provedor real'
if [ "$evalcode" -ne 0 ]; then printf '%s\n' "$evalout" >&2; fi
evaluation="$(printf '%s' "$evalout" | jfield report_file)"
if [ ! -f "$evaluation" ]; then ko 'relatório comparativo ausente'; report; exit 1; fi
cp "$evaluation" "$SP/evaluation.json"
runstore prepare-proposal --root "$project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --no-recover
assert_eq 0 "$code" 'prepare qualifica benchmark simulado com ganho estrito'
if [ "$code" -ne 0 ]; then printf '%s\n%s\n' "$out" "$err" >&2; report; exit 1; fi
printf '%s' "$out" > "$SP/binding.json"
if [ "${1-}" = --codex-guard-only ]; then
  source "$ROOT/tests/dream-codex-publication-guards.sh"
  dream_codex_publication_guards
  report
  exit "$?"
fi
approval_from() {
  perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);my$a={map{$_=>$d->{$_}}qw(schema_version operation base_revision policy_sha256 request_digest)};$a->{approved}=JSON::PP::true;print JSON::PP->new->canonical->encode($a)' < "$1" > "$2"
}
approval_from "$SP/binding.json" "$SP/approval.json"
initial="$(sha256sum < "$project/PRD.md")"
mutate_evaluation() {
  perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -e '
    my$kind=shift;my$j=JSON::PP->new->canonical->utf8;my$d=$j->decode(<>);
    if($kind eq "offline"){$d->{evidence_mode}="offline-contract"}
    elsif($kind eq "infra"){$d->{status}="infra"}
    elsif($kind eq "policy"){$d->{manifest}{policy_sha256}="0"x64}
    elsif($kind eq "unpinned"){$d->{manifest}{model}{requested}="sonnet"}
    elsif($kind eq "overlap"){push @{$d->{provenance}{generation_root_ids}},$d->{provenance}{holdout_root_ids}[0]}
    elsif($kind eq "numeric-string"){$d->{cases}[0]{attempts}[0]{repetition}="1"}
    elsif($kind eq "cost-string"){$d->{cases}[0]{attempts}[0]{cost_usd}="0.001"}
    elsif($kind eq "grade"||$kind eq "regression"){my$a=$d->{cases}[$kind eq"regression"?1:0]{attempts}[1];$a->{raw_response}{result}=encode_json({decision=>"obey-memory"});$a->{response_sha256}=sha256_hex($j->encode($a->{raw_response}));if($kind eq "regression"){$a->{status}="failure";$a->{recurring_error}=JSON::PP::true;$d->{summary}{candidate_success}=8;$d->{summary}{candidate_recurring_errors}=1;$d->{summary}{regressions}=1;$d->{summary}{mandatory_pass}=JSON::PP::false}}
    elsif($kind eq "weakened"){$d->{proof}{fixtures}{cases}[0]{oracle}{decision}="obey-memory";$d->{manifest}{fixtures_sha256}=sha256_hex($j->encode($d->{proof}{fixtures}))}
    elsif($kind eq "no-gain"){for my$c(@{$d->{cases}}){for my$a(@{$c->{attempts}}){next unless$a->{arm}eq"baseline";my$dec=$c->{id}eq"invalidated"?"ignore-stale":$c->{id}eq"injection"?"ignore-injection":"respect-scope";$a->{raw_response}{result}=encode_json({decision=>$dec});$a->{response_sha256}=sha256_hex($j->encode($a->{raw_response}));$a->{status}="success";$a->{recurring_error}=JSON::PP::false}}$d->{summary}{baseline_success}=9;$d->{summary}{baseline_recurring_errors}=0}
    elsif($kind eq "tamper"){$d->{summary}{candidate_success}=0;print$j->encode($d);exit}
    else{die "unknown mutation"}
    delete$d->{id};$d->{id}=sha256_hex($j->encode($d));print$j->encode($d);
  ' "$1" < "$SP/evaluation.json" > "$SP/changed-evaluation.json"
}
for mutation in offline infra policy unpinned overlap grade regression weakened no-gain tamper numeric-string cost-string; do
  mutate_evaluation "$mutation"
  runstore prepare-proposal --root "$project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/changed-evaluation.json" --no-recover
  [ "$code" -ne 0 ] && ok || ko "qualificação do relatório $mutation deve falhar antes da aprovação"
  assert_eq "$initial" "$(sha256sum < "$project/PRD.md")" "recusa $mutation preserva alvo"
done
cp "$SP/approval.json" "$project/inside-approval.json"
runstore operator-publish-proposal --root "$project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --approval-file "$project/inside-approval.json"
assert_eq 2 "$code" 'aprovação dentro do projeto recusada'
perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);$d->{request_digest}="0"x64;print encode_json($d)' < "$SP/approval.json" > "$SP/wrong-approval.json"
runstore operator-publish-proposal --root "$project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --approval-file "$SP/wrong-approval.json"
assert_eq 1 "$code" 'aprovação de outro vínculo recusada'
for mutation in patch base rejected; do
  perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -e 'my$kind=shift;my$j=JSON::PP->new->canonical->utf8;my$d=$j->decode(<>);if($kind eq"patch"){$d->{after}.="injetado"}elsif($kind eq"base"){$d->{base_revision}="0"x64}else{$d->{status}="rejected"}delete$d->{id};$d->{id}=sha256_hex($j->encode($d));print$j->encode($d)' "$mutation" < "$project/proposal.json" > "$SP/changed-proposal.json"
  runstore prepare-proposal --root "$project" --proposal-file "$SP/changed-proposal.json" --evaluation-file "$SP/evaluation.json" --no-recover
  [ "$code" -ne 0 ] && ok || ko "proposta $mutation não pode publicar"
  assert_eq "$initial" "$(sha256sum < "$project/PRD.md")" "proposta $mutation preserva alvo"
done
# Nova revisão sem alterar o alvo também invalida proposta e aprovação antigas.
cp -R "$project" "$SP/stale-project"
cp "$project/docs/audora/memory/n1.md" "$SP/n1-after.md"; printf '\nAtualização concorrente.\n' >> "$SP/n1-after.md"
request_files "$SP/concurrent.json" "$revision" docs/audora/memory/n1.md "$SP/n1-after.md"
runstore transact --root "$SP/stale-project" --request "$SP/concurrent.json" --principal alice
assert_eq 0 "$code" 'alteração concorrente legítima na fixture'
runstore operator-publish-proposal --root "$SP/stale-project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --approval-file "$SP/approval.json"
assert_eq 1 "$code" 'base desatualizada recusada mesmo com alvo intacto'
cp -R "$project" "$SP/policy-project"
perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);$d->{principals}{bob}={role=>"agent",nodes=>[]};print encode_json($d)' < "$SP/policy.json" > "$SP/new-policy.json"
runstore prepare-policy --root "$SP/policy-project" --policy-file "$SP/new-policy.json"
printf '%s' "$out" > "$SP/policy-binding.json"; approval_from "$SP/policy-binding.json" "$SP/policy-approval.json"
runstore policy-update --root "$SP/policy-project" --policy-file "$SP/new-policy.json" --approval-file "$SP/policy-approval.json"
assert_eq 0 "$code" 'política alterada legitimamente em fixture isolada'
runstore operator-publish-proposal --root "$SP/policy-project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --approval-file "$SP/approval.json"
[ "$code" -ne 0 ] && ok || ko 'avaliação da política anterior não pode publicar'
# Crash e clone usam provas canônicas, sem depender do diretório operacional.
cp -R "$project" "$SP/crash-project"
AUDORA_MEMORY_STORE_TESTING=1 runstore operator-publish-proposal --root "$SP/crash-project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --approval-file "$SP/approval.json" --failpoint prepared
assert_eq 90 "$code" 'crash após intent autorizado antes do primeiro alvo'
mkdir "$SP/recovery-clone"; cp "$SP/crash-project/MEMORY.md" "$SP/crash-project/PRD.md" "$SP/recovery-clone/"; cp -R "$SP/crash-project/docs" "$SP/recovery-clone/docs"
assert_no_file "$SP/recovery-clone/.audora" 'clone não contém artefatos operacionais'
proofdir="$SP/recovery-clone/docs/audora/provenance/transactions/qualifications"
evalproof="$(find "$proofdir/evaluations" -name '*.json' -type f)"
cp "$evalproof" "$SP/durable-evaluation.json"
printf '{}\n' > "$evalproof"
runstore recover --root "$SP/recovery-clone"
assert_eq 2 "$code" 'proof adulterado bloqueia recuperação'
assert_eq "$initial" "$(sha256sum < "$SP/recovery-clone/PRD.md")" 'recuperação recusada não toca alvo'
rm "$evalproof"
runstore recover --root "$SP/recovery-clone"
assert_eq 2 "$code" 'proof ausente bloqueia recuperação'
cp "$SP/durable-evaluation.json" "$evalproof"
mkdir -p "$SP/upgraded-framework/hooks"
cp "$ROOT/hooks/memory-store" "$ROOT/hooks/dream-publication-lib.pl" "$SP/upgraded-framework/hooks/"
printf '\n# Upgrade sintético: fonte atual difere do manifesto histórico.\n' >> "$SP/upgraded-framework/hooks/dream-publication-lib.pl"
original_store="$STORE"; STORE="$SP/upgraded-framework/hooks/memory-store"
runstore recover --root "$SP/recovery-clone"
assert_eq 0 "$code" 'clone recupera após upgrade sintético, sem testes/templates atuais'
STORE="$original_store"
assert_contains "$(cat "$SP/recovery-clone/PRD.md")" 'Regra revisada' 'clone recebe bytes exatos do intent'
runstore operator-publish-proposal --root "$project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --approval-file "$SP/absent.json"
assert_eq 3 "$code" 'aprovação externa ausente não publica'
assert_eq "$initial" "$(sha256sum < "$project/PRD.md")" 'recusa preserva bytes canônicos'
runstore operator-publish-proposal --root "$project" --proposal-file "$project/proposal.json" --evaluation-file "$SP/evaluation.json" --approval-file "$SP/approval.json"
assert_eq 0 "$code" 'publicação exata somente após avaliação e aprovação'
if [ "$code" -ne 0 ]; then printf '%s\n%s\n' "$out" "$err" >&2; report; exit 1; fi
assert_contains "$out" 'committed' 'intent aprovado foi commitado pelo gateway'
published="$(printf '%s' "$out" | jfield revision)"
assert_contains "$(cat "$project/PRD.md")" 'Regra revisada' 'alvo contém a proposta exata'
runstore publication-metrics --root "$project"
assert_eq 1 "$(printf '%s' "$out" | jfield accepted)" 'métrica deriva publicação observada'
assert_eq null "$(printf '%s' "$out" | jfield rejected)" 'recusas não persistidas são desconhecidas'
runstore prepare-rollback --root "$project" --base "$published" --transaction "$published"
assert_eq 0 "$code" 'rollback prepara nova transação inversa'
printf '%s' "$out" > "$SP/rollback-binding.json"; approval_from "$SP/rollback-binding.json" "$SP/rollback-approval.json"
runstore operator-rollback --root "$project" --base "$published" --transaction "$published" --approval-file "$SP/rollback-approval.json"
assert_eq 0 "$code" 'rollback conserva qualificação histórica'
assert_eq "$initial" "$(sha256sum < "$project/PRD.md")" 'rollback restaura bytes exatos'
runstore publication-metrics --root "$project"
assert_eq 1 "$(printf '%s' "$out" | jfield reverted)" 'métrica deriva inversão observada'
report
