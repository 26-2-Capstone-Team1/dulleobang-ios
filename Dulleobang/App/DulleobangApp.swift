import SwiftUI
import UIKit
import UserNotifications

@main
struct DulleobangApp: App {
    @StateObject private var session = Session.shared
    @State private var launching = true                    // 시작 화면 (LaunchView) 을 덮고 있는지

    init() {
        SocialLogin.configure()                            // 카카오 SDK 초기화 (앱 키는 Info.plist)
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environmentObject(session)
                    .preferredColorScheme(.light)
                    .tint(DB.accent)
                    .task { await session.refresh() }
                    .onOpenURL { url in SocialLogin.handle(url) }   // 카카오톡 · 구글 로그인 뒤 돌아오는 주소
                if launching {                             // 첫 화면은 밑에서 먼저 불러오고, 준비되면 걷는다
                    LaunchView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .task { await finishLaunch() }
            .task { JobNotifier.shared.start() }                // 가구 3D 가 다 만들어지면 알림
        }
    }

    /// 첫 화면(홈의 첫 매물 목록, 로그인 화면)이 준비되면 시작 화면을 걷는다. 깜빡이지 않게 최소 LaunchView.minSeconds,
    /// 서버가 느려도 LaunchView.maxSeconds 뒤에는 걷는다 (그때는 홈이 자기 불러오는 표시를 보인다)
    @MainActor private func finishLaunch() async {
        let start = Date()
        while !LaunchGate.shared.ready, Date().timeIntervalSince(start) < LaunchView.maxSeconds {
            try? await Task.sleep(for: .milliseconds(50))
        }
        let shown = Date().timeIntervalSince(start)
        if shown < LaunchView.minSeconds { try? await Task.sleep(for: .seconds(LaunchView.minSeconds - shown)) }
        withAnimation(.easeOut(duration: 0.35)) { launching = false }
    }
}

/// 가구 3D 가 다 만들어지면 폰 알림을 띄운다 . 앱이 켜져 있거나 잠깐 내려 둔 동안 작업 상태를 5초마다 확인하다가
/// 끝나면(완성 · 실패) 알림을 띄우고 '내 가구' 를 새로고침한다. 앱을 완전히 닫으면 확인이 멈추고, 다시 열면 이어서 확인한다.
/// 서버 푸시(APNs)가 아니라 앱이 직접 띄우는 알림이다
@MainActor
final class JobNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = JobNotifier()

    struct Watch: Codable, Equatable {
        var jobId: String
        var furnitureId: String?          // 촬영으로 만드는 가구 (이름은 끝났을 때 서버에서 읽는다)
        var name: String?                 // 사진으로 만드는 가구 (사용자가 붙인 이름)
        var fromPhoto = false             // 사진으로 만든 것은 진행 화면에서 '내 가구에 저장' 을 눌러야 한다
    }

    private let key = "jobNotifier.watches"
    private var loop: Task<Void, Never>?
    private var bgTask: UIBackgroundTaskIdentifier = .invalid
    private var started = false

    private var watches: [Watch] {
        get { (UserDefaults.standard.data(forKey: key)).flatMap { try? JSONDecoder().decode([Watch].self, from: $0) } ?? [] }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: key) }
    }

    /// 앱을 시작할 때 한 번: 앱이 앞에 있어도 알림이 보이게 하고, 남은 작업이 있으면 이어서 확인한다
    func start() {
        guard !started else { return }
        started = true
        UNUserNotificationCenter.current().delegate = self
        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(didEnterBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        nc.addObserver(self, selector: #selector(willEnterForeground), name: UIApplication.willEnterForegroundNotification, object: nil)
        resume()
    }

    /// 가구 3D 작업을 지켜본다 (촬영 업로드 · 사진으로 만들기 시작 직후). 처음이면 알림 허락을 묻는다
    func watch(jobId: String, furnitureId: String? = nil, name: String? = nil, fromPhoto: Bool = false) {
        watches = watches.filter { $0.jobId != jobId } + [Watch(jobId: jobId, furnitureId: furnitureId, name: name, fromPhoto: fromPhoto)]
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        resume()
    }

    private func resume() {
        guard loop == nil, !watches.isEmpty else { return }
        loop = Task { [weak self] in
            while let self, !self.watches.isEmpty, !Task.isCancelled {
                await self.checkOnce()
                if self.watches.isEmpty { break }
                try? await Task.sleep(for: .seconds(5))
            }
            self?.loop = nil
            self?.endBackground()
        }
    }

    private func checkOnce() async {
        for w in watches {
            guard let job = try? await JobAPI.get(w.jobId), job.isDone || job.isFailed else { continue }
            watches = watches.filter { $0.jobId != w.jobId }
            var name = w.name
            if name == nil, let fid = w.furnitureId { name = (try? await FurnitureAPI.get(fid))?.name }
            post(Self.content(done: job.isDone, name: name, fromPhoto: w.fromPhoto, failure: job.failureMessage))
        }
    }

    /// 알림 문구 (테스트 가능하게 분리)
    nonisolated static func content(done: Bool, name: String?, fromPhoto: Bool, failure: String?) -> (title: String, body: String) {
        let n = name.flatMap { $0.isEmpty ? nil : "‘\($0)’ " } ?? ""
        if done {
            return ("가구 3D 가 완성됐어요",
                    fromPhoto ? "\(n)3D 모델이 준비됐어요. 내 가구에서 열어 저장해 주세요." : "\(n)3D 모델이 내 가구에 준비됐어요. 매물에 놓아 볼 수 있어요.")
        }
        return ("가구 3D 를 만들지 못했어요", "\(n)\(failure ?? "내 가구에서 이유를 확인하고 다시 촬영해 주세요.")")
    }

    private func post(_ c: (title: String, body: String)) {
        let content = UNMutableNotificationContent()
        content.title = c.title
        content.body = c.body
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        NotificationCenter.default.post(name: .furnitureJobFinished, object: nil)      // 열려 있는 '내 가구' 를 새로고침
    }

    /// 앱을 내려 두면 iOS 가 주는 짧은 시간(보통 30초 안팎) 동안만 더 확인한다
    @objc private func didEnterBackground() {
        guard !watches.isEmpty, bgTask == .invalid else { return }
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "furniture-job") {
            MainActor.assumeIsolated { JobNotifier.shared.endBackground() }
        }
    }

    @objc private func willEnterForeground() {
        endBackground()
        resume()
    }

    private func endBackground() {
        guard bgTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(bgTask)
        bgTask = .invalid
    }

    /// 앱이 앞에 있을 때도 배너로 보인다
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}

extension Notification.Name {
    static let furnitureJobFinished = Notification.Name("furnitureJobFinished")
}
