import SwiftUI

struct WorkoutScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var workout: LoadState<WorkoutResponse> = .loading
    @State private var gut: GutPlanDTO?
    @State private var containers: [ContainerDTO] = []
    @State private var sweatTestId: String?
    @State private var localGh: Int?

    var body: some View {
        Group {
            if model.token == nil {
                Screen { NeedSignIn() }
            } else {
                switch workout {
                case .idle, .loading: Screen { LoadingText() }
                case .error(let code): Screen { ErrorText(code: code) }
                case .ready(let body): ready(body.workout)
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(id)") { await reload() }
    }

    private func ready(_ row: WorkoutDTO) -> some View {
        let plan = row.fuelingPlan
        let blocks = JsonParse.blocksOf(row.structure)
        let schedule = JsonParse.scheduleOf(plan?.schedule)
        let colorById = Dictionary(uniqueKeysWithValues: containers.map { ($0.id, $0.colorHex) })
        let planGh = plan?.targetGPerH
        let shownGh = localGh ?? planGh
        let unstructured = row.workoutType == nil && row.kind != "SWEAT_TEST"
        return Screen(
            title: row.name,
            kicker: row.plannedDate.map { "\(Format.day($0, locale: model.locale, timeZone: model.zone)) · \(Format.duration(row.durationMin))" },
            back: true,
            action: AnyView(row.kind == "SWEAT_TEST" ? AnyView(SweatChip()) : AnyView(TypeChip(type: row.workoutType)))
        ) {
            if row.needsIntake {
                Card {
                    Text(model.t("wk.noIntake")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("wk.addHelp")).font(Typeface.body(13))
                    PrimaryButton(title: model.t("cal.addIntake")) { model.go(.questionnaire(row.id)) }
                }
            }
            if unstructured && plan == nil {
                Card {
                    Text(model.t("wk.noNumbers")).font(Typeface.body(15, weight: .bold))
                    Text(model.t("wk.unstructured")).font(Typeface.body(13))
                    Text(model.t("wk.duration")).font(Typeface.mono(11))
                    Text(Format.duration(row.durationMin)).font(Typeface.mono(14))
                    Text(model.t("wk.type")).font(Typeface.mono(11))
                    TypeChip(type: row.workoutType)
                    PreviewNote()
                }
            }
            if plan != nil || !blocks.isEmpty {
                HStack {
                    ForEach(["water", "isotonic", "gel", "solid"], id: \.self) { kind in
                        Text(model.t(kind == "water" ? "wk.markers" : kind == "isotonic" ? "wk.isotonic" : kind == "gel" ? "wk.gel" : "wk.solid"))
                            .font(Typeface.body(11))
                    }
                }
                if !blocks.isEmpty {
                    BlockStrip(blocks: blocks, schedule: schedule, durationMin: row.durationMin ?? 0)
                }
                Text(model.t("wk.cue")).font(Typeface.body(13))
            }
            if let plan {
                if model.me?.user.mode == "GUT_TRAINING", let shownGh {
                    Card {
                        Text(model.t("wk.target")).font(Typeface.mono(11))
                        HStack {
                            Button("−") { localGh = max(0, shownGh - 10) }
                            Text("\(shownGh) g/h").font(Typeface.mono(32))
                            Button("+") { localGh = shownGh + 10 }
                        }
                        if let planGh { Text(model.t("wk.planGh", ["gh": String(planGh)])).font(Typeface.body(13)) }
                        if let localGh, localGh != planGh { Text(model.t("wk.differs")).font(Typeface.body(13)) }
                        PreviewNote()
                    }
                }
                HStack {
                    Text(model.t("home.carry")).font(Typeface.mono(11))
                    Spacer()
                    Button("+") { model.go(.productNew) }
                }
                ForEach(JsonParse.carryItems(plan.carryList)) { item in
                    CarryLine(name: item.name, detail: item.detail, kind: item.kind, color: item.containerId.flatMap { colorById[$0] } ?? nil)
                }
            }
            if !blocks.isEmpty {
                Text(model.t("wk.blocks")).font(Typeface.mono(11))
                let starts = blockStarts(blocks)
                ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                    HStack {
                        Text(Format.duration(Int(starts[index]))).font(Typeface.mono(12))
                        Text(block.name)
                        Spacer()
                        Text(block.zone ?? "—")
                    }
                }
            }
            if gut?.tooFast == true { Text(model.t("plan.tooFast")).foregroundStyle(Brand.ember) }
            if row.kind == "SWEAT_TEST", let sweatTestId {
                GhostButton(title: model.t("type.sweat")) { model.go(.sweat(sweatTestId)) }
            }
            if row.status != "PLANNED" {
                GhostButton(title: model.t("q.kicker")) { model.go(.questionnaire(row.id)) }
            }
        }
    }

    private func blockStarts(_ blocks: [BlockRow]) -> [Double] {
        var minute = 0.0
        return blocks.map { block in
            let start = minute
            minute += block.durationMin
            return start
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        workout = .loading
        workout = await load { try await ApiClient.send("/workouts/\(id)", token: token) }
        if let body: GutPlanResponse = try? await ApiClient.send("/gut-plan", token: token) { gut = body.plan }
        if let body: ContainerList = try? await ApiClient.send("/containers", token: token) { containers = body.containers }
        if let body: SweatTestList = try? await ApiClient.send("/sweat-tests", token: token) {
            sweatTestId = body.sweatTests.first { $0.workoutId == id }?.id
        }
    }
}

struct BlockStrip: View {
    var blocks: [BlockRow]
    var schedule: [ScheduleMark]
    var durationMin: Int
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let total = max(blocks.reduce(0) { $0 + $1.durationMin }, 1)
            let span = durationMin > 0 ? Double(durationMin) : total
            ZStack(alignment: .leading) {
                HStack(spacing: 1) {
                    ForEach(blocks) { block in
                        Rectangle()
                            .fill(block.zone == "Z1" ? Brand.chipRecovery : block.zone == "Z2" ? Brand.chipBase : Brand.tarmac)
                            .frame(width: max(CGFloat(block.durationMin / total) * width - 1, 1), height: 48)
                    }
                }
                .offset(y: 20)
                ForEach(schedule) { mark in
                    let x = min(width - 6, max(6, CGFloat(mark.offsetMin / span) * width))
                    Rectangle()
                        .fill(mark.kind == "water" ? Brand.chipBase : mark.kind == "gel" ? Brand.ember : mark.kind == "solid" ? Brand.bone : Brand.glucose)
                        .frame(width: 2, height: 56)
                        .position(x: x, y: 56)
                }
            }
        }
        .frame(height: 100)
    }
}

struct QuestionnaireScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var workout: LoadState<WorkoutResponse> = .loading
    @State private var feedback: PostWorkoutLogDTO?
    @State private var containers: [ContainerDTO] = []
    @State private var achievements: [AchievementDTO] = []
    @State private var step = 0
    @State private var carbs: Int?
    @State private var fluid: Int?
    @State private var timing = "as"
    @State private var symptom = "NONE"
    @State private var feeling = 0
    @State private var postKg = "71.8"
    @State private var urine = "0"
    @State private var beforeG = "812"
    @State private var afterG = "590"
    @State private var followed = "yes"
    @State private var sip: String?

    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else {
                switch workout {
                case .idle, .loading: Screen { LoadingText() }
                case .error(let code): Screen { ErrorText(code: code) }
                case .ready(let body): ready(body.workout)
                }
            }
        }
        .task(id: "\(model.token ?? "")-\(id)") { await reload() }
    }

    private func ready(_ row: WorkoutDTO) -> some View {
        let validating = containers.first { $0.calibrations.contains { $0.validationsLeft > 0 } }
        let sweat = row.kind == "SWEAT_TEST"
        var steps = ["carbs", "when", "fluid", "gi", "feel"]
        if sweat { steps.append("post") }
        if validating != nil { steps += ["weigh", "followed", "sip"] }
        let current = steps.indices.contains(step) ? steps[step] : "carbs"
        let last = step >= steps.count - 1
        let plannedCarbs = row.fuelingPlan?.totalCarbsG ?? feedback?.intakeCarbsG
        let shownCarbs = carbs ?? plannedCarbs ?? 0
        let shownFluid = fluid ?? row.fuelingPlan?.totalFluidMl ?? 0
        let pending = achievements.first { $0.workoutId == id && $0.celebratedAt == nil }
        return Screen(kicker: sweat && current == "post" ? model.t("q.postSweat") : model.t("q.kicker"), back: true) {
            PreviewNote()
            StepSegments(total: steps.count, current: step)
            Text(model.t("q.step", ["n": String(step + 1), "total": String(steps.count)])).font(Typeface.mono(11))
            if current == "carbs" {
                Text(model.t("q.carbs")).font(Typeface.display(30))
                stepper(shownCarbs, delta: 5) { carbs = $0 }
                Text(model.t("q.planned", ["value": "\(row.fuelingPlan.map { String($0.totalCarbsG) } ?? "—") g"])).font(Typeface.body(13))
            }
            if current == "when" {
                Text(model.t("q.when")).font(Typeface.display(30))
                ForEach(["as", "late", "skip"], id: \.self) { item in
                    ChoiceRow(selected: timing == item, action: { timing = item }) {
                        Text(model.t(item == "as" ? "q.asPlanned" : item == "late" ? "q.late" : "q.skipped"))
                    }
                }
            }
            if current == "fluid" {
                Text(model.t("q.fluid")).font(Typeface.display(30))
                stepper(shownFluid, delta: 50) { fluid = $0 }
                Text(model.t("q.planned", ["value": "\(row.fuelingPlan.map { String($0.totalFluidMl) } ?? "—") ml"])).font(Typeface.body(13))
            }
            if current == "gi" {
                Text(model.t("q.gi")).font(Typeface.display(30))
                ForEach(["NONE", "MILD", "MODERATE", "SEVERE"], id: \.self) { item in
                    ChoiceRow(selected: symptom == item, action: { symptom = item }) { Text(model.t("symptom.\(item)")) }
                }
            }
            if current == "feel" {
                Text(model.t("q.feel")).font(Typeface.display(30))
                ForEach(Array(["q.strong", "q.steady", "q.hard", "q.veryHard"].enumerated()), id: \.offset) { index, item in
                    ChoiceRow(selected: feeling == index, action: { feeling = index }) { Text(model.t(item)) }
                }
            }
            if current == "post" {
                Text(model.t("q.weighAfter")).font(Typeface.display(30))
                Text(model.t("q.towel")).font(Typeface.body(13))
                Field(label: "kg", value: $postKg, keyboard: .decimalPad)
                Text(model.t("q.fluidBottles")).font(Typeface.body(13))
                Text("\(Format.number(Double(shownFluid) / 1000, locale: model.locale, digits: 1)) L").font(Typeface.mono(14))
                Field(label: model.t("q.urine"), value: $urine, keyboard: .numberPad)
            }
            if current == "weigh", let validating {
                Text(model.t("q.afterKicker")).font(Typeface.mono(11))
                Text(model.t("q.weighTitle", ["name": validating.name])).font(Typeface.display(30))
                Field(label: model.t("q.before"), value: $beforeG)
                Field(label: model.t("q.after"), value: $afterG)
                Text(model.t("q.weighHelp")).font(Typeface.body(13))
            }
            if current == "followed" {
                Text(model.t("q.followed")).font(Typeface.display(30))
                ForEach(["yes", "mostly", "no"], id: \.self) { item in
                    ChoiceRow(selected: followed == item, action: { followed = item }) {
                        Text(model.t(item == "yes" ? "q.yes" : item == "mostly" ? "q.mostly" : "q.no"))
                    }
                }
            }
            if current == "sip", let validating {
                Text(model.t("q.sipKicker")).font(Typeface.mono(11))
                Text(model.t("q.sipTitle")).font(Typeface.display(30))
                Text(validating.name).font(Typeface.mono(14))
                Text(model.t("q.sipLooks", ["next": "18", "prev": validating.calibrations.first?.mlPerSip.map { String(Int($0)) } ?? "22"]))
                HStack {
                    Button(model.t("q.accept")) { sip = "accept" }
                    Button(model.t("q.reject")) { sip = "reject" }
                }
            }
            PrimaryButton(title: last ? model.t("q.finish") : model.t("common.next")) {
                if last {
                    if let pending { model.go(.celebration(pending.id)) }
                    else {
                        model.popToRoot()
                        model.tab = .home
                    }
                } else {
                    step += 1
                }
            }
        }
    }

    private func stepper(_ value: Int, delta: Int, set: @escaping (Int) -> Void) -> some View {
        HStack {
            Button("−") { set(max(0, value - delta)) }
            Text(Format.number(value, locale: model.locale)).font(Typeface.display(40))
            Button("+") { set(value + delta) }
        }
    }

    private func reload() async {
        guard let token = model.token else { return }
        workout = .loading
        workout = await load { try await ApiClient.send("/workouts/\(id)", token: token) }
        if let body: FeedbackResponse = try? await ApiClient.send("/workouts/\(id)/feedback", token: token) { feedback = body.log }
        if let body: ContainerList = try? await ApiClient.send("/containers", token: token) { containers = body.containers }
        if let body: AchievementList = try? await ApiClient.send("/achievements", token: token) { achievements = body.achievements }
    }
}

struct CelebrationScreen: View {
    @Environment(AppModel.self) private var model
    var id: String
    @State private var list: LoadState<AchievementList> = .loading
    var body: some View {
        Group {
            if model.token == nil { Screen { NeedSignIn() } }
            else {
                switch list {
                case .idle, .loading: Screen { LoadingText() }
                case .error(let code): Screen { ErrorText(code: code) }
                case .ready(let data):
                    let item = data.achievements.first { $0.id == id }
                    Screen {
                        Text(item.map { String($0.valueGh) } ?? "—").font(Typeface.display(64)).foregroundStyle(Brand.glucose)
                        Text(model.t("celeb.kicker")).font(Typeface.mono(11))
                        Text(model.t("celeb.title")).font(Typeface.display(30))
                        PrimaryButton(title: model.t("common.done")) {
                            model.popToRoot()
                            model.tab = .home
                        }
                        PreviewNote()
                    }
                }
            }
        }
        .task(id: model.token) {
            guard let token = model.token else { return }
            list = await load { try await ApiClient.send("/achievements", token: token) }
        }
    }
}
