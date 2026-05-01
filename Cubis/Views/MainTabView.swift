import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var lang: LanguageManager
    @EnvironmentObject private var deepLinks: DeepLinkManager
    
    @State private var selectedTab: TabItem? = .portal
    @State private var showCafeteria = false
    @Environment(\.horizontalSizeClass) var sizeClass
    
    enum TabItem: String, CaseIterable, Identifiable, Hashable {
        case portal, program, attendance, transcript, map
        var id: String { self.rawValue }
        
        var label: String {
            switch self {
            case .portal: return "tab_portal"
            case .program: return "tab_program"
            case .attendance: return "tab_attendance"
            case .transcript: return "tab_transcript"
            case .map: return "tab_map"
            }
        }
        
        var icon: String {
            switch self {
            case .portal: return "graduationcap.fill"
            case .program: return "calendar"
            case .attendance: return "clock.badge.exclamationmark"
            case .transcript: return "text.document"
            case .map: return "map.fill"
            }
        }
    }
    
    var body: some View {
        Group {
            if sizeClass == .regular {
                NavigationSplitView {
                    List(selection: $selectedTab) {
                        ForEach(TabItem.allCases) { item in
                            NavigationLink(value: item) {
                                Label(lang.s(item.label), systemImage: item.icon)
                            }
                        }
                    }
                    .navigationTitle("Cubis")
                } detail: {
                    if let selectedTab = selectedTab {
                        destinationView(for: selectedTab)
                    } else {
                        destinationView(for: .portal)
                    }
                }
            } else {
                TabView(selection: Binding(
                    get: { selectedTab ?? .portal },
                    set: { selectedTab = $0 }
                )) {
                    ForEach(TabItem.allCases) { item in
                        destinationView(for: item)
                            .tabItem {
                                Label(lang.s(item.label), systemImage: item.icon)
                            }
                            .tag(item)
                    }
                }
                .accentColor(Theme.cuGreen)
            }
        }
        .sheet(isPresented: $showCafeteria) {
            CafeteriaView()
        }
        .onAppear {
            handlePendingDestination(deepLinks.pendingDestination)
        }
        .onChange(of: deepLinks.pendingDestination) { _, destination in
            handlePendingDestination(destination)
        }
    }
    
    @ViewBuilder
    private func destinationView(for item: TabItem) -> some View {
        switch item {
        case .portal: DashboardView()
        case .program: ScheduleView()
        case .attendance: AttendanceView()
        case .transcript: TranscriptView()
        case .map: CampusMapView()
        }
    }

    private func handlePendingDestination(_ destination: DeepLinkManager.Destination?) {
        guard let destination else { return }

        switch destination {
        case .cafeteria:
            showCafeteria = true
        case .schedule:
            selectedTab = .program
        }

        deepLinks.clearDestination()
    }
}

#Preview {
    MainTabView()
        .environmentObject(LanguageManager.shared)
}
