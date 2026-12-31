# 02. 역할의 출처까지 지키기 (표준)

단원: [12. 재진입과 접근 제어: 순서와 문지기](../../README.md)

## 무엇을 만드나

관리자(`ADMIN`)는 역할을 주고 뺏고, 출납(`TREASURER`)은 돈을 보낸다. 두 일이 섞이지 않는 `RoleGate` 를 만든다. 배포와 초기화가 나뉜 상황도 다룬다.

## 함수별 조건

모든 권한은 `msg.sender` 로 확인한다. 번호가 앞선 오류를 먼저 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `initialize(admin)` | ① 호출자가 `deployer` (`NotDeployer()`). ② 아직 초기화하지 않음 (`AlreadyInitialized()`). ③ `admin` 이 0 이 아님 (`ZeroAddress()`) | `initialized` 가 참, `admin` 이 관리자가 되고 `adminCount` 는 1. 배포자에게 역할이 남지 않는다 |
| `grant(role, who)` | ① 호출자가 관리자 (`Missing(ADMIN)`). ② `who` 가 0 이 아님 (`ZeroAddress()`) | `hasRole[role][who]` 가 참. 이미 있으면 그대로다. 관리자가 새로 늘면 `adminCount` 도 는다 |
| `revoke(role, who)` | ① 호출자가 관리자 (`Missing(ADMIN)`). ② 마지막 관리자를 빼는 것이 아님 (`LastAdmin()`) | 거짓. 없던 역할이면 그대로다 |
| `pay(to, amount)` | ① 호출자가 출납 (`Missing(TREASURER)`). ② 잔액이 충분 (`NotEnough()`). ③ 전송 성공 (`SendFailed()`) | ETH 를 보낸다 |

관리자라고 해서 `pay` 를 부를 수 있는 것은 아니다. 스스로에게 출납 역할을 주면 그 사실이 이벤트로 남는다. `RoleChanged(role, who, on)` 은 상태가 실제로 바뀔 때만 낸다.

## 흔한 실수

- 초기화를 "아직 안 됐으면 누구나"로 연다.
- 이미 관리자인 사람을 다시 등록하며 `adminCount` 를 올린다. 마지막 관리자를 뺄 수 있게 된다.
- `tx.origin` 으로 확인한다. 출납 담당이 속아서 누른 컨트랙트가 돈을 보낸다.

## 생각해 볼 것

- 관리자 한 명의 키가 새면 이 컨트랙트에서 잃을 수 있는 최대치는 얼마인가? 시간을 벌려면 무엇을 더해야 하는가?
- 역할이 다섯 개로 늘면 "누가 누구에게 무엇을 줄 수 있나"를 어떤 표로 그리겠는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/RoleGate.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit12-reentrancy-access/exercises ~/my-unit12      # 단원마다 처음 한 번만
./grade-units.sh 12 ~/my-unit12 -p 02-role-gate
```
