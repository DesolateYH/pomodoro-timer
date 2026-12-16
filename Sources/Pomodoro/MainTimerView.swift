import PomodoroCore
import SwiftUI

struct MainTimerView: View {
    @ObservedObject var model: AppModel
    @Namespace private var tabAnimation

    private var accent: Color {
        Theme.accent(for: model.phase)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, 18)
                .padding(.horizontal, 22)

            phaseTabs
                .padding(.top, 15)
                .padding(.horizontal, 22)

            Spacer(minLength: 6)

            timerRing

            Spacer(minLength: 6)

            controls

            statsCard
                .padding(.top, 16)
                .padding(.horizontal, 22)
                .padding(.bottom, 20)
        }
        .frame(width: AppMetrics.popoverWidth, height: AppMetrics.popoverHeight, alignment: .top)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            TomatoMarkView(size: 26)
            Text("番茄钟")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    model.showingSettings = true
                }
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                    .contentShape(Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .help("设置")
            .accessibilityLabel("打开设置")
        }
        .frame(height: 30)
    }

    // MARK: - Phase tabs

    private var phaseTabs: some View {
        HStack(spacing: 4) {
            ForEach(PomodoroPhase.allCases, id: \.self) { phase in
                phaseTab(phase)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Theme.trackSoft)
        )
    }

    private func phaseTab(_ phase: PomodoroPhase) -> some View {
        let isSelected = phase == model.phase
        let locked = model.status == .running
        let phaseAccent = Theme.accent(for: phase)

        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                model.selectPhase(phase)
            }
        } label: {
            HStack(spacing: 6) {
                Circle()
                    .fill(phaseAccent.opacity(isSelected ? 1 : 0.55))
                    .frame(width: 6, height: 6)
                Text(phase.title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? phaseAccent : Theme.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.card)
                        .shadow(color: Color.black.opacity(0.07), radius: 4, x: 0, y: 1)
                        .matchedGeometryEffect(id: "selectedPhaseTab", in: tabAnimation)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(locked)
        .opacity(locked && !isSelected ? 0.5 : 1)
        .help(locked ? "计时进行中，暂停后可切换阶段" : "切换到\(phase.title)")
        .accessibilityLabel("\(phase.title)阶段")
    }

    // MARK: - Timer ring

    private var timerRing: some View {
        ZStack {
            Circle()
                .fill(accent.opacity(0.13))
                .frame(width: 214, height: 214)
                .blur(radius: 28)

            Circle()
                .stroke(Theme.track, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .frame(width: 204, height: 204)

            Circle()
                .trim(from: 0, to: min(1, max(0, model.progress)))
                .stroke(
                    LinearGradient(
                        colors: [accent.opacity(0.72), accent, accent.opacity(0.9)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: 204, height: 204)
                .shadow(color: accent.opacity(0.28), radius: 8, x: 0, y: 3)
                .animation(.easeInOut(duration: 0.25), value: model.progress)

            VStack(spacing: 0) {
                statusPill
                Text(PomodoroFormat.time(model.remaining))
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 2)
                Text(ringCaption)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                cycleDots
                    .padding(.top, 10)
            }
            .frame(width: 178)
        }
        .frame(width: 236, height: 236)
        .animation(.easeInOut(duration: 0.25), value: model.phase)
    }

    private var statusPill: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(accent)
                .frame(width: 6, height: 6)
            Text(statusLabel)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(accent)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(accent.opacity(0.12)))
    }

    private var statusLabel: String {
        switch model.status {
        case .running:
            switch model.phase {
            case .focus:
                return "专注中"
            case .shortBreak:
                return "短休息中"
            case .longBreak:
                return "长休息中"
            }
        case .paused:
            return "已暂停"
        case .idle:
            return "准备开始"
        }
    }

    private var ringCaption: String {
        let interval = model.settings.longBreakInterval
        switch model.phase {
        case .focus:
            let current = min(model.focusesInCycle + 1, interval)
            return "第 \(current) / \(interval) 个番茄"
        case .shortBreak, .longBreak:
            return "已完成 \(model.focusesInCycle) / \(interval) 个番茄"
        }
    }

    private var cycleDots: some View {
        let interval = model.settings.longBreakInterval
        return HStack(spacing: 6) {
            ForEach(0..<interval, id: \.self) { index in
                let isDone = index < model.focusesInCycle
                let isCurrent = index == model.focusesInCycle && model.phase == .focus
                Circle()
                    .fill(isDone ? accent : (isCurrent ? accent.opacity(0.2) : Theme.track))
                    .frame(width: 7, height: 7)
                    .overlay {
                        if isCurrent {
                            Circle().stroke(accent.opacity(0.75), lineWidth: 1.2)
                        }
                    }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.focusesInCycle)
    }

    // MARK: - Controls

    private var controls: some View {
        HStack(spacing: 14) {
            circleButton(
                icon: "arrow.counterclockwise",
                label: "重置当前计时",
                enabled: model.canReset
            ) {
                withAnimation(.easeInOut(duration: 0.2)) {
                    model.resetTimer()
                }
            }

            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    model.toggleTimer()
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: model.status == .running ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                    Text(primaryTitle)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundStyle(.white)
                .frame(width: 164, height: 54)
                .background(
                    Capsule()
                        .fill(accent)
                        .shadow(color: accent.opacity(0.30), radius: 10, x: 0, y: 5)
                )
                .contentShape(Capsule())
            }
            .buttonStyle(PressableButtonStyle(pressedScale: 0.96))
            .help(model.status == .running ? "暂停计时" : "开始计时")
            .accessibilityLabel(primaryTitle)

            circleButton(
                icon: "forward.end.fill",
                label: model.phase == .focus ? "跳到休息" : "跳到专注",
                enabled: true
            ) {
                withAnimation(.easeInOut(duration: 0.2)) {
                    model.skipPhase()
                }
            }
        }
    }

    private var primaryTitle: String {
        switch model.status {
        case .running:
            return "暂停"
        case .paused:
            return model.phase == .focus ? "继续专注" : "继续休息"
        case .idle:
            switch model.phase {
            case .focus:
                return "开始专注"
            case .shortBreak:
                return "开始休息"
            case .longBreak:
                return "开始长休息"
            }
        }
    }

    private func circleButton(
        icon: String,
        label: String,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 46, height: 46)
                .background(
                    Circle()
                        .fill(Theme.card)
                        .shadow(color: Color.black.opacity(0.05), radius: 6, x: 0, y: 2)
                )
                .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.38)
        .help(label)
        .accessibilityLabel(label)
    }

    // MARK: - Today stats

    private var statsCard: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 3) {
                Text("今日完成")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(model.todayStats.completedFocusSessions)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accent)
                    Text("个番茄")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)

            Rectangle()
                .fill(Theme.cardStroke)
                .frame(width: 1, height: 30)

            VStack(alignment: .leading, spacing: 3) {
                Text("专注时长")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                Text(PomodoroFormat.minutesSummary(model.todayStats.focusMinutes))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 12)
        .cardSurface(cornerRadius: 16)
    }
}
