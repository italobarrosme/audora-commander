#!/usr/bin/env bash
# dreaming-codex/3: evidência E7 nas bordas, CLI Node fictícia e corpus E6 real.
source "$(dirname "$0")/lib.sh"
if [ "$(node -p 'process.platform')" != win32 ]; then
  echo 'test-dream-codex-e7-edges.sh: SKIP perfil nativo comprovado somente Windows'
  exit 0
fi
DREAM="$ROOT/hooks/dream"
nativepath() { cygpath -w "$1"; }
q() { perl -MJSON::PP -0777 -e 'my$d=decode_json(join"",<STDIN>);binmode STDOUT,":encoding(UTF-8)";for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
project="$SP/project"; runtime_home="$SP/codex-home"; fake="$SP/codex-fixture.js"; cap="$SP/cap.json"
mkdir -p "$project" "$runtime_home"
printf '# Memória\nRegra original.\n' > "$project/MEMORY.md"
perl -MJSON::PP -MCwd=abs_path -e '
  my($root,$dest)=@ARGV;my$j=JSON::PP->new->canonical->utf8;open my$f,">:raw",$dest or die$!;
  for my$n(1..2){print$f $j->encode({cwd=>abs_path($root),sessionId=>"s$n",rootSessionId=>"r$n",type=>"assistant",message=>{content=>[{type=>"tool_use",id=>"c$n",name=>"Read",input=>{file_path=>"fixture-only"}}]}}),"\n"}close$f;
' "$project" "$project/trace.jsonl"
bash "$ROOT/hooks/trace-normalize" normalize --root "$project" --harness claude --project-id codex-edge-fixture --input trace.jsonl --output .audora/traces/corpus.json > "$SP/normalized.json"
assert_eq 0 "$?" 'dreaming-codex/3 edge corpus nasce do E6 real'
cat > "$fake" <<'NODE'
#!/usr/bin/env node
const fs=require('node:fs');const stem=process.argv[1],args=process.argv.slice(2);
if(args.length===1&&args[0]==='--version'){console.log('codex-cli 0.169.0-alpha.11.1');}
else {
  let input='';process.stdin.setEncoding('utf8');process.stdin.on('data',b=>input+=b);
  process.stdin.on('end',()=>{
    const request=JSON.parse(input);fs.appendFileSync(stem+'.calls',request.role+'\n');
    if(fs.readFileSync(stem+'.mode','utf8').trim()==='malformed'){process.stdout.write('{invalid-jsonl}\n');return;}
    const response=request.role==='reviewer'?{verdict:'accept',reason:'Fixture observacional para revisão humana'}:{findings:Array.from({length:20},(_,i)=>({summary:`Observacao independente fixture ${i}`,tool_kind:'read',status:'unknown',target:'MEMORY.md',replacement:String.fromCharCode(65+i%26).repeat(60000),event_ids:request.data.events.map(e=>e.id)}))};
    const events=[{type:'thread.started',thread_id:'fixture-thread'},{type:'turn.started'},{type:'item.completed',item:{id:'message-1',type:'agent_message',text:JSON.stringify(response)}},{type:'turn.completed',usage:{input_tokens:1,cached_input_tokens:0,cache_write_input_tokens:0,output_tokens:1,reasoning_output_tokens:0}}];
    process.stdout.write(events.map(e=>JSON.stringify(e)).join('\n')+'\n');
  });
}
NODE
cat > "$SP/cap.mjs" <<'NODE'
import fs from 'node:fs';import crypto from 'node:crypto';import {pathToFileURL} from 'node:url';
const [modulePath,bin,dest]=process.argv.slice(2),adapter=await import(pathToFileURL(modulePath));
const runtime=adapter.runtimeIdentity(),cli={path:fs.realpathSync(bin),sha256:crypto.createHash('sha256').update(fs.readFileSync(bin)).digest('hex'),version:'codex-cli 0.169.0-alpha.11.1',interpreter:runtime};
fs.writeFileSync(dest,JSON.stringify({schema_version:2,provider:'codex',adapter_version:'1.0.0',status:'supported',cli,runtime,profile_sha256:adapter.describeProfile().profile_sha256,wire_proof:{transport:'loopback-http-fake-provider',model:'audora-capability-fixture',tools:[],tool_choice:'auto',fake_auth_only:true,instructions_sentinel_absent:true,baseline_tools_present:true,first_request_only:true,no_inference:true,request_sha256:'a'.repeat(64)}})+'\n');
NODE
node "$SP/cap.mjs" "$(nativepath "$ROOT/hooks/dream-codex.mjs")" "$(nativepath "$fake")" "$(nativepath "$cap")"
assert_eq 0 "$?" 'dreaming-codex/3 CAP cooperativa pertence somente à fixture'
run_edge() { out="$(bash "$DREAM" run --provider codex --root "$project" --corpus .audora/traces/corpus.json --target MEMORY.md --max-calls 5 --timeout-seconds 30 --model audora-model-fixture --codex-bin "$fake" --codex-home "$runtime_home" --capability-file "$cap" --allow-model --acknowledge-unknown-cost --new-run "$1" 2>"$SP/error")"; code=$?; }
show_edge() { show_out="$(bash "$DREAM" show --root "$project" --run "$1" 2>"$SP/show-error")"; show_code=$?; }
count_calls() { wc -l < "$fake.calls" | tr -d ' '; }

# Uma resposta transportável pode ser semanticamente parcial. Ainda deve ser auditável.
printf '%s\n' large > "$fake.mode"
run_edge edge-large-response
assert_eq 1 "$code" 'dreaming-codex/3 vinte findings tornam resultado parcial, sem publicação'
large_id="$(q id <<< "$out")"; large_dir="$project/.audora/dream/$large_id"
assert_eq partial "$(q status <<< "$out")" 'dreaming-codex/3 parcial semântico registrado'
assert_file "$large_dir/response-0.json" 'dreaming-codex/3 resposta grande foi realmente persistida'
assert_file "$large_dir/output-0.jsonl" 'dreaming-codex/3 JSONL grande foi realmente preservado'
if [ -f "$large_dir/response-0.json" ] && [ -f "$large_dir/output-0.jsonl" ]; then
  response_bytes="$(wc -c < "$large_dir/response-0.json" | tr -d ' ')"
  raw_bytes="$(wc -c < "$large_dir/output-0.jsonl" | tr -d ' ')"
  echo "E7 edge-large: response_bytes=$response_bytes raw_bytes=$raw_bytes"
  if [ "$response_bytes" -gt 1048576 ] && [ "$raw_bytes" -le 2097152 ]; then ok; else ko 'dreaming-codex/3 fixture grande respeita limite real do transporte'; fi
  assert_eq 20 "$(q findings < "$large_dir/response-0.json" | perl -MJSON::PP -0777 -ne 'print scalar @{decode_json($_)}')" 'dreaming-codex/3 vinte findings existem nos bytes persistidos'
  raw_before="$(sha256sum < "$large_dir/output-0.jsonl")"
  parsed="$(bash "$ROOT/hooks/dream-codex" --parse-only "$large_dir/output-0.jsonl" --model audora-model-fixture 2>"$SP/parse-error")"; parsed_code=$?
  assert_eq 0 "$parsed_code" 'dreaming-codex/3 parser T2 aceita JSONL grande válido'
  calls_before="$(count_calls)"; show_edge "$large_id"
  assert_eq 0 "$show_code" 'dreaming-codex/3 show deve auditar resposta dentro do limite Codex'
echo "E7 edge-large: show_exit=$show_code"
  assert_eq "$raw_before" "$(sha256sum < "$large_dir/output-0.jsonl")" 'dreaming-codex/3 show preserva bytes brutos grandes'
  assert_eq "$calls_before" "$(count_calls)" 'dreaming-codex/3 show grande não chama modelo'
fi

# Falha de parser também deixa evidência; adulterar somente raw deve invalidar show.
printf '%s\n' malformed > "$fake.mode"
run_edge edge-malformed-raw
assert_eq 1 "$code" 'dreaming-codex/3 falha de transporte fica desconhecida sem retry'
failed_id="$(q id <<< "$out")"; failed_dir="$project/.audora/dream/$failed_id"
assert_eq unknown-outcome "$(q status <<< "$out")" 'dreaming-codex/3 unknown-outcome explícito'
assert_file "$failed_dir/output-0.jsonl" 'dreaming-codex/3 raw falho realmente existe'
if [ -f "$failed_dir/output-0.jsonl" ]; then
  show_edge "$failed_id"
  assert_eq 0 "$show_code" 'dreaming-codex/3 show original de falha é auditável'
  calls_before="$(count_calls)"; failed_before="$(sha256sum < "$failed_dir/output-0.jsonl")"
  printf '%s\n' '{"changed":"only-the-failed-raw"}' > "$failed_dir/output-0.jsonl"
  show_edge "$failed_id"
  assert_eq 2 "$show_code" 'dreaming-codex/3 show recusa alteração somente no raw de falha'
  echo "E7 edge-malformed: show_after_tamper_exit=$show_code"
  if [ "$failed_before" != "$(sha256sum < "$failed_dir/output-0.jsonl")" ]; then ok; else ko 'dreaming-codex/3 o teste de adulteração mudou bytes reais'; fi
  assert_eq "$calls_before" "$(count_calls)" 'dreaming-codex/3 show de raw alterado não faz nova chamada'
fi
report
