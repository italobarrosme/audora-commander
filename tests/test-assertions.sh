#!/usr/bin/env bash
# baseline-verificavel/2 — asserts literais não dependem do tamanho do pipe.
source "$(dirname "$0")/lib.sh"

probe() {
  local operation="$1" value="$2" needle="$3"
  (
    PASS=0; FAIL=0
    "$operation" "$value" "$needle" probe >/dev/null 2>&1
    printf '%s:%s' "$PASS" "$FAIL"
  )
}

for needle in '🏁 DONE — ação' '-começa-com-hífen' '[a-z].*'; do
  for ending in lf crlf; do
    newline=$'\n'; [ "$ending" = crlf ] && newline=$'\r\n'
    text="primeira${newline}${needle}${newline}última"
    assert_eq '1:0' "$(probe assert_contains "$text" "$needle")" "baseline-verificavel/2 literal UTF-8 $ending presente"
    assert_eq '0:1' "$(probe assert_not_contains "$text" "$needle")" "baseline-verificavel/2 literal UTF-8 $ending não é ausência"
    assert_eq '0:1' "$(probe assert_contains "$text" 'TERMO-AUSENTE')" "baseline-verificavel/2 ausência $ending reprova positivo"
    assert_eq '1:0' "$(probe assert_not_contains "$text" 'TERMO-AUSENTE')" "baseline-verificavel/2 ausência $ending passa negativo"
  done
done

# Um argumento de função Bash não passa pelo limite de argv do SO.
padding="$(perl -e 'print "x" x (8 * 1024 * 1024)')"
for position in start middle end; do
  case "$position" in
    start) text="🏁 DONE — ação${padding}" ;;
    middle) text="${padding}🏁 DONE — ação${padding}" ;;
    end) text="${padding}🏁 DONE — ação" ;;
  esac
  assert_eq '1:0' "$(probe assert_contains "$text" '🏁 DONE — ação')" "baseline-verificavel/2 texto grande $position presente"
  assert_eq '0:1' "$(probe assert_not_contains "$text" '🏁 DONE — ação')" "baseline-verificavel/2 texto grande $position reprova ausência"
  assert_eq '0:1' "$(probe assert_contains "$text" 'TERMO-AUSENTE')" "baseline-verificavel/2 texto grande $position ausente"
  assert_eq '1:0' "$(probe assert_not_contains "$text" 'TERMO-AUSENTE')" "baseline-verificavel/2 texto grande $position confirma ausência"
done

assert_eq '1:0' "$(probe assert_contains '' '')" 'baseline-verificavel/2 trecho vazio presente em texto vazio'
assert_eq '0:1' "$(probe assert_contains '' 'x')" 'baseline-verificavel/2 texto vazio não contém x'
report
