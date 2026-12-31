# 01. 서명으로 남기는 출석 (기초)

단원: [02. 서명, 주소, 논스: 누가 몇 번째로 말했나](../../README.md)

## 무엇을 만드나

학생은 "이 출석부의 n회차에 출석한다"는 내용에 서명만 하고, 스터디장이 모아서 제출하는 `AttendanceSign` 을 만든다.

## 배경

1주차 `02-signature` 는 해시와 서명에서 주소를 찾는 데까지였다. 이번에는 그 서명을 실제 규칙에 쓴다. 어느 회차인지, 이미 썼는지, 지갑이 붙이는 머리말까지 챙겨야 한다.

## 공식

```text
내용       = keccak256(abi.encode(이 컨트랙트의 주소, 회차, 학생 주소))
다이제스트 = keccak256("\x19Ethereum Signed Message:\n32" ‖ 내용)
```

## 함수별 조건

여러 조건을 어기면 번호가 앞선 오류를 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `setOpen(session, open)` | 호출자가 `leader` (`NotLeader()`) | 그 회차를 열거나 닫는다. 이미 완성되어 있다 |
| `digestOf(session, student)` | 없음 | 위 공식의 다이제스트 |
| `checkIn(session, student, v, r, s)` | ① 회차가 열려 있음 (`SessionClosed()`). ② 아직 출석하지 않음 (`AlreadyChecked()`). ③ 서명에서 되찾은 주소가 0 이 아니고 `student` 와 같음 (`BadSignature()`) | `attended[session][student]` 가 참, `countOf[session]` 이 1 는다. 누가 제출해도 된다 |

## 흔한 실수

- 회차를 서명 내용에 넣지 않는다. 1회차 서명으로 끝까지 출석할 수 있다.
- `student` 가 0 주소인 경우를 놓친다. 엉터리 서명의 복구 결과도 0 이라 서로 같다.
- 머리말을 빼고 확인한다. 실제 지갑의 `personal_sign` 결과와 맞지 않는다.

## 생각해 볼 것

- 스터디장이 서명을 받고도 제출하지 않으면 학생은 무엇을 할 수 있는가?
- 학생이 집에서 미리 서명해 보내면 이 출석부는 무엇을 증명하는가? 서명은 "그 자리에 있었다"를 증명하는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/AttendanceSign.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit02-signature-address/exercises ~/my-unit02      # 단원마다 처음 한 번만
./grade-units.sh 02 ~/my-unit02 -p 01-attendance-sign
```
