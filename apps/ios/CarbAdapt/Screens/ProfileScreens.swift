import SwiftUI

struct ProfileScreen: View {
    @Environment(AppModel.self) private var model
    @State private var me: LoadState<MeResponse> = .loading
    @State private var containers: [ContainerDTO] = []
    @State private var products: [ProductDTO] = []
    @State private var connections: [ConnectionDTO] = []
    @State private var plan: GutPlanDTO?

    var body: some View {
        Group {
            if model.token == nil {
                Screen(title: model.t("prof.title")) { NeedSignIn() }
            } else {
                switch me {
                case .idle, .loading: Screen { LoadingText() }
                case .error(let code): Screen { ErrorText(code: code) }
                case .ready(let data): ready(data)
                }
            }
        }
        .task(id: model.token) { await reload() }
    }

    private func ready(_ data: MeResponse) -> some View {
        let counts = (
            bottles: containers.filter { $0.type == "BOTTLE" }.count,
            flasks: containers.filter { $0.type == "SOFT_FLASK" }.count,
            bladders: containers.filter { $0.type == "BLADDER" }.count
        )
        return Screen(title: model.t("prof.title")) {
            Card {
                HStack {
                    Button { model.go(.account) } label: {
                        HStack {
                            Text(initials(data.user.name))
                                .frame(width: 44, height: 44)
                                .background(Brand.glucose)
                                .foregroundStyle(Brand.night)
                                .clipShape(Circle())
                            VStack(alignment: .leading) {
                                Text(data.user.name ?? "").font(Typeface.body(16, weight: .bold))
                                Text(data.user.email ?? "").font(Typeface.body(13))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Button(model.t("prof.logout")) { model.logout() }
                }
            }
            section(model.t("prof.modeSection")) {
                TodoLink(title: model.t("prof.mode"), detail: data.user.mode.map { model.t("mode.\($0)") } ?? model.t("prof.notChosen")) { model.go(.modePlan) }
                Hairline()
                TodoLink(title: model.t("prof.plan"), detail: plan.map { model.t("plan.range", ["start": String($0.startGh), "goal": String($0.goalGh)]) } ?? model.t("plan.noPlan")) { model.go(.modePlan) }
            }
            section(model.t("prof.subSection")) {
                TodoLink(title: model.t("prof.plan"), detail: model.t("prof.beta")) { model.go(.subscription) }
            }
            section(model.t("prof.physSection")) {
                TodoLink(title: model.t("prof.physSection"), detail: nil) { model.go(.physical) }
            }
            section(model.t("prof.gearSection")) {
                TodoLink(title: model.t("prof.gearSection"), detail: model.t("prof.gearCount", [
                    "bottles": String(counts.bottles), "flasks": String(counts.flasks), "bladders": String(counts.bladders),
                ])) { model.go(.gear) }
            }
            section(model.t("prof.prodSection")) {
                TodoLink(title: model.t("prof.prodSection"), detail: model.t("prof.productCount", ["count": String(products.count)])) { model.go(.products) }
            }
            section(model.t("prof.connSection")) {
                ForEach(Array(connections.enumerated()), id: \.element.id) { index, row in
                    if index > 0 { Hairline() }
                    TodoLink(
                        title: model.t("conn.\(row.provider)"),
                        detail: row.status == Copy.contract.connectionStatus.Connected ? model.t("status.connected") : model.t("status.off")
                    ) { model.go(.connections) }
                }
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(Typeface.mono(11)).tracking(1.5)
            Card { content() }
        }
    }

    private func initials(_ name: String?) -> String {
        let parts = (name ?? "").split(separator: " ").filter { !$0.isEmpty }
        if parts.isEmpty { return "?" }
        if parts.count == 1 { return String(parts[0].prefix(1)).uppercased() }
        return "\(parts[0].prefix(1))\(parts[parts.count - 1].prefix(1))".uppercased()
    }

    private func reload() async {
        guard let token = model.token else { return }
        me = .loading
        me = await load { try await ApiClient.send("/me", token: token) }
        if let body: ContainerList = try? await ApiClient.send("/containers", token: token) { containers = body.containers }
        if let body: ProductList = try? await ApiClient.send("/products", token: token) { products = body.products }
        if let body: ConnectionList = try? await ApiClient.send("/connections", token: token) { connections = body.connections }
        if let body: GutPlanResponse = try? await ApiClient.send("/gut-plan", token: token) { plan = body.plan }
    }
}

struct AccountScreen: View {
    @Environment(AppModel.self) private var model
    @State private var me: LoadState<MeResponse> = .loading
    @State private var ask = false
    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("acct.title"), back: true) { NeedSignIn() } }
            else {
                switch me {
                case .ready(let data):
                    Screen(title: model.t("acct.title"), back: true) {
                        Card {
                            Text(model.t("acct.name")).font(Typeface.mono(11))
                            Text(data.user.name ?? "")
                            Text(model.t("acct.email")).font(Typeface.mono(11))
                            Text(data.user.email ?? "—")
                            Text(model.t("acct.signed")).font(Typeface.mono(11))
                            Text(model.t("conn.GARMIN"))
                        }
                        GhostButton(title: model.t("acct.delete")) { ask = true }
                        if ask {
                            Card {
                                Text(model.t("acct.confirm")).font(Typeface.body(15, weight: .bold))
                                Text(model.t("acct.confirmHelp"))
                                PreviewNote()
                                HStack {
                                    GhostButton(title: model.t("common.cancel")) { ask = false }
                                    PrimaryButton(title: model.t("acct.delete")) { ask = false }
                                }
                            }
                        }
                    }
                case .error(let code): Screen(back: true) { ErrorText(code: code) }
                default: Screen(back: true) { LoadingText() }
                }
            }
        }
        .task(id: model.token) {
            guard let token = model.token else { return }
            me = await load { try await ApiClient.send("/me", token: token) }
        }
    }
}

struct SubscriptionScreen: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        Screen(title: model.t("sub.title"), back: true, subscription: true) { EmptyView() }
    }
}

struct ConnectionsScreen: View {
    @Environment(AppModel.self) private var model
    @State private var connections: LoadState<ConnectionList> = .loading
    @State private var local: [String: Bool] = [:]
    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("conn.title")) { NeedSignIn() } }
            else {
                switch connections {
                case .ready(let data):
                    Screen(title: model.t("conn.title"), back: true) {
                        PreviewNote()
                        Text(model.t("conn.preview")).font(Typeface.body(13))
                        ForEach(data.connections.sorted { rank($0.provider) < rank($1.provider) }) { row in
                            let connected = local[row.provider] ?? (row.status == Copy.contract.connectionStatus.Connected)
                            Card {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(model.t("conn.\(row.provider)")).font(Typeface.body(15, weight: .bold))
                                        Text(connected ? model.t("status.connected") : model.t("status.off")).font(Typeface.body(13))
                                    }
                                    Spacer()
                                    Pill(title: connected ? model.t("status.disconnect") : model.t("status.connect"), selected: false) {
                                        local[row.provider] = !connected
                                    }
                                }
                            }
                        }
                    }
                case .error(let code): Screen(title: model.t("conn.title")) { ErrorText(code: code) }
                default: Screen(title: model.t("conn.title")) { LoadingText() }
                }
            }
        }
        .task(id: model.token) {
            guard let token = model.token else { return }
            connections = await load { try await ApiClient.send("/connections", token: token) }
        }
    }

    private func rank(_ provider: String) -> Int {
        Copy.contract.connectionProviderOrder.firstIndex(of: provider) ?? Copy.contract.connectionProviderOrder.count
    }
}

struct PhysicalScreen: View {
    @Environment(AppModel.self) private var model
    @State private var me: LoadState<MeResponse> = .loading
    @State private var conflicts: [ConflictDTO] = []
    @State private var editing: String?
    @State private var draft = ""
    @State private var kept: String?

    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("phys.title")) { NeedSignIn() } }
            else {
                switch me {
                case .ready(let data): ready(data)
                case .error(let code): Screen { ErrorText(code: code) }
                default: Screen { LoadingText() }
                }
            }
        }
        .task(id: model.token) { await reload() }
    }

    private func ready(_ data: MeResponse) -> some View {
        let physical = data.physical
        let values: [(String, String, String)] = [
            ("weight", "phys.weight", physical?.weightKg.map { "\(Format.number($0, locale: model.locale, digits: 1)) kg" } ?? model.t("phys.missing")),
            ("ftp", "phys.ftp", physical?.ftpW.map { "\($0) W" } ?? model.t("phys.missing")),
            ("sweat", "phys.sweat", physical?.sweatRateLPerH.map { "\(Format.number($0, locale: model.locale, digits: 2)) L/h" } ?? model.t("phys.missing")),
            ("gh", "phys.gh", physical?.ghTolerance.map { "\($0) g/h" } ?? model.t("phys.missing")),
            ("hr", "phys.maxHr", physical?.maxHr.map { "\($0) bpm" } ?? model.t("phys.missing")),
            ("zones", "phys.zones", zoneLabel(physical?.hrZones)),
            ("age", "phys.age", physical?.age.map(String.init) ?? model.t("phys.missing")),
            ("sex", "phys.sex", physical?.sex ?? model.t("phys.missing")),
            ("height", "phys.height", physical?.heightCm.map { "\($0) cm" } ?? model.t("phys.missing")),
        ]
        let open = conflicts.filter { $0.resolvedAt == nil }
        return Screen(title: model.t("phys.title"), back: true) {
            Card {
                ForEach(Array(values.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Hairline() }
                    TodoLink(title: model.t(row.1), detail: row.2) {
                        editing = row.0
                        draft = row.2
                    }
                }
            }
            Text(model.t("phys.sync")).font(Typeface.body(13))
            if let editing {
                Card {
                    PreviewNote()
                    Field(label: model.t(values.first { $0.0 == editing }?.1 ?? "phys.weight"), value: $draft)
                    PrimaryButton(title: model.t("common.done")) { self.editing = nil }
                }
            }
            ForEach(open) { conflict in
                Card {
                    Text(model.t("todo.DATA_CONFLICT")).font(Typeface.mono(11))
                    Text(model.t("phys.which", ["field": conflict.field])).font(Typeface.display(22))
                    ChoiceRow(selected: kept == "manual", action: { kept = "manual" }) {
                        VStack(alignment: .leading) {
                            Text(model.t("phys.yours")).font(Typeface.body(15, weight: .bold))
                            Text(conflict.manualValue.display).font(Typeface.mono(12))
                        }
                    }
                    ChoiceRow(selected: kept == "synced", action: { kept = "synced" }) {
                        VStack(alignment: .leading) {
                            Text(model.t("phys.synced", ["provider": model.t("conn.\(conflict.provider)")])).font(Typeface.body(15, weight: .bold))
                            Text(conflict.syncedValue.display).font(Typeface.mono(12))
                        }
                    }
                    Text(model.t("phys.pick")).font(Typeface.body(13))
                    PreviewNote()
                    PrimaryButton(title: model.t("phys.keep")) {}
                }
            }
        }
    }

    private func zoneLabel(_ value: JSONValue?) -> String {
        if let array = value?.array, !array.isEmpty || value?.array != nil && value?.object == nil {
            if case .array = value { return model.t("phys.zonesCount", ["count": String(array.count)]) }
        }
        if let object = value?.object {
            return model.t("phys.zonesCount", ["count": String(object.count)])
        }
        if case .array(let array) = value {
            return model.t("phys.zonesCount", ["count": String(array.count)])
        }
        return model.t("phys.missing")
    }

    private func reload() async {
        guard let token = model.token else { return }
        me = await load { try await ApiClient.send("/me", token: token) }
        if let body: ConflictList = try? await ApiClient.send("/me/conflicts", token: token) { conflicts = body.conflicts }
    }
}

struct ModePlanScreen: View {
    @Environment(AppModel.self) private var model
    @State private var gut: GutPlanDTO?
    @State private var races: [RaceDTO] = []
    @State private var mode: String?
    @State private var goal: Int?
    @State private var kept = false
    @State private var date = ""

    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("plan.title")) { NeedSignIn() } }
            else { content }
        }
        .task(id: model.token) { await reload() }
    }

    private var content: some View {
        let chosen = mode ?? model.me?.user.mode
        let shownGoal = goal ?? gut?.goalGh ?? 90
        let start = gut?.startGh ?? model.me?.physical?.ghTolerance ?? 60
        let target = date.isEmpty ? (gut?.targetDate ?? Format.addDays(Format.todayKey(model.zone), 14)) : date
        let days = dayDiff(target, Format.todayKey(model.zone))
        let tooFast = shownGoal - start >= 50 && days <= 21
        let over120 = shownGoal > 120
        return Screen(title: model.t("plan.title"), back: true) {
            PreviewNote()
            Text(model.t("plan.mode")).font(Typeface.mono(11))
            ChoiceRow(selected: chosen == "GUT_TRAINING", action: { mode = "GUT_TRAINING" }) {
                VStack(alignment: .leading) {
                    Text(model.t("mode.GUT_TRAINING")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("plan.gutHelp")).font(Typeface.body(13))
                }
            }
            ChoiceRow(selected: chosen == "FUEL_MY_WORKOUTS", action: { mode = "FUEL_MY_WORKOUTS" }) {
                VStack(alignment: .leading) {
                    Text(model.t("mode.FUEL_MY_WORKOUTS")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("plan.fuelHelp")).font(Typeface.body(13))
                }
            }
            if chosen != "GUT_TRAINING" {
                Text(model.t("plan.fuelOnly")).font(Typeface.body(13))
            } else {
                Text(model.t("plan.target")).font(Typeface.mono(11))
                Text(model.t("plan.raceOrDate")).font(Typeface.body(13))
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(races) { race in
                            Button { model.go(.raceEdit(race.id)) } label: {
                                Card {
                                    Text(race.name).font(Typeface.body(15, weight: .bold))
                                    Text(race.date.map { Format.day($0, locale: model.locale, timeZone: model.zone) } ?? "—").font(Typeface.mono(12))
                                }
                                .frame(width: 160)
                            }
                            .buttonStyle(.plain)
                        }
                        Button { model.go(.raceNew) } label: { Text("+").font(Typeface.display(28)).frame(width: 80, height: 80) }
                    }
                }
                Field(label: model.t("plan.date"), value: Binding(get: { target }, set: { date = $0 }))
                Text(model.t("plan.goal")).font(Typeface.mono(11))
                HStack {
                    Button("−") { goal = max(10, shownGoal - 10); kept = false }
                    Text("\(shownGoal)").font(Typeface.mono(36))
                    Button("+") { goal = min(200, shownGoal + 10); kept = false }
                }
                Text(model.t("plan.max")).font(Typeface.body(13))
                if let gut {
                    let current = gut.steps.first { $0.status == "CURRENT" }
                    Text(model.t("plan.current", [
                        "gh": String(current?.gh ?? start),
                        "step": String((gut.steps.firstIndex { $0.status == "CURRENT" } ?? 0) + 1),
                        "total": String(max(gut.steps.count, 1)),
                    ])).font(Typeface.body(13))
                }
                if over120 || gut?.warningAbove120 == true { Text(model.t("plan.warn120")).foregroundStyle(Brand.ember) }
                if tooFast && !kept {
                    Card {
                        Text(model.t("plan.tooFast")).font(Typeface.body(15, weight: .bold))
                        Text(model.t("plan.suggest"))
                        ChoiceRow(selected: false, action: { date = Format.addDays(Format.todayKey(model.zone), 35) }) { Text(model.t("plan.later")) }
                        ChoiceRow(selected: false, action: { goal = min(shownGoal, start + 10) }) { Text(model.t("plan.lower")) }
                        PrimaryButton(title: model.t("plan.keep")) { kept = true }
                    }
                }
                if model.me?.physical?.ghTolerance == nil {
                    PrimaryButton(title: model.t("plan.estimate")) { model.go(.estimate) }
                }
                Text(model.t("plan.ladder")).font(Typeface.mono(11))
                Text(model.t("plan.reaches")).font(Typeface.body(13))
                ForEach(gut?.steps ?? []) { step in
                    HStack {
                        Text("\(step.gh) g/h").font(Typeface.mono(14))
                        Spacer()
                        Text(step.approxDate.map { Format.day($0, locale: model.locale, timeZone: model.zone) } ?? "—")
                        Text(step.status == "DONE" ? model.t("plan.done") : step.status == "CURRENT" ? model.t("plan.now") : model.t("plan.upcoming"))
                    }
                }
                if gut == nil { Text(model.t("plan.noPlan")).font(Typeface.body(13)) }
            }
        }
    }

    private func dayDiff(_ a: String, _ b: String) -> Int {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        guard let left = formatter.date(from: a), let right = formatter.date(from: b) else { return 0 }
        return Int((left.timeIntervalSince(right) / 86400).rounded())
    }

    private func reload() async {
        guard let token = model.token else { return }
        if let body: GutPlanResponse = try? await ApiClient.send("/gut-plan", token: token) { gut = body.plan }
        if let body: RaceList = try? await ApiClient.send("/races", token: token) { races = body.races }
        await model.refreshMe()
    }
}

struct EstimateScreen: View {
    @Environment(AppModel.self) private var model
    @State private var workouts: LoadState<[WorkoutDTO]> = .loading
    @State private var products: [ProductDTO] = []
    @State private var picks: [String: (productId: String, servings: Int, mild: Bool)] = [:]
    @State private var unknown = false

    var body: some View {
        Group {
            if model.token == nil { Screen(title: model.t("est.title"), back: true) { NeedSignIn() } }
            else { content }
        }
        .task(id: model.token) { await reload() }
    }

    private var content: some View {
        let weight = model.me?.physical?.weightKg ?? 70
        let fallback = min(60, Int(weight.rounded()))
        let rows: [WorkoutDTO] = {
            if case .ready(let list) = workouts { return Array(list.filter { $0.status != "PLANNED" }.prefix(5)) }
            return []
        }()
        var best = 0
        for row in rows {
            let pick = picks[row.id]
            guard let pick, pick.mild, let minutes = row.durationMin, let product = products.first(where: { $0.id == pick.productId }) else { continue }
            let gh = Int((product.carbsG * Double(pick.servings) / (Double(minutes) / 60)).rounded())
            if gh > best { best = gh }
        }
        return Screen(title: model.t("est.title"), back: true) {
            PreviewNote()
            Text(model.t("est.help"))
            if case .error(let code) = workouts { ErrorText(code: code) }
            if rows.isEmpty { Text(model.t("est.empty")).font(Typeface.body(13)) }
            ForEach(rows) { row in
                let pick = picks[row.id] ?? (products.first?.id ?? "", 1, true)
                Card {
                    HStack {
                        Text(row.name).font(Typeface.body(15, weight: .bold))
                        Spacer()
                        TypeChip(type: row.workoutType)
                    }
                    Text(row.durationMin.map { "\($0) min" } ?? "—").font(Typeface.mono(12))
                    Picker(model.t("prof.prodSection"), selection: Binding(
                        get: { pick.productId },
                        set: { picks[row.id] = ($0, pick.servings, pick.mild) }
                    )) {
                        ForEach(products) { product in Text(product.name).tag(product.id) }
                    }
                    HStack {
                        Button("−") { picks[row.id] = (pick.productId, max(0, pick.servings - 1), pick.mild) }
                        Text("\(model.t("est.servings")) \(pick.servings)").font(Typeface.mono(14))
                        Button("+") { picks[row.id] = (pick.productId, pick.servings + 1, pick.mild) }
                    }
                    HStack {
                        Pill(title: model.t("est.mild"), selected: pick.mild) { picks[row.id] = (pick.productId, pick.servings, true) }
                        Pill(title: model.t("est.worse"), selected: !pick.mild) { picks[row.id] = (pick.productId, pick.servings, false) }
                    }
                }
            }
            Text(model.t("est.live", ["gh": best > 0 ? String(best) : "—"])).font(Typeface.display(32))
            if best > 0 { Text(model.t("est.start", ["gh": String(best)])) }
            ChoiceRow(selected: unknown, action: { unknown = true }) { Text(model.t("est.unknown")) }
            Text(model.t("est.fallback")).font(Typeface.body(13))
            if unknown { Text(model.t("est.fallbackValue", ["gh": Format.number(fallback, locale: model.locale)])).font(Typeface.mono(14)) }
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        let today = Format.todayKey(model.zone)
        workouts = await load {
            let body: WorkoutList = try await ApiClient.send("/workouts?from=\(Format.addDays(today, -45))&to=\(today)", token: token)
            return body.workouts
        }
        if let body: ProductList = try? await ApiClient.send("/products", token: token) { products = body.products }
        await model.refreshMe()
    }
}
