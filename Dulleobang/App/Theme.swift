import SwiftUI

// 흰 배경 · 보라 포인트 · 연회색 입력칸/카드 · 굵은 한글 제목.

extension Color {
    init(rgb r: Double, _ g: Double, _ b: Double) { self.init(red: r / 255, green: g / 255, blue: b / 255) }
}

enum DB {
    static let purple = Color(rgb: 108, 77, 246)
    static let purpleSoft = Color(rgb: 243, 240, 255)
    static let purpleLine = Color(rgb: 221, 214, 255)
    static let ink = Color(rgb: 28, 28, 30)
    static let sub = Color(rgb: 134, 134, 140)
    static let faint = Color(rgb: 178, 178, 184)
    static let field = Color(rgb: 242, 242, 244)
    static let group = Color(rgb: 247, 247, 249)
    static let line = Color(rgb: 232, 232, 236)
    static let danger = Color(rgb: 232, 72, 85)
    static let kakao = Color(rgb: 254, 229, 0)
    static let logo = Color(rgb: 196, 196, 202)
}

// MARK: - 로고 · 검색

/// 2×2 타일 + 앱 이름
struct LogoView: View {
    var size: CGFloat = 22
    var color: Color = DB.logo

    var body: some View {
        HStack(spacing: size * 0.35) {
            VStack(spacing: size * 0.12) {
                HStack(spacing: size * 0.12) { tile; tile }
                HStack(spacing: size * 0.12) { tile; tile }
            }
            Text(AppConfig.shared.brandName)
                .font(.system(size: size, weight: .heavy))
                .foregroundStyle(color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppConfig.shared.brandName)
    }

    private var tile: some View {
        RoundedRectangle(cornerRadius: size * 0.1).fill(color).frame(width: size * 0.44, height: size * 0.44)
    }
}

struct SearchField: View {
    let placeholder: String
    @Binding var text: String
    var cornerRadius: CGFloat = 22
    var onSubmit: () -> Void = {}

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(DB.faint)
            TextField(placeholder, text: $text)
                .submitLabel(.search)
                .onSubmit(onSubmit)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(DB.faint) }
                    .buttonStyle(.plain)
            }
        }
        .font(.subheadline)
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background(DB.field, in: RoundedRectangle(cornerRadius: cornerRadius))
    }
}

// MARK: - 버튼

/// 보라색 큰 버튼 ("채팅하기", "매물 등록하기", "인증 완료하기")
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.bold))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(DB.purple.opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1) : 0.35),
                        in: RoundedRectangle(cornerRadius: 14))
    }
}

/// 연보라 보조 버튼 ("입주 예상 공간", "내 가구 놓아보기")
struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundStyle(DB.purple.opacity(isEnabled ? 1 : 0.4))
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(DB.purpleSoft.opacity(configuration.isPressed ? 0.7 : 1), in: RoundedRectangle(cornerRadius: 12))
    }
}

/// 작은 알약 버튼. filled = 보라("매물 등록"), dark = 3D 뷰어 헤더("초기화", "평면뷰"), 기본 = 회색("전체 선택")
struct PillButtonStyle: ButtonStyle {
    var filled = false
    var dark = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.bold))
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .foregroundStyle(filled || dark ? Color.white : DB.ink)
            .background(background, in: Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
    private var background: Color { filled ? DB.purple : (dark ? Color.white.opacity(0.16) : DB.field) }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var dbPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}
extension ButtonStyle where Self == SecondaryButtonStyle {
    static var dbSecondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}
extension ButtonStyle where Self == PillButtonStyle {
    static func dbPill(filled: Bool = false, dark: Bool = false) -> PillButtonStyle { PillButtonStyle(filled: filled, dark: dark) }
}

// MARK: - 입력 폼

/// 굵은 제목 + (설명) + 내용. 등록/인증 폼의 한 칸
struct FieldBlock<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.title3.weight(.bold)).foregroundStyle(DB.ink)
                if let subtitle { Text(subtitle).font(.caption).foregroundStyle(DB.sub) }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 회색 둥근 입력칸 ("입력하기")
struct DBTextField: View {
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        TextField(placeholder, text: $text)
            .keyboardType(keyboard)
            .textInputAutocapitalization(Self.capitalization(for: keyboard))
            .autocorrectionDisabled(keyboard != .default)
            .font(.body)
            .padding(.horizontal, 16)
            .frame(height: 50)
            .background(DB.field, in: RoundedRectangle(cornerRadius: 12))
    }

    /// 이메일·URL 입력은 첫 글자 대문자 자동 변환을 끈다
    static func capitalization(for keyboard: UIKeyboardType) -> TextInputAutocapitalization {
        switch keyboard {
        case .emailAddress, .URL: return .never
        default: return .sentences
        }
    }
}

/// 검정 선택 표시의 분할 버튼 ("공간 촬영 | 이미지 선택", "m² | 평")
struct SegmentedPills<T: Hashable>: View {
    let options: [(value: T, label: String)]
    @Binding var selection: T
    var height: CGFloat = 40

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options.indices, id: \.self) { i in
                let on = selection == options[i].value
                Button { selection = options[i].value } label: {
                    Text(options[i].label)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: height)
                        .foregroundStyle(on ? Color.white : DB.sub)
                        .background(on ? DB.ink : Color.clear, in: RoundedRectangle(cornerRadius: 10))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(DB.field, in: RoundedRectangle(cornerRadius: 13))
    }
}

/// 선택 칩 (필터 · 방 종류). 선택 = 검정
struct Chip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .frame(height: 36)
                .foregroundStyle(selected ? Color.white : DB.ink)
                .background(selected ? DB.ink : DB.field, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 체크박스 행 (옵션 선택 · 약관 동의)
struct CheckRow: View {
    let label: String
    let checked: Bool
    var bold = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: checked ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(checked ? DB.purple : DB.faint)
                Text(label)
                    .font(bold ? Font.body.weight(.bold) : Font.subheadline)
                    .foregroundStyle(DB.ink)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 카드 · 행

/// 마이페이지의 연회색 둥근 묶음
struct GroupCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) { content }
            .background(DB.group, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct RowDivider: View {
    var body: some View { Rectangle().fill(Color.white).frame(height: 1).padding(.horizontal, 16) }
}

/// "관심 매물 >" 같은 이동 행
struct NavRowLabel: View {
    let title: String
    var value: String? = nil
    var valueColor: Color = DB.ink
    var titleColor: Color = DB.ink
    var showsChevron = true

    var body: some View {
        HStack(spacing: 8) {
            Text(title).foregroundStyle(titleColor)
            Spacer(minLength: 8)
            if let value { Text(value).font(.subheadline.weight(.bold)).foregroundStyle(valueColor) }
            if showsChevron {
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(DB.faint)
            }
        }
        .font(.body.weight(.medium))
        .padding(.horizontal, 20)
        .frame(height: 58)
        .contentShape(Rectangle())
    }
}

/// "월세        500/31" 두 칸 정보 행
struct InfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(DB.ink)
                .frame(width: 112, alignment: .leading)
            Text(value).font(.subheadline.weight(.semibold)).foregroundStyle(DB.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

/// 옵션 표시용 연보라 태그
struct OptionTag: View {
    let label: String
    var body: some View {
        Text(label)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(DB.purple)
            .background(DB.purpleSoft, in: Capsule())
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    var message: String? = nil

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 34)).foregroundStyle(DB.faint)
            Text(title).font(.headline).foregroundStyle(DB.ink)
            if let message {
                Text(message).font(.subheadline).foregroundStyle(DB.sub).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - 이미지 · 매물

/// 서버 이미지 (상대 경로도 AssetURL 로 해석). 주어진 프레임을 채우고 잘라낸다.
