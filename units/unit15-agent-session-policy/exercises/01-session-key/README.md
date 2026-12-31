# 01. 세션 키가 있는 지갑 (심화)

단원: [15. 에이전트 지갑: 세션 키와 지출 정책](../../README.md)

## 무엇을 만드나

주인이 에이전트의 키에 좁은 권한을 주는 `SessionWallet` 을 만든다. 5주차 `03-agent-wallet` 은 허용 주소와 하루 한도, 요청마다의 승인이었다. 여기서는 임의의 호출을 다룬다. 어떤 컨트랙트의 어떤 함수를 부르는지까지 묶는다.

## 함수별 조건

번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `grant(key, target, selector, cap, duration)` | ① 호출자가 `owner` (`NotOwner()`). ② `key` 와 `target` 이 0 이 아니고, `target` 이 이 지갑이 아님 (`BadTarget()`). ③ `duration` 이 1 초 이상 7 일 이하 (`BadDuration()`) | 그 키의 세션을 새로 만든다. 이미 있으면 통째로 바뀌고 쓴 금액은 0 부터 센다. 만료 시각은 `지금 + duration` |
| `revoke(key)` | 호출자가 `owner` | 세션이 지워진다 |
| `execute(target, value, data)` | ① 호출자에게 세션이 있음 (`NoSession()`). ② 지금이 만료 시각 전 (`SessionExpired()`). ③ 대상이 같음 (`WrongTarget()`). ④ `data` 가 4바이트 이상이고 앞 4바이트가 `selector` (`WrongSelector()`). ⑤ 쓴 금액 + `value` 가 `cap` 이하 (`OverCap()`). ⑥ 호출 성공 (`CallFailed()`) | 쓴 금액이 는다. 호출 결과를 돌려준다 |
| `remaining(key)` | 없음 | 남은 금액. 세션이 없거나 만료되었으면 0 |

호출하기 전에 쓴 금액을 먼저 적는다. 실패하면 거래가 되돌려져 쓴 금액도 돌아온다.

## 흔한 실수

- 한도를 이번 금액하고만 비교한다.
- 선택자를 확인하지 않는다. 빈 `data` 로 ETH 만 보내는 길도 열린다.
- 만료 시각과 같은 순간을 허용한다.
- 호출한 뒤에 쓴 금액을 적는다. 대상이 도중에 다시 부르면 한도를 넘는다.

## 생각해 볼 것

- 선택자는 맞지만 인자가 위험할 수 있다. `transfer(to, amount)` 를 허용했을 때 `to` 를 묶으려면 무엇을 더해야 하는가?
- 세션 키가 여러 개일 때 지갑 전체의 한도는 누가 지키는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/SessionWallet.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit15-agent-session-policy/exercises ~/my-unit15      # 단원마다 처음 한 번만
./grade-units.sh 15 ~/my-unit15 -p 01-session-key
```
