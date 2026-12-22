import SwiftUI
import UIKit

struct Screen<Content: View>: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    var title: String?
    var kicker: String?
    var back: Bool = false
    var action: AnyView?
    var lead: AnyView?
    var subscription: Bool = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if back || action != nil {
                        HStack {
                            if back {
                                Button("‹ \(model.t("common.back"))") { model.pop() }
                                    .foregroundStyle(palette.text)
                            }
                            Spacer()
                            action
                        }
                    }
                    if let lead { lead }
                    if let kicker {
                        Text(kicker.uppercased())
                            .font(Typeface.mono(11))
                            .tracking(1.5)
                            .foregroundStyle(palette.muted)
                    }
                    if let title {
                        Text(title)
                            .font(Typeface.display(32))
                            .tracking(-1)
                            .foregroundStyle(palette.text)
                    }
                    content
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if model.token != nil && !model.hidesTabBar {
                Color.clear.frame(height: 96)
            }
        }
        .background(subscription ? Color.black : palette.bg)
        .foregroundStyle(subscription ? Color.white : palette.text)
    }
}

struct PreviewNote: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    var body: some View {
        Text(model.t("common.preview"))
            .font(Typeface.body(13))
            .foregroundStyle(palette.muted)
    }
}

struct NeedSignIn: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        if model.token == nil {
            NoteCard {
                Text(model.t("auth.login")).font(Typeface.body(15, weight: .bold))
                Text(model.t("common.signInFirst"))
            }
            PrimaryButton(title: model.t("auth.login")) { model.go(.login) }
            GhostButton(title: model.t("on.start")) { model.go(.onboarding("welcome")) }
        }
    }
}

struct ErrorText: View {
    @Environment(\.palette) private var palette
    var code: String
    var body: some View {
        Text(Copy.errorMessage(code))
            .font(Typeface.body(13))
            .foregroundStyle(palette.muted)
    }
}

struct LoadingText: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    var body: some View {
        Text(model.t("common.loading"))
            .font(Typeface.body(13))
            .foregroundStyle(palette.muted)
    }
}

struct Card<Content: View>: View {
    @Environment(\.palette) private var palette
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.card)
            .clipShape(RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous))
    }
}

struct NoteCard<Content: View>: View {
    @Environment(\.palette) private var palette
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 6) { content }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.note)
            .foregroundStyle(palette.noteText)
            .clipShape(RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous))
    }
}

struct PrimaryButton: View {
    var title: String
    var disabled: Bool = false
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.body(16, weight: .bold))
                .foregroundStyle(Brand.night)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Brand.glucose)
                .clipShape(RoundedRectangle(cornerRadius: Brand.buttonRadius, style: .continuous))
        }
        .disabled(disabled)
        .opacity(disabled ? 0.5 : 1)
    }
}

struct GhostButton: View {
    @Environment(\.palette) private var palette
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.body(16, weight: .bold))
                .foregroundStyle(palette.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .overlay(
                    RoundedRectangle(cornerRadius: Brand.buttonRadius, style: .continuous)
                        .stroke(palette.line, lineWidth: 1)
                )
        }
    }
}

struct Pill: View {
    @Environment(\.palette) private var palette
    var title: String
    var selected: Bool
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.body(14, weight: .medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(selected ? Brand.glucose : palette.card)
                .foregroundStyle(selected ? Brand.night : palette.text)
                .clipShape(Capsule())
        }
    }
}

struct ChoiceRow: View {
    @Environment(\.palette) private var palette
    var selected: Bool
    var action: () -> Void
    var content: AnyView

    init(selected: Bool, action: @escaping () -> Void, @ViewBuilder content: () -> some View) {
        self.selected = selected
        self.action = action
        self.content = AnyView(content())
    }

    var body: some View {
        Button(action: action) {
            HStack {
                content
                Spacer()
            }
            .padding(14)
            .background(palette.card)
            .overlay(
                RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous)
                    .stroke(selected ? Brand.glucose : Color.clear, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: Brand.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(palette.text)
    }
}

struct Field: View {
    @Environment(\.palette) private var palette
    var label: String
    @Binding var value: String
    var keyboard: UIKeyboardType = .default
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(Typeface.body(13)).foregroundStyle(palette.muted)
            TextField("", text: $value)
                .keyboardType(keyboard)
                .padding(12)
                .background(palette.card)
                .clipShape(RoundedRectangle(cornerRadius: Brand.controlRadius, style: .continuous))
        }
    }
}

struct TypeChip: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    var type: String?
    var body: some View {
        if let type, ["BASE", "THRESHOLD", "VO2MAX", "ANAEROBIC", "RECOVERY"].contains(type) {
            Text(model.t("type.\(type)"))
                .font(Typeface.body(12, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(chipColor(type))
                .foregroundStyle(Brand.night)
                .clipShape(Capsule())
        } else if type == nil {
            Text(model.t("type.unstructured"))
                .font(Typeface.body(12, weight: .bold))
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .overlay(Capsule().stroke(palette.muted, lineWidth: 1))
                .foregroundStyle(palette.muted)
        } else {
            Text(type ?? "")
        }
    }
}

struct SweatChip: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Text(model.t("type.sweat"))
            .font(Typeface.body(12, weight: .bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .overlay(Capsule().stroke(Brand.ember, lineWidth: 1.5))
            .foregroundStyle(Brand.ember)
    }
}

struct BigStats: View {
    @Environment(\.palette) private var palette
    var items: [(String, String)]
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.0).font(Typeface.mono(22)).foregroundStyle(palette.accent)
                    Text(item.1).font(Typeface.body(12)).foregroundStyle(palette.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct Hairline: View {
    @Environment(\.palette) private var palette
    var body: some View { palette.line.frame(height: 1) }
}

struct TodoLink: View {
    @Environment(\.palette) private var palette
    var title: String
    var detail: String?
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Typeface.body(15, weight: .bold)).foregroundStyle(palette.text)
                    if let detail {
                        Text(detail).font(Typeface.body(13)).foregroundStyle(palette.muted)
                    }
                }
                Spacer()
                Text("›").foregroundStyle(palette.muted)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct CarryLine: View {
    @Environment(\.palette) private var palette
    var name: String
    var detail: String?
    var kind: String
    var color: String?
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Color(hex: paintIcon(name, kind, color)))
                .frame(width: 40, height: 40)
                .background(palette.icon)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(Typeface.body(15, weight: .bold))
                if let detail, !detail.isEmpty {
                    Text(detail).font(Typeface.mono(12)).foregroundStyle(palette.muted)
                }
            }
            Spacer()
        }
    }

    private var symbol: String {
        switch carryIconName(name, kind) {
        case "flask": return "drop.fill"
        case "bladder": return "bag.fill"
        case "gel": return "seal.fill"
        case "solid": return "circle.hexagongrid.fill"
        default: return "waterbottle.fill"
        }
    }
}

struct StepSegments: View {
    var total: Int
    var current: Int
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index < current ? Brand.glucose : index == current ? Brand.ember : Brand.tarmac)
                    .frame(height: 6)
            }
        }
    }
}

struct QuestionDots: View {
    var filled: Int
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { index in
                Capsule()
                    .fill(index < filled ? Brand.glucose : Brand.tarmac)
                    .frame(height: 6)
            }
        }
    }
}

struct LoadGate<T, Content: View>: View {
    var state: LoadState<T>
    @ViewBuilder var content: (T) -> Content
    var body: some View {
        switch state {
        case .idle, .loading:
            LoadingText()
        case .error(let code):
            ErrorText(code: code)
        case .ready(let value):
            content(value)
        }
    }
}

func load<T>(_ work: () async throws -> T) async -> LoadState<T> {
    do { return .ready(try await work()) }
    catch let error as ApiError { return .error(error.code) }
    catch { return .error("internal_error") }
}
