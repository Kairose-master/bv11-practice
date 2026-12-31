# 02. 묶음으로 옮기는 아이템 (표준)

단원: [09. ERC-721, ERC-1155, ERC-165: 번호가 있는 물건들](../../README.md)

## 무엇을 만드나

번호마다 수량을 갖는 `BatchItems` 를 만든다. 한 종류 전송, 여러 종류 전송, 여러 잔액 조회를 채운다.

## 함수별 조건

여러 조건을 어기면 번호가 앞선 오류를 낸다.

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `balanceOfBatch(owners, ids)` | 두 길이가 같음 (`LengthMismatch()`) | `i` 번째 값은 `owners[i]` 가 가진 `ids[i]` 의 수량 |
| `safeTransferFrom(from, to, id, amount, data)` | ① 호출자가 `from` 이거나 전체 승인을 받음 (`NotAuthorized()`). ② `to` 가 0 이 아님 (`ZeroAddress()`). ③ 수량이 충분 (`InsufficientBalance(id)`). ④ 콜백 통과 (`UnsafeReceiver()`) | 옮긴 뒤 `TransferSingle(호출자, from, to, id, amount)`, 이어서 `onERC1155Received(호출자, from, id, amount, data)` |
| `safeBatchTransferFrom(from, to, ids, amounts, data)` | 먼저 두 길이가 같음 (`LengthMismatch()`). 이어서 위의 ①~④ | 모두 옮기거나 모두 되돌린다. `TransferBatch(호출자, from, to, ids, amounts)` 를 한 번 내고 `onERC1155BatchReceived(호출자, from, ids, amounts, data)` 를 한 번 부른다 |
| `supportsInterface(id)` | 없음 | ERC-165(`0x01ffc9a7`)와 ERC-1155(`0xd9b67a26`)에만 참 |

- 콜백은 `to` 에 코드가 있을 때만 부르고, 자기 함수의 선택자를 돌려줘야 통과다. 되돌려져도 `UnsafeReceiver()` 다.
- 같은 번호가 배열에 여러 번 나올 수 있다. 앞에서부터 차례로 처리한다.
- `from` 과 `to` 가 같아도 총량은 그대로다.

## 흔한 실수

- 묶음 전송 뒤에 한 종류용 콜백을 부른다. 받는 쪽이 두 함수를 다르게 다룬다.
- 잔액을 배열로 미리 읽어 두고 나중에 쓴다. 같은 번호가 두 번 나오면 틀린다.
- 길이를 확인하지 않는다. 짧은 쪽을 넘어가면 까닭을 알 수 없는 오류가 난다.

## 생각해 볼 것

- 번호 하나하나에 개별 승인을 두지 않은 까닭은 무엇일까? 어떤 불편과 위험이 생기는가?
- 한 번에 옮길 수 있는 종류의 수에 상한을 두어야 하는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/BatchItems.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit09-nft-multi-token/exercises ~/my-unit09      # 단원마다 처음 한 번만
./grade-units.sh 09 ~/my-unit09 -p 02-batch-items
```
