# 02. 서명으로 승인하기 (표준)

단원: [08. ERC-20, permit, ERC-4626: 똑같은 조각들의 약속](../../README.md)

## 무엇을 만드나

승인 거래 대신 서명으로 허용량을 적는 `PermitToken` 을 완성한다. 전송과 승인은 이미 되어 있다. 도메인 구분자와 `permit` 을 채운다.

## 배경

5주차 `02-typed-sig` 는 서명 한 장으로 바로 잔액을 옮겼다. `permit` 은 옮기지 않고 허용량만 적는다. 지갑과 거래소가 함께 쓰는 표준이라 타입 문자열과 함수 이름, 필드 순서가 정해져 있다.

## 공식

```text
구조체 해시 = keccak256(abi.encode(PERMIT_TYPEHASH, owner, spender, value, 지금 논스, deadline))
다이제스트  = keccak256(0x19 0x01 ‖ DOMAIN_SEPARATOR() ‖ 구조체 해시)
DOMAIN_SEPARATOR = keccak256(abi.encode(DOMAIN_TYPEHASH, keccak256(name), keccak256("1"), block.chainid, 이 토큰의 주소))
```

`DOMAIN_SEPARATOR()` 는 부를 때마다 지금 체인 번호로 계산한다.

## 함수별 조건

`permit(owner, spender, value, deadline, v, r, s)` 의 조건이다. 번호가 앞선 오류를 먼저 낸다.

| 번호 | 조건 | 어기면 |
|---|---|---|
| ① | 지금 시각이 `deadline` 이하 | `PermitExpired()` |
| ② | `s` 가 `HALF_ORDER` 이하 | `InvalidSignature()` |
| ③ | 되찾은 주소가 0 이 아니고 `owner` 와 같음 | `InvalidSignature()` |

성공하면 `nonces[owner]` 가 1 늘고, 허용량이 `value` 가 되고, `Approval(owner, spender, value)` 를 낸다. 누가 제출해도 된다.

## 흔한 실수

- 논스를 올리지 않는다. 승인을 회수해도 옛 서명으로 되살아난다.
- 배포할 때 도메인 구분자를 계산해 저장해 둔다. 체인이 갈라지면 양쪽에서 같은 서명이 통한다.
- `spender` 를 `msg.sender` 로 바꿔 계산한다. 대신 제출하는 사람은 지출자가 아닐 수 있다.

## 생각해 볼 것

- 사용자가 서명만 하고 아무도 제출하지 않았다. 이 서명은 언제까지 위험한가? 미리 무효로 만들 방법은?
- 피싱 사이트가 거래 대신 `permit` 서명을 요구하는 까닭은 무엇인가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/PermitToken.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit08-fungible-permit-vault/exercises ~/my-unit08      # 단원마다 처음 한 번만
./grade-units.sh 08 ~/my-unit08 -p 02-permit-token
```
