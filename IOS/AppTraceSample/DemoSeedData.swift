import Foundation
import AppTrace

@MainActor
enum DemoSeedData {
    static let largeRequestTargetBytes = 256 * 1024
    static let largeResponseTargetBytes = 512 * 1024

    static let largeCatalogRequestHeaders: [String: String] = [
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Accept-Language": "en-US,en;q=0.9,bn;q=0.8",
        "Accept-Encoding": "gzip, deflate, br",
        "Authorization": "Bearer demo-large-catalog-token-abc123",
        "X-Api-Key": "pk_demo_large_catalog_987654",
        "X-Client-Platform": "ios",
        "X-Client-Version": "1.0.4-demo",
        "X-Client-Build": "20261231",
        "X-Device-Id": "dev-large-json-test-01",
        "X-Device-Model": "iPhone 16 Pro",
        "X-OS-Version": "iOS 18",
        "X-App-Locale": "en_US",
        "X-App-Timezone": "Asia/Dhaka",
        "X-Network-Type": "wifi",
        "X-Session-Id": "sess-9c8d7e6f-5a4b-3c2d",
        "X-Request-Id": "req-large-catalog-90210",
        "X-Correlation-Id": "corr-7f8a9b0c-1d2e-3f4a",
        "X-Idempotency-Key": "idem-catalog-sync-20261231",
        "X-Feature-Flags": "tree_v2,async_parse,lazy_headers",
    ]

    static let largeCatalogResponseHeaders: [String: String] = [
        "Content-Type": "application/json;charset=UTF-8",
        "X-Cache": "MISS",
        "X-Request-Id": "req-large-catalog-90210",
        "X-Correlation-Id": "corr-7f8a9b0c-1d2e-3f4a",
        "X-Trace-Id": "4bf92f3577b34da6a3ce929d0e0e4736",
        "X-Server-Region": "ap-southeast-1",
        "X-Edge-Pop": "SIN-04",
        "X-Backend-Cluster": "catalog-prod-blue",
        "X-Response-Time": "184ms",
        "X-RateLimit-Limit": "1000",
        "X-RateLimit-Remaining": "842",
        "Cache-Control": "private, max-age=60, must-revalidate",
        "ETag": "\"catalog-sha256-9a3f1c\"",
        "Strict-Transport-Security": "max-age=31536000; includeSubDomains",
        "X-Content-Type-Options": "nosniff",
        "X-Frame-Options": "DENY",
    ]

    static func buildLargeRequestPayloadJson() -> String {
        var json = #"{"batchId":"BATCH-SAMPLE-01","accountCode":"DEMO-1001","channel":"IOS_SAMPLE","tasks":["#
        var i = 0
        while json.utf8.count < largeRequestTargetBytes {
            i += 1
            if i > 1 { json.append(",") }
            let points = 10 + (i * 13) % 200
            let source = i % 3 == 0 ? "MOBILE" : "WEB"
            json.append(#"{"taskId":"TSK-\#(500000 + i)","owner":"user_\#(100 + (i % 50))","source":"\#(source)","category":"cat-\#(1 + (i % 12))","points":\#(points),"priority":\#(i % 4),"notes":"Sample task item #\#(i) generated locally by the AppTrace iOS demo app."}"#)
        }
        json.append(#"],"totalTasks":\#(i)}"#)
        return json
    }

    static func buildLargeCatalogJson() -> String {
        let cycles = ["weekly", "monthly", "quarterly", "annual"]
        var json = #"{"status":true,"generatedAt":"2026-12-31T10:15:00Z","currency":"USD","meta":{"page":1,"region":"us-east-1","cacheHit":false,"traceId":"tr-sample-0001"},"items":["#
        var i = 0
        while json.utf8.count < largeResponseTargetBytes {
            i += 1
            if i > 1 { json.append(",") }
            let available = i % 3 != 0
            let price = 19 + (i * 17) % 500
            let storageGb = 10 + (i * 5) % 500
            let seats = 1 + (i * 3) % 100
            let cycle = cycles[i % 4]
            json.append(#"{"id":"ITEM-\#(80000 + i)","sku":"DEMO-\#(i)","name":"Sample Plan #\#(i) (\#(storageGb)GB, \#(seats) seats)","category":"\#(i % 2 == 0 ? "team" : "starter")","price":\#(price),"available":\#(available),"billingCycle":"\#(cycle)","tags":["demo","sample","plan-\#(cycle)"]}"#)
        }
        json.append(#"],"totalCount":\#(i)}"#)
        return json
    }

    static func seedLocalDbAndPrefs() {
        // No-op in this build: AppTrace DB table registration APIs not available.
        print("[DemoSeedData] seedLocalDbAndPrefs: No-op on iOS build")
    }

    static func seedBackgroundJobs() {
        // No-op in this build: AppTrace background job APIs not available.
        print("[DemoSeedData] seedBackgroundJobs: No-op on iOS build")
    }
}
