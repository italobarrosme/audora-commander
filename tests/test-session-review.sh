#!/usr/bin/env bash
# revisao-conversa-local — fixtures sintéticas; nenhuma leitura de logs pessoais.
source "$(dirname "$0")/lib.sh"
REVIEW="$ROOT/hooks/session-review"
fixture() {
  local mode="${1:-happy}"
  project="$SP/$mode raíz"; mkdir -p "$project/input"
  printf 'CANONICAL-MEMORY-CANARY\n' > "$project/MEMORY.md"
  perl -MJSON::PP -MDigest::SHA=sha256_hex -MCwd=abs_path -MEncode=decode,encode -e '
    my($root,$mode)=@ARGV;my $j=JSON::PP->new->canonical->utf8;
    my $cwd=decode("UTF-8",abs_path($root));
    my @d=({type=>"session_meta",payload=>{id=>"fixture-session",cwd=>$cwd}},
      {type=>"response_item",payload=>{type=>"message",role=>"user",content=>[{type=>"input_text",text=>"ol\x{e1} \x{1f331} selecionado"},{type=>"input_text",text=>"UNSELECTED-CANARY"}]}});
    my $pointer="/payload/content/0/text";my $text=$d[1]{payload}{content}[0]{text};
    if($mode=~/^(assistant|system|developer)$/){$d[1]{payload}{role}=$mode}
    if($mode=~/^(event-user|event-agent)$/){$d[1]={type=>"event_msg",payload=>{type=>$mode eq "event-user"?"user_message":"agent_message",message=>$text}};$pointer="/payload/message"}
    if($mode=~/^(tool|custom-tool|command)$/){$text=$mode eq "command"?"\$(touch EXECUTED-CANARY) `touch EXECUTED-CANARY` SECRET-SELECTED":$text;$d[1]={type=>"response_item",payload=>{type=>$mode eq "custom-tool"?"custom_tool_call_output":"function_call_output",output=>$text}};$pointer="/payload/output"}
    if($mode=~/^(eight|nine|4000|4001)$/){my $n=$mode eq "nine"?9:$mode eq "eight"?8:1;my $size=$mode eq "4001"?4001:4000;$text="x"x$size;$d[1]{payload}{content}=[map{{type=>"input_text",text=>$text}}1..$n]}
    if($mode eq "wrong-root"){$d[0]{payload}{cwd}="$cwd/input"}
    if($mode eq "wrong-session"){$d[0]{payload}{id}="another-session"}
    if($mode eq "missing-context"){$d[0]={type=>"event_msg",payload=>{type=>"token_count"}}}
    if($mode eq "turn-inherit"){push @d,{type=>"turn_context",payload=>{model=>"UNSELECTED-MODEL-CANARY"}}}
    if($mode eq "turn-conflict"){push @d,{type=>"turn_context",payload=>{session_id=>"another-session"}}}
    if($mode eq "nonstring"){$d[1]{payload}{content}[0]{text}={text=>"HIDDEN"}}
    if($mode eq "part-denied"){$d[1]{payload}{content}[0]{type}="image"}
    if($mode eq "line-large"){$d[1]{payload}{content}[1]{text}="x"x1048577}
    my @lines=map{$j->encode($_)}@d;my $raw=join("\n",@lines)."\n";
    if($mode eq "snapshot-boundary"){
      my $left=16777216-length($raw);my $empty=$j->encode({type=>"opaque",payload=>{text=>""}});
      while($left){my $size=$left>1048577?1048577:$left;my $line=$j->encode({type=>"opaque",payload=>{text=>"x"x($size-length($empty)-1)}});push @lines,$line;$left-=length($line)+1}
      $raw=join("\n",@lines)."\n";
    }
    my $manifest={schema_version=>1,kind=>"operator-selected-conversation-window",snapshot_sha256=>sha256_hex($raw),selected_bytes=>length($raw),selected_lines=>scalar(@lines),session_id_sha256=>sha256_hex("fixture-session"),line_map=>[map{{snapshot_line=>$_+1,original_line=>$_+11,sha256=>sha256_hex($lines[$_])}}0..$#lines]};
    if($mode eq "wrong-map"){$manifest->{line_map}[1]{sha256}="0"x64}
    my $mr=$j->encode($manifest);$text=encode("UTF-8",$text);
    my $selection={schema_version=>1,kind=>"session-review-selection",snapshot_sha256=>sha256_hex($raw),manifest_sha256=>sha256_hex($mr),excerpts=>[{line=>2,pointer=>$pointer,start_byte=>0,end_byte=>length($text),sha256=>sha256_hex($text)}]};
    my $pick=$selection->{excerpts}[0];
    if($mode=~/^(eight|nine)$/){$selection->{excerpts}=[map{{%$pick,pointer=>"/payload/content/$_/text"}}0..($mode eq "eight"?7:8)]}
    if($mode eq "snapshot-hash"){$selection->{snapshot_sha256}="0"x64}
    if($mode eq "manifest-hash"){$selection->{manifest_sha256}="0"x64}
    if($mode eq "text-hash"){$pick->{sha256}="0"x64}
    if($mode eq "pointer-denied"){$pick->{pointer}="/payload/role"}
    if($mode eq "unicode-cut"){$pick->{end_byte}=3;$pick->{sha256}=sha256_hex(substr($text,0,3))}
    if($mode eq "offset-string"){$pick->{start_byte}="0"}
    if($mode eq "outside"){$pick->{end_byte}=999}
    if($mode eq "zero-length"){$pick->{end_byte}=0}
    if($mode eq "extra-field"){$selection->{human_approved}=JSON::PP::true}
    if($mode eq "duplicate-excerpt"){push @{$selection->{excerpts}},{%$pick}}
    if($mode eq "overlap"){push @{$selection->{excerpts}},{%$pick,start_byte=>1,sha256=>sha256_hex(substr($text,1))}}
    my $sr=$j->encode($selection);
    if($mode eq "duplicate-key"){$sr=~s/\{/\{"kind":"session-review-selection",/}
    if($mode eq "duplicate-escaped"){$sr=~s/\{/\{"ki\\u006ed":"session-review-selection",/}
    if($mode eq "snapshot-large"){$raw="x"x16777217}
    if($mode eq "manifest-large"){$mr=" "x1048577}
    if($mode eq "selection-large"){$sr=" "x16385}
    if($mode eq "manifest-boundary"){$mr.=" "x(1048576-length($mr));$selection->{manifest_sha256}=sha256_hex($mr);$sr=$j->encode($selection)}
    if($mode eq "selection-boundary"){$sr.=" "x(16384-length($sr))}
    if($mode eq "invalid-utf8"){$sr="\xff"}
    for my $pair(["snapshot.jsonl",$raw],["manifest.json",$mr],["selection.json",$sr]){open my $f,">:raw","$root/input/$pair->[0]" or die $!;print $f $pair->[1];close $f or die $!}
  ' "$project" "$mode"
  before="$(sha256sum "$project/input/"* "$project/MEMORY.md")"
}
run() { out="$(bash "$REVIEW" prepare --root "$project" --snapshot input/snapshot.jsonl --manifest input/manifest.json --selection input/selection.json "$@" 2>"$SP/stderr")"; code=$?; }
jqkey() { perl -MJSON::PP -0777 -e 'my $d=decode_json(join "",<STDIN>);for(@ARGV){$d=ref($d) eq "ARRAY"?$d->[$_]:$d->{$_}}print ref($d)?JSON::PP->new->canonical->utf8->encode($d):defined($d)?$d:""' "$@"; }
fixture
run
assert_eq 0 "$code" 'revisao-conversa-local/1 happy path explícito prepara revisão'
if [ "$code" -ne 0 ]; then report; exit 1; fi
assert_eq prepared "$(jqkey status <<< "$out")" 'revisao-conversa-local/1 recibo preparado'
preview="$project/$(jqkey preview <<< "$out")"
assert_file "$preview" 'revisao-conversa-local/4 preview local publicado completo'
fixture root-dot
out="$(cd "$project" && bash "$REVIEW" prepare --root . --snapshot input/snapshot.jsonl --manifest input/manifest.json --selection input/selection.json 2>"$SP/stderr")";code=$?
assert_eq 0 "$code" 'revisao-conversa-local/1 raiz corrente explícita aceita'
if [ "$code" -ne 0 ]; then report; exit 1; fi
preview="$project/$(jqkey preview <<< "$out")"
data="$(cat "$preview")"
assert_eq inconclusive "$(jqkey status <<< "$data")" 'revisao-conversa-local/4 evidência inconclusiva'
assert_eq single-session "$(jqkey scope <<< "$data")" 'revisao-conversa-local/4 uma sessão'
assert_eq not-demonstrated "$(jqkey generalization <<< "$data")" 'revisao-conversa-local/4 não generaliza'
assert_eq true "$(jqkey human_review_required <<< "$data")" 'revisao-conversa-local/4 revisão humana obrigatória'
assert_eq unsupported "$(jqkey publication <<< "$data")" 'revisao-conversa-local/4 publicação indisponível'
assert_eq 0 "$(jqkey model_calls <<< "$data")" 'revisao-conversa-local/5 zero modelo'
assert_eq 12 "$(jqkey excerpts 0 original_line <<< "$data")" 'revisao-conversa-local/3 linha original'
assert_eq 2 "$(jqkey excerpts 0 snapshot_line <<< "$data")" 'revisao-conversa-local/3 linha do snapshot'
assert_contains "$data" 'olá 🌱 selecionado' 'revisao-conversa-local/2 Unicode preservado'
assert_not_contains "$data" 'UNSELECTED-CANARY' 'revisao-conversa-local/2 campo não escolhido excluído'
assert_not_contains "$data" "$project" 'revisao-conversa-local/4 caminho absoluto ausente'
assert_not_contains "$out" 'selecionado' 'revisao-conversa-local/2 stdout sem texto'
assert_empty "$(cat "$SP/stderr")" 'revisao-conversa-local/5 sem warnings'
assert_eq 1 "$(find "$project/.audora" -type f | wc -l | tr -d ' ')" 'revisao-conversa-local/5 só preview é criado'
assert_eq "$before" "$(sha256sum "$project/input/"* "$project/MEMORY.md")" 'revisao-conversa-local/5 fontes e memória preservadas'
preview_before="$(sha256sum < "$preview")"; run
assert_eq 3 "$code" 'revisao-conversa-local/5 destino existente não sobrescrito'
assert_eq output_exists "$(jqkey error <<< "$out")" 'revisao-conversa-local/5 código estável existente'
assert_eq "$preview_before" "$(sha256sum < "$preview")" 'revisao-conversa-local/5 bytes existentes preservados'

for mode in assistant event-user event-agent tool custom-tool command turn-inherit eight 4000 manifest-boundary selection-boundary snapshot-boundary; do
  fixture "$mode"; run
  assert_eq 0 "$code" "revisao-conversa-local/2 $mode permitido"
  assert_empty "$(cat "$SP/stderr")" "revisao-conversa-local/5 $mode stderr limpo"
  if [ "$code" -eq 0 ]; then
    data="$(cat "$project/$(jqkey preview <<< "$out")")"
    if [ "$mode" = eight ]; then
      assert_eq 8 "$(jqkey excerpt_count <<< "$out")" 'revisao-conversa-local/3 oito trechos'
      assert_eq 32000 "$(jqkey text_bytes <<< "$out")" 'revisao-conversa-local/3 teto total exato'
    fi
    if [ "$mode" = command ]; then
      assert_contains "$data" '$(touch EXECUTED-CANARY)' 'revisao-conversa-local/5 comando preservado como dado'
      assert_contains "$data" 'SECRET-SELECTED' 'revisao-conversa-local/4 sem promessa de sanitização'
      assert_no_file "$ROOT/EXECUTED-CANARY" 'revisao-conversa-local/5 texto nunca executado'
    fi
  fi
done

rejected() {
  local expected="$1" error="$2" label="$3"
  assert_eq "$expected" "$code" "revisao-conversa-local/2 $label recusado"
  assert_eq "$error" "$(jqkey error <<< "$out")" "revisao-conversa-local/2 $label código estável"
  assert_no_file "$project/.audora" "revisao-conversa-local/5 $label sem saída parcial"
  assert_eq "$before" "$(sha256sum "$project/input/"* "$project/MEMORY.md")" "revisao-conversa-local/5 $label fontes intactas"
  assert_empty "$(cat "$SP/stderr")" "revisao-conversa-local/5 $label stderr limpo"
}
for mode in system developer missing-context wrong-root wrong-session turn-conflict wrong-map snapshot-hash manifest-hash text-hash pointer-denied unicode-cut offset-string outside zero-length extra-field duplicate-excerpt overlap nine 4001 nonstring part-denied duplicate-key duplicate-escaped invalid-utf8 line-large snapshot-large manifest-large selection-large; do
  fixture "$mode"; run
  case "$mode" in
    system|developer|pointer-denied|unicode-cut|offset-string|outside|zero-length|duplicate-excerpt|overlap|4001|nonstring|part-denied) error=invalid_excerpt ;;
    missing-context) error=invalid_context ;;
    wrong-root|wrong-session|turn-conflict|wrong-map|snapshot-hash|manifest-hash|text-hash) error=binding_mismatch ;;
    extra-field|nine|selection-large) error=invalid_selection ;;
    duplicate-key|duplicate-escaped|invalid-utf8) error=invalid_json ;;
    line-large|snapshot-large) error=invalid_snapshot ;;
    manifest-large) error=invalid_manifest ;;
  esac
  rejected 2 "$error" "$mode"
done

fixture missing-file; mv "$project/input/snapshot.jsonl" "$project/input/snapshot.absent"; before="$(sha256sum "$project/input/"* "$project/MEMORY.md")";run
rejected 3 source_unavailable 'arquivo ausente'
fixture duplicate-arg; run --selection input/selection.json
rejected 2 usage 'argumento duplicado'
fixture traversal
out="$(bash "$REVIEW" prepare --root "$project" --snapshot input/../input/snapshot.jsonl --manifest input/manifest.json --selection input/selection.json 2>"$SP/stderr")";code=$?
rejected 3 unsafe_path traversal
fixture external
out="$(bash "$REVIEW" prepare --root "$project" --snapshot "$SP/happy raíz/input/snapshot.jsonl" --manifest input/manifest.json --selection input/selection.json 2>"$SP/stderr")";code=$?
rejected 3 unsafe_path 'fonte externa'
case "$(uname -s)" in
  MINGW*|MSYS*)
    fixture native-path
    out="$(bash "$REVIEW" prepare --root "$(cygpath -w "$project")" --snapshot "$(cygpath -w "$project/input/snapshot.jsonl")" --manifest "$(cygpath -w "$project/input/manifest.json")" --selection "$(cygpath -w "$project/input/selection.json")" 2>"$SP/stderr")";code=$?
    assert_eq 0 "$code" 'revisao-conversa-local/1 paths Windows nativos e mount tmp'
    assert_empty "$(cat "$SP/stderr")" 'revisao-conversa-local/5 paths nativos sem warnings'
    fixture junction
    export AUDORA_SESSION_REVIEW_LINK="$(cygpath -w "$project/linked")" AUDORA_SESSION_REVIEW_TARGET="$(cygpath -w "$project/input")"
    if powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_SESSION_REVIEW_LINK -Target $env:AUDORA_SESSION_REVIEW_TARGET -ErrorAction Stop | Out-Null' >"$SP/junction.log" 2>&1; then
      out="$(bash "$REVIEW" prepare --root "$project" --snapshot linked/snapshot.jsonl --manifest input/manifest.json --selection input/selection.json 2>"$SP/stderr")";code=$?
      rejected 3 unsafe_path 'junction de origem'
      powershell.exe -NoProfile -NonInteractive -Command '[System.IO.Directory]::Delete($env:AUDORA_SESSION_REVIEW_LINK)' >/dev/null
    else ko 'revisao-conversa-local/1 fixture junction indisponível'; fi
    unset AUDORA_SESSION_REVIEW_LINK AUDORA_SESSION_REVIEW_TARGET ;;
  *)
    fixture symlink
    if ln -s "$project/input" "$project/linked"; then
      out="$(bash "$REVIEW" prepare --root "$project" --snapshot linked/snapshot.jsonl --manifest input/manifest.json --selection input/selection.json 2>"$SP/stderr")";code=$?
      rejected 3 unsafe_path 'symlink de origem'
    else ko 'revisao-conversa-local/1 fixture symlink indisponível'; fi ;;
esac
for schema in session-review-selection-schema session-review-preview-schema; do
  assert_file "$ROOT/templates/$schema.json" "revisao-conversa-local/6 $schema distribuído"
  parsed="$(perl -MJSON::PP -0777 -e 'my $d=decode_json(<>);print $d->{type}' "$ROOT/templates/$schema.json")"
  assert_eq object "$parsed" "revisao-conversa-local/6 $schema JSON válido"
done
report
