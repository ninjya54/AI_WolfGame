// swift-tools-version: 6.2

import PackageDescription

/// 人狼ゲームの進行（WerewolfCore）と、Mac で AI だけの試合を流す試作（WerewolfSim）。
/// 推論は LocalMind の LocalLLMKit をそのまま使う。
let package = Package(
    name: "Werewolf",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [.library(name: "WerewolfCore", targets: ["WerewolfCore"])],
    dependencies: [
        .package(path: "../AI_LLM/Packages/CompanionCore"),
        .package(path: "../AI_LLM/Packages/LocalLLMKit"),
    ],
    targets: [
        // 進行を、呼び出した側（アプリでは画面と同じ MainActor）で動かす
        .target(name: "WerewolfCore", swiftSettings: [.enableUpcomingFeature("NonisolatedNonsendingByDefault")]),
        .executableTarget(name: "WerewolfSim", dependencies: ["WerewolfCore", "CompanionCore", "LocalLLMKit"]),
        .testTarget(name: "WerewolfCoreTests", dependencies: ["WerewolfCore"]),
    ]
)
