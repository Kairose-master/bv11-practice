# 04. 하나로 묶어 끝까지 돌리기 (심화)

단원: [17. 캡스톤: 에이전트가 정책 안에서 굴리는 금고](../../README.md)

## 무엇을 만드나

01, 02, 03 에서 만든 `CapVault.sol`, `PolicyGuard.sol`, `AgentDesk.sol` 을 이 문제의 `src/` 에 복사한다. 시작 코드에 있는 세 파일은 빈 틀이므로 덮어쓰면 된다. 그리고 `Launch.sol` 을 채운다.

```bash
cd ~/my-unit17
cp 01-cap-vault/src/CapVault.sol 02-policy-guard/src/PolicyGuard.sol 03-agent-desk/src/AgentDesk.sol 04-full-run/src/
```

`Launch` 는 배포를 한 번에 끝낸다. 부품을 따로 배포하고 나중에 연결하면 그 사이에 남이 끼어들거나 연결을 잊을 수 있다.

## 조건

| 대상 | 조건 |
|---|---|
| 생성자 | `PolicyGuard`, `CapVault`, `AgentDesk` 를 만들고 금고와 정책에 창구를 연결한다. 주인과 지킴이가 같거나 하나라도 0 이면 `BadRoles()` |
| `openPrincipal()` | 열려 있는 모든 포지션의 원금을 더한 값 |
| `healthy()` | 아래 네 문장이 모두 참이면 참 |

1. 금고의 `deployed` 가 `openPrincipal()` 과 같다.
2. 금고의 토큰 잔액이 `idle` 이상이다.
3. 창구의 토큰 잔액이 0 이다.
4. 금고와 정책이 모두 이 창구를 가리킨다.

`healthy()` 는 점검용 조회 함수다. 포지션을 모두 훑어도 된다. 상태를 바꾸는 함수에서 부르면 안 된다.

## 테스트가 보는 것

- 예치, 위임, 운용, 이익과 손실, 출금까지 이어지는 흐름
- 속은 에이전트가 할 수 있는 최대한을 했을 때 남는 돈
- 무작위 순서로 예치, 출금, 열기, 닫기, 멈춤을 되풀이한 뒤의 불변식

## 흔한 실수

- 창구를 한쪽에만 연결한다.
- 점검 함수가 언제나 참을 돌려준다. 점검은 틀렸을 때 거짓을 말해야 쓸모가 있다.

## 생각해 볼 것

- 3번 문장은 남이 창구에 토큰 1 을 보내면 거짓이 된다. 이 점검을 운영 알림에 쓴다면 어떻게 고치겠는가?
- M1 에 적은 불변식 가운데 이 테스트에 없는 것을 하나 골라 직접 테스트로 써 보자.

## 제출과 채점

`grade-units.sh` 가 있는 폴더에서 실행한다. 고칠 파일은 `src/AgentDesk.sol`, `src/PolicyGuard.sol`, `src/CapVault.sol`, `src/Launch.sol` 이고, `TODO` 표시가 있는 곳만 채우면 된다. 이미 있는 이름, 인자, 반환 타입, 오류, 이벤트는 바꾸지 않는다. 내부 함수와 상태 변수는 더해도 된다.

```bash
cp -R units/unit17-capstone-agent-vault/exercises ~/my-unit17      # 단원마다 처음 한 번만
./grade-units.sh 17 ~/my-unit17 -p 04-full-run
```
