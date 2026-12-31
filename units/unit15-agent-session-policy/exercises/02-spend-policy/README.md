# 02. 움직이는 24시간 지출 정책 (심화)

단원: [15. 에이전트 지갑: 세션 키와 지출 정책](../../README.md)

## 무엇을 만드나

에이전트의 지출을 분류별로 거르는 `SpendPolicy` 를 만든다. 돈을 직접 옮기지 않고 판단과 기록만 한다. 지갑이 지출 전에 이 컨트랙트에 묻는다고 생각하자.

## 지난 24시간

한 시간을 한 칸으로 하고 24칸을 돌려 쓴다. 지금의 시(hour)는 `block.timestamp / 1 hours` 다. 지금 칸과 바로 앞 23칸의 합이 "지난 24시간"이다. 칸에 적힌 시가 이 범위 밖이면 0 으로 본다.

## 판단 순서

| 순서 | 조건 | 답 | 까닭 |
|---|---|---|---|
| 1 | 분류에 규칙이 없음 | `Deny` | `NoRule` |
| 2 | 그 분류의 허용 상대가 아님 | `Deny` | `UnknownPayee` |
| 3 | `amount > perTx` | `Deny` | `OverPerTx` |
| 4 | 지난 24시간 합 + `amount > perDay` | `Deny` | `OverPerDay` |
| 5 | `amount > askAbove` | `Ask` | `NeedsHuman` |
| 6 | 나머지 | `Allow` | `None` |

## 함수별 조건

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `setRule`, `setPayee` | `owner` 만 (`NotOwner()`) | 완성되어 있다. `setRule` 로 `perTx` 를 0 으로 두면 규칙을 끈 것이다 |
| `spentLastDay(category)` | 없음 | 지난 24시간의 합 |
| `decide(category, payee, amount)` | 없음 | 위 표의 답과 까닭. 상태를 바꾸지 않는다 |
| `approveOnce(category, payee, amount)` | `owner` 만 (`NotOwner()`) | 정확히 그 분류, 상대, 금액의 지출을 한 번 승인한다. 여러 번 부르면 횟수가 쌓인다 |
| `record(category, payee, amount)` | ① 호출자가 `agent` (`NotAgent()`). ② 답이 `Deny` 가 아님 (`Denied(까닭)`). ③ 답이 `Ask` 면 승인이 남아 있음 (`ApprovalNeeded()`) | 지금 칸에 금액을 더한다. `Ask` 였다면 승인을 하나 쓴다 |

## 흔한 실수

- 날짜가 바뀌면 0 부터 센다. 자정 앞뒤로 두 배를 쓴다.
- 하루 전의 값이 남은 칸에 그냥 더한다. 한도가 점점 줄어드는 것처럼 보인다.
- 승인이 있으면 거부 조건을 건너뛴다.

## 생각해 볼 것

- 지금 칸이 막 시작됐을 때와 거의 끝났을 때, 이 창은 실제로 몇 시간을 보는가? 실제보다 엄격한 쪽인가, 느슨한 쪽인가?
- 에이전트가 `Deny` 를 받고 같은 요청을 1분마다 되풀이한다. 어디에서 막는 것이 맞는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/SpendPolicy.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit15-agent-session-policy/exercises ~/my-unit15      # 단원마다 처음 한 번만
./grade-units.sh 15 ~/my-unit15 -p 02-spend-policy
```
