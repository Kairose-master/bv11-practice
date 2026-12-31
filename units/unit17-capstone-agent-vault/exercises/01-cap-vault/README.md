# 01. 창구가 있는 금고 (심화)

단원: [17. 캡스톤: 에이전트가 정책 안에서 굴리는 금고](../../README.md)

## 무엇을 만드나

예치자의 돈과 지분을 관리하는 `CapVault` 를 만든다. 창구는 돈을 가져갔다가 돌려주면서 얼마가 돌아왔는지 알린다. 이익도 손실도 지분 값에 그대로 나타난다.

8단원의 금고와 다른 점은 셋이다. 돈의 일부가 밖에 나가 있고, 손실이 있을 수 있고, 금고의 토큰 잔액이 아니라 장부(`idle`)를 센다.

## 장부

- `idle`: 금고 안에 있는 돈. 누가 토큰을 그냥 보내도 늘지 않는다.
- `deployed`: 창구가 가져가 아직 돌려주지 않은 원금.
- `totalAssets() = idle + deployed`

```text
맡길 때 지분 = assets × (totalShares + 1) / (totalAssets + 1)   내림
찾을 때 금액 = shares × (totalAssets + 1) / (totalShares + 1)   내림
```

## 함수별 조건

번호가 앞선 오류를 먼저 낸다. 토큰은 실패하면 되돌리는 보통의 ERC-20 이다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `setDesk(desk)` | ① 배포한 사람 (`NotDeployer()`). ② 한 번만 (`DeskAlreadySet()`) | 완성되어 있다 |
| `deposit(assets)` | 지분이 0 이 아님 (`ZeroShares()`) | 지분을 계산한 뒤 토큰을 받고 `idle` 과 지분을 늘린다. 지분을 돌려준다 |
| `redeem(shares)` | ① 호출자의 지분이 충분 (`NotEnoughShares()`). ② 금액이 0 이 아님 (`ZeroAssets()`). ③ 금액이 `idle` 이하 (`NotEnoughIdle()`) | 지분을 없애고 토큰을 보낸다. 금액을 돌려준다 |
| `pull(amount)` | ① 창구만 (`NotDesk()`). ② 금액이 0 이 아님 (`ZeroAssets()`). ③ 나간 뒤의 `idle` 이 총자산의 `reserveBps` 이상 (`ReserveBroken()`). 최소 보유분은 올림으로 구한다 | `idle` 에서 `deployed` 로 옮기고 창구에 보낸다 |
| `settle(principal, returned)` | ① 창구만 (`NotDesk()`). ② `principal` 이 0 이 아니고 `deployed` 이하 (`BadPrincipal()`) | `deployed` 가 `principal` 만큼 줄고, 창구에서 `returned` 를 가져와 `idle` 에 더한다. `returned` 는 0 일 수 있다 |

## 흔한 실수

- `totalAssets` 를 토큰 잔액으로 계산한다. 밖에 나간 돈만큼 지분 값이 떨어져 보인다.
- `deployed` 를 `returned` 만큼 줄인다. 이익이나 손실이 있을 때 장부가 어긋난다.
- 토큰을 받은 뒤에 지분을 계산한다.

## 생각해 볼 것

- 에이전트가 손실을 확정하기 직전에 출금하는 예치자가 있다. 이것을 막아야 하는가? 막으면 무엇을 잃는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/CapVault.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit17-capstone-agent-vault/exercises ~/my-unit17      # 단원마다 처음 한 번만
./grade-units.sh 17 ~/my-unit17 -p 01-cap-vault
```
