import SwiftUI
import Foundation

struct ActionRecord: Identifiable, Codable {
    var id: TimeInterval {
        registered.timeIntervalSince1970
    }
    let registered: Date
    var side: Side
    var eventType: Event

    enum Side: String, CaseIterable, Codable, CustomStringConvertible {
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

        var description: String { rawValue }
    }

    enum Event: Codable, CustomStringConvertible {
        case goal
        case checkVar

        enum CodingKeys: String, CodingKey {
            case type
        }

        enum EventType: String, Codable {
            case goal
            case checkVar
        }

        var description: String {
            switch self {
            case .goal: return "Goal"
            case .checkVar: return "Check VAR"
            }
        }

        // Custom Encoding & Decoding because of enum with associated values not supported automatically
        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(description)
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            let str = try container.decode(String.self)
            switch str.lowercased() {
            case "goal": self = .goal
            case "check var", "checkvar": self = .checkVar
            default:
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown event type \(str)")
            }
        }
    }

    // Custom encoding to output `registered` as timestamp, `side` and `eventType` as readable strings
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(registered.timeIntervalSince1970, forKey: .registered)
        try container.encode(side.description, forKey: .side)
        try container.encode(eventType.description, forKey: .eventType)
    }

    // Custom decoding to match encoding for `registered` as timestamp and strings for side and event
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let ts = try container.decode(TimeInterval.self, forKey: .registered)
        registered = Date(timeIntervalSince1970: ts)
        let sideStr = try container.decode(String.self, forKey: .side)
        side = Side(rawValue: sideStr) ?? .neutral
        let eventStr = try container.decode(String.self, forKey: .eventType)
        switch eventStr.lowercased() {
        case "goal": eventType = .goal
        case "check var", "checkvar": eventType = .checkVar
        default: throw DecodingError.dataCorruptedError(forKey: .eventType, in: container, debugDescription: "Unknown event type \(eventStr)")
        }
    }

    enum CodingKeys: String, CodingKey {
        case registered, side, eventType
    }

    // Default initializer
    init(registered: Date = Date(), side: Side, eventType: Event) {
        self.registered = registered
        self.side = side
        self.eventType = eventType
    }

    var time: String {
        formattedUTCTime(from: registered)
    }
    func formattedUTCTime(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

// Example JSON encoding for array of ActionRecord
func encodeActionRecordsToJSON(_ records: [ActionRecord]) -> String? {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    do {
        let data = try encoder.encode(records)
        return String(data: data, encoding: .utf8)
    } catch {
        print("Encoding error: \(error)")
        return nil
    }
}

//struct ActionRecord: Identifiable, Decodable {
//    var id: TimeInterval {
//        registered.timeIntervalSince1970
//    }
//    let registered = Date()
//    var side: Side
//    var eventType: Event
//
//
//    enum Side: String, CaseIterable, Codable {
//        case home = "Home"
//        case away = "Away"
//        case neutral = "Neutral"
//
//        var color: String {
//            switch self {
//            case .home: return "blue"
//            case .away: return "red"
//            case .neutral: return "gray"
//            }
//        }
//    }
//
//    enum Event: Codable {
//        case goal
//        case checkVar
//    }
//
//    var time: String {
//        formattedUTCTime(from: registered)
//    }
//    func formattedUTCTime(from date: Date) -> String {
//        let formatter = DateFormatter()
//        formatter.dateFormat = "HH:mm:ss"
//        return formatter.string(from: date)
//    }
//}

struct LiveMatchNoteView: View {
    let teamLogos: (home: Image, away: Image)? = (Image(systemName: "dog.fill"), Image(systemName: "dog.fill"))
    @State var events: [ActionRecord] = []

    var body: some View {
        VStack(spacing: 0) {
            header
            tabs
            // Event Timeline
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(events) { action in
                        switch action.eventType {
                        case .goal:
                            HStack(alignment: .center, spacing: 0) {
                                ZStack {
                                    Color.clear.frame(maxWidth: .infinity)
                                    if action.side == .home {
                                        Text(action.time)
                                            .font(.system(size: 16, weight: .semibold))
                                    }
                                }
                                Image(systemName: "soccerball.circle.fill")
                                    .resizable()
                                    .frame(width: 20, height: 20)
                                ZStack {
                                    Color.clear.frame(maxWidth: .infinity)
                                    if action.side == .away {
                                        Text(action.time)
                                            .font(.system(size: 16, weight: .semibold))
                                    }
                                }
                            }.frame(height: 40)
                        case .checkVar:
                            HStack(alignment: .center, spacing: 0) {
                                ZStack {
                                    Color.clear.frame(maxWidth: .infinity)
                                    if action.side == .home {
                                        Text("\(action.time)")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(.yellow)
                                    }
                                }
                                Image(systemName: "lanyardcard.fill")
                                    .renderingMode(.template)
                                    .resizable()
                                    .frame(width: 15, height: 20)
                                    .scaledToFit()
                                    .foregroundColor(.yellow)
                                ZStack {
                                    Color.clear.frame(maxWidth: .infinity)
                                    if action.side == .away {
                                        Text("\(action.time)")
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundColor(.yellow)
                                    }
                                }
                            }.frame(height: 40)
                        }
                        Divider()
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .background(Color(.secondarySystemBackground))
    }

    // Header with teams, league, logos, date
    private var header: some View {
        VStack(spacing: 6) {
            Text("Camp Nou")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(.white500)
            Text(Date(), style: .time)
                .font(.caption2)
            HStack(spacing: 16) {
                VStack {
                    teamLogos?.home
                        .resizable()
                        .frame(width: 38, height: 38)
                    Text("Chấm hết 1")
                        .font(.headline)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 24) {
                        Image(systemName: "lanyardcard")
                            .resizable()
                            .frame(width: 20, height: 30)
                            .onTapGesture {
                                append(.init(side: .home, eventType: .checkVar))
                            }
                        Image(systemName: "figure.australian.football.circle.fill")
                            .resizable()
                            .frame(width: 30, height: 30)
                            .scaleEffect(x: -1, y: 1)
                            .onTapGesture {
                                append(.init(side: .home, eventType: .goal))
                            }
                            .onTapGesture(count: 3, perform: {
                                _ = events.popLast()
                            })
                    }
                    .padding(.top)
                }
                VStack {
                    Text(scoreLine(at: nil))
                        .font(.title)
                        .bold()
                    Text("Live")
                        .font(.caption2)
                        .fontWeight(.heavy)
                        .foregroundStyle(.red)
                }
                VStack {
                    teamLogos?.away
                        .resizable()
                        .frame(width: 38, height: 38)
                        .scaleEffect(x: -1, y: 1)
                    Text("Chấm hết 2")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                    HStack(spacing: 24) {
                        Image(systemName: "figure.australian.football.circle.fill")
                            .resizable()
                            .frame(width: 30, height: 30)
                            .onTapGesture {
                                append(.init(side: .away, eventType: .goal))
                            }
                            .onTapGesture(count: 3, perform: {
                                _ = events.popLast()
                            })

                        Image(systemName: "lanyardcard")
                            .resizable()
                            .frame(width: 20, height: 30)
                            .onTapGesture {
                                append(.init(side: .away, eventType: .checkVar))
                            }
                    }
                    .padding(.top)
                }
            }
            .padding(.vertical, 8)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    }

    private var tabs: some View {
        HStack(spacing: 32) {
            tabButton("Overview", selected: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(Color(.secondarySystemBackground))
    }

    private func tabButton(_ title: String, selected: Bool) -> some View {
        Text(title)
            .font(selected ? .headline : .subheadline)
            .foregroundStyle(selected ? .red : .primary)
            .padding(.vertical, 2)
            .overlay(
                Rectangle()
                    .frame(height: selected ? 2 : 0)
                    .foregroundColor(.red)
                    .padding(.top, 21),
                alignment: .bottom
            )
            .frame(maxWidth: .infinity)
    }

    private func timelineLabel(_ text: String) -> some View {
        HStack {
            Spacer()
            HStack(spacing: 4) {
                Image(systemName: "stop.circle.fill")
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.caption)
                    .bold()
            }
            Spacer()
        }
        .padding(6)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.vertical, 6)
    }

    // Maps MatchEvent to score string at time
    private func scoreLine(at minute: Int?) -> String {
        let goals = events.filter({ $0.eventType == .goal })
        let point = goals.filter { $0.side == .home }.count
        let point2 = goals.filter { $0.side == .away }.count
        return "\(point)-\(point2)"
    }

    private func append(_ event: ActionRecord) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
        events.append(event)

        if let json = encodeActionRecordsToJSON(events) {
            shared.contentJson = json
        }
    }
}

@Observable
class Shared {
    var contentJson = ""
}

let shared = Shared()

#Preview {
    LiveMatchNoteView()
}
