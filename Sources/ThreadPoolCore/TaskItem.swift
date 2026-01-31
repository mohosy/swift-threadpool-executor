import Foundation

struct TaskItem {
    let id: Int
    let priority: Int
    let sequence: Int
    let enqueuedAtNs: UInt64
    let run: () -> Void
}
