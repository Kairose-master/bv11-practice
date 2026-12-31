# 02. 정책과 멈춤 장치 (심화)

단원: [17. 캡스톤: 에이전트가 정책 안에서 굴리는 금고](../../README.md)

## 무엇을 만드나

창구가 돈을 옮기기 전에 묻는 `PolicyGuard` 를 만든다. 통과하면 한도를 쓰고, 아니면 까닭이 담긴 오류로 되돌린다.

## 차오르는 한도

```text
available = min(capacity, level + (지금 − lastAt) × capacity / 1 days)    내림
```

`level` 은 마지막으로 계산한 때의 남은 양이다. 쓸 때마다 `level` 과 `lastAt` 을 새로 적는다. 처음에는 가득 차 있다.

## 함수별 조건

번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `setDesk`, `setVenueCap`, `setAgent` | 배포한 사람 또는 주인 | 완성되어 있다 |
| `available()` | 없음 | 지금 쓸 수 있는 양 |
| `consume(agent, venue, amount)` | ① 창구만 (`NotDesk()`). ② 멈추지 않음 (`Halted()`). ③ `agentUntil[agent]` 가 지금보다 뒤 (`AgentExpired()`). ④ 운용처의 한 번 한도가 0 이 아님 (`VenueBlocked()`). ⑤ 금액이 한 번 한도 이하 (`OverPerMove()`). ⑥ 금액이 `available()` 이하 (`OverBudget(남은 양)`) | 물통에서 금액을 뺀다 |
| `halt()` | 주인이나 지킴이 (`NotAllowed()`) | 멈춘다 |
| `resume()` | 주인만 (`NotAllowed()`) | 다시 연다 |
| `setCapacity(next)` | 주인만 (`NotAllowed()`) | 지금까지 차오른 양을 **옛 속도로** 먼저 계산하고 최대치를 바꾼다. 남은 양이 새 최대치를 넘으면 최대치로 자른다 |

지킴이는 멈출 수만 있다. 잘못 멈춰도 주인이 다시 열면 되고, 지킴이의 키가 새도 돈은 나가지 않는다.

## 흔한 실수

- `lastAt` 만 새로 적고 `level` 에 차오른 양을 더하지 않는다. 자주 쓸수록 한도가 사라진다.
- 최대치를 넘어 쌓이게 둔다. 오래 쉰 뒤 한꺼번에 나간다.
- `setCapacity` 에서 물통을 다시 가득 채운다.

## 생각해 볼 것

- 아주 자주 부르면 내림 때문에 차오르는 양이 조금씩 사라진다. 누구에게 불리하고, 고칠 만한 일인가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/PolicyGuard.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit17-capstone-agent-vault/exercises ~/my-unit17      # 단원마다 처음 한 번만
./grade-units.sh 17 ~/my-unit17 -p 02-policy-guard
```
