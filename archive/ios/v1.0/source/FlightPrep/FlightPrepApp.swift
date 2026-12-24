import SwiftUI
import UIKit

@main
struct FlightPrepApp: App {
    var body: some Scene {
        WindowGroup { FlightPrepView() }
    }
}

struct FlightStage: Identifiable {
    var id: String { title }
    let title: String
    let symbol: String
    let start: Date
    let end: Date
    var minutes: Int { Int(end.timeIntervalSince(start) / 60) }
}

enum FlightCalendar {
    static func stages(departure: Date, taxi: Int, boarding: Int, security: Int, uber: Int, includeTaxi: Bool) -> [FlightStage] {
        let boardingEnd = departure.addingTimeInterval(-Double(taxi) * 60)
        let boardingStart = boardingEnd.addingTimeInterval(-Double(boarding) * 60)
        let securityStart = boardingStart.addingTimeInterval(-Double(security) * 60)
        let uberStart = securityStart.addingTimeInterval(-Double(uber) * 60)
        var result = [
            FlightStage(title: "Uber to Airport", symbol: "car", start: uberStart, end: securityStart),
            FlightStage(title: "Check-In/Security", symbol: "checkmark.shield", start: securityStart, end: boardingStart),
            FlightStage(title: "Boarding", symbol: "airplane", start: boardingStart, end: boardingEnd)
        ]
        if includeTaxi {
            result.append(FlightStage(title: "Taxi / Departure Buffer", symbol: "clock", start: boardingEnd, end: departure))
        }
        return result.filter { $0.end > $0.start }
    }

    static func ics(_ stages: [FlightStage], now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        var lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Flight Prep//Calendar Export//EN", "CALSCALE:GREGORIAN"]
        for stage in stages {
            lines += [
                "BEGIN:VEVENT", "UID:\(UUID().uuidString)@flightprep.local",
                "DTSTAMP:\(formatter.string(from: now))",
                "DTSTART:\(formatter.string(from: stage.start))",
                "DTEND:\(formatter.string(from: stage.end))",
                "SUMMARY:\(stage.title)", "END:VEVENT"
            ]
        }
        lines.append("END:VCALENDAR")
        return lines.joined(separator: "\r\n") + "\r\n"
    }
}

struct ExportItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct FlightPrepView: View {
    @State private var departure = Date()
    @State private var zoneID = TimeZone.current.identifier
    @State private var selectingZone = false
    @State private var zoneSearch = ""
    @AppStorage("taxiMinutes") private var taxi = "15"
    @AppStorage("boardingMinutes") private var boarding = "30"
    @AppStorage("securityMinutes") private var security = "30"
    @AppStorage("uberMinutes") private var uber = "30"
    @AppStorage("includeTaxi") private var includeTaxi = false
    @State private var exportItem: ExportItem?
    @State private var error: String?
    @FocusState private var editingDuration: String?

    private var zone: TimeZone { TimeZone(identifier: zoneID) ?? .current }
    private var values: [Int]? {
        let raw = [taxi, boarding, security, uber]
        let parsed = raw.compactMap { Int($0) }
        guard parsed.count == raw.count, parsed.allSatisfy({ (0...1440).contains($0) }), parsed[1] > 0 else { return nil }
        return parsed
    }
    private var preciseDeparture: Date {
        // The picker displays minutes; discard hidden seconds from its initial Date.
        Date(timeIntervalSince1970: floor(departure.timeIntervalSince1970 / 60) * 60)
    }
    private var stages: [FlightStage] {
        guard let v = values else { return [] }
        return FlightCalendar.stages(departure: preciseDeparture, taxi: v[0], boarding: v[1], security: v[2], uber: v[3], includeTaxi: includeTaxi)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Flight") {
                    Button {
                        editingDuration = nil
                        zoneSearch = ""
                        selectingZone = true
                    } label: {
                        HStack {
                            Label("Departure time zone", systemImage: "globe")
                            Spacer()
                            Text(zoneID.replacingOccurrences(of: "_", with: " ")).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    .foregroundStyle(.primary)
                    DatePicker("Flight date & time", selection: $departure, displayedComponents: [.date, .hourAndMinute])
                        .environment(\.timeZone, zone)
                }
                Section {
                    duration("Taxi / departure buffer", value: $taxi)
                    duration("Boarding", value: $boarding)
                    duration("Check-In/Security", value: $security)
                    duration("Uber to Airport", value: $uber)
                    Toggle("Include taxi as calendar event", isOn: $includeTaxi)
                    Button("Reset timing defaults") {
                        taxi = "15"; boarding = "30"; security = "30"; uber = "30"; includeTaxi = false
                    }
                } header: {
                    Text("Duration")
                } footer: {
                    Text("Calculated backward from departure. Taxi is a buffer unless included as an event. Your timing preferences are saved on this device.")
                }
                Section("Calendar preview") {
                    if values == nil {
                        Text("Enter whole minutes from 0 to 1,440, with at least 1 minute for boarding.")
                            .foregroundStyle(.red)
                    } else {
                        ForEach(stages) { stage in
                            HStack(spacing: 12) {
                                Image(systemName: stage.symbol)
                                    .foregroundStyle(.blue)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(stage.title).font(.body.weight(.medium))
                                    Text(rangeText(stage.start, stage.end)).font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(stage.minutes) min").font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 3)
                        }
                        if !includeTaxi, let v = values, v[0] > 0 {
                            HStack {
                                Text("Departure buffer").foregroundStyle(.secondary)
                                Spacer()
                                Text(rangeText(preciseDeparture.addingTimeInterval(-Double(v[0]) * 60), preciseDeparture))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        HStack {
                            Label("Flight departure", systemImage: "airplane.departure")
                            Spacer()
                            Text(format(preciseDeparture, pattern: "EEE, MMM d · h:mm a")).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Flight Prep")
            .safeAreaInset(edge: .bottom) {
                Button {
                    editingDuration = nil
                    generate()
                } label: {
                    Label("Generate Calendar (.ics)", systemImage: "calendar.badge.plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                }
                .buttonStyle(.borderedProminent)
                .disabled(values == nil)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.regularMaterial)
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { editingDuration = nil }
                }
            }
            .sheet(item: $exportItem) { ShareSheet(url: $0.url) }
            .sheet(isPresented: $selectingZone) {
                NavigationStack {
                    List {
                        Button("Use device time zone") { setZone(TimeZone.current.identifier) }
                        ForEach(TimeZone.knownTimeZoneIdentifiers.filter {
                            zoneSearch.isEmpty || $0.replacingOccurrences(of: "_", with: " ").localizedCaseInsensitiveContains(zoneSearch)
                        }, id: \.self) { id in
                            Button {
                                setZone(id)
                            } label: {
                                HStack {
                                    Text(id.replacingOccurrences(of: "_", with: " "))
                                    Spacer()
                                    if id == zoneID { Image(systemName: "checkmark") }
                                }
                            }
                        }
                    }
                    .searchable(text: $zoneSearch, prompt: "City or time zone")
                    .navigationTitle("Departure time zone")
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { selectingZone = false } } }
                }
            }
            .alert("Could not export calendar", isPresented: Binding(
                get: { error != nil }, set: { if !$0 { error = nil } }
            )) {
                Button("OK", role: .cancel) { error = nil }
            } message: { Text(error ?? "") }
        }
    }

    private func duration(_ label: String, value: Binding<String>) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", text: value)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 65)
                .focused($editingDuration, equals: label)
                .accessibilityLabel("\(label) minutes")
            Text("min").foregroundStyle(.secondary)
        }
    }

    private func setZone(_ id: String) {
        // Preserve the chosen instant. The picker shows its time in the newly selected zone.
        zoneID = id
        selectingZone = false
    }
    private func format(_ date: Date, pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = zone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
    private func rangeText(_ start: Date, _ end: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let sameDay = calendar.isDate(start, inSameDayAs: end)
        let startText = format(start, pattern: "EEE, MMM d · h:mm a")
        let endText = format(end, pattern: sameDay ? "h:mm a" : "EEE, MMM d · h:mm a")
        return "\(startText) – \(endText)"
    }
    private func generate() {
        guard values != nil else { return }
        do {
            // Unique directory per export, keeping the share-sheet filename readable.
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let filename = "Flight-Prep-" + format(preciseDeparture, pattern: "yyyy-MM-dd-HHmm") + ".ics"
            let url = directory.appendingPathComponent(filename)
            try Data(FlightCalendar.ics(stages).utf8).write(to: url, options: .atomic)
            exportItem = ExportItem(url: url)
        } catch {
            self.error = error.localizedDescription
        }
    }
}
