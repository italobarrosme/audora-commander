#!/usr/bin/env bash
# memoria-transacional/2,/3 — primitivas reais antes do gateway.
source "$(dirname "$0")/lib.sh"
perl -MFcntl=:flock -MIO::Handle -e '
  my $p=shift;open my $f,">:raw",$p or die $!;
  print $f "old"; $f->flush or die "flush";
  my $sync=$f->sync; defined($sync) or die "sync";
  flock($f,LOCK_EX|LOCK_NB) or die "EX";
  my $pid=fork();defined($pid) or die "fork";
  if(!$pid){close $f;open my $g,"+<:raw",$p or die $!;exit(flock($g,LOCK_SH|LOCK_NB)?1:0)}
  waitpid($pid,0);die "SH bypass" if $?;
  flock($f,LOCK_UN) or die "unlock";close $f;
  open my $g,">:raw","$p.new" or die $!;print $g "new";close $g;
  rename("$p.new",$p) or die "replace";
  open my $r,"<:raw",$p or die $!;local $/;die "bytes" unless <$r> eq "new";
' "$SP/lock"
assert_eq 0 "$?" 'memoria-transacional/3 spike flock bloqueia reader e flush/rename funcionam'
assert_file "$ROOT/hooks/memory-store" 'memoria-transacional/3 gateway existe'
if [ ! -f "$ROOT/hooks/memory-store" ]; then report; exit 1; fi
source "$(dirname "$0")/memory-store-lib.sh"
p="$SP/race"; new_project "$p"; init_project "$p"
assert_eq 0 "$code" 'memoria-transacional/3 init fixture'
printf 'writer A\n' > "$SP/a"; printf 'writer B\n' > "$SP/b"
request_files "$SP/a.json" "$revision" PRD.md "$SP/a"
request_files "$SP/b.json" "$revision" PRD.md "$SP/b"
(bash "$STORE" transact --root "$p" --request "$SP/a.json" >"$SP/a.out"; printf '%s' "$?" >"$SP/a.code") & a=$!
(bash "$STORE" transact --root "$p" --request "$SP/b.json" >"$SP/b.out"; printf '%s' "$?" >"$SP/b.code") & b=$!
wait "$a"; wait "$b"
codes="$(cat "$SP/a.code" "$SP/b.code" | fold -w1 | sort | tr -d '\n')"
assert_eq 01 "$codes" 'memoria-transacional/3 um commit e um conflito reais'
runstore revision --root "$p"
assert_eq 0 "$code" 'memoria-transacional/3 estado após corrida coerente'

# Observa o primeiro arquivo aplicado enquanto o escritor ainda segura EX.
p="$SP/reader"; new_project "$p"; init_project "$p"
printf 'new PRD\n' > "$SP/prd"; printf 'new CHANGELOG\n' > "$SP/changelog"
request_files "$SP/pair.json" "$revision" PRD.md "$SP/prd" CHANGELOG.md "$SP/changelog"
(AUDORA_MEMORY_STORE_TESTING=1 AUDORA_MEMORY_STORE_PAUSE_MS=700 bash "$STORE" transact --root "$p" --request "$SP/pair.json" >"$SP/write.out"; printf '%s' "$?" >"$SP/write.code") & writer=$!
for i in $(seq 1 150); do [ -f "$p/CHANGELOG.md" ] && break; sleep .02; done
assert_file "$p/CHANGELOG.md" 'memoria-transacional/2 primeiro arquivo aplicado durante EX'
runstore read --root "$p" --target PRD.md --target CHANGELOG.md
assert_eq 0 "$code" 'memoria-transacional/2 leitor concorrente recebe snapshot'
wait "$writer"
assert_eq 0 "$(cat "$SP/write.code")" 'memoria-transacional/2 escritor terminou'
assert_eq "$(perl -MMIME::Base64=encode_base64 -0777 -ne 'print encode_base64($_,"")' "$SP/changelog")" "$(printf '%s' "$out" | jfield files 0 content_base64)" 'memoria-transacional/2 snapshot inclui primeiro depois'
assert_eq "$(perl -MMIME::Base64=encode_base64 -0777 -ne 'print encode_base64($_,"")' "$SP/prd")" "$(printf '%s' "$out" | jfield files 1 content_base64)" 'memoria-transacional/2 snapshot inclui segundo depois'
# A identidade do arquivo de lock é permanente entre operações.
assert_file "$p/.audora/memory-store.lock" 'memoria-transacional/3 lock não apagado'
report
