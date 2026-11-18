#!/usr/bin/env bash
# distribuicao-verificavel — doctor é somente leitura; nenhum cliente real roda.
source "$(dirname "$0")/lib.sh"
cd "$ROOT" || exit 1
DOCTOR="$ROOT/hooks/doctor"
assert_file "$DOCTOR" "distribuicao-verificavel/1 doctor existe"
if [ ! -f "$DOCTOR" ]; then report; exit 1; fi
json() { perl -MJSON::PP -0777 -e 'my $d=decode_json(join "",<STDIN>); for my $k (@ARGV) { $d=$d->{$k}; } print ref($d) ? JSON::PP->new->canonical->encode($d) : $d;' "$@"; }
# Cada cenário usa a mesma cópia-base; edições paralelas do workspace não
# devem parecer divergência entre fixtures que deveriam ser equivalentes.
package_source="$SP/package-source"; mkdir -p "$package_source"
cp -R "$ROOT/.claude-plugin" "$ROOT/skills" "$ROOT/agents" "$ROOT/hooks" "$ROOT/templates" "$ROOT/install.sh" "$ROOT/install.cmd" "$package_source/"
copy_runtime() {
  mkdir -p "$1"
  cp -R "$package_source/.claude-plugin" "$package_source/skills" "$package_source/agents" "$package_source/hooks" "$package_source/templates" "$package_source/install.sh" "$package_source/install.cmd" "$1/"
}
runcheck() { out="$(bash "$DOCTOR" check --root "$1" --expected "$SP/expected.json" "${@:2}" 2>"$SP/err")"; code=$?; err="$(cat "$SP/err")"; }
snapshot() { (cd "$1" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum); }
good="$SP/good raíz"; copy_runtime "$good"
bash "$DOCTOR" manifest --root "$good" > "$SP/expected.json"; code=$?
assert_eq 0 "$code" "distribuicao-verificavel/1 gera manifesto"
assert_eq 1 "$(json schema_version < "$SP/expected.json")" "distribuicao-verificavel/1 schema manifesto"
bash "$DOCTOR" manifest --root "$good" > "$SP/repeated.json"
assert_eq "$(cat "$SP/expected.json")" "$(cat "$SP/repeated.json")" "distribuicao-verificavel/1 manifesto determinístico"
before="$(snapshot "$good")"; expected_before="$(sha256sum < "$SP/expected.json")"
runcheck "$good"
assert_eq 0 "$code" "distribuicao-verificavel/1 distribuição completa saudável"
assert_eq healthy "$(printf '%s' "$out" | json status)" "distribuicao-verificavel/1 status saudável"
assert_eq healthy "$(printf '%s' "$out" | json integrity)" "distribuicao-verificavel/1 integridade saudável"
assert_empty "$err" "distribuicao-verificavel/1 saudável sem stderr"
assert_eq "$before" "$(snapshot "$good")" "distribuicao-verificavel/7 check não escreve alvo"
assert_eq "$expected_before" "$(sha256sum < "$SP/expected.json")" "distribuicao-verificavel/7 check não escreve esperado"
printf 'private-canary\000invalid-utf8\377' > "$good/.env"
mkdir -p "$good/docs"; printf 'private-study\n' > "$good/docs/private.md"
runcheck "$good"
assert_eq 0 "$code" "distribuicao-verificavel/7 dados pessoais fora do inventário"
assert_not_contains "$out" 'private-canary' "distribuicao-verificavel/7 conteúdo pessoal não coletado"
runcheck "$good" --harness claude
assert_eq 1 "$code" "distribuicao-verificavel/5 integração não comprovada degrada"
assert_eq degraded "$(printf '%s' "$out" | json status)" "distribuicao-verificavel/5 status degradado"
assert_contains "$out" '"integration":"unverified"' "distribuicao-verificavel/5 não inventa integração"
assert_contains "$out" '"script_probe":"not_run"' "distribuicao-verificavel/5 não executa código do alvo"
assert_contains "$out" 'post-write-detection' "distribuicao-verificavel/5 semântica posterior à escrita"
runcheck "$good" --harness codex
assert_eq 1 "$code" "distribuicao-verificavel/5 Codex não comprovado degrada"
# EOL somente: todos os arquivos do pacote são texto declarado.
eol="$SP/eol"; copy_runtime "$eol"
perl -pi -e 's/\r?\n/\r\n/g' "$eol/skills/memory/SKILL.md"
runcheck "$eol"
assert_eq 0 "$code" "distribuicao-verificavel/3 LF e CRLF normalizam igual"
same="$SP/same-version"; copy_runtime "$same"
printf '\n# divergência\n' >> "$same/skills/memory/SKILL.md"
runcheck "$same"
assert_eq 2 "$code" "distribuicao-verificavel/2 mesma versão conteúdo diferente reprova"
assert_contains "$out" 'skills/memory/SKILL.md' "distribuicao-verificavel/2 nomeia divergência"
assert_eq invalid "$(printf '%s' "$out" | json status)" "distribuicao-verificavel/2 status inválido"
missing="$SP/missing"; copy_runtime "$missing"
rm "$missing/skills/memory/references/compactar.md"
runcheck "$missing"
assert_eq 2 "$code" "distribuicao-verificavel/4 reference ausente reprova"
assert_contains "$out" 'skills/memory/references/compactar.md' "distribuicao-verificavel/4 nomeia reference"
printf 'extra\n' > "$missing/hooks/unexpected"
runcheck "$missing"
assert_contains "$out" 'hooks/unexpected' "distribuicao-verificavel/2 detecta arquivo não esperado"
docs="$SP/docs-only"; mkdir -p "$docs/docs"; printf 'estudo\n' > "$docs/docs/a.md"
runcheck "$docs"
assert_eq 2 "$code" "distribuicao-verificavel/1 cache só docs reprova"
assert_contains "$out" '.claude-plugin/plugin.json' "distribuicao-verificavel/1 nomeia manifesto obrigatório"
# Manifesto deve ter estrutura e inventário completos; nomes são dados.
cp "$SP/expected.json" "$SP/bad.json"
perl -MJSON::PP -0777 -i -pe 'my $d=decode_json($_); $d->{files}[0]{path}="../outside"; $_=JSON::PP->new->canonical->encode($d);' "$SP/bad.json"
out="$(bash "$DOCTOR" check --root "$good" --expected "$SP/bad.json" 2>"$SP/err")"; code=$?
assert_eq 2 "$code" "distribuicao-verificavel/8 path traversal no esperado recusado"
assert_contains "$out" 'unsafe_manifest_path' "distribuicao-verificavel/8 motivo de recusa"
printf '{bad' > "$SP/bad.json"
out="$(bash "$DOCTOR" check --root "$good" --expected "$SP/bad.json" 2>"$SP/err")"; code=$?
assert_eq 2 "$code" "distribuicao-verificavel/8 JSON inválido recusado"
assert_contains "$out" 'invalid_expected_manifest' "distribuicao-verificavel/8 diagnóstico estruturado"
# Os tipos JSON fazem parte do contrato; strings numéricas não são números.
for malformed_type in version size; do
  perl -MJSON::PP -0777 -e '
    my $d=decode_json(join "",<STDIN>);
    if ($ARGV[0] eq "version") { $d->{schema_version}="1"; }
    else { $d->{files}[0]{size}=sprintf "%s",$d->{files}[0]{size}; }
    print JSON::PP->new->canonical->encode($d);
  ' "$malformed_type" < "$SP/expected.json" > "$SP/bad-type.json"
  out="$(bash "$DOCTOR" check --root "$good" --expected "$SP/bad-type.json" 2>"$SP/err")"; code=$?
  assert_eq 2 "$code" "distribuicao-verificavel/8 tipo JSON $malformed_type inválido recusado"
done
incomplete="$SP/incomplete-source"; copy_runtime "$incomplete"
rm "$incomplete/skills/memory/references/compactar.md"
out="$(bash "$DOCTOR" manifest --root "$incomplete" 2>"$SP/err")"; code=$?
assert_eq 2 "$code" 'distribuicao-verificavel/4 fonte sem reference obrigatória não gera expected saudável'
assert_contains "$out" 'skills/memory/references/compactar.md' 'distribuicao-verificavel/4 fonte incompleta nomeia reference'
incomplete_template="$SP/incomplete-template"; copy_runtime "$incomplete_template"
rm "$incomplete_template/templates/gate-template.md"
out="$(bash "$DOCTOR" manifest --root "$incomplete_template" 2>"$SP/err")"; code=$?
assert_eq 2 "$code" 'distribuicao-verificavel/4 fonte sem template obrigatório não gera expected saudável'
badcaps="$SP/bad-capabilities"; copy_runtime "$badcaps"
perl -MJSON::PP -0777 -i -pe 'my $d=decode_json($_); $d->{harnesses}{claude}{capabilities}[0]{declared}="false"; $_=JSON::PP->new->canonical->encode($d);' "$badcaps/templates/harness-capabilities.json"
out="$(bash "$DOCTOR" manifest --root "$badcaps" 2>"$SP/err")"; code=$?
assert_eq 2 "$code" "distribuicao-verificavel/5 boolean inválido na capacidade recusado"
assert_contains "$out" 'invalid_capability_contract' "distribuicao-verificavel/5 contrato inválido nomeado"
badcapversion="$SP/bad-capability-version"; copy_runtime "$badcapversion"
perl -MJSON::PP -0777 -i -pe 'my $d=decode_json($_); $d->{schema_version}="1"; $_=JSON::PP->new->canonical->encode($d);' "$badcapversion/templates/harness-capabilities.json"
out="$(bash "$DOCTOR" manifest --root "$badcapversion" 2>"$SP/err")"; code=$?
assert_eq 2 "$code" 'distribuicao-verificavel/5 versão numérica do contrato é estrita'
# Um alvo jamais recebe execução de seus hooks durante doctor.
readonly="$SP/readonly"; copy_runtime "$readonly"
printf '#!/bin/sh\ntouch "%s"\n' "$SP/SHOULD_NOT_EXIST" > "$readonly/hooks/session-start"
runcheck "$readonly" --harness claude
assert_eq 2 "$code" "distribuicao-verificavel/7 script alterado é apenas comparado"
assert_no_file "$SP/SHOULD_NOT_EXIST" "distribuicao-verificavel/7 alvo não executado"
# Escapes por link não devem ler conteúdo fora da raiz.
links="$SP/links"; copy_runtime "$links"
mkdir -p "$SP/outside"; printf 'outside-secret-canary\n' > "$SP/outside/secret"
rm -f "$links/hooks/session-start"
MSYS=winsymlinks:nativestrict ln -s "$SP/outside/secret" "$links/hooks/session-start" 2>/dev/null || true
if [ -L "$links/hooks/session-start" ]; then
  runcheck "$links"
  assert_eq 2 "$code" "distribuicao-verificavel/8 symlink externo recusado"
  assert_contains "$out" 'unsafe_link' "distribuicao-verificavel/8 motivo link"
  assert_not_contains "$out$err" 'outside-secret-canary' "distribuicao-verificavel/8 não retorna conteúdo externo"
else
  echo "SKIP: criação de symlink real indisponível neste ambiente"
fi
if command -v cygpath >/dev/null 2>&1 && command -v powershell.exe >/dev/null 2>&1; then
  AUDORA_TEST_JUNCTION="$(cygpath -w "$good/hooks/escape")" AUDORA_TEST_TARGET="$(cygpath -w "$SP/outside")" \
    powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_TEST_JUNCTION -Target $env:AUDORA_TEST_TARGET | Out-Null' >/dev/null 2>&1
  if [ -L "$good/hooks/escape" ]; then
    runcheck "$good"
    assert_eq 2 "$code" "distribuicao-verificavel/8 junction externo recusado"
    assert_contains "$out" 'unsafe_link' "distribuicao-verificavel/8 junction nomeado"
    assert_not_contains "$out$err" 'outside-secret-canary' "distribuicao-verificavel/8 junction não vaza conteúdo externo"
  else
    echo "SKIP: criação de junction real indisponível"
  fi
fi
# Nome inválido não pode virar outro path Unicode no manifesto portátil.
badnames="$SP/bad-names"; copy_runtime "$badnames"
if perl -MEncode=decode,FB_CROAK -e '
  my $dir="$ARGV[0]/hooks";
  open my $fh, ">", "$dir/raw-\xff" or exit 1;
  print $fh "valid text\n"; close $fh;
  opendir my $dh,$dir or exit 1;
  my $invalid=0;
  while (defined(my $name=readdir $dh)) {
    my $copy=$name;
    $invalid=1 unless eval { decode("UTF-8",$copy,FB_CROAK); 1 };
  }
  closedir $dh; exit($invalid ? 0 : 1);
' "$badnames"; then
  out="$(bash "$DOCTOR" manifest --root "$badnames" 2>"$SP/err")"; code=$?
  assert_eq 2 "$code" 'distribuicao-verificavel/8 nome de arquivo UTF-8 inválido recusado'
  assert_contains "$out" 'invalid_path_encoding' 'distribuicao-verificavel/8 encoding inválido é explícito'
else
  echo 'SKIP: filesystem não expõe nomes com bytes UTF-8 inválidos'
fi
# Erros de CLI não parecem distribuição íntegra.
out="$(bash "$DOCTOR" check --root "$good" --harness imaginary 2>"$SP/err")"; code=$?
assert_eq 3 "$code" "distribuicao-verificavel/8 uso inválido sai 3"
out="$(bash "$DOCTOR" check --root "$good" 2>"$SP/err")"; code=$?
assert_eq 3 "$code" "distribuicao-verificavel/8 esperado explícito obrigatório"
out="$(PATH="$SP/no-perl" /usr/bin/bash "$DOCTOR" manifest --root "$good" 2>"$SP/err")"; code=$?
assert_eq 3 "$code" "distribuicao-verificavel/8 runtime ausente é infraestrutura"
assert_contains "$out" 'missing_runtime' "distribuicao-verificavel/8 runtime ausente estruturado"
report
