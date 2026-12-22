import SwiftUI

private let gearColors: [(String, String, String)] = [
    ("red", "gear.red", "#E5484D"),
    ("black", "gear.black", "#1B1F27"),
    ("clear", "gear.clear", "#D9DEE7"),
    ("blue", "gear.blue", "#4DA3FF"),
    ("yellow", "gear.yellow", "#FFC845"),
    ("green", "gear.green", "#3DDC97"),
    ("orange", "gear.orange", "#FF6A3D"),
    ("pink", "gear.pink", "#FF8FB1"),
    ("other", "gear.other", "#A3B0C4"),
]

struct GearListScreen: View {
    @Environment(AppModel.self) private var model
    @State private var list: LoadState<ContainerList> = .loading
    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("gear.title")) { NeedSignIn() } }
            else {
                switch list {
                case .ready(let data):
                    Screen(title: model.t("gear.title"), action: AnyView(Button("+") { model.go(.gearNew) })) {
                        if data.containers.isEmpty { Text(model.t("gear.empty")).font(Typeface.body(13)) }
                        ForEach([("BOTTLE", "gear.bottles"), ("SOFT_FLASK", "gear.flasks"), ("BLADDER", "gear.bladders")], id: \.0) { group in
                            let rows = data.containers.filter { $0.type == group.0 }
                            if !rows.isEmpty {
                                Text(model.t(group.1)).font(Typeface.mono(11))
                                ForEach(rows) { row in
                                    let latest = row.calibrations.first
                                    let detail = latest?.mlPerSip.map { model.t("gear.mlSip", ["ml": String($0)]) }
                                        ?? latest?.gPerSqueeze.map { model.t("gear.gSqueeze", ["g": String($0)]) }
                                        ?? model.t("gear.calibrate")
                                    TodoLink(title: row.name, detail: "\(row.capacityMl) ml · \(detail)") {
                                        model.go(.gearDetail(row.id))
                                    }
                                }
                            }
                        }
                    }
                case .error(let code): Screen(title: model.t("gear.title")) { ErrorText(code: code) }
                default: Screen(title: model.t("gear.title")) { LoadingText() }
                }
            }
        }
        .task(id: model.token) {
            guard let token = model.token else { return }
            list = await load { try await ApiClient.send("/containers", token: token) }
        }
    }
}

struct GearFormScreen: View {
    @Environment(AppModel.self) private var model
    var id: String?
    @State private var existing: ContainerDTO?
    @State private var type = "BOTTLE"
    @State private var name = ""
    @State private var capacity = "750"
    @State private var content = "WATER"
    @State private var color: String?
    @State private var colorsOpen = false

    var body: some View {
        let row = existing
        let shownType = row?.type ?? type
        let shownName = name.isEmpty ? (row?.name ?? "") : name
        let shownContent = row?.usualContent ?? content
        let contents = shownType == "SOFT_FLASK" ? ["GEL_CONCENTRATE"] : ["WATER", "ISOTONIC"]
        let latest = row?.calibrations.first
        Screen(title: id == nil ? model.t("gear.new") : shownName, kicker: id == nil ? model.t("gear.add") : model.t("gear.edit"), back: true) {
            PreviewNote()
            if id == nil {
                FlowPills(items: [("BOTTLE", model.t("gear.bottle")), ("SOFT_FLASK", model.t("gear.flask")), ("BLADDER", model.t("gear.bladder"))], selected: shownType) { type = $0 }
            }
            Field(label: model.t("gear.name"), value: $name)
            Field(label: model.t("gear.capacity"), value: $capacity)
            Text(model.t("gear.content")).font(Typeface.mono(11))
            FlowPills(items: contents.map { ($0, model.t($0 == "WATER" ? "gear.water" : $0 == "ISOTONIC" ? "gear.isotonic" : "gear.gelMix")) }, selected: shownContent) { content = $0 }
            Text(shownType == "SOFT_FLASK" ? model.t("gear.gelNote") : model.t("gear.mix")).font(Typeface.body(13))
            if let id {
                ChoiceRow(selected: colorsOpen, action: { colorsOpen.toggle() }) { Text(model.t("gear.color")) }
                if colorsOpen {
                    ForEach(gearColors, id: \.0) { swatch in
                        Pill(title: model.t(swatch.1), selected: color == swatch.0) { color = swatch.0 }
                    }
                }
                ChoiceRow(selected: false, action: { model.go(.calibrate(id)) }) {
                    HStack {
                        Text(model.t("gear.calibration"))
                        Spacer()
                        Text(latest?.mlPerSip.map { String($0) } ?? latest?.gPerSqueeze.map { String($0) } ?? model.t("gear.calibrate")).font(Typeface.mono(13))
                    }
                }
                GhostButton(title: model.t("gear.delete")) {}
            }
            PrimaryButton(title: model.t("common.save")) {}
        }
        .task(id: id) {
            guard let id, let token = model.token else { return }
            if let body: ContainerResponse = try? await ApiClient.send("/containers/\(id)", token: token) {
                existing = body.container
                name = body.container.name
                capacity = String(body.container.capacityMl)
            }
        }
    }
}

struct CalibrateScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var container: LoadState<ContainerResponse> = .loading
    @State private var products: [ProductDTO] = []
    @State private var step = 0
    @State private var weights = ["812", "800", "788", "776"]
    @State private var gel = ""

    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else {
                switch container {
                case .ready(let body): ready(body.container)
                case .error(let code): Screen { ErrorText(code: code) }
                default: Screen { LoadingText() }
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(id)") { await reload() }
    }

    private func ready(_ row: ContainerDTO) -> some View {
        let flask = row.type == "SOFT_FLASK"
        let steps = flask
            ? ["intro", "need", "setup", "gel", "w0", "w1", "w2", "w3", "done"]
            : ["intro", "need", "setup", "w0", "w1", "w2", "w3", "done"]
        let current = steps.indices.contains(step) ? steps[step] : "intro"
        let numbers = weights.map { Double($0) ?? 0 }
        let each = Int(((numbers[0] - numbers[3]) / 3).rounded())
        let weightIndex = current == "w0" ? 0 : current == "w1" ? 1 : current == "w2" ? 2 : current == "w3" ? 3 : -1
        let title: String = {
            if current == "done" { return model.t(flask ? "calb.measuredSq" : "calb.measured") }
            if current.hasPrefix("w") {
                if current == "w0" { return model.t("calb.weigh") }
                if current == "w1" { return model.t(flask ? "calb.sq1" : "calb.sip1") }
                if current == "w2" { return model.t(flask ? "calb.sq2" : "calb.sip2") }
                return model.t(flask ? "calb.sq3" : "calb.sip3")
            }
            return model.t(flask ? "calb.squeeze" : "calb.sip")
        }()
        return Screen(
            title: title,
            kicker: row.name,
            back: true,
            lead: (weightIndex >= 0 || current == "done") ? AnyView(StepSegments(total: 4, current: current == "done" ? 4 : weightIndex)) : nil
        ) {
            PreviewNote()
            if current == "intro" {
                Text(model.t("calb.howto"))
                NoteCard {
                    Text(model.t("calb.why")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("calb.whyBody"))
                }
            }
            if current == "need" {
                Text(model.t("calb.need")).font(Typeface.display(22))
                Card {
                    Text(model.t("calb.scale")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("calb.scaleNote")).font(Typeface.body(13))
                }
                Card {
                    Text(model.t(row.type == "BLADDER" ? "calb.bladderFill" : flask ? "calb.fillGel" : "calb.fill")).font(Typeface.body(15, weight: .bold))
                    Text(model.t(row.type == "BLADDER" ? "calb.bladderFillNote" : flask ? "calb.fillGelNote" : "calb.fillNote")).font(Typeface.body(13))
                }
            }
            if current == "setup" {
                Text(model.t("calb.setup")).font(Typeface.display(22))
                Text(model.t(row.type == "BLADDER" ? "calb.bladderSetup" : flask ? "calb.flaskSetup" : "calb.bottleSetup"))
            }
            if current == "gel" {
                Text(model.t("calb.which")).font(Typeface.display(22))
                ForEach(products.filter { $0.type == "GEL" }) { product in
                    ChoiceRow(selected: gel == product.id, action: { gel = product.id }) {
                        VStack(alignment: .leading) {
                            Text(product.name).font(Typeface.body(15, weight: .bold))
                            Text("\(product.carbsG) g").font(Typeface.mono(12))
                        }
                    }
                }
                NoteCard {
                    Text(model.t("calb.one")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("calb.oneHelp"))
                }
            }
            if weightIndex >= 0 {
                Text(model.t("calb.step", ["n": String(weightIndex + 1)])).font(Typeface.mono(11))
                Field(label: "g", value: Binding(
                    get: { weights[weightIndex] },
                    set: { weights[weightIndex] = $0 }
                ), keyboard: .numberPad)
                Text(model.t("calb.resolution")).font(Typeface.body(13))
            }
            if current == "done" {
                Text(model.t(flask ? "calb.perSq" : "calb.per")).font(Typeface.mono(11))
                HStack(alignment: .firstTextBaseline) {
                    Text("\(each)").font(Typeface.display(40))
                    Text(flask ? " g" : " ml").font(Typeface.body(20))
                }
                ForEach(Array(weights.enumerated()), id: \.offset) { index, value in
                    HStack {
                        Text(index == 0 ? model.t("q.before") : String(index)).font(Typeface.body(13))
                        Spacer()
                        Text("\(value) g").font(Typeface.mono(14))
                    }
                }
                if !flask {
                    Text(model.t("calb.math", ["grams": String(Int(numbers[0] - numbers[3])), "each": String(each)])).font(Typeface.body(13))
                }
                Text(model.t("calb.keep")).font(Typeface.body(13))
            }
            PrimaryButton(title: current == "w3" ? model.t("calb.finish") : current == "done" ? model.t("common.done") : model.t("common.next")) {
                if current == "done" { model.pop() }
                else { step = min(steps.count - 1, step + 1) }
            }
            if current == "done" {
                GhostButton(title: model.t("calb.redo")) { step = 0 }
            }
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        container = await load { try await ApiClient.send("/containers/\(id)", token: token) }
        if let body: ProductList = try? await ApiClient.send("/products", token: token) { products = body.products }
    }
}
