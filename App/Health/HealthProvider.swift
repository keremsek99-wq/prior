import Foundation
import HealthKit
import PriorCore

protocol HealthProvider {
    func requestAccess() async
    /// Sum of the metric between two dates, or nil if it could not be read.
    func total(_ metric: Metric, from start: Date, to end: Date) async -> Double?
}

/// Read-only HealthKit access: steps, exercise minutes, walking distance.
final class HealthKitProvider: HealthProvider {
    private let store = HKHealthStore()

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private func quantityType(_ metric: Metric) -> HKQuantityType {
        switch metric {
        case .steps: return HKQuantityType(.stepCount)
        case .exerciseMinutes: return HKQuantityType(.appleExerciseTime)
        case .distanceKm: return HKQuantityType(.distanceWalkingRunning)
        }
    }

    private func unit(_ metric: Metric) -> HKUnit {
        switch metric {
        case .steps: return .count()
        case .exerciseMinutes: return .minute()
        case .distanceKm: return .meterUnit(with: .kilo)
        }
    }

    func requestAccess() async {
        let types = Set(Metric.allCases.map { quantityType($0) as HKObjectType })
        try? await store.requestAuthorization(toShare: [], read: types)
    }

    func total(_ metric: Metric, from start: Date, to end: Date) async -> Double? {
        let sampleType = quantityType(metric)
        let sampleUnit = unit(metric)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: sampleType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, _ in
                continuation.resume(returning: statistics?.sumQuantity()?.doubleValue(for: sampleUnit))
            }
            store.execute(query)
        }
    }
}

/// Fixed values for demo mode and for devices without HealthKit.
struct MockHealthProvider: HealthProvider {
    var values: [Metric: Double] = [.steps: 7412, .exerciseMinutes: 24, .distanceKm: 5.2]

    func requestAccess() async {}

    func total(_ metric: Metric, from start: Date, to end: Date) async -> Double? {
        values[metric]
    }
}
