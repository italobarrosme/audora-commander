#!/usr/bin/env bash
# telemetria-local — somente corpus sintético; nunca lê logs pessoais.
source "$(dirname "$0")/lib.sh"
NORMALIZE="$ROOT/hooks/trace-normalize"
assert_file "$NORMALIZE" 'telemetria-local/1 normalizador existe'
if [ ! -f "$NORMALIZE" ]; then report; exit 1; fi
project="$SP/projeto raíz"; external="$SP/externo"; mkdir -p "$project/logs" "$external"
corpus="$project/.audora/traces/corpus.json"
jqkey() { perl -MJSON::PP -0777 -e 'my $d=decode_json(join "",<STDIN>);for(@ARGV){$d=ref($d) eq "ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:""' "$@"; }
write_fixture() {
  perl -MJSON::PP -MCwd=abs_path -MEncode=decode -e '
    my($root,$file,$kind)=@ARGV; $root=decode("UTF-8",abs_path($root)); my $j=JSON::PP->new->canonical->utf8;
    open my $f,">:raw",$file or die $!; my @r;
    if($kind eq "claude"){
      my $call={type=>"tool_use",id=>"call-SECRET-CANARY",name=>"Bash",input=>{command=>"echo ARGUMENT-CANARY"}};
      my $a={type=>"assistant",sessionId=>"session-SECRET-CANARY",rootSessionId=>"root-session",cwd=>$root,message=>{id=>"message1",content=>[$call],usage=>{input_tokens=>10,output_tokens=>3}}};
      @r=($a,$a,{type=>"user",sessionId=>"session-SECRET-CANARY",cwd=>$root,message=>{content=>[{type=>"tool_result",tool_use_id=>"call-SECRET-CANARY",content=>"RESULT-CANARY",is_error=>JSON::PP::false}]}},{type=>"mystery",cwd=>$root,sessionId=>"session-SECRET-CANARY",text=>"TEXT-CANARY"});
    } elsif($kind eq "codex"){
      @r=({type=>"session_meta",payload=>{id=>"codex-session",cwd=>$root,root_session_id=>"root-session"}},{type=>"response_item",payload=>{type=>"function_call",call_id=>"cx1",name=>"exec_command",arguments=>"CODEX-ARG-CANARY"}},{type=>"response_item",payload=>{type=>"function_call_output",call_id=>"cx1",output=>"CODEX-RESULT-CANARY"}},{type=>"event_msg",payload=>{type=>"token_count",info=>{total_token_usage=>{input_tokens=>100,output_tokens=>40},last_token_usage=>{input_tokens=>20,output_tokens=>8}}}});
    } elsif($kind eq "missing"){
      @r=({type=>"assistant",cwd=>$root,message=>{content=>[{type=>"tool_use",name=>"TOOL-NAME-CANARY",input=>{secret=>"PRIVATE"}}]}});
    } elsif($kind eq "wrong"){
      @r=({type=>"assistant",cwd=>"/OTHER-PROJECT",project_id=>"p1",sessionId=>"s",message=>{content=>[{type=>"tool_use",id=>"a",name=>"Read"}]}});
    }
    print $f $j->encode($_),"\n" for @r; close $f;
  ' "$project" "$1" "$2"
}
run() { out="$(bash "$NORMALIZE" normalize --root "$project" --project-id p1 --harness "$1" --output "$corpus" "${@:2}" 2>"$SP/err")"; code=$?; }
write_fixture "$project/logs/claude.jsonl" claude
source_before="$(sha256sum < "$project/logs/claude.jsonl")"
run claude --input "$project/logs/claude.jsonl"
if [ "$code" -ne 0 ]; then echo "normalizer diagnostic: $out" >&2; fi
assert_eq 0 "$code" 'telemetria-local/2 Claude aceito'
assert_file "$corpus" 'telemetria-local/7 corpus gravado'
data="$(cat "$corpus")"
assert_eq 1 "$(jqkey manifest counts tool_calls <<< "$data")" 'telemetria-local/3 replay deduplicado'
assert_eq success "$(jqkey events 0 status <<< "$data")" 'telemetria-local/3 resultado completa chamada'
assert_eq execute "$(jqkey events 0 tool_kind <<< "$data")" 'telemetria-local/2 ferramenta como enum'
assert_eq 1 "$(jqkey manifest counts known_root_sessions <<< "$data")" 'telemetria-local/5 raiz explícita'
assert_eq 1 "$(jqkey manifest counts usage_records <<< "$data")" 'telemetria-local/4 usage da mesma mensagem não duplicado'
assert_eq message "$(jqkey usage_records 0 scope <<< "$data")" 'telemetria-local/4 escopo de mensagem'
assert_eq unknown "$(jqkey usage_records 0 cache_read_tokens <<< "$data")" 'telemetria-local/4 ausente é unknown'
assert_eq rebuild-selected "$(jqkey manifest mode <<< "$data")" 'telemetria-local/7 modo explícito'
assert_contains "$data" 'unknown_event' 'telemetria-local/5 lacuna observável'
for secret in SECRET-CANARY ARGUMENT-CANARY RESULT-CANARY TEXT-CANARY "$project"; do assert_not_contains "$data" "$secret" 'telemetria-local/2 segredo/caminho removido'; done
assert_eq "$source_before" "$(sha256sum < "$project/logs/claude.jsonl")" 'telemetria-local/7 fonte preservada'
first_id="$(jqkey events 0 id <<< "$data")"; first_bytes="$(sha256sum < "$corpus")"
run claude --input "$project/logs/claude.jsonl"
assert_eq "$first_bytes" "$(sha256sum < "$corpus")" 'telemetria-local/3 replay idempotente'
# Uma declaração conflitante é anomalia, não nova chamada.
perl -MJSON::PP -0777 -e '$d=decode_json((split /\n/,<>)[0]);$d->{message}{content}[0]{input}{command}="different";print encode_json($d),"\n"' "$project/logs/claude.jsonl" > "$project/logs/collision.jsonl"
run claude --input "$project/logs/claude.jsonl" --input "$project/logs/collision.jsonl"
assert_eq 0 "$code" 'telemetria-local/3 colisão é anomalia reportada'
assert_eq 1 "$(jqkey manifest counts tool_calls < "$corpus")" 'telemetria-local/3 colisão não duplica'
assert_eq "$first_id" "$(jqkey events 0 id < "$corpus")" 'telemetria-local/3 ID estável com nova fonte'
assert_contains "$(cat "$corpus")" 'payload_conflict' 'telemetria-local/3 conflito registrado'
perl -MJSON::PP -0777 -e '$d=decode_json((split /\n/,<>)[0]);$d->{rootSessionId}="different-root";print encode_json($d),"\n"' "$project/logs/claude.jsonl" > "$project/logs/root-collision.jsonl"
run claude --input "$project/logs/claude.jsonl" --input "$project/logs/root-collision.jsonl"
assert_contains "$(cat "$corpus")" 'root_session_conflict' 'telemetria-local/5 root contraditória é anomalia'
assert_eq unknown "$(jqkey events 0 root_session_id < "$corpus")" 'telemetria-local/5 root ambígua é unknown'
assert_eq 0 "$(jqkey manifest counts known_root_sessions < "$corpus")" 'telemetria-local/5 root ambígua não conta recorrência'
write_fixture "$project/logs/codex.jsonl" codex
run codex --input "$project/logs/codex.jsonl"
assert_eq 0 "$code" 'telemetria-local/2 Codex aceito'
assert_eq 1 "$(jqkey manifest counts tool_calls < "$corpus")" 'telemetria-local/3 resultado Codex não é chamada'
assert_eq 2 "$(jqkey manifest counts usage_records < "$corpus")" 'telemetria-local/4 cumulative/interval separados'
assert_contains "$(cat "$corpus")" '"scope":"cumulative"' 'telemetria-local/4 cumulativo marcado'
assert_contains "$(cat "$corpus")" '"scope":"interval"' 'telemetria-local/4 intervalo marcado'
assert_not_contains "$(cat "$corpus")" 'CODEX-ARG-CANARY' 'telemetria-local/2 args Codex removidos'
assert_not_contains "$(cat "$corpus")" 'CODEX-RESULT-CANARY' 'telemetria-local/2 resultados Codex removidos'
perl -MJSON::PP -0777 -e '@r=map {decode_json($_)} grep {length} split /\n/,<>;splice @r,1,0,{type=>"turn_context",payload=>{cwd=>$r[0]{payload}{cwd}}};print encode_json($_),"\n" for @r' "$project/logs/codex.jsonl" > "$project/logs/codex-same.jsonl"
run codex --input "$project/logs/codex-same.jsonl"
assert_eq 0 "$code" 'telemetria-local/1 Codex turn_context do mesmo projeto aceito'
assert_eq 0 "$(jqkey manifest coverage unknown_lines < "$corpus")" 'telemetria-local/5 turn_context reconhecido sem lacuna falsa'
perl -MJSON::PP -0777 -e '@r=map {decode_json($_)} grep {length} split /\n/,<>;splice @r,1,0,{type=>"turn_context",payload=>{cwd=>"/OTHER-PROJECT",project_id=>"p1"}};print encode_json($_),"\n" for @r' "$project/logs/codex.jsonl" > "$project/logs/codex-cross.jsonl"
run codex --input "$project/logs/codex-cross.jsonl"
assert_eq 2 "$code" 'telemetria-local/1 Codex turn_context conflitante recusa'
perl -MJSON::PP -0777 -e '$d=decode_json((split /\n/,<>)[2]);$d->{message}{content}[0]{is_error}=JSON::PP::true;print encode_json($d),"\n"' "$project/logs/claude.jsonl" > "$project/logs/result-conflict.jsonl"
run claude --input "$project/logs/claude.jsonl" --input "$project/logs/result-conflict.jsonl"
assert_contains "$(cat "$corpus")" 'result_conflict' 'telemetria-local/3 resultado contraditório é anomalia'
write_fixture "$project/logs/missing.jsonl" missing
run claude --input "$project/logs/missing.jsonl"
assert_eq 0 "$code" 'telemetria-local/5 ausência não inventa metadata'
assert_eq unknown "$(jqkey events 0 session_id < "$corpus")" 'telemetria-local/5 sessão unknown'
assert_eq unknown "$(jqkey events 0 root_session_id < "$corpus")" 'telemetria-local/5 raiz unknown'
assert_eq 0 "$(jqkey manifest counts known_root_sessions < "$corpus")" 'telemetria-local/5 não infere root'
assert_not_contains "$(cat "$corpus")" 'TOOL-NAME-CANARY' 'telemetria-local/2 nome arbitrário não vaza'
perl -MJSON::PP -0777 -e '$d=decode_json((split /\n/,<>)[0]);$d->{id}="not-a-session";print encode_json($d),"\n"' "$project/logs/missing.jsonl" > "$project/logs/top-id.jsonl"
run claude --input "$project/logs/top-id.jsonl"
assert_eq unknown "$(jqkey events 0 session_id < "$corpus")" 'telemetria-local/5 ID do evento não vira sessão'
printf '%s\n' '{"type":"assistant","project_id":"p1","message":{"id":"m1","content":[],"usage":{"input_tokens":1}}}' > "$project/logs/usage-only.jsonl"
run claude --input "$project/logs/usage-only.jsonl"
assert_eq 0 "$code" 'telemetria-local/5 usage isolado com projeto declarado aceito'
assert_eq unknown "$(jqkey usage_records 0 session_id < "$corpus")" 'telemetria-local/5 usage isolado mantém sessão unknown'
assert_contains "$(jqkey manifest coverage gaps < "$corpus")" 'missing_session' 'telemetria-local/5 usage isolado declara lacuna de sessão'
assert_contains "$(jqkey manifest coverage gaps < "$corpus")" 'missing_root_session' 'telemetria-local/5 usage isolado declara lacuna de root'
printf '%s\n' '{"type":"assistant","project_id":"p1","message":{"id":"m2","content":[{"type":"tool_use","id":"c1","name":"Read"}],"usage":{"input_tokens":1}}}' > "$project/logs/usage-and-call.jsonl"
run claude --input "$project/logs/usage-and-call.jsonl"
gap_count="$(perl -MJSON::PP -0777 -e '$d=decode_json(<>);print scalar @{$d->{manifest}{coverage}{gaps}}' "$corpus")"
assert_eq 2 "$gap_count" 'telemetria-local/5 chamada e usage compartilham duas lacunas sem duplicar'
cp "$project/logs/claude.jsonl" "$external/trace.jsonl"
run claude --input "$external/trace.jsonl"
assert_eq 2 "$code" 'telemetria-local/1 externo exige opt-in'
run claude --input "$external/trace.jsonl" --allow-external
assert_eq 0 "$code" 'telemetria-local/1 externo autorizado valida projeto'
write_fixture "$external/wrong.jsonl" wrong
stable="$(sha256sum < "$corpus")"
run claude --input "$external/wrong.jsonl" --allow-external
assert_eq 2 "$code" 'telemetria-local/1 cwd errado recusa mesmo com project id certo'
assert_eq "$stable" "$(sha256sum < "$corpus")" 'telemetria-local/6 erro preserva corpus'
cp "$project/logs/claude.jsonl" "$project/logs/tail.jsonl"; printf '{"type":' >> "$project/logs/tail.jsonl"
run claude --input "$project/logs/tail.jsonl"
assert_eq 0 "$code" 'telemetria-local/6 tail adiada'
assert_eq 1 "$(jqkey manifest coverage deferred_tails < "$corpus")" 'telemetria-local/6 tail contabilizada'
stable="$(sha256sum < "$corpus")"
printf '{"broken":}\n' > "$project/logs/broken.jsonl"
run claude --input "$project/logs/broken.jsonl"
assert_eq 2 "$code" 'telemetria-local/6 linha fechada inválida recusa'
assert_eq "$stable" "$(sha256sum < "$corpus")" 'telemetria-local/6 inválido não substitui'
printf '\377\n' > "$project/logs/utf8.jsonl"
run claude --input "$project/logs/utf8.jsonl"
assert_eq 2 "$code" 'telemetria-local/6 UTF8 inválido recusa'
printf '[]\n' > "$project/logs/array.jsonl"
run claude --input "$project/logs/array.jsonl"
assert_eq 2 "$code" 'telemetria-local/6 array não é evento'
perl -MJSON::PP -0777 -e '$d=decode_json((split /\n/,<>)[0]);$d->{message}{usage}{input_tokens}="12";print encode_json($d),"\n"' "$project/logs/claude.jsonl" > "$project/logs/num.jsonl"
run claude --input "$project/logs/num.jsonl"
assert_eq 2 "$code" 'telemetria-local/4 string numérica não é usage válido'
printf '%1048580s\n' 'x' > "$project/logs/huge.jsonl"
run claude --input "$project/logs/huge.jsonl"
assert_eq 2 "$code" 'telemetria-local/6 linha excessiva recusa'
out="$(bash "$NORMALIZE" normalize --root "$project" --project-id p1 --harness claude --input "$project/logs/claude.jsonl" --output "$project/leak.json" 2>/dev/null)"; code=$?
assert_eq 3 "$code" 'telemetria-local/1 saída fora operacional recusa'
assert_no_file "$project/leak.json" 'telemetria-local/1 não grava saída insegura'
# Aliases de filesystem não podem autorizar leitura/escrita externa implicitamente.
case "$(uname -s)" in
  MINGW*|MSYS*)
    out="$(bash "$NORMALIZE" normalize --root "$project" --project-id p1 --harness claude --input "$(cygpath -w "$project/logs/claude.jsonl")" --output "$(cygpath -w "$corpus")" 2>"$SP/err")"; code=$?
    if [ "$code" -ne 0 ]; then echo "native path diagnostic: $out" >&2; fi
    assert_eq 0 "$code" 'telemetria-local/1 paths Windows nativos de entrada e saída'
    out="$(bash "$NORMALIZE" normalize --root "$(cygpath -w "$project")" --project-id p1 --harness claude --input "$(cygpath -w "$external/trace.jsonl")" --output "$(cygpath -w "$corpus")" --allow-external 2>"$SP/err")"; code=$?
    if [ "$code" -ne 0 ]; then echo "native external diagnostic: $out" >&2; fi
    assert_eq 0 "$code" 'telemetria-local/1 root e externo Windows nativos'
    export AUDORA_TRACE_LINK="$(cygpath -w "$project/logs/link")" AUDORA_TRACE_TARGET="$(cygpath -w "$external")"
    if powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_TRACE_LINK -Target $env:AUDORA_TRACE_TARGET -ErrorAction Stop | Out-Null' >"$SP/junction.log" 2>&1; then
      run claude --input "$project/logs/link/trace.jsonl" --allow-external
      assert_eq 3 "$code" 'telemetria-local/1 junction de origem recusado'
      powershell.exe -NoProfile -NonInteractive -Command '[System.IO.Directory]::Delete($env:AUDORA_TRACE_LINK)' >/dev/null
    else ko 'telemetria-local/1 fixture junction indisponível'; fi
    unset AUDORA_TRACE_LINK AUDORA_TRACE_TARGET ;;
  *)
    if ln -s "$external" "$project/logs/link"; then
      run claude --input "$project/logs/link/trace.jsonl" --allow-external
      assert_eq 3 "$code" 'telemetria-local/1 symlink de origem recusado'
    else ko 'telemetria-local/1 fixture symlink indisponível'; fi ;;
esac
report
