# 01. 선판매 컨트랙트 감사하고 고치기 (심화)

단원: [14. 감사: 찾고, 증명하고, 적기](../../README.md)

## 무엇을 하나

이번에는 빈 함수가 아니라 **이미 동작하는 코드**를 받는다. `Presale` 은 ETH 를 모아 토큰을 나눠 주는 선판매 컨트랙트다. 아래 명세와 어긋나는 결함이 여섯 개 있다. 찾아서 고친다.

권하는 순서는 이렇다.

1. 테스트를 보기 전에 명세와 코드를 견주어 의심 목록을 만든다.
2. 의심마다 "누가, 무엇을 불러, 얼마를 잃나"를 한 줄로 적는다.
3. 고치고 채점한다. 실패한 테스트 이름과 내 목록을 맞춰 본다.
4. 못 찾은 것이 있으면 체크리스트의 어느 줄에서 놓쳤는지 적는다.

시작 코드가 동작하는 코드라서 처음부터 통과하는 테스트가 있다. 고친 뒤에도 그 테스트는 통과해야 한다.

## 명세

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `setTreasury(to)` | ① 호출자가 `owner` (`NotOwner()`). ② 0 이 아님 (`ZeroAddress()`) | 모금액을 받을 주소가 바뀐다 |
| `buy()` | ① 지금이 `endTime` 전 (`Closed()`). ② 금액이 0 이 아님 (`ZeroAmount()`). ③ 받은 뒤의 `raised` 가 `hardCap` 이하 (`CapExceeded()`) | 낸 돈이 적힌다 |
| `tokensFor(paid)` | 없음 | `paid × tokensPerEth / 1e18` 내림. 1 ETH 보다 작은 금액도 비율대로 계산한다 |
| `finalize()` | ① `endTime` 이후 (`NotClosed()`). ② `raised` 가 `softCap` 이상 (`SoftCapNotMet()`). ③ 아직 안 함 (`AlreadyFinalized()`). ④ 전송 성공 (`SendFailed()`) | 모금액 전부가 `treasury` 로 간다. 누구나 부른다 |
| `claim()` | ① 마감함 (`NotFinalized()`). ② 받을 것이 있음 (`NothingToClaim()`) | 낸 돈만큼의 토큰을 **한 번** 받는다 |
| `refund()` | ① `endTime` 이후 (`NotClosed()`). ② `raised` 가 `softCap` 미만 (`SoftCapMet()`). ③ 낸 돈이 있음 (`NothingToRefund()`). ④ 전송 성공 (`SendFailed()`) | 낸 돈 전부를 **한 번** 돌려받는다 |

`refund` 와 `claim` 뒤에는 `paidBy[호출자]` 가 0 이 된다. `raised` 는 바꾸지 않는다. 언제나 `raised` 는 `hardCap` 이하다.

## 흔한 실수

- 실패한 테스트에 맞춰 한 줄씩 고치고 까닭을 적지 않는다. 다음 코드에서 같은 것을 또 놓친다.
- 고치면서 원래 되던 기능을 막는다. 모두를 막으면 공격도 막히지만 제품이 아니다.

## 생각해 볼 것

- 여섯 가지의 등급을 매겨 보자. 누구나 할 수 있는 것과 조건이 필요한 것은 무엇인가?
- 이 명세 자체에도 아쉬운 점이 있다. `treasury` 가 ETH 를 거절하는 주소라면 토큰은 언제 받을 수 있는가?

보고서 양식은 단원 README 의 "문서 실습"에 있다.

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/Presale.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit14-audit-practice/exercises ~/my-unit14      # 단원마다 처음 한 번만
./grade-units.sh 14 ~/my-unit14 -p 01-audit-presale
```
