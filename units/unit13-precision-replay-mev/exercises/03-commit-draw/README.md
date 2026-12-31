# 03. 커밋과 공개로 뽑기 (심화)

단원: [13. 정밀도, 서명 재사용, 무작위와 순서](../../README.md)

## 무엇을 만드나

참가자들이 각자 낸 비밀을 섞어 당첨자를 정하는 `CommitDraw` 를 만든다. 비밀은 먼저 해시로만 낸다.

## 시간

```text
   ~ commitEnd 전        commitEnd ~ revealEnd 전       revealEnd 이후
      커밋                     공개                       추첨과 환불
```

경계 시각은 언제나 뒤 구간에 속한다.

## 공식

```text
커밋   = keccak256(abi.encode(참가자 주소, secret, 이 컨트랙트 주소))
씨앗   = 공개된 secret 을 모두 XOR 한 값
당첨   = 공개한 순서로 센 명단[ keccak256(abi.encode(씨앗)) % 공개한 사람 수 ]
상금   = 공개하지 않은 사람들의 보증금 합
```

## 함수별 조건

번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `commit(hash)` | ① 커밋 기간 (`WrongPhase()`). ② 보낸 금액이 `STAKE` 와 같음 (`WrongStake()`). ③ 처음 참가 (`AlreadyJoined()`) | 해시를 적고 `joined` 가 1 는다. 해시 0 은 `WrongReveal()` 로 거부한다(④) |
| `reveal(secret)` | ① 공개 기간 (`WrongPhase()`). ② 커밋했고 아직 공개하지 않음 (`NothingToReveal()`). ③ 해시가 맞음 (`WrongReveal()`) | 명단에 오르고 씨앗에 섞인다 |
| `draw()` | ① 공개 기간이 끝남 (`WrongPhase()`). ② 아직 뽑지 않음 (`AlreadyDrawn()`). ③ 한 명 이상 공개 (`NobodyRevealed()`) | `winner` 를 정하고 상금을 `claimable[winner]` 에 더한다 |
| `refund()` | ① 공개 기간이 끝남 (`WrongPhase()`). ② 공개했고 아직 돌려받지 않음 (`NothingToRefund()`). ③ 전송 성공 (`SendFailed()`) | 보증금을 돌려받는다 |
| `claimPrize()` | ① 받을 상금이 있음 (`NothingToRefund()`). ② 전송 성공 (`SendFailed()`) | 상금을 받는다 |

모두가 공개했다면 상금은 0 이다. 연습용 규칙이다. 실제 추첨이라면 상금을 따로 넣는다.

## 흔한 실수

- 커밋 해시에 주소를 넣지 않고 검사한다. 복사한 해시로 남의 비밀을 따라 낸다.
- 공개 기간이 끝나기 전에 뽑게 한다. 유리한 시점에 뽑아 버린다.
- 공개하지 않은 사람에게도 보증금을 돌려준다. 결과를 보고 공개를 거부해도 손해가 없다.

## 생각해 볼 것

- 아무도 공개하지 않으면 보증금은 어떻게 되는가? 이 컨트랙트에 어떤 함수를 더해야 하는가?
- 마지막 공개자가 결과를 보고 공개를 포기했을 때 다른 사람들의 당첨 확률은 어떻게 바뀌는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/CommitDraw.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit13-precision-replay-mev/exercises ~/my-unit13      # 단원마다 처음 한 번만
./grade-units.sh 13 ~/my-unit13 -p 03-commit-draw
```
