import SwiftUI

struct ContentView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ZStack(alignment: .top) {
            Theme.background
                .ignoresSafeArea()

            if model.showingSettings {
                SettingsView(model: model)
                    .transition(.opacity.combined(with: .scale(scale: 0.985, anchor: .top)))
            } else {
                MainTimerView(model: model)
                    .transition(.opacity.combined(with: .scale(scale: 0.985, anchor: .top)))
            }
        }
        .frame(width: AppMetrics.popoverWidth, height: AppMetrics.popoverHeight, alignment: .top)
        .clipped()
        .animation(.easeInOut(duration: 0.2), value: model.showingSettings)
    }
}
