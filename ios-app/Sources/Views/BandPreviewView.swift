import SwiftUI

enum BandPreviewTab {
    case turnByTurn
    case miniMap
}

struct BandPreviewView: View {
    @EnvironmentObject private var nav: NavigationManager
    @State private var tab: BandPreviewTab = .turnByTurn

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                tabButton("Chỉ đường", active: tab == .turnByTurn) { tab = .turnByTurn }
                tabButton("Bản đồ", active: tab == .miniMap) { tab = .miniMap }
            }

            ZStack {
                RoundedRectangle(cornerRadius: 72, style: .continuous)
                    .fill(Color.black)
                    .overlay(
                        RoundedRectangle(cornerRadius: 72, style: .continuous)
                            .stroke(Color(white: 0.25), lineWidth: 5)
                    )

                if tab == .turnByTurn {
                    turnByTurnBody
                } else {
                    miniMapBody
                }
            }
            .frame(width: 146, height: 342)
        }
    }

    private var turnByTurnBody: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(nav.navState.isDemo ? Color.orange : (nav.navState.isActive ? Color.green : Color.gray))
                    .frame(width: 6, height: 6)
                Text(nav.navState.isDemo ? "DEMO" : (nav.navState.isActive ? "LIVE" : "CHỜ"))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.gray)
            }

            ZStack {
                Circle()
                    .fill(Color(red: 0.06, green: 0.09, blue: 0.16))
                    .frame(width: 64, height: 64)
                    .overlay(Circle().stroke(nav.navState.maneuver.accentColor, lineWidth: 3))
                Text(nav.navState.maneuver.glyph)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(nav.navState.maneuver.accentColor)
            }

            Text(nav.navState.distanceText)
                .font(.system(size: 24, weight: .heavy))
                .foregroundColor(nav.navState.isActive && nav.navState.distanceToTurnMeters > 0 && nav.navState.distanceToTurnMeters <= 60 ? .orange : .white)

            Text(nav.navState.maneuver.labelVi)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color(red: 0.22, green: 0.74, blue: 0.97))

            Text(nav.navState.streetName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color(white: 0.9))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal, 10)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(white: 0.18))
                    Capsule()
                        .fill(Color.green)
                        .frame(width: geo.size.width * CGFloat(nav.navState.progressPercent) / 100.0)
                }
            }
            .frame(width: 112, height: 5)
            .padding(.top, 2)

            HStack {
                VStack(spacing: 1) {
                    Text(nav.navState.remainingTimeText)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Text("Còn lại")
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                }
                Spacer()
                VStack(spacing: 1) {
                    Text(nav.navState.etaText)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Text("ETA")
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)

            Button(action: { tab = .miniMap }) {
                Text("Mở bản đồ")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Color(red: 0.01, green: 0.52, blue: 0.78))
                    .clipShape(Capsule())
            }
            .padding(.top, 6)
        }
        .padding(.vertical, 26)
    }

    private var miniMapBody: some View {
        VStack(spacing: 6) {
            HStack {
                Text("BẢN ĐỒ")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.gray)
                Spacer()
                Text("Z\(nav.mapFrame.zoom)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(Color(red: 0.22, green: 0.74, blue: 0.97))
            }
            .padding(.horizontal, 16)

            Canvas { ctx, size in
                let sx = size.width / 200.0
                let sy = size.height / 270.0

                // Grid & radar rings
                var grid = Path()
                grid.move(to: CGPoint(x: size.width / 2, y: 0))
                grid.addLine(to: CGPoint(x: size.width / 2, y: size.height))
                grid.move(to: CGPoint(x: 0, y: size.height / 2))
                grid.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                ctx.stroke(grid, with: .color(Color(white: 0.14)), lineWidth: 1)

                let pts = nav.mapFrame.routePoints
                if pts.count >= 2 {
                    var routePath = Path()
                    routePath.move(to: CGPoint(x: pts[0].x * sx, y: pts[0].y * sy))
                    for p in pts.dropFirst() {
                        routePath.addLine(to: CGPoint(x: p.x * sx, y: p.y * sy))
                    }
                    ctx.stroke(routePath, with: .color(Color(red: 0.05, green: 0.29, blue: 0.43)), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                    ctx.stroke(routePath, with: .color(Color(red: 0.22, green: 0.74, blue: 0.97)), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }

                if let turn = nav.mapFrame.nextTurnPoint {
                    let r = CGRect(x: turn.x * sx - 5, y: turn.y * sy - 5, width: 10, height: 10)
                    ctx.fill(Path(ellipseIn: r), with: .color(.orange))
                }

                let ux = nav.mapFrame.userPoint.x * sx
                let uy = nav.mapFrame.userPoint.y * sy
                ctx.fill(Path(ellipseIn: CGRect(x: ux - 8, y: uy - 8, width: 16, height: 16)), with: .color(Color.green.opacity(0.3)))
                ctx.fill(Path(ellipseIn: CGRect(x: ux - 4, y: uy - 4, width: 8, height: 8)), with: .color(.green))
            }
            .frame(width: 128, height: 176)
            .background(Color(red: 0.03, green: 0.06, blue: 0.10))
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(white: 0.16), lineWidth: 1))

            HStack(spacing: 6) {
                Text(nav.mapFrame.maneuver.glyph)
                    .foregroundColor(nav.mapFrame.maneuver.accentColor)
                    .font(.system(size: 16, weight: .bold))
                Text(nav.mapFrame.distanceText)
                    .foregroundColor(.white)
                    .font(.system(size: 14, weight: .bold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(Color(red: 0.06, green: 0.09, blue: 0.16))
            .clipShape(Capsule())

            HStack(spacing: 8) {
                Button("-") { nav.adjustZoom(delta: -1) }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 30, height: 28)
                    .background(Color(white: 0.16))
                    .clipShape(Circle())

                Button("Quay lại") { tab = .turnByTurn }
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Color(red: 0.01, green: 0.52, blue: 0.78))
                    .clipShape(Capsule())

                Button("+") { nav.adjustZoom(delta: 1) }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 30, height: 28)
                    .background(Color(white: 0.16))
                    .clipShape(Circle())
            }
        }
        .padding(.vertical, 24)
    }

    private func tabButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(active ? .white : .gray)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(active ? Color(red: 0.01, green: 0.52, blue: 0.78) : Color(white: 0.14))
                .clipShape(Capsule())
        }
    }
}
