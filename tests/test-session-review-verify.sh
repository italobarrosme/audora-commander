#!/usr/bin/env bash
# propostas-conversa-local/1,/5,/6: somente fixtures locais e motor real.
set -uo pipefail
. "$(dirname "$0")/lib.sh"
ENGINE="$ROOT/hooks/session-review"
q() { perl -MJSON::PP -MEncode=encode -0777 -e 'my$d=decode_json(join"",<STDIN>);for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->utf8->encode($d):defined($d)?encode("UTF-8",$d):"null"' "$@"; }
mkdir -p "$SP/no-external"
export AUDORA_VERIFY_EXTERNAL_MARKER="$SP/external-called"
for cli in codex claude curl wget git; do
  cat > "$SP/no-external/$cli" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$0" > "$AUDORA_VERIFY_EXTERNAL_MARKER"
exit 90
SH
  chmod +x "$SP/no-external/$cli"
done
export PATH="$SP/no-external:$PATH"

cat > "$SP/fixture.pl" <<'PERL'
use strict;use warnings;use utf8;use JSON::PP;use Digest::SHA qw(sha256_hex);use Encode qw(encode);use Cwd qw(abs_path);
my($root,$mode)=@ARGV;my$j=JSON::PP->new->canonical->utf8;my$session='verify-local-session';my$text='Texto local para verificar.';
$text='ação 🌱 escolhida' if$mode eq'unicode';
$text="\0\t\n\r\x1b texto de controle" if$mode eq'controls';
$text='$'.'(touch "'.abs_path($root).'/executed-canary") {"x":1,"x":2}' if$mode eq'injection';
my@parts=({type=>'input_text',text=>$text});
@parts=map{{type=>'input_text',text=>"\0"x4000}}1..8 if$mode eq'wide';
push@parts,{type=>'input_text',text=>'UNSELECTED_VERIFY_CANARY'};
my@lines=map{$j->encode($_)}({type=>'session_meta',payload=>{id=>$session,cwd=>abs_path($root)}},{type=>'response_item',payload=>{type=>'message',role=>'user',content=>\@parts}},{type=>'turn_context',payload=>{cwd=>abs_path($root),session_id=>$session}});
my$raw=join("\n",@lines)."\n";my$m={schema_version=>1,kind=>'operator-selected-conversation-window',snapshot_sha256=>sha256_hex($raw),selected_bytes=>length($raw),selected_lines=>scalar@lines,session_id_sha256=>sha256_hex(encode('UTF-8',$session)),line_map=>[map{{snapshot_line=>$_+1,original_line=>$_+101,sha256=>sha256_hex($lines[$_])}}0..$#lines],source_path=>'/not-selected/other-session.jsonl'};my$mr=$j->encode($m);
my@picks;for my$i(0..($mode eq'wide'?7:0)){my$b=encode('UTF-8',$parts[$i]{text});push@picks,{line=>2,pointer=>"/payload/content/$i/text",start_byte=>0,end_byte=>length($b),sha256=>sha256_hex($b)}}
my$s={schema_version=>1,kind=>'session-review-selection',snapshot_sha256=>sha256_hex($raw),manifest_sha256=>sha256_hex($mr),excerpts=>\@picks};
for my$p(['snapshot.jsonl',$raw],['manifest.json',$mr],['selection.json',$j->encode($s)]){open my$f,'>:raw',"$root/$p->[0]"or die$!;print{$f}$p->[1];close$f or die$!}
PERL
tree_state() {
  perl -MFile::Find -MDigest::SHA=sha256_hex -MJSON::PP -e 'my$r=shift;my%t;find({no_chdir=>1,wanted=>sub{my$p=$File::Find::name;my$s=substr($p,length($r));if(-l$p){$t{$s}={kind=>"link",target=>readlink$p};$File::Find::prune=1}elsif(-d$p){$t{$s}={kind=>"dir"}}elsif(-f$p){open my$f,"<:raw",$p or die;local$/;my$b=<$f>;my@s=stat$f;$t{$s}={kind=>"file",sha256=>sha256_hex($b),mode=>$s[2],mtime=>$s[9]}}else{die"unexpected file"}}},$r);print sha256_hex(JSON::PP->new->canonical->utf8->encode(\%t))' "$project"
}
fixture() {
  project="$SP/$1"; mkdir -p "$project/docs/audora/memory"
  printf '# Memória\nIntacta.\n' > "$project/MEMORY.md"
  printf '# PRD\nIntacto.\n' > "$project/PRD.md"
  printf 'nó intacto\n' > "$project/docs/audora/memory/n1.md"
  perl "$SP/fixture.pl" "$project" "${2-basic}" || { ko 'fixture sintética inválida'; report; exit 1; }
  snapshot="$project/snapshot.jsonl"; manifest="$project/manifest.json"; selection="$project/selection.json"
  prepared="$(bash "$ENGINE" prepare --root "$project" --snapshot "$snapshot" --manifest "$manifest" --selection "$selection" 2>"$SP/prepare.err")"; prepare_code=$?
  assert_eq 0 "$prepare_code" 'propostas-conversa-local/6 prepare original cria prévia válida'
  if [ "$prepare_code" -ne 0 ]; then printf '%s\n%s\n' "$prepared" "$(cat "$SP/prepare.err")" >&2; report; exit 1; fi
  preview="$project/$(q preview <<< "$prepared")"
  assert_file "$preview" 'propostas-conversa-local/1 prévia original presente'
}
verify() { out="$(bash "$ENGINE" verify --root "$project" --snapshot "$snapshot" --manifest "$manifest" --selection "$selection" --preview "$preview" "$@" 2>"$SP/verify.err")"; code=$?; }
unchanged() {
  assert_eq "$before" "$(tree_state)" "propostas-conversa-local/5 $1 não escreve arquivos"
  assert_empty "$(cat "$SP/verify.err")" "propostas-conversa-local/1 $1 stderr vazio"
  assert_no_file "$project/executed-canary" "propostas-conversa-local/5 $1 texto não é executado"
  assert_no_file "$SP/external-called" "propostas-conversa-local/5 $1 sem modelo/rede/Git"
}
verify_ok() {
  before="$(tree_state)"; verify
  assert_eq 0 "$code" 'propostas-conversa-local/1 verify válido aceita fontes e prévia originais'
  assert_eq verified "$(q status <<< "$out")" 'propostas-conversa-local/1 recibo verified'
  if [ "$code" -ne 0 ]; then printf '%s\n' "$out" >&2; report; exit 1; fi
  assert_eq "$(sha256sum < "$preview" | cut -d' ' -f1)" "$(q preview_sha256 <<< "$out")" 'propostas-conversa-local/1 hash dos bytes exatos da prévia'
  assert_eq "$(q id <<< "$prepared")" "$(q id <<< "$out")" 'propostas-conversa-local/1 ID prepare preservado'
  assert_eq true "$(q human_review_required <<< "$out")" 'propostas-conversa-local/4 recibo exige humano'
  assert_eq unsupported "$(q publication <<< "$out")" 'propostas-conversa-local/4 recibo não publica'
  assert_not_contains "$out" 'Texto local' 'propostas-conversa-local/1 recibo não exporta trechos'
  assert_not_contains "$out" UNSELECTED_VERIFY_CANARY 'propostas-conversa-local/1 campo não selecionado não vaza'
  unchanged "$1"
}
fixture happy
verify_ok happy
if [ "${1-}" = --smoke ]; then report; exit $?; fi

# Mesma semântica, bytes JSON distintos: hash deve seguir o arquivo lido.
original_hash="$(sha256sum < "$preview" | cut -d' ' -f1)"
perl -MJSON::PP -e 'my$p=shift;open my$f,"<:raw",$p or die;local$/;my$d=decode_json(<$f>);close$f;open$f,">:raw",$p or die;print{$f}JSON::PP->new->pretty->ascii->encode($d)' "$preview"
if [ "$original_hash" != "$(sha256sum < "$preview" | cut -d' ' -f1)" ]; then ok; else ko 'fixture reformata JSON sem alterar objeto'; fi
verify_ok reformatted

for mode in unicode controls injection wide; do
  fixture "positive-$mode" "$mode"; verify_ok "$mode"
  if [ "$mode" = wide ]; then
    encoded="$(wc -c < "$preview" | tr -d ' ')"
    if [ "$encoded" -gt 192000 ] && [ "$encoded" -le 262144 ]; then ok; else ko 'propostas-conversa-local/1 prévia codificada~192KiB dentro do teto'; fi
    assert_eq 32000 "$(q text_bytes <<< "$out")" 'propostas-conversa-local/1 32000bytes de texto com escapes'
    assert_eq 8 "$(q excerpt_count <<< "$out")" 'propostas-conversa-local/1 oito trechos com controles preservados'
  fi
done

cat > "$SP/mutate.pl" <<'PERL'
use strict;use warnings;use utf8;use JSON::PP;use Digest::SHA qw(sha256_hex);use Encode qw(encode);
my($mode,$preview,$root)=@ARGV;my$j=JSON::PP->new->canonical->utf8;
sub raw {open my$f,'<:raw',$_[0]or die$!;local$/;return <$f>}
sub save {open my$f,'>:raw',$_[0]or die$!;print{$f}$_[1];close$f or die$!}
my$raw=raw($preview);my$p=$j->decode($raw);
if($mode eq'duplicate-key'){$raw=~s/\A\{/{"status":"inconclusive","\\u0073tatus":"inconclusive",/;save($preview,$raw);exit}
if($mode eq'duplicate-nested'){$raw=~s/"sha256":"([a-f0-9]{64})"/"sha256":"$1","sh\\u0061256":"$1"/;save($preview,$raw);exit}
if($mode eq'invalid-key-escape'){$raw=~s/\A\{/{"\\q":0,/;save($preview,$raw);exit}
if($mode eq'invalid-key-surrogate'){$raw=~s/\A\{/{"\\ud800":0,/;save($preview,$raw);exit}
if($mode eq'invalid-value-surrogate'){$raw=~s/"text":"[^"]*"/"text":"\\ud800"/;save($preview,$raw);exit}
if($mode eq'invalid-utf8'){save($preview,$raw."\xff");exit}
if($mode eq'over-cap'){save($preview,$raw.(' 'x(262145-length($raw))));exit}
if($mode eq'exact-cap'){save($preview,$raw.(' 'x(262144-length($raw))));exit}
if($mode=~/\Asource-/){
 my$sp="$root/snapshot.jsonl";my$mp="$root/manifest.json";my$ep="$root/selection.json";
 my$snap=raw($sp);my$m=$j->decode(raw($mp));my$e=$j->decode(raw($ep));my@lines=split/\n/,$snap;
 if($mode eq'source-context'){my$d=$j->decode($lines[2]);$d->{payload}{session_id}='different-session';$lines[2]=$j->encode($d);$snap=join("\n",@lines)."\n";save($sp,$snap)}
 elsif($mode eq'source-text'){my$d=$j->decode($lines[1]);$d->{payload}{content}[0]{text}='ALTERADO';$lines[1]=$j->encode($d);$snap=join("\n",@lines)."\n";save($sp,$snap);my$b=encode('UTF-8','ALTERADO');$e->{excerpts}[0]{end_byte}=length$b;$e->{excerpts}[0]{sha256}=sha256_hex($b)}
 elsif($mode eq'source-map'){$m->{line_map}[1]{original_line}++}
 elsif($mode eq'source-session'){$m->{session_id_sha256}='0'x64}
 elsif($mode eq'source-selection'){$e->{excerpts}[0]{end_byte}--;my$d=$j->decode($lines[1]);my$b=encode('UTF-8',$d->{payload}{content}[0]{text});$e->{excerpts}[0]{sha256}=sha256_hex(substr($b,0,$e->{excerpts}[0]{end_byte}))}
 else{die'unknown source mutation'}
 $m->{snapshot_sha256}=sha256_hex($snap);$m->{selected_bytes}=length$snap;$m->{line_map}[$_]{sha256}=sha256_hex($lines[$_])for 0..$#lines;
 my$mr=$j->encode($m);save($mp,$mr);$e->{snapshot_sha256}=sha256_hex($snap);$e->{manifest_sha256}=sha256_hex($mr);save($ep,$j->encode($e));exit;
}
if($mode eq'text'){$p->{excerpts}[0]{text}='FORGED'}
elsif($mode eq'text-and-hash'){$p->{excerpts}[0]{text}='FORGED';$p->{excerpts}[0]{sha256}=sha256_hex('FORGED');$p->{text_bytes}=6}
elsif($mode eq'status'){$p->{status}='candidate'}
elsif($mode eq'human'){$p->{human_review_required}=JSON::PP::false}
elsif($mode eq'publication'){$p->{publication}='supported'}
elsif($mode eq'model-calls'){$p->{model_calls}=1}
elsif($mode eq'scope'){$p->{scope}='multi-session'}
elsif($mode eq'generalization'){$p->{generalization}='demonstrated'}
elsif($mode eq'trust'){$p->{trust}='trusted'}
elsif($mode eq'id'){$p->{id}='0'x64}
elsif($mode eq'role'){$p->{excerpts}[0]{role}='assistant'}
elsif($mode eq'evidence-line'){$p->{excerpts}[0]{original_line}++}
elsif($mode eq'evidence-offset'){$p->{excerpts}[0]{start_byte}++}
elsif($mode eq'evidence-hash'){$p->{excerpts}[0]{line_sha256}='0'x64}
elsif($mode eq'sources'){$p->{sources}{root_sha256}='0'x64}
elsif($mode eq'limits'){$p->{limits}{max_excerpts}=9}
elsif($mode eq'extra'){$p->{approved}=JSON::PP::true}
elsif($mode eq'nested-extra'){$p->{excerpts}[0]{approved}=JSON::PP::true}
elsif($mode eq'numeric-string'){$p->{excerpt_count}='1'}
else{die'unknown mutation'}
save($preview,$j->encode($p));
PERL
fixture exact-cap
perl "$SP/mutate.pl" exact-cap "$preview" "$project"
assert_eq 262144 "$(wc -c < "$preview" | tr -d ' ')" 'propostas-conversa-local/1 teto codificado exato'
verify_ok exact-cap

for mutation in text text-and-hash status human publication model-calls scope generalization trust id role evidence-line evidence-offset evidence-hash sources limits extra nested-extra numeric-string source-context source-text source-map source-session source-selection duplicate-key duplicate-nested invalid-key-escape invalid-key-surrogate invalid-value-surrogate invalid-utf8 over-cap; do
  fixture "negative-$mutation"
  perl "$SP/mutate.pl" "$mutation" "$preview" "$project" || { ko "mutação $mutation inválida"; report; exit 1; }
  before="$(tree_state)"; verify
  assert_eq 2 "$code" "propostas-conversa-local/1 recusa $mutation"
  assert_contains "$out" '"error"' "propostas-conversa-local/1 $mutation erro estruturado"
  assert_not_contains "$out" FORGED "propostas-conversa-local/1 $mutation erro sem texto"
  unchanged "$mutation"
done

fixture root-relative
before="$(tree_state)"
relative_preview="$(q preview <<< "$prepared")"
out="$(cd "$project" && bash "$ENGINE" verify --root . --snapshot snapshot.jsonl --manifest manifest.json --selection selection.json --preview "$relative_preview" 2>"$SP/verify.err")"; code=$?
assert_eq 0 "$code" 'propostas-conversa-local/6 verify aceita --root . sem aliases'
assert_eq verified "$(q status <<< "$out")" 'propostas-conversa-local/6 recibo com caminhos relativos'
unchanged root-relative

fixture invalid-arguments
for flag in --unknown --drafts --preview; do
  before="$(tree_state)"; verify "$flag" ignored
  assert_eq 2 "$code" "propostas-conversa-local/6 verify recusa argumento $flag"
  unchanged "$flag"
done

fixture outside-preview
cp "$preview" "$SP/outside-preview.json"; preview="$SP/outside-preview.json"; before="$(tree_state)"; verify
assert_eq 3 "$code" 'propostas-conversa-local/1 prévia fora da raiz recusada'
unchanged outside-preview

fixture traversal
preview="$project/../traversal/$(q preview <<< "$prepared")"; before="$(tree_state)"; verify
assert_eq 3 "$code" 'propostas-conversa-local/1 traversal recusado'
unchanged traversal

fixture alias-preview
mkdir -p "$project/real-preview"; cp "$preview" "$project/real-preview/preview.json"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    export AUDORA_VERIFY_LINK="$(cygpath -w "$project/alias")"
    export AUDORA_VERIFY_TARGET="$(cygpath -w "$project/real-preview")"
    if powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_VERIFY_LINK -Target $env:AUDORA_VERIFY_TARGET -ErrorAction Stop | Out-Null' >"$SP/junction.log" 2>&1; then alias_ready=1; else alias_ready=0; ko 'fixture junction disponível'; fi ;;
  *) if ln -s "$project/real-preview" "$project/alias"; then alias_ready=1; else alias_ready=0; ko 'fixture symlink disponível'; fi ;;
esac
if [ "$alias_ready" -eq 1 ]; then
  preview="$project/alias/preview.json"; before="$(tree_state)"; verify
  assert_eq 3 "$code" 'propostas-conversa-local/1 alias de diretório recusado'
  unchanged alias-preview
fi
report
