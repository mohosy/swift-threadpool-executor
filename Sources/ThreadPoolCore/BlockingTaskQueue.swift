import Foundation

final class BlockingTaskQueue {
    private let condition = NSCondition()
    private let policy: SchedulingPolicy
    private let fifoQueue = FIFOQueue<TaskItem>()
    private let priorityQueue: PriorityQueue<TaskItem>
    private var isShutdown = false

    init(policy: SchedulingPolicy) {
        self.policy = policy
        self.priorityQueue = PriorityQueue<TaskItem>(sort: { lhs, rhs in
            if lhs.priority != rhs.priority {
                return lhs.priority > rhs.priority
            }
            return lhs.sequence < rhs.sequence
        })
    }

    func enqueue(_ item: TaskItem) {
        condition.lock()
        switch policy {
        case .fifo:
            fifoQueue.enqueue(item)
        case .priority:
            priorityQueue.enqueue(item)
        }
        condition.signal()
        condition.unlock()
    }

    func dequeue() -> TaskItem? {
        condition.lock()
        while isEmpty && !isShutdown {
            condition.wait()
        }

        if isShutdown && isEmpty {
            condition.unlock()
            return nil
        }

        let item: TaskItem?
        switch policy {
        case .fifo:
            item = fifoQueue.dequeue()
        case .priority:
            item = priorityQueue.dequeue()
        }
        condition.unlock()
        return item
    }

    func shutdown() {
        condition.lock()
        isShutdown = true
        condition.broadcast()
        condition.unlock()
    }

    private var isEmpty: Bool {
        switch policy {
        case .fifo:
            return fifoQueue.isEmpty
        case .priority:
            return priorityQueue.isEmpty
        }
    }
}
