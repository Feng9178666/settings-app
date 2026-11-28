import Foundation
import ActivityKit

/// 设备状态常驻
struct DeviceStatusAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var battery: Int
        var freeSpace: String
        var memory: String
    }

    var deviceName: String
    var systemVersion: String
}

/// 外卖配送（美团那种）
struct DeliveryAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var stage: String
        var etaMinutes: Int
        var progress: Double
        var riderName: String
    }

    var storeName: String
    var orderTitle: String
}
