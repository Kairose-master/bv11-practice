# 01. 해시로 이어 붙인 장부 (입문)

회차: `base-1` 해시로 이어 붙인 장부 · 읽을 장: 『블록체인 기초 읽기』 장 1, 장 2

## 무엇을 만드나

블록 하나에 기록(`data`) 하나를 담고, 각 블록이 직전 블록의 해시를 들고 있는 장부 컨트랙트 `HashLedger` 를 완성한다.
중간 기록을 고치면 그 블록의 해시가 바뀌고, 다음 블록이 기억하는 값과 어긋난다. `verify()` 는 그 어긋난 곳을 찾아낸다.

수정할 파일은 `src/HashLedger.sol` 하나다. `TODO` 가 붙은 함수 다섯 개를 채운다.
구조체, 상태 변수, 이벤트, 오류 선언, 아래쪽의 "실습용 위조 함수"는 고치지 않는다.

## 해시 공식

```
hash = keccak256(abi.encode(prevHash, data))
```

첫 블록의 `prevHash` 는 `bytes32(0)` 이다.

## 함수별 조건

| 함수 | 사전조건 (호출하는 쪽이 지킬 것) | 사후조건 (함수가 보장할 것) |
|---|---|---|
| `computeHash(bytes32 prevHash, string data)` | 없음 | 위 공식의 값을 돌려준다. 상태를 바꾸지 않는다. |
| `append(string data)` | `data` 가 빈 문자열이 아니다. 어기면 `EmptyData()` 로 되돌린다. | 새 블록이 맨 뒤에 붙는다. 새 블록의 `prevHash` 는 호출 전 `head()`, `hash` 는 공식으로 계산한 값이다. 그 `hash` 를 반환하고 `BlockAppended(index, hash, prevHash)` 이벤트를 한 번 남긴다. `index` 는 새 블록의 번호(0부터)다. |
| `head()` | 없음 | 마지막 블록의 `hash`. 블록이 없으면 `bytes32(0)`. |
| `getBlock(uint256 index)` | `index < length()`. 어기면 `IndexOutOfRange(index, length())` 로 되돌린다. | 그 블록의 `(prevHash, data, hash)` 를 돌려준다. |
| `verify()` | 없음 | 아래 "검사 규칙"을 처음 블록부터 적용한다. 전부 맞으면 `(true, 블록 개수)`, 어긋나면 `(false, 처음 어긋난 블록 번호)`. |

불변식: `append` 만 썼다면 `verify()` 는 언제나 `(true, length())` 다.

### 검사 규칙 (`verify`)

블록 `i` 마다 두 가지를 본다.

1. 연결: `blocks[i].prevHash` 가 직전 블록의 `hash` 와 같다. 첫 블록(`i = 0`)은 `bytes32(0)` 과 같아야 한다.
2. 내용: `computeHash(blocks[i].prevHash, blocks[i].data)` 가 저장된 `blocks[i].hash` 와 같다.

둘 중 하나라도 틀린 첫 블록의 번호를 돌려준다.

## 실습용 위조 함수

테스트는 아래 두 함수로 "누군가 기록을 고친 상황"을 만든다. 실제 체인에는 이런 함수가 없다.

- `tamperData(i, newData)`: 데이터만 바꾸고 저장된 hash 는 그대로 둔다. 2번 규칙에 걸린다.
- `tamperAndRehash(i, newData)`: 데이터를 바꾸고 그 블록의 hash 도 다시 계산한다. 블록 `i` 하나만 보면 문제가 없어 보이니, 다음 블록의 1번 규칙에서 걸린다.

생각해 볼 것: 마지막 블록을 `tamperAndRehash` 로 고치면 `verify()` 는 무엇을 돌려줘야 할까? 그 위조를 알아차리려면 장부 밖에 무엇을 따로 적어 두어야 할까? 테스트 `test_Verify_RehashedLastBlockNeedsTrustedHead` 가 이 질문을 다룬다.

## 제출과 채점

저장소 맨 위에서:

```bash
./grade.sh 1                      # exercises/ 의 시작 코드를 그대로 채점
./grade.sh 1 ~/my-week01          # 내 폴더를 채점 (아래 구조)
./grade.sh 1 ~/my-week01 -p 01-hash-ledger   # 이 문제만
```

내 폴더 구조는 `exercises/` 와 같게 맞춘다.

```
my-week01/
  01-hash-ledger/src/HashLedger.sol
  02-signature/src/SignatureCheck.sol
  03-merkle-proof/src/MerkleTree.sol
```

처음에는 `cp -R week01/exercises ~/my-week01` 로 복사해서 시작하면 된다.
실패한 테스트의 이름과 메시지가 어떤 조건을 어겼는지 알려 준다.
