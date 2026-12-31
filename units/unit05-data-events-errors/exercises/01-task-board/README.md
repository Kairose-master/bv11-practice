# 01. 할 일 게시판 (기초)

단원: [05. 매핑, 구조체, 배열, 이벤트, 오류](../../README.md)

## 무엇을 만드나

팀의 할 일을 만들고, 맡고, 끝내는 `TaskBoard` 를 만든다. 일의 상태는 정해진 길로만 움직인다.

```text
Open ──take──▶ Taken ──finish──▶ Done
  │              │
  └──cancel──▶ Canceled      drop: Taken ──▶ Open
```

## 함수별 조건

번호는 1 부터 시작한다. 모든 함수는 먼저 번호가 있는지(`NoSuchTask()`), 다음에 상태가 맞는지(`WrongStatus(지금 상태)`), 마지막에 호출자가 맞는지(`NotYourTask()`)를 본다.

| 함수 | 필요한 상태 | 호출자 | 사후조건 |
|---|---|---|---|
| `create(title)` | 없음 | 누구나 | 새 번호를 돌려준다. 상태는 `Open`, `creator` 는 호출자. 빈 제목은 `EmptyTitle()` |
| `take(id)` | `Open` | 누구나 | `Taken`. `worker` 가 호출자 |
| `drop(id)` | `Taken` | `worker` | `Open`. `worker` 는 0 |
| `finish(id)` | `Taken` | `worker` | `Done`. `doneCount[호출자]` 가 1 는다 |
| `cancel(id)` | `Open` | `creator` | `Canceled` |

- `create` 는 `Created(id, creator, title)` 을 낸다.
- 나머지는 상태가 바뀔 때마다 `Moved(id, 호출자, 새 상태)` 를 낸다.
- 없는 번호의 상태는 `None` 이다.

## 흔한 실수

- 첫 번호를 0 으로 둔다. 없는 일을 물은 것과 구별되지 않는다.
- `Task memory` 로 받아 고친다. 이벤트는 나가는데 상태는 그대로다.
- `drop` 에서 `worker` 를 지우지 않는다. 다음 사람이 맡기 전까지 화면에는 옛 담당자가 보인다.

## 생각해 볼 것

- 이벤트만 읽어서 지금 `Taken` 인 일의 목록을 만들 수 있는가? 어떤 정보가 더 필요한가?
- 담당자가 사라지면 일은 어떻게 되는가? 만든 사람에게 어떤 권한을 더 주어야 하는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/TaskBoard.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit05-data-events-errors/exercises ~/my-unit05      # 단원마다 처음 한 번만
./grade-units.sh 05 ~/my-unit05 -p 01-task-board
```
