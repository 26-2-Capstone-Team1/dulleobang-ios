import SwiftUI

/// 로그인 화면(⚙︎)과 마이페이지(⚙︎) 양쪽에서 연다.
struct SettingsView: View {
    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @AppStorage("useRoomPlan") private var useRoomPlan = true
    @AppStorage("lockFocus") private var lockFocus = true
    @AppStorage("autoTorch") private var autoTorch = true
    @AppStorage(WalkOptions.schemeKey) private var walkScheme = "A"
    @State private var cacheMB = AssetCache.sizeMB
    @State private var captureCount = 0

    var body: some View {
        Form {
            Section {
                Toggle("RoomPlan 으로 벽, 문, 창 함께 스캔", isOn: $useRoomPlan)
                    .disabled(!RoomPlanController.isSupported)
                Toggle("촬영 중 초점 고정 (끄면 계속 자동 초점)", isOn: $lockFocus)
                Toggle("어두우면 손전등 자동으로 켜기", isOn: $autoTorch)
            } header: {
                Text("촬영")
            } footer: {
                Text(RoomPlanController.isSupported
                     ? "LiDAR 기기입니다. 깊이(depth)와 RoomPlan 구조가 함께 저장됩니다."
                     : "LiDAR 가 없는 기기입니다. 사진 + 카메라 포즈만 저장됩니다.")
            }

            Section {
                Picker("1인칭 조작", selection: $walkScheme) {
                    Text("기본 (드래그로 둘러보기, 두 손가락으로 걷기)").tag("A")
                    Text("조이스틱 (왼쪽 엄지로 걷기, 오른쪽으로 둘러보기)").tag("B")
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("3D 둘러보기 (1인칭 조작)")
            } footer: {
                Text("두 방식 모두 바닥을 탭하면 그 자리까지 걸어가고, 핀치로 화각을 바꾸고, 두 번 탭하면 평면으로 바뀝니다. 눈높이는 1인칭 화면 오른쪽 바로 바꿉니다.")
            }

            Section("저장 공간") {
                LabeledContent("3D 캐시", value: String(format: "%.0f MB", cacheMB))
                Button("3D 캐시 비우기", role: .destructive) {
                    AssetCache.clear()
                    cacheMB = AssetCache.sizeMB
                }
                LabeledContent("기기에 남은 촬영본", value: "\(captureCount)개")
                Button("촬영본 모두 삭제", role: .destructive) {
                    try? FileManager.default.removeItem(at: CaptureRecorder.root)
                    captureCount = 0
                }
            }

            Section("정보") {
                LabeledContent("앱 버전", value: AppConfig.shared.appVersion)
                LabeledContent("기기", value: CaptureRecorder.deviceModel)
                LabeledContent("3D 뷰어 라이브러리",
                               value: ViewerAssetHandler.importMap().contains("./vendor") ? "앱 내장" : "CDN (인터넷 필요)")
            }
        }
        .navigationTitle("설정")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if !session.isLoggedIn {
                ToolbarItem(placement: .confirmationAction) { Button("완료") { dismiss() } }
            }
        }
        .onAppear {
            cacheMB = AssetCache.sizeMB
            captureCount = (try? FileManager.default.contentsOfDirectory(atPath: CaptureRecorder.root.path).count) ?? 0
        }
    }
}
