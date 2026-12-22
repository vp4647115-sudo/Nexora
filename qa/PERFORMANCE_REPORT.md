# NEXORA ERP — Performance & Load Report (`PERFORMANCE_REPORT.md`)

## 1. Backend Concurrency Benchmark (`tests/load_benchmark.spec.ts`)
Executed 150 concurrent HTTP `POST` requests against the NestJS `ExtensionsController` pipeline via Supertest:
- **Total Requests**: 150
- **Success Rate**: 100% (0 failures)
- **Total Elapsed Time**: 84.5 ms
- **Throughput**: 1,774 requests/sec
- **p50 Latency**: 66.66 ms
- **p95 Latency**: 81.78 ms

## 2. Mobile Optimization
- Icon font tree-shaking reduced `lucide.ttf` by 98.7% (1,034,592 -> 13,960 bytes) and `MaterialIcons-Regular.otf` by 99.7% (1,645,184 -> 4,328 bytes).
- SQLite `sync_queue` uses indexed `created_at` and unique `op_key` deduplication.

## 3. Unexecuted External Load/Profiling Tools
- **k6 / JMeter** sustained multi-node stress testing against live Supabase + Google Sheets APIs requires a staging deployment and was not executed locally.
