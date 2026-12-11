import SwiftUI
import NeumannCore

/// "Info" tab: about the school and the app, legend, usage tips, data caveats.
struct InfoScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    heroCard
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                Section("Emeletek") {
                    ForEach(Floor.allCases) { floor in
                        Button {
                            model.selectFloor(floor)
                            model.selectedTab = .map
                        } label: {
                            HStack {
                                FloorLabel(floor: floor)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(SchoolCatalog.roomCount(on: floor)) helyiség")
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Jelmagyarázat") {
                    ForEach(MapCategory.allCases) { category in
                        LegendRow(category: category)
                    }
                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                            .foregroundStyle(.secondary)
                            .frame(width: 16, height: 16)
                        Text("Légtér, felirat nélküli terület")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 10) {
                        Image(systemName: "arrowtriangle.right.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.accent)
                            .frame(width: 16, height: 16)
                        Text("Bejárat (a földszinti alaprajz álló képernyőn elforgatva jelenik meg)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Használat") {
                    usage("hand.pinch", "Két ujjal nagyíts vagy kicsinyíts – a feliratok mindig élesek maradnak.")
                    usage("square.stack.3d.up", "Az emeletet a térkép alján váltod: Földszint, I. emelet, II. emelet.")
                    usage("hand.draw", "Egy ujjal húzva mozgathatod az alaprajzot.")
                    usage("hand.tap", "Dupla koppintás: nagyítás, illetve vissza a teljes nézetre.")
                    usage("hand.point.up.left", "Koppints egy helyiségre a részletekért.")
                    usage("magnifyingglass", "A Keresés lapon szám, név, típus vagy emelet szerint kereshetsz – ékezetek nélkül is.")
                    usage("star", "A csillaggal kedvencnek jelölt termeket a Kedvencek lapon éred el.")
                }

                if !SchoolCatalog.uncertainRooms.isEmpty {
                    Section {
                        ForEach(SchoolCatalog.uncertainRooms) { room in
                            Button {
                                model.show(room)
                            } label: {
                                RoomRow(room: room)
                            }
                        }
                    } header: {
                        Text("Becsült feliratok")
                    } footer: {
                        Text("Ezeknél a helyiségeknél a felirat a fotón nem volt egyértelműen olvasható.")
                    }
                }

                Section {
                    LabeledContent("Verzió", value: appVersion)
                    LabeledContent("Helyiségek", value: "\(SchoolCatalog.selectableRooms.count)")
                } header: {
                    Text("Az alkalmazásról")
                } footer: {
                    Text("Az alaprajzok az iskolában kifüggesztett tervrajzok fényképei alapján, kézzel lettek átrajzolva, ezért az arányok közelítőek. Nem hivatalos alkalmazás.")
                }
            }
            .navigationTitle("Info")
        }
    }

    /// The ground floor drawn small: the app's own material instead of a decoration.
    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            GeometryReader { proxy in
                let plan = SchoolCatalog.plan(for: .ground)
                let layout = PlanLayout(
                    plan: plan,
                    viewSize: proxy.size,
                    insets: EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4),
                    allowsRotation: false
                )
                PlanCanvas(
                    plan: plan,
                    layout: layout,
                    zoom: 1,
                    offset: .zero,
                    highlightedRoomID: nil,
                    scheme: scheme,
                    reduceMotion: true,
                    overlay: RouteOverlay()
                )
            }
            .frame(height: 188)
            .background(Palette.mapBackground(scheme), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(SchoolCatalog.schoolName)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(SchoolCatalog.city) · alaprajzok és teremkereső, \(Floor.allCases.count) szint")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        }
        .accessibilityElement(children: .combine)
    }

    private func usage(_ systemImage: String, _ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
        }
    }
}
