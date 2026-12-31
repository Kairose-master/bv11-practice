# 01. 자릿수와 반올림 방향 (표준)

단원: [13. 정밀도, 서명 재사용, 무작위와 순서](../../README.md)

## 무엇을 만드나

자릿수가 다른 두 토큰 사이의 값을 계산하는 `UnitRounding` 을 만든다. 사용자가 낼 돈과 받을 돈의 방향이 다르다.

`base` 는 사고파는 물건, `quote` 는 값을 치르는 돈이다. 가격 `priceE8` 은 base 1개의 quote 값에 10^8 을 곱한 정수다.

## 공식

```text
낼 돈·받을 돈 = base수량 × priceE8 × 10^quote자릿수 / (10^base자릿수 × 10^8)
```

곱셈을 모두 한 뒤 한 번만 나눈다.

## 함수별 조건

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `scale(amount, fromDec, toDec, roundUp)` | 없음 | 자릿수를 바꾼 값. 늘리면 정확하고, 줄이면 `roundUp` 에 따라 올림이나 내림 |
| `costToBuy(baseAmount)` | 없음 | 사용자가 낼 quote. 올림 |
| `proceedsFromSell(baseAmount)` | 없음 | 사용자가 받을 quote. 내림 |
| `pack(amount)` | `uint128` 범위 (`TooLarge()`) | `uint128` 로 바꾼 값 |

예시: base 18자리, quote 6자리, 가격 2,000.5 일 때 base 1개는 2,000,500,000. base 1 wei 를 사는 값은 0 이 아니라 1 이고, 파는 값은 0 이다.

자릿수는 18 이하, 금액은 곱해도 넘치지 않는 크기라고 가정한다.

## 흔한 실수

- 먼저 base 를 1개 단위로 나눈다. 0.5개의 값이 0 이 된다.
- 올림에 언제나 1 을 더한다. 정확히 떨어지는 금액이 1 비싸진다.
- `uint128(amount)` 로 바로 바꾼다. 위쪽 비트가 사라진다.

## 생각해 볼 것

- 사고 바로 팔면 언제나 같거나 손해인가? 테스트의 마지막 항목이 그것을 확인한다. 방향을 반대로 하면 얼마를 벌 수 있는가?
- 곱셈이 넘칠 만큼 큰 수를 다뤄야 한다면 어떤 방법이 있는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/UnitRounding.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit13-precision-replay-mev/exercises ~/my-unit13      # 단원마다 처음 한 번만
./grade-units.sh 13 ~/my-unit13 -p 01-unit-rounding
```
