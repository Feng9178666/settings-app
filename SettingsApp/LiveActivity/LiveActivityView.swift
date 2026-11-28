import SwiftUI

/// 灵动岛 / 实时活动测试页
struct LiveActivityView: View {
    @ObservedObject private var manager = LiveActivityManager.shared

    var body: some View {
        List {
            Section {
                Text(manager.authorized ? "实时活动已开启" : "实时活动未开启，请到系统设置里允许")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }

            Section("设备状态常驻") {
                Button {
                    manager.startDeviceStatus()
                } label: {
                    rowTitle("开始", detail: manager.deviceRunning ? "运行中" : "")
                }

                Button {
                    manager.updateDeviceStatus()
                } label: {
                    rowTitle("刷新状态", detail: "")
                }
                .disabled(!manager.deviceRunning)

                Button(role: .destructive) {
                    manager.endDeviceStatus()
                } label: {
                    rowTitle("结束", detail: "")
                }
                .disabled(!manager.deviceRunning)
            }

            Section("外卖配送") {
                Button {
                    manager.startDelivery()
                } label: {
                    rowTitle("开始", detail: manager.deliveryRunning ? "运行中" : "")
                }

                Button {
                    manager.advanceDelivery()
                } label: {
                    rowTitle("推进一单", detail: "")
                }
                .disabled(!manager.deliveryRunning)

                Button(role: .destructive) {
                    manager.endDelivery()
                } label: {
                    rowTitle("结束", detail: "")
                }
                .disabled(!manager.deliveryRunning)
            }
        }
        .navigationTitle("实时活动")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func rowTitle(_ title: String, detail: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            if !detail.isEmpty {
                Text(detail)
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: RowMetrics.height)
    }
}
