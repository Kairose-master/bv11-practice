# 01. 안전하게 옮기는 물건 (표준)

단원: [09. ERC-721, ERC-1155, ERC-165: 번호가 있는 물건들](../../README.md)

## 무엇을 만드나

ERC-721 의 핵심을 갖춘 `SafeNft` 를 만든다. 발행과 조회는 완성되어 있다.

## 함수별 조건

여러 조건을 어기면 번호가 앞선 오류를 낸다. 없는 번호를 물으면 모두 `NoSuchToken()` 이다(①보다 먼저).

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `approve(to, id)` | 호출자가 주인이거나 주인의 전체 승인을 받음 (`NotAuthorized()`) | `getApproved[id]` 가 `to`. `Approval(주인, to, id)` |
| `setApprovalForAll(op, ok)` | 없음 | 완성되어 있다. `isApprovedForAll[호출자][op]`. `ApprovalForAll` |
| `transferFrom(from, to, id)` | ① 호출자가 주인이거나, 그 물건을 승인받았거나, 전체 승인을 받음 (`NotAuthorized()`). ② `from` 이 지금 주인 (`WrongOwner()`). ③ `to` 가 0 이 아님 (`ZeroAddress()`) | 주인과 두 사람의 `balanceOf` 가 바뀐다. 그 물건의 개별 승인이 지워진다. `Transfer(from, to, id)` |
| `safeTransferFrom(from, to, id, data)` | 위와 같고, `to` 에 코드가 있으면 `onERC721Received(호출자, from, id, data)` 가 약속한 값을 돌려줌 (`UnsafeReceiver()`) | 위와 같다. 콜백은 장부를 모두 바꾼 뒤에 부른다. 콜백이 되돌려져도 `UnsafeReceiver()` 로 알린다 |
| `supportsInterface(id)` | 없음 | ERC-165(`0x01ffc9a7`)와 ERC-721(`0x80ac58cd`)에만 참 |

## 흔한 실수

- 옮긴 뒤 개별 승인을 지우지 않는다.
- 권한만 보고 `from` 이 주인인지 보지 않는다. 다른 사람의 `balanceOf` 가 줄어든다.
- 콜백이 돌려준 값을 비교하지 않는다.

## 생각해 볼 것

- 받는 컨트랙트가 콜백 안에서 그 물건을 바로 다른 사람에게 보내면 어떤 일이 생기는가? 허용해도 되는가?
- `safeTransferFrom` 만 있고 `transferFrom` 이 없으면 더 안전한가? 무엇을 못 하게 되는가?

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/SafeNft.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit09-nft-multi-token/exercises ~/my-unit09      # 단원마다 처음 한 번만
./grade-units.sh 09 ~/my-unit09 -p 01-safe-nft
```
