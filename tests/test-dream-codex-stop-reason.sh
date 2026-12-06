#!/usr/bin/env bash
# propostas-codex-integradas/6: primeira causa de stop no adapter REAL.
set -uo pipefail
. "$(dirname "$0")/lib.sh"
q() { perl -MJSON::PP -0777 -e 'my$d=decode_json(join"",<STDIN>);for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->encode($d):defined($d)?$d:"null"' "$@"; }
mkdir -p "$SP/home"
printf '{"task":"synthetic-stop-reason","retrieved_memory":[]}\n' > "$SP/request.json"
fake="$SP/fake-codex.js"
cat > "$fake" <<'JS'
#!/usr/bin/env node
const fs=require('node:fs');
if(process.argv.includes('--version')){console.log('codex-cli 0.169.0-alpha.11.1');process.exit(0)}
fs.appendFileSync(process.argv[1]+'.calls','dispatch\n');
fs.readFileSync(0);
process.stdout.write(Buffer.alloc(2097153,120));
setInterval(()=>{},1000);
JS
chmod +x "$fake"
cat > "$SP/stop-reason.mjs" <<'JS'
import fs from 'node:fs';
import cp from 'node:child_process';
import crypto from 'node:crypto';
import{pathToFileURL}from'node:url';
import{performance}from'node:perf_hooks';
const[adapter,file,home,request,raw,capFile]=process.argv.slice(2);
const a=await import(pathToFileURL(adapter));
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const runtime=a.runtimeIdentity();
fs.writeFileSync(capFile,JSON.stringify({schema_version:2,provider:'codex',adapter_version:'1.0.0',status:'supported',cli:{path:fs.realpathSync(file),sha256:sha(fs.readFileSync(file)),version:'codex-cli 0.169.0-alpha.11.1',interpreter:runtime},runtime,profile_sha256:a.describeProfile().profile_sha256,wire_proof:{transport:'loopback-http-fake-provider',model:'audora-capability-fixture',tools:[],tool_choice:'auto',fake_auth_only:true,instructions_sentinel_absent:true,baseline_tools_present:true,first_request_only:true,no_inference:true,request_sha256:'a'.repeat(64)}})+'\n');
const MAX=2097152,deadlineMs=15000,delayMs=16000;
const realSpawn=cp.spawn,realSpawnSync=cp.spawnSync;
const observedFile=fs.realpathSync(file);
let totalStdout=0,observerDispatches=0,cleanupCalls=0,spawnAt=null;
let firstCleanupBytes=null,firstCleanupElapsed=null,firstCleanupReturnElapsed=null;
// Apenas observa o filho real, com listener registrado antes do handler de produção.
cp.spawn=function(...args){
  const child=realSpawn.apply(cp,args);
  if(Array.isArray(args[1])&&args[1][0]===observedFile){
    observerDispatches++;spawnAt=performance.now();
    child.stdout.on('data',bytes=>{totalStdout+=bytes.length});
  }
  return child;
};
cp.spawnSync=function(command,...args){
  if(!/(?:^|[\\/])taskkill\.exe$/i.test(String(command)))return realSpawnSync.call(cp,command,...args);
  cleanupCalls++;
  if(cleanupCalls===1){firstCleanupBytes=totalStdout;firstCleanupElapsed=performance.now()-spawnAt;}
  // Executa o taskkill real; só o retorno do primeiro cleanup é retardado.
  const result=realSpawnSync.call(cp,command,...args);
  if(cleanupCalls===1){Atomics.wait(new Int32Array(new SharedArrayBuffer(4)),0,0,delayMs);firstCleanupReturnElapsed=performance.now()-spawnAt;}
  return result;
};
let code=null,errorExit=null;
try{
  await a.execute({'codex-bin':file,'codex-home':home,'capability-file':capFile,model:'stop-reason-fixture',request,'raw-output':raw,'timeout-seconds':String(deadlineMs/1000),role:'evaluator'});
  code='unexpected-success';
}catch(e){code=e.code||'unclassified';errorExit=e.exit||null}
finally{cp.spawn=realSpawn;cp.spawnSync=realSpawnSync}
const rawBytes=fs.existsSync(raw)?fs.statSync(raw).size:null;
process.stdout.write(JSON.stringify({platform:process.platform,error_code:code,error_exit:errorExit,observer_dispatches:observerDispatches,cleanup_calls:cleanupCalls,stdout_bytes:totalStdout,first_cleanup_bytes:firstCleanupBytes,limit_preceded_cleanup:firstCleanupBytes!==null&&firstCleanupBytes>MAX,limit_before_deadline:firstCleanupElapsed!==null&&firstCleanupElapsed<deadlineMs,cleanup_crossed_deadline:firstCleanupReturnElapsed!==null&&firstCleanupReturnElapsed>deadlineMs,raw_bytes:rawBytes,deadline_ms:deadlineMs,delay_ms:delayMs})+'\n');
JS
out="$(node "$SP/stop-reason.mjs" "$ROOT/hooks/dream-codex.mjs" "$fake" "$SP/home" "$SP/request.json" "$SP/raw.jsonl" "$SP/capability.json" 2>"$SP/stderr")"; code=$?
assert_eq 0 "$code" 'propostas-codex-integradas/6 harness real conclui sem alterar produção'
if [ "$code" -ne 0 ]; then printf '%s\n%s\n' "$out" "$(cat "$SP/stderr")" >&2; report; exit 1; fi
assert_eq win32 "$(q platform <<< "$out")" 'propostas-codex-integradas/6 reproduz cleanup Windows real'
assert_eq 15000 "$(q deadline_ms <<< "$out")" 'propostas-codex-integradas/6 prazo normal15s'
assert_eq 16000 "$(q delay_ms <<< "$out")" 'propostas-codex-integradas/6 atraso controlado cruza o prazo'
assert_eq true "$(q limit_preceded_cleanup <<< "$out")" 'propostas-codex-integradas/6 bytes excedentes observados antes do cleanup'
assert_eq true "$(q limit_before_deadline <<< "$out")" 'propostas-codex-integradas/6 tamanho excedido antes do deadline'
assert_eq true "$(q cleanup_crossed_deadline <<< "$out")" 'propostas-codex-integradas/6 cleanup lento ultrapassa deadline'
assert_eq output-limit "$(q error_code <<< "$out")" 'propostas-codex-integradas/6 primeira causa output-limit é preservada'
assert_eq 1 "$(q cleanup_calls <<< "$out")" 'propostas-codex-integradas/6 encerra a tentativa somente uma vez'
assert_eq 1 "$(q observer_dispatches <<< "$out")" 'propostas-codex-integradas/6 execute real despacha um filho'
assert_eq 1 "$(wc -l < "$fake.calls" | tr -d ' ')" 'propostas-codex-integradas/6 sem retry do CLI fictício'
assert_eq 1 "$(q error_exit <<< "$out")" 'propostas-codex-integradas/6 interrupção mantém resultado desconhecido'
assert_file "$SP/raw.jsonl" 'propostas-codex-integradas/6 evidência bruta parcial mantida'
raw_bytes="$(q raw_bytes <<< "$out")"
if [ "$raw_bytes" -le 2097152 ]; then ok; else ko 'propostas-codex-integradas/6 raw não ultrapassa2MiB'; fi
assert_empty "$(cat "$SP/stderr")" 'propostas-codex-integradas/6 sem stderr ou warning'
report
