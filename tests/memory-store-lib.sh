# Helpers de fixtures E4; requer tests/lib.sh carregado pelo teste.
STORE="$ROOT/hooks/memory-store"
jfield() { perl -MJSON::PP -0777 -e 'binmode STDOUT,":encoding(UTF-8)";my $v=decode_json(join "",<STDIN>);for(@ARGV){$v=ref($v) eq "ARRAY"?$v->[$_]:$v->{$_}}print ref($v)?JSON::PP->new->canonical->encode($v):defined($v)?$v:"null"' "$@"; }
runstore() { out="$(bash "$STORE" "$@" 2>"$SP/store-error")"; code=$?; err="$(cat "$SP/store-error")"; }
new_project() {
  mkdir -p "$1/docs/audora/memory"
  cat > "$1/MEMORY.md" <<'MEM'
memory-schema: 1
# Fixture
## Propósito
Teste.
## Constituição
Teste.
## Aprendizados
Teste.
## Índice de nós
- n1 | in-progress | Um | Teste | teste | a
MEM
  cat > "$1/docs/audora/memory/n1.md" <<'NODE'
---
id: n1
estado: in-progress
origem: humano
depende-de: []
arquivos: []
keywords: [teste]
resumo: Teste.
atualizado-em: 2026-11-17
---
## objetivo
Antes.
NODE
  printf 'byte-before\r\n' > "$1/PRD.md"
}
request_files() {
  local dst="$1" rev="$2"; shift 2
  perl -MJSON::PP -MMIME::Base64=encode_base64 -e '
    my($dst,$rev,@pairs)=@ARGV;my @changes;
    while(@pairs){my $path=shift @pairs;my $f=shift @pairs;my $content;
      if($f ne "__DELETE__"){open my $h,"<:raw",$f or die $!;local $/;$content=encode_base64(<$h>//"","");close $h}
      push @changes,{path=>$path,content_base64=>$content};
    }
    open my $h,">:raw",$dst or die $!;print $h JSON::PP->new->canonical->encode({schema_version=>1,base_revision=>$rev,changes=>\@changes});close $h;
  ' "$dst" "$rev" "$@"
}
init_project() { runstore init --root "$1" --acknowledge-raw-backups; revision="$(printf '%s' "$out" | jfield revision)"; }
