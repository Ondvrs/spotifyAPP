struct PlayerView: View {
    @EnvironmentObject var spotify: Spotify
    @Environment(\.openURL) private var openURL
    @State private var showList = false

    var body: some View {
        let track = spotify.playback?.item
        let playing = spotify.playback?.is_playing ?? false
        let artworkURL = track?.album?.images?.first?.url

        ZStack {
            // 1. Rozmazané pozadí podle obalu alba
            backgroundLayer(url: artworkURL)

            // 2. Hlavní obsah na šířku
            HStack(spacing: 40) {
                // Obal alba
                artworkView(url: artworkURL, isPlaying: playing)

                // Informace a ovládání
                VStack(alignment: .leading, spacing: 0) {
                    Spacer()

                    // Název a interpret
                    VStack(alignment: .leading, spacing: 6) {
                        Text(track?.name ?? "Nic nehraje")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)

                        Text(track?.artists?.map(\.name).joined(separator: ", ") ?? "Spotify")
                            .font(.system(size: 22, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.68))
                            .lineLimit(1)
                    }

                    Spacer()

                    // Hlavní ovládání přehrávání
                    HStack(spacing: 20) {
                        skipButton(systemName: "backward.fill", label: "Předchozí") {
                            await spotify.send("previous", "POST")
                        }

                        playPauseButton(isPlaying: playing) {
                            await spotify.send(playing ? "pause" : "play", "PUT")
                        }

                        skipButton(systemName: "forward.fill", label: "Další") {
                            await spotify.send("next", "POST")
                        }
                    }

                    // Stavová zpráva (jen když je chyba / upozornění)
                    if !spotify.message.isEmpty {
                        Text(spotify.message)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.orange)
                            .padding(.top, 12)
                    }

                    Spacer()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 44)
            .padding(.vertical, 28)
        }
        .task {
            while !Task.isCancelled {
                await spotify.refresh()
                try? await Task.sleep(for: .seconds(4))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: playing)
    }

    // MARK: - Komponenty

    @ViewBuilder
    private func backgroundLayer(url: URL?) -> some View {
        ZStack {
            Color.black

            if let url {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Color.black
                }
                .blur(radius: 55)
                .saturation(1.3)
                .opacity(0.55)
            }

            // Jemné ztmavení pro vysokou čitelnost textu
            LinearGradient(
                colors: [.black.opacity(0.25), .black.opacity(0.65)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }

    private func artworkView(url: URL?, isPlaying: Bool) -> some View {
        AsyncImage(url: url) { image in
            image
                .resizable()
                .scaledToFill()
        } placeholder: {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.white.opacity(0.08))
                Image(systemName: "music.note")
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .frame(width: 260, height: 260)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: isPlaying ? 28 : 12, x: 0, y: 14)
        .scaleEffect(isPlaying ? 1.0 : 0.92)
    }

    private func skipButton(systemName: String, label: String, action: @escaping () async -> Void) -> some View {
        Button {
            Task { await action() }
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 84, height: 84)
                .background(.ultraThinMaterial, in: Circle())
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(label)
    }

    private func playPauseButton(isPlaying: Bool, action: @escaping () async -> Void) -> some View {
        Button {
            Task { await action() }
        } label: {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 98, height: 98)
                .background(.white, in: Circle())
                .shadow(color: .black.opacity(0.25), radius: 14, x: 0, y: 6)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(isPlaying ? "Pauza" : "Přehrát")
    }
}

/// Jemné zmáčknutí tlačítka při dotyku jako v iOS / CarPlay
struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
