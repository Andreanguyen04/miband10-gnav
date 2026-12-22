import Foundation
import CoreLocation
import SwiftUI

enum ManeuverType: String, CaseIterable {
    case straight
    case slightLeft = "slight_left"
    case left
    case sharpLeft = "sharp_left"
    case slightRight = "slight_right"
    case right
    case sharpRight = "sharp_right"
    case uturnLeft = "uturn_left"
    case uturnRight = "uturn_right"
    case roundabout
    case merge
    case arrive
    case unknown

    var glyph: String {
        switch self {
        case .straight, .merge: return "↑"
        case .slightLeft: return "↖"
        case .left: return "←"
        case .sharpLeft: return "↙"
        case .slightRight: return "↗"
        case .right: return "→"
        case .sharpRight: return "↘"
        case .uturnLeft: return "↶"
        case .uturnRight: return "↷"
        case .roundabout: return "↻"
        case .arrive: return "★"
        case .unknown: return "↑"
        }
    }

    var labelVi: String {
        switch self {
        case .straight: return "Đi thẳng"
        case .slightLeft: return "Chếch trái"
        case .left: return "Rẽ trái"
        case .sharpLeft: return "Ngoặt trái"
        case .slightRight: return "Chếch phải"
        case .right: return "Rẽ phải"
        case .sharpRight: return "Ngoặt phải"
        case .uturnLeft, .uturnRight: return "Quay đầu"
        case .roundabout: return "Vòng xuyến"
        case .merge: return "Nhập làn"
        case .arrive: return "Đã đến nơi"
        case .unknown: return "Tiếp tục"
        }
    }

    var accentColor: Color {
        switch self {
        case .straight, .merge: return Color(red: 0.13, green: 0.77, blue: 0.37)
        case .sharpLeft, .sharpRight: return Color(red: 0.96, green: 0.62, blue: 0.04)
        case .uturnLeft, .uturnRight: return Color(red: 0.98, green: 0.45, blue: 0.09)
        case .roundabout: return Color(red: 0.66, green: 0.33, blue: 0.97)
        case .arrive: return Color(red: 0.94, green: 0.27, blue: 0.27)
        default: return Color(red: 0.22, green: 0.74, blue: 0.97)
        }
    }

    static func fromInstruction(_ text: String) -> ManeuverType {
        let s = text.lowercased()
        if s.contains("arrived") || s.contains("destination") || s.contains("đã đến") {
            return .arrive
        }
        if s.contains("u-turn") || s.contains("quay đầu") {
            return .uturnLeft
        }
        if s.contains("roundabout") || s.contains("rotary") || s.contains("vòng xuyến") {
            return .roundabout
        }
        if s.contains("sharp left") || s.contains("ngoặt trái") {
            return .sharpLeft
        }
        if s.contains("sharp right") || s.contains("ngoặt phải") {
            return .sharpRight
        }
        if s.contains("slight left") || s.contains("keep left") || s.contains("chếch trái") {
            return .slightLeft
        }
        if s.contains("slight right") || s.contains("keep right") || s.contains("chếch phải") {
            return .slightRight
        }
        if s.contains("turn left") || s.contains("left onto") || s.contains("rẽ trái") || s.contains("left") {
            return .left
        }
        if s.contains("turn right") || s.contains("right onto") || s.contains("rẽ phải") || s.contains("right") {
            return .right
        }
        if s.contains("merge") || s.contains("nhập làn") {
            return .merge
        }
        return .straight
    }
}

struct NavState: Equatable {
    var isActive: Bool = false
    var isArrived: Bool = false
    var isDemo: Bool = false
    var maneuver: ManeuverType = .straight
    var distanceToTurnMeters: Int = 0
    var distanceText: String = "--"
    var streetName: String = "Chọn điểm đến để bắt đầu"
    var remainingDistanceText: String = "--"
    var etaText: String = "--:--"
    var remainingTimeText: String = "--"
    var progressPercent: Int = 0
    var speedKmh: Int = 0

    static func formatDistance(_ meters: Int) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", Double(meters) / 1000.0)
        }
        return "\(max(0, meters)) m"
    }
}

struct SearchPlace: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let coordinate: CLLocationCoordinate2D
}

struct BandMapPoint: Equatable {
    let x: CGFloat
    let y: CGFloat
}

struct BandMapFrame: Equatable {
    var zoom: Int = 16
    var userPoint: BandMapPoint = BandMapPoint(x: 100, y: 196)
    var nextTurnPoint: BandMapPoint? = BandMapPoint(x: 100, y: 118)
    var routePoints: [BandMapPoint] = [
        BandMapPoint(x: 100, y: 252),
        BandMapPoint(x: 100, y: 196),
        BandMapPoint(x: 100, y: 118),
        BandMapPoint(x: 158, y: 80),
        BandMapPoint(x: 176, y: 38)
    ]
    var distanceText: String = "--"
    var maneuver: ManeuverType = .straight
}
