import AVKit
import AVFoundation
import SwiftUI

@MainActor
final class NativePlayerModel: ObservableObject {
    @Published private(set) var channel: IPTVChannel
    @Published private(set) var statusText = "تجهيز البث..."
    @Published private(set) var bufferSeconds: Double = 0
    @Published private(set) var isPreparing = false
    @Published private(set) var needsResume = false
    @Published private(set) var errorMessage = ""

    let player = AVPlayer()

    private let source: IPTVSource
    private let api: MadarAPI
    private var prepareTask: Task<Void, Never>?
    private var monitorTask: Task<Void, Never>?
    private var playbackToken = UUID()
    private var recoveryAttempts = 0
    private var isStopped = false

    init(baseURL: URL, source: IPTVSource, channel: IPTVChannel) {
        self.source = source
        self.channel = channel
        self.api = MadarAPI(baseURL: baseURL)
        player.automaticallyWaitsToMinimizeStalling = true
    }

    func start(force: Bool = false, resetRecovery: Bool = false) {
        if resetRecovery { recoveryAttempts = 0 }
        isStopped = false
        needsResume = false
        errorMessage = ""
        isPreparing = true
        statusText = force ? "استعادة البث دون خفض الجودة..." : "تجهيز البث المستقر..."
        bufferSeconds = 0
        playbackToken = UUID()
        let token = playbackToken

        prepareTask?.cancel()
        monitorTask?.cancel()
        player.pause()
        player.replaceCurrentItem(with: nil)

        prepareTask = Task { [weak self] in
            guard let self else { return }
            do {
                _ = try await api.startPlayback(sourceID: source.id, channelID: channel.id, force: force)
                for attempt in 0..<32 {
                    try Task.checkCancellation()
                    guard token == playbackToken, !isStopped else { return }

                    if await api.playlistReady() {
                        let url = try await api.playlistURL()
                        attach(url: url, token: token)
                        return
                    }

                    if attempt % 4 == 3,
                       let health = try? await api.transcodeStatus(),
                       health.status == "failed" {
                        throw MadarAPI.APIError.server("القناة غير متاحة من المصدر الآن")
                    }
                    statusText = "بناء ذاكرة البث... \(min(99, Int(Double(attempt + 1) / 32.0 * 100)))٪"
                    try await Task.sleep(nanoseconds: 500_000_000)
                }
                throw MadarAPI.APIError.playlistTimeout
            } catch is CancellationError {
                return
            } catch {
                guard token == playbackToken, !isStopped else { return }
                isPreparing = false
                errorMessage = error.localizedDescription
                statusText = "تعذر تشغيل القناة"
            }
        }
    }

    func switchChannel(to newChannel: IPTVChannel) {
        channel = newChannel
        recoveryAttempts = 0
        start(force: false)
    }

    func retry() {
        recoveryAttempts = 0
        start(force: true)
    }

    func stopForBackground() {
        guard !isStopped else { return }
        stopPlayer(stopServer: true)
        needsResume = true
        statusText = "توقف البث أثناء وجود التطبيق في الخلفية"
    }

    func stop() {
        stopPlayer(stopServer: true)
    }

    private func attach(url: URL, token: UUID) {
        guard token == playbackToken, !isStopped else { return }
        let item = AVPlayerItem(url: url)
        item.preferredForwardBufferDuration = 18
        player.replaceCurrentItem(with: item)
        player.play()
        isPreparing = false
        statusText = "بث مباشر — الجودة الأصلية"
        beginMonitoring(item: item, token: token)
    }

    private func beginMonitoring(item: AVPlayerItem, token: UUID) {
        monitorTask?.cancel()
        monitorTask = Task { [weak self] in
            guard let self else { return }
            var waitingSeconds = 0
            var tick = 0
            while !Task.isCancelled, token == playbackToken, !isStopped {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, token == playbackToken, !isStopped else { return }
                tick += 1

                if let range = item.loadedTimeRanges.last?.timeRangeValue {
                    let bufferedEnd = CMTimeGetSeconds(CMTimeRangeGetEnd(range))
                    let current = CMTimeGetSeconds(player.currentTime())
                    if bufferedEnd.isFinite, current.isFinite {
                        bufferSeconds = max(0, bufferedEnd - current)
                    }
                }

                switch player.timeControlStatus {
                case .playing:
                    waitingSeconds = 0
                    statusText = "بث مباشر — مخزون \(Int(bufferSeconds.rounded())) ث"
                case .waitingToPlayAtSpecifiedRate:
                    waitingSeconds += 1
                    statusText = "استعادة البث من الذاكرة..."
                case .paused:
                    if !needsResume { statusText = "متوقف مؤقتًا" }
                @unknown default:
                    break
                }

                if item.status == .failed {
                    recoverFromStall(message: "تعذر فك البث؛ إعادة المحاولة")
                    return
                }
                if waitingSeconds >= 10 {
                    recoverFromStall(message: "طال انتظار البيانات؛ استعادة البث")
                    return
                }
                if tick % 5 == 0,
                   let health = try? await api.transcodeStatus(),
                   health.status == "stalled" || health.status == "failed" {
                    recoverFromStall(message: "توقف وصول المقاطع؛ استعادة البث")
                    return
                }
            }
        }
    }

    private func recoverFromStall(message: String) {
        guard recoveryAttempts < 3, !isStopped else {
            isPreparing = false
            errorMessage = "لم يستقر المصدر بعد 3 محاولات. جرّب القناة مرة أخرى."
            return
        }
        recoveryAttempts += 1
        statusText = "\(message) (\(recoveryAttempts)/3)"
        start(force: true)
    }

    private func stopPlayer(stopServer: Bool) {
        isStopped = true
        playbackToken = UUID()
        prepareTask?.cancel()
        monitorTask?.cancel()
        prepareTask = nil
        monitorTask = nil
        player.pause()
        player.replaceCurrentItem(with: nil)
        bufferSeconds = 0
        isPreparing = false
        if stopServer {
            Task { await api.stopPlayback() }
        }
    }
}

struct NativePlayerView: View {
    @EnvironmentObject private var catalog: CatalogStore
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.scenePhase) private var scenePhase

    let request: PlayRequest
    @StateObject private var model: NativePlayerModel
    @State private var currentIndex: Int
    @State private var isImmersive = false
    @State private var fillVideo = false

    init(baseURL: URL, request: PlayRequest) {
        self.request = request
        _model = StateObject(
            wrappedValue: NativePlayerModel(baseURL: baseURL, source: request.source, channel: request.channel)
        )
        _currentIndex = State(initialValue: request.playlist.firstIndex(of: request.channel) ?? 0)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if isImmersive {
                ZStack {
                    AVPlayerController(
                        player: model.player,
                        videoGravity: fillVideo ? .resizeAspectFill : .resizeAspect
                    )
                    .edgesIgnoringSafeArea(.all)
                    playbackStatusOverlay
                    immersiveControls
                }
            } else {
                VStack(spacing: 0) {
                    playerHeader

                    ZStack {
                        AVPlayerController(player: model.player, videoGravity: .resizeAspect)
                            .ignoresSafeArea(.container, edges: .horizontal)
                        playbackStatusOverlay
                    }

                    playerFooter
                }
            }
        }
        .statusBarHidden(true)
        .onAppear { model.start(resetRecovery: true) }
        .onDisappear { model.stop() }
        .onChange(of: scenePhase) { phase in
            if phase != .active { model.stopForBackground() }
        }
    }

    private var playerHeader: some View {
        HStack(spacing: 12) {
            Button {
                model.stop()
                catalog.dismissPlayer()
                presentationMode.wrappedValue.dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.12)))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(model.channel.name)
                    .font(.headline)
                    .lineLimit(1)
                Text("\(request.source.name) • Developed by enawi")
                    .font(.caption)
                    .foregroundColor(Color.madarAccent)
                    .lineLimit(1)
            }
            Spacer()

            Button(action: { isImmersive = true }) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.headline)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color.white.opacity(0.12)))
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .frame(height: 58)
        .background(Color.madarPanel)
    }

    private var playerFooter: some View {
        HStack(spacing: 14) {
            Button {
                move(by: -1)
            } label: {
                Label("السابق", systemImage: "backward.end.fill")
            }
            .disabled(currentIndex <= 0)

            VStack(spacing: 3) {
                Text(model.statusText)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text("مخزون \(Int(model.bufferSeconds.rounded())) ثانية")
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity)

            Button {
                move(by: 1)
            } label: {
                Label("التالي", systemImage: "forward.end.fill")
            }
            .disabled(currentIndex >= request.playlist.count - 1)
        }
        .labelStyle(IconOnlyLabelStyle())
        .foregroundColor(.white)
        .padding(.horizontal, 18)
        .frame(height: 66)
        .background(Color.madarPanel)
    }

    private func statusCard(
        progress: Bool,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) -> some View {
        VStack(spacing: 13) {
            if progress { ProgressView().accentColor(Color.madarAccent).scaleEffect(1.2) }
            BrandMark(size: 50)
            Text(model.errorMessage.isEmpty ? model.statusText : model.errorMessage)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .foregroundColor(.white)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.headline)
                    .foregroundColor(Color.madarBackground)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.madarAccent))
            }
        }
        .padding(22)
        .frame(maxWidth: 330)
        .background(RoundedRectangle(cornerRadius: 22).fill(Color.madarPanel.opacity(0.96)))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.madarAccent.opacity(0.24)))
        .padding(20)
    }

    private func move(by offset: Int) {
        let next = currentIndex + offset
        guard request.playlist.indices.contains(next) else { return }
        currentIndex = next
        model.switchChannel(to: request.playlist[next])
    }

    @ViewBuilder
    private var playbackStatusOverlay: some View {
        if model.isPreparing {
            statusCard(progress: true)
        } else if model.needsResume {
            statusCard(progress: false, actionTitle: "استئناف البث") { model.retry() }
        } else if !model.errorMessage.isEmpty {
            statusCard(progress: false, actionTitle: "إعادة المحاولة") { model.retry() }
        }
    }

    private var immersiveControls: some View {
        VStack {
            HStack(spacing: 12) {
                Button(action: { isImmersive = false }) {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.black.opacity(0.62)))
                }
                Button(action: { fillVideo.toggle() }) {
                    Image(systemName: fillVideo ? "rectangle.arrowtriangle.2.inward" : "rectangle.arrowtriangle.2.outward")
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.black.opacity(0.62)))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.channel.name).font(.subheadline.weight(.bold)).lineLimit(1)
                    Text(fillVideo ? "ملء الشاشة مع قص الحواف" : "عرض الصورة كاملة")
                        .font(.caption2)
                        .foregroundColor(Color.madarAccent)
                }
                Spacer()
            }
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.top, 8)
            Spacer()
        }
    }
}

private struct AVPlayerController: UIViewControllerRepresentable {
    let player: AVPlayer
    let videoGravity: AVLayerVideoGravity

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true
        controller.allowsPictureInPicturePlayback = false
        controller.updatesNowPlayingInfoCenter = false
        controller.videoGravity = videoGravity
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {
        if controller.player !== player { controller.player = player }
        if controller.videoGravity != videoGravity { controller.videoGravity = videoGravity }
    }
}
