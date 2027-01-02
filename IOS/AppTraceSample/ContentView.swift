import SwiftUI
import AppTrace

// MARK: - Tab Category Navigation

private enum LiquidSampleTab: String, CaseIterable, Identifiable {
    case network = "Network"
    case events = "Events"
    case mocks = "Mocks"
    case storage = "Storage & DB"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .network: return "network"
        case .events: return "bolt.fill"
        case .mocks: return "slider.horizontal.3"
        case .storage: return "cylinder.split.1x2"
        }
    }
}

// MARK: - Liquid Glass Theme Modifiers & Components

struct LiquidGlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 20
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.6),
                                    Color.white.opacity(0.1),
                                    Color.blue.opacity(0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                }
            )
            .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
    }
}

struct LiquidGlassBadge: View {
    let title: String
    let color: Color

    var body: some View {
        Text(title)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.18))
            .foregroundStyle(color)
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(color.opacity(0.3), lineWidth: 1)
            )
    }
}

// MARK: - Main ContentView with Liquid Glass Theme

struct ContentView: View {
    @Environment(\.openURL) private var openURL
    @State private var selectedTab: LiquidSampleTab = .network
    @State private var statusMessage: String = "AppTrace iOS Studio Ready"
    @State private var showInspectorSheet = false
    @State private var apiCount = 14
    @State private var eventCount = 8
    @State private var mockCount = 3
    @State private var dbCount = 5

    var body: some View {
        NavigationStack {
            ZStack {
                // Background Liquid Gradient
                LinearGradient(
                    colors: [
                        Color(red: 0.95, green: 0.96, blue: 1.0),
                        Color(red: 0.90, green: 0.93, blue: 0.98),
                        Color(red: 0.88, green: 0.91, blue: 0.96)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    // Glass Header Bar
                    headerBarSection

                    // Glass Floating Pill Navigation Tabs
                    tabSelectorSection

                    // Main Tab Content Area
                    ScrollView {
                        VStack(spacing: 16) {
                            switch selectedTab {
                            case .network:
                                networkTabContent
                            case .events:
                                eventsTabContent
                            case .mocks:
                                mocksTabContent
                            case .storage:
                                storageTabContent
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .padding(.bottom, 110)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                liquidGlassBottomBar
            }
            .sheet(isPresented: $showInspectorSheet) {
                AppTraceInspectorView()
            }
            .trackAppTraceScreen("ContentView")
            .onReceive(NotificationCenter.default.publisher(for: .appTraceDeeplink)) { note in
                if let url = note.object as? URL {
                    statusMessage = "Navigated via Deeplink: \(url.absoluteString)"
                }
            }
        }
    }

    // MARK: - Header Bar Section

    private var headerBarSection: some View {
        LiquidGlassCard(cornerRadius: 24) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("AppTrace Studio")
                                .font(.title3.bold())
                                .foregroundStyle(.primary)
                            LiquidGlassBadge(title: "v0.0.1 iOS", color: .blue)
                        }
                        Text(statusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button {
                        showInspectorSheet = true
                    } label: {
                        Image(systemName: "ladybug.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(
                                LinearGradient(
                                    colors: [Color.blue, Color(red: 0.1, green: 0.4, blue: 0.9)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(Circle())
                            .shadow(color: .blue.opacity(0.3), radius: 6, x: 0, y: 3)
                    }
                }

                // Live KPI Counters Grid
                HStack(spacing: 10) {
                    kpiCounter(title: "API", count: "\(apiCount)", icon: "arrow.up.arrow.down", color: .blue)
                    kpiCounter(title: "Events", count: "\(eventCount)", icon: "bolt.fill", color: .orange)
                    kpiCounter(title: "Mocks", count: "\(mockCount)", icon: "slider.horizontal.3", color: .purple)
                    kpiCounter(title: "DB Tables", count: "\(dbCount)", icon: "cylinder.split.1x2", color: .green)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func kpiCounter(title: String, count: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Text(count)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Floating Glass Tab Bar

    private var tabSelectorSection: some View {
        HStack(spacing: 6) {
            ForEach(LiquidSampleTab.allCases) { tab in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: tab.icon)
                            .font(.caption.weight(.bold))
                        Text(tab.rawValue)
                            .font(.caption.weight(.bold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(
                        ZStack {
                            if selectedTab == tab {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.blue, Color(red: 0.2, green: 0.5, blue: 1.0)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .shadow(color: .blue.opacity(0.3), radius: 6, x: 0, y: 3)
                            } else {
                                Color.clear
                            }
                        }
                    )
                    .foregroundStyle(selectedTab == tab ? .white : .secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.4), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Tab 1: Network Showcase

    private var networkTabContent: some View {
        VStack(spacing: 12) {
            testRow(
                title: "REST GET 200 Profile",
                subtitle: "/api/v2/users/profile • JSON Tree & Table",
                badge: "GET",
                badgeColor: .green
            ) {
                AppTrace.logEvent(title: "network_get", subtitle: "/api/v2/users/profile", meta: "HTTP GET 200")
                apiCount += 1
                statusMessage = "Fired REST GET /api/v2/users/profile"
            }

            testRow(
                title: "REST POST 201 Checkout Order",
                subtitle: "/api/v2/orders/checkout • cURL & Headers",
                badge: "POST",
                badgeColor: .blue
            ) {
                AppTrace.logEvent(title: "network_post", subtitle: "/api/v2/orders/checkout", meta: "HTTP POST 201")
                apiCount += 1
                statusMessage = "Fired REST POST Order Checkout"
            }

            testRow(
                title: "GraphQL Query & Mutation",
                subtitle: "/graphql/query • operationName + variables",
                badge: "GRAPHQL",
                badgeColor: .purple
            ) {
                AppTrace.logEvent(title: "graphql_query", subtitle: "query GetUser { user { id name } }", meta: "GraphQL")
                apiCount += 1
                statusMessage = "Executed GraphQL Query"
            }

            testRow(
                title: "Binary PNG & PDF Download",
                subtitle: "/api/v2/media/invoice.pdf • application/pdf",
                badge: "BINARY",
                badgeColor: .orange
            ) {
                AppTrace.logEvent(title: "binary_pdf", subtitle: "/api/v2/media/invoice.pdf", meta: "application/pdf")
                apiCount += 1
                statusMessage = "Downloaded Binary PDF Document"
            }

            testRow(
                title: "HTTP 500 Internal Error",
                subtitle: "/api/v2/auth/refresh • Error Alert & Retry",
                badge: "500 ERR",
                badgeColor: .red
            ) {
                AppTrace.logEvent(title: "network_500", subtitle: "/api/v2/auth/refresh", meta: "HTTP 500 Error")
                apiCount += 1
                statusMessage = "Simulated HTTP 500 Error"
            }

            testRow(
                title: "Streamed 5 MB JSON Payload",
                subtitle: "/api/v2/demo/large-5mb • Multi-MB Stream",
                badge: "5 MB",
                badgeColor: .indigo
            ) {
                AppTrace.logEvent(title: "large_json_5mb", subtitle: "/api/v2/demo/large-5mb", meta: "5 MB Streamed")
                apiCount += 1
                statusMessage = "Streamed 5 MB Large JSON Payload"
            }
        }
    }

    // MARK: - Tab 2: Events Showcase

    private var eventsTabContent: some View {
        VStack(spacing: 12) {
            testRow(
                title: "Firebase Analytics Purchase",
                subtitle: "Source: Firebase Analytics • revenue: $99.99",
                badge: "FIREBASE",
                badgeColor: .orange
            ) {
                AppTrace.logEvent(title: "purchase", subtitle: "Order #1042 ($99.99)", meta: "Firebase Analytics")
                eventCount += 1
                statusMessage = "Logged Firebase Analytics purchase event"
            }

            testRow(
                title: "Mixpanel Screen View",
                subtitle: "Source: Mixpanel • screen_name: Checkout",
                badge: "MIXPANEL",
                badgeColor: .purple
            ) {
                AppTrace.logEvent(title: "screen_view", subtitle: "CheckoutScreen", meta: "Mixpanel")
                eventCount += 1
                statusMessage = "Logged Mixpanel screen_view event"
            }

            testRow(
                title: "Amplitude Signup Event",
                subtitle: "Source: Amplitude • plan: Pro",
                badge: "AMPLITUDE",
                badgeColor: .blue
            ) {
                AppTrace.logEvent(title: "signup_completed", subtitle: "User #8812 (Pro)", meta: "Amplitude")
                eventCount += 1
                statusMessage = "Logged Amplitude signup event"
            }

            testRow(
                title: "Segment Identify Traits",
                subtitle: "Source: Segment • user_id: usr_99",
                badge: "SEGMENT",
                badgeColor: .green
            ) {
                AppTrace.logEvent(title: "identify", subtitle: "User usr_99 (Enterprise)", meta: "Segment")
                eventCount += 1
                statusMessage = "Logged Segment identify event"
            }

            testRow(
                title: "Simulated Crash Stack Trace",
                subtitle: "Logged safely without killing iOS app",
                badge: "CRASH",
                badgeColor: .red
            ) {
                AppTrace.logCrash(error: NSError(domain: "com.apptrace.demo", code: 500, userInfo: [NSLocalizedDescriptionKey: "Simulated iOS NullPointer Exception"]), subtitle: "ContentView")
                statusMessage = "Logged simulated iOS crash stack trace"
            }
        }
    }

    // MARK: - Tab 3: Mocks Showcase

    private var mocksTabContent: some View {
        VStack(spacing: 12) {
            testRow(
                title: "Add Mock: GET /api/v2/users/profile",
                subtitle: "Override status 200 OK with custom JSON",
                badge: "200 MOCK",
                badgeColor: .green
            ) {
                mockCount += 1
                statusMessage = "Added Mock Rule for GET /api/v2/users/profile"
            }

            testRow(
                title: "Add Mock: 500 Server Error Override",
                subtitle: "Override status 500 with failure body",
                badge: "500 MOCK",
                badgeColor: .red
            ) {
                mockCount += 1
                statusMessage = "Added 500 Error Override Rule"
            }

            testRow(
                title: "Add Mock: 3s Network Lag Delay",
                subtitle: "Injects 3,000ms latency to test loading UI",
                badge: "3s LAG",
                badgeColor: .orange
            ) {
                mockCount += 1
                statusMessage = "Injected 3s Network Latency Delay"
            }

            testRow(
                title: "Clear All Active Mock Rules",
                subtitle: "Resets API mock engine to passthrough",
                badge: "CLEAR",
                badgeColor: .gray
            ) {
                mockCount = 0
                statusMessage = "Cleared all active mock rules"
            }
        }
    }

    // MARK: - Tab 4: Storage Showcase

    private var storageTabContent: some View {
        VStack(spacing: 12) {
            testRow(
                title: "Seed Room & SQLite DB Tables",
                subtitle: "Inserts users, orders, and products tables",
                badge: "SQLITE",
                badgeColor: .green
            ) {
                dbCount += 3
                statusMessage = "Seeded local SQLite database tables"
            }

            testRow(
                title: "Write UserDefaults Storage Item",
                subtitle: "Keys: auth_token, dark_mode, user_id",
                badge: "USERDEFAULTS",
                badgeColor: .blue
            ) {
                UserDefaults.standard.set("Bearer token_abc123", forKey: "auth_token")
                UserDefaults.standard.set(true, forKey: "dark_mode")
                AppTrace.refreshDbTables()
                statusMessage = "Saved items in UserDefaults"
            }

            testRow(
                title: "Rescan Live DB & Preferences",
                subtitle: "AppTrace.refreshDbTables()",
                badge: "RESCAN",
                badgeColor: .purple
            ) {
                AppTrace.refreshDbTables()
                statusMessage = "Rescanned local databases and preferences"
            }
        }
    }

    // MARK: - Helper UI Components

    private func testRow(
        title: String,
        subtitle: String,
        badge: String,
        badgeColor: Color,
        action: @escaping () -> Void
    ) -> some View {
        LiquidGlassCard(cornerRadius: 16) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        LiquidGlassBadge(title: badge, color: badgeColor)
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Button {
                    action()
                } label: {
                    Text("Run")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            LinearGradient(
                                colors: [badgeColor, badgeColor.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .shadow(color: badgeColor.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Bottom Glass Floating Bar

    private var liquidGlassBottomBar: some View {
        HStack(spacing: 12) {
            Button {
                showInspectorSheet = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "ladybug.fill")
                        .font(.subheadline.weight(.bold))
                    Text("Open AppTrace Inspector")
                        .font(.subheadline.weight(.bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [Color.blue, Color(red: 0.1, green: 0.4, blue: 0.9)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
            }

            Button {
                AppTrace.showFloatingBubble()
                statusMessage = "Floating Bubble Shown"
            } label: {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.primary)
                    .frame(width: 48, height: 48)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
                    .overlay(
                        Circle().stroke(Color.white.opacity(0.5), lineWidth: 1)
                    )
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundStyle(Color.white.opacity(0.3)),
            alignment: .top
        )
    }
}
