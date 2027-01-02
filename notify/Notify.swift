// Notify.app: post one macOS notification under this app's name and logo
// (osascript notifications show Script Editor's). Run the binary directly:
//
//   Notify.app/Contents/MacOS/notify --title <t> --body <b>
//   Notify.app/Contents/MacOS/notify --probe    # print authorization status; never prompts
//
// Exit: 0 shown (or no arguments: launched by a notification click), 1 usage,
// 2 not allowed (denied, or the first-run permission prompt went unanswered), 3 delivery failed.
// Callers fall back to osascript on any non-zero exit.
import Foundation
import UserNotifications

func arg(_ name: String) -> String? {
	let a = CommandLine.arguments
	guard let i = a.firstIndex(of: name), i + 1 < a.count else { return nil }
	return a[i + 1]
}

func fail(_ code: Int32, _ msg: String) -> Never {
	FileHandle.standardError.write(Data("notify: \(msg)\n".utf8))
	exit(code)
}

// A notification click relaunches the app with no arguments: nothing to do.
if CommandLine.arguments.count == 1 { exit(0) }

let center = UNUserNotificationCenter.current()
let done = DispatchSemaphore(value: 0)

if CommandLine.arguments.contains("--probe") {
	center.getNotificationSettings { s in
		print("bundle=\(Bundle.main.bundleIdentifier ?? "none") authorization=\(s.authorizationStatus.rawValue)")
		done.signal()
	}
	if done.wait(timeout: .now() + 5) == .timedOut { fail(3, "probe timed out") }
	exit(0)
}

guard let title = arg("--title"), let body = arg("--body") else { fail(1, "usage: notify --title <t> --body <b>") }

// Prompts once, on first run; later calls answer at once from the saved choice.
var allowed = false
center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
	allowed = ok
	done.signal()
}
if done.wait(timeout: .now() + 10) == .timedOut || !allowed { fail(2, "notifications not allowed") }

let content = UNMutableNotificationContent()
content.title = title
content.body = body
var err: Error?
center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)) { e in
	err = e
	done.signal()
}
if done.wait(timeout: .now() + 5) == .timedOut { fail(3, "delivery timed out") }
if let err { fail(3, "\(err.localizedDescription)") }
