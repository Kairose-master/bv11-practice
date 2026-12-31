# 02. 한 번만 쓰는 교환권 (심화)

단원: [13. 정밀도, 서명 재사용, 무작위와 순서](../../README.md)

## 무엇을 만드나

발행자가 서명한 교환권을 들고 오면 점수를 한 번 주는 `VoucherOnce` 를 만든다. 서명은 65바이트(`r`, `s`, `v` 순서) 한 덩어리로 받는다.

## 공식

```text
교환권   = keccak256(abi.encode(block.chainid, 이 컨트랙트 주소, to, amount, id, deadline))
다이제스트 = keccak256("\x19Ethereum Signed Message:\n32" ‖ 교환권)
```

## 함수별 조건

번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `digestOf(to, amount, id, deadline)` | 없음 | 위의 다이제스트 |
| `redeem(to, amount, id, deadline, sig)` | ① 지금이 `deadline` 이하 (`Expired()`). ② `id` 가 쓰이거나 취소되지 않음 (`AlreadyUsed()`). ③ 길이가 65, `s` 가 `HALF_ORDER` 이하, 되찾은 주소가 `issuer` (`BadSignature()`) | `used[id]` 가 참, `pointsOf[to]` 가 는다. 누가 제출해도 `to` 가 받는다 |
| `cancel(id)` | 호출자가 `issuer` (`NotIssuer()`) | `used[id]` 가 참. 아직 쓰지 않은 교환권을 막는다. 이미 쓴 번호여도 되돌리지 않는다 |

`issuer` 는 0 이 아니라고 가정하지 않는다. 0 으로 배포되면 어떤 서명도 통과하면 안 된다.

## 흔한 실수

- 사용 여부를 서명 바이트의 해시로 적는다. 쌍둥이 서명으로 한 번 더 받는다.
- `to` 를 내용에 넣지 않는다. 거래를 엿본 사람이 자기 주소로 바꿔 먼저 낸다.
- 길이를 확인하지 않고 잘라 읽는다. 뒤에 바이트를 붙인 서명도 통과해 "서명마다 한 번"이라는 가정이 깨진다.

## 생각해 볼 것

- 번호를 0, 1, 2 순서로만 쓰게 하는 것과 아무 번호나 쓰게 하는 것은 각각 어떤 상황에 맞는가?
- 발행자의 키를 바꿔야 한다면 이미 나간 교환권은 어떻게 할 것인가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/VoucherOnce.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit13-precision-replay-mev/exercises ~/my-unit13      # 단원마다 처음 한 번만
./grade-units.sh 13 ~/my-unit13 -p 02-voucher-once
```
