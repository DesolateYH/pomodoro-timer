// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Pomodoro",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "PomodoroCore", targets: ["PomodoroCore"]),
        .executable(name: "Pomodoro", targets: ["Pomodoro"]),
    ],
    targets: [
        .target(
            name: "PomodoroCore",
            path: "Sources/PomodoroCore"
        ),
        .executableTarget(
            name: "Pomodoro",
            dependencies: ["PomodoroCore"],
            path: "Sources/Pomodoro"
        ),
        // The Command Line Tools installation does not ship XCTest, so the core
        // logic is verified by a dependency-free runner (`swift run PomodoroCoreChecks`).
        .executableTarget(
            name: "PomodoroCoreChecks",
            dependencies: ["PomodoroCore"],
            path: "Tests/PomodoroCoreChecks"
        ),
    ]
)
