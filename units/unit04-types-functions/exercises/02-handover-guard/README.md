# 02. 관리자 넘기기와 비상 멈춤 (기초)

단원: [04. 타입, 함수, 가시성, modifier](../../README.md)

## 무엇을 만드나

소유자를 안전하게 넘기고, 문제가 생기면 빨리 멈출 수 있는 `HandoverGuard` 를 만든다. 멈추는 사람과 다시 여는 사람이 다르다.

## 배경

4주차 금고에서는 관리자 한 사람이 멈추고 열었다. 실제 팀에서는 새벽에 깨어 있는 당번이 멈출 수 있어야 하지만, 다시 여는 결정은 원인을 확인한 소유자가 해야 한다. 멈추기는 쉽고 열기는 어렵게 나눈다.

## 함수별 조건

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `propose(next)` | ① 호출자가 `owner` (`NotOwner()`). ② `next` 가 0 이 아님 (`ZeroAddress()`) | `pendingOwner` 가 `next`. `owner` 는 그대로다. 다시 부르면 후보가 바뀐다 |
| `accept()` | 호출자가 `pendingOwner` (`NotPending()`) | 호출자가 `owner` 가 되고 `pendingOwner` 는 0 이 된다 |
| `cancel()` | 호출자가 `owner` | `pendingOwner` 가 0 이 된다 |
| `setGuardian(g)` | 호출자가 `owner` | `guardian` 이 `g`. 0 이면 당번이 없다 |
| `pause()` | 호출자가 `owner` 또는 `guardian` (`NotAllowed()`) | `paused` 가 참 |
| `unpause()` | 호출자가 `owner` (`NotOwner()`) | `paused` 가 거짓 |
| `work()` | 멈추지 않음 (`Paused()`) | `workCount` 가 1 는다. 누구나 부른다 |

modifier `onlyOwner` 와 `whenOpen` 의 안쪽도 직접 채운다. 멈춘 동안에도 소유권은 넘길 수 있다.

## 흔한 실수

- `accept` 뒤에 `pendingOwner` 를 지우지 않는다. 나중에 소유자가 바뀐 뒤 옛 후보가 다시 받아 간다.
- `unpause` 도 당번에게 연다. 당번의 키 하나만 새어도 멈춤이 의미를 잃는다.
- 멈춘 동안 소유권 이전까지 막는다. 소유자 키를 바꿔야 할 때가 바로 멈춘 때일 수 있다.

## 생각해 볼 것

- 당번의 키가 새면 공격자가 할 수 있는 가장 나쁜 일은 무엇인가? 소유자의 키가 새면?
- 이 구조에서 소유자를 여러 명이 함께 서명하는 지갑으로 바꾸려면 코드를 고쳐야 하는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/HandoverGuard.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit04-types-functions/exercises ~/my-unit04      # 단원마다 처음 한 번만
./grade-units.sh 04 ~/my-unit04 -p 02-handover-guard
```
