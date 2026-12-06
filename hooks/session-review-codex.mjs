// Orquestração explícita de trechos verificados; não lê transcrições históricas externas.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import cp from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {strictJSON,probe,execute} from './dream-codex.mjs';
const here=path.dirname(fileURLToPath(import.meta.url));
const limits={max_proposals:5,max_citations:8,max_field_bytes:2000,max_text_bytes:16000};
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const fail=(code,exit=2)=>{throw Object.assign(new Error('Operação recusada'),{code,exit});};
const canonical=v=>v&&typeof v==='object'?(Array.isArray(v)?v.map(canonical):Object.fromEntries(Object.keys(v).sort().map(k=>[k,canonical(v[k])]))):v;
const encode=v=>Buffer.from(JSON.stringify(canonical(v))+'\n','utf8');
const decode=b=>strictJSON(new TextDecoder('utf-8',{fatal:true}).decode(b));
const within=(root,p)=>{const rel=path.relative(root,p);return rel!==''&&!rel.startsWith('..'+path.sep)&&rel!=='..'&&!path.isAbsolute(rel);};
function checked(p,missing=false,allowRootAlias=false) {
  const absolute=path.resolve(p),parts=absolute.slice(path.parse(absolute).root.length).split(path.sep).filter(Boolean);
  let current=path.parse(absolute).root;
  for(const part of parts){
    current=path.join(current,part);
    try {
      if(fs.lstatSync(current).isSymbolicLink())fail('unsafe-path',3);
      if(!allowRootAlias){
        const physical=fs.realpathSync.native(current),compare=s=>process.platform==='win32'?path.normalize(s).toLowerCase():path.normalize(s);
        if(compare(physical)!==compare(current))fail('unsafe-path',3);
      }
    }
    catch(e){if(e.code==='ENOENT'&&missing)return absolute;throw e;}
  }
  return absolute;
}
function localPath(root,value,missing=false) {
  if(typeof value!=='string'||!value||/[\x00-\x1f\x7f]/.test(value)||value.split(/[\\/]/).some(p=>p==='..'))fail('unsafe-path',3);
  const resolved=checked(path.isAbsolute(value)?value:path.join(root,value),missing);
  if(!within(root,resolved))fail('outside-root',3);
  return resolved;
}
function readStable(file,max) {
  checked(file);const before=fs.lstatSync(file);
  if(!before.isFile()||before.size>max)fail('invalid-source',2);
  const fd=fs.openSync(file,'r');let raw;
  try {const opened=fs.fstatSync(fd);if(opened.dev!==before.dev||opened.ino!==before.ino)fail('source-changed');raw=fs.readFileSync(fd);}
  finally {fs.closeSync(fd);}
  checked(file);const after=fs.lstatSync(file);
  if(raw.length>max||after.dev!==before.dev||after.ino!==before.ino||after.size!==before.size||after.mtimeMs!==before.mtimeMs||raw.length!==after.size)fail('source-changed');
  return raw;
}
function writeNew(file,raw) {
  checked(file,true);let fd;
  try {fd=fs.openSync(file,'wx',0o600);fs.writeFileSync(fd,raw);fs.fsyncSync(fd);}
  catch(e){if(e.code==='EEXIST')fail('output_exists',3);throw e;}
  finally {if(fd!==undefined)fs.closeSync(fd);}
}
function mkdirParent(root,relative) {
  let current=root;
  for(const part of relative.split('/')){current=path.join(current,part);checked(current,true);try {fs.mkdirSync(current,0o700);}catch(e){if(e.code!=='EEXIST')throw e;}checked(current);if(!fs.statSync(current).isDirectory())fail('unsafe-output',3);}
  return current;
}
function mkdirExclusive(file) {
  checked(file,true);try {fs.mkdirSync(file,0o700);}catch(e){if(e.code==='EEXIST')fail('output_exists',3);throw e;}checked(file);
}
function absent(file) {try {fs.lstatSync(file);return false;}catch(error){if(error.code==='ENOENT')return true;throw error;}}
function validator(options,command,drafts) {
  const env={...process.env};delete env.BASH_ENV;delete env.ENV;
  const args=['--noprofile','--norc',path.join(here,'session-review'),command];
  for(const key of ['root','snapshot','manifest','selection','preview'])args.push('--'+key,options[key]);
  if(drafts)args.push('--drafts',drafts);
  const result=cp.spawnSync(options['bash-bin'],args,{env,encoding:'utf8',timeout:30000,maxBuffer:1048576,windowsHide:true,shell:false});
  if(result.error)fail('validator-unavailable',3);
  let response;try {response=strictJSON(result.stdout);}catch {fail('validator-unavailable',3);}
  if(result.status!==0)fail(typeof response.error==='string'&&/^[a-z0-9_-]+$/.test(response.error)?response.error:'validation-failed',result.status===2?2:3);
  return response;
}
function verifyRequest(options) {
  const preview=localPath(options.root,options.preview),raw=readStable(preview,262144);
  const receipt=validator(options,'verify');
  if(receipt.status!=='verified'||receipt.preview_sha256!==sha(raw))fail('binding_mismatch');
  const value=decode(raw);
  if(!Array.isArray(value.excerpts)||value.excerpts.length<1||value.excerpts.length>8)fail('invalid-preview');
  const request={schema_version:1,kind:'session-review-codex-request',preview_sha256:receipt.preview_sha256,scope:'single-session',generalization:'not-demonstrated',human_review_required:true,publication:'unsupported',limits,excerpts:value.excerpts.map((e,i)=>({excerpt_index:i+1,role:e.role,text:e.text}))};
  const bytes=encode(request);
  if(bytes.length>1048576||!readStable(preview,262144).equals(raw))fail('source-changed');
  return {request,bytes,id:sha(bytes),preview_sha256:receipt.preview_sha256};
}
function requestPath(options,verified) {return localPath(options.root,`.audora/session-codex/${verified.id}/request.json`,true);}
function recheck(options,verified,prepared,copy) {
  const current=verifyRequest(options);
  if(!current.bytes.equals(verified.bytes)||!readStable(prepared,1048576).equals(verified.bytes)||(copy&&!readStable(copy,1048576).equals(verified.bytes)))fail('binding_mismatch');
}
function relative(root,p){return path.relative(root,p).split(path.sep).join('/');}
function prepare(options) {
  const verified=verifyRequest(options),destination=requestPath(options,verified);
  mkdirParent(options.root,'.audora/session-codex');mkdirExclusive(path.dirname(destination));
  writeNew(destination,verified.bytes);
  return {schema_version:1,kind:'session-review-codex-prepared',status:'prepared',id:verified.id,request:relative(options.root,destination),preview_sha256:verified.preview_sha256,request_sha256:verified.id,model_calls:0,human_review_required:true,publication:'unsupported'};
}
function errorCode(error){return typeof error.code==='string'&&/^[A-Za-z0-9_-]{1,80}$/.test(error.code)?error.code:'operation-failed';}
function artifact(root,file,max=4194304) {return fs.existsSync(file)?{path:relative(root,file),sha256:sha(readStable(file,max))}:null;}
async function run(options) {
  const verified=verifyRequest(options),prepared=localPath(options.root,options.request);
  if(prepared.toLowerCase()!==requestPath(options,verified).toLowerCase()||!readStable(prepared,1048576).equals(verified.bytes))fail('binding_mismatch');
  const adapterOptions=Object.fromEntries(['codex-bin','codex-home','capability-file','model','timeout-seconds'].map(k=>[k,options[k]]));
  const capability=probe({...adapterOptions,role:'session-review'});
  recheck(options,verified,prepared);
  const runs=mkdirParent(options.root,`.audora/session-codex/${verified.id}/runs`),id=crypto.randomBytes(32).toString('hex'),directory=path.join(runs,id);
  mkdirExclusive(directory);
  const files=Object.fromEntries(['request','raw','adapter','drafts','run'].map(k=>[k,path.join(directory,k+(k==='raw'?'.jsonl':'.json'))]));
  writeNew(files.request,verified.bytes);
  const document={schema_version:1,kind:'session-review-codex-run',id,request_id:verified.id,status:'failed',preview_sha256:verified.preview_sha256,request_sha256:verified.id,cli:capability.cli,runtime:capability.runtime,profile_sha256:capability.profile_sha256,capability_sha256:capability.capability_sha256,model:{requested:options.model,resolved:null,identity:'operator-supplied-unverified'},cli_dispatches:0,model_calls:null,cost_usd:null,scope:'single-session',generalization:'not-demonstrated',human_review_required:true,publication:'unsupported',artifacts:{request:artifact(options.root,files.request),raw:null,adapter:null,drafts:null,package:null},outcome:null,proposal_count:null,error:null};
  // Marcadores e recibo final são write-once; crash não transforma inflight em sucesso.
  writeNew(path.join(directory,'attempt.json'),encode({...document,status:'unknown-outcome'}));let code=0;
  try {
    recheck(options,verified,prepared,files.request);
    const result=await execute({...adapterOptions,request:files.request,'raw-output':files.raw,role:'session-review'},{onDispatch:()=>{
      document.cli_dispatches=1;
      writeNew(path.join(directory,'dispatch.json'),encode({schema_version:1,kind:'session-review-codex-dispatch',id,request_id:verified.id,request_sha256:verified.id,profile_sha256:capability.profile_sha256,cli_dispatches:1,model_calls:null}));
    }});
    writeNew(files.adapter,encode(result));
    const payload=strictJSON(result.response_text);
    if(!payload||typeof payload!=='object'||Array.isArray(payload)||Object.keys(payload).length!==1||!Array.isArray(payload.proposals))fail('invalid-drafts');
    recheck(options,verified,prepared,files.request);
    const drafts={schema_version:1,kind:'session-review-drafts',preview_sha256:verified.preview_sha256,proposals:payload.proposals};
    const rawDrafts=encode(drafts);if(rawDrafts.length>65536)fail('invalid-drafts');writeNew(files.drafts,rawDrafts);
    if(!absent(files.run))fail('output_exists',3);
    const packaged=validator(options,'propose',files.drafts);
    if(packaged.status!=='prepared'||!['drafts-ready','no-proposals'].includes(packaged.outcome)||!Number.isSafeInteger(packaged.proposal_count)||packaged.proposal_count<0||packaged.proposal_count>5)fail('invalid-package');
    const packagePath=localPath(options.root,packaged.proposals);document.artifacts.package=artifact(options.root,packagePath,262144);
    document.status='complete';document.outcome=packaged.outcome;document.proposal_count=packaged.proposal_count;
  } catch(error) {
    code=error.exit||2;
    document.status=code===1?'unknown-outcome':code===2?'invalid-response':'failed';
    document.error={code:errorCode(error),message:'Operação recusada; resultado requer inspeção local'};
    if(!fs.existsSync(files.adapter))writeNew(files.adapter,encode({schema_version:2,provider:'codex',status:'error',error:document.error}));
  }
  for(const key of ['request','raw','adapter','drafts'])document.artifacts[key]=artifact(options.root,files[key]);
  let finalPath=files.run;
  if(!absent(finalPath)){
    code=3;document.status='failed';document.error={code:'output_exists',message:'Recibo final ocupado; nenhum arquivo existente foi substituído'};
    finalPath=path.join(directory,'failure.json');
  }
  const finalBytes=encode(document);writeNew(finalPath,finalBytes);
  return {receipt:{...document,run:relative(options.root,finalPath),run_sha256:sha(finalBytes)},code};
}
function parseArguments(argv) {
  const options={},flags=new Set(['allow-model','acknowledge-unknown-cost']);let command;
  const values=new Set(['bash-bin','root','snapshot','manifest','selection','preview','request','model','codex-bin','codex-home','capability-file','timeout-seconds']);
  for(let i=0;i<argv.length;i++){
    const value=argv[i];
    if(!value.startsWith('--')){if(command)fail('invalid-arguments');command=value;continue;}
    const key=value.slice(2);if((!values.has(key)&&!flags.has(key))||Object.hasOwn(options,key))fail('invalid-arguments');
    if(flags.has(key))options[key]=true;else {if(i+1>=argv.length||argv[i+1].startsWith('--'))fail('invalid-arguments');options[key]=argv[++i];}
  }
  if(!['prepare','run'].includes(command))fail('invalid-arguments');
  const common=['bash-bin','root','snapshot','manifest','selection','preview'],needed=command==='run'?[...common,'request','model','codex-bin','codex-home','capability-file','timeout-seconds','allow-model','acknowledge-unknown-cost']:common;
  if(needed.some(k=>!options[k])||Object.keys(options).some(k=>!needed.includes(k)))fail('invalid-arguments');
  const givenRoot=path.resolve(options.root);
  checked(givenRoot,false,true);options.root=fs.realpathSync.native(givenRoot);checked(options.root);if(!fs.statSync(options.root).isDirectory())fail('unsafe-root',3);
  options['bash-bin']=fs.realpathSync(options['bash-bin']);
  // Git Bash pode converter /tmp para o prefixo 8.3 da mesma raiz selecionada.
  // Só esse prefixo já resolvido é substituído; aliases nos filhos continuam recusados.
  for(const key of ['snapshot','manifest','selection','preview',...(command==='run'?['request']:[])]){
    const value=options[key];
    if(/[\x00-\x1f\x7f]/.test(value)||value.split(/[\\/]/).some(p=>p==='..'))fail('unsafe-path',3);
    const original=path.isAbsolute(value)?path.resolve(value):path.resolve(givenRoot,value),suffix=path.relative(givenRoot,original);
    const selected=within(givenRoot,original)?path.join(options.root,suffix):value;
    options[key]=localPath(options.root,selected);
  }
  if(command==='run'&&(!(/^[A-Za-z0-9][A-Za-z0-9_.:/-]{0,119}$/).test(options.model)||!(/^[0-9]+$/).test(options['timeout-seconds'])||Number(options['timeout-seconds'])<1||Number(options['timeout-seconds'])>300))fail('invalid-arguments');
  return {command,options};
}
try {
  const {command,options}=parseArguments(process.argv.slice(2));
  if(command==='prepare')process.stdout.write(JSON.stringify(prepare(options))+'\n');
  else {const {receipt,code}=await run(options);process.stdout.write(JSON.stringify(receipt)+'\n');process.exitCode=code;}
} catch(error) {
  process.stdout.write(JSON.stringify({schema_version:1,kind:'session-review-codex-error',status:'failed',error:{code:errorCode(error),message:'Operação recusada antes de produzir pacote válido'}})+'\n');process.exitCode=error.exit||3;
}
