import AppKit
import PomodoroCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, 18)
                .padding(.horizontal, 22)
                .padding(.bottom, 10)

            ScrollView {
                VStack(spacing: 14) {
                    durationSection
                    automationSection
                    reminderSection
                    footer
                }
                .padding(.horizontal, 22)
                .padding(.top, 2)
                .padding(.bottom, 20)
            }
        }
        .frame(width: AppMetrics.popoverWidth, height: AppMetrics.popoverHeight, alignment: .top)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    model.showingSettings = false
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.cardStroke, lineWidth: 1))
                    .contentShape(Circle())
            }
            .buttonStyle(PressableButtonStyle())
            .help("返回计时器")
            .accessibilityLabel("返回计时器")

            Text("设置")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.textPrimary)

            Spacer()

            Text("自动保存")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(Theme.trackSoft))
        }
        .frame(height: 32)
    }

    // MARK: - Duration

    private var durationSection: some View {
        SettingsSection(
            title: "时长",
            footer: "修改后会立即应用到尚未开始的计时；进行中的番茄沿用开始时的时长。"
        ) {
            StepperRow(
                title: "专注时长",
                value: model.binding(\.focusMinutes),
                range: PomodoroSettings.focusRange,
                unit: "分钟"
            )
            SettingsDivider()
            StepperRow(
                title: "短休息",
                value: model.binding(\.shortBreakMinutes),
                range: PomodoroSettings.shortBreakRange,
                unit: "分钟"
            )
            SettingsDivider()
            StepperRow(
                title: "长休息",
                value: model.binding(\.longBreakMinutes),
                range: PomodoroSettings.longBreakRange,
                unit: "分钟"
            )
            SettingsDivider()
            StepperRow(
                title: "长休息间隔",
                prefix: "每",
                value: model.binding(\.longBreakInterval),
                range: PomodoroSettings.longBreakIntervalRange,
                unit: "个番茄"
            )
        }
    }

    // MARK: - Automation

    private var automationSection: some View {
        SettingsSection(title: "自动开始") {
            ToggleRow(
                title: "自动开始休息",
                subtitle: "专注结束后立即开始休息倒计时",
                isOn: model.binding(\.autoStartBreaks)
            )
            SettingsDivider()
            ToggleRow(
                title: "自动开始专注",
                subtitle: "休息结束后立即开始下一个番茄",
                isOn: model.binding(\.autoStartFocus)
            )
        }
    }

    // MARK: - Reminders

    private var reminderSection: some View {
        SettingsSection(title: "提醒") {
            soundPicker
            SettingsDivider()
            notificationStatusRow
            SettingsDivider()
            testReminderRow
        }
    }

    private var soundPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("完成提示音")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Button {
                    model.playPreviewSound()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 10, weight: .semibold))
                        Text("试听")
                    }
                }
                .buttonStyle(SoftButtonStyle(tint: Theme.focus))
                .disabled(model.settings.sound == .none)
                .help(model.settings.sound == .none ? "当前为静音" : "试听提示音")
            }

            HStack(spacing: 6) {
                ForEach(PomodoroSound.allCases, id: \.self) { sound in
                    soundChip(sound)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func soundChip(_ sound: PomodoroSound) -> some View {
        let selected = model.settings.sound == sound
        return Button {
            model.setSetting(\.sound, to: sound)
        } label: {
            Text(sound.title)
                .font(.system(size: 12, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Theme.focus : Theme.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(selected ? Theme.focus.opacity(0.13) : Theme.trackSoft)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(selected ? Theme.focus.opacity(0.45) : Color.clear, lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle(pressedScale: 0.97))
        .accessibilityLabel("\(sound.title)提示音")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var notificationStatusRow: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("系统通知")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                Text(permissionDescription)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(1.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            permissionAccessory
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private var permissionDescription: String {
        switch model.notificationPermission {
        case .authorized:
            return "已开启，结束时发送系统通知。"
        case .denied:
            return "未开启，到时将以弹窗方式提醒。可在系统设置中允许通知。"
        case .notDetermined:
            return "开始计时后，系统会询问是否允许通知。"
        case .unknown:
            return "正在检查通知权限…"
        }
    }

    @ViewBuilder
    private var permissionAccessory: some View {
        switch model.notificationPermission {
        case .authorized:
            HStack(spacing: 4) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 11, weight: .semibold))
                Text("已开启")
                    .font(.system(size: 11.5, weight: .semibold))
            }
            .foregroundStyle(Theme.success)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(Theme.success.opacity(0.12)))
            .fixedSize()
        case .denied:
            Button("去开启") {
                model.openNotificationSettings()
            }
            .buttonStyle(SoftButtonStyle(tint: Theme.focus))
            .fixedSize()
            .help("打开系统设置中的通知权限")
        case .notDetermined, .unknown:
            EmptyView()
        }
    }

    private var testReminderRow: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("测试提醒")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                Text("发送测试通知并播放当前提示音")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 6)
            Button("测试") {
                model.sendTestReminder()
            }
            .buttonStyle(SoftButtonStyle(tint: Theme.focus))
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Text("番茄钟 1.0.0")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
                Text("·")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary.opacity(0.7))
                Button("退出应用") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.focus)
                .help("退出番茄钟")
                .accessibilityLabel("退出番茄钟")
            }
            Text("数据仅保存在本机，无需联网")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary.opacity(0.85))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
        .padding(.bottom, 4)
    }
}
