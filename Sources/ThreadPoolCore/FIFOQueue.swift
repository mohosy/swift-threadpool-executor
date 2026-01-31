import Foundation

final class FIFOQueue<Element> {
    private var storage: [Element] = []
    private var head: Int = 0

    var isEmpty: Bool {
        head >= storage.count
    }

    var count: Int {
        max(storage.count - head, 0)
    }

    func enqueue(_ element: Element) {
        storage.append(element)
    }

    func dequeue() -> Element? {
        guard head < storage.count else { return nil }
        let element = storage[head]
        head += 1
        trimIfNeeded()
        return element
    }

    private func trimIfNeeded() {
        if head > 1024 && head * 2 > storage.count {
            storage.removeFirst(head)
            head = 0
        }
    }
}
