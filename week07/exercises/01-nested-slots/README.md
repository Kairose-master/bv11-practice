# 01. 중첩 매핑·구조체·배열 슬롯 (표준)

회차: `core-4` 상태와 트라이: SSTORE가 디스크에 닿기까지 · 읽을 장: 『솔리디티·표준·Web3 읽기』 장 2 "슬롯에 새겨진 상태: 스토리지 레이아웃과 패킹", 장 25 "길을 해싱하는 나무: 머클-패트리시아 트라이"

## 무엇을 만드나

3주차 `02-storage-slots` 의 다음 단계다. 그때는 매핑 하나, 배열 하나의 위치를 계산했다. 이번에는 매핑 안에 매핑, 매핑 안에 구조체, 구조체의 배열, 매핑 안에 배열처럼 겹쳐 있는 자료의 위치를 계산하는 컨트랙트 `NestedSlots` 를 완성한다.

`NestedSlots` 자신은 상태 변수가 없다. 위치를 계산만 하고, 테스트가 실제 컨트랙트(`Book`)에 값을 쓴 뒤 `vm.load` 로 그 슬롯을 읽어 계산과 맞는지 대조한다.

수정할 파일은 `src/NestedSlots.sol` 하나다. `TODO` 가 붙은 함수 여덟 개를 채운다. 함수 이름, 인자, 반환 타입, 오류 선언은 고치지 않는다. 모든 함수가 `pure` 다.

## 배경

회차 페이지는 `SSTORE` 가 결국 `StateDB.SetState` 를 부르고, 컨트랙트의 변수 값은 그 계정의 스토리지 트라이에 들어간다고 설명한다. `SetState` 가 받는 것은 32바이트 키(슬롯)와 32바이트 값뿐이다. 매핑이나 구조체 같은 구분은 EVM 에 없다. `allowance[a][b]` 를 어느 슬롯에 둘지는 컴파일러가 정하고, 노드는 그 슬롯 번호를 받아 쓴다. 이번 문제는 컴파일러가 정하는 그 번호를 손으로 계산한다.

3주차에서 쓴 규칙 둘을 그대로 쓴다. `p` 는 변수가 선언된 기준 슬롯, `h(k)` 는 키를 32바이트로 채운 값이다.

- 매핑 `m[k]` 의 값: `keccak256(h(k) ‖ p)`
- 동적 배열의 원소 영역 시작: `keccak256(p)`. 기준 슬롯 `p` 에는 길이가 들어간다.

겹친 자료는 이 규칙을 안에서 밖으로 다시 적용한다. "바깥에서 구한 위치"가 안쪽 자료의 기준 슬롯이 된다.

| 자료 | 위치 |
|---|---|
| `mapping(K1 => mapping(K2 => V)) m` 의 `m[a][b]` | 먼저 `q = keccak256(h(a) ‖ p)`, 이어서 `keccak256(h(b) ‖ q)` |
| `mapping(K => S) m` 의 `m[k]` (S 는 구조체) | 구조체가 `keccak256(h(k) ‖ p)` 에서 시작한다. 필드는 그 슬롯부터 상태 변수와 같은 규칙으로 놓인다 |
| `S[] a` 의 `a[i]` | 구조체가 `keccak256(p) + i × (S 가 쓰는 슬롯 수)` 에서 시작한다 |
| `mapping(K => T[]) m` 의 `m[k]` | `q = keccak256(h(k) ‖ p)` 에 길이, 원소는 `keccak256(q) + i` |

구조체 안의 배치는 상태 변수와 같다. 선언 순서대로 채우고, 남은 자리가 다음 필드보다 작으면 다음 슬롯으로 넘어가고, 한 슬롯 안에서는 먼저 선언된 필드가 하위 바이트부터 자리를 잡는다. 구조체는 언제나 새 슬롯에서 시작한다.

이 문제에서 쓰는 구조체는 하나다. 필드 번호는 선언 순서(0부터)다.

```solidity
struct Position {
    uint128 amount;   // 0번, 16바이트
    uint64 since;     // 1번, 8바이트
    bool active;      // 2번, 1바이트
    address owner;    // 3번, 20바이트
    uint256 debt;     // 4번, 32바이트
}
```

테스트의 `Book` 은 상태 변수를 다음 순서로 선언한다. 기준 슬롯은 테스트가 인자로 넘긴다.

```solidity
uint256 count;                                           // 슬롯 0
mapping(address => mapping(address => uint256)) allowance; // 슬롯 1
mapping(uint256 => mapping(address => uint256)) balances;  // 슬롯 2
mapping(address => Position) positions;                  // 슬롯 3
Position[] list;                                         // 슬롯 4
mapping(uint256 => uint256[]) history;                   // 슬롯 5
```

## 함수별 조건

| 함수 | 사전조건 | 사후조건 |
|---|---|---|
| `nestedSlot(outer, inner, baseSlot)` | 없음 | 주소 키 두 개짜리 중첩 매핑에서 `m[outer][inner]` 의 슬롯. `keccak256(h(inner) ‖ keccak256(h(outer) ‖ baseSlot))` |
| `nestedSlotById(id, account, baseSlot)` | 없음 | 바깥 키가 `uint256`, 안쪽 키가 `address` 인 중첩 매핑에서 `m[id][account]` 의 슬롯. 계산 방식은 위와 같다 |
| `positionField(fieldIndex)` | `fieldIndex <= 4`. 어기면 `BadField(fieldIndex)` | `Position` 의 그 필드가 구조체 첫 슬롯에서 몇 번째 슬롯에 있는지(`slotOffset`), 슬롯 안에서 시작하는 바이트(`byteOffset`, 하위 바이트가 0), 크기(`sizeBytes`) |
| `mappingStructField(key, baseSlot, fieldIndex)` | `positionField` 와 같다 | `mapping(address => Position)` 에서 `m[key]` 의 그 필드가 놓인 슬롯, 슬롯 안 바이트 위치, 크기. 슬롯 = 구조체 시작 슬롯 + `slotOffset` |
| `structArrayField(baseSlot, index, fieldIndex)` | `positionField` 와 같다 | `Position[]` 에서 `index` 번째 원소의 그 필드가 놓인 슬롯, 슬롯 안 바이트 위치, 크기 |
| `mappingArrayLengthSlot(key, baseSlot)` | 없음 | `mapping(uint256 => uint256[])` 에서 `m[key]` 의 길이가 놓인 슬롯 |
| `mappingArrayElementSlot(key, baseSlot, index)` | 없음 | 같은 매핑에서 `m[key][index]` 가 놓인 슬롯 |
| `extract(word, byteOffset, sizeBytes)` | `sizeBytes` 는 1 이상이고 `byteOffset + sizeBytes <= 32`. 어기면 `BadRange(byteOffset, sizeBytes)` | 슬롯 값 `word` 에서 `byteOffset` 바이트부터 `sizeBytes` 바이트를 정수로 꺼낸 값. 하위 바이트가 0번이다. `extract(word, 0, 32)` 는 `word` 전체다 |

테스트는 `mappingStructField` 나 `structArrayField` 가 돌려준 슬롯을 `vm.load` 로 읽고, 그 값을 `extract` 에 넣어 필드 값을 꺼낸 다음 `Book` 에 쓴 값과 비교한다. `bool` 은 참이면 1, 거짓이면 0 이다.

## 흔한 실수

- 중첩 매핑에서 키 순서를 거꾸로 적용한다. `m[a][b]` 는 `a` 를 먼저 해시하고 그 결과를 기준 슬롯으로 삼아 `b` 를 해시한다. 두 키가 같은 값이면 결과가 같아서, 키 둘을 같은 주소로 두고 확인하면 드러나지 않는다.
- 키 둘과 기준 슬롯을 한꺼번에 이어 붙여 해시를 한 번만 한다. 매핑이 두 겹이면 해시도 두 번이다.
- 구조체 필드마다 슬롯을 하나씩 준다. `Position` 은 필드가 다섯이지만 슬롯은 셋을 쓴다.
- 구조체 배열에서 `index` 를 그대로 더한다. 원소 하나가 슬롯 여러 개를 쓰므로 `index` 에 구조체의 슬롯 수를 곱해야 한다. 0번 원소만 확인하면 맞게 나온다.
- 매핑 안 배열의 원소가 길이 슬롯 바로 뒤에 이어진다고 본다. 길이 슬롯을 한 번 더 해시한 곳이 원소 영역의 시작이다.
- 슬롯 안 바이트 위치를 왼쪽(상위 바이트)부터 센다. 먼저 선언된 필드는 하위 바이트에 있다.

## 생각해 볼 것

- 회차 페이지는 잎 하나가 바뀌면 루트까지 경로의 해시가 모두 다시 계산된다고 한다. `positions[alice].debt` 하나를 바꾸면 이 컨트랙트의 스토리지 루트와 블록의 상태 루트 가운데 무엇이 바뀌는가? `amount` 와 `since` 를 한 거래에서 함께 바꾸면 `SSTORE` 는 몇 번 일어나는가?
- 스토리지 트라이는 슬롯 번호를 그대로 쓰지 않고 그 Keccak-256 해시를 경로로 쓴다고 했다. 슬롯 0 과 슬롯 1 은 트라이에서 가까이 있는가?
- 업그레이드하면서 `Position` 의 `active` 와 `owner` 사이에 `uint64` 필드를 하나 넣으면 이미 저장된 `positions` 와 `list` 의 값은 어떻게 읽히는가?
- `mapping` 은 왜 키 목록을 스토리지에서 꺼낼 수 없는가? 인덱서가 이벤트를 따로 모으는 이유와 이어서 생각해 본다(8주차).

## 책 밖 보충

- 중첩 매핑, 매핑 안의 구조체와 배열, 구조체 배열의 위치 규칙은 Solidity 공식 문서의 스토리지 배치 설명을 기준으로 적었다. 장 2 는 매핑의 값이 구조체나 배열이면 해시로 구한 위치에서 그 자료형의 배치 규칙을 다시 적용한다고 설명한다.
- `Position` 구조체, `Book` 의 변수 순서, 오류 `BadField`·`BadRange` 는 이 문제의 명세로 정했다.
- `vm.load(주소, 슬롯)` 은 Foundry 의 테스트 전용 기능(cheatcode)이다. 실제 체인에서는 노드의 `eth_getStorageAt` 으로 같은 값을 읽는다.
- 슬롯 계산의 덧셈은 2^256 을 넘으면 0 부터 다시 돈다(Solidity 공식 문서). 테스트는 이 경우를 보지 않는다.

## 제출과 채점

저장소 맨 위에서:

```bash
./grade.sh 7 ~/my-week07 -p 01-nested-slots
```

처음에는 `cp -R week07/exercises ~/my-week07` 로 복사해서 시작한다.
