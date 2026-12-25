#!/usr/bin/env bash
# BV 11기 실습 채점 스크립트.
# 문제마다 임시 Foundry 작업 공간(.build/ 아래)을 만들어
# 채점 대상의 src/*.sol 과 weekNN/tests/<문제>/*.t.sol 을 넣고 forge test 를 돌린다.
#
# 학생이 테스트를 쓰는 문제(weekNN/mutants/<문제>/ 가 있는 문제)는 방향이 반대다.
# 채점 대상의 test/*.t.sol 을 기준 구현(weekNN/exercises/<문제>/src/)에 돌려 모두 통과하는지 보고,
# 이어서 변형마다 돌려 실패하는 테스트가 있는지(변형을 잡는지) 본다.
# 변형은 소스가 아니라 컴파일된 생성 바이트코드(weekNN/mutants/<문제>/<변형>.hex)로 들어 있다.
# 채점할 때 기준 구현의 src/ 를 인터페이스로 두고, 테스트 파일의 `new <컨트랙트>(...)` 를
# 그 바이트코드를 배포하는 호출로 바꿔서 돌린다(lib/rewrite_variant.py, python3 필요).
#
# 네트워크는 solc 0.8.24 가 아직 없을 때 forge 가 한 번 받는 것 말고는 쓰지 않는다.

set -u

PRACTICE_DIR="$(cd "$(dirname "$0")" && pwd)"

usage() {
  cat <<'EOF'
사용법:
  ./grade.sh <주차> [학생폴더] [-p 문제]   학생 코드 채점. 학생폴더를 빼면 exercises/ 의 시작 코드를 채점한다.

학생폴더는 exercises/ 와 같은 구조여야 한다:  <학생폴더>/<문제>/src/*.sol
테스트를 쓰는 문제는 src/ 대신 test/ 를 채점한다:  <학생폴더>/<문제>/test/*.t.sol

예:
  ./grade.sh 1
  ./grade.sh 1 ~/my-week01
  ./grade.sh 1 ~/my-week01 -p 02-signature

환경 변수:
  BV_BUILD_DIR  작업 공간을 만들 위치 (기본: .build)
EOF
}

if [ $# -lt 1 ]; then usage; exit 2; fi
case "$1" in -h|--help) usage; exit 0 ;; esac

WEEK_NUM="$1"; shift
case "$WEEK_NUM" in
  ''|*[!0-9]*) echo "주차는 숫자로 적는다: $WEEK_NUM" >&2; exit 2 ;;
esac
WEEK="$(printf '%02d' "$((10#$WEEK_NUM))")"
WEEK_DIR="$PRACTICE_DIR/week$WEEK"
if [ ! -d "$WEEK_DIR/tests" ]; then
  echo "week$WEEK 실습은 아직 없다 ($WEEK_DIR/tests 가 없음)" >&2
  exit 2
fi

MODE=student
TARGET=""
ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --solutions) MODE=solutions ;;
    --wrong) MODE=wrong ;;
    --self-check) MODE=self ;;
    -p) shift; ONLY="${1:-}" ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "모르는 옵션: $1" >&2; usage; exit 2 ;;
    *) TARGET="$1" ;;
  esac
  shift
done

case "$MODE" in
  solutions|wrong|self)
    echo "이 저장소에는 풀이와 오답 예시가 없어서 --solutions, --wrong, --self-check 는 쓸 수 없다." >&2
    echo "채점은 ./grade.sh <주차> [학생폴더] 로 한다." >&2
    exit 2
    ;;
esac

if ! command -v forge >/dev/null 2>&1; then
  echo "forge 를 찾을 수 없다. Foundry 를 먼저 설치한다: https://book.getfoundry.sh/getting-started/installation" >&2
  exit 2
fi

PROBLEMS=""
for d in "$WEEK_DIR"/tests/*/ "$WEEK_DIR"/mutants/*/; do
  [ -d "$d" ] || continue
  p="$(basename "$d")"
  if [ -n "$ONLY" ] && [ "$p" != "$ONLY" ]; then continue; fi
  case " $PROBLEMS " in *" $p "*) continue ;; esac
  PROBLEMS="$PROBLEMS $p"
done
if [ -z "$PROBLEMS" ]; then
  echo "채점할 문제가 없다 (-p $ONLY 확인)" >&2
  exit 2
fi

BUILD_ROOT="${BV_BUILD_DIR:-$PRACTICE_DIR/.build}"
mkdir -p "$BUILD_ROOT"
RUN_DIR="$(mktemp -d "$BUILD_ROOT/week$WEEK.XXXXXX")"

# run_one <문제> <대상 폴더(그 아래 src/)> <라벨> [테스트 폴더]
# 테스트 폴더를 빼면 weekNN/tests/<문제>/ 를 쓴다.
# 결과: R_STATUS(ok|fail|compile|missing) R_PASS R_FAIL R_FAILED_NAMES R_LOG
run_one() {
  local problem="$1" src="$2" label="$3" tests="${4:-$WEEK_DIR/tests/$1}"
  local ws="$RUN_DIR/$label/$problem"
  R_PASS=0; R_FAIL=0; R_FAILED_NAMES=""; R_LOG=""
  if ! ls "$src"/src/*.sol >/dev/null 2>&1 || ! ls "$tests"/*.sol >/dev/null 2>&1; then
    R_STATUS=missing
    return
  fi
  mkdir -p "$ws/src" "$ws/test"
  cp "$src"/src/*.sol "$ws/src/"
  cp "$tests"/*.sol "$ws/test/"
  cp "$PRACTICE_DIR/lib/MiniTest.sol" "$ws/test/"
  cat >"$ws/foundry.toml" <<'EOF'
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
EOF
  R_LOG="$ws/forge-test.log"
  (cd "$ws" && forge test -vv) >"$R_LOG" 2>&1
  finish_run
}

finish_run() {
  local summary
  summary="$(grep -Eo '[0-9]+ tests? passed, [0-9]+ failed' "$R_LOG" | tail -n 1)"
  if [ -z "$summary" ]; then
    R_STATUS=compile
    return
  fi
  R_PASS="$(echo "$summary" | awk '{print $1}')"
  R_FAIL="$(echo "$summary" | awk '{print $4}')"
  # 실패한 테스트 이름. 불변식이 여럿인 컨트랙트는 forge 가 한 묶음(테스트 하나)으로 세고
  # "[FAIL: 이유] invariant_이름" 처럼 괄호 없이 찍는다. 그래서 이름 뒤가 "(" 이거나 줄 끝인 것을 모은다.
  # 이름을 다음 줄에 따로 찍는 형식도 있어서 이름으로 시작하는 줄도 본다.
  R_FAILED_NAMES="$({
    grep '^\[FAIL' "$R_LOG" | grep -Eo ' (test|invariant|statefulFuzz)[A-Za-z0-9_]*(\(|$)'
    grep -Eo '^[[:space:]]*(invariant|statefulFuzz)[A-Za-z0-9_]*\(' "$R_LOG"
  } | tr -d ' \t(' | sort -u | tr '\n' ' ')"
  if [ "$R_FAIL" -eq 0 ]; then R_STATUS=ok; else R_STATUS=fail; fi
}

# run_variant <문제> <변형 .hex> <라벨> <테스트 폴더>
# 기준 구현의 src/ 를 틀로 쓰고, 테스트가 `new <컨트랙트>` 로 배포하는 대상을 변형 바이트코드로 바꾼다.
# 결과: run_one 과 같다.
run_variant() {
  local problem="$1" hex="$2" label="$3" tests="$4"
  local ws="$RUN_DIR/$label/$problem"
  local ref="$WEEK_DIR/exercises/$problem"
  local cname f
  R_PASS=0; R_FAIL=0; R_FAILED_NAMES=""; R_LOG=""
  if ! ls "$ref"/src/*.sol >/dev/null 2>&1 || ! ls "$tests"/*.sol >/dev/null 2>&1; then
    R_STATUS=missing
    return
  fi
  if ! command -v python3 >/dev/null 2>&1; then
    echo "변형 채점에는 python3 가 필요하다." >&2
    R_STATUS=compile
    R_LOG="$ws/forge-test.log"
    mkdir -p "$ws"
    echo "python3 not found" >"$R_LOG"
    return
  fi
  mkdir -p "$ws/src" "$ws/test"
  cp "$ref"/src/*.sol "$ws/src/"
  cp "$tests"/*.sol "$ws/test/"
  cp "$PRACTICE_DIR/lib/MiniTest.sol" "$ws/test/"
  cname="$(basename "$(ls "$ref"/src/*.sol | head -n 1)" .sol)"
  for f in "$ws/test"/*.sol; do
    [ "$(basename "$f")" = MiniTest.sol ] && continue
    if ! python3 "$PRACTICE_DIR/lib/rewrite_variant.py" "$f" "$cname" "$hex" >"$ws/rewrite.log" 2>&1; then
      R_STATUS=compile
      R_LOG="$ws/rewrite.log"
      return
    fi
  done
  cat >"$ws/foundry.toml" <<'EOF'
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
EOF
  R_LOG="$ws/forge-test.log"
  (cd "$ws" && forge test -vv) >"$R_LOG" 2>&1
  finish_run
}

print_result() {
  local name="$1"
  local total=$((R_PASS + R_FAIL))
  case "$R_STATUS" in
    ok) printf '  %-28s 통과  %s/%s\n' "$name" "$R_PASS" "$total" ;;
    fail) printf '  %-28s 실패  %s/%s 통과, 실패: %s\n' "$name" "$R_PASS" "$total" "$R_FAILED_NAMES" ;;
    compile)
      printf '  %-28s 컴파일 또는 실행 오류. 로그: %s\n' "$name" "$R_LOG"
      tail -n 15 "$R_LOG" | sed 's/^/      | /'
      ;;
    missing) printf '  %-28s 제출 없음 (src/*.sol 또는 테스트 .sol 을 찾지 못함)\n' "$name" ;;
  esac
}

is_testwriting() { [ -d "$WEEK_DIR/mutants/$1" ]; }

# check_testwriting <문제> <대상 폴더(그 아래 test/)> <라벨>
# 대상의 test/*.sol 을 기준 구현에 돌리고, 모두 통과하면 변형마다 돌린다.
# 결과: T_REF(ok|fail|compile|missing) T_REF_PASS T_REF_FAIL T_CAUGHT T_MISSED
check_testwriting() {
  local p="$1" tdir="$2/test" label="$3" m mname
  T_CAUGHT=0; T_MISSED=0
  run_one "$p" "$WEEK_DIR/exercises/$p" "$label-ref" "$tdir"
  T_REF="$R_STATUS"; T_REF_PASS="$R_PASS"; T_REF_FAIL="$R_FAIL"
  case "$R_STATUS" in
    ok) printf '  %-28s 기준 구현에서 통과  %s/%s\n' "$p" "$R_PASS" "$R_PASS" ;;
    *)
      print_result "$p (기준 구현)"
      echo "      -> 기준 구현에서 모두 통과해야 변형 검사를 한다"
      return
      ;;
  esac
  for m in "$WEEK_DIR/mutants/$p"/*.hex; do
    [ -f "$m" ] || continue
    mname="$(basename "$m" .hex)"
    run_variant "$p" "$m" "$label-mut-$mname" "$tdir"
    case "$R_STATUS" in
      fail)
        printf '    변형 %-30s 잡음    실패 %s개: %s\n' "$mname" "$R_FAIL" "$R_FAILED_NAMES"
        T_CAUGHT=$((T_CAUGHT + 1))
        ;;
      ok)
        printf '    변형 %-30s 놓침    테스트 %s개가 모두 통과했다\n' "$mname" "$R_PASS"
        T_MISSED=$((T_MISSED + 1))
        ;;
      *)
        printf '    변형 %-30s 놓침    컴파일 또는 실행 오류(잡은 것으로 치지 않음). 로그: %s\n' "$mname" "$R_LOG"
        T_MISSED=$((T_MISSED + 1))
        ;;
    esac
  done
  echo "      변형 $((T_CAUGHT + T_MISSED)) 개 중 잡음 $T_CAUGHT, 놓침 $T_MISSED"
}

# grade_tree <루트 폴더> <라벨>  — 문제마다 채점. 결과 개수를 G_OK G_BAD G_PASS G_FAIL G_STARTER_PASSED 에 더한다.
G_OK=0; G_BAD=0; G_PASS=0; G_FAIL=0
grade_tree() {
  local root="$1" label="$2"
  local p
  for p in $PROBLEMS; do
    if is_testwriting "$p"; then
      # 테스트를 쓰는 문제: 기준 구현에서 모두 통과하고 변형을 하나도 놓치지 않아야 통과
      check_testwriting "$p" "$root/$p" "$label"
      G_PASS=$((G_PASS + T_REF_PASS)); G_FAIL=$((G_FAIL + T_REF_FAIL))
      if [ "$T_REF" = ok ] && [ "$T_MISSED" -eq 0 ]; then G_OK=$((G_OK + 1)); else G_BAD=$((G_BAD + 1)); fi
      continue
    fi
    run_one "$p" "$root/$p" "$label"
    print_result "$p"
    G_PASS=$((G_PASS + R_PASS)); G_FAIL=$((G_FAIL + R_FAIL))
    if [ "$R_STATUS" = ok ]; then G_OK=$((G_OK + 1)); else G_BAD=$((G_BAD + 1)); fi
  done
}

# check_wrong — 오답마다 채점해 검출 여부를 센다. W_CAUGHT W_MISSED
W_CAUGHT=0; W_MISSED=0
check_wrong() {
  local p v vname
  for p in $PROBLEMS; do
    [ -d "$WEEK_DIR/wrong/$p" ] || continue
    for v in "$WEEK_DIR/wrong/$p"/*/; do
      [ -d "$v" ] || continue
      vname="$(basename "$v")"
      if is_testwriting "$p"; then
        # 약한 테스트 예: 기준 구현에서 실패하거나 변형을 하나라도 놓치면 "검출됨"
        echo "  [$p/$vname]"
        check_testwriting "$p" "$v" "wrong-$p-$vname"
        if [ "$T_REF" = fail ] || { [ "$T_REF" = ok ] && [ "$T_MISSED" -gt 0 ]; }; then
          printf '  %-40s 검출됨  (기준 구현 %s, 변형 놓침 %s)\n' "$p/$vname" "$T_REF" "$T_MISSED"
          W_CAUGHT=$((W_CAUGHT + 1))
        else
          printf '  %-40s 놓침    약한 테스트 예가 모든 변형을 잡았거나 컴파일되지 않았다\n' "$p/$vname"
          W_MISSED=$((W_MISSED + 1))
        fi
        continue
      fi
      run_one "$p" "$v" "wrong-$p-$vname"
      case "$R_STATUS" in
        fail)
          printf '  %-40s 검출됨  실패 %s개: %s\n' "$p/$vname" "$R_FAIL" "$R_FAILED_NAMES"
          W_CAUGHT=$((W_CAUGHT + 1))
          ;;
        ok)
          printf '  %-40s 놓침    모든 테스트(%s개)가 통과했다. 테스트 보강 필요\n' "$p/$vname" "$R_PASS"
          W_MISSED=$((W_MISSED + 1))
          ;;
        *)
          print_result "$p/$vname"
          echo "      (컴파일되지 않는 오답은 검출로 치지 않는다)"
          W_MISSED=$((W_MISSED + 1))
          ;;
      esac
    done
  done
}

echo "week$WEEK 채점 · 작업 공간: $RUN_DIR"

case "$MODE" in
  student)
    if [ -z "$TARGET" ]; then TARGET="$WEEK_DIR/exercises"; fi
    if [ ! -d "$TARGET" ]; then echo "폴더가 없다: $TARGET" >&2; exit 2; fi
    TARGET="$(cd "$TARGET" && pwd)"
    echo "대상: $TARGET"
    grade_tree "$TARGET" student
    echo "합계: 문제 $G_OK 개 통과 / $((G_OK + G_BAD)) 개, 테스트 $G_PASS 통과 · $G_FAIL 실패"
    [ "$G_BAD" -eq 0 ]
    exit $?
    ;;
  solutions)
    echo "대상: $WEEK_DIR/solutions (모두 통과해야 정상)"
    grade_tree "$WEEK_DIR/solutions" solutions
    echo "합계: 문제 $G_OK 개 통과 / $((G_OK + G_BAD)) 개, 테스트 $G_PASS 통과 · $G_FAIL 실패"
    [ "$G_BAD" -eq 0 ]
    exit $?
    ;;
  wrong)
    echo "대상: $WEEK_DIR/wrong (오답마다 실패 테스트가 있어야 정상)"
    check_wrong
    echo "합계: 오답 $((W_CAUGHT + W_MISSED)) 개 중 검출 $W_CAUGHT, 놓침 $W_MISSED"
    [ "$W_MISSED" -eq 0 ]
    exit $?
    ;;
  self)
    FAILED_CHECKS=0

    echo "[1/3] 풀이는 모두 통과해야 한다"
    G_OK=0; G_BAD=0; G_PASS=0; G_FAIL=0
    grade_tree "$WEEK_DIR/solutions" solutions
    echo "      풀이: 문제 $G_OK/$((G_OK + G_BAD)) 통과, 테스트 $G_PASS 통과 · $G_FAIL 실패"
    [ "$G_BAD" -eq 0 ] || FAILED_CHECKS=$((FAILED_CHECKS + 1))

    echo "[2/3] 손대지 않은 시작 코드는 모든 테스트가 실패해야 한다"
    STARTER_BAD=0
    for p in $PROBLEMS; do
      if is_testwriting "$p"; then
        # 시작 테스트는 기준 구현에서 실패하거나, 통과하더라도 변형을 하나도 잡지 못해야 한다
        check_testwriting "$p" "$WEEK_DIR/exercises/$p" starter
        if [ "$T_REF" = fail ] || { [ "$T_REF" = ok ] && [ "$T_CAUGHT" -eq 0 ]; }; then
          :
        else
          echo "      -> 시작 테스트가 변형을 잡았거나 실행되지 않았다"
          STARTER_BAD=$((STARTER_BAD + 1))
        fi
        continue
      fi
      run_one "$p" "$WEEK_DIR/exercises/$p" starter
      print_result "$p"
      if [ "$R_STATUS" != fail ] || [ "$R_PASS" -ne 0 ]; then
        echo "      -> 시작 코드에서 통과한 테스트가 있거나 실행되지 않았다"
        STARTER_BAD=$((STARTER_BAD + 1))
      fi
    done
    [ "$STARTER_BAD" -eq 0 ] || FAILED_CHECKS=$((FAILED_CHECKS + 1))

    echo "[3/3] 오답은 모두 검출되어야 한다"
    check_wrong
    echo "      오답: $((W_CAUGHT + W_MISSED)) 개 중 검출 $W_CAUGHT, 놓침 $W_MISSED"
    [ "$W_MISSED" -eq 0 ] || FAILED_CHECKS=$((FAILED_CHECKS + 1))

    if [ "$FAILED_CHECKS" -eq 0 ]; then
      echo "자체 검증 통과"
      exit 0
    fi
    echo "자체 검증 실패: $FAILED_CHECKS 개 항목"
    exit 1
    ;;
esac
