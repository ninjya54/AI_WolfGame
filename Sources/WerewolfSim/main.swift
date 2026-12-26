import CompanionCore
import Foundation
import LocalLLMKit
import WerewolfCore

// 使い方: swift run -c release WerewolfSim <qwen|gemma|gemma-e4b> [試合数] [me]
// me を付けると、決まった質問をする人間役（ハル）が 1 人入る。人間への返事を読むために使う
// 同じ種の試合は展開が同じなので、モデルごとのセリフだけを見比べられる。記録は private/reports/ に書く

let models: [String: ModelDescriptor] = [
    "qwen": .gguf(
        repositoryID: "unsloth/Qwen3.5-4B-GGUF", file: "Qwen3.5-4B-Q4_K_M.gguf", displayName: "Qwen3.5 4B",
        approximateSizeMB: 2_741, recommendedRAMGB: 8, contextCharacterBudget: 8_000, supportsThinking: true),
    "gemma": .gguf(
        repositoryID: "google/gemma-4-E2B-it-qat-q4_0-gguf", file: "gemma-4-E2B_q4_0-it.gguf", displayName: "Gemma 4 E2B",
        approximateSizeMB: 3_350, recommendedRAMGB: 8, contextCharacterBudget: 8_000),
    "gemma-e4b": .gguf(
        repositoryID: "google/gemma-4-E4B-it-qat-q4_0-gguf", file: "gemma-4-E4B_q4_0-it.gguf", displayName: "Gemma 4 E4B",
        approximateSizeMB: 5_155, recommendedRAMGB: 12, contextCharacterBudget: 8_000),
]

struct Attempt {
    let problems: [SpeechCheck.Problem]
    let seconds: Double
    let usage: GenerationUsage?
}

func generate(_ engine: any ChatEngine, _ request: ChatRequest) async throws -> (text: String, usage: GenerationUsage?) {
    var message = ChatMessage(role: .assistant, content: "")
    var usage: GenerationUsage?
    for try await event in engine.streamResponse(to: request) {
        if case .usage(let value) = event { usage = value }
        message = message.appending(event)
    }
    return (message.content, usage)
}

func summary(_ speeches: [[Attempt]]) -> String {
    let attempts = speeches.flatMap { $0 }
    let first = speeches.compactMap(\.first)
    let seconds = attempts.map(\.seconds).sorted()
    let usages = attempts.compactMap(\.usage)
    func percent(_ part: Int, _ whole: Int) -> String { String(format: "%.0f%%", 100 * Double(part) / Double(max(1, whole))) }
    let failures = SpeechCheck.Problem.allCases
        .map { problem in (problem.rawValue, first.count { $0.problems.contains(problem) }) }.filter { $0.1 > 0 }
        .map { "\($0.0) \($0.1)" }.joined(separator: "、")
    let retried = speeches.count { $0.count > 1 }
    let failed = speeches.count { $0.last?.problems.isEmpty == false }
    let prompt = usages.reduce(0) { $0 + $1.promptTokens }
    let reused = usages.reduce(0) { $0 + $1.reusedPromptTokens }
    let generated = usages.reduce(0) { $0 + $1.generatedTokens }
    return """
        - セリフ: \(speeches.count)
        - 1 回目で点検に落ちた: \(retried)（\(percent(retried, speeches.count))）  内訳: \(failures.isEmpty ? "なし" : failures)
        - 書き直しても落ち、定型文にした: \(failed)（\(percent(failed, speeches.count))）
        - 1 回の生成の時間（Mac）: 中央値 \(String(format: "%.2f", seconds[seconds.count / 2])) 秒、最長 \(String(format: "%.2f", seconds.last ?? 0)) 秒
        - 1 回の平均: 新たに読み込んだトークン \((prompt - reused) / max(1, usages.count))、書いたトークン \(generated / max(1, usages.count))
        - プロンプトの使い回し率: \(percent(reused, prompt))
        """
}

setvbuf(stdout, nil, _IOLBF, 0)
let arguments = CommandLine.arguments
guard arguments.count >= 2, let descriptor = models[arguments[1]], let file = descriptor.modelFile,
      let games = arguments.count > 2 ? Int(arguments[2]) : 3, games > 0
else {
    print("使い方: WerewolfSim <\(models.keys.sorted().joined(separator: "|"))> [試合数]")
    exit(2)
}

let folder = URL(fileURLWithPath: "Models", isDirectory: true)
guard FileManager.default.fileExists(atPath: folder.appendingPathComponent(file).path) else {
    print("Models/\(file) がありません。https://huggingface.co/\(descriptor.repositoryID) から取得してください")
    exit(1)
}
// 台帳はルートの中のフォルダを指す決まりなので、ひとつ上をルートにする
let registry = try InstalledModelRegistry(root: folder.appendingPathComponent(".registry"))
let linked = folder.appendingPathComponent(".registry/files", isDirectory: true)
try FileManager.default.createDirectory(at: linked, withIntermediateDirectories: true)
let link = linked.appendingPathComponent(file)
if !FileManager.default.fileExists(atPath: link.path) {
    try FileManager.default.linkItem(at: folder.appendingPathComponent(file), to: link)
}
try await registry.register(id: descriptor.id, directory: linked, files: [file])
let engine = try await LocalEngineProvider(registry: registry).chatEngine(for: descriptor)

let questions = ["昨夜はどこにいたの？", "今いちばん怪しいのは誰だと思う？", "どうしてそう言えるの？", "ちょっと怖くなってきたね。", "みんなはどう思う？"]
let me = Player(id: 5, name: "ハル", persona: "")
let seat = HumanSeat(
    id: me.id,
    act: { state, options in
        let turn = state.events.count
        let move = options[turn * 7 % options.count]
        return (move, SpeechPrompt.fallback(state, speaker: me, move: move) + questions[turn % questions.count])
    },
    vote: { state in state.alive.first { $0 != me.id }! }, night: { $1[0] })
let hasHuman = arguments.contains("me")

let settings = GenerationSettings(temperature: 0.8, maxResponseTokens: 120, thinkingEnabled: false)
var allSpeeches: [[Attempt]] = []
var transcript = ""

for seed in 1...games {
    let scenario = Scenario.all[(seed - 1) % Scenario.all.count]
    transcript += "\n## 試合 \(seed)：\(scenario.title)\n\n"
    var notes: [String] = []
    var random = SeededGenerator(seed: UInt64(seed))
    let players = Player.cast(for: scenario, count: hasHuman ? 4 : 5, guest: hasHuman ? me.name : "", using: &random) + (hasHuman ? [me] : [])
    let end = try await GameRunner(scenario: scenario, players: players, seed: UInt64(seed)).run(human: hasHuman ? seat : nil) { state, speaker, move in
        var runs: [(seconds: Double, usage: GenerationUsage?)] = []
        let written = try await SpeechWriter.write(state, speaker: speaker, move: move) { history, prompt in
            let start = ContinuousClock.now
            let output = try await generate(engine, ChatRequest(
                systemPrompt: SpeechPrompt.system, history: history.map { ChatMessage(role: .user, content: $0) },
                userMessage: prompt, options: settings))
            runs.append(((ContinuousClock.now - start) / .seconds(1), output.usage))
            return output.text
        }
        allSpeeches.append(runs.enumerated().map { index, run in
            Attempt(
                problems: index < written.rejected.count ? written.rejected[index].problems : [],
                seconds: run.seconds, usage: run.usage)
        })
        notes.append(written.rejected.map {
            "  - ✗ \($0.problems.map(\.rawValue).joined(separator: "・"))：\($0.text)\n"
        }.joined() + (written.isFixed ? "  - → 定型文\n" : ""))
        return written.text
    }
    transcript += "役職: " + end.players.map { "\($0.name)=\(end.roles[$0.id]?.rawValue ?? "?")" }.joined(separator: "、") + "\n\n"
    transcript += SpeechPrompt.background(end) + "\n\n"
    var remaining = notes[...]
    for (event, line) in zip(end.events, SpeechPrompt.log(end)) {
        transcript += "- \(line)\n"
        if case .speech(let id, _, _) = event, !hasHuman || id != me.id { transcript += remaining.popFirst() ?? "" }
    }
    print("試合 \(seed) 終了")
}

let report = "# \(descriptor.displayName)（\(games) 試合）\n\n" + summary(allSpeeches) + "\n" + transcript
try FileManager.default.createDirectory(atPath: "private/reports", withIntermediateDirectories: true)
try report.write(toFile: "private/reports/\(arguments[1]).md", atomically: true, encoding: .utf8)
print(summary(allSpeeches))
print("記録: private/reports/\(arguments[1]).md")
// 普通に終わると、モデルを読み込んだまま llama.cpp の後片付けが走って落ちる。書き終えているので片付けずに終わる
_exit(0)
