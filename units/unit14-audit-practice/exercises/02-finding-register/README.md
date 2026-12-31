# 02. 발견 기록부와 배포 판단 (표준)

단원: [14. 감사: 찾고, 증명하고, 적기](../../README.md)

## 무엇을 만드나

감사에서 나온 발견을 등록하고 끝까지 추적하는 `FindingRegister` 를 만든다. 감사자와 개발자가 할 수 있는 일이 다르고, 기록부는 "지금 배포해도 되는가"에 답한다.

## 등급

영향과 가능성은 1(낮음)부터 3(높음)까지다.

| 영향 \ 가능성 | 1 | 2 | 3 |
|---|---|---|---|
| 1 | Low | Low | Medium |
| 2 | Low | Medium | High |
| 3 | Medium | High | Critical |

번호는 Low 1, Medium 2, High 3, Critical 4 다.

## 상태

```text
Open ──fix──▶ Fixed ──recheck(true)──▶ Verified
  ▲             │
  └─recheck(false)
Open ──accept──▶ Accepted      (Low, Medium 만)
```

## 함수별 조건

모든 함수에서 번호가 앞선 오류를 먼저 낸다. 없는 번호는 상태가 `None` 이므로 `WrongState()` 다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `severityOf(impact, likelihood)` | 둘 다 1 이상 3 이하 (`BadScore()`) | 위 표의 번호 |
| `submit(titleHash, impact, likelihood, proofHash)` | ① 호출자가 `auditor` (`NotAuditor()`). ② `proofHash` 가 0 이 아님 (`ProofRequired()`). ③ 같은 `titleHash` 가 없음 (`Duplicate(기존 번호)`). ④ 점수 범위 (`BadScore()`) | 1 부터 번호를 매기고 `Open` 으로 적는다. 번호를 돌려준다 |
| `fix(id, patchHash)` | ① 호출자가 `developer` (`NotDeveloper()`). ② `Open` (`WrongState()`) | `Fixed`. `patchHash` 를 적는다 |
| `accept(id, reasonHash)` | ① `developer`. ② `Open`. ③ High 미만 (`CannotAccept()`). ④ 까닭이 0 이 아님 (`ReasonRequired()`) | `Accepted`. `reasonHash` 를 `patchHash` 칸에 적는다 |
| `recheck(id, ok)` | ① `auditor`. ② `Fixed` (`WrongState()`) | 참이면 `Verified`, 거짓이면 `Open` |
| `canShip()` | 없음 | `Open` 이나 `Fixed` 인 Medium 이상의 발견이 없으면 참 |

`canShip()` 은 발견이 수천 개여도 비싸지면 안 된다. 막고 있는 개수를 `blocking` 에 세어 둔다.

## 흔한 실수

- `Fixed` 를 해결된 것으로 센다. 감사자가 다시 보기 전에는 모른다.
- `recheck(false)` 로 돌아온 것을 `blocking` 에 두 번 더한다.
- 등급을 `영향 × 가능성` 으로 계산하고 표와 맞는지 확인하지 않는다.

## 생각해 볼 것

- 개발자가 등급을 낮춰 달라고 할 때 기록부에는 무엇이 남아야 하는가?
- 이 기록부가 참이라고 답하면 정말 배포해도 되는가? 무엇을 더 봐야 하는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/FindingRegister.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit14-audit-practice/exercises ~/my-unit14      # 단원마다 처음 한 번만
./grade-units.sh 14 ~/my-unit14 -p 02-finding-register
```
