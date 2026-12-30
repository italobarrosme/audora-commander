#!/usr/bin/env bash
# Release 0.17: contratos estáticos, sem instalar ou consultar clientes pessoais.
source "$(dirname "$0")/lib.sh"
json_field() {
  perl -MJSON::PP -0777 -e 'my $j=JSON::PP->new->canonical;my $d=eval{$j->decode(join "",<STDIN>)};$d={} if $@;for(@ARGV){$d=ref($d)eq"ARRAY"?$d->[$_]:ref($d)eq"HASH"?$d->{$_}:undef}print ref($d)?$j->encode($d):defined($d)?$d:"null"' "$@"
}
read_json() { if [ -f "$1" ]; then cat "$1"; else printf '{}'; fi; }
for manifest in .claude-plugin/plugin.json .claude-plugin/marketplace.json .codex-plugin/plugin.json; do
  file="$ROOT/$manifest"
  assert_file "$file" "release-017 manifesto existe: $manifest"
  if [ -f "$file" ] && perl -MJSON::PP -0777 -e 'my$d=decode_json(<>);ref($d)eq"HASH" or exit 1' "$file" 2>/dev/null; then ok; else ko "release-017 JSON objeto válido: $manifest"; fi
  data="$(read_json "$file")"
  if [ "$manifest" = .claude-plugin/marketplace.json ]; then
    assert_eq audora-commander "$(json_field plugins 0 name <<< "$data")" 'release-017 marketplace aponta o mesmo plugin'
    assert_eq 0.18.0 "$(json_field plugins 0 version <<< "$data")" 'release-017 marketplace declara nova versão'
  else
    assert_eq audora-commander "$(json_field name <<< "$data")" "release-017 nome estável: $manifest"
    assert_eq 0.18.0 "$(json_field version <<< "$data")" "release-017 versão coerente: $manifest"
  fi
done
codex="$(read_json "$ROOT/.codex-plugin/plugin.json")"
assert_eq hooks,name,skills,version "$(perl -MJSON::PP -0777 -e 'my$d=eval{decode_json(<>)};print join ",",sort keys%{ref($d)eq"HASH"?$d:{}}' <<< "$codex")" 'release-017 Codex tem somente metadados e superfícies explícitas'
assert_eq ./codex-skills/ "$(json_field skills <<< "$codex")" 'release-017 skills Codex ficam em superfície separada'
assert_eq '["leitura-guard"]' "$(perl -MJSON::PP -0777 -e 'my$d=eval{decode_json(<>)};my$e=$d->{hooks}{hooks};print JSON::PP->new->canonical->encode([map{my$k=$_;map{map{$_->{command}=~/run-hook\.cmd" (\S+)$/}@{$_->{hooks}}}@{$e->{$k}}}sort keys%$e])' <<< "$codex")" 'release-017 hooks Codex explícitos: só a trava de leitura (guarda-leitura/12)'
for forbidden in mcp auth; do
  key_count="$(perl -MJSON::PP -0777 -e 'my$kind=shift;my$d=eval{decode_json(<>)};my$n=0;sub walk{my$v=shift;if(ref($v)eq"HASH"){for my$k(keys%$v){$n++ if $kind eq"mcp"?$k=~/mcp/i:$k=~/auth|credential|api[_-]?key|token/i;walk($v->{$k})}}elsif(ref($v)eq"ARRAY"){walk($_)for@$v}}walk($d);print$n' "$forbidden" <<< "$codex")"
  assert_eq 0 "$key_count" "release-017 manifesto não configura $forbidden"
done
wrapper_path="$ROOT/codex-skills/audora-commander/SKILL.md"
assert_file "$wrapper_path" 'release-017 wrapper Codex existe'
wrapper="$(if [ -f "$wrapper_path" ]; then tr -d '\r' < "$wrapper_path"; fi)"
if [[ "$wrapper" =~ ^---$'\n'name:[[:space:]]audora-commander$'\n' ]]; then ok; else ko 'release-017 wrapper mantém nome de entrada no frontmatter'; fi
description="$(awk '/^---$/{n++;next} n==1&&/^description:/{print;exit}' <<< "$wrapper")"
if [[ "${description,,}" == *software* ]]; then ok; else ko 'release-017 descrição dispara para demanda de software'; fi
if [[ "${description,,}" =~ criar|alterar|corrigir|refatorar ]]; then ok; else ko 'release-017 descrição explicita gatilho de trabalho'; fi
assert_contains "$wrapper" procedures-only 'release-017 wrapper declara seu escopo procedural'
if [[ "${wrapper,,}" =~ sob[[:space:]]demanda|on[[:space:]-]demand ]]; then ok; else ko 'release-017 core é lido sob demanda'; fi
assert_contains "$wrapper" '../../skills/audora-commander/SKILL.md' 'release-017 entrada referencia core por caminho relativo'
resolved_root="$(perl -MCwd=abs_path -e 'print abs_path($ARGV[0])//"unresolved"' "$ROOT/codex-skills/audora-commander/../..")"
assert_eq "$ROOT" "$resolved_root" 'release-017 dois níveis acima do wrapper resolvem a raiz do pacote'
assert_file "$ROOT/skills/audora-commander/SKILL.md" 'release-017 core de entrada acompanha o wrapper'
assert_not_contains "$wrapper" '${CLAUDE_PLUGIN_ROOT}' 'release-017 wrapper não depende de variável exclusiva Claude'
assert_not_contains "$wrapper" 'Skill(' 'release-017 wrapper não inventa chamada da ferramenta Skill'
if [[ "$wrapper" =~ [A-Za-z]:\\Users\\|/Users/|/home/ ]]; then ko 'release-017 wrapper não fixa home pessoal'; else ok; fi
report
