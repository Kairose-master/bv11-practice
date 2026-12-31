# 01. 교환 의도 실행기 (심화)

단원: [16. 의도 서명과 에이전트 행동 기록](../../README.md)

## 무엇을 만드나

주인이 서명한 교환 의도를 에이전트가 실행하는 `IntentExecutor` 를 만든다. 에이전트는 거래소를 고를 수 있지만 의도의 한계를 넘지 못한다. 에이전트가 고른 거래소는 악의적일 수 있다고 생각한다.

## 공식

```text
타입   = SwapIntent(address owner,address agent,address tokenIn,address tokenOut,uint256 amountIn,uint256 minOut,uint256 nonce,uint256 deadline)
구조   = keccak256(abi.encode(INTENT_TYPEHASH, 필드를 순서대로))
도메인 = keccak256(abi.encode(DOMAIN_TYPEHASH, keccak256("BV Intent"), keccak256("1"), block.chainid, 이 컨트랙트))
다이제스트 = keccak256("\x19\x01" ‖ 도메인 ‖ 구조)
```

번호 `n` 은 `usedBits[owner][n / 256]` 의 `n % 256` 번째 비트다.

## 함수별 조건

번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `digestOf(intent)` | 없음 | 위의 다이제스트. 도메인은 부를 때마다 계산한다 |
| `isUsed(owner, nonce)` | 없음 | 쓰거나 취소한 번호면 참 |
| `cancel(nonce)` | 없음 | 호출자의 그 번호를 쓴 것으로 표시한다 |
| `execute(intent, sig, venue)` | ① 호출자가 `intent.agent` (`WrongAgent()`). ② 지금이 `deadline` 이하 (`IntentExpired()`). ③ 쓰지 않은 번호 (`NonceUsed()`). ④ 서명이 주인의 것 (`BadSignature()`). ⑤ 두 토큰이 다름 (`SameToken()`). ⑥ 실제로 받은 양이 `minOut` 이상 (`TooLittleOut(받은 양)`) | 아래 순서로 바꾸고, 받은 양을 돌려준다 |

`execute` 가 하는 일은 이렇다.

1. 번호를 쓴 것으로 표시한다.
2. 주인에게서 `tokenIn` 을 `amountIn` 만큼 가져온다.
3. 거래소에 정확히 `amountIn` 만 허용하고 `swap` 을 부른다.
4. `tokenOut` 의 잔액이 늘어난 만큼을 받은 양으로 본다. `swap` 이 돌려준 값은 쓰지 않는다.
5. 허용을 0 으로 돌린다.
6. 받은 `tokenOut` 과, 거래소가 가져가지 않은 `tokenIn` 을 주인에게 보낸다.

토큰은 실패하면 되돌리는 보통의 ERC-20 이다. 누가 실수로 실행기에 보낸 토큰이 있을 수 있다. 그것을 받은 양으로 세면 안 된다.

서명에서 주소를 되찾는 `_recover` 는 완성되어 있다. 잘못된 서명이면 0 을 돌려준다.

## 흔한 실수

- `swap` 이 돌려준 값을 믿는다.
- 잔액 전체를 받은 양으로 센다. 전에 남아 있던 토큰 덕분에 최소 금액을 통과한다.
- 되찾은 주소가 0 인 경우를 놓친다. `owner` 가 0 인 의도가 통과한다.
- 남은 허용을 지우지 않는다.

## 생각해 볼 것

- 의도에 거래소를 넣지 않았다. 넣으면 무엇을 얻고 무엇을 잃는가?
- 이 실행기는 에이전트가 바닥에 딱 맞는 값으로만 바꿔도 막지 못한다. 무엇으로 알아낼 수 있는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/IntentExecutor.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit16-intent-journal/exercises ~/my-unit16      # 단원마다 처음 한 번만
./grade-units.sh 16 ~/my-unit16 -p 01-intent-executor
```
