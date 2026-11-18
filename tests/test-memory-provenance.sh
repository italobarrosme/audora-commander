#!/usr/bin/env bash
# memoria-proveniente — fixtures locais, nenhum registro no workspace.
source "$(dirname "$0")/lib.sh"
PROV="$ROOT/hooks/memory-provenance"
assert_file "$PROV" "memoria-proveniente/1 auxiliar existe"
if [ ! -f "$PROV" ]; then report; exit 1; fi
json() { perl -MJSON::PP -0777 -e 'my $v=decode_json(join "",<STDIN>); for(@ARGV){$v=ref($v) eq "ARRAY"?$v->[$_]:$v->{$_}} print ref($v)?JSON::PP->new->canonical->encode($v):defined($v)?$v:"null";' "$@"; }
run() { out="$(bash "$PROV" "$@" 2>"$SP/err")"; code=$?; err="$(cat "$SP/err")"; }
project="$SP/projeto raíz"; mkdir -p "$project/docs/audora/memory"
printf 'private-canary-before\n' > "$project/MEMORY.md"
run capture --root "$project" --target MEMORY.md
assert_eq 0 "$code" "memoria-proveniente/1 captura"
assert_empty "$err" "memoria-proveniente/1 captura sem stderr"
printf '%s\n' "$out" > "$SP/before.json"
assert_eq memory-snapshot "$(printf '%s' "$out" | json kind)" "memoria-proveniente/1 kind snapshot"
assert_eq null "$(printf '%s' "$out" | json head)" "memoria-proveniente/1 sem histórico explícito"
assert_no_file "$project/docs/audora/provenance" "memoria-proveniente/1 capture somente leitura"
printf 'private-canary-after\n' > "$project/MEMORY.md"
after="$(sha256sum < "$project/MEMORY.md" | cut -d' ' -f1)"
run record --root "$project" --before "$SP/before.json" --actor agent --session-id session-secret --evidence-sha256 "$(printf evidence | sha256sum | cut -d' ' -f1)"
assert_eq 0 "$code" "memoria-proveniente/1 registra mudança"
event="$(printf '%s' "$out" | json event_id)"; first="$event"
event_file="$project/docs/audora/provenance/$event.json"
assert_file "$event_file" "memoria-proveniente/1 evento versionável"
body="$(cat "$event_file")"
assert_eq "$after" "$(printf '%s' "$body" | json targets 0 after_sha256)" "memoria-proveniente/1 hash depois raw"
assert_eq "$after" "$(sha256sum < "$project/MEMORY.md" | cut -d' ' -f1)" "memoria-proveniente/1 nunca escreve alvo"
assert_eq unknown "$(printf '%s' "$body" | json principal actor)" "memoria-proveniente/2 principal desconhecido"
assert_eq agent "$(printf '%s' "$body" | json claims actor)" "memoria-proveniente/2 declaração separada"
assert_eq unknown "$(printf '%s' "$body" | json principal session)" "memoria-proveniente/2 sessão desconhecida"
assert_eq unknown "$(printf '%s' "$body" | json approval)" "memoria-proveniente/7 aprovação não inventada"
assert_eq unverified "$(printf '%s' "$body" | json publication)" "memoria-proveniente/7 publicação não inventada"
assert_not_contains "$body" private-canary "memoria-proveniente/6 sem conteúdo bruto"
assert_not_contains "$body" session-secret "memoria-proveniente/6 sem sessão bruta"
run record --root "$project" --before "$SP/before.json" --actor agent --session-id session-secret --evidence-sha256 "$(printf evidence | sha256sum | cut -d' ' -f1)"
assert_eq 0 "$code" "memoria-proveniente/4 retry idêntico"
assert_eq "$first" "$(printf '%s' "$out" | json event_id)" "memoria-proveniente/4 mesmo ID"
assert_eq existing "$(printf '%s' "$out" | json status)" "memoria-proveniente/4 não duplica evento"
run verify --root "$project"
assert_eq 0 "$code" "memoria-proveniente/1 verify atual"
assert_eq consistent "$(printf '%s' "$out" | json ledger)" "memoria-proveniente/1 coerência não autenticação"
run record --root "$project" --before "$SP/before.json" --actor human
assert_eq 1 "$code" "memoria-proveniente/4 snapshot stale não vira mudança nova"
run capture --root "$project" --target MEMORY.md --target docs/audora/memory/new.md
printf '%s\n' "$out" > "$SP/create.json"
assert_eq null "$(printf '%s' "$out" | json targets 1 sha256)" "memoria-proveniente/5 ausência explícita antes"
printf '# novo\n' > "$project/docs/audora/memory/new.md"
run record --root "$project" --before "$SP/create.json"
assert_eq 0 "$code" "memoria-proveniente/5 criação aceita"
second="$(printf '%s' "$out" | json event_id)"
assert_eq "$first" "$(cat "$project/docs/audora/provenance/$second.json" | json previous_event)" "memoria-proveniente/1 cadeia global"
run capture --root "$project" --target docs/audora/memory/new.md
printf '%s\n' "$out" > "$SP/delete.json"; rm "$project/docs/audora/memory/new.md"
run record --root "$project" --before "$SP/delete.json"
assert_eq 0 "$code" "memoria-proveniente/5 remoção aceita"
third="$(printf '%s' "$out" | json event_id)"
assert_eq null "$(cat "$project/docs/audora/provenance/$third.json" | json targets 0 after_sha256)" "memoria-proveniente/5 ausência explícita depois"
printf 'externally-changed\n' > "$project/MEMORY.md"
run verify --root "$project"
assert_eq 1 "$code" "memoria-proveniente/3 verify detecta drift"
run capture --root "$project" --target MEMORY.md
assert_eq 1 "$code" "memoria-proveniente/3 captura recusa drift não reconciliado"
printf '# legado\n' > "$project/PRD.md"
run observe --root "$project" --target MEMORY.md --target PRD.md
assert_eq 0 "$code" "memoria-proveniente/3 observe misto"
fourth="$(printf '%s' "$out" | json event_id)"
observed="$(cat "$project/docs/audora/provenance/$fourth.json")"
assert_eq drift "$(printf '%s' "$observed" | json targets 0 kind)" "memoria-proveniente/3 diferença conhecida é drift"
assert_eq legacy "$(printf '%s' "$observed" | json targets 1 kind)" "memoria-proveniente/3 sem revisão é legacy"
assert_eq unknown "$(printf '%s' "$observed" | json claims actor)" "memoria-proveniente/3 não atribui última sessão"
run observe --root "$project" --target MEMORY.md --target PRD.md
assert_eq unchanged "$(printf '%s' "$out" | json status)" "memoria-proveniente/3 observação repetida não duplica"
run verify --root "$project"; assert_eq 0 "$code" "memoria-proveniente/3 reconciliação explícita"
other="$SP/other"; mkdir -p "$other"; cp "$project/MEMORY.md" "$other/MEMORY.md"
run record --root "$other" --before "$SP/before.json"
assert_eq 2 "$code" "memoria-proveniente/6 captura vinculada ao projeto"
# Fontes snapshot podem ser externas por seleção explícita, mas sem aliases.
run capture --root "$other" --target MEMORY.md
mkdir -p "$SP/snapshot-target" "$SP/links"
printf '%s\n' "$out" > "$SP/snapshot-target/before.json"
if perl -e 'symlink($ARGV[0],$ARGV[1]) or exit 1' "$SP/snapshot-target" "$SP/links/alias" 2>/dev/null && [ -L "$SP/links/alias" ]; then
  run record --root "$other" --before "$SP/links/alias/before.json"
  assert_eq 3 "$code" 'memoria-proveniente/6 snapshot com ancestral symlink recusado'
  perl -e 'symlink($ARGV[0],$ARGV[1]) or die $!' "$SP/snapshot-target" "$other/docs"
  run capture --root "$other" --target docs/audora/memory/outside.md
  assert_eq 3 "$code" 'memoria-proveniente/6 alvo por symlink recusado antes de leitura'
else
  echo 'SKIP: symlink real indisponível nesta plataforma'
fi
if command -v cygpath >/dev/null 2>&1 && command -v powershell.exe >/dev/null 2>&1; then
  export AUDORA_PROV_LINK="$(cygpath -w "$SP/links/junction")" AUDORA_PROV_TARGET="$(cygpath -w "$SP/snapshot-target")"
  powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_PROV_LINK -Target $env:AUDORA_PROV_TARGET | Out-Null' >/dev/null 2>&1
  if [ -L "$SP/links/junction" ]; then
    run record --root "$other" --before "$SP/links/junction/before.json"
    assert_eq 3 "$code" 'memoria-proveniente/6 snapshot com ancestral junction recusado'
    export AUDORA_PROV_LINK="$(cygpath -w "$other/docs")" AUDORA_PROV_TARGET="$(cygpath -w "$SP/snapshot-target")"
    powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_PROV_LINK -Target $env:AUDORA_PROV_TARGET | Out-Null' >/dev/null 2>&1
    run capture --root "$other" --target docs/audora/memory/outside.md
    assert_eq 3 "$code" 'memoria-proveniente/6 alvo por junction recusado antes de leitura'
  else echo 'SKIP: junction real indisponível nesta plataforma'; fi
  unset AUDORA_PROV_LINK AUDORA_PROV_TARGET
fi
for target in ../private.md .env docs/audora/provenance/evil.json docs/audora/memory/../private.md; do
  run capture --root "$project" --target "$target"
  assert_eq 2 "$code" "memoria-proveniente/6 alvo recusado $target"
done
run capture --root "$project" --target MEMORY.md --actor agent
assert_eq 2 "$code" "memoria-proveniente/6 opção não aplicável"
run capture --root "$project" --target MEMORY.md
printf '%s\n' "$out" > "$SP/type.json"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_); $d->{schema_version}="1"; $_=encode_json($d)' "$SP/type.json"
run record --root "$project" --before "$SP/type.json"
assert_eq 2 "$code" "memoria-proveniente/6 tipo schema estrito"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_); $d->{untrusted_text}="secret"; $_=encode_json($d)' "$SP/type.json"
run record --root "$project" --before "$SP/type.json"
assert_eq 2 "$code" "memoria-proveniente/6 campos extras recusados"
eol="$SP/eol"; mkdir -p "$eol"
printf 'same\n' > "$eol/MEMORY.md"
run capture --root "$eol" --target MEMORY.md
printf '%s\n' "$out" > "$SP/eol.json"
printf 'same\r\n' > "$eol/MEMORY.md"
run record --root "$eol" --before "$SP/eol.json"
assert_eq observed "$(printf '%s' "$out" | json status)" 'memoria-proveniente/1 hash de memória distingue EOL raw'
run capture --root "$eol" --target PRD.md
printf '%s\n' "$out" > "$SP/unchanged.json"
run record --root "$eol" --before "$SP/unchanged.json"
assert_eq unchanged "$(printf '%s' "$out" | json status)" 'memoria-proveniente/5 ausência inalterada não duplica'
run capture --root "$eol" --target MEMORY.md --target MEMORY.md
assert_eq 2 "$code" 'memoria-proveniente/6 alvos duplicados recusados'
declare -a many=()
for n in $(seq 1 201); do many+=(--target "docs/audora/memory/n$n.md"); done
run capture --root "$eol" "${many[@]}"
assert_eq 2 "$code" 'memoria-proveniente/6 limite de 200 alvos'
run capture --root "$eol" --target 'docs/audora/memory/nó-新.md'
assert_eq 0 "$code" 'memoria-proveniente/5 ID Unicode ausente aceito'
assert_contains "$out" 'nó-新.md' 'memoria-proveniente/5 ID Unicode não corrompido'
run record --root "$eol" --before "$SP/unchanged.json" --evidence-sha256 secret-canary
assert_eq 2 "$code" 'memoria-proveniente/6 evidência bruta recusada'
assert_not_contains "$out$err" secret-canary 'memoria-proveniente/6 erro não ecoa conteúdo sensível'
if command -v cygpath >/dev/null 2>&1; then
  for format in m w; do
    run capture --root "$eol" --target MEMORY.md
    printf '%s\n' "$out" > "$SP/native.json"
    printf 'native path %s\n' "$format" > "$eol/MEMORY.md"
    run record --root "$(cygpath -m "$eol")" --before "$(cygpath -"$format" "$SP/native.json")"
    assert_eq 0 "$code" "memoria-proveniente/6 snapshot nativo Windows formato $format"
  done
fi
cp "$event_file" "$SP/valid-event.json"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_); $d->{claims}{actor}="human"; $_=encode_json($d)' "$event_file"
run verify --root "$project"
assert_eq 2 "$code" "memoria-proveniente/4 adulteração detectada"
cp "$SP/valid-event.json" "$event_file"
printf '{"schema_version":1' > "$project/docs/audora/provenance/$(printf '%064d' 1).json"
run verify --root "$project"
assert_eq 2 "$code" "memoria-proveniente/7 evento incompleto não concluído"
rm "$project/docs/audora/provenance/$(printf '%064d' 1).json"
# Fork semanticamente válido com digest recalculado precisa ser detectado.
perl -MJSON::PP -MDigest::SHA=sha256_hex -0777 -e 'open $in,"<:raw",shift or die $!;$d=decode_json(<$in>);delete $d->{event_id};$d->{claims}{actor}="human";$j=JSON::PP->new->canonical->utf8;$id=sha256_hex($j->encode($d));$d->{event_id}=$id;open $f,">:raw","$ARGV[0]/$id.json" or die $!;print $f $j->encode($d),"\n"' "$event_file" "$project/docs/audora/provenance"
run verify --root "$project"
assert_eq 2 "$code" "memoria-proveniente/4 fork da cadeia detectado"
report
