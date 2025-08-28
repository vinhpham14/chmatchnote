import SwiftUI
import Foundation

// MARK: - Models

struct Match: Identifiable, Codable {
    let id = UUID()
    var homeTeam: String
    var awayTeam: String
    var matchDate: Date
    var venue: String
    var events: [MatchEvent] = []
    var finalScore: Score?
    var createdAt: Date = Date()

    struct Score: Codable {
        var homeScore: Int
        var awayScore: Int
    }
}

struct MatchEvent: Identifiable, Codable {
    let id = UUID()
    var startTime: Date // UTC timestamp
    var endTime: Date   // UTC timestamp
    var eventType: EventType
    var team: Team
    var player: String?
    var description: String
    var needsCheck: Bool = false
    var createdAt: Date = Date()

    enum Team: String, CaseIterable, Codable {
        case home = "Home"
        case away = "Away"
        case neutral = "Neutral"

        var color: String {
            switch self {
            case .home: return "blue"
            case .away: return "red"
            case .neutral: return "gray"
            }
        }
    }

    enum EventType: String, CaseIterable, Codable {
        case goal = "⚽️ Goal"
        case assist = "🎯 Assist"
        case yellowCard = "🟨 Yellow Card"
        case redCard = "🟥 Red Card"
        case substitution = "🔄 Substitution"
        case corner = "📐 Corner"
        case offside = "🚩 Offside"
        case foul = "⚠️ Foul"
        case penalty = "🎯 Penalty"
        case saveGoalkeeper = "🧤 Save"
        case injury = "🏥 Injury"
        case timeout = "⏱️ Timeout"
        case general = "📝 General"

        var emoji: String {
            return String(rawValue.prefix(2))
        }

        var title: String {
            return String(rawValue.dropFirst(2))
        }
    }
}

// MARK: - Repository

protocol MatchRepositoryProtocol {
    func saveMatches(_ matches: [Match])
    func loadMatches() -> [Match]
    func addMatch(_ match: Match)
    func updateMatch(_ match: Match)
    func deleteMatch(id: UUID)
    func exportMatchEvents(matchId: UUID) -> Data?
    func exportAllMatches() -> Data?
}

class MatchRepository: MatchRepositoryProtocol {
    private let userDefaults = UserDefaults.standard
    private let matchesKey = "football_matches_v2"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
    }

    func saveMatches(_ matches: [Match]) {
        if let data = try? encoder.encode(matches) {
            userDefaults.set(data, forKey: matchesKey)
        }
    }

    func loadMatches() -> [Match] {
        guard let data = userDefaults.data(forKey: matchesKey),
              let matches = try? decoder.decode([Match].self, from: data) else {
            return []
        }
        return matches
    }

    func addMatch(_ match: Match) {
        var matches = loadMatches()
        matches.append(match)
        saveMatches(matches)
    }

    func updateMatch(_ match: Match) {
        var matches = loadMatches()
        if let index = matches.firstIndex(where: { $0.id == match.id }) {
            matches[index] = match
            saveMatches(matches)
        }
    }

    func deleteMatch(id: UUID) {
        var matches = loadMatches()
        matches.removeAll { $0.id == id }
        saveMatches(matches)
    }

    func exportMatchEvents(matchId: UUID) -> Data? {
        let matches = loadMatches()
        guard let match = matches.first(where: { $0.id == matchId }) else {
            return nil
        }

        let exportData = MatchExport(
            matchId: match.id,
            homeTeam: match.homeTeam,
            awayTeam: match.awayTeam,
            matchDate: match.matchDate,
            venue: match.venue,
            events: match.events,
            finalScore: match.finalScore
        )

        return try? encoder.encode(exportData)
    }

    func exportAllMatches() -> Data? {
        let matches = loadMatches()
        return try? encoder.encode(matches)
    }
}

struct MatchExport: Codable {
    let matchId: UUID
    let homeTeam: String
    let awayTeam: String
    let matchDate: Date
    let venue: String
    let events: [MatchEvent]
    let finalScore: Match.Score?
}

// MARK: - ViewModels

@Observable
class MatchListViewModel {
    private let repository: MatchRepositoryProtocol
    var matches: [Match] = []
    var isLoading = false

    init(repository: MatchRepositoryProtocol = MatchRepository()) {
        self.repository = repository
        loadMatches()
    }

    func loadMatches() {
        isLoading = true
        matches = repository.loadMatches().sorted { $0.matchDate > $1.matchDate }
        isLoading = false
    }

    func addMatch(_ match: Match) {
        repository.addMatch(match)
        loadMatches()
    }

    func deleteMatch(id: UUID) {
        repository.deleteMatch(id: id)
        loadMatches()
    }

    func exportAllMatches() -> Data? {
        return repository.exportAllMatches()
    }
}

@Observable
class MatchDetailViewModel {
    private let repository: MatchRepositoryProtocol
    var match: Match
    var isRecording = false
    var selectedTeam: MatchEvent.Team = .home
    var selectedEventType: MatchEvent.EventType = .general

    var quickPlayer: String = ""
    var quickDescription: String = ""
    var customStartTime: Date?
    var customEndTime: Date?

    init(match: Match, repository: MatchRepositoryProtocol = MatchRepository()) {
        self.match = match
        self.repository = repository
    }

    func startQuickEvent() {
        isRecording = true
        customStartTime = Date().addingTimeInterval(-15) // 15s ago
        customEndTime = Date()
    }

    func recordQuickEvent() {
        let now = Date()
        let startTime = customStartTime ?? now.addingTimeInterval(-15)
        let endTime = customEndTime ?? now

        let event = MatchEvent(
            startTime: startTime,
            endTime: endTime,
            eventType: selectedEventType,
            team: selectedTeam,
            player: quickPlayer.isEmpty ? nil : quickPlayer,
            description: quickDescription.isEmpty ? selectedEventType.title : quickDescription
        )

        match.events.append(event)
        match.events.sort { $0.startTime < $1.startTime }
        repository.updateMatch(match)
        clearQuickInput()
    }

    func deleteEvent(_ event: MatchEvent) {
        match.events.removeAll { $0.id == event.id }
        repository.updateMatch(match)
    }

    func toggleEventCheck(_ event: MatchEvent) {
        if let index = match.events.firstIndex(where: { $0.id == event.id }) {
            match.events[index].needsCheck.toggle()
            repository.updateMatch(match)
        }
    }

    func updateEvent(_ event: MatchEvent) {
        if let index = match.events.firstIndex(where: { $0.id == event.id }) {
            match.events[index] = event
            repository.updateMatch(match)
        }
    }

    private func clearQuickInput() {
        quickPlayer = ""
        quickDescription = ""
        customStartTime = nil
        customEndTime = nil
        isRecording = false
    }

    func exportEvents() -> Data? {
        return repository.exportMatchEvents(matchId: match.id)
    }
}

// MARK: - Views

struct HomePage: View {
    @State private var viewModel = MatchListViewModel()
    @State private var showingAddMatch = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.matches) { match in
                    NavigationLink(destination: MatchDetailView(match: match)) {
                        MatchRowView(match: match)
                    }
                }
                .onDelete(perform: deleteMatches)
            }
            .navigationTitle("Matches")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddMatch = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddMatch) {
                AddMatchView { newMatch in
                    viewModel.addMatch(newMatch)
                    showingAddMatch = false
                }
            }
            .refreshable {
                viewModel.loadMatches()
            }
        }
    }

    private func deleteMatches(offsets: IndexSet) {
        for index in offsets {
            viewModel.deleteMatch(id: viewModel.matches[index].id)
        }
    }
}

struct MatchRowView: View {
    let match: Match

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("\(match.homeTeam) vs \(match.awayTeam)")
                    .font(.headline)
                Spacer()
                if let score = match.finalScore {
                    Text("\(score.homeScore) - \(score.awayScore)")
                        .font(.title3)
                        .bold()
                }
            }
            Text(match.matchDate, style: .date)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct AddMatchView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var homeTeam: String = ""
    @State private var awayTeam: String = ""
    @State private var venue: String = ""
    @State private var matchDate: Date = Date()

    var onSave: (Match) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Teams") {
                    TextField("Home Team", text: $homeTeam)
                    TextField("Away Team", text: $awayTeam)
                }
                Section("Match Info") {
                    TextField("Venue", text: $venue)
                    DatePicker("Match Date", selection: $matchDate, displayedComponents: [.date, .hourAndMinute])
                }
            }
            .navigationTitle("Add New Match")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let newMatch = Match(
                            homeTeam: homeTeam,
                            awayTeam: awayTeam,
                            matchDate: matchDate,
                            venue: venue,
                            events: [],
                            finalScore: nil
                        )
                        onSave(newMatch)
                        dismiss()
                    }
                    .disabled(homeTeam.isEmpty || awayTeam.isEmpty)
                }
            }
        }
    }
}

struct MatchDetailView: View {
    @State private var viewModel: MatchDetailViewModel
    @State private var showingEventEditor = false
    @State private var selectedEvent: MatchEvent?
    @State private var showingExportSheet = false

    init(match: Match) {
        _viewModel = State(initialValue: MatchDetailViewModel(match: match))
    }

    var body: some View {
        VStack(spacing: 0) {
            quickRecordingPanel
                .padding()
                .background(.ultraThinMaterial)

            Divider()

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(viewModel.match.events) { event in
                        EventRowView(
                            event: event,
                            onDelete: { viewModel.deleteEvent(event) },
                            onToggleCheck: { viewModel.toggleEventCheck(event) },
                            onEdit: {
                                selectedEvent = event
                                showingEventEditor = true
                            }
                        )
                    }
                }
                .padding()
            }
        }
        .navigationTitle("\(viewModel.match.homeTeam) vs \(viewModel.match.awayTeam)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Export") {
                    showingExportSheet = true
                }
            }
        }
        .sheet(isPresented: $showingEventEditor) {
            if let event = selectedEvent {
                EventEditorView(event: event) { updatedEvent in
                    viewModel.updateEvent(updatedEvent)
                }
            }
        }
        .sheet(isPresented: $showingExportSheet) {
            ExportView(viewModel: viewModel)
        }
    }

    private var quickRecordingPanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Picker("Team", selection: $viewModel.selectedTeam) {
                    ForEach(MatchEvent.Team.allCases, id: \.self) { team in
                        Text(team.rawValue).tag(team)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Event", selection: $viewModel.selectedEventType) {
                    ForEach(MatchEvent.EventType.allCases, id: \.self) { type in
                        Text(type.emoji).tag(type)
                    }
                }
                .pickerStyle(.menu)
            }

            HStack(spacing: 8) {
                TextField("Player", text: $viewModel.quickPlayer)
                    .textFieldStyle(.roundedBorder)

                TextField("Description", text: $viewModel.quickDescription)
                    .textFieldStyle(.roundedBorder)
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start Time")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    DatePicker("", selection: Binding(
                        get: { viewModel.customStartTime ?? Date().addingTimeInterval(-15) },
                        set: { viewModel.customStartTime = $0 }
                    ), displayedComponents: [.hourAndMinute])
                    .labelsHidden()
                    .scaleEffect(0.9)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("End Time")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    DatePicker("", selection: Binding(
                        get: { viewModel.customEndTime ?? Date() },
                        set: { viewModel.customEndTime = $0 }
                    ), displayedComponents: [.hourAndMinute])
                    .labelsHidden()
                    .scaleEffect(0.9)
                }

                Spacer()

                Button(action: viewModel.recordQuickEvent) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Record")
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
    }
}

struct EventRowView: View {
    let event: MatchEvent
    let onDelete: () -> Void
    let onToggleCheck: () -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(event.startTime, style: .time)
                    .font(.caption)
                    .fontWeight(.medium)
                Text("→")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(event.endTime, style: .time)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .frame(width: 60)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(event.eventType.emoji)
                        .font(.title2)

                    Text(event.eventType.title)
                        .font(.headline)

                    Spacer()

                    Circle()
                        .fill(Color(event.team.color))
                        .frame(width: 12, height: 12)
                }

                if let player = event.player {
                    Text(player)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }

                Text(event.description)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(spacing: 8) {
                Button(action: onToggleCheck) {
                    Image(systemName: event.needsCheck ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(event.needsCheck ? .orange : .secondary)
                }

                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .foregroundStyle(.blue)
                }

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundStyle(.red)
                }
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(event.needsCheck ? Color.orange.opacity(0.1) : Color.clear)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(event.needsCheck ? Color.orange : Color.clear, lineWidth: 1)
        )
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

struct EventEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State var event: MatchEvent
    var onSave: (MatchEvent) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Event Info") {
                    Picker("Team", selection: $event.team) {
                        ForEach(MatchEvent.Team.allCases, id: \.self) { team in
                            Text(team.rawValue).tag(team)
                        }
                    }
                    Picker("Type", selection: $event.eventType) {
                        ForEach(MatchEvent.EventType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    TextField("Player", text: Binding($event.player, replacingNilWith: ""))
                    TextField("Description", text: $event.description)
                }

                Section("Timing") {
                    DatePicker("Start Time", selection: $event.startTime)
                    DatePicker("End Time", selection: $event.endTime)
                }

                Section {
                    Toggle("Needs Check", isOn: $event.needsCheck)
                }
            }
            .navigationTitle("Edit Event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(event)
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ExportView: View {
    let viewModel: MatchDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingShareSheet = false
    @State private var exportData: Data?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Export Match Data")
                    .font(.title2)
                    .fontWeight(.bold)

                VStack(spacing: 16) {
                    exportOptionView(
                        title: "Export Events as JSON",
                        description: "Export all match events with UTC timestamps",
                        action: exportEvents
                    )

                    exportOptionView(
                        title: "Export Match Summary",
                        description: "Export match info and statistics",
                        action: exportSummary
                    )
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Export")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showingShareSheet) {
            if let data = exportData {
                ShareSheet(items: [data])
            }
        }
    }

    private func exportOptionView(title: String, description: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private func exportEvents() {
        exportData = viewModel.exportEvents()
        showingShareSheet = true
    }

    private func exportSummary() {
        let summary = [
            "match": viewModel.match.homeTeam + " vs " + viewModel.match.awayTeam,
            "events_count": "\(viewModel.match.events.count)",
            "export_timestamp": ISO8601DateFormatter().string(from: Date())
        ]

        exportData = try? JSONSerialization.data(withJSONObject: summary, options: .prettyPrinted)
        showingShareSheet = true
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

extension Binding where Value == String {
    /// Helper to bind optional string to nonoptional with default
    init(_ source: Binding<String?>, replacingNilWith nilReplacement: String) {
        self.init(
            get: { source.wrappedValue ?? nilReplacement },
            set: { source.wrappedValue = $0 }
        )
    }
}
