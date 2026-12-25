import CompanionCore
import Foundation
import LocalLLMKit
import Observation
import UIKit
import WerewolfCore
import os

/// AI モデルの取得・読み込み・文章作り。推論は LocalMind の LocalLLMKit に任せる
@Observable
final class ModelStore {
    enum State: Equatable {
        case checking
        case unsupported
        case missing(error: String?)
        case downloading(Double)
        case loading
        case ready
        case failed(String)
    }

    private static let standard = ModelDescriptor.gguf(
        repositoryID: "google/gemma-4-E2B-it-qat-q4_0-gguf", file: "gemma-4-E2B_q4_0-it.gguf", displayName: "Gemma 4 E2B",
        approximateSizeMB: 3_350, recommendedRAMGB: 8, contextCharacterBudget: 8_000)
    /// メモリが 12GB 以上の端末で使う、一段大きいモデル
    private static let large = ModelDescriptor.gguf(
        repositoryID: "google/gemma-4-E4B-it-qat-q4_0-gguf", file: "gemma-4-E4B_q4_0-it.gguf", displayName: "Gemma 4 E4B",
        approximateSizeMB: 5_155, recommendedRAMGB: 12, contextCharacterBudget: 8_000)
    /// この端末で動く、いちばん大きいモデル。どれも動かないなら nil
    private static let best = [large, standard].first { model in
        // シミュレータは CPU で動かすので、GPU のメモリの上限は見ない
        DeviceProfile.current.fits(model)
            && (!LocalEngineProvider.isMLXSupported || DeviceProfile.current.canLoad(model))
    }
    static let descriptor = best ?? standard
    static let downloadSize = String(format: "%.1fGB", Double(descriptor.approximateSizeMB) / 1_000)
    private static let settings = GenerationSettings(temperature: 0.8, maxResponseTokens: 120, thinkingEnabled: false)
    private static let logger = Logger(subsystem: "com.utsugumi.aiwerewolf", category: "model")

    private(set) var state = State.checking

    @ObservationIgnored private var registry: InstalledModelRegistry?
    @ObservationIgnored private var provider: LocalEngineProvider?
    @ObservationIgnored private var engine: (any ChatEngine)?
    @ObservationIgnored private var download: Task<Void, Never>?

    func prepare() async {
        guard state == .checking else { return }
        guard Self.best != nil else {
            state = .unsupported
            return
        }
        do {
            var root = URL.applicationSupportDirectory.appending(path: "Models", directoryHint: .isDirectory)
            let registry = try InstalledModelRegistry(root: root)
            // 取り直せる 3GB を iCloud のバックアップに入れない
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try root.setResourceValues(values)
            self.registry = registry
            provider = LocalEngineProvider(registry: registry)
            if await registry.isInstalled(Self.descriptor.id) { await load() } else { state = .missing(error: nil) }
        } catch {
            fail(error)
        }
        for await _ in NotificationCenter.default.notifications(named: UIApplication.didReceiveMemoryWarningNotification) {
            await provider?.releaseReusableState()
        }
    }

    func startDownload() {
        guard let registry, download == nil else { return }
        state = .downloading(0)
        // 画面が消えるとアプリが止まり、取得も止まる
        UIApplication.shared.isIdleTimerDisabled = true
        download = Task {
            defer {
                download = nil
                UIApplication.shared.isIdleTimerDisabled = false
            }
            do {
                _ = try await HubModelDownloader(registry: registry).download(Self.descriptor) { progress in
                    Task { @MainActor [weak self] in
                        guard let self, case .downloading = self.state else { return }
                        self.state = .downloading(progress.fractionCompleted)
                    }
                }
                await load()
            } catch where DownloadRetryPolicy.isCancellation(error) {
                state = .missing(error: nil)
            } catch {
                Self.logger.error("Download failed: \(error, privacy: .public)")
                state = .missing(error: "ダウンロードできませんでした。通信と空き容量（\(Self.downloadSize)以上）を確かめて、OKを押してもう一度お試しください。")
            }
        }
    }

    func retryLoading() async { await load() }

    private func load() async {
        guard let provider else { return }
        state = .loading
        do {
            engine = try await provider.chatEngine(for: Self.descriptor)
            state = .ready
        } catch {
            fail(error)
        }
    }

    private func fail(_ error: any Error) {
        Self.logger.error("Model is unavailable: \(error, privacy: .public)")
        state = .failed("AIを準備できませんでした。ほかのアプリを閉じて、もう一度お試しください。")
    }

    /// セリフを 1 つ書く。アプリが裏にあるあいだは GPU を使えないので、戻るまで待ち、失敗したら 1 回だけやり直す
    func write(history: [String], prompt: String) async throws -> String {
        guard let engine else { throw ChatEngineError.modelNotInstalled(id: Self.descriptor.id) }
        let request = ChatRequest(
            systemPrompt: SpeechPrompt.system, history: history.map { ChatMessage(role: .user, content: $0) },
            userMessage: prompt, options: Self.settings)
        await Self.waitUntilActive()
        do {
            return try await generate(engine, request)
        } catch {
            try Task.checkCancellation()
            Self.logger.error("Generation failed, retrying once: \(error, privacy: .public)")
            await Self.waitUntilActive()
            return try await generate(engine, request)
        }
    }

    private func generate(_ engine: any ChatEngine, _ request: ChatRequest) async throws -> String {
        #if MEASURE
        let start = ContinuousClock.now
        #endif
        var message = ChatMessage(role: .assistant, content: "")
        for try await event in engine.streamResponse(to: request) { message = message.appending(event) }
        try Task.checkCancellation()
        #if MEASURE
        Measure.log(String(format: "speech %.2fs %d字", (ContinuousClock.now - start) / .seconds(1), message.content.count))
        #endif
        return message.content
    }

    private static func waitUntilActive() async {
        let activations = NotificationCenter.default.notifications(named: UIApplication.didBecomeActiveNotification)
        guard UIApplication.shared.applicationState == .background else { return }
        for await _ in activations { return }
    }
}
