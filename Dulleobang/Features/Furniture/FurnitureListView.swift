import SwiftUI

struct FurnitureRow: View {
    let furniture: Furniture
    var body: some View {
        HStack(spacing: 12) {
            RemoteImage(uri: furniture.thumbnailUri, placeholderIcon: FurnitureRegisterView.icon(furniture.category))
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
                Text(furniture.label).font(.headline)
                if let d = furniture.dimensions {
                    Text("가로 \(Int(d.width * 100)) · 깊이 \(Int(d.depth * 100)) · 높이 \(Int(d.height * 100)) cm")
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if !furniture.isReady {
                Label(furniture.status == "FAILED" ? "실패" : "3D 생성 중", systemImage: furniture.status == "FAILED" ? "exclamationmark.triangle" : "hourglass")
                    .font(.caption).foregroundStyle(furniture.status == "FAILED" ? .red : .orange)
            }
        }
    }
}

struct FurnitureRegisterView {
    static let categories: [(key: String, label: String, icon: String)] = [
        ("bed", "침대", "bed.double"), ("desk", "책상", "table.furniture"), ("sofa", "소파", "sofa"),
        ("closet", "옷장", "cabinet"), ("storage", "수납장", "archivebox"), ("chair", "의자", "chair"), ("other", "기타", "shippingbox"),
    ]
    static func icon(_ key: String?) -> String { categories.first { $0.key == key }?.icon ?? "shippingbox" }

}
