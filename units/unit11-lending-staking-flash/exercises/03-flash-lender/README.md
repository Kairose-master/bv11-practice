# 03. 플래시론 창구 (심화)

단원: [11. 대출, 보상 분배, 플래시론: 시간이 만드는 숫자](../../README.md)

## 무엇을 만드나

예치된 ETH 를 한 거래 동안 담보 없이 빌려주는 `FlashLender` 를 만든다. 원금과 수수료가 돌아왔는지, 받는 쪽이 이 대출을 알고 받았는지, 대출 중에 장부를 속이지 않았는지를 확인한다.

## 함수별 조건

수수료는 9 bps 이고 올림한다. 번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `feeFor(amount)` | 없음 | `amount × 9 / 10,000` 올림 |
| `deposit()` | 대출 중이 아님 (`Locked()`) | `depositOf[호출자]` 와 `totalDeposits` 가 는다 |
| `withdraw(amount)` | ① 대출 중이 아님 (`Locked()`). ② 예치한 만큼 (`TooMuch()`). ③ 전송 성공 (`SendFailed()`) | 예치가 줄고 ETH 를 받는다 |
| `flash(receiver, amount, data)` | ① 대출 중이 아님 (`Locked()`). ② `amount` 가 0 보다 크고 컨트랙트 잔액 이하 (`BadAmount()`). ③ 콜백이 `MAGIC` 을 돌려줌 (`BadCallback()`). ④ 끝난 뒤 잔액이 `시작 전 잔액 + 수수료` 이상 (`NotRepaid()`) | `feesEarned` 가 수수료만큼 는다. 잠금이 풀린다 |

- 콜백은 `receiver.onFlashLoan{value: amount}(호출자, amount, fee, data)` 다.
- 빌린 쪽은 `receive()` 로 ETH 를 보내 갚는다. 완성되어 있고 대출 중에도 받는다.
- 콜백이 스스로 되돌리면 그 오류가 그대로 전달되어도 된다.
- 대출이 끝나면 언제나 `잔액 >= totalDeposits` 다.

## 흔한 실수

- 대출 중에 `deposit` 을 받아 준다. 갚은 것처럼 보이면서 예금이 생긴다.
- 콜백의 반환값을 보지 않는다. 대출을 원하지 않은 컨트랙트에 대출을 떠넘겨 수수료만 물릴 수 있다.
- 원금이 돌아왔는지만 보고 수수료를 빼먹는다.

## 생각해 볼 것

- 받는 쪽 컨트랙트는 콜백에서 무엇을 확인해야 하는가? 아무나 `onFlashLoan` 을 부를 수 있다면?
- 다른 서비스가 이 컨트랙트의 잔액을 가격이나 몫의 계산에 쓴다면 대출 중에 무엇을 보게 되는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/FlashLender.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit11-lending-staking-flash/exercises ~/my-unit11      # 단원마다 처음 한 번만
./grade-units.sh 11 ~/my-unit11 -p 03-flash-lender
```
