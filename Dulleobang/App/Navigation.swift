import SwiftUI

/// 탭 안에서 push 되는 화면들. 각 탭의 NavigationStack 이 같은 목적지 표를 쓴다 (RouteView).
enum AppRoute: Hashable {
    case listing(String)                // 매물 상세
    case search(ListingQuery)           // 검색 결과
    case chat(String)                   // 채팅방
    case favorites                      // 관심 매물
    case furniture                      // 내 가구
    case compare([String])              // 가구로 매물 비교 (미리 고른 매물 ID)
    case agentVerify                    // 중개인 인증 신청
    case agentInfo                      // 중개사 인증 정보
    case myListings                     // 내가 올린 매물
    case register                       // 매물 등록하기
    case settings                       // 설정 (서버 주소 · 오프라인 촬영 등)
    case notifications                  // 알림
}

/// 하위 화면에서 탭의 경로를 바꾸는 동작 (`@Environment(\.navigate)`)
struct NavigateAction {
    enum Op { case push(AppRoute), replaceTop(AppRoute), pop, popToRoot }
    let perform: (Op) -> Void

    func callAsFunction(_ route: AppRoute) { perform(.push(route)) }
    func replaceTop(_ route: AppRoute) { perform(.replaceTop(route)) }
    func pop() { perform(.pop) }
    func popToRoot() { perform(.popToRoot) }
}

private struct NavigateKey: EnvironmentKey {
    static let defaultValue = NavigateAction(perform: { _ in })
}

extension EnvironmentValues {
    var navigate: NavigateAction {
        get { self[NavigateKey.self] }
        set { self[NavigateKey.self] = newValue }
    }
}
