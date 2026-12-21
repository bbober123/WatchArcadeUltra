import Foundation

enum LabDevice: String, CaseIterable, Identifiable {
    case prism, arc, gravity, frost, flare, nova
    case ak47, m4, mp5, eagle, revolver, shotgun
    var id:String { rawValue }
    var name:String {
        switch self {
        case .prism: return "Photon Prism"
        case .arc: return "Arc Coil"
        case .gravity: return "Gravity Orb"
        case .frost: return "Frost Crystal"
        case .flare: return "Solar Flare"
        case .nova: return "Nova Core"
        case .ak47: return "AK-47"
        case .m4: return "M4A1"
        case .mp5: return "MP5"
        case .eagle: return "Desert Eagle"
        case .revolver: return "Revolver"
        case .shotgun: return "Shotgun"
        }
    }
    var classic:Bool { index>=6 }
    // Virtual energy and animation durations, unrelated to actual weapon characteristics.
    var capacity:Int { classic ? 8 : [8,12,5,7,10,4][index] }
    var duration:Int { classic ? 9 : [7,5,11,9,13,16][index] }
    var recharge:Int { classic ? 15 : [14,12,18,14,16,20][index] }
    var index:Int { Self.allCases.firstIndex(of:self) ?? 0 }
}
struct LabEngine {
    var device:LabDevice = .prism
    var charge = LabDevice.prism.capacity
    var effect = 0
    var reload = 0
    var impulses = 0
    var active:Bool { effect>0 || reload>0 }
    mutating func select(_ d:LabDevice) {
        device=d; charge=d.capacity; effect=0; reload=0
    }
    @discardableResult mutating func activate()->Bool {
        guard charge>0,effect==0,reload==0 else { return false }
        charge -= 1; effect=device.duration; impulses += 1
        return true
    }
    @discardableResult mutating func recharge()->Bool {
        guard reload==0,charge<device.capacity else { return false }
        effect=0; reload=device.recharge
        return true
    }
    mutating func tick() {
        if effect>0 { effect -= 1 }
        if reload>0 {
            reload -= 1
            if reload==0 { charge=device.capacity }
        }
    }
}
enum LabGesture:Equatable { case activate,recharge }
struct LabGestureDetector {
    var neutral:Double?
    var samples = 0
    var sinSum = 0.0
    var cosSum = 0.0
    var armed = true
    mutating func input(_ roll:Double)->LabGesture? {
        guard roll.isFinite else { return nil }
        if neutral==nil {
            samples += 1; sinSum += sin(roll); cosSum += cos(roll)
            if samples>=5 { neutral=atan2(sinSum,cosSum) }
            return nil
        }
        let d = roll-(neutral ?? roll)
        let angle = atan2(sin(d),cos(d))
        if abs(angle)<0.14 { armed=true;return nil }
        guard armed,abs(angle)>0.38 else { return nil }
        armed=false
        return angle>0 ? .activate : .recharge
    }
}
