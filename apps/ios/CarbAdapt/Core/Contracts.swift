import Foundation

struct UserDTO: Codable, Hashable {
    var id: String
    var email: String?
    var name: String?
    var locale: String
    var theme: String
    var timezone: String
    var mode: String?
    var briefingTimeLocal: String?
    var briefingDayBefore: Bool
    var deletedAt: String?
}

struct PhysicalDTO: Codable, Hashable {
    var weightKg: Double?
    var ftpW: Int?
    var sweatRateLPerH: Double?
    var sweatRateSource: String?
    var ghTolerance: Int?
    var maxHr: Int?
    var hrZones: JSONValue?
    var age: Int?
    var sex: String?
    var heightCm: Int?
    var fieldSources: JSONValue?
    var updatedAt: String?
}

struct SubscriptionDTO: Codable, Hashable {
    var status: String
}

struct MeResponse: Codable {
    var user: UserDTO
    var physical: PhysicalDTO?
    var subscription: SubscriptionDTO?
}

struct ConflictDTO: Codable, Hashable, Identifiable {
    var id: String
    var field: String
    var manualValue: JSONValue
    var syncedValue: JSONValue
    var provider: String
    var resolvedWith: String?
    var resolvedAt: String?
}

struct ConflictList: Codable { var conflicts: [ConflictDTO] }

struct ConnectionDTO: Codable, Hashable, Identifiable {
    var provider: String
    var status: String
    var externalUserId: String?
    var lastSyncAt: String?
    var scopes: String?
    var id: String { provider }
}

struct ConnectionList: Codable { var connections: [ConnectionDTO] }

struct CalibrationDTO: Codable, Hashable, Identifiable {
    var id: String
    var weightsG: JSONValue
    var mlPerSip: Double?
    var gPerSqueeze: Double?
    var validationsLeft: Int
    var createdAt: String?
}

struct ContainerDTO: Codable, Hashable, Identifiable {
    var id: String
    var type: String
    var name: String
    var colorHex: String?
    var capacityMl: Int
    var usualContent: String
    var createdAt: String?
    var calibrations: [CalibrationDTO]
}

struct ContainerList: Codable { var containers: [ContainerDTO] }
struct ContainerResponse: Codable { var container: ContainerDTO }

struct ProductDTO: Codable, Hashable, Identifiable {
    var id: String
    var type: String
    var name: String
    var brand: String?
    var servingG: Double?
    var scoopG: Double?
    var carbsG: Double
    var sodiumMg: Int?
    var caffeineMg: Int?
    var label: JSONValue?
    var favorite: Bool
    var source: String
    var createdAt: String?
    var deletedAt: String?
}

struct ProductList: Codable { var products: [ProductDTO] }
struct ProductResponse: Codable { var product: ProductDTO }

struct FuelingPlanDTO: Codable, Hashable {
    var id: String
    var workoutId: String
    var engineVersion: String
    var targetGPerH: Int?
    var totalCarbsG: Int
    var totalFluidMl: Int
    var totalSodiumMg: Int
    var schedule: JSONValue
    var carryList: JSONValue
    var userAdjusted: Bool
    var isCurrent: Bool
    var weather: JSONValue?
    var createdAt: String?
}

struct ActivityDTO: Codable, Hashable {
    var id: String
    var provider: String
    var externalId: String
    var dedupeGroup: String?
    var summary: JSONValue?
    var startAt: String?
    var durationMin: Int
}

struct WorkoutDTO: Codable, Hashable, Identifiable {
    var id: String
    var source: String
    var externalId: String?
    var sport: String
    var kind: String
    var workoutType: String?
    var name: String
    var plannedStart: String?
    var plannedDate: String?
    var durationMin: Int?
    var structure: JSONValue?
    var status: String
    var stageId: String?
    var needsIntake: Bool
    var activity: ActivityDTO?
    var fuelingPlan: FuelingPlanDTO?
}

struct WorkoutList: Codable { var workouts: [WorkoutDTO] }
struct WorkoutResponse: Codable { var workout: WorkoutDTO }

struct PostWorkoutLogDTO: Codable, Hashable {
    var id: String
    var workoutId: String
    var intakeCarbsG: Int?
    var intakeItems: JSONValue?
    var intakeTiming: JSONValue?
    var fluidMl: Int?
    var symptomUpper: String?
    var symptomLower: String?
    var symptomSystemic: String?
    var feeling: String?
    var containerWeighIns: JSONValue?
    var followedPrompts: Bool?
    var sipProposal: JSONValue?
    var sweatPostWeightKg: Double?
    var countsForPlan: Bool
    var ladderEligible: Bool
    var submittedAt: String?
}

struct FeedbackResponse: Codable { var log: PostWorkoutLogDTO? }

struct LadderStepDTO: Codable, Hashable, Identifiable {
    var id: String
    var index: Int
    var gh: Int
    var approxDate: String?
    var status: String
}

struct AdaptationDecisionDTO: Codable, Hashable, Identifiable {
    var id: String
    var outcome: String
    var fromGh: Int
    var toGh: Int
    var inputLogIds: JSONValue
    var reason: String?
    var engineVersion: String
    var createdAt: String?
}

struct GutPlanDTO: Codable, Hashable {
    var id: String
    var targetKind: String
    var raceId: String?
    var targetDate: String?
    var startGh: Int
    var goalGh: Int
    var defaultGh: Int?
    var tooFast: Bool
    var status: String
    var engineVersion: String
    var warningAbove120: Bool
    var steps: [LadderStepDTO]
    var decisions: [AdaptationDecisionDTO]
}

struct GutPlanResponse: Codable { var plan: GutPlanDTO? }

struct AchievementDTO: Codable, Hashable, Identifiable {
    var id: String
    var type: String
    var valueGh: Int
    var workoutId: String?
    var achievedAt: String?
    var celebratedAt: String?
}

struct AchievementList: Codable { var achievements: [AchievementDTO] }

struct ProgressSessionDTO: Codable, Hashable, Identifiable {
    var logId: String
    var workoutId: String
    var name: String
    var plannedDate: String?
    var intakeCarbsG: Int?
    var planCarbsG: Int?
    var symptomUpper: String?
    var symptomLower: String?
    var symptomSystemic: String?
    var countsForPlan: Bool
    var ladderEligible: Bool
    var engineVersion: String?
    var id: String { logId }
}

struct ProgressResponse: Codable {
    var toleratedGh: Int?
    var streak: Int
    var achievements: [AchievementDTO]
    var sessions: [ProgressSessionDTO]
}

struct SweatTestDTO: Codable, Hashable, Identifiable {
    var id: String
    var workoutId: String?
    var status: String
    var scheduledFor: String?
    var movedFrom: String?
    var preWeightKg: Double?
    var postWeightKg: Double?
    var fluidMl: Int?
    var urineMl: Int?
    var startedAt: String?
    var endedAt: String?
    var temperatureC: Double?
    var humidityPct: Int?
    var sweatRateLPerH: Double?
    var formula: String
}

struct SweatTestList: Codable { var sweatTests: [SweatTestDTO] }
struct SweatTestResponse: Codable { var sweatTest: SweatTestDTO }

struct AidStationDTO: Codable, Hashable, Identifiable {
    var id: String
    var kmMark: Double
    var hasWater: Bool
    var hasIsotonic: Bool
    var hasGels: Bool
    var stageId: String?
}

struct StageRecoveryDTO: Codable, Hashable, Identifiable {
    var id: String
    var stageId: String
    var gapCase: String
    var gapMin: Int?
    var carbsTargetG: Int
    var proteinTargetG: Int?
    var fluidTargetMl: Int?
    var sodiumTargetMg: Int?
    var sensitiveStomach: Bool
    var meals: JSONValue
    var engineVersion: String
}

struct StageDTO: Codable, Hashable, Identifiable {
    var id: String
    var index: Int
    var date: String?
    var startAt: String?
    var estimatedDurationMin: Int
    var type: String
    var distanceKm: Double?
    var elevationGainM: Int?
    var activityId: String?
    var arrivalAt: String?
    var arrivalSource: String?
    var aidStations: [AidStationDTO]
    var recovery: StageRecoveryDTO?
}

struct RaceStrategyDTO: Codable, Hashable, Identifiable {
    var id: String
    var refillPoints: JSONValue
    var description: String
    var carryList: JSONValue
    var chosen: Bool
}

struct LoadingDaySummaryDTO: Codable, Hashable, Identifiable {
    var id: String
    var day: String
    var date: String?
    var targetCarbsG: Int
    var isRehearsal: Bool
}

struct RehearsalDTO: Codable, Hashable, Identifiable {
    var id: String
    var date: String?
    var status: String
    var longRideWorkoutId: String?
    var dismissedAt: String?
}

struct RaceDTO: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var date: String?
    var startAt: String?
    var estimatedDurationMin: Int
    var type: String
    var distanceKm: Double?
    var elevationGainM: Int?
    var carbLoading: String
    var isMultiStage: Bool
    var stages: [StageDTO]
    var aidStations: [AidStationDTO]
    var strategies: [RaceStrategyDTO]
    var loadingDays: [LoadingDaySummaryDTO]
    var rehearsal: RehearsalDTO?
}

struct RaceList: Codable { var races: [RaceDTO] }
struct RaceResponse: Codable { var race: RaceDTO }
struct StageRecoveryResponse: Codable { var recovery: StageRecoveryDTO? }

struct LoadingDayDTO: Codable, Hashable {
    var id: String
    var day: String
    var date: String?
    var gPerKg: Double
    var targetCarbsG: Int
    var meals: JSONValue
}

struct LoadingDayResponse: Codable { var loadingDay: LoadingDayDTO }

struct BreakfastResponse: Codable {
    var engineVersion: String
    var derived: Bool
    var earlyStart: Bool
    var gPerKg: Double
    var carbsG: Int
    var fluidMl: Int
    var isotonicMl: Int
    var waterMl: Int
    var sodiumMg: Int
    var drinkSodiumMgPerL: Int
    var note: String
}

struct TodoDTO: Codable, Hashable, Identifiable {
    var id: String
    var type: String
    var tier: String
    var status: String
    var refType: String?
    var refId: String?
    var payload: JSONValue?
    var createdAt: String?
    var closedAt: String?
}

struct HomeCounts: Codable, Hashable {
    var openTodos: Int
    var products: Int
    var containers: Int
    var upcomingRaces: Int
}

struct HomeResponse: Codable {
    var user: UserDTO
    var physical: PhysicalDTO?
    var hero: WorkoutDTO?
    var sweatTest: SweatTestDTO?
    var todos: [TodoDTO]
    var counts: HomeCounts
}

struct DevAthleteDTO: Codable, Hashable, Identifiable {
    var athleteId: String
    var email: String?
    var name: String?
    var mode: String?
    var timezone: String
    var deletedAt: String?
    var id: String { athleteId }
}

struct DevAthleteList: Codable { var athletes: [DevAthleteDTO] }

struct DevLoginResponse: Codable {
    var token: String
    var user: UserDTO
}

struct HttpErrorBody: Codable {
    var error: String
    var message: String?
    var details: JSONValue?
}
