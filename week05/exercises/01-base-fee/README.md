# 01. 다음 블록 기본 수수료 (표준)

회차: `sol-3` 서명과 거래 표준, EIP-1559 · 읽을 장: 『솔리디티·표준·Web3 읽기』 장 10

## 무엇을 만드나

직전 블록이 가스를 얼마나 썼는지 보고 다음 블록의 기본 수수료(base fee)를 계산하는 컨트랙트 `BaseFee` 를 완성한다.
2주차 `02-fee-calc` 는 기본 수수료를 입력으로 받았다. 이번에는 그 값이 블록마다 어떻게 정해지는지를 계산한다.

수정할 파일은 `src/BaseFee.sol` 하나다. `TODO` 가 붙은 함수 세 개를 채운다. 상수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
기본 수수료는 가스 1 당 wei 다. 테스트의 100 gwei, 30,000,000 가스 같은 값은 계산 연습용으로 고른 값이고 실제 시세나 현재 한도가 아니다.

## 배경

블록마다 목표 가스가 있고, 목표는 가스 한도의 절반이다. 직전 블록이 목표보다 많이 썼으면 기본 수수료가 오르고, 적게 썼으면 내리고, 목표만큼 썼으면 그대로다.
한 블록에서 바뀌는 폭은 최대 1/8(12.5%)이다. 블록이 꽉 차면 1/8 오르고, 비면 1/8 내린다. 그 사이는 목표에서 벗어난 비율만큼 움직인다.

## 공식

```
target = parentGasLimit / 2

parentGasUsed == target:  next = parentBaseFee
parentGasUsed >  target:  delta = parentBaseFee × (parentGasUsed - target) / target / 8
                          next  = parentBaseFee + max(delta, 1)
parentGasUsed <  target:  delta = parentBaseFee × (target - parentGasUsed) / target / 8
                          next  = parentBaseFee - delta
```

나눗셈은 모두 정수 나눗셈(나머지 버림)이다. 곱셈을 먼저 하고 나눗셈을 나중에 한다.

## 함수별 조건

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `gasTarget(gasLimit)` | 없음 | `gasLimit / ELASTICITY_MULTIPLIER` (나머지 버림) |
| `nextBaseFee(parentBaseFee, parentGasUsed, parentGasLimit)` | ① 목표 가스가 0 보다 큼 (`ZeroGasTarget(parentGasLimit)`). ② `parentGasUsed <= parentGasLimit` (`GasUsedOverLimit(parentGasUsed, parentGasLimit)`). 둘 다 어기면 ① 을 먼저 낸다 | 위 공식의 `next` |
| `afterBlocks(baseFee, gasLimit, gasUsed[])` | 블록마다 `nextBaseFee` 와 같다 | 가스 한도가 `gasLimit` 인 블록이 `gasUsed[0]`, `gasUsed[1]`, … 순서로 이어진 뒤의 기본 수수료. 배열이 비면 `baseFee` |

언제나 성립해야 하는 것:

- 목표보다 많이 쓰면 내려가지 않고, 적게 쓰면 오르지 않는다.
- 한 블록에 오르는 폭은 `max(parentBaseFee / 8, 1)` 이하, 내리는 폭은 `parentBaseFee / 8` 이하다.

## 예시 (테스트에 들어 있는 값, 한도 30,000,000, 목표 15,000,000)

| 직전 기본 수수료 | 직전 사용 가스 | 다음 기본 수수료 |
|---|---|---|
| 100 gwei | 15,000,000 (목표) | 100 gwei |
| 100 gwei | 30,000,000 (꽉 참) | 112.5 gwei |
| 100 gwei | 0 (빔) | 87.5 gwei |
| 100 gwei | 22,500,000 | 106.25 gwei |
| 100 gwei | 7,500,000 | 93.75 gwei |
| 7 wei | 15,000,001 | 8 wei (계산은 0 이지만 최소 1 오름) |
| 100 wei | 0 | 88 wei (100 / 8 = 12) |

## 흔한 실수

- `(사용 가스 - 목표) / 목표` 를 먼저 나눈다. 정수 나눗셈이라 꽉 찬 블록이 아니면 0 이 되어 기본 수수료가 거의 움직이지 않는다.
- 목표를 넘었을 때 최소 1 wei 를 올리는 규칙을 빠뜨린다. 기본 수수료가 작을 때는 블록이 꽉 차도 오르지 않는다.
- 목표 대신 가스 한도로 비교하거나 나눈다. 꽉 찬 블록이 "목표만큼 썼다"가 되고, 목표만큼 쓴 블록에서 기본 수수료가 내린다.
- 목표와 같을 때를 `>=` 로 오르는 쪽에 넣는다. 최소 1 wei 규칙 때문에 목표만큼 써도 1 wei 씩 오른다.

## 생각해 볼 것

- 12.5% 오른 뒤 12.5% 내리면 왜 처음 값보다 낮아지는가? (`test_Sequence_FullThenEmptyNotBackToStart`)
- 혼잡이 이어져 블록이 계속 꽉 차면 기본 수수료는 몇 블록 만에 두 배가 되는가? 블록 간격이 12초라면 몇 분인가?
- 오를 때만 최소 1 wei 를 두고 내릴 때는 두지 않는다. 내릴 때도 최소 1 을 두면 기본 수수료가 작을 때 무슨 일이 생기는가?
- 2주차 `02-fee-calc` 에서 사용자가 `maxFee` 를 넉넉히 잡는 이유를 이 문제의 변화 폭 규칙으로 다시 설명해 보라.

## 책 밖 보충

- 이 세션에서는 책 원문(`books/`)을 열 권한이 없어 장 10 을 직접 읽지 못했다. 배경의 "목표는 한도의 절반, 많이 쓰면 오르고 적게 쓰면 내린다, 한 블록에 최대 1/8(12.5%)" 은 `sol-3` 회차 페이지의 핵심 개념에 적힌 내용이다. 장 10 을 읽고 이 README 와 맞지 않는 곳이 있으면 책을 따른다.
- 계산식(곱한 뒤 목표로 나누고 다시 8 로 나누는 순서, 오를 때 `max(delta, 1)`, 상수 이름 `ELASTICITY_MULTIPLIER`, `BASE_FEE_MAX_CHANGE_DENOMINATOR`)은 EIP-1559 명세에서 가져왔다.
- 실제 명세에는 런던 업그레이드 첫 블록 처리와 가스 한도 자체가 블록마다 조금씩만 바뀔 수 있다는 규칙도 있다. 이 문제는 다루지 않는다. 오류 `ZeroGasTarget`, `GasUsedOverLimit` 과 그 순서는 이 문제의 명세로 정했다.

## 제출과 채점

저장소 맨 위에서:

```bash
./grade.sh 5 ~/my-week05 -p 01-base-fee
```

처음에는 `cp -R week05/exercises ~/my-week05` 로 복사해서 시작한다.
