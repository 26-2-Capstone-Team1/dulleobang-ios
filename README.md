# 둘러방 iOS

둘러방은 임차인이 매물의 3D 공간을 살펴보고, 기존 가구를 뺀 입주 예상 공간에 내 가구를 배치해 볼 수 있는 부동산 서비스입니다. 중개사는 매물을 등록하고 iPhone으로 공간을 촬영할 수 있습니다.

## 주요 기능

- 매물 검색·지도·상세 보기, 관심 매물, 중개사 채팅
- ARKit과 RoomPlan을 이용한 공간 촬영, 촬영 보완 안내, 생성 작업 상태 확인
- 3D 점구름 및 방·가구 메시 표시, 치수 확인, 1인칭 탐색
- 기존 가구 구분·제거, 입주 예상 보기, 내가구 배치와 매물 비교
- 웹 링크·상품 카탈로그·사진을 이용한 내가구 등록
- 가구 3D 생성 완료·실패 알림과 매물 사진 추가
- AI 가구 구분 추천과 설치 위치에 맞춘 배치

## iPhone에서 실행

iOS 17 이상을 실행하는 iPhone과 Xcode, XcodeGen이 필요합니다. LiDAR 깊이 데이터와 RoomPlan 공간 구조를 확인하려면 LiDAR가 있는 iPhone을 사용하세요. 운영 서버와 3D 자산을 불러오려면 인터넷에 연결해야 합니다.

```sh
xcodegen generate
open Dulleobang.xcodeproj
```

Xcode에서 `Dulleobang` 스킴을 선택하고 Signing & Capabilities에서 사용할 개발 서명 팀을 선택합니다. 실행 대상에 연결한 iPhone을 선택해 Run을 실행합니다. 이메일 로그인은 앱 등록값 없이 사용할 수 있습니다.

### Google 및 카카오 로그인

`AuthConfig.local.xcconfig`를 프로젝트 루트에 만들고 `AuthConfig.example.xcconfig`의 변수에 등록된 앱 값을 입력합니다. Google URL 스킴에는 iOS 클라이언트의 역순 식별자를, 카카오 URL 스킴에는 `kakao`에 네이티브 앱 키를 붙인 값을 사용합니다. 두 제공자의 앱 등록에 이 빌드의 번들 식별자를 사용하세요.

## 빌드와 테스트

```sh
xcodegen generate
xcodebuild -project Dulleobang.xcodeproj -scheme Dulleobang \
  -configuration Release -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO build
xcrun simctl list devices available
```

Xcode에서 설치된 iOS 시뮬레이터를 실행 대상으로 선택하고 Product → Test를 실행합니다. 단위 테스트는 API 응답 해석, 촬영 선별 및 공간 배치 충돌을 검증합니다. LiDAR 촬영과 로그인 콜백은 iPhone에서 확인합니다.

## 구성

| 경로 | 내용 |
|---|---|
| `Dulleobang/App` | 앱 진입점, 탭과 화면 이동, 사용자 세션, 공통 UI |
| `Dulleobang/Core` | API 클라이언트, 데이터 모델, 공간 형상과 충돌 검사 |
| `Dulleobang/Features` | 매물·채팅·촬영·뷰어·내가구 기능 |
| `Dulleobang/Resources/Viewer` | WebKit에서 실행하는 3D 뷰어와 모바일 메시 디코더 |
| `DulleobangTests` | iOS 단위 테스트 |

화면과 촬영 흐름은 [앱 화면 설계](docs/screen-design.md)에 정리되어 있습니다. 이 저장소의 커밋 이력은 원본 구현을 제출 범위로 정리하고 보고서 일정을 기준으로 재구성했습니다.
