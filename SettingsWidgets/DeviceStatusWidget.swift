import ActivityKit
import WidgetKit
import SwiftUI

/// 设备状态常驻：齿轮 + 电量，展开显示设备名、系统版本、可用容量、运行内存
struct DeviceStatusLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DeviceStatusAttributes.self) { context in
            HStack(spacing: 14) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.gray)

                VStack(alignment: .leading, spacing: 3) {
                    Text(context.attributes.deviceName)
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(1)
                    Text("iOS \(context.attributes.systemVersion) · 可用 \(context.state.freeSpace)")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(context.state.battery)%")
                        .font(.system(size: 20, weight: .semibold))
                    Text("内存 \(context.state.memory)")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(.secondarySystemBackground))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.gray)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.battery)%")
                        .font(.system(size: 22, weight: .semibold))
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.attributes.deviceName)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1)
                        Text("iOS \(context.attributes.systemVersion)")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 10) {
                        infoCell("可用容量", context.state.freeSpace)
                        infoCell("运行内存", context.state.memory)
                    }
                }
            } compactLeading: {
                Image(systemName: "gearshape.fill")
                    .foregroundStyle(.gray)
            } compactTrailing: {
                Text("\(context.state.battery)%")
                    .font(.system(size: 13, weight: .semibold))
            } minimal: {
                Image(systemName: "gearshape.fill")
                    .foregroundStyle(.gray)
            }
            .keylineTint(.gray)
        }
    }

    private func infoCell(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 14, weight: .semibold))
        }
        .frame(maxWidth: .infinity)
    }
}
