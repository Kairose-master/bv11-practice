# 02. EIP-1559 수수료 계산 (기초)

회차: `base-4` UTXO와 계정 모델, 그리고 가스 · 읽을 장: 『블록체인 기초 읽기』 장 9

## 무엇을 만드나

이더리움 거래 하나가 내는 수수료를 계산하는 컨트랙트 `FeeCalc` 를 완성한다.
장 9 는 수수료가 기본 수수료와 우선 수수료(팁) 두 칸으로 이뤄지고, 가스 한도는 송금 금액과 다른 칸이라는 데까지 설명한다. 정확한 계산식은 출처 문서에서 확인하라고 한다.
이 문제는 그 계산식(EIP-1559)을 코드로 옮긴다. 식 자체는 책 밖 내용이라 아래 "책 밖 보충"에 출처를 적었다.

수정할 파일은 `src/FeeCalc.sol` 하나다. `TODO` 가 붙은 함수 네 개를 채운다. 상수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
금액은 모두 wei, 가스 가격은 가스 1 당 wei 다. 테스트의 gwei 값(20, 30, 2 등)은 계산 연습용으로 고른 가상의 값이고 실제 시세가 아니다.

## 용어

| 이름 | 누가 정하나 | 뜻 |
|---|---|---|
| `baseFee` | 블록(프로토콜) | 그 블록에 들어가는 모든 거래가 가스 1 당 내야 하는 기본 수수료. 이 몫은 소각된다 |
| `maxFee` | 거래를 보내는 사람 | 가스 1 당 낼 수 있는 최대 금액 (`maxFeePerGas`) |
| `maxPriorityFee` | 거래를 보내는 사람 | 가스 1 당 블록 제안자에게 줄 팁의 상한 (`maxPriorityFeePerGas`) |
| `gasLimit` | 거래를 보내는 사람 | 이 거래가 쓸 수 있는 가스의 상한. 송금 금액과 다른 칸이다 |
| `gasUsed` | 실행 결과 | 실제로 쓴 가스. 단순 ETH 전송은 21,000 |

## 공식

```
priority  = min(maxPriorityFee, maxFee - baseFee)     // 가스 1 당 팁
effective = baseFee + priority                         // 가스 1 당 실제 가격 = min(maxFee, baseFee + maxPriorityFee)
burned    = gasUsed × baseFee                          // 소각분
tip       = gasUsed × priority                         // 블록 제안자 몫
total     = burned + tip = gasUsed × effective
maxCharge = gasLimit × maxFee                          // 보내기 전에 계정이 감당해야 하는 최대 금액
```

`min(maxFee, baseFee + maxPriorityFee)` 로 바로 계산해도 값은 같다. 다만 `baseFee + maxPriorityFee` 를 먼저 더하면 아주 큰 값에서 넘칠 수 있다. 테스트 `test_Effective_NoOverflowNearMax` 가 이 경우를 본다.

## 함수별 조건

| 함수 | 사전조건 (호출하는 쪽이 지킬 것) | 사후조건 (함수가 보장할 것) |
|---|---|---|
| `priorityFeePerGas(baseFee, maxFee, maxPriorityFee)` | ① `maxFee >= baseFee`. 어기면 `MaxFeeBelowBaseFee(maxFee, baseFee)`. ② `maxPriorityFee <= maxFee`. 어기면 `PriorityAboveMaxFee(maxPriorityFee, maxFee)`. 둘 다 어기면 ① 을 먼저 낸다 | 위 공식의 `priority` |
| `effectiveGasPrice(...)` | 위와 같다 (같은 오류) | `baseFee + priority`. 언제나 `baseFee <= 결과 <= maxFee` |
| `txFee(gasUsed, gasLimit, baseFee, maxFee, maxPriorityFee)` | `gasUsed <= gasLimit`. 어기면 `GasUsedOverLimit(gasUsed, gasLimit)`. 가격 조건은 위와 같다 | `(total, burned, tip)`. `total == burned + tip`. 쓰지 않은 가스(`gasLimit - gasUsed`)에는 수수료가 없다 |
| `maxCharge(gasLimit, maxFee)` | 없음 | `gasLimit × maxFee` |

## 예시 (테스트에 들어 있는 값)

| 경우 | baseFee | maxFee | maxPriorityFee | 팁 | 실효 가격 | 21,000 가스 합계 |
|---|---|---|---|---|---|---|
| 팁이 상한 안 | 20 gwei | 30 gwei | 2 gwei | 2 gwei | 22 gwei | 462,000 gwei (소각 420,000 + 팁 42,000) |
| 팁이 깎임 | 29 gwei | 30 gwei | 2 gwei | 1 gwei | 30 gwei | 630,000 gwei (소각 609,000 + 팁 21,000) |
| maxFee = baseFee | 30 gwei | 30 gwei | 2 gwei | 0 | 30 gwei | 630,000 gwei (전부 소각) |
| maxFee < baseFee | 31 gwei | 30 gwei | 2 gwei | — | — | `MaxFeeBelowBaseFee` 로 되돌림 |

## 흔한 실수

- 팁을 `maxPriorityFee` 그대로 준다. baseFee 가 오르면 실효 가격이 사용자가 정한 `maxFee` 를 넘는다.
- 소각분을 실효 가격으로 계산한다. 그러면 팁까지 소각분에 들어가 `burned + tip` 이 합계보다 커진다.
- `maxFee < baseFee` 인 거래를 거르지 않는다. 그 거래는 이 블록에 들어갈 수 없다. 검사를 빠뜨리면 엉뚱한 값을 돌려주거나 원인과 상관없는 넘침 오류로 멈춘다.
- 수수료를 `gasLimit` 으로 계산한다. 수수료는 실제로 쓴 가스로 계산한다. 한도는 미리 감당할 금액(`maxCharge`)을 정할 때 쓴다.

## 생각해 볼 것

- 사용자가 `maxFee` 를 넉넉하게 잡아도 손해를 보지 않는 이유는? 위 공식에서 `maxFee` 가 결과에 들어가는 자리는 어디인가?
- 팁을 높이면 `burned` 는 어떻게 바뀌나? (책 장 9: 팁을 올린다고 기본 수수료가 바뀌지 않는다.)
- 이 컨트랙트는 baseFee 를 입력으로 받는다. 다음 블록의 baseFee 가 어떻게 정해지는지는 5주차 `base-fee` 문제에서 다룬다.

## 책 밖 보충

장 9 는 계산식과 액수를 적지 않는다. 아래는 문제를 만들면서 책 밖에서 가져온 것이다.

- 계산식 `min(maxFee, baseFee + maxPriorityFee)`, 소각과 팁의 분리, `maxFee >= baseFee` 와 `maxFee >= maxPriorityFee` 조건: EIP-1559 명세.
- `gasLimit × maxFee` 를 미리 감당해야 한다는 조건: 같은 명세의 잔액 검사. 이 문제에서는 송금 금액(value)을 뺀 수수료 몫만 계산한다.
- 단순 전송 21,000 가스와 "기본 수수료 부분은 소각"이라는 설명: 커리큘럼 `base-4` 회차의 개념 설명.

## 제출과 채점

저장소 맨 위에서:

```bash
./grade.sh 2 ~/my-week02 -p 02-fee-calc
```
