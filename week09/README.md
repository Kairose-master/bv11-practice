# 9주차 실습 — 청산, 브리지, 블롭 수수료

로드맵 9주차: 스터디 1회와 개발 1회, 회차 `core-6`, `arch-8`, `defi-4`.

| 회차 | 제목 | 이번 주 실습 |
|---|---|---|
| `defi-4` | 렌딩, 청산, 스테이킹 | [01-health-factor](exercises/01-health-factor/README.md) (표준) |
| `arch-8` | [심화] 분산·합의와 크로스체인 브리지 설계 | [02-bridge-lock-mint](exercises/02-bridge-lock-mint/README.md) (심화) |
| `core-6` | P2P 전파와 EIP-4844 구현 따라가기 | [03-blob-fee](exercises/03-blob-fee/README.md) (심화) |

권장 순서는 01 → 03 → 02 다. 01 과 03 은 정수 계산과 경계값이 중심이다. 02 는 컨트랙트가 세 개라 시간이 더 든다. 시작하기 전에 메시지 하나가 거치는 상태(잠김, 발행, 환불)를 그림으로 그려 본다.

## 시작하기와 제출

저장소 맨 위에서 처음 한 번만 실습 폴더를 복사한다.

```bash
cp -R week09/exercises ~/my-week09
./grade.sh 9 ~/my-week09
./grade.sh 9 ~/my-week09 -p 01-health-factor
```

처음에는 모든 테스트가 실패한다. `~/my-week09/<문제>/src/*.sol` 의 `TODO` 를 채운다. 테스트 파일(`week09/tests/`)은 읽어도 된다. 실습은 로컬 Foundry 에서만 하고, 실제 키나 테스트넷은 쓰지 않는다.

제출물은 문제별 폴더 이름과 `src/` 구조를 유지한 작업 폴더다.

## 인수인계 초고

로드맵은 이번 주에 인수인계 초고도 쓰도록 한다. 이번 주에는 따로 양식을 두지 않는다. 팀 과제에서 아직 해결하지 못한 일을 한 줄씩 모아 두면, 10주차의 ADR·권한 목록·런북 양식에 옮겨 적을 수 있다.
