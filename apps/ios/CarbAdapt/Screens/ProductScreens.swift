import SwiftUI

struct ProductListScreen: View {
    @Environment(AppModel.self) private var model
    @State private var list: LoadState<ProductList> = .loading
    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("prod.title")) { NeedSignIn() } }
            else {
                switch list {
                case .ready(let data):
                    Screen(title: model.t("prod.title"), back: true, action: AnyView(Button("+") { model.go(.productNew) })) {
                        Text(model.t("prod.per")).font(Typeface.mono(11))
                        if data.products.isEmpty { Text(model.t("prod.empty")).font(Typeface.body(13)) }
                        ForEach(["DRINK_MIX", "GEL", "SOLID"], id: \.self) { type in
                            let rows = data.products.filter { $0.type == type }.sorted { ($0.favorite ? 1 : 0) > ($1.favorite ? 1 : 0) }
                            if !rows.isEmpty {
                                Text(model.t("prod.\(type)")).font(Typeface.mono(11))
                                Card {
                                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                                        if index > 0 { Hairline() }
                                        TodoLink(title: "\(row.favorite ? "★ " : "")\(row.name)", detail: "\(row.brand ?? "") · \(line(row))") {
                                            model.go(.product(row.id))
                                        }
                                    }
                                }
                            }
                        }
                    }
                case .error(let code): Screen(title: model.t("prod.title")) { ErrorText(code: code) }
                default: Screen(title: model.t("prod.title")) { LoadingText() }
                }
            }
        }
        .task(id: model.token) {
            guard let token = model.token else { return }
            list = await load { try await ApiClient.send("/products", token: token) }
        }
    }

    private func line(_ row: ProductDTO) -> String {
        model.t("prod.line", [
            "carbs": Format.number(row.carbsG, locale: model.locale),
            "sodium": Format.number(row.sodiumMg ?? 0, locale: model.locale),
            "caffeine": Format.number(row.caffeineMg ?? 0, locale: model.locale),
        ])
    }
}

struct ProductDetailScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var product: LoadState<ProductResponse> = .loading
    @State private var workouts: [WorkoutDTO] = []
    @State private var library: [ProductDTO] = []
    @State private var favorite: Bool?
    @State private var warn = false
    @State private var replacement: String?

    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else {
                switch product {
                case .ready(let body): ready(body.product)
                case .error(let code): Screen { ErrorText(code: code) }
                default: Screen { LoadingText() }
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(id)") { await reload() }
    }

    private func ready(_ row: ProductDTO) -> some View {
        let starred = favorite ?? row.favorite
        let affected = workouts.filter { workout in
            JsonParse.carryItems(workout.fuelingPlan?.carryList).contains { $0.productId == id }
        }
        let others = library.filter { $0.id != row.id && $0.type == row.type }
        return Screen(title: row.name, back: true, action: AnyView(Button(starred ? "★" : "☆") { favorite = !starred })) {
            Text("\(row.brand ?? "") · \(model.t("prod.\(row.type)"))").font(Typeface.body(13))
            Text(model.t("prod.label")).font(Typeface.mono(11))
            Card {
                labeled(model.t("prod.serving"), row.servingG.map { "\($0) g" } ?? "—")
                labeled(model.t("prod.carbs"), "\(row.carbsG) g")
                labeled(model.t("prod.sodium"), "\(row.sodiumMg ?? 0) mg")
                labeled(model.t("prod.caffeine"), "\(row.caffeineMg ?? 0) mg")
            }
            ChoiceRow(selected: starred, action: { favorite = !starred }) { Text(model.t("prod.favorite")) }
            ChoiceRow(selected: false, action: { model.go(.productNew) }) { Text(model.t("common.edit")) }
            GhostButton(title: model.t("common.delete")) { warn = true }
            if warn {
                Card {
                    Text(model.t("prod.deleteTitle")).font(Typeface.body(15, weight: .bold))
                    if !affected.isEmpty {
                        Text(model.t("prod.inUse"))
                        ForEach(affected) { workout in Text(workout.name).font(Typeface.body(13)) }
                        Text(model.t("prod.replaceHelp"))
                        ForEach(others) { item in
                            ChoiceRow(selected: replacement == item.id, action: { replacement = item.id }) {
                                Text("\(item.name) · \(model.t("prod.line", ["carbs": Format.number(item.carbsG, locale: model.locale), "sodium": Format.number(item.sodiumMg ?? 0, locale: model.locale), "caffeine": Format.number(item.caffeineMg ?? 0, locale: model.locale)]))")
                            }
                        }
                    } else {
                        Text(model.t("prod.notUsed"))
                    }
                    PreviewNote()
                    PrimaryButton(title: model.t(affected.isEmpty ? "common.delete" : "prod.replace"), disabled: !affected.isEmpty && replacement == nil) {}
                    GhostButton(title: model.t("common.cancel")) { warn = false }
                }
            }
        }
    }

    private func labeled(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).font(Typeface.mono(14))
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        product = await load { try await ApiClient.send("/products/\(id)", token: token) }
        let today = Format.todayKey(model.zone)
        if let body: WorkoutList = try? await ApiClient.send("/workouts?from=\(today)&to=\(Format.addDays(today, 60))", token: token) {
            workouts = body.workouts
        }
        if let body: ProductList = try? await ApiClient.send("/products", token: token) { library = body.products }
    }
}

struct ProductNewScreen: View {
    @Environment(AppModel.self) private var model
    @State private var phase = "scan"
    @State private var name = ""
    @State private var type = "GEL"
    @State private var carbs = "25"
    @State private var sodium = "40"
    @State private var caffeine = "0"
    @State private var serving = "40"

    var body: some View {
        Screen(
            title: phase == "confirm" ? model.t("prod.right") : phase == "manual" ? model.t("prod.enter") : model.t("prod.scan"),
            kicker: phase == "manual" ? model.t("prod.new") : model.t("prod.scan"),
            back: true
        ) {
            PreviewNote()
            Text(model.t("prod.scanNote")).font(Typeface.body(13))
            if phase == "scan" {
                RoundedRectangle(cornerRadius: 20).stroke(Brand.glucose, lineWidth: 2).frame(height: 180)
                Text(model.t("prod.align")).font(Typeface.body(13)).frame(maxWidth: .infinity)
                PrimaryButton(title: model.t("common.continue")) { phase = "confirm" }
                GhostButton(title: model.t("prod.manual")) { phase = "manual" }
            }
            if phase == "confirm" {
                Text(model.t("prod.detected")).font(Typeface.mono(11))
                Card {
                    labeled(model.t("acct.name"), name.isEmpty ? "—" : name)
                    labeled(model.t("prod.serving"), "\(serving) g")
                    labeled(model.t("prod.carbs"), "\(carbs) g")
                    labeled(model.t("prod.sodium"), "\(sodium) mg")
                    labeled(model.t("prod.caffeine"), "\(caffeine) mg")
                }
                PrimaryButton(title: model.t("common.confirm")) {}
                GhostButton(title: model.t("common.edit")) { phase = "manual" }
            }
            if phase == "manual" {
                Text(model.t("prod.unread"))
                Field(label: model.t("acct.name"), value: $name)
                FlowPills(items: ["DRINK_MIX", "GEL", "SOLID"].map { ($0, model.t("prod.\($0)")) }, selected: type) { type = $0 }
                Field(label: model.t("prod.carbs"), value: $carbs)
                Field(label: model.t("prod.sodium"), value: $sodium)
                Field(label: model.t("prod.caffeine"), value: $caffeine)
                Field(label: model.t("prod.serving"), value: $serving)
                PrimaryButton(title: model.t("common.save")) {}
            }
        }
    }

    private func labeled(_ label: String, _ value: String) -> some View {
        HStack { Text(label); Spacer(); Text(value).font(Typeface.mono(14)) }
    }
}
