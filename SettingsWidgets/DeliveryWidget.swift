import ActivityKit
import WidgetKit
import SwiftUI

/// 外卖配送：骑手 + 阶段 + 倒计时 + 进度条
struct DeliveryLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DeliveryAttributes.self) { context in
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "bicycle")
                        .font(.system(size: 28))
                        .foregroundStyle(.orange)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.stage)
                            .font(.system(size: 16, weight: .semibold))
                        Text("\(context.attributes.storeName) · \(context.attributes.orderTitle)")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Text(context.state.etaMinutes > 0 ? "\(context.state.etaMinutes) 分钟" : "已送达")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.orange)
                }

                ProgressView(value: context.state.progress)
                    .tint(.orange)

                HStack {
                    Text("骑手 \(context.state.riderName)")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(context.state.stage)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(.secondarySystemBackground))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "bicycle")
                        .font(.system(size: 24))
                        .foregroundStyle(.orange)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.etaMinutes > 0 ? "\(context.state.etaMinutes) 分钟" : "已送达")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.orange)
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.stage)
                            .font(.system(size: 15, weight: .semibold))
                        Text(context.attributes.storeName)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        ProgressView(value: context.state.progress)
                            .tint(.orange)
                        HStack {
                            Text(context.attributes.orderTitle)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer()
                            Text("骑手 \(context.state.riderName)")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "bicycle")
                    .foregroundStyle(.orange)
            } compactTrailing: {
                Text(context.state.etaMinutes > 0 ? "\(context.state.etaMinutes)分" : "送达")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.orange)
            } minimal: {
                Image(systemName: "bicycle")
                    .foregroundStyle(.orange)
            }
            .keylineTint(.orange)
        }
    }
}
