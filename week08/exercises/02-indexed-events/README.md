# 02. 인덱서가 읽을 이벤트 (기초)

회차: `arch-7` [심화] 오프체인 백엔드와 인덱서 설계 · 읽을 장: 『솔리디티·표준·Web3 읽기』 장 16, 『AI 시대의 소프트웨어 아키텍처』 중권 장 36

## 무엇을 만드나

예치와 전송을 적는 장부 `EventLedger` 를 완성한다. 바깥의 인덱서는 이 컨트랙트의 상태를 읽지 않고 로그만 읽어서 같은 장부를 다시 만든다. 그래서 이벤트의 모양이 곧 인덱서와의 약속이다.

수정할 파일은 `src/EventLedger.sol` 하나다. 이벤트 세 개를 직접 선언하고 함수 네 개를 채운다. 상태 변수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다. ETH 나 토큰은 오가지 않는다.

## 배경

장 16 은 스토리지를 장부에, 로그를 출입 기록에 빗댄다. 로그 하나에는 낸 컨트랙트의 주소, 최대 네 칸의 topic, 길이가 정해지지 않은 data 가 들어간다. 익명이 아닌 이벤트의 `topics[0]` 은 이벤트 서명의 Keccak-256 해시이고, `indexed` 인자는 선언한 순서대로 `topics[1]` 부터 놓인다. 나머지 인자는 ABI 부호화되어 data 로 간다.

`indexed` 를 붙이면 그 값으로 로그를 골라낼 수 있다. 대신 문자열처럼 길이가 정해지지 않은 값에 붙이면 topic 에는 해시만 남아 원문을 읽을 수 없다.

회차 페이지는 같은 이벤트가 두 번 올 수 있으니 (거래 해시, 로그 인덱스)를 고유 키로 삼으라고 한다. 이 문제의 `id` 는 그 키를 대신하지 않는다. 장부가 스스로 매기는 번호라서, 인덱서가 중간에 빠뜨린 기록이 있는지 알아보는 데 쓴다.

## 이벤트 표

인자의 순서와 타입, `indexed` 여부를 표와 똑같이 맞춘다.

| 이벤트 | 인자 (순서대로) | topic 개수 | data |
|---|---|---:|---|
| `Deposited` | `address account` (indexed), `uint256 id` (indexed), `uint256 amount`, `bytes32 memo` | 3 | amount, memo (64바이트) |
| `Transferred` | `address from` (indexed), `address to` (indexed), `uint256 id` (indexed), `uint256 amount` | 4 | amount (32바이트) |
| `NoteChanged` | `address account` (indexed), `string note` | 2 | note |

topic 개수에는 `topics[0]` 의 서명 해시가 들어간다.

## 함수별 조건

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `deposit(amount, memo)` | `amount > 0` (`ZeroAmount()`) | 호출자의 잔액이 `amount` 는다. 새 기록 번호를 돌려주고 `Deposited(호출자, 번호, amount, memo)` 를 낸다 |
| `transfer(to, amount)` | ① `amount > 0` (`ZeroAmount()`). ② 호출자의 잔액이 `amount` 이상 (`InsufficientBalance(가진 양, amount)`). 번호 순서로 검사한다 | 호출자의 잔액이 줄고 `to` 의 잔액이 는다. 새 기록 번호를 돌려주고 `Transferred(호출자, to, 번호, amount)` 를 낸다 |
| `batchTransfer(to, amounts)` | ① 두 배열의 길이가 같음 (`LengthMismatch(to 길이, amounts 길이)`). ② 옮길 때마다 `transfer` 의 조건 | 배열 순서대로 옮긴다. 옮길 때마다 새 기록 번호를 쓰고 `Transferred` 를 하나씩 낸다. 하나라도 어기면 전체가 되돌려진다 |
| `setNote(note)` | 없음 | `noteOf(호출자)` 가 `note` 가 되고 `NoteChanged(호출자, note)` 를 낸다. 기록 번호는 쓰지 않는다 |

기록 번호는 1 부터 시작하고 계정과 상관없이 하나씩 는다. `lastId` 는 마지막으로 쓴 번호다. 되돌려진 호출은 로그를 남기지 않고 번호도 쓰지 않는다.

언제나 성립해야 하는 것:

- 처음부터의 `Deposited` 와 `Transferred` 로그만 순서대로 더하고 빼면 모든 주소의 `balanceOf` 와 같다.
- 두 이벤트의 `id` 를 로그 순서로 늘어놓으면 1, 2, 3, … 으로 빠짐없이 이어진다.

## 흔한 실수

- 이름과 타입만 맞추고 `indexed` 를 다른 인자에 붙인다. 이벤트 서명에는 `indexed` 가 들어가지 않아서 `topics[0]` 은 그대로다. 인덱서는 같은 이벤트로 알아보고 엉뚱한 칸을 읽는다.
- `from` 과 `to` 의 순서를 바꿔 선언하거나 바꿔 넘긴다. 둘 다 `address` 라서 컴파일러가 알려 주지 않는다.
- 문자열에 `indexed` 를 붙인다. 화면에 보여 줄 메모가 해시로만 남는다.
- 묶음 전송에서 번호 하나를 나눠 쓴다. 인덱서가 두 번째 기록을 중복으로 보고 버릴 수 있다.
- 상태는 바꾸고 이벤트를 빼먹는다. 컨트랙트는 멀쩡하지만 인덱서의 장부만 어긋난다.

## 생각해 볼 것

- `amount` 에도 `indexed` 를 붙이고 싶다면 `Transferred` 에서 무엇을 빼야 하는가? 금액으로 로그를 찾을 일이 있는가?
- 인덱서가 `id` 3 다음에 5 를 받았다. 어떤 일이 있었다고 볼 수 있고, 무엇을 해야 하는가?
- 재조직으로 블록이 바뀌면 같은 `id` 가 다른 내용으로 다시 나올 수 있다. `id` 만 고유 키로 쓰면 어떤 문제가 생기는가?
- 배포한 뒤 이벤트에 인자를 하나 더 넣으면 `topics[0]` 은 어떻게 되는가? 옛 로그를 읽던 인덱서는 무엇을 고쳐야 하는가?

## 책 밖 보충

- 이벤트 이름과 인자, 기록 번호, 오류 이름과 검사 순서는 이 문제의 명세로 정했다. `Transferred` 는 ERC-20 의 `Transfer` 와 이름도 인자도 다르다.
- 채점은 Foundry 의 `vm.recordLogs` 와 `vm.getRecordedLogs` 로 로그를 받아 topic 개수, 순서, data 를 본다. 테스트는 학생의 이벤트 선언을 가져다 쓰지 않고 위 표의 서명으로 해시를 직접 계산한다.
- 로컬 테스트에는 재조직이 없다. 재조직과 중복 처리는 이번 주 문서 산출물(인덱서 파이프라인 설계)에서 다룬다.

## 제출과 채점

저장소 맨 위에서:

```bash
./grade.sh 8 ~/my-week08 -p 02-indexed-events
```

처음에는 `cp -R week08/exercises ~/my-week08` 로 복사해서 시작한다. 01 을 풀었다면 `02-indexed-events` 폴더만 추가한다.
