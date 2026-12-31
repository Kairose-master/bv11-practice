# 02. 누적 가격 오라클 (표준)

단원: [10. 유동성, 슬리피지, 오라클: 가격은 어디서 오나](../../README.md)

## 무엇을 만드나

12주차 `03-twap-price` 는 기록을 배열로 쌓았다. 여기서는 풀이 누적값 하나만 갖고, 읽는 컨트랙트가 두 시점의 차이로 평균을 낸다. 기록이 늘어도 저장 공간이 늘지 않는다.

- `CumulativePool`: 더미가 바뀔 때마다 지난 시간만큼 가격을 누적한다.
- `TwapReader`: 일정 간격마다 누적값을 찍어 평균 가격을 갱신한다.

## 공식

```text
가격        = 더미1 × 1e18 / 더미0
지금 누적값 = 저장된 누적값 + 지금 가격 × (지금 시각 - 마지막 갱신 시각)
평균 가격   = (지금 누적값 - 지난번 찍은 누적값) / (지난번부터 지난 초)
```

## 함수별 조건

| 함수 | 사전조건 (어기면) | 사후조건 |
|---|---|---|
| `CumulativePool.currentCumulative()` | 없음 | 위의 지금 누적값. 더미가 한참 바뀌지 않았어도 지금까지의 시간이 들어간다 |
| `CumulativePool.sync(r0, r1)` | 둘 다 0 이 아님 (`ZeroReserve()`) | 바뀌기 **전** 가격으로 지난 시간을 누적한 뒤 더미와 시각을 새 값으로 바꾼다 |
| `TwapReader.update()` | 지난번부터 `period` 초 이상 (`TooEarly()`) | `average`, `lastCumulative`, `lastTime` 을 갱신한다 |
| `TwapReader.quote(amount0)` | ① 한 번이라도 갱신됨 (`NotReady()`). ② 마지막 갱신부터 `maxAge` 초 이하 (`Stale()`) | `amount0 × average / 1e18` |

`TwapReader` 의 생성자는 배포한 순간의 누적값과 시각을 찍어 둔다. 완성되어 있다.

예시: 가격 100 으로 90초, 200 으로 10초가 지난 뒤 `update` 하면 평균은 110 이다.

## 흔한 실수

- `sync` 에서 더미를 먼저 바꾸고 누적한다. 지난 시간 전체에 새 가격이 곱해진다.
- `currentCumulative` 가 저장된 값만 돌려준다. 마지막 거래 뒤의 시간이 빠진다.
- 평균을 `period` 로 나눈다. 실제로 지난 시간이 더 길면 값이 부풀려진다.

## 생각해 볼 것

- `period` 를 10분과 24시간으로 두었을 때 각각 어떤 서비스에 맞는가?
- 토큰 0 의 가격 평균을 뒤집으면 토큰 1 의 가격 평균과 같은가? 100 과 400 이 절반씩일 때 계산해 보자.

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/CumulativePool.sol`, `src/TwapReader.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit10-amm-oracle/exercises ~/my-unit10      # 단원마다 처음 한 번만
./grade-units.sh 10 ~/my-unit10 -p 02-cumulative-oracle
```
