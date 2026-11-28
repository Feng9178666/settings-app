import Foundation
import ActivityKit
import UIKit

@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published var deviceRunning = false
    @Published var deliveryRunning = false
    @Published var deliveryStageIndex = 0

    private var deviceActivity: Activity<DeviceStatusAttributes>?
    private var deliveryActivity: Activity<DeliveryAttributes>?

    private let stages = ["商家已接单", "骑手已接单", "骑手已取餐", "配送中", "订单已送达"]

    var authorized: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    // MARK: - 设备状态

    func startDeviceStatus() {
        Task {
            let attributes = DeviceStatusAttributes(
                deviceName: UIDevice.current.name,
                systemVersion: UIDevice.current.systemVersion
            )
            let state = DeviceStatusAttributes.ContentState(
                battery: DeviceInfo.batteryPercent,
                freeSpace: AboutInfo.availableCapacity,
                memory: DeviceInfo.memoryText
            )
            deviceActivity = try? Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil)
            )
            deviceRunning = deviceActivity != nil
        }
    }

    func updateDeviceStatus() {
        Task {
            let state = DeviceStatusAttributes.ContentState(
                battery: DeviceInfo.batteryPercent,
                freeSpace: AboutInfo.availableCapacity,
                memory: DeviceInfo.memoryText
            )
            await deviceActivity?.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    func endDeviceStatus() {
        Task {
            await deviceActivity?.end(nil, dismissalPolicy: .immediate)
            deviceActivity = nil
            deviceRunning = false
        }
    }

    // MARK: - 外卖配送

    func startDelivery() {
        Task {
            deliveryStageIndex = 0
            let attributes = DeliveryAttributes(storeName: "华莱士 · 中山路店", orderTitle: "香辣鸡腿堡套餐")
            let state = contentState(index: 0)
            deliveryActivity = try? Activity.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil)
            )
            deliveryRunning = deliveryActivity != nil
        }
    }

    func advanceDelivery() {
        Task {
            guard deliveryRunning else { return }
            deliveryStageIndex = min(deliveryStageIndex + 1, stages.count - 1)
            let state = contentState(index: deliveryStageIndex)
            await deliveryActivity?.update(ActivityContent(state: state, staleDate: nil))
            if deliveryStageIndex == stages.count - 1 {
                deliveryRunning = false
            }
        }
    }

    func endDelivery() {
        Task {
            await deliveryActivity?.end(nil, dismissalPolicy: .immediate)
            deliveryActivity = nil
            deliveryRunning = false
            deliveryStageIndex = 0
        }
    }

    private func contentState(index: Int) -> DeliveryAttributes.ContentState {
        let progress = Double(index) / Double(max(stages.count - 1, 1))
        let eta = max(0, 32 - index * 8)
        return DeliveryAttributes.ContentState(
            stage: stages[index],
            etaMinutes: eta,
            progress: progress,
            riderName: "王师傅"
        )
    }
}
