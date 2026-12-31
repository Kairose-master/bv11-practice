# 02. 시간에 비례하는 보상 (표준)

단원: [11. 대출, 보상 분배, 플래시론: 시간이 만드는 숫자](../../README.md)

## 무엇을 만드나

정해진 기간 동안 초당 일정한 보상을 맡긴 사람들에게 나누는 `RewardStream` 을 만든다. 사람 수가 늘어도 계산량이 늘지 않아야 한다. 맡기는 토큰과 보상 토큰은 이 컨트랙트 안의 숫자다.

## 공식

```text
센 시각        = min(지금, endTime)
한 조각당 증가 = rate × (센 시각 - lastUpdate) × 1e18 / totalStaked      (내림)
받을 보상      = owed + stakeOf × (perShare - paidPerShare) / 1e18         (내림)
```

아무도 맡기지 않은 동안의 보상은 아무에게도 가지 않는다. 이때도 `lastUpdate` 는 앞으로 간다.

## 함수별 조건

`stake`, `unstake`, `claim`, `fund` 는 먼저 지난 시간을 `perShare` 에 반영하고 호출자의 보상을 `owed` 로 옮긴다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `perShareNow()` | 없음 | 지금까지 반영한 한 조각당 누적값 |
| `earned(user)` | 없음 | 지금 받을 보상 |
| `stake(amount)` | `amount` 가 0 이 아님 (`ZeroAmount()`) | 맡긴 양이 는다 |
| `unstake(amount)` | 맡긴 양 이하 (`TooMuch()`) | 맡긴 양이 준다. 쌓인 보상은 `owed` 에 남는다 |
| `claim()` | 없음 | 받을 보상 전부가 `paidOut[호출자]` 로 가고 `owed` 는 0. 금액을 돌려준다 |
| `fund(rate, duration)` (완성) | 이전 기간이 끝남 (`StillRunning()`) | 새 기간을 시작한다. `lastUpdate` 는 지금이 된다 |

`fund` 는 `perShareNow()` 를 부르므로 그 함수를 먼저 채워야 테스트가 움직인다.

## 흔한 실수

- 맡긴 양을 바꾼 뒤에 정산한다. 방금 넣은 큰돈으로 과거의 보상을 가져간다.
- `endTime` 에서 멈추지 않는다. 준비한 것보다 많은 보상을 약속한다.
- 다 뺄 때 쌓인 보상을 지운다.

## 생각해 볼 것

- 보상이 나오기 직전에 큰돈을 맡기고 바로 빼는 사람은 이 방식에서 얼마를 받는가?
- 내림 때문에 나눠 주지 못한 아주 작은 양은 어디에 남는가? 맡긴 양이 아주 크고 `rate` 가 작으면?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/RewardStream.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit11-lending-staking-flash/exercises ~/my-unit11      # 단원마다 처음 한 번만
./grade-units.sh 11 ~/my-unit11 -p 02-reward-stream
```
