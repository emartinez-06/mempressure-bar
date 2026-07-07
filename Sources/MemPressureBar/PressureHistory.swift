import Foundation

/// Fixed-capacity history of pressure samples, oldest first.
struct PressureHistory {
    let capacity: Int
    private(set) var samples: [PressureSample] = []

    init(capacity: Int) {
        self.capacity = capacity
    }

    mutating func append(_ sample: PressureSample) {
        samples.append(sample)
        if samples.count > capacity {
            samples.removeFirst(samples.count - capacity)
        }
    }
}
