# 02. 목표 모금과 환불 (표준)

단원: [07. ETH 받기와 보내기: receive, fallback, call](../../README.md)

## 무엇을 만드나

기한 안에 목표를 채워야만 돈이 나가는 모금함 `GoalRaise` 를 만든다. 실패하면 각자 낸 돈을 찾아간다.

## 시간과 상태

```text
        지금 < deadline            지금 >= deadline
모금 중 ─────────────────▶ raised >= goal 이면 성공, 아니면 실패
```

`raised` 는 `pledge` 로 들어온 돈의 합이다. 컨트랙트 잔액이 아니다. 성공과 실패는 `raised` 로만 정하고, 끝난 뒤에는 바뀌지 않는다.

## 함수별 조건

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `pledge()` | ① 모금 중 (`Ended()`). ② 금액이 0 이 아님 (`ZeroAmount()`) | `pledgeOf[호출자]` 와 `raised` 가 는다 |
| `unpledge(amount)` | ① 모금 중 (`Ended()`). ② 낸 돈 이하 (`TooMuch()`). ③ 전송 성공 (`SendFailed()`) | 호출자의 약정과 `raised` 가 줄고 돈을 돌려받는다 |
| `collect()` | ① 호출자가 `creator` (`NotCreator()`). ② 기한이 끝남 (`NotEnded()`). ③ 성공 (`GoalNotMet()`). ④ 아직 가져가지 않음 (`AlreadyCollected()`). ⑤ 전송 성공 | `raised` 만큼 받는다. `raised` 값은 그대로 둔다 |
| `refund()` | ① 기한이 끝남 (`NotEnded()`). ② 실패한 모금 (`GoalMet()`). ③ 낸 돈이 있음 (`NothingToRefund()`). ④ 전송 성공 | 낸 돈 전부를 돌려받고 약정이 0 이 된다. `raised` 값은 그대로 둔다 |

## 흔한 실수

- 성공 여부를 `address(this).balance` 로 본다. 코드를 거치지 않은 ETH 로 목표를 채울 수 있다.
- 환불할 때 `raised` 를 줄인다. 이 문제에서는 실패한 뒤의 기록으로 남겨 둔다. 목표 이하이므로 결과는 뒤집히지 않지만 화면의 숫자가 달라진다.
- `deadline` 과 같은 시각을 `pledge` 와 `refund` 둘 다 허용한다.

## 생각해 볼 것

- 만든 사람이 자기 돈으로 모자란 목표를 채우고 전액을 가져가면 낸 사람들은 무엇을 잃는가?
- 성공한 모금을 만든 사람이 끝내 가져가지 않으면 돈은 어떻게 되는가? 기한을 하나 더 두면?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/GoalRaise.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit07-eth-transfer/exercises ~/my-unit07      # 단원마다 처음 한 번만
./grade-units.sh 07 ~/my-unit07 -p 02-goal-raise
```
