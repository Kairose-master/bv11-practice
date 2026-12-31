# 01. 거래 한 건의 상태 변화 (기초)

단원: [03. 계정, 가스, 합의: 상태를 바꾸고 굳히기](../../README.md)

## 무엇을 만드나

거래 한 건을 받아 계정 표를 바꾸는 `StateStep` 을 만든다. 실제 코드를 실행하지는 않는다. 얼마나 일해야 하는지(`gasNeeded`)와 실행이 되돌려졌는지(`reverts`)를 인자로 받는다.

## 배경

2주차 `02-fee-calc` 는 수수료 한 건의 숫자만 계산했다. 여기서는 그 수수료가 잔액, 논스와 어떻게 함께 움직이는지, 어떤 실패는 비용을 남기고 어떤 실패는 남기지 않는지를 본다. 가격은 간단히 `gasPrice` 하나로 쓴다.

## 함수별 조건

`apply_(t, gasNeeded, reverts)` 의 사전조건이다. 번호가 앞선 오류를 먼저 낸다. 어기면 거래가 무효이고 아무것도 바뀌지 않는다.

| 번호 | 조건 | 어기면 |
|---|---|---|
| ① | `t.nonce` 가 보낸 사람의 논스와 같다 | `WrongNonce()` |
| ② | `t.gasLimit` 이 21,000 이상 | `GasLimitTooLow()` |
| ③ | 잔액이 `t.value + t.gasLimit × t.gasPrice` 이상 | `CannotAfford()` |

무효가 아니면 다음을 한다.

| 경우 | 실제 가스 | ETH 이동 | 반환값 |
|---|---|---|---|
| `gasNeeded` 가 한도 이하이고 `reverts` 가 거짓 | `gasNeeded` | `value` 를 `to` 로 | 참 |
| `gasNeeded` 가 한도 이하이고 `reverts` 가 참 | `gasNeeded` | 없음 | 거짓 |
| `gasNeeded` 가 한도 초과 | `gasLimit` | 없음 | 거짓 |

세 경우 모두 `실제 가스 × gasPrice` 가 보낸 사람에게서 `producer` 로 가고 논스가 1 는다. 모든 계정의 잔액 합은 바뀌지 않는다.

`requiredBalance(t)` 는 ③ 의 오른쪽 값을 돌려준다.

## 흔한 실수

- 필요한 잔액을 `gasNeeded` 로 계산한다. 시작할 때는 얼마나 쓸지 모른다.
- 실패한 거래의 논스를 올리지 않는다. 같은 거래를 끝없이 다시 넣을 수 있다.
- 자기에게 보내는 거래에서 잔액을 미리 읽어 두었다가 덮어쓴다. 돈이 생기거나 사라진다.

## 생각해 볼 것

- `producer` 가 자기 거래를 자기 블록에 넣으면 수수료는 실제로 비용인가?
- 이 모형에서는 수수료 전부가 `producer` 에게 간다. 기본 수수료를 태우면 어떤 불변식이 바뀌는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/StateStep.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit03-accounts-consensus/exercises ~/my-unit03      # 단원마다 처음 한 번만
./grade-units.sh 03 ~/my-unit03 -p 01-state-step
```
