# swift-threadpool-executor

![Swift](https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-macOS%2012%2B-blue)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)

A from-scratch thread pool and scheduler in Swift, featuring a blocking task queue, binary-heap priority scheduling, and a small CLI to simulate real workloads. Built to demonstrate concurrency fundamentals, queueing theory basics, and clean modular architecture.

## Demo

```bash
swift build -c release
.build/release/threadpool --workers 4 --jobs 24 --policy priority --min-duration 20 --max-duration 120 --seed 42
```

Example output:

```
Starting run with 4 workers, 24 jobs, policy=priority

Run summary
-----------
Total work:     1730 ms
Elapsed time:   486.33 ms
Throughput:     24 jobs
Avg latency:    84.22 ms
Utilization:    3.56x
```

## Why this is interesting

- Implements a **blocking queue** with `NSCondition` (no busy waiting)
- Uses a **binary heap** priority queue for O(log n) task scheduling
- Tracks **latency metrics** to reason about throughput and utilization
- Clean separation between **core library** and **CLI runner**

## Architecture

```
ThreadPoolCLI
   │
   ▼
ThreadPoolCore
   ├─ ThreadPool (workers + lifecycle)
   ├─ BlockingTaskQueue (condition variable)
   ├─ FIFOQueue (ring-buffer style)
   └─ PriorityQueue (binary heap)
```

### Scheduling policies
- **FIFO**: O(1) enqueue/dequeue (amortized)
- **Priority**: O(log n) enqueue/dequeue via binary heap

### Concurrency model
- Fixed number of worker threads
- Tasks pulled from a blocking queue
- Each task returns a `TaskHandle` (future) for completion + error handling

## Complexity

- FIFO enqueue/dequeue: **O(1)** amortized
- Priority enqueue/dequeue: **O(log n)**
- Worker loop: **O(1)** task acquisition (plus queue wait)

## Project structure

```
Sources/
  ThreadPoolCore/
    ThreadPool.swift
    BlockingTaskQueue.swift
    FIFOQueue.swift
    PriorityQueue.swift
    TaskHandle.swift
    Metrics.swift
  ThreadPoolCLI/
    main.swift
Tests/
  ThreadPoolCoreTests/
```

## Build & run

```bash
swift build
.build/debug/threadpool --help
```

## Run tests

```bash
swift test
```

## CLI options

```
--workers <n>         Number of worker threads
--jobs <n>            Number of jobs to enqueue
--policy <fifo|priority>
--min-duration <ms>   Minimum job duration in ms
--max-duration <ms>   Maximum job duration in ms
--seed <n>            RNG seed
--verbose             Per-task logs
```

## Notes

- No external dependencies
- Designed for readability and interview-style discussion

## Author

Mo Shirmohammadi
- GitHub: https://github.com/mohosy
- LinkedIn: https://www.linkedin.com/in/mohosy
