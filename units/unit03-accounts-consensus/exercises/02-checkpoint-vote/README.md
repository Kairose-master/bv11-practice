# 02. 체크포인트 투표와 최종성 (표준)

단원: [03. 계정, 가스, 합의: 상태를 바꾸고 굳히기](../../README.md)

## 무엇을 만드나

검증자가 "출발 체크포인트 → 도착 체크포인트" 연결에 투표하는 `CheckpointVote` 를 만든다. 지분이 충분히 모이면 도착점이 정당화되고, 바로 이어진 연결이면 출발점이 확정된다. 같은 도착점에 서로 다른 표를 던진 검증자는 지분을 잃는다.

## 배경

이더리움의 최종성 규칙을 아주 작게 줄였다. 실제 규칙에는 감싸는 투표에 대한 벌, 비활동 누수, 위원회와 서명 묶기가 더 있다. 여기서는 세 가지만 본다. 지분으로 세기, 3분의 2 경계, 이중 투표.

에폭 0 은 처음부터 정당화되고 확정된 것으로 시작한다.

## 함수별 조건

`vote(source, target, root)` 의 순서다.

1. 호출자의 지분이 0 이면 `NoStake()`.
2. `target` 이 `source` 이하이면 `BadLink()`.
3. `source` 가 정당화되지 않았으면 `SourceNotJustified()`.
4. 호출자가 이미 같은 `target` 에 투표했을 때, `source` 와 `root` 가 모두 같으면 `AlreadyVoted()`. 하나라도 다르면 이중 투표다. 호출자의 지분을 0 으로 만들고 `Slashed(호출자, 잃은 지분)` 을 내고 끝낸다. 새 표는 세지 않는다.
5. 표를 `ballotOf` 에 적고 `tally[linkId(source, target, root)]` 에 지분을 더한다.
6. 모인 지분이 `totalStake` 의 3분의 2 이상이면 `target` 을 정당화하고 `rootOf[target] = root` 로 적는다. `target` 이 `source + 1` 이면 `source` 를 확정하고 `lastFinalized` 를 `source` 로 올린다.

`linkId(source, target, root)` 는 `keccak256(abi.encode(source, target, root))` 다.

`totalStake` 는 벌을 준 뒤에도 줄이지 않는다. 이미 모인 표도 빼지 않는다. `lastFinalized` 는 줄어들지 않는다.

예시: 지분이 40, 30, 20 이면 합은 90, 문턱은 60 이다. 40 과 20 이 투표하면 정당화된다. 40 혼자서는 안 된다.

## 흔한 실수

- 투표한 사람 수를 센다. 지분이 작은 검증자 둘로 문턱을 넘긴다.
- 모인 지분을 전체로 먼저 나눈다. 정수 나눗셈의 결과는 0 이 된다. 양쪽에 곱해서 비교한다.
- 도착점이 정당화될 때마다 출발점을 확정한다. 사이를 건너뛴 연결로는 확정하지 않는다.

## 생각해 볼 것

- 지분의 3분의 1 이 넘는 검증자가 투표를 멈추면 무엇이 멈추는가? 이미 확정된 것은 어떻게 되는가?
- 서로 다른 두 root 가 같은 에폭에서 모두 정당화되려면 최소한 누가 무엇을 어겨야 하는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/CheckpointVote.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit03-accounts-consensus/exercises ~/my-unit03      # 단원마다 처음 한 번만
./grade-units.sh 03 ~/my-unit03 -p 02-checkpoint-vote
```
