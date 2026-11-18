#!/usr/bin/env bash
# memoria-permissionada/8 — cleanup gerenciado nunca cai no caminho Git legado.
source "$(dirname "$0")/lib.sh"
CLEANUP="$ROOT/hooks/cleanup"; MANAGED="$ROOT/hooks/cleanup-managed"
marker="$SP/marker"; mkdir -p "$marker/docs/audora/provenance/transactions" "$SP/fakebin"
printf '{}\n' > "$marker/docs/audora/provenance/transactions/store.json"
export AUDORA_CLEANUP_GIT_CANARY="$SP/git-called"
cat > "$SP/fakebin/git" <<'FAKE'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$AUDORA_CLEANUP_GIT_CANARY"
exit 99
FAKE
chmod +x "$SP/fakebin/git"
for mode in varrer contar aplicar; do
  args=("$mode"); [ "$mode" != aplicar ] || args+=("$SP/lote")
  out="$(cd "$marker" && PATH="$SP/fakebin:$PATH" bash "$CLEANUP" "${args[@]}" 2>&1)"; code=$?
  assert_eq 1 "$code" "memoria-permissionada/8 $mode legado recusa store marker"
  assert_contains "$out" 'managed_cleanup_required' "memoria-permissionada/8 $mode encaminha modo explícito"
  assert_no_file "$AUDORA_CLEANUP_GIT_CANARY" "memoria-permissionada/8 $mode não chama Git antes de recusar"
  rm -f "$AUDORA_CLEANUP_GIT_CANARY"
done
rm "$marker/docs/audora/provenance/transactions/store.json"
out="$(cd "$marker" && PATH="$SP/fakebin:$PATH" bash "$CLEANUP" varrer 2>&1)"; code=$?
assert_eq 1 "$code" 'memoria-permissionada/8 árvore incompleta recusa legado'
assert_contains "$out" 'managed_cleanup_required' 'memoria-permissionada/8 marker ausente não causa fallback'
assert_no_file "$AUDORA_CLEANUP_GIT_CANARY" 'memoria-permissionada/8 árvore incompleta não chama Git'
rm -f "$AUDORA_CLEANUP_GIT_CANARY"
assert_file "$MANAGED" 'memoria-permissionada/8 auxiliar gerenciado existe'
if [ ! -f "$MANAGED" ]; then report; exit 1; fi
source "$ROOT/tests/memory-store-lib.sh"
managed() { out="$(PATH="$SP/fakebin:$PATH" bash "$CLEANUP" "$@" 2>"$SP/cleanup-error")"; code=$?; err="$(cat "$SP/cleanup-error")"; }
project="$SP/projeto raíz"; new_project "$project"; mkdir -p "$project/docs/audora/arquivo" "$project/docs/audora/e2e"
printf '# old bytes\n' > "$project/docs/audora/arquivo/old.md"
printf '# race bytes\n' > "$project/docs/audora/arquivo/race.md"
printf '# stale bytes\n' > "$project/docs/audora/arquivo/stale.md"
printf '# crash a\n' > "$project/docs/audora/arquivo/crash-a.md"
printf '# crash b\n' > "$project/docs/audora/arquivo/crash-b.md"
printf 'ephemeral\n' > "$project/docs/audora/e2e/old.md"
init_project "$project"
assert_eq 0 "$code" 'memoria-permissionada/8 gateway real inicializado em fixture'
request_files "$SP/unsupported-early.json" "$revision" docs/audora/e2e/old.md __DELETE__
managed managed-plan --root "$project" --request "$SP/unsupported-early.json"
assert_eq 2 "$code" 'memoria-permissionada/8 helper recusa efêmero antes do gateway'
assert_contains "$out" 'unsupported_target' 'memoria-permissionada/8 diagnóstico de limite explícito'
assert_empty "$err" 'memoria-permissionada/8 helper compila sem warnings'
if command -v cygpath >/dev/null 2>&1; then
  managed managed-plan --root "$(cygpath -w "$project")" --request "$(cygpath -w "$SP/unsupported-early.json")"
  assert_eq 2 "$code" 'memoria-permissionada/8 caminhos nativos C:\ aceitos para validar request'
  assert_contains "$out" 'unsupported_target' 'memoria-permissionada/8 caminho nativo não vira erro de origem'
fi
mkdir -p "$SP/sourcefiles" "$SP/legacy-alias"; cp "$SP/unsupported-early.json" "$SP/sourcefiles/request.json"
probe_legacy_alias() {
  out="$(cd "$SP/legacy-alias" && PATH="$SP/fakebin:$PATH" bash "$CLEANUP" varrer 2>&1)"; code=$?
  assert_not_contains "$out" 'managed_cleanup_required' 'memoria-permissionada/1 alias docs sem store mantém entrada legada'
  assert_file "$AUDORA_CLEANUP_GIT_CANARY" 'memoria-permissionada/1 legado sem store chega ao probe Git original'
  rm -f "$AUDORA_CLEANUP_GIT_CANARY"
  mkdir -p "$SP/sourcefiles/audora/provenance/transactions"; printf '{}\n' > "$SP/sourcefiles/audora/provenance/transactions/store.json"
  out="$(cd "$SP/legacy-alias" && PATH="$SP/fakebin:$PATH" bash "$CLEANUP" varrer 2>&1)"; code=$?
  assert_contains "$out" 'managed_cleanup_required' 'memoria-permissionada/8 store visível por alias continua bloqueando legado'
  assert_no_file "$AUDORA_CLEANUP_GIT_CANARY" 'memoria-permissionada/8 store por alias recusa antes de Git'
}
case "${OSTYPE:-}" in
  msys*|cygwin*)
    export AUDORA_CLEANUP_LINK="$(cygpath -w "$SP/legacy-alias/docs")" AUDORA_CLEANUP_TARGET="$(cygpath -w "$SP/sourcefiles")"
    if powershell.exe -NoProfile -NonInteractive -Command 'New-Item -ItemType Junction -Path $env:AUDORA_CLEANUP_LINK -Target $env:AUDORA_CLEANUP_TARGET -ErrorAction Stop | Out-Null' >"$SP/junction.log" 2>&1; then
      managed managed-plan --root "$project" --request "$SP/legacy-alias/docs/request.json"
      assert_eq 3 "$code" 'memoria-permissionada/9 request em junction recusado'
      probe_legacy_alias
      powershell.exe -NoProfile -NonInteractive -Command '[System.IO.Directory]::Delete($env:AUDORA_CLEANUP_LINK)' >/dev/null
    else ko 'memoria-permissionada/9 fixture junction necessária'; fi
    unset AUDORA_CLEANUP_LINK AUDORA_CLEANUP_TARGET ;;
  *)
    if ln -s "$SP/sourcefiles" "$SP/legacy-alias/docs"; then
      managed managed-plan --root "$project" --request "$SP/legacy-alias/docs/request.json"
      assert_eq 3 "$code" 'memoria-permissionada/9 request em symlink recusado'
      probe_legacy_alias
      rm "$SP/legacy-alias/docs"
    else ko 'memoria-permissionada/9 fixture symlink necessária'; fi ;;
esac
cat > "$SP/policy.json" <<'POLICY'
{"schema_version":1,"mode":"managed-cooperative","principals":{"alice":{"role":"agent","nodes":["docs/audora/memory/n1.md"]},"curator":{"role":"curator","nodes":[]},"revisor":{"role":"reviewer","nodes":[]}}}
POLICY
runstore policy-enable --root "$project" --policy-file "$SP/policy.json" --acknowledge-cooperative
assert_eq 0 "$code" 'memoria-permissionada/8 política explícita ativada em fixture'
if [ "$code" -ne 0 ]; then printf 'policy-enable indisponível: %s\n' "$out"; report; exit 1; fi

snapshot() { find "$project" -path "$project/.audora" -prune -o -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum; }
approve() {
  perl -MJSON::PP -e 'my($src,$dst)=@ARGV;open my $f,"<:raw",$src or die $!;local $/;my $d=decode_json(<$f>);close $f;my %a=map {$_=>$d->{$_}} qw(schema_version operation base_revision policy_sha256 request_digest);$a{approved}=JSON::PP::true;open my $o,">:raw",$dst or die $!;print $o JSON::PP->new->canonical->encode(\%a);close $o;' "$1" "$2"
}
get_revision() { runstore revision --root "$project"; revision="$(jfield revision <<< "$out")"; }

get_revision
request_files "$SP/delete.json" "$revision" docs/audora/arquivo/old.md __DELETE__
before="$(snapshot)"
managed managed-plan --root "$project" --request "$SP/delete.json"
assert_eq 0 "$code" 'memoria-permissionada/8 prepare do gateway aceita request canônico'
assert_empty "$err" 'memoria-permissionada/8 helper não gera warnings'
assert_eq publish "$(jfield operation <<< "$out")" 'memoria-permissionada/8 binding de publicação explícito'
printf '%s\n' "$out" > "$SP/binding.json"
assert_eq "$before" "$(snapshot)" 'memoria-permissionada/8 preparar não escreve memória/recibos'
assert_no_file "$AUDORA_CLEANUP_GIT_CANARY" 'memoria-permissionada/8 preparar não chama Git'
managed managed-apply --root "$project" --request "$SP/delete.json"
assert_eq 2 "$code" 'memoria-permissionada/8 aplicar exige arquivo de aprovação explícito'
assert_eq "$before" "$(snapshot)" 'memoria-permissionada/8 ausência de aprovação preserva bytes'
approve "$SP/binding.json" "$SP/approval.json"
perl -MJSON::PP -0777 -pe '$d=decode_json($_);$d->{request_digest}="0"x64;$_=encode_json($d)' "$SP/approval.json" > "$SP/wrong.json"
managed managed-apply --root "$project" --request "$SP/delete.json" --approval-file "$SP/wrong.json"
assert_eq 1 "$code" 'memoria-permissionada/8 aprovação de outro conteúdo recusada'
assert_eq "$before" "$(snapshot)" 'memoria-permissionada/8 aprovação incorreta não persiste intent'
cp "$SP/approval.json" "$project/.audora/approval.json"
managed managed-apply --root "$project" --request "$SP/delete.json" --approval-file "$project/.audora/approval.json"
assert_eq 2 "$code" 'memoria-permissionada/8 aprovação interna ao projeto recusada'
assert_contains "$out" 'control_inside_project' 'memoria-permissionada/8 origem de aprovação não é conteúdo do projeto'
assert_eq "$before" "$(snapshot)" 'memoria-permissionada/8 aprovação interna não persiste intent'
old_hash="$(sha256sum < "$project/docs/audora/arquivo/old.md" | cut -d' ' -f1)"
managed managed-apply --root "$project" --request "$SP/delete.json" --approval-file "$SP/approval.json"
assert_eq 0 "$code" 'memoria-permissionada/8 limpeza aprovada usa publicação do gateway'
assert_empty "$err" 'memoria-permissionada/8 aplicação sem warnings'
assert_no_file "$project/docs/audora/arquivo/old.md" 'memoria-permissionada/8 alvo removido pela transação'
assert_file "$project/docs/audora/provenance/transactions/blobs/$old_hash.bin" 'memoria-permissionada/8 bytes anteriores duráveis'
assert_no_file "$AUDORA_CLEANUP_GIT_CANARY" 'memoria-permissionada/8 aplicar não chama Git'
managed managed-apply --root "$project" --request "$SP/delete.json" --approval-file "$SP/approval.json"
assert_eq 1 "$code" 'memoria-permissionada/8 base antiga não é reaplicada'

# Efêmeros não recebem proteção fictícia da transação canônica.
get_revision
request_files "$SP/unsupported.json" "$revision" docs/audora/e2e/old.md __DELETE__
managed managed-plan --root "$project" --request "$SP/unsupported.json"
assert_eq 2 "$code" 'memoria-permissionada/8 target efêmero explicitamente recusado'
assert_contains "$out" 'unsupported_target' 'memoria-permissionada/8 recusa não vira skip silencioso'
assert_file "$project/docs/audora/e2e/old.md" 'memoria-permissionada/8 efêmero preservado'

# Escritor vence deterministicamente após o plano: nenhum rollback restaura nó.
request_files "$SP/stale-clean.json" "$revision" docs/audora/arquivo/stale.md __DELETE__
managed managed-plan --root "$project" --request "$SP/stale-clean.json"
printf '%s\n' "$out" > "$SP/stale-binding.json"; approve "$SP/stale-binding.json" "$SP/stale-approval.json"
cp "$project/docs/audora/memory/n1.md" "$SP/newer-node.md"; printf '\nNewer agent bytes\n' >> "$SP/newer-node.md"
request_files "$SP/newer-agent.json" "$revision" docs/audora/memory/n1.md "$SP/newer-node.md"
runstore transact --root "$project" --principal alice --request "$SP/newer-agent.json"
assert_eq 0 "$code" 'memoria-permissionada/8 alteração concorrente publicada após o plano'
newer_snapshot="$(snapshot)"
managed managed-apply --root "$project" --request "$SP/stale-clean.json" --approval-file "$SP/stale-approval.json"
assert_eq 1 "$code" 'memoria-permissionada/8 limpeza preparada antes do escritor é stale'
assert_eq "$newer_snapshot" "$(snapshot)" 'memoria-permissionada/8 falha não restaura arquivos sobre mudança alheia'
assert_contains "$(cat "$project/docs/audora/memory/n1.md")" 'Newer agent bytes' 'memoria-permissionada/8 bytes do escritor preservados'
assert_file "$project/docs/audora/arquivo/stale.md" 'memoria-permissionada/8 alvo da limpeza stale preservado'

# Corrida real: publicação da limpeza e agente partem da MESMA revisão.
get_revision
request_files "$SP/race-clean.json" "$revision" docs/audora/arquivo/race.md __DELETE__
managed managed-plan --root "$project" --request "$SP/race-clean.json"
printf '%s\n' "$out" > "$SP/race-binding.json"; approve "$SP/race-binding.json" "$SP/race-approval.json"
cp "$project/docs/audora/memory/n1.md" "$SP/after-node.md"; printf '\nAgent concurrent bytes\n' >> "$SP/after-node.md"
request_files "$SP/race-agent.json" "$revision" docs/audora/memory/n1.md "$SP/after-node.md"
PATH="$SP/fakebin:$PATH" bash "$CLEANUP" managed-apply --root "$project" --request "$SP/race-clean.json" --approval-file "$SP/race-approval.json" > "$SP/clean-race.log" 2>&1 & clean_pid=$!
PATH="$SP/fakebin:$PATH" bash "$STORE" transact --root "$project" --principal alice --request "$SP/race-agent.json" > "$SP/agent-race.log" 2>&1 & agent_pid=$!
wait "$clean_pid"; clean_code=$?; wait "$agent_pid"; agent_code=$?
assert_eq '0 1' "$(printf '%s\n' "$clean_code" "$agent_code" | LC_ALL=C sort | paste -sd' ')" 'memoria-permissionada/8 exatamente um escritor vence a revisão'
if [ "$agent_code" -eq 0 ]; then
  assert_contains "$(cat "$project/docs/audora/memory/n1.md")" 'Agent concurrent bytes' 'memoria-permissionada/8 limpeza não restaura bytes sobre agente vencedor'
  assert_file "$project/docs/audora/arquivo/race.md" 'memoria-permissionada/8 limpeza stale não remove seu alvo'
else
  assert_not_contains "$(cat "$project/docs/audora/memory/n1.md")" 'Agent concurrent bytes' 'memoria-permissionada/8 escritor stale não altera nó'
  assert_no_file "$project/docs/audora/arquivo/race.md" 'memoria-permissionada/8 limpeza vencedora aplicada'
fi
assert_no_file "$AUDORA_CLEANUP_GIT_CANARY" 'memoria-permissionada/8 corrida não chama Git'

# Interrupção real depois do primeiro alvo: recover usa intent aprovado e blobs.
get_revision
request_files "$SP/crash.json" "$revision" docs/audora/arquivo/crash-a.md __DELETE__ docs/audora/arquivo/crash-b.md __DELETE__
managed managed-plan --root "$project" --request "$SP/crash.json"
assert_eq 0 "$code" 'memoria-permissionada/8 prepara lote de recuperação'
printf '%s\n' "$out" > "$SP/crash-binding.json"; approve "$SP/crash-binding.json" "$SP/crash-approval.json"
AUDORA_MEMORY_STORE_TESTING=1 AUDORA_MEMORY_STORE_PAUSE_MS=2000 PATH="$SP/fakebin:$PATH" bash "$CLEANUP" managed-apply --root "$project" --request "$SP/crash.json" --approval-file "$SP/crash-approval.json" > "$SP/crash.log" 2>&1 & crash_pid=$!
partial=0
for i in $(seq 1 200); do
  if [ ! -e "$project/docs/audora/arquivo/crash-a.md" ] && [ -e "$project/docs/audora/arquivo/crash-b.md" ]; then partial=1; break; fi
  kill -0 "$crash_pid" 2>/dev/null || break
  sleep 0.02
done
assert_eq 1 "$partial" 'memoria-permissionada/8 teste alcança aplicação parcial sob lock'
if [ "$partial" -eq 1 ]; then kill -KILL "$crash_pid"; fi
wait "$crash_pid" 2>/dev/null; crash_code=$?
[ "$crash_code" -ne 0 ] && ok || ko 'memoria-permissionada/8 processo interrompido de fato'
pending_snapshot="$(snapshot)"
managed managed-plan --root "$project" --request "$SP/crash.json"
assert_eq 1 "$code" 'memoria-permissionada/8 planejar não recupera intent pendente'
assert_eq "$pending_snapshot" "$(snapshot)" 'memoria-permissionada/8 planejar pendência é puro'
runstore recover --root "$project"
assert_eq 0 "$code" 'memoria-permissionada/8 recuperação completa intent aprovado'
assert_no_file "$project/docs/audora/arquivo/crash-a.md" 'memoria-permissionada/8 primeiro alvo no after conhecido'
assert_no_file "$project/docs/audora/arquivo/crash-b.md" 'memoria-permissionada/8 segundo alvo no after conhecido'
assert_no_file "$AUDORA_CLEANUP_GIT_CANARY" 'memoria-permissionada/8 crash/recovery sem Git'
unset AUDORA_CLEANUP_GIT_CANARY
report
