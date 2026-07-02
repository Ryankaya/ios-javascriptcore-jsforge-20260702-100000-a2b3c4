import SwiftUI

struct ContentView: View {
    @StateObject private var playgroundVM = PlaygroundViewModel()
    @StateObject private var benchmarkVM = BenchmarkViewModel()
    @StateObject private var replVM = REPLViewModel()
    @StateObject private var bridgeVM = BridgeViewModel()

    var body: some View {
        TabView {
            PlaygroundView()
                .environmentObject(playgroundVM)
                .tabItem {
                    Label("Playground", systemImage: "play.rectangle.fill")
                }

            BridgeView()
                .environmentObject(bridgeVM)
                .tabItem {
                    Label("Bridge", systemImage: "arrow.left.arrow.right.circle.fill")
                }

            BenchmarkView()
                .environmentObject(benchmarkVM)
                .tabItem {
                    Label("Benchmark", systemImage: "speedometer")
                }

            REPLView()
                .environmentObject(replVM)
                .tabItem {
                    Label("REPL", systemImage: "terminal.fill")
                }
        }
        .tint(Color("AccentColor"))
    }
}
