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
                                Label(floor.name, systemImage: "square.stack.3d.up.fill")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(SchoolCatalog.roomCount(on: floor)) helyiség")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Jelmagyarázat") {
                    ForEach(RoomKind.allCases.filter(\.isSelectable)) { kind in
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(kind.fill(for: scheme))
                                .frame(width: 22, height: 22)
                            Image(systemName: kind.symbolName)
                                .frame(width: 24)
                                .foregroundStyle(kind.tint)
                            Text(kind.displayName)
                        }
                    }
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                            .foregroundStyle(.secondary)
                            .frame(width: 22, height: 22)
                        Image(systemName: "square.dashed")
                            .frame(width: 24)
                            .foregroundStyle(.secondary)
                        Text("Felirat nélküli terület / légtér")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Használat") {
                    usage("hand.pinch", "Két ujjal nagyíts vagy kicsinyíts – a feliratok mindig élesek maradnak.")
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

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "building.columns.fill")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
            Text(SchoolCatalog.schoolName)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(SchoolCatalog.city) · interaktív alaprajz és teremkereső")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Palette.accentGradient)
        }
        .accessibilityElement(children: .combine)
    }

    private func usage(_ systemImage: String, _ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(Palette.accent)
        }
    }
}
