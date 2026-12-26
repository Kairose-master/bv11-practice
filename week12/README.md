# 12주차 실습 — 보충 문제

로드맵 12주차는 회고 주간이고 배정된 회차가 없다. 여기에는 앞 주차에 코드 문제가 없던 회차의 보충 문제를 모았다. 필수 과제가 아니다. 해당 회차를 공부할 때 하나씩 골라 풀어도 되고, 회고 주간에 빈 곳을 메우는 데 써도 된다.

| 회차 | 제목 | 보충 문제 | 먼저 풀면 좋은 문제 |
|---|---|---|---|
| `base-5` | 스마트 컨트랙트와 토큰, 그리고 위험 | [01-market-ledger](exercises/01-market-ledger/README.md) (입문) | 없음 |
| `sol-4` | ERC-20·721·1155와 인터페이스 | [02-allowance-shop](exercises/02-allowance-shop/README.md) (기초) | 12주차 01 |
| `defi-1` | 디파이를 읽는 눈: 승인과 오라클 | [03-twap-price](exercises/03-twap-price/README.md) (표준), 승인은 02 | 없음 |
| `defi-2` | 스테이블코인의 세 갈래 | [04-stable-vault](exercises/04-stable-vault/README.md) (표준) | 없음. 9주차 `01-health-factor` 와 비교 |
| `arch-2` | 나누고 잇는 설계: 책임·의존·계약·경계 | [05-ship-date-boundary](exercises/05-ship-date-boundary/README.md) (표준) | 2주차 문서 산출물 |
| `sol-6` | 트라이·롤업·계정 추상화 | [06-mini-entrypoint](exercises/06-mini-entrypoint/README.md) (심화) | 5주차 `02-typed-sig` |
| `core-5`, `core-1` | 블록 생성과 합의 경계, 노드 한 대의 큰 그림 | [07-mini-chain](exercises/07-mini-chain/README.md) (심화) | 5주차 `04-mini-txpool`, 8주차 읽기 활동 |

## 시작하기와 제출

저장소 맨 위에서 처음 한 번만 실습 폴더를 복사한다.

```bash
cp -R week12/exercises ~/my-week12
./grade.sh 12 ~/my-week12
./grade.sh 12 ~/my-week12 -p 01-market-ledger
```

처음에는 모든 테스트가 실패한다. `~/my-week12/<문제>/src/*.sol` 의 `TODO` 를 채운다. 테스트 파일(`week12/tests/`)은 읽어도 된다. 테스트를 고쳐서 통과시키는 것은 채점이 아니다. 실습은 로컬 Foundry 에서만 하고 실제 키나 테스트넷은 쓰지 않는다.

한 문제만 골라 풀었다면 마지막 명령처럼 `-p` 를 붙인다. 붙이지 않으면 손대지 않은 문제가 실패로 나온다.

## 이어서 볼 것

- 03 의 `safePrice` 를 04 의 가격으로 쓴다고 생각해 보자. 가격을 못 받는 동안 `mint`, `withdraw`, `liquidate` 가운데 무엇을 열어 두고 무엇을 닫을지 정하고, 이유를 ADR 한 장으로 적는다.
- 05 의 경계 그림을 팀 과제에 옮겨 본다. 바깥 서비스의 상태 코드가 우리 코드 몇 곳에 나오는지 `rg` 로 세어 보면 출발점이 된다.
- 07 에서 만든 `newPayload` 와 `forkchoiceUpdated` 를 8주차 Engine API 순서 표의 단계와 짝지어 본다.
