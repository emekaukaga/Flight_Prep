# Flight Prep 1.0 — native iOS

A single-screen native SwiftUI utility that builds a calendar itinerary backward from a flight departure. No browser, network, server, account, or external package is needed to use it once installed.

## Install on your iPhone

Requires a Mac with Xcode compatible with your installed iOS version, an Apple Account, and iOS 16 or later.

1. Unzip this archive and open `FlightPrep.xcodeproj` in Xcode.
2. Connect your iPhone to your Mac and trust the computer when prompted.
3. Select the FlightPrep project, then the FlightPrep target. In Signing & Capabilities, enable Automatically manage signing and choose your Apple Account's Personal Team (add your account in Xcode Settings > Accounts if necessary).
4. If Xcode reports a bundle identifier conflict, change `com.cku.flightprep` to a unique identifier of your choice.
5. Choose your connected iPhone as the run destination and press Run (Cmd+R).
6. If required, enable Developer Mode in Settings > Privacy & Security on your iPhone; restart and confirm. Follow Xcode's prompts, then run again.
7. Launch Flight Prep from your iPhone's Home Screen.

Free Personal Team provisioning expires after seven days and requires rebuilding/reinstalling via Xcode. A paid developer account or properly distributed App Store build is an alternative; no signed IPA is included.

## Usage

- Choose the airport's departure time zone first, then enter the flight date and time in that zone. Changing the zone preserves the selected instant and updates the displayed local time; adjust the picker as needed.
- The default durations are taxi/departure buffer 15 minutes, boarding 30 minutes, check-in/security 30 minutes, and Uber 30 minutes.
- The preview updates automatically. Timing preferences are remembered locally. Durations are adjustable; zero minutes skips an optional event. Boarding must be at least one minute.
- Taxi is a buffer only by default; toggle its calendar event on if you want it exported.
- Tap **Generate Calendar (.ics)** and choose a share destination. Save to Files, AirDrop, or share via an available app. Open the exported file in a compatible calendar importer to add events. Calendar import behavior depends on iOS and the receiving app; if Files does not offer import, share the file to a Mac and import it using Calendar.
- All event times are exported as absolute UTC timestamps, so the calendar can display them in the appropriate local time zone. Midnight crossings and offset changes are calculated using elapsed minutes.
- This utility does not automatically create calendar entries or book transport.

## Example

Flight departure: 7:00 PM in the selected departure time zone.
- Uber to Airport: 5:15–5:45 PM
- Check-In/Security: 5:45–6:15 PM
- Boarding: 6:15–6:45 PM
- Taxi buffer: 6:45–7:00 PM (not exported by default)

## Build status and limitations

The Xcode project and native SwiftUI source are provided. This release was authored in an environment without Xcode, an iOS SDK, or a Swift compiler, so installation, signing, UI rendering, and device-level tests must be completed on your Mac. The project has no custom app icon yet. This is a source project, not a signed iPhone installer.

## Changelog
- 1.0: Native flight date/time and departure zone, editable persistent durations, preview, optional taxi event, UTC iCalendar export via system share sheet.
