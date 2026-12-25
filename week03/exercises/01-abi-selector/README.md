# 01. 선택자와 ABI 부호화 (기초)

회차: `sol-1` 자료형, ABI, 스토리지 · 읽을 장: 『솔리디티·표준·Web3 읽기』 장 1 (함께 장 3)

## 무엇을 만드나

호출 자료(calldata)를 손으로 만들고 손으로 읽는 컨트랙트 `AbiBasics` 를 완성한다.
장 1 의 세 가지를 코드로 확인한다. 선택자는 정규화된 함수 서명을 Keccak-256 으로 해시한 앞 4바이트다. 표준 ABI 는 머리부에 정적 값과 오프셋을, 꼬리부에 동적 자료를 둔다. 압축 부호화(`abi.encodePacked`)는 동적 자료의 경계를 지운다.

수정할 파일은 `src/AbiBasics.sol` 하나다. `TODO` 가 붙은 함수 일곱 개를 채운다. 함수 이름, 인자, 반환 타입, 오류 선언은 고치지 않는다.
모든 함수가 `pure` 다.

## 용어

- **호출 자료** `data`: 선택자 4바이트 + 인자 영역.
- **인자 영역** `args = data[4:]`: 선택자를 뺀 나머지. **오프셋은 여기서부터 센다.**
- **단어**: 인자 영역을 32바이트씩 자른 한 칸. `wordAt(data, i)` 는 `args[32*i : 32*i + 32]` 를 부호 없는 정수로 읽은 값이다.

책 장 1 의 예 `F(uint256,string,string)` 에 `7, "ab", "c"` 를 넣으면 인자 영역은 다음과 같다. 테스트 `test_WordAt_BookExample` 가 이 표를 그대로 확인한다.

| 단어 | 바이트 | 내용 |
|---|---|---|
| 0 | 0~31 | 정수 7 |
| 1 | 32~63 | 첫 문자열의 오프셋 96 |
| 2 | 64~95 | 둘째 문자열의 오프셋 160 |
| 3 | 96~127 | 첫 문자열의 길이 2 |
| 4 | 128~159 | `"ab"` 와 0 패딩 |
| 5 | 160~191 | 둘째 문자열의 길이 1 |
| 6 | 192~223 | `"c"` 와 0 패딩 |

## 함수별 조건

| 함수 | 사전조건 (호출하는 쪽이 지킬 것) | 사후조건 (함수가 보장할 것) |
|---|---|---|
| `selectorOf(signature)` | `signature` 가 정규화된 서명(매개변수 이름·공백 없이, `uint` 대신 `uint256`) | `bytes4(keccak256(bytes(signature)))`. 정규형이 아닌 문자열을 넣으면 그 문자열의 해시가 나올 뿐 바로잡아 주지 않는다 |
| `encodeTransfer(to, amount)` | 없음 | ERC-20 `transfer(address,uint256)` 의 호출 자료 68바이트. `abi.encodeCall(IERC20.transfer, (to, amount))` 와 바이트까지 같다 |
| `selectorFromCalldata(data)` | `data.length >= 4`. 어기면 `ShortCalldata(data.length)` | `data` 의 앞 4바이트 |
| `wordAt(data, index)` | `data.length >= 4` (`ShortCalldata`). `index < args.length / 32`. 어기면 `WordOutOfBounds(index, args.length)` | `args` 의 `index` 번째 단어 |
| `stringArgAt(data, index)` | `wordAt` 과 같은 조건. 그리고 읽은 오프셋 `off` 에서 길이 칸 32바이트와 내용이 모두 `args` 안에 있다. 어기면 `StringOutOfBounds(off, args.length)` | `args[off]` 에서 읽은 길이 `L` 만큼, `args[off + 32 : off + 32 + L]` 를 문자열로 돌려준다 |
| `packedId(a, b)` | 없음 | `keccak256(abi.encodePacked(a, b))` |
| `safeId(a, b)` | 없음 | `keccak256(abi.encode(a, b))` |

범위 검사는 **더하기 전에** 한다. `off + 32 + L` 을 먼저 계산하면 길이 칸에 아주 큰 값이 들어 있을 때 넘쳐서 `StringOutOfBounds` 대신 산술 오류(Panic)로 멈춘다. 테스트 `test_StringArgAt_RevertsOnHugeLength` 가 이 경우를 본다.
패딩 바이트가 0 인지는 검사하지 않아도 된다.

도움말: `bytes calldata` 는 `data[4:]`, `args[a:b]` 처럼 잘라 쓸 수 있고, 32바이트 조각은 `bytes32(args[a:a + 32])` 로 바꿀 수 있다.

## 흔한 실수

- Keccak-256 대신 다른 해시 함수(sha256 등)를 쓴다.
- 서명에 `uint`, 공백, 매개변수 이름을 넣는다. 소스 코드에서는 같은 뜻이어도 선택자는 달라진다.
- 오프셋을 호출 자료 맨 앞(선택자 포함)에서 센다.
- 4바이트보다 짧은 호출 자료를 `bytes4(data)` 로 바꾼다. 모자란 자리가 0 으로 채워져 "선택자 0x00000000" 처럼 보인다.
- 여러 문자열로 식별자를 만들 때 `abi.encodePacked` 를 쓴다. `("ab", "c")` 와 `("a", "bc")` 가 같은 식별자를 받는다.

## 생각해 볼 것

- 선택자가 같다는 사실로 서명이 같다고 말할 수 있을까? 4바이트로 나올 수 있는 값은 2^32 가지다.
- 첫 문자열이 길어질 때 정수 7 의 자리는 왜 그대로인가? 둘째 문자열의 오프셋은 언제 바뀌고 언제 그대로인가? (테스트 `test_StringArgAt_LongFirstStringMovesOnlySecondOffset`, `test_StringArgAt_PaddingRoomKeepsOffset`)
- `uint256` 1 과 `bool` 참은 같은 32바이트가 된다. 받는 쪽은 어떻게 둘을 구별할까? 호출 자료 안에 자료형 정보가 들어 있는가?

## 책 밖 보충

- `transfer`, `approve`, `balanceOf` 의 실제 선택자 값(예: `0xa9059cbb`). 책은 계산 방법만 설명한다. 테스트는 컴파일러가 계산한 `.selector` 와 비교해서 확인한다.
- `abi.encodeCall`, calldata 자르기(`data[a:b]`) 같은 Solidity 문법. Solidity 공식 문서 기준이다.
- 짧은 호출 자료와 깨진 오프셋을 거부하는 규칙(`ShortCalldata`, `WordOutOfBounds`, `StringOutOfBounds`)은 이 문제의 명세로 정했다. 책은 정상 부호화의 배치를 설명하고, 잘못된 입력을 어떻게 거부할지는 다루지 않는다.

## 제출과 채점

저장소 맨 위에서:

```bash
./grade.sh 3 ~/my-week03 -p 01-abi-selector
```

처음에는 `cp -R week03/exercises ~/my-week03` 로 복사해서 시작한다.
