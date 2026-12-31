# 02. 이어지는 규칙과 super (표준)

단원: [06. 상속, 인터페이스, 라이브러리](../../README.md)

## 무엇을 만드나

점수를 옮길 때마다 거치는 규칙을 부모 컨트랙트로 나눈다. 규칙마다 검사 하나를 맡고 `super` 로 다음 규칙을 부른다. 마지막 컨트랙트 `RuledPoints` 가 모두를 묶는다.

```text
RuledPoints is CapRule, BlockRule
  _beforeMove:  RuledPoints → BlockRule → CapRule → PointsBase
```

## 배경

한 줄로 세운 순서를 눈으로 확인할 수 있게 `trace` 라는 배열을 둔다. 각 단계는 자기 검사를 마친 **뒤** 자기 글자를 `trace` 에 넣고, 이어서 `super._beforeMove(from, to, amount)` 를 부른다. 실제 컨트랙트에는 이런 배열을 두지 않는다. 연습용이다.

## 함수별 조건

| 자리 | 검사 (어기면) | `trace` 에 넣는 글자 |
|---|---|---|
| `RuledPoints._beforeMove` | 없음 | `R` |
| `BlockRule._beforeMove` | `from` 과 `to` 둘 다 막힌 주소가 아님 (`Blocked(걸린 주소)`). `from` 을 먼저 본다 | `B` |
| `CapRule._beforeMove` | 한 번에 `maxMove` 이하 (`OverMax()`) | `C` |
| `PointsBase._beforeMove` | `from` 의 잔액이 `amount` 이상 (`NotEnough()`) | `P` |

`PointsBase.move(to, amount)` 는 `_beforeMove(호출자, to, amount)` 를 부른 뒤 잔액을 옮긴다. 옮긴 뒤 `lastMover` 에 호출자를 적는다. 자기에게 옮겨도 잔액은 그대로다.

`RuledPoints` 의 상속 순서와 생성자는 완성되어 있다.

## 흔한 실수

- `super` 를 부르지 않는다. 뒤에 있는 한도 검사와 잔액 검사가 사라진다.
- `super._beforeMove` 대신 `PointsBase._beforeMove` 를 직접 부른다. 가운데 규칙을 건너뛴다.
- `to` 만 막는다. 막힌 사람이 점수를 밖으로 옮긴다.

## 생각해 볼 것

- `is CapRule, BlockRule` 을 `is BlockRule, CapRule` 로 바꾸면 `trace` 와, 두 규칙을 모두 어겼을 때의 오류가 어떻게 달라지는가?
- 규칙이 열 개로 늘고 배포 뒤에 켜고 꺼야 한다면 상속 말고 어떤 모양이 나은가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/RuledPoints.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit06-inherit-interface-library/exercises ~/my-unit06      # 단원마다 처음 한 번만
./grade-units.sh 06 ~/my-unit06 -p 02-rule-chain
```
