# 01. 예치 금고 (기초)

회차: `sol-2` 가시성, payable, 상속 · 읽을 장: 『솔리디티·표준·Web3 읽기』 장 4 (장 5, 6 은 함께 읽는다)

## 무엇을 만드나

여러 사람이 ETH 를 맡기고 자기 몫만 꺼내 가는 금고 `Vault` 를 완성한다. 관리자는 새 예치를 잠시 멈추거나 관리자 자리를 넘길 수 있다.

수정할 파일은 `src/Vault.sol` 하나다. `TODO` 가 붙은 함수 여섯 개(`deposit`, `receive`, `fallback`, `withdraw`, `setPaused`, `transferOwnership`)를 채운다.
상태 변수, 이벤트, 오류 선언, 생성자는 고치지 않는다. `modifier` 와 내부 함수는 더해도 된다.

## 배경

이 회차에서 다루는 세 가지가 모두 이 금고에 들어 있다.

- **payable.** ETH 를 받는 함수는 `payable` 이어야 한다. 호출 자료 없이 ETH 만 오면 `receive()` 가, 일치하는 함수가 없으면 `fallback()` 이 실행된다. 이 금고는 `receive` 로 온 ETH 를 예치로 받고, `fallback` 으로 들어온 호출은 모두 거부한다.
- **가시성.** 밖에서 부르는 함수는 `external` 로 두었다. `deposit` 과 `receive` 가 같은 일을 하므로, 공통 부분은 밖에서 부를 수 없는 `internal` 함수로 빼면 된다.
- **msg.sender 와 tx.origin.** `msg.sender` 는 직전 호출자, `tx.origin` 은 거래를 시작한 계정이다. 관리자가 속아서 중간 컨트랙트를 부르면, 그 컨트랙트가 금고를 부를 때 `tx.origin` 은 여전히 관리자다. 권한을 `tx.origin` 으로 검사하면 이 호출이 통과한다. 테스트의 `Phisher` 가 이런 중간 컨트랙트다.

## 함수별 조건

여러 조건을 어기면 표에 적힌 순서대로 먼저 걸리는 오류를 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `deposit()` | 1. `msg.value > 0` (`ZeroAmount()`) 2. 멈춘 상태가 아님 (`IsPaused()`) | `balanceOf[msg.sender]` 와 `totalDeposits` 가 `msg.value` 만큼 늘고 `Deposited(msg.sender, msg.value)` |
| `receive()` | `deposit` 과 같음 | `deposit` 과 같음 |
| `fallback()` | 없음. 항상 되돌린다 | `UnknownCall(msg.sig)` 로 되돌린다. ETH 가 붙어 있어도 받지 않는다 |
| `withdraw(amount)` | 1. `amount > 0` (`ZeroAmount()`) 2. `amount <= balanceOf[msg.sender]` (`InsufficientBalance(잔액, amount)`) 3. 받는 쪽이 ETH 를 받음 (`TransferFailed()`) | `balanceOf[msg.sender]` 와 `totalDeposits` 가 `amount` 만큼 줄고, `msg.sender` 에게 `amount` wei 를 보내고 `Withdrawn(msg.sender, amount)`. 멈춘 상태에서도 된다 |
| `setPaused(p)` | `msg.sender == owner` (`NotOwner(msg.sender)`) | `paused == p`, `PausedSet(p)` |
| `transferOwnership(newOwner)` | 1. `msg.sender == owner` (`NotOwner(msg.sender)`) 2. `newOwner != address(0)` (`ZeroAddress()`) | `owner == newOwner`, `OwnershipTransferred(이전 owner, newOwner)`. 이전 관리자는 더 이상 관리자 함수를 부를 수 없다 |

불변식: 어느 함수가 끝난 뒤에도 `totalDeposits` 는 모든 `balanceOf` 의 합이고, 금고가 가진 ETH(`address(this).balance`)와 같다.

권한 검사는 `msg.sender` 로 한다. 관리자가 직접 보낸 거래든, 관리자 컨트랙트(다중 서명 지갑 등)가 다른 계정의 거래 안에서 부른 것이든 `msg.sender == owner` 면 통과한다.

## 흔한 실수

- 권한을 `tx.origin == owner` 로 검사한다. 관리자가 직접 부를 때는 잘 되니 손으로 해 보면 드러나지 않는다.
- `receive` 는 만들었는데 장부에 적지 않는다. ETH 는 금고에 들어왔지만 누구의 것도 아니게 된다.
- `fallback` 을 `payable` 로 두고 그 안에서 예치를 받는다. 함수 이름을 잘못 쓴 호출에 붙은 ETH 까지 받아 버린다.
- 잔액 비교를 `amount >= 잔액` 일 때 거부로 쓴다. 잔액 전부를 꺼낼 수 없다.
- `call` 의 반환값을 보지 않는다. 받는 쪽이 ETH 를 거부해도 장부에서는 빠져서, 돈은 금고에 남고 주인은 없어진다.
- 멈춘 상태에서 출금까지 막는다. 관리자 한 사람이 모든 예치금을 묶을 수 있게 된다.

## 생각해 볼 것

- `withdraw` 에서 장부를 줄이는 줄과 ETH 를 보내는 줄의 순서를 바꾸면 무엇이 위험한가? (6주차 `reentrancy-fix` 에서 다시 본다)
- `balanceOf` 를 `private` 으로 바꾸면 다른 사람의 잔액을 숨길 수 있는가?
- 누군가 `receive` 도 `deposit` 도 거치지 않고 금고에 ETH 를 넣을 수 있다면 위 불변식 가운데 어느 쪽이 깨지는가? 그때 불변식을 어떻게 고쳐 적어야 하는가?

## 책 밖 보충

- 이 문제의 배경 설명은 `sol-2` 회차 페이지의 핵심 개념을 바탕으로 썼다. 함수별 오류 이름과 검사 순서, "멈춤은 예치만 막는다"는 규칙은 이 문제의 명세로 정했다.
- ETH 를 보낼 때 `transfer`·`send` 대신 `call{value: ...}("")` 를 쓰고 반환값을 검사하는 방식, 장부를 먼저 고치고 나서 보내는 순서(검사-효과-상호작용, CEI)는 Solidity 공식 문서의 보안 고려 사항을 따랐다.
- 다른 컨트랙트가 `selfdestruct` 하면서 남은 ETH 를 이 금고로 보내는 경우처럼, `receive` 를 거치지 않고 ETH 가 들어오는 경로가 있다. 이 문제의 테스트는 그런 경로를 보지 않는다.
- 테스트의 `vm.prank(보낸 사람, tx.origin)` 과 `vm.deal` 은 Foundry 의 테스트 전용 기능(cheatcode)이다.

## 제출과 채점

저장소 맨 위에서:

```bash
./grade.sh 4 ~/my-week04 -p 01-vault-basics
```

처음에는 `cp -R week04/exercises ~/my-week04` 로 복사해서 시작한다.
