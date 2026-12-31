# 02. 에이전트 행동 기록부 (심화)

단원: [16. 의도 서명과 에이전트 행동 기록](../../README.md)

## 무엇을 만드나

에이전트가 한 일을 순서대로 남기고 사람이 검토하는 `ActionJournal` 을 만든다. 체인에는 기록마다 해시 하나만 남기고 원문은 체인 밖에 둔다. 검토자는 원문을 제출해야만 검토를 마칠 수 있다.

## 공식

```text
hashAt[0] = keccak256(abi.encode(block.chainid, 이 컨트랙트 주소))          배포할 때 이미 적혀 있다
hashAt[n] = keccak256(abi.encode(hashAt[n-1], n, 종류, 내용 해시, 기록 시각))    n 은 1 부터
```

## 함수별 조건

번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| 생성자 | `reviewer` 가 `agent` 와 다름 (`SelfReview()`) | 완성되어 있다 |
| `append(kind, payloadHash)` | ① 호출자가 `agent` (`NotAgent()`). ② 멈추지 않음 (`JournalHalted()`). ③ 내용 해시가 0 이 아님 (`EmptyPayload()`). ④ 검토하지 않은 기록이 `maxUnreviewed` 개보다 적음 (`ReviewOverdue()`) | 번호를 하나 늘리고 해시를 적는다. 번호를 돌려준다 |
| `verify(from, entries)` | ① 기록이 하나 이상이고 `from` 이 1 이상 (`BadRange()`). ② 마지막 번호가 `count` 이하 (`BadRange()`) | 원문이 `from` 번부터 이어지는 실제 기록과 같으면 참, 아니면 거짓 |
| `review(entries, ok)` | ① 호출자가 `reviewer` (`NotReviewer()`). ② 아직 검토하지 않은 **첫 기록부터** 이어지는 원문 (`Mismatch()`). 범위 오류는 `verify` 와 같다 | `reviewed` 가 그만큼 는다. `ok` 가 거짓이면 멈춘다 |
| `resume()` | 호출자가 `reviewer` (`NotReviewer()`) | 다시 적을 수 있다 |

검토자는 밀린 기록을 나눠서 검토해도 된다.

## 흔한 실수

- 해시에 시각이나 번호를 넣지 않는다.
- `review` 가 시작 번호를 인자로 받는다. 보기 좋은 뒤쪽만 검토하고 앞을 건너뛸 수 있다.
- `verify` 가 마지막 해시만 비교하고 시작 해시를 제출자에게서 받는다.

## 생각해 볼 것

- 에이전트가 실행은 하고 기록은 하지 않으면 어떻게 알아내는가? 01번 실행기와 이 기록부를 어떻게 묶겠는가?
- 원문을 가진 에이전트가 원문을 내놓지 않으면 어떻게 되는가? 이 컨트랙트에서는 무슨 일이 생기는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/ActionJournal.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit16-intent-journal/exercises ~/my-unit16      # 단원마다 처음 한 번만
./grade-units.sh 16 ~/my-unit16 -p 02-action-journal
```
