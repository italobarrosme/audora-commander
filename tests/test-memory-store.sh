#!/usr/bin/env bash
# memoria-transacional/1,/2,/4,/7,/8 — fixture local, sem ativação real.
source "$(dirname "$0")/lib.sh"
STORE="$ROOT/hooks/memory-store"
assert_file "$STORE" 'memoria-transacional/1 gateway existe'
if [ ! -f "$STORE" ]; then report; exit 1; fi
source "$(dirname "$0")/memory-store-lib.sh"
p="$SP/projeto raíz"; new_project "$p"
runstore revision --root "$p"
assert_eq 1 "$code" 'memoria-transacional/1 legado não ativado'
assert_no_file "$p/.audora" 'memoria-transacional/1 leitura legado não cria pasta'
runstore init --root "$p"
assert_eq 2 "$code" 'memoria-transacional/1 backup bruto exige ciência explícita'
assert_no_file "$p/docs/audora/provenance" 'memoria-transacional/1 sem ciência não cria ledger'
init_project "$p"
assert_eq 0 "$code" 'memoria-transacional/1 init válido'
assert_empty "$err" 'memoria-transacional/1 sem warnings'
assert_eq raw-plaintext "$(printf '%s' "$out" | jfield backup_format)" 'memoria-transacional/9 backup não cifrado'
assert_file "$p/docs/audora/provenance/transactions/store.json" 'memoria-transacional/1 marcador canônico'
first="$revision"
runstore read --root "$p" --target PRD.md --target docs/audora/memory/novo.md
assert_eq 0 "$code" 'memoria-transacional/2 leitura gerenciada'
assert_eq "$first" "$(printf '%s' "$out" | jfield revision)" 'memoria-transacional/2 revisão lida'
actual="$(printf '%s' "$out" | jfield files 0 content_base64)"
assert_eq "$(perl -MMIME::Base64=encode_base64 -0777 -ne 'print encode_base64($_,"")' "$p/PRD.md")" "$actual" 'memoria-transacional/2 CRLF exato preservado'
assert_eq null "$(printf '%s' "$out" | jfield files 1 content_base64)" 'memoria-transacional/2 alvo ausente null'
printf 'byte-after\n' > "$SP/after"
request_files "$SP/request.json" "$first" PRD.md "$SP/after"
runstore transact --root "$p" --request "$SP/request.json"
assert_eq 0 "$code" 'memoria-transacional/4 transação válida'
second="$(printf '%s' "$out" | jfield revision)"
assert_eq "$(sha256sum < "$SP/after")" "$(sha256sum < "$p/PRD.md")" 'memoria-transacional/4 bytes aplicados'
[ "$first" != "$second" ] && ok || ko 'memoria-transacional/3 revisão mudou'
runstore read --root "$p" --expected "$first" --target PRD.md
assert_eq 1 "$code" 'memoria-transacional/2 expected antigo recusa'
runstore transact --root "$p" --request "$SP/request.json"
assert_eq 1 "$code" 'memoria-transacional/3 CAS base antiga recusa'
runstore rollback --root "$p" --transaction "$second" --base "$second"
assert_eq 0 "$code" 'memoria-transacional/7 inversa aceita'
third="$(printf '%s' "$out" | jfield revision)"
assert_eq 'byte-before' "$(tr -d '\r\n' < "$p/PRD.md")" 'memoria-transacional/7 bytes anteriores restaurados'
[ "$third" != "$first" ] && [ "$third" != "$second" ] && ok || ko 'memoria-transacional/7 inversa é novo registro'
assert_file "$p/docs/audora/provenance/transactions/records/$second.json" 'memoria-transacional/7 histórico mantido'
# Novo aprendizado e remoção de arquivo sem invariant estrutural.
request_files "$SP/create.json" "$third" docs/audora/aprendizados.md "$SP/after" PRD.md __DELETE__
runstore transact --root "$p" --request "$SP/create.json"
assert_eq 0 "$code" 'memoria-transacional/4 criação e remoção juntas'
fourth="$(printf '%s' "$out" | jfield revision)"
assert_no_file "$p/PRD.md" 'memoria-transacional/4 remoção explícita'
assert_file "$p/docs/audora/aprendizados.md" 'memoria-transacional/4 criação explícita'
# Árvore inválida não pode deixar sequer o primeiro arquivo alterado.
printf 'sem schema\n' > "$SP/invalid"
request_files "$SP/bad.json" "$fourth" MEMORY.md "$SP/invalid" PRD.md "$SP/after"
runstore transact --root "$p" --request "$SP/bad.json"
assert_eq 2 "$code" 'memoria-transacional/4 schema ausente recusa'
assert_no_file "$p/PRD.md" 'memoria-transacional/4 falha preserva outros alvos'
cp "$p/docs/audora/memory/n1.md" "$SP/node-bad"; sed -i 's/estado: in-progress/estado: planned/' "$SP/node-bad"
request_files "$SP/bad.json" "$fourth" docs/audora/memory/n1.md "$SP/node-bad"
runstore transact --root "$p" --request "$SP/bad.json"
assert_eq 2 "$code" 'memoria-transacional/4 estado divergente recusa'
request_files "$SP/bad.json" "$fourth" ../fora.md "$SP/after"
runstore transact --root "$p" --request "$SP/bad.json"
assert_eq 2 "$code" 'memoria-transacional/8 traversal recusa'
request_files "$SP/bad.json" "$fourth" PRD.md "$SP/after"
perl -MJSON::PP -0777 -pi -e '$d=decode_json($_);$d->{schema_version}="1";$_=encode_json($d)' "$SP/bad.json"
runstore transact --root "$p" --request "$SP/bad.json"
assert_eq 2 "$code" 'memoria-transacional/8 tipo schema estrito'
runstore read --root "$p" --target .env
assert_eq 2 "$code" 'memoria-transacional/8 alvo fora allowlist'
# Sem órfãos ou dependências ausentes, incluindo nomes Unicode.
cp "$p/docs/audora/memory/n1.md" "$SP/orphan"
request_files "$SP/bad.json" "$fourth" docs/audora/memory/órfão.md "$SP/orphan"
runstore transact --root "$p" --request "$SP/bad.json"
assert_eq 2 "$code" 'memoria-transacional/4 nó órfão Unicode recusa'
cp "$p/docs/audora/memory/n1.md" "$SP/deps"; sed -i 's/depende-de: \[\]/depende-de: [missing]/' "$SP/deps"
request_files "$SP/bad.json" "$fourth" docs/audora/memory/n1.md "$SP/deps"
runstore transact --root "$p" --request "$SP/bad.json"
assert_eq 2 "$code" 'memoria-transacional/4 dependência ausente recusa'
sed -i 's/\[missing\]/[n1]/' "$SP/deps"
request_files "$SP/bad.json" "$fourth" docs/audora/memory/n1.md "$SP/deps"
runstore transact --root "$p" --request "$SP/bad.json"
assert_eq 2 "$code" 'memoria-transacional/4 ciclo recusa'
request_files "$SP/unicode.json" "$fourth" docs/audora/arquivo/memória.md "$SP/after"
runstore transact --root "$p" --request "$SP/unicode.json"
assert_eq 0 "$code" 'memoria-transacional/8 alvo Unicode válido'
unicode_revision="$(printf '%s' "$out" | jfield revision)"
runstore read --root "$p" --target docs/audora/arquivo/memória.md --expected "$unicode_revision" --no-recover
assert_eq 0 "$code" 'memoria-transacional/2 snapshot Unicode puro'
assert_eq docs/audora/arquivo/memória.md "$(printf '%s' "$out" | jfield files 0 path)" 'memoria-transacional/2 identidade Unicode preservada'
if command -v cygpath >/dev/null 2>&1; then
  runstore read --root "$(cygpath -w "$p")" --target PRD.md
  assert_eq 0 "$code" 'memoria-transacional/8 root nativo Windows aceito'
  request_files "$SP/native.json" "$unicode_revision" PRD.md "$SP/after"
  runstore transact --root "$(cygpath -w "$p")" --request "$(cygpath -w "$SP/native.json")"
  assert_eq 0 "$code" 'memoria-transacional/8 request nativo Windows aceito'
fi
printf 'outside\n' > "$p/PRD.md"
runstore revision --root "$p"
assert_eq 1 "$code" 'memoria-transacional/6 drift externo recusa'
assert_eq outside "$(cat "$p/PRD.md")" 'memoria-transacional/6 drift intacto'
# Alias de caixa não pode publicar intent nem aplicar metade no Windows.
p="$SP/case-alias";new_project "$p";init_project "$p"
case_revision="$revision";printf 'UPPER\n' > "$SP/upper";printf 'lower\n' > "$SP/lower"
request_files "$SP/case.json" "$case_revision" docs/audora/arquivo/A.md "$SP/upper" docs/audora/arquivo/a.md "$SP/lower"
record_count="$(find "$p/docs/audora/provenance/transactions/records" -type f | wc -l)"
runstore transact --root "$p" --request "$SP/case.json"
assert_eq 2 "$code" 'memoria-transacional/4 aliases de caixa recusados antes de aplicar'
assert_no_file "$p/docs/audora/arquivo/A.md" 'memoria-transacional/4 alias maiúsculo não criado'
assert_no_file "$p/docs/audora/arquivo/a.md" 'memoria-transacional/4 alias minúsculo não criado'
assert_eq "$record_count" "$(find "$p/docs/audora/provenance/transactions/records" -type f | wc -l)" 'memoria-transacional/4 alias não publica intent'
runstore recover --root "$p"
assert_eq 0 "$code" 'memoria-transacional/4 estado permanece recuperado após recusa'
assert_eq "$case_revision" "$(printf '%s' "$out" | jfield revision)" 'memoria-transacional/4 revisão permanece após recusa'

# Renomear só a caixa na mesma transação também é ambíguo no Windows.
p="$SP/case-rename";new_project "$p";init_project "$p"
request_files "$SP/case-first.json" "$revision" docs/audora/arquivo/B.md "$SP/upper"
runstore transact --root "$p" --request "$SP/case-first.json"
rename_revision="$(printf '%s' "$out" | jfield revision)"
request_files "$SP/case-rename.json" "$rename_revision" docs/audora/arquivo/B.md __DELETE__ docs/audora/arquivo/b.md "$SP/lower"
record_count="$(find "$p/docs/audora/provenance/transactions/records" -type f | wc -l)"
runstore transact --root "$p" --request "$SP/case-rename.json"
assert_eq 2 "$code" 'memoria-transacional/8 rename apenas caixa recusado'
assert_eq UPPER "$(cat "$p/docs/audora/arquivo/B.md")" 'memoria-transacional/8 rename recusado preserva bytes'
assert_eq "$record_count" "$(find "$p/docs/audora/provenance/transactions/records" -type f | wc -l)" 'memoria-transacional/8 rename recusado preserva intents'

# Intent com digest válido mas mapa ambíguo também é entrada não confiável.
p="$SP/case-record";new_project "$p";init_project "$p"
perl -MJSON::PP -MDigest::SHA=sha256_hex -e '
  my($dir,$head)=@ARGV;my $j=JSON::PP->new->canonical->utf8;
  open my $f,"<:raw","$dir/records/$head.json" or die $!;local $/;my $v=$j->decode(<$f>);close $f;
  $v->{before}={%{$v->{after}}};$v->{after}{"docs/audora/arquivo/A.md"}=$v->{after}{"PRD.md"};$v->{after}{"docs/audora/arquivo/a.md"}=$v->{after}{"MEMORY.md"};
  $v->{parent_revision}=$head;$v->{operation}="change";delete $v->{transaction_id};my $id=sha256_hex($j->encode($v));$v->{transaction_id}=$id;
  open my $g,">:raw","$dir/records/$id.json" or die $!;print $g $j->encode($v);close $g;
' "$p/docs/audora/provenance/transactions" "$revision"
runstore recover --root "$p"
assert_eq 2 "$code" 'memoria-transacional/8 mapa canônico com aliases recusado'
assert_no_file "$p/docs/audora/arquivo/A.md" 'memoria-transacional/8 recovery ambíguo não toca primeiro alvo'
assert_no_file "$p/docs/audora/arquivo/a.md" 'memoria-transacional/8 recovery ambíguo não toca segundo alvo'
report
