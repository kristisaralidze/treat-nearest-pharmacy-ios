import SwiftUI
import CoreLocation

struct ContentView: View {
    @State private var model = PharmacyFinderModel()
    @State private var location = LocationManager()
    @State private var query = ""
    @State private var places: [Place] = []
    @State private var geoError: String?
    @State private var searchTask: Task<Void, Never>?
    @State private var showMap = false
    @State private var isLocating = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                controls
                if let geoError {
                    banner(geoError, system: "location.slash")
                }
                content
            }
            .navigationTitle(L10n.t("appName"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("", selection: $showMap) {
                        Image(systemName: "list.bullet").tag(false)
                        Image(systemName: "map").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityLabel(showMap ? "Map view" : "List view")
                }
            }
        }
    }

    // MARK: Controls

    private var controls: some View {
        VStack(spacing: 10) {
            Button {
                Task { await locate() }
            } label: {
                Label(isLocating ? L10n.t("locating") : L10n.t("useMyLocation"),
                      systemImage: "location.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isLocating)

            TextField(L10n.t("searchPlaceholder"), text: $query)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .onChange(of: query) { _, q in scheduleSearch(q) }
                .overlay(alignment: .top) { searchResults }

            Toggle(L10n.t("openNowOnly"), isOn: $model.openNowOnly)
                .font(.subheadline)
        }
        .padding()
    }

    @ViewBuilder private var searchResults: some View {
        if !places.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(places) { place in
                    Button {
                        pick(place)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(place.title).font(.subheadline.weight(.medium))
                            if !place.subtitle.isEmpty {
                                Text(place.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8).padding(.horizontal, 10)
                    }
                    .buttonStyle(.plain)
                    Divider()
                }
            }
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
            .shadow(radius: 8, y: 4)
            .offset(y: 40)
            .zIndex(1)
        }
    }

    // MARK: Content

    @ViewBuilder private var content: some View {
        switch model.phase {
        case .idle:
            ContentUnavailableView(L10n.t("tagline"), systemImage: "cross.case",
                                   description: Text(L10n.t("useMyLocation")))
        case .loading:
            ProgressView().frame(maxHeight: .infinity)
        case .failed(let message):
            ContentUnavailableView {
                Label(message, systemImage: "wifi.slash")
            } actions: {
                Button(L10n.t("retry")) { model.widen() }.buttonStyle(.borderedProminent)
            }
        case .empty:
            ContentUnavailableView {
                Label(L10n.t("noResults"), systemImage: "mappin.slash")
            } actions: {
                Button(L10n.t("widen")) { model.widen() }.buttonStyle(.bordered)
            }
        case .loaded:
            if showMap {
                PharmacyMapView(pharmacies: model.visible,
                                userCoordinate: model.center,
                                selectedID: $model.selectedID)
                    .ignoresSafeArea(edges: .bottom)
            } else {
                resultsList
            }
        }
    }

    private var resultsList: some View {
        List {
            Section {
                ForEach(Array(model.visible.enumerated()), id: \.element.id) { index, pharmacy in
                    PharmacyRow(pharmacy: pharmacy, isNearest: index == 0)
                }
            } header: {
                HStack {
                    Text(model.placeLabel.isEmpty ? L10n.t("tagline")
                         : L10n.t("resultsNear", model.placeLabel))
                    Spacer()
                    Text(L10n.t("resultsCount", model.visible.count)).foregroundStyle(.secondary)
                }
            } footer: {
                Text(L10n.t("attribution")).font(.caption2)
            }
        }
        .listStyle(.insetGrouped)
    }

    private func banner(_ text: String, system: String) -> some View {
        Label(text, systemImage: system)
            .font(.subheadline)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.yellow.opacity(0.15))
    }

    // MARK: Actions

    @MainActor private func locate() async {
        geoError = nil
        isLocating = true
        defer { isLocating = false }
        do {
            let coord = try await location.requestLocation()
            model.search(around: coord, label: L10n.t("useMyLocation"))
            if let label = await PlaceSearch.reverseLabel(for: coord) {
                model.placeLabel = label
            }
        } catch {
            geoError = error.localizedDescription
        }
    }

    private func scheduleSearch(_ q: String) {
        searchTask?.cancel()
        guard q.trimmingCharacters(in: .whitespaces).count >= 3 else { places = []; return }
        searchTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            if Task.isCancelled { return }
            places = (try? await PlaceSearch.search(q)) ?? []
        }
    }

    private func pick(_ place: Place) {
        query = place.title
        places = []
        geoError = nil
        model.search(around: place.coordinate, label: place.title)
    }
}

#Preview {
    ContentView()
}
