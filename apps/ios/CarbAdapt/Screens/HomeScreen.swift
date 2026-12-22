import SwiftUI

struct HomeScreen: View {
    @Environment(AppModel.self) private var model
    @State private var home: LoadState<HomeResponse> = .loading
    @State private var gut: GutPlanDTO?
    @State private var workouts: [WorkoutDTO] = []
    @State private var races: [RaceDTO] = []
    @State private var containers: [ContainerDTO] = []

    var body: some View {
        Group {
            if model.token == nil {
                Screen(title: model.t("common.home")) { NeedSignIn() }
            } else {
                switch home {
                case .idle, .loading:
                    Screen { LoadingText() }
                case .error(let code):
                    Screen { ErrorText(code: code) }
                case .ready(let data):
                    ready(data)
                }
            }
        }
        .task(id: model.token) { await reload() }
    }

    @ViewBuilder
    private func ready(_ data: HomeResponse) -> some View {
        let plan = gut
        let raceByRehearsal = Dictionary(uniqueKeysWithValues: races.compactMap { race -> (String, String)? in
            guard let rehearsal = race.rehearsal else { return nil }
            return (rehearsal.id, race.id)
        })
        let upcoming = workouts.filter { $0.id != data.hero?.id && $0.status == "PLANNED" }.prefix(2)
        let steps = plan?.steps ?? []
        let currentIndex = steps.firstIndex(where: { $0.status == "CURRENT" })
        Screen(title: model.t("common.home")) {
            if data.user.mode == "GUT_TRAINING", let plan {
                Text(model.t("home.level", [
                    "current": String((currentIndex ?? 0) + 1),
                    "total": String(max(steps.count, 1)),
                ]))
                .font(Typeface.mono(11))
                .tracking(1.5)
                HStack(alignment: .bottom, spacing: 6) {
                    let maxGh = max(steps.map(\.gh).max() ?? 1, 1)
                    ForEach(steps) { step in
                        VStack {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(step.status == "CURRENT" ? Brand.glucose : step.status == "DONE" ? Brand.chipRecovery : Brand.tarmac)
                                .frame(height: 16 + CGFloat(step.gh) / CGFloat(maxGh) * 90)
                            Text("\(step.gh)").font(Typeface.mono(10))
                                .foregroundStyle(step.status == "CURRENT" ? Brand.glucose : Brand.mutedDark)
                        }
                    }
                }
                if let hero = data.hero {
                    Button { model.go(.workout(hero.id)) } label: {
                        Card {
                            HStack {
                                Text(model.t("home.next", ["when": hero.plannedDate.map { Format.day($0, locale: model.locale, timeZone: model.zone) } ?? ""]))
                                    .font(Typeface.mono(11))
                                Spacer()
                                TypeChip(type: hero.workoutType)
                            }
                            Text(hero.name).font(Typeface.body(16, weight: .bold))
                            Text(Format.duration(hero.durationMin)).font(Typeface.mono(13))
                            Text(model.t("home.targetLine", [
                                "gh": String(hero.fuelingPlan?.targetGPerH ?? plan.steps.first(where: { $0.status == "CURRENT" })?.gh ?? plan.goalGh),
                                "total": hero.fuelingPlan.map { String($0.totalCarbsG) } ?? "—",
                            ]))
                        }
                    }
                    .buttonStyle(.plain)
                }
                ForEach(Array(upcoming)) { row in
                    Button { model.go(.workout(row.id)) } label: {
                        Card {
                            HStack {
                                Text(row.plannedDate.map { Format.day($0, locale: model.locale, timeZone: model.zone) } ?? "")
                                    .font(Typeface.mono(11))
                                Spacer()
                                TypeChip(type: row.workoutType)
                            }
                            Text(row.name).font(Typeface.body(16, weight: .bold))
                            if row.workoutType == "RECOVERY" {
                                Text(model.t("home.easy", ["total": String(row.fuelingPlan?.totalCarbsG ?? 0)]))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            } else if let hero = data.hero, let plan = hero.fuelingPlan {
                Card {
                    Button { model.go(.workout(hero.id)) } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(model.t("home.today")).font(Typeface.mono(11))
                                Spacer()
                                if hero.kind == "SWEAT_TEST" { SweatChip() } else { TypeChip(type: hero.workoutType) }
                            }
                            Text(hero.name).font(Typeface.display(22))
                            BigStats(items: [
                                (Format.number(plan.totalCarbsG, locale: model.locale), model.t("common.gCarbs")),
                                (Format.number(plan.totalFluidMl, locale: model.locale), model.t("common.mlFluid")),
                                (Format.number(plan.totalSodiumMg, locale: model.locale), model.t("common.mgSodium")),
                            ])
                        }
                    }
                    .buttonStyle(.plain)
                    Hairline()
                    HStack {
                        Text(model.t("home.carry")).font(Typeface.mono(11))
                        Spacer()
                        Button("+") { model.go(.productNew) }
                    }
                    let colorById = Dictionary(uniqueKeysWithValues: containers.map { ($0.id, $0.colorHex) })
                    ForEach(JsonParse.carryItems(plan.carryList)) { item in
                        CarryLine(
                            name: item.name,
                            detail: item.detail,
                            kind: item.kind,
                            color: item.containerId.flatMap { colorById[$0] } ?? nil
                        )
                    }
                }
            } else {
                Card {
                    Text(model.t("home.today")).font(Typeface.mono(11))
                    Text(model.t("home.none"))
                }
            }

            if let sweat = data.sweatTest {
                Button { model.go(.sweat(sweat.id)) } label: {
                    Card {
                        Text(model.t("type.sweat")).font(Typeface.mono(11)).foregroundStyle(Brand.glucose)
                        Text(model.t("home.sweatWhen", [
                            "minutes": "60",
                            "when": sweat.scheduledFor.map { Format.day($0, locale: model.locale, timeZone: model.zone) } ?? "—",
                        ])).font(Typeface.body(16, weight: .bold))
                        Text(model.t("common.mustComplete")).font(Typeface.body(13))
                    }
                }
                .buttonStyle(.plain)
            }

            Text(model.t("home.todo")).font(Typeface.mono(11)).tracking(1.5)
            Card {
                if data.todos.isEmpty { Text(model.t("common.empty")) }
                ForEach(Array(data.todos.enumerated()), id: \.element.id) { index, todo in
                    if index > 0 { Hairline() }
                    TodoLink(title: model.t("todo.\(todo.type)"), detail: todoDetail(todo.type)) {
                        openTodo(todo, raceByRehearsal: raceByRehearsal)
                    }
                }
            }
        }
    }

    private func todoDetail(_ type: String) -> String? {
        let keys = [
            "LAST_SESSION_FEEDBACK", "SIP_CALIBRATION", "SIP_VALIDATION", "SWEAT_TEST",
            "PRE_RACE_STRATEGY", "DATA_CONFLICT", "ESTIMATE_GH", "LOADING_REHEARSAL",
        ]
        return keys.contains(type) ? model.t("todo.\(type).detail") : nil
    }

    private func openTodo(_ todo: TodoDTO, raceByRehearsal: [String: String]) {
        let ref = todo.refId
        switch todo.type {
        case "LAST_SESSION_FEEDBACK", "SIP_VALIDATION":
            if let ref { model.go(.questionnaire(ref)) }
            else { model.tab = .calendar; model.popToRoot() }
        case "SIP_CALIBRATION":
            model.go(ref.map { .calibrate($0) } ?? .gear)
        case "SWEAT_TEST":
            if let ref { model.go(.sweat(ref)) }
            else { model.tab = .home; model.popToRoot() }
        case "COMPLETE_PROFILE", "DATA_CONFLICT":
            model.go(.physical)
        case "ADD_BOTTLE":
            model.go(.gearNew)
        case "ADD_RACE":
            model.go(.raceNew)
        case "CONNECT_CALENDAR":
            model.go(.connections)
        case "PRE_RACE_STRATEGY":
            model.go(ref.map { .strategy($0) } ?? .raceNew)
        case "LOADING_REHEARSAL":
            if let ref, let raceId = raceByRehearsal[ref] { model.go(.loading(raceId, "rehearsal")) }
            else { model.tab = .calendar; model.popToRoot() }
        case "ESTIMATE_GH":
            model.go(.estimate)
        default:
            model.tab = .home
            model.popToRoot()
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        home = .loading
        let from = Format.todayKey(model.zone)
        home = await load { try await ApiClient.send("/home", token: token) }
        if let body: GutPlanResponse = try? await ApiClient.send("/gut-plan", token: token) { gut = body.plan }
        if let body: WorkoutList = try? await ApiClient.send("/workouts?from=\(from)&to=\(Format.addDays(from, 21))", token: token) {
            workouts = body.workouts
        }
        if let body: RaceList = try? await ApiClient.send("/races", token: token) { races = body.races }
        if let body: ContainerList = try? await ApiClient.send("/containers", token: token) { containers = body.containers }
    }
}
