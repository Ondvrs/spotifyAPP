import SwiftUI

@main
struct CarPlayerApp: App {
    @StateObject private var spotify = Spotify()
    var body: some Scene {
        WindowGroup {
            Group {
                if spotify.loggedIn { PlayerView() } else { LoginView() }
            }
            .environmentObject(spotify)
            .preferredColorScheme(.dark)
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        }
    }
}

struct LoginView: View {
    @EnvironmentObject var spotify: Spotify
    @AppStorage("client") private var clientID = ""
    var body: some View {
        VStack(spacing: 16) {
            Text("CarPlayer").font(.largeTitle.bold())
            TextField("Spotify Client ID", text: $clientID)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Přihlásit přes Spotify") { spotify.login(clientID: clientID) }
                .buttonStyle(.borderedProminent).controlSize(.large).tint(.green)
                .disabled(clientID.isEmpty)
            Text(spotify.message).foregroundStyle(.secondary)
        }
        .padding().frame(maxWidth: 420)
    }
}

struct PlayerView: View {
    @EnvironmentObject var spotify: Spotify
    @Environment(\.openURL) private var openURL
    @State private var showList = false

    var body: some View {
        let track = spotify.playback?.item
        let playing = spotify.playback?.is_playing ?? false
        HStack(spacing: 20) {
            VStack(spacing: 12) {
                tile("music.note.list", "Playlisty") { showList = true }
                tile("arrow.up.forward.app", "Otevřít Spotify") { openURL(URL(string: "spotify:")!) }
            }
            AsyncImage(url: track?.album?.images?.first?.url) { $0.resizable().scaledToFit() } placeholder: {
                RoundedRectangle(cornerRadius: 24).fill(.quaternary).aspectRatio(1, contentMode: .fit)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .frame(maxWidth: 260)
            VStack(spacing: 20) {
                Text(track?.name ?? "Nic nehraje").font(.title.bold()).lineLimit(2)
                Text(track?.artists?.map(\.name).joined(separator: ", ") ?? "")
                    .font(.title3).foregroundStyle(.secondary).lineLimit(1)
                HStack(spacing: 12) {
                    control("backward.fill", "Předchozí") { await spotify.send("previous", "POST") }
                    control(playing ? "pause.fill" : "play.fill", playing ? "Pauza" : "Přehrát") {
                        await spotify.send(playing ? "pause" : "play", "PUT")
                    }
                    control("forward.fill", "Další") { await spotify.send("next", "POST") }
                }
                Text(spotify.message).foregroundStyle(.orange)
            }
            .frame(maxWidth: .infinity)
        }
        .padding()
        .task {
            while !Task.isCancelled {
                await spotify.refresh()
                try? await Task.sleep(for: .seconds(4))
            }
        }
        .sheet(isPresented: $showList) {
            NavigationStack {
                List(spotify.playlists, id: \.uri) { list in
                    Button(list.name) {
                        showList = false
                        Task { await spotify.send("play", "PUT", context: list.uri) }
                    }
                    .font(.title2).frame(minHeight: 60)
                }
                .navigationTitle("Playlisty")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { showList = false } }
                    ToolbarItem(placement: .destructiveAction) { Button("Odhlásit") { showList = false; spotify.logout() } }
                }
                .task { await spotify.loadPlaylists() }
            }
        }
    }

    private func tile(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).font(.title).frame(width: 72, height: 72) }
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 18))
            .accessibilityLabel(label)
    }

    private func control(_ icon: String, _ label: String, _ action: @escaping () async -> Void) -> some View {
        Button { Task { await action() } } label: {
            Image(systemName: icon).font(.system(size: 40)).frame(maxWidth: .infinity, minHeight: 96)
        }
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 24))
        .foregroundStyle(.primary)
        .accessibilityLabel(label)
    }
}
