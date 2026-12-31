# 01. 상한과 소각이 있는 토큰 (기초)

단원: [08. ERC-20, permit, ERC-4626: 똑같은 조각들의 약속](../../README.md)

## 무엇을 만드나

12주차 `02-allowance-shop` 의 토큰은 전송과 승인까지였다. 여기서는 표준이 비워 둔 부분을 채운다. 발행 권한과 상한, 소각, 남의 토큰을 허용량으로 소각하기, 최댓값 허용량을 다루는 `CappedToken` 이다.

## 함수별 조건

여러 조건을 어기면 번호가 앞선 오류를 낸다. 성공하면 `bool` 을 돌려주는 함수는 참을 돌려준다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `mint(to, amount)` | ① 호출자가 `minter` (`NotMinter()`). ② 발행 뒤 총량이 `cap` 이하 (`CapExceeded()`) | `to` 의 잔액과 `totalSupply` 가 는다. `Transfer(0, to, amount)` |
| `transfer(to, amount)` | ① `to` 가 0 이 아님 (`ZeroAddress()`). ② 잔액이 충분 (`InsufficientBalance()`) | 잔액이 옮겨진다. `Transfer` |
| `approve(spender, amount)` | 없음 | 완성되어 있다. 허용량이 `amount` 가 된다. `Approval` |
| `transferFrom(from, to, amount)` | ① 허용량이 충분 (`InsufficientAllowance()`). ②③ 은 `transfer` 와 같음 | 잔액이 옮겨지고 허용량이 준다. 허용량이 `uint256` 의 최댓값이면 줄이지 않는다 |
| `burn(amount)` | 잔액이 충분 (`InsufficientBalance()`) | 호출자의 잔액과 `totalSupply` 가 준다. `Transfer(호출자, 0, amount)` |
| `burnFrom(from, amount)` | ① 허용량이 충분. ② 잔액이 충분 | `from` 의 토큰을 소각하고 허용량을 `transferFrom` 과 같은 규칙으로 줄인다 |

언제나: 모든 잔액의 합은 `totalSupply` 와 같고 `totalSupply` 는 `cap` 이하다. 소각한 만큼은 다시 발행할 수 있다.

## 흔한 실수

- `burnFrom` 에서 허용량을 보지 않는다. 누구나 남의 토큰을 없앤다.
- 소각하면서 `totalSupply` 를 그대로 둔다. 상한에 막혀 다시 발행하지 못한다.
- 발행 이벤트를 빼먹는다.

## 생각해 볼 것

- 이 토큰의 상한은 "지금까지 발행한 총량"의 상한인가, "지금 있는 양"의 상한인가? 소개 글에는 어떻게 적어야 오해가 없는가?
- `minter` 의 키가 새면 상한은 무엇을 막아 주고 무엇을 막지 못하는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/CappedToken.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit08-fungible-permit-vault/exercises ~/my-unit08      # 단원마다 처음 한 번만
./grade-units.sh 08 ~/my-unit08 -p 01-capped-token
```
