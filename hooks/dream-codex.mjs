// Adapter Codex experimental. Somente bibliotecas padrão; sem shell, plugins ou fallback.
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import crypto from 'node:crypto';
import cp from 'node:child_process';
import {fileURLToPath} from 'node:url';
const here=path.dirname(fileURLToPath(import.meta.url));
const MAX_RAW=2097152, MAX_REQUEST=1048576;
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const fail=(code,message,exit=3)=>{const e=new Error(message);e.code=code;e.exit=exit;throw e;};
export function strictJSON(text) {
  // JSON.parse perde chaves repetidas. Detecte ambiguidade antes de interpretar.
  let i=0;
  const space=()=>{while(/\s/.test(text[i]||'')&&i<text.length)i++;};
  function string(){const start=i++;while(i<text.length){const c=text[i++];if(c==='"')return JSON.parse(text.slice(start,i));if(c==='\\')i++;}throw new Error('string truncada');}
  function value(depth=0){
    if(depth>128)throw new Error('JSON profundo');space();
    if(text[i]==='{'){
      i++;space();const keys=new Set();if(text[i]==='}'){i++;return;}
      for(;;){space();if(text[i]!=='"')throw new Error('chave inválida');const key=string();if(keys.has(key))throw new Error('chave duplicada');keys.add(key);space();if(text[i++]!==':')throw new Error('objeto inválido');value(depth+1);space();const c=text[i++];if(c==='}')return;if(c!==',')throw new Error('objeto truncado');}
    }
    if(text[i]==='['){i++;space();if(text[i]===']'){i++;return;}for(;;){value(depth+1);space();const c=text[i++];if(c===']')return;if(c!==',')throw new Error('array truncado');}}
    if(text[i]==='"'){string();return;}
    const start=i;while(i<text.length&&!/[\s,}\]]/.test(text[i]))i++;if(i===start)throw new Error('valor ausente');
  }
  value();space();if(i!==text.length)throw new Error('JSON adicional');return JSON.parse(text);
}
const json=b=>strictJSON(new TextDecoder('utf-8',{fatal:true}).decode(b));
export function describeProfile() {
  const r=cp.spawnSync('perl',[path.join(here,'dream-codex-profile.pl').replaceAll('\\','/'),'--describe'],{encoding:'utf8',timeout:10000,windowsHide:true,maxBuffer:1048576});
  if(r.error||r.status!==0) fail('profile-unavailable','Builder do perfil indisponível');
  return JSON.parse(r.stdout);
}
export function buildRecipe(base,model,role) {
  fs.mkdirSync(base,{recursive:true});
  const r=cp.spawnSync('perl',[path.join(here,'dream-codex-profile.pl').replaceAll('\\','/'),'--build',base.replaceAll('\\','/'),model,role],{encoding:'utf8',timeout:10000,windowsHide:true,maxBuffer:1048576});
  if(r.error||r.status!==0) fail('profile-unavailable','Receita do perfil indisponível: '+(r.error?.code||r.stderr?.slice(0,250)||r.status));
  return JSON.parse(r.stdout);
}
export function managedAbsent() {
  if(process.platform!=='win32') fail('unsupported-platform','Perfil de fio comprovado somente para Windows');
  const ps=path.join(process.env.SystemRoot||'C:\\Windows','System32','WindowsPowerShell','v1.0','powershell.exe');
  const script="$ErrorActionPreference='Stop'; $p=[Environment]::GetFolderPath('CommonApplicationData'); if([string]::IsNullOrWhiteSpace($p)){exit 3}; if(Test-Path -LiteralPath (Join-Path $p 'OpenAI\\Codex')){exit 4}; $b=[Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine','Registry64'); $k=$b.OpenSubKey('SOFTWARE\\Policies\\OpenAI\\Codex'); if($k){$k.Dispose();$b.Dispose();exit 4}; $b.Dispose();exit 0";
  const r=cp.spawnSync(ps,['-NoProfile','-NonInteractive','-Command',script],{stdio:'ignore',timeout:10000,windowsHide:true});
  if(r.error||r.status!==0) fail('managed-config','Configuração gerenciada presente ou inspeção inconclusiva');
}
export function cleanEnv(home,base) {
  const env={};
  for(const k of ['SystemRoot','WINDIR','ComSpec','PATHEXT']) if(process.env[k]) env[k]=process.env[k];
  for(const sub of ['home','tmp','cache','appdata','localappdata','work']) fs.mkdirSync(path.join(base,sub),{recursive:true});
  return Object.assign(env,{PATH:path.join(env.SystemRoot||'C:\\Windows','System32'),HOME:path.join(base,'home'),USERPROFILE:path.join(base,'home'),CODEX_HOME:home,TEMP:path.join(base,'tmp'),TMP:path.join(base,'tmp'),XDG_CACHE_HOME:path.join(base,'cache'),APPDATA:path.join(base,'appdata'),LOCALAPPDATA:path.join(base,'localappdata'),NO_PROXY:'127.0.0.1',RUST_LOG:'off'});
}
export function runtimeIdentity() {
  const p=fs.realpathSync(process.execPath);
  return {node_path:p,node_sha256:sha(fs.readFileSync(p)),node_version:process.version};
}
export function cliCommand(bin,args) {
  // Fixture JS também usa intérprete fixo, nunca eval/shebang arbitrário/shell.
  const fd=fs.openSync(bin,'r'), first=Buffer.alloc(23);
  const n=fs.readSync(fd,first,0,first.length,0);fs.closeSync(fd);
  if(first.subarray(0,n).toString().startsWith('#!/usr/bin/env node\n')) return {command:process.execPath,args:[bin,...args],interpreter:runtimeIdentity()};
  if(process.platform==='win32'&&!bin.toLowerCase().endsWith('.exe')) fail('invalid-cli','No Windows o CLI deve ser .exe ou fixture Node explícita');
  return {command:bin,args};
}
export function parseOnly(file,model) {
  if(!fs.statSync(file).isFile()||fs.statSync(file).size>MAX_RAW) fail('invalid-output','Evidência ausente ou excedeu limite',2);
  const raw=fs.readFileSync(file), content=new TextDecoder('utf-8',{fatal:true}).decode(raw);
  if(!content.endsWith('\n')) fail('invalid-output','JSONL truncado sem newline final',2);
  let started=false,turn=false,completed=false,message=null,usage=null;
  for(const line of content.slice(0,-1).split('\n')) {
    if(!line.trim()) fail('invalid-output','Linha JSONL vazia',2);
    let e;try {e=strictJSON(line);}catch {fail('invalid-output','JSONL inválido ou ambíguo',2);}
    if(!e||typeof e!=='object'||Array.isArray(e)||completed) fail('invalid-output','Fluxo ambíguo ou posterior ao terminal',2);
    if(e.type==='thread.started') {
      if(started||turn||typeof e.thread_id!=='string'||!e.thread_id) fail('invalid-output','Início de thread inválido',2);started=true;
    } else if(e.type==='turn.started') {
      if(!started||turn) fail('invalid-output','Início de turno inválido',2);turn=true;
    } else if(['item.started','item.updated','item.completed'].includes(e.type)) {
      if(!turn||!e.item||typeof e.item.id!=='string'||!e.item.id) fail('invalid-output','Item inválido',2);
      if(!['agent_message','reasoning'].includes(e.item.type)) fail('invalid-output','Evento de ferramenta ou item não reconhecido',2);
      if(typeof e.item.text!=='string') fail('invalid-output','Texto de item inválido',2);
      if(e.item.type==='agent_message') {
        if(e.type!=='item.completed'||message!==null||!e.item.text.trim()) fail('invalid-output','Mensagem final ausente ou ambígua',2);
        message=e.item.text;
      }
    } else if(e.type==='turn.completed') {
      if(!turn||message===null) fail('invalid-output','Terminal sem turno ou resposta final',2);
      if(e.usage!==undefined&&e.usage!==null) {
        const allowed=['input_tokens','cached_input_tokens','cache_write_input_tokens','output_tokens','reasoning_output_tokens'];
        if(typeof e.usage!=='object'||Array.isArray(e.usage)||!Object.keys(e.usage).length||Object.entries(e.usage).some(([k,v])=>!allowed.includes(k)||!Number.isSafeInteger(v)||v<0)) fail('invalid-output','Contadores de uso inválidos',2);
        usage=e.usage;
      }
      completed=true;
    } else fail('invalid-output','Erro ou evento não reconhecido no fluxo',2);
  }
  if(!started||!turn||!completed||message===null) fail('invalid-output','Fluxo incompleto',2);
  return {schema_version:2,provider:'codex',status:'complete',response_text:message,raw_sha256:sha(raw),model:{requested:model,resolved:null,identity:'operator-supplied-unverified'},usage:{reported:usage,source:usage===null?'unknown':Object.values(usage).every(v=>v===0)?'unknown-or-default-zero':'cli-reported-may-default-zero'},cost_usd:null,tool_calls_observed:0};
}
function homeCompatible(home) {
  const real=fs.realpathSync(home);
  if(!fs.statSync(real).isDirectory()||fs.lstatSync(home).isSymbolicLink()) fail('incompatible-home','Home Codex deve ser diretório explícito sem link');
  // Inspeção somente de nomes/metadados; auth é opaca, nunca aberta pelo adapter/probe.
  const allowed=new Set(['auth.json','auth','version.json','models_cache.json','log','logs','tmp','sessions','archived_sessions','history.jsonl','state_5.sqlite','state_5.sqlite-shm','state_5.sqlite-wal','state_6.sqlite','state_6.sqlite-shm','state_6.sqlite-wal','.codex-global-state.json','sqlite','shell_snapshots']);
  const nativeDatabases=new Set(['goals_1.sqlite','goals_1.sqlite-shm','goals_1.sqlite-wal','logs_2.sqlite','logs_2.sqlite-shm','logs_2.sqlite-wal','memories_1.sqlite','memories_1.sqlite-shm','memories_1.sqlite-wal','queue_1.sqlite','queue_1.sqlite-shm','queue_1.sqlite-wal']);
  for(const name of fs.readdirSync(real)) {
    const st=fs.lstatSync(path.join(real,name));
    const emptyAuthLock=(name==='auth.lock'||name==='auth.json.lock')&&st.isFile()&&st.size===0;
    const nativeRuntimeState=(name==='.sandbox'&&st.isDirectory())||(name==='installation_id'&&st.isFile()&&st.size===36)||(nativeDatabases.has(name)&&st.isFile());
    if(st.isSymbolicLink()||(!allowed.has(name)&&!emptyAuthLock&&!nativeRuntimeState)) fail('incompatible-home','Home Codex contém configuração, instruções ou extensão incompatível');
  }
  return real;
}
function cliIdentity(bin,env) {
  const real=fs.realpathSync(bin),command=cliCommand(real,['--version']);
  const r=cp.spawnSync(command.command,command.args,{encoding:'utf8',env,timeout:10000,maxBuffer:4096,windowsHide:true});
  const profile=describeProfile();
  if(r.error||r.status!==0||r.stdout.trim()!==profile.supported_cli_version) fail('unsupported-cli','Versão CLI não suportada');
  return {path:real,sha256:sha(fs.readFileSync(real)),version:r.stdout.trim(),...(command.interpreter?{interpreter:command.interpreter}:{})};
}
function canonical(value){return value&&typeof value==='object'?(Array.isArray(value)?value.map(canonical):Object.fromEntries(Object.keys(value).sort().map(k=>[k,canonical(value[k])]))):value;}
function same(a,b){return JSON.stringify(canonical(a))===JSON.stringify(canonical(b));}
export function probe(options) {
  managedAbsent();
  const home=homeCompatible(options['codex-home']),base=fs.mkdtempSync(path.join(os.tmpdir(),'audora-codex-metadata-'));
  try {
    const cli=cliIdentity(options['codex-bin'],cleanEnv(home,base)),profile=describeProfile();
    if(fs.statSync(options['capability-file']).size>65536) fail('invalid-capability','Recibo excedeu limite');
    const capBytes=fs.readFileSync(options['capability-file']);
    let cap;try {cap=json(capBytes);}catch {fail('invalid-capability','Recibo inválido ou ambíguo');}const w=cap.wire_proof;
    if(cap.schema_version!==2||cap.provider!=='codex'||cap.adapter_version!=='1.0.0'||cap.status!=='supported'||!same(cap.cli,cli)||!same(cap.runtime,runtimeIdentity())||cap.profile_sha256!==profile.profile_sha256||!w||w.transport!=='loopback-http-fake-provider'||w.model!=='audora-capability-fixture'||!Array.isArray(w.tools)||w.tools.length||w.tool_choice!=='auto'||w.fake_auth_only!==true||w.instructions_sentinel_absent!==true||w.baseline_tools_present!==true||w.first_request_only!==true||w.no_inference!==true||!(/^[a-f0-9]{64}$/).test(w.request_sha256)) fail('invalid-capability','Recibo incompatível com CLI, runtime, perfil ou prova de fio');
    if(options.role==='session-review') {
      const roleProof=w.session_review;
      if(!roleProof||!Array.isArray(roleProof.tools)||roleProof.tools.length||roleProof.tool_choice!=='auto'||roleProof.no_inference!==true||!(/^[a-f0-9]{64}$/).test(roleProof.request_sha256)) fail('invalid-capability','Recibo sem prova do papel session-review');
    }
    return {schema_version:2,provider:'codex',adapter_version:'1.0.0',status:'supported',cli,runtime:runtimeIdentity(),profile_sha256:profile.profile_sha256,capability_sha256:sha(capBytes)};
  } finally {fs.rmSync(base,{recursive:true,force:true});}
}
function killTree(child) {
  if(child.exitCode!==null) return;
  if(process.platform==='win32') cp.spawnSync(path.join(process.env.SystemRoot||'C:\\Windows','System32','taskkill.exe'),['/PID',String(child.pid),'/T','/F'],{stdio:'ignore',windowsHide:true,timeout:5000});
  else child.kill('SIGKILL');
}
async function dispatch(options,onDispatch) {
  probe(options);
  const source=options.request;
  if(!fs.statSync(source).isFile()||fs.statSync(source).size>MAX_REQUEST) fail('invalid-request','Request ausente ou excedeu limite',2);
  const input=fs.readFileSync(source);
  try {json(input);}catch {fail('invalid-request','Request deve ser JSON UTF-8',2);}
  const base=fs.mkdtempSync(path.join(os.tmpdir(),'audora-codex-run-'));
  let fd,child;
  try {
    const recipe=buildRecipe(base,options.model,options.role);
    managedAbsent();homeCompatible(options['codex-home']);
    const env=cleanEnv(fs.realpathSync(options['codex-home']),base);
    const command=cliCommand(fs.realpathSync(options['codex-bin']),recipe.args);
    fd=fs.openSync(options['raw-output'],'wx');
    let bytes=0,reason;
    const stop=code=>{if(reason)return;reason=code;killTree(child);};
    const closed=new Promise((resolve,reject)=>{
      child=cp.spawn(command.command,command.args,{cwd:path.join(base,'work'),env,stdio:['pipe','pipe','pipe'],windowsHide:true});
      if(child.pid&&onDispatch) {try {onDispatch();}catch {killTree(child);reject(Object.assign(new Error('Registro da tentativa indisponível'),{code:'dispatch-record-failed',exit:1}));return;}}
      child.on('error',()=>reject(Object.assign(new Error('CLI não iniciou'),{code:'cli-failed',exit:1})));
      child.stdout.on('data',b=>{bytes+=b.length;if(bytes>MAX_RAW)stop('output-limit');else fs.writeSync(fd,b);});
      let errors=0;child.stderr.on('data',b=>{errors+=b.length;if(errors>MAX_RAW)stop('output-limit');});
      child.on('close',resolve);child.stdin.on('error',()=>{});child.stdin.end(input);
    });
    const timer=setTimeout(()=>stop('timeout'),Number(options['timeout-seconds'])*1000);
    let exit;try {exit=await closed;}finally {clearTimeout(timer);killTree(child);}
    fs.closeSync(fd);fd=undefined;
    if(reason) fail(reason,'Execução interrompida; resultado desconhecido',1);
    if(exit!==0) fail('cli-failed','CLI encerrou sem sucesso; resultado desconhecido',1);
    return parseOnly(options['raw-output'],options.model);
  } finally {if(fd!==undefined)fs.closeSync(fd);if(child)killTree(child);fs.rmSync(base,{recursive:true,force:true});}
}
function argumentsFor(argv) {
  const options={},flags=new Set(['probe']);
  const keys=new Set(['parse-only','codex-bin','codex-home','capability-file','model','request','raw-output','timeout-seconds','role']);
  for(let i=0;i<argv.length;i++) {
    const k=argv[i].startsWith('--')?argv[i].slice(2):'';
    if((!keys.has(k)&&!flags.has(k))||Object.hasOwn(options,k)) fail('invalid-arguments','Argumento inválido ou duplicado',2);
    if(flags.has(k)) options[k]=true;
    else {if(i+1>=argv.length)fail('invalid-arguments','Valor de argumento ausente',2);options[k]=argv[++i];}
  }
  if(typeof options.model!=='string'||!(/^[A-Za-z0-9][A-Za-z0-9_.:/-]{0,119}$/).test(options.model)) fail('invalid-arguments','Modelo explícito inválido',2);
  if(options['parse-only']) {if(Object.keys(options).some(k=>!['parse-only','model'].includes(k)))fail('invalid-arguments','Parser puro não aceita execução',2);return options;}
  for(const k of ['codex-bin','codex-home','capability-file']) if(!options[k])fail('invalid-arguments','CLI, home e recibo explícitos obrigatórios',2);
  if(options.probe) {if(Object.keys(options).some(k=>!['probe','codex-bin','codex-home','capability-file','model','role'].includes(k))||(options.role&&!['curator','reviewer','evaluator','session-review'].includes(options.role)))fail('invalid-arguments','Probe não aceita request ou papel inválido',2);return options;}
  if(!options.request||!options['raw-output']||!['curator','reviewer','evaluator','session-review'].includes(options.role)||!(/^[0-9]+$/).test(options['timeout-seconds']||'')||Number(options['timeout-seconds'])<1||Number(options['timeout-seconds'])>300) fail('invalid-arguments','Request, raw-output, papel e timeout1..300 obrigatórios',2);
  return options;
}
export async function execute(options,{onDispatch}={}) {
  const keys=['codex-bin','codex-home','capability-file','model','request','raw-output','timeout-seconds','role'];
  if(!options||typeof options!=='object'||Object.keys(options).some(k=>!keys.includes(k))||keys.some(k=>typeof options[k]!=='string')) fail('invalid-arguments','Opções de execução inválidas',2);
  if(onDispatch!==undefined&&typeof onDispatch!=='function') fail('invalid-arguments','Observador de dispatch inválido',2);
  const parsed=argumentsFor(keys.flatMap(k=>['--'+k,options[k]]));
  return dispatch(parsed,onDispatch);
}
async function main() {
  try {
    const o=argumentsFor(process.argv.slice(2));
    const result=o['parse-only']?parseOnly(o['parse-only'],o.model):o.probe?probe(o):await dispatch(o);
    process.stdout.write(JSON.stringify(result)+'\n');
  } catch(e) {
    process.stdout.write(JSON.stringify({schema_version:2,provider:'codex',status:'error',error:{code:e.code||'invalid-output',message:e.code?e.message:'Entrada ou evidência inválida'}})+'\n');
    process.exitCode=e.exit||2;
  }
}
if(process.argv[1]&&path.resolve(process.argv[1])===fileURLToPath(import.meta.url)) await main();
