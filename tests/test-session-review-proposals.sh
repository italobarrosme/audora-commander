#!/usr/bin/env bash
# propostas-conversa-local — corpus sintético e comandos reais; sem logs pessoais.
source "$(dirname "$0")/lib.sh"
REVIEW="$ROOT/hooks/session-review"
jqkey() { perl -MJSON::PP -MEncode=encode -0777 -e 'my $d=decode_json(join "",<STDIN>);for(@ARGV){$d=ref($d) eq "ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->utf8->encode($d):defined($d)?encode("UTF-8",$d):""' "$@"; }
fixture() {
  local mode="${1:-happy}"
  project="$SP/$mode raíz"; mkdir -p "$project/input"
  printf 'CANONICAL-MEMORY-CANARY\n' > "$project/MEMORY.md"
  perl -MJSON::PP -MDigest::SHA=sha256_hex -MEncode=encode,decode -MCwd=abs_path -e '
    my($root)=@ARGV;my $j=JSON::PP->new->utf8->canonical;
    my @d=({type=>"session_meta",payload=>{cwd=>decode("UTF-8",abs_path($root)),id=>"proposal-fixture"}},
      {type=>"response_item",payload=>{type=>"message",role=>"assistant",content=>[map{{type=>"output_text",text=>"evid\x{ea}ncia $_ \x{1f331}"}}1..8]}});
    my @line=map{$j->encode($_)}@d;my $snapshot=join("\n",@line)."\n";
    my $m={schema_version=>1,kind=>"operator-selected-conversation-window",snapshot_sha256=>sha256_hex($snapshot),selected_bytes=>length($snapshot),selected_lines=>2,session_id_sha256=>sha256_hex("proposal-fixture"),line_map=>[map{{snapshot_line=>$_+1,original_line=>$_+101,sha256=>sha256_hex($line[$_])}}0..1]};
    my $manifest=$j->encode($m);my $s={schema_version=>1,kind=>"session-review-selection",snapshot_sha256=>sha256_hex($snapshot),manifest_sha256=>sha256_hex($manifest),excerpts=>[map{my $text=encode("UTF-8",$d[1]{payload}{content}[$_]{text});{line=>2,pointer=>"/payload/content/$_/text",start_byte=>0,end_byte=>length($text),sha256=>sha256_hex($text)}}0..7]};
    for my $p(["snapshot.jsonl",$snapshot],["manifest.json",$manifest],["selection.json",$j->encode($s)]){open my $f,">:raw","$root/input/$p->[0]" or die $!;print {$f} $p->[1];close $f or die $!}
  ' "$project"
  prepared="$(bash "$REVIEW" prepare --root "$project" --snapshot input/snapshot.jsonl --manifest input/manifest.json --selection input/selection.json 2>"$SP/stderr")";prepare_code=$?
  assert_eq 0 "$prepare_code" 'propostas-conversa-local/6 fixture prepare real compatível'
  preview_rel="$(jqkey preview <<< "$prepared")";preview="$project/$preview_rel"
  perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -e '
    my($preview,$out,$mode)=@ARGV;open my $f,"<:raw",$preview or die $!;local $/;my $raw=<$f>;close $f;
    my $d={schema_version=>1,kind=>"session-review-drafts",preview_sha256=>sha256_hex($raw),proposals=>[{observation=>"observa\x{e7}\x{e3}o local",interpretation=>"hip\x{f3}tese",recommendation=>"revisar",limitations=>"uma sess\x{e3}o",excerpt_indexes=>[1]}]};
    my $p=$d->{proposals}[0];my @text=qw(observation interpretation recommendation limitations);
    if($mode eq "empty"){$d->{proposals}=[]}
    if($mode eq "five" || $mode eq "six"){$d->{proposals}=[map{{%$p,excerpt_indexes=>[1]}}1..($mode eq "five"?5:6)]}
    if($mode eq "eight-citations"){$p->{excerpt_indexes}=[1..8]}
    if($mode eq "nine-citations"){$p->{excerpt_indexes}=[1..9]}
    if($mode eq "field2000" || $mode eq "field2001"){$p->{observation}=("\x{1f331}"x500).($mode eq "field2001"?"x":"")}
    if($mode eq "total16000" || $mode eq "total16001"){
      $d->{proposals}=[map{my %q=%$p;$q{$_}="x"x1999 for @text;\%q}1..2];
      my %q=%$p;$q{$_}="x" for @text;$q{observation}="x"x($mode eq "total16000"?5:6);push @{$d->{proposals}},\%q;
    }
    if($mode eq "blank"){$p->{observation}=" \t\r\n"}
    if($mode eq "unicode-blank"){$p->{limitations}="\x{a0}\x{2003}"}
    if($mode eq "text-number"){$p->{observation}=123}
    if($mode eq "text-array"){$p->{observation}=["untrusted"]}
    if($mode eq "missing-field"){delete $p->{limitations}}
    if($mode eq "extra-field"){$p->{human_approved}=JSON::PP::true}
    if($mode eq "extra-draft"){$d->{approval}="AUTHENTICATION-CANARY"}
    if($mode eq "wrong-kind"){$d->{kind}="dream-proposal"}
    if($mode eq "hash-mismatch"){$d->{preview_sha256}="0"x64}
    if($mode eq "empty-citation"){$p->{excerpt_indexes}=[]}
    if($mode eq "missing-citation"){delete $p->{excerpt_indexes}}
    if($mode eq "duplicate-citation"){$p->{excerpt_indexes}=[1,1]}
    if($mode eq "zero-citation"){$p->{excerpt_indexes}=[0]}
    if($mode eq "outside-citation"){$p->{excerpt_indexes}=[9]}
    if($mode eq "fraction-citation"){$p->{excerpt_indexes}=[1.5]}
    if($mode eq "string-citation"){$p->{excerpt_indexes}=["1"]}
    if($mode eq "null-citation"){$p->{excerpt_indexes}=[undef]}
    if($mode eq "injection"){$p->{observation}="\$(touch PROPOSAL-EXECUTED-CANARY) `touch PROPOSAL-EXECUTED-CANARY`";$p->{limitations}="SECRET-DRAFT-CANARY"}
    my $j=JSON::PP->new->canonical->utf8;my $json=$j->encode($d);
    if($mode eq "duplicate-key"){$json=~s/\{/\{"kind":"session-review-drafts",/}
    if($mode eq "duplicate-escaped"){$json=~s/"observation":/"obser\\u0076ation":"duplicate","observation":/}
    if($mode eq "draft-boundary"){$json.=" "x(65536-length($json))}
    if($mode eq "draft-large"){$json.=" "x(65537-length($json))}
    if($mode eq "preview-tamper"){my $v=$j->decode($raw);$v->{human_review_required}=JSON::PP::false;open my $vout,">:raw",$preview or die $!;print {$vout} $j->encode($v);close $vout or die $!}
    if($mode eq "invalid-utf8"){$json="\xff"}
    open my $o,">:raw",$out or die $!;print {$o} $json;close $o or die $!;
  ' "$preview" "$project/input/drafts.json" "$mode"
  before="$(sha256sum "$project/input/"* "$project/MEMORY.md" "$preview")"
}
run() { out="$(bash "$REVIEW" propose --root "$project" --snapshot input/snapshot.jsonl --manifest input/manifest.json --selection input/selection.json --preview "$preview_rel" --drafts input/drafts.json "$@" 2>"$SP/stderr")";code=$?; }
fixture
run
assert_eq 0 "$code" 'propostas-conversa-local/2 rascunho vinculado prepara pacote citado'
if [ "$code" -ne 0 ]; then report;exit 1;fi
assert_eq prepared "$(jqkey status <<< "$out")" 'propostas-conversa-local/2 recibo preparado'
assert_file "$project/$(jqkey proposals <<< "$out")" 'propostas-conversa-local/4 pacote local completo'
package="$project/$(jqkey proposals <<< "$out")";data="$(cat "$package")"
assert_eq session-review-proposals "$(jqkey kind <<< "$data")" 'propostas-conversa-local/4 tipo separado'
assert_eq inconclusive "$(jqkey status <<< "$data")" 'propostas-conversa-local/4 resultado inconclusivo'
assert_eq drafts-ready "$(jqkey outcome <<< "$data")" 'propostas-conversa-local/4 rascunhos preparados'
assert_eq single-session "$(jqkey scope <<< "$data")" 'propostas-conversa-local/4 sessão única'
assert_eq not-demonstrated "$(jqkey generalization <<< "$data")" 'propostas-conversa-local/4 não generaliza'
assert_eq true "$(jqkey human_review_required <<< "$data")" 'propostas-conversa-local/4 revisão humana obrigatória'
assert_eq unsupported "$(jqkey publication <<< "$data")" 'propostas-conversa-local/4 não publica'
assert_eq 0 "$(jqkey model_calls <<< "$data")" 'propostas-conversa-local/5 zero modelo'
assert_eq untrusted-assisted-drafts "$(jqkey trust <<< "$data")" 'propostas-conversa-local/4 rascunho não confiável'
assert_eq 1 "$(jqkey proposals 0 evidence 0 excerpt_index <<< "$data")" 'propostas-conversa-local/3 citação começa em um'
assert_eq 102 "$(jqkey proposals 0 evidence 0 original_line <<< "$data")" 'propostas-conversa-local/3 linha original expandida'
assert_not_contains "$data" 'evidência 1' 'propostas-conversa-local/3 texto da prévia não duplicado'
assert_not_contains "$out" 'observação' 'propostas-conversa-local/5 stdout sem texto'
assert_empty "$(cat "$SP/stderr")" 'propostas-conversa-local/5 sem warnings'
assert_eq "$before" "$(sha256sum "$project/input/"* "$project/MEMORY.md" "$preview")" 'propostas-conversa-local/5 inputs e memória intactos'
ids_valid="$(perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -e 'my $j=JSON::PP->new->canonical->utf8;my($pack,$draft)=map{open my $f,"<:raw",$_ or die $!;local $/;$j->decode(<$f>)}@ARGV;my $s=$pack->{sources};my $id=sha256_hex($j->encode({profile=>"session-proposals-v1",map{$_=>$s->{$_}}qw(root_sha256 preview_sha256 drafts_sha256)}));my $pid=sha256_hex($j->encode({package_id=>$id,ordinal=>1,draft=>$draft->{proposals}[0]}));print $pack->{id} eq $id && $pack->{proposals}[0]{id} eq $pid?"yes":"no"' "$package" "$project/input/drafts.json")"
assert_eq yes "$ids_valid" 'propostas-conversa-local/2 IDs determinísticos do contrato'
saved="$(sha256sum < "$package")";run
assert_eq 3 "$code" 'propostas-conversa-local/5 existente recusado'
assert_eq output_exists "$(jqkey error <<< "$out")" 'propostas-conversa-local/5 erro estável existente'
assert_eq "$saved" "$(sha256sum < "$package")" 'propostas-conversa-local/5 existente preservado'

for mode in empty five eight-citations field2000 total16000 injection draft-boundary;do
  fixture "$mode";run
  assert_eq 0 "$code" "propostas-conversa-local/3 $mode aceito"
  assert_empty "$(cat "$SP/stderr")" "propostas-conversa-local/5 $mode stderr limpo"
  assert_eq "$before" "$(sha256sum "$project/input/"* "$project/MEMORY.md" "$preview")" "propostas-conversa-local/5 $mode inputs intactos"
  if [ "$code" -eq 0 ];then
    data="$(cat "$project/$(jqkey proposals <<< "$out")")"
    if [ "$mode" = empty ];then
      assert_eq no-proposals "$(jqkey outcome <<< "$out")" 'propostas-conversa-local/3 ausência é válida'
      assert_eq 0 "$(jqkey proposal_count <<< "$out")" 'propostas-conversa-local/3 zero propostas'
      assert_eq 0 "$(jqkey text_bytes <<< "$out")" 'propostas-conversa-local/3 zero bytes'
    fi
    if [ "$mode" = total16000 ];then assert_eq 16000 "$(jqkey text_bytes <<< "$out")" 'propostas-conversa-local/3 teto total exato';fi
    if [ "$mode" = injection ];then
      assert_contains "$data" '$(touch PROPOSAL-EXECUTED-CANARY)' 'propostas-conversa-local/5 instrução passiva'
      assert_contains "$data" 'SECRET-DRAFT-CANARY' 'propostas-conversa-local/4 sem promessa de sanitização'
      assert_no_file "$ROOT/PROPOSAL-EXECUTED-CANARY" 'propostas-conversa-local/5 texto não executado'
    fi
  fi
done
rejected() {
  local expected="$1" error="$2" mode="$3"
  assert_eq "$expected" "$code" "propostas-conversa-local/2 $mode recusado"
  assert_eq "$error" "$(jqkey error <<< "$out")" "propostas-conversa-local/2 $mode erro estável"
  assert_no_file "$project/.audora/session-proposals" "propostas-conversa-local/5 $mode sem saída parcial"
  assert_eq "$before" "$(sha256sum "$project/input/"* "$project/MEMORY.md" "$preview")" "propostas-conversa-local/5 $mode inputs intactos"
  assert_empty "$(cat "$SP/stderr")" "propostas-conversa-local/5 $mode stderr limpo"
}
for mode in six nine-citations field2001 total16001 blank unicode-blank text-number text-array missing-field extra-field extra-draft wrong-kind hash-mismatch empty-citation missing-citation duplicate-citation zero-citation outside-citation fraction-citation string-citation null-citation duplicate-key duplicate-escaped draft-large preview-tamper invalid-utf8;do
  fixture "$mode";run
  case "$mode" in
    six|total16001|missing-field|extra-field|extra-draft|wrong-kind|missing-citation|draft-large) error=invalid_drafts ;;
    field2001|blank|unicode-blank|text-number|text-array) error=invalid_proposal ;;
    nine-citations|empty-citation|duplicate-citation|zero-citation|outside-citation|fraction-citation|string-citation|null-citation) error=invalid_evidence ;;
    hash-mismatch|preview-tamper) error=binding_mismatch ;;
    duplicate-key|duplicate-escaped|invalid-utf8) error=invalid_json ;;
  esac
  rejected 2 "$error" "$mode"
done
fixture missing-drafts;mv "$project/input/drafts.json" "$project/input/drafts.absent";before="$(sha256sum "$project/input/"* "$project/MEMORY.md" "$preview")";run
rejected 3 source_unavailable 'rascunho ausente'
fixture duplicate-arg;run --drafts input/drafts.json
rejected 2 usage 'argumento duplicado'
for schema in session-review-drafts-schema session-review-proposals-schema;do
  assert_file "$ROOT/templates/$schema.json" "propostas-conversa-local/6 $schema distribuído"
  parsed="$(perl -MJSON::PP -0777 -e 'my $d=decode_json(<>);print $d->{type}' "$ROOT/templates/$schema.json")"
  assert_eq object "$parsed" "propostas-conversa-local/6 $schema JSON válido"
done
report
