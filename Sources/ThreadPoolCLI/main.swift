import Foundation
import ThreadPoolCore

struct CLIConfig {
    var workers: Int = max(2, ProcessInfo.processInfo.activeProcessorCount)
    var jobs: Int = 24
    var policy: SchedulingPolicy = .fifo
    var minDurationMs: Int = 40
    var maxDurationMs: Int = 160
    var seed: UInt64 = UInt64(Date().timeIntervalSince1970)
    var verbose: Bool = false

    static func usage() -> String {
        return """
        swift-threadpool-executor
        ------------------------
        Simulates a thread pool executing synthetic jobs.

        Usage:
          threadpool [options]

        Options:
          --workers <n>        Number of worker threads (default: CPU cores)
          --jobs <n>           Number of jobs to enqueue (default: 24)
          --policy <fifo|priority>
                              Scheduling policy (default: fifo)
          --min-duration <ms>  Minimum job duration in ms (default: 40)
          --max-duration <ms>  Maximum job duration in ms (default: 160)
          --seed <n>           RNG seed for reproducible runs
          --verbose            Print per-task execution logs
          --help               Show this help
        """
    }

    static func parse() -> CLIConfig {
        var config = CLIConfig()
        let args = CommandLine.arguments
        var index = 1
        while index < args.count {
            let arg = args[index]
            switch arg {
            case "--workers":
                index += 1
                if let value = intArg(args, index) {
                    config.workers = max(value, 1)
                }
            case "--jobs":
                index += 1
                if let value = intArg(args, index) {
                    config.jobs = max(value, 1)
                }
            case "--policy":
                index += 1
                if let raw = stringArg(args, index), let policy = SchedulingPolicy(rawValue: raw) {
                    config.policy = policy
                }
            case "--min-duration":
                index += 1
                if let value = intArg(args, index) {
                    config.minDurationMs = max(value, 1)
                }
            case "--max-duration":
                index += 1
                if let value = intArg(args, index) {
                    config.maxDurationMs = max(value, 1)
                }
            case "--seed":
                index += 1
                if let value = uintArg(args, index) {
                    config.seed = value
                }
            case "--verbose":
                config.verbose = true
            case "--help":
                print(usage())
                exit(0)
            default:
                print("Unknown argument: \(arg)\n")
                print(usage())
                exit(1)
            }
            index += 1
        }

        if config.minDurationMs > config.maxDurationMs {
            swap(&config.minDurationMs, &config.maxDurationMs)
        }

        return config
    }

    private static func intArg(_ args: [String], _ index: Int) -> Int? {
        guard index < args.count else { return nil }
        return Int(args[index])
    }

    private static func uintArg(_ args: [String], _ index: Int) -> UInt64? {
        guard index < args.count else { return nil }
        return UInt64(args[index])
    }

    private static func stringArg(_ args: [String], _ index: Int) -> String? {
        guard index < args.count else { return nil }
        return args[index]
    }
}

struct LCG {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x1234abcd : seed
    }

    mutating func next() -> UInt64 {
        state = 2862933555777941757 &* state &+ 3037000493
        return state
    }

    mutating func nextInt(in range: ClosedRange<Int>) -> Int {
        let span = UInt64(range.upperBound - range.lowerBound + 1)
        return range.lowerBound + Int(next() % span)
    }
}

final class Output {
    static let lock = NSLock()

    static func log(_ message: String) {
        lock.lock()
        print(message)
        lock.unlock()
    }
}

let config = CLIConfig.parse()
var rng = LCG(seed: config.seed)
let pool = ThreadPool(workerCount: config.workers, policy: config.policy)

Output.log("Starting run with \(config.workers) workers, \(config.jobs) jobs, policy=\(config.policy.rawValue)")

let startNs = DispatchTime.now().uptimeNanoseconds
var handles: [TaskHandle<Int>] = []

for jobId in 1...config.jobs {
    let duration = rng.nextInt(in: config.minDurationMs...config.maxDurationMs)
    let priority = config.policy == .priority ? rng.nextInt(in: 0...9) : 0

    if config.verbose {
        Output.log("Enqueue job \(jobId) | duration=\(duration)ms | priority=\(priority)")
    }

    let handle = pool.submit(priority: priority) {
        if config.verbose {
            Output.log("Start job \(jobId) on \(Thread.current.name ?? "worker")")
        }
        Thread.sleep(forTimeInterval: Double(duration) / 1000.0)
        if config.verbose {
            Output.log("Finish job \(jobId)")
        }
        return duration
    }

    handles.append(handle)
}

var totalWorkMs = 0
for handle in handles {
    if let duration = try? handle.wait() {
        totalWorkMs += duration
    }
}

pool.shutdown()
let elapsedMs = Double(DispatchTime.now().uptimeNanoseconds - startNs) / 1_000_000.0
let metrics = pool.snapshot()
let utilization = elapsedMs == 0 ? 0 : Double(totalWorkMs) / elapsedMs

print("")
print("Run summary")
print("-----------")
print("Total work:     \(totalWorkMs) ms")
print(String(format: "Elapsed time:   %.2f ms", elapsedMs))
print("Throughput:     \(metrics.completed) jobs")
print(String(format: "Avg latency:    %.2f ms", metrics.averageLatencyMs))
print(String(format: "Utilization:    %.2fx", utilization))
