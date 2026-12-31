# 03. 에이전트 창구 (심화)

단원: [17. 캡스톤: 에이전트가 정책 안에서 굴리는 금고](../../README.md)

## 무엇을 만드나

에이전트가 부르는 유일한 문인 `AgentDesk` 를 만든다. 주인이 서명한 위임장 안에서 포지션을 열고 닫는다. 금고, 정책, 운용처는 인터페이스로만 부른다. 테스트는 가짜 부품을 끼워 넣으므로 01, 02 를 끝내지 않아도 풀 수 있다.

## 공식

```text
타입   = Mandate(address agent,address venue,uint256 maxTotal,uint256 maxLossBps,uint256 deadline,uint256 salt)
도메인 = keccak256(abi.encode(DOMAIN_TYPEHASH, keccak256("BV Agent Desk"), keccak256("1"), block.chainid, 이 컨트랙트))
다이제스트 = keccak256("\x19\x01" ‖ 도메인 ‖ keccak256(abi.encode(MANDATE_TYPEHASH, 필드를 순서대로)))

기록   head = keccak256(abi.encode(앞의 head, 종류, 포지션 번호, 금액, 까닭 해시, 시각))
```

의도 서명(16단원)은 한 번 쓰고 끝났다. 위임장은 다르다. 합계가 `maxTotal` 이 될 때까지 여러 번 쓴다. 얼마나 썼는지는 다이제스트마다 `usedOf` 에 적는다.

## 함수별 조건

번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `mandateDigest(m)` | 없음 | 위의 다이제스트 |
| `open(m, sig, amount, reason)` | ① 호출자가 `m.agent` (`WrongAgent()`). ② 지금이 `m.deadline` 이하 (`MandateExpired()`). ③ 거둬들이지 않은 위임장 (`MandateRevoked()`). ④ 주인의 서명 (`BadSignature()`). ⑤ 쓴 양 + `amount` 가 `maxTotal` 이하 (`OverMandate()`) | 아래 순서로 열고 포지션 번호를 돌려준다. 번호는 1 부터 |
| `close(id, reason)` | ① 열린 포지션 (`NotOpen()`). ② 호출자가 그 포지션의 에이전트이거나 주인 (`WrongAgent()`). ③ 돌아온 양이 `principal × (10000 − maxLossBps) / 10000` (올림) 이상이거나 호출자가 주인 (`LossNeedsOwner(돌아온 양)`) | 아래 순서로 닫고 돌아온 양을 돌려준다 |
| `revoke(digest)` | 주인만 (`NotOwner()`) | 그 위임장으로 새로 열지 못한다. 열린 포지션은 닫을 수 있다 |

`open`: 쓴 양을 적는다 → `guard.consume` → `vault.pull` → 운용처에 정확히 `amount` 를 허용하고 `enter` → 허용을 0 으로 → 포지션과 기록(`"open"`, `amount`)을 남긴다. `enter` 뒤에 창구의 잔액이 늘어난 채로 남아 있으면 운용처가 덜 가져간 것이므로 `VenueMismatch()` 로 되돌린다.

`close`: 포지션을 먼저 닫힌 것으로 적는다 → `exit` 앞뒤의 **잔액 차이**로 돌아온 양을 잰다 → 손실을 확인한다 → 금고에 그만큼 허용하고 `vault.settle(원금, 돌아온 양)` → 기록(`"close"`, 돌아온 양)을 남긴다. `guard` 에는 묻지 않는다. 멈춘 동안에도 닫을 수 있어야 한다.

서명에서 주소를 되찾는 `_recover` 는 완성되어 있다.

## 흔한 실수

- 쓴 양을 에이전트마다 적는다. 위임장을 새로 받아도 예전에 쓴 양 때문에 막히거나, 여러 위임장이 섞인다.
- 닫으면 쓴 양을 돌려준다. `maxTotal` 은 지금 나가 있는 양이 아니라 모두 합친 양이다.
- 운용처가 돌려준 값을 믿는다.

## 생각해 볼 것

- 에이전트가 100 번 열고 닫으며 매번 허용된 1% 를 잃으면 모두 얼마를 잃는가? 어느 부품이 그것을 막는가?
- 기록의 마지막 해시만 체인에 있다. 검토자가 원문을 되살리려면 무엇이 필요한가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/AgentDesk.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit17-capstone-agent-vault/exercises ~/my-unit17      # 단원마다 처음 한 번만
./grade-units.sh 17 ~/my-unit17 -p 03-agent-desk
```
