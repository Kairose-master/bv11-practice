#!/usr/bin/env bash
# BV 11기 확장 스터디 단원 채점 스크립트. 주차별 채점은 grade.sh 를 쓴다.
# 문제마다 임시 Foundry 작업 공간(.build/ 아래)을 만들어
# 채점 대상의 src/*.sol 과 units/unitNN-이름/tests/<문제>/*.t.sol 을 넣고 forge test 를 돌린다.
# 네트워크는 solc 0.8.24 가 아직 없을 때 forge 가 한 번 받는 것 말고는 쓰지 않는다.

set -u

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"

usage() {
  cat <<'USAGE'
사용법:
  ./grade-units.sh <단원> [학생폴더] [-p 문제]   학생 코드 채점. 학생폴더를 빼면 exercises/ 의 시작 코드를 채점한다.

단원은 숫자(1), unit01, unit01-hash-merkle 가운데 아무 모양으로나 적는다.
학생폴더는 exercises/ 와 같은 구조여야 한다:  <학생폴더>/<문제>/src/*.sol

예:
  ./grade-units.sh 1
  ./grade-units.sh unit01 ~/my-unit01
  ./grade-units.sh unit01 ~/my-unit01 -p 01-document-seal

환경 변수:
  BV_BUILD_DIR  작업 공간을 만들 위치 (기본: .build)
USAGE
}

if [ $# -lt 1 ]; then usage; exit 2; fi
case "$1" in -h|--help) usage; exit 0 ;; esac

NUM="${1#unit}"; NUM="${NUM%%-*}"; shift
case "$NUM" in
  ''|*[!0-9]*) echo "단원은 숫자나 unitNN 으로 적는다" >&2; exit 2 ;;
esac
UNIT="$(printf '%02d' "$((10#$NUM))")"
UNIT_DIR=""
for d in "$ROOT_DIR"/units/unit"$UNIT"-*/; do [ -d "$d/tests" ] && UNIT_DIR="${d%/}"; done
if [ -z "$UNIT_DIR" ]; then echo "unit$UNIT 단원이 없다 ($ROOT_DIR/units 확인)" >&2; exit 2; fi

MODE=student; TARGET=""; ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    -p) shift; ONLY="${1:-}"; [ -n "$ONLY" ] || { echo "-p 뒤에 문제 이름을 적는다" >&2; exit 2; } ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "모르는 옵션: $1" >&2; usage; exit 2 ;;
    *) TARGET="$1" ;;
  esac
  [ $# -eq 0 ] || shift
done

if ! command -v forge >/dev/null 2>&1; then
  echo "forge 를 찾을 수 없다. Foundry 를 먼저 설치한다: https://book.getfoundry.sh/getting-started/installation" >&2
  exit 2
fi

PROBLEMS=""
for d in "$UNIT_DIR"/tests/*/; do
  p="$(basename "$d")"
  if [ -n "$ONLY" ] && [ "$p" != "$ONLY" ]; then continue; fi
  PROBLEMS="$PROBLEMS $p"
done
if [ -z "$PROBLEMS" ]; then echo "채점할 문제가 없다 (-p $ONLY 확인)" >&2; exit 2; fi

BUILD_ROOT="${BV_BUILD_DIR:-$ROOT_DIR/.build}"
mkdir -p "$BUILD_ROOT"
RUN_DIR="$(mktemp -d "$BUILD_ROOT/unit$UNIT.XXXXXX")"

# run_one <문제> <대상 폴더(그 아래 src/)> <라벨>
# 결과: R_STATUS(ok|fail|compile|missing) R_PASS R_FAIL R_FAILED_NAMES R_LOG
run_one() {
  local problem="$1" src="$2" ws="$RUN_DIR/$3/$1" summary
  R_PASS=0; R_FAIL=0; R_FAILED_NAMES=""; R_LOG=""
  if ! ls "$src"/src/*.sol >/dev/null 2>&1; then R_STATUS=missing; return; fi
  mkdir -p "$ws/src" "$ws/test"
  cp "$src"/src/*.sol "$ws/src/"
  cp "$UNIT_DIR/tests/$problem"/*.sol "$ROOT_DIR/lib/MiniTest.sol" "$ROOT_DIR/units/lib/UnitTest.sol" "$ws/test/"
  cat >"$ws/foundry.toml" <<'TOML'
[profile.default]
src = "src"
test = "test"
out = "out"
libs = []
solc_version = "0.8.24"
evm_version = "cancun"

[fuzz]
runs = 256

[invariant]
runs = 64
depth = 64
fail_on_revert = false
TOML
  R_LOG="$ws/forge-test.log"
  (cd "$ws" && forge test -vv) >"$R_LOG" 2>&1
  summary="$(grep -Eo '[0-9]+ tests? passed, [0-9]+ failed' "$R_LOG" | tail -n 1)"
  if [ -z "$summary" ]; then R_STATUS=compile; return; fi
  R_PASS="$(echo "$summary" | awk '{print $1}')"
  R_FAIL="$(echo "$summary" | awk '{print $4}')"
  R_FAILED_NAMES="$({
    grep '^\[FAIL' "$R_LOG" | grep -Eo ' (test|invariant|setUp)[A-Za-z0-9_]*(\(|$)'
    grep -Eo '^[[:space:]]*invariant[A-Za-z0-9_]*\(' "$R_LOG"
  } | tr -d ' \t(' | sort -u | tr '\n' ' ')"
  if [ "$R_FAIL" -eq 0 ]; then R_STATUS=ok; else R_STATUS=fail; fi
}

print_result() {
  local name="$1" total=$((R_PASS + R_FAIL))
  case "$R_STATUS" in
    ok) printf '  %-28s 통과  %s/%s\n' "$name" "$R_PASS" "$total" ;;
    fail) printf '  %-28s 실패  %s/%s 통과, 실패: %s\n' "$name" "$R_PASS" "$total" "$R_FAILED_NAMES" ;;
    compile)
      printf '  %-28s 컴파일 또는 실행 오류. 로그: %s\n' "$name" "$R_LOG"
      tail -n 15 "$R_LOG" | sed 's/^/      | /'
      ;;
    missing) printf '  %-28s 제출 없음 (src/*.sol 을 찾지 못함)\n' "$name" ;;
  esac
}

G_OK=0; G_BAD=0; G_PASS=0; G_FAIL=0
grade_tree() {
  local p
  for p in $PROBLEMS; do
    run_one "$p" "$1/$p" "$2"
    print_result "$p"
    G_PASS=$((G_PASS + R_PASS)); G_FAIL=$((G_FAIL + R_FAIL))
    if [ "$R_STATUS" = ok ]; then G_OK=$((G_OK + 1)); else G_BAD=$((G_BAD + 1)); fi
  done
}

echo "$(basename "$UNIT_DIR") 채점 · 작업 공간: $RUN_DIR"

if [ -z "$TARGET" ]; then TARGET="$UNIT_DIR/exercises"; fi
if [ ! -d "$TARGET" ]; then echo "폴더가 없다: $TARGET" >&2; exit 2; fi
TARGET="$(cd "$TARGET" && pwd)"
echo "대상: $TARGET"
grade_tree "$TARGET" student
echo "합계: 문제 $G_OK 개 통과 / $((G_OK + G_BAD)) 개, 테스트 $G_PASS 통과 · $G_FAIL 실패"
[ "$G_BAD" -eq 0 ]
