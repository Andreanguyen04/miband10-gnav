import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var nav: NavigationManager
    @State private var query: String = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    statusBanner

                    searchBar

                    if !nav.searchResults.isEmpty {
                        VStack(spacing: 6) {
                            ForEach(nav.searchResults) { place in
                                Button {
                                    nav.startRoute(to: place)
                                    query = place.name
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(place.name)
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(.white)
                                            Text(place.subtitle)
                                                .font(.system(size: 12))
                                                .foregroundColor(.gray)
                                        }
                                        Spacer()
                                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                            .foregroundColor(Color(red: 0.22, green: 0.74, blue: 0.97))
                                    }
                                    .padding(10)
                                    .background(Color(red: 0.06, green: 0.09, blue: 0.16))
                                    .cornerRadius(12)
                                }
                            }
                        }
                    }

                    HStack(alignment: .top, spacing: 12) {
                        RouteMapView(
                            userCoordinate: nav.userCoordinate,
                            routeCoordinates: nav.routeCoordinates
                        )
                        .frame(height: 374)
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(white: 0.18), lineWidth: 1))

                        BandPreviewView()
                    }

                    controlButtons

                    Toggle(isOn: $nav.pushToBandEnabled) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Gửi thông báo chỉ đường sang Mi Band 10")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                            Text("Yêu cầu bật GNav Band trong Mi Fitness → Thông báo ứng dụng")
                                .font(.system(size: 11))
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(12)
                    .background(Color(red: 0.06, green: 0.09, blue: 0.16))
                    .cornerRadius(12)
                }
                .padding(14)
            }
            .background(Color(red: 0.01, green: 0.02, blue: 0.09).ignoresSafeArea())
            .navigationTitle("GNav Band")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                nav.requestPermissions()
            }
        }
    }

    private var statusBanner: some View {
        HStack {
            Circle()
                .fill(nav.notificationsEnabled ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
            Text(nav.statusMessage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color(red: 0.22, green: 0.74, blue: 0.97))
            Spacer()
        }
        .padding(10)
        .background(Color(red: 0.06, green: 0.09, blue: 0.16))
        .cornerRadius(12)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            TextField("Tìm điểm đến (VD: Chợ Bến Thành)", text: $query)
                .textFieldStyle(.plain)
                .padding(11)
                .background(Color(red: 0.06, green: 0.09, blue: 0.16))
                .cornerRadius(12)
                .foregroundColor(.white)
                .submitLabel(.search)
                .onSubmit { nav.searchPlaces(query: query) }

            Button {
                nav.searchPlaces(query: query)
            } label: {
                Text(nav.isSearching ? "..." : "Tìm")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Color(red: 0.01, green: 0.52, blue: 0.78))
                    .cornerRadius(12)
            }
            .disabled(nav.isSearching)
        }
    }

    private var controlButtons: some View {
        HStack(spacing: 8) {
            Button {
                nav.toggleDemo()
            } label: {
                Text(nav.navState.isDemo ? "Dừng Demo" : "Chạy Demo")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Color.orange)
                    .cornerRadius(12)
            }

            Button {
                nav.sendTestNotificationToBand()
            } label: {
                Text("Thử Mi Band 10")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Color(red: 0.01, green: 0.52, blue: 0.78))
                    .cornerRadius(12)
            }

            Button {
                nav.stopNavigation()
            } label: {
                Text("Dừng")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Color(white: 0.18))
                    .cornerRadius(12)
            }
        }
    }
}
