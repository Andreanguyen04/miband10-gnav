import Foundation
import UserNotifications

/// Đẩy chỉ dẫn rẽ qua Local Notification chuẩn của iOS.
/// Chỉ cần bật thông báo cho app "GNav Band" bên trong Mi Fitness,
/// Mi Band 10 sẽ tự nhận mũi tên, khoảng cách, tên đường và rung cảnh báo.
final class NotificationBridge {
    static let shared = NotificationBridge()

    private var lastSignature: String = ""
    private var lastSentAt: Date = .distantPast

    private init() {}

    func requestPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, _ in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }

    func checkPermissionStatus(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let ok = settings.authorizationStatus == .authorized ||
                settings.authorizationStatus == .provisional
            DispatchQueue.main.async {
                completion(ok)
            }
        }
    }

    func sendTurnAlert(for state: NavState, force: Bool = false) {
        let bucket: String
        if state.isArrived {
            bucket = "arrive"
        } else if state.distanceToTurnMeters <= 50 {
            bucket = "now"
        } else if state.distanceToTurnMeters <= 150 {
            bucket = "soon"
        } else {
            bucket = "far"
        }

        let signature = "\(state.maneuver.rawValue)|\(state.streetName)|\(bucket)|\(state.isArrived)"
        let now = Date()
        if !force {
            if signature == lastSignature && now.timeIntervalSince(lastSentAt) < 12 {
                return
            }
            if now.timeIntervalSince(lastSentAt) < 3 {
                return
            }
        }

        lastSignature = signature
        lastSentAt = now

        let content = UNMutableNotificationContent()
        if state.isArrived {
            content.title = "★ Đã đến nơi"
            content.body = state.streetName
        } else {
            content.title = "\(state.maneuver.glyph) \(state.maneuver.labelVi) • \(state.distanceText)"
            content.body = "\(state.streetName)  |  Còn \(state.remainingTimeText) (\(state.etaText))"
        }
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "gnav-turn-latest",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    func resetDedup() {
        lastSignature = ""
        lastSentAt = .distantPast
    }
}
