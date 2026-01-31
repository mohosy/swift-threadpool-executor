import XCTest
@testable import ThreadPoolCore

final class ThreadPoolCoreTests: XCTestCase {
    func testPriorityQueueOrderingWithSingleWorker() throws {
        let pool = ThreadPool(workerCount: 1, policy: .priority)
        var order: [Int] = []
        let lock = NSLock()

        let handles: [TaskHandle<Void>] = [
            pool.submit(priority: 1) {
                lock.lock(); order.append(1); lock.unlock()
            },
            pool.submit(priority: 5) {
                lock.lock(); order.append(5); lock.unlock()
            },
            pool.submit(priority: 3) {
                lock.lock(); order.append(3); lock.unlock()
            }
        ]

        for handle in handles {
            _ = try handle.wait()
        }
        pool.shutdown()

        XCTAssertEqual(order, [5, 3, 1])
    }

    func testThreadPoolExecutesAllJobs() throws {
        let pool = ThreadPool(workerCount: 3, policy: .fifo)
        let count = 50
        let lock = NSLock()
        var sum = 0

        let handles = (0..<count).map { value in
            pool.submit {
                lock.lock()
                sum += value
                lock.unlock()
            }
        }

        for handle in handles {
            _ = try handle.wait()
        }
        pool.shutdown()

        let expected = (0..<count).reduce(0, +)
        XCTAssertEqual(sum, expected)
    }
}
