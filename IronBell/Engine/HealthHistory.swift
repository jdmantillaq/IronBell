import Foundation
import HealthKit
import SwiftData

/// Keeps a copy of the workout history in Apple Health.
///
/// Data inside the app is erased when IronBell is deleted, but workouts in Apple Health stay on
/// the iPhone. Every saved workout is written to Health with the full log stored as JSON in its
/// metadata, and on launch any workouts missing from the app are restored from Health.
@MainActor
enum HealthHistory {
    private static let store = HKHealthStore()
    /// Custom metadata key holding the JSON-encoded `WorkoutLogSnapshot`.
    private static let logKey = "IronBellWorkoutLog"

    private static let energyType = HKQuantityType(.activeEnergyBurned)
    private static let bodyMassType = HKQuantityType(.bodyMass)

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    /// Asks for permission to save workouts with their active energy, and to read workouts and
    /// body weight (for the calorie estimate). The system shows the sheet once per new data type
    /// (and again after a reinstall); later calls return immediately.
    @discardableResult
    static func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: [HKObjectType.workoutType(), energyType],
                                                 read: [HKObjectType.workoutType(), bodyMassType])
            return true
        } catch {
            return false
        }
    }

    /// The most recent body weight recorded in Health, in kilograms.
    static func latestBodyMassKg() async -> Double? {
        guard isAvailable else { return nil }
        let descriptor = HKSampleQueryDescriptor(predicates: [.quantitySample(type: bodyMassType)],
                                                 sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
                                                 limit: 1)
        guard let sample = try? await descriptor.result(for: store).first else { return nil }
        return sample.quantity.doubleValue(for: .gramUnit(with: .kilo))
    }

    /// Writes one log to Apple Health as a workout.
    static func save(_ snapshot: WorkoutLogSnapshot) async {
        guard isAvailable, await requestAccess(),
              store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized,
              let json = try? String(data: JSONEncoder().encode(snapshot), encoding: .utf8)
        else { return }

        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .functionalStrengthTraining
        configuration.locationType = .indoor

        let start = snapshot.date
        let end = start.addingTimeInterval(max(snapshot.durationSeconds, 1))
        let kilocalories: Double
        if let estimate = snapshot.estimatedActiveKcal {
            kilocalories = estimate
        } else if let effort = snapshot.metMinutes, effort > 0 {
            kilocalories = CalorieEstimator.kilocalories(metMinutes: effort, bodyMassKg: await latestBodyMassKg())
        } else {
            kilocalories = 0
        }

        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        do {
            try await builder.beginCollection(at: start)
            try await builder.addMetadata([
                HKMetadataKeyExternalUUID: snapshot.id.uuidString,
                HKMetadataKeyWorkoutBrandName: "IronBell · \(snapshot.workoutName)",
                logKey: json
            ])
            if kilocalories > 0, store.authorizationStatus(for: energyType) == .sharingAuthorized {
                let energy = HKQuantitySample(type: energyType,
                                              quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kilocalories),
                                              start: start, end: end)
                // A failure here shouldn't lose the workout itself.
                try? await builder.addSamples([energy])
            }
            try await builder.endCollection(at: end)
            _ = try await builder.finishWorkout()
        } catch {
            builder.discardWorkout()
        }
    }

    /// Removes a log's workout from Apple Health so it isn't restored later.
    static func delete(id: UUID) async {
        guard isAvailable else { return }
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForObjects(from: .default()),
            HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyExternalUUID,
                                        allowedValues: [id.uuidString])
        ])
        guard let workouts = try? await fetchWorkouts(matching: predicate), !workouts.isEmpty else { return }
        try? await store.delete(workouts)
    }

    /// Adds any IronBell workouts found in Apple Health that the app doesn't have yet.
    /// Returns the number of workouts restored.
    @discardableResult
    static func restore(into context: ModelContext) async -> Int {
        guard isAvailable, await requestAccess(),
              let workouts = try? await fetchWorkouts(matching: HKQuery.predicateForObjects(from: .default()))
        else { return 0 }

        let existing = Set((try? context.fetch(FetchDescriptor<WorkoutLog>()))?.map(\.id) ?? [])
        let decoder = JSONDecoder()
        var restored = 0
        for workout in workouts {
            guard let json = workout.metadata?[logKey] as? String,
                  let data = json.data(using: .utf8),
                  let snapshot = try? decoder.decode(WorkoutLogSnapshot.self, from: data),
                  !existing.contains(snapshot.id)
            else { continue }
            context.insert(WorkoutLog(snapshot: snapshot))
            restored += 1
        }
        if restored > 0 { try? context.save() }
        return restored
    }

    private static func fetchWorkouts(matching predicate: NSPredicate) async throws -> [HKWorkout] {
        let descriptor = HKSampleQueryDescriptor(predicates: [.workout(predicate)],
                                                 sortDescriptors: [SortDescriptor(\.startDate)])
        return try await descriptor.result(for: store)
    }
}
