import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = Palette.resolve(theme: model.theme, system: scheme)
        VStack(spacing: 0) {
            DevBar()
            if model.token == nil {
                NavigationStack(path: model.signedOutPathBinding) {
                    WelcomeStep()
                        .navigationDestination(for: Route.self) { route in
                            destination(route)
                                .toolbar(.hidden, for: .navigationBar)
                        }
                        .toolbar(.hidden, for: .navigationBar)
                }
            } else {
                TabView(selection: Bindable(model).tab) {
                    tabStack(.home, title: model.t("common.home"), icon: "house") { HomeScreen() }
                    tabStack(.calendar, title: model.t("common.calendar"), icon: "calendar") { CalendarScreen() }
                    tabStack(.progress, title: model.t("common.progress"), icon: "chart.xyaxis.line") { ProgressScreen() }
                    tabStack(.profile, title: model.t("common.profile"), icon: "person") { ProfileScreen() }
                }
            }
        }
        .environment(\.palette, palette)
        .preferredColorScheme(palette.scheme)
        .tint(palette.accent)
        .background(palette.bg)
    }

    private func tabStack<Content: View>(_ id: TabID, title: String, icon: String, @ViewBuilder root: () -> Content) -> some View {
        NavigationStack(path: model.pathBinding(for: id)) {
            root()
                .navigationDestination(for: Route.self) { route in
                    destination(route)
                        .toolbar(.hidden, for: .navigationBar)
                        .toolbar(model.hidesTabBar ? .hidden : .visible, for: .tabBar)
                }
                .toolbar(.hidden, for: .navigationBar)
        }
        .tabItem { Label(title, systemImage: icon) }
        .tag(id)
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .onboarding(let step): OnboardingScreen(step: step)
        case .onboardingMode: ModeScreen()
        case .signup: SignupScreen()
        case .login: LoginScreen()
        case .magic: MagicScreen()
        case .callback(let provider): CallbackScreen(provider: provider)
        case .report: ReportScreen()
        case .calendarNew: ManualWorkoutScreen()
        case .workout(let id): WorkoutScreen(id: id)
        case .questionnaire(let id): QuestionnaireScreen(id: id)
        case .celebration(let id): CelebrationScreen(id: id)
        case .account: AccountScreen()
        case .modePlan: ModePlanScreen()
        case .estimate: EstimateScreen()
        case .physical: PhysicalScreen()
        case .gear: GearListScreen()
        case .gearNew: GearFormScreen(id: nil)
        case .gearDetail(let id): GearFormScreen(id: id)
        case .calibrate(let id): CalibrateScreen(id: id)
        case .products: ProductListScreen()
        case .productNew: ProductNewScreen()
        case .product(let id): ProductDetailScreen(id: id)
        case .connections: ConnectionsScreen()
        case .subscription: SubscriptionScreen()
        case .sweat(let id): SweatScreen(id: id)
        case .raceNew: RaceFormScreen(id: nil)
        case .raceEdit(let id): RaceFormScreen(id: id)
        case .strategy(let id): StrategyScreen(id: id)
        case .loading(let id, let day): LoadingScreen(id: id, day: day)
        case .breakfast(let id): BreakfastScreen(id: id)
        case .recovery(let raceId, let stageId): RecoveryScreen(raceId: raceId, stageId: stageId)
        }
    }
}

struct DevBar: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Menu {
                    ForEach(model.athletes) { athlete in
                        Button(athlete.name ?? athlete.athleteId) {
                            Task { try? await model.login(athlete.athleteId) }
                        }
                    }
                } label: {
                    Text("\(model.t("common.athlete")) · \(athleteLabel)")
                        .font(Typeface.body(12, weight: .bold))
                        .foregroundStyle(Brand.bone)
                }
                Menu {
                    Button("EN") { model.setLocale(.en) }
                    Button("ES") { model.setLocale(.es) }
                    Button("PT") { model.setLocale(.pt) }
                } label: {
                    Text(model.locale.rawValue.uppercased())
                        .font(Typeface.body(12, weight: .bold))
                        .foregroundStyle(Brand.bone)
                }
                Menu {
                    Button(model.t("common.system")) { model.setTheme(.system) }
                    Button(model.t("common.light")) { model.setTheme(.light) }
                    Button(model.t("common.dark")) { model.setTheme(.dark) }
                } label: {
                    Text(themeLabel)
                        .font(Typeface.body(12, weight: .bold))
                        .foregroundStyle(Brand.bone)
                }
                Spacer()
            }
            if Copy.draftLocales.contains(model.locale.rawValue) {
                Text(model.t("common.draft"))
                    .font(Typeface.body(11))
                    .foregroundStyle(Brand.bone)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.stage)
        .foregroundStyle(Brand.bone)
    }

    private var athleteLabel: String {
        if let id = model.athleteId, let athlete = model.athletes.first(where: { $0.athleteId == id }) {
            return athlete.name ?? id
        }
        return model.t("common.athlete")
    }

    private var themeLabel: String {
        switch model.theme {
        case .system: return model.t("common.system")
        case .light: return model.t("common.light")
        case .dark: return model.t("common.dark")
        }
    }
}
