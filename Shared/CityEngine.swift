import Foundation

struct CityPoint: Equatable {
    var x: Double
    var y: Double
    func distance(_ p: CityPoint) -> Double { hypot(x-p.x,y-p.y) }
    func moved(_ dx: Double,_ dy: Double) -> CityPoint { CityPoint(x:x+dx,y:y+dy) }
}
struct CityCar {
    var position: CityPoint
    var angle: Double
    var color: Int
    var speed: Double
}
struct CityShot {
    var position: CityPoint
    var angle: Double
    var life: Int = 24
}
struct CityEngine {
    static let spacing = 160.0
    static let road = 56.0
    static let extent = 960.0
    var player = CityPoint(x:160,y:160)
    var heading = 0.0
    var desiredHeading = 0.0
    var speed = 0.0
    var braking = false
    var boost = 100.0
    var boostTicks = 0
    var time = 0
    var score = 0
    var deliveries = 0
    var health = 100
    var wanted = 0
    var onFoot = false
    var interior = false
    var parkedCar = CityPoint(x:160,y:160)
    var parkedHeading = 0.0
    var entrance = CityPoint(x:160,y:160)
    var ammo = 12
    var shotCooldown = 0
    var shots: [CityShot] = []
    var policeStun = [0,0]
    var drones: [CityPoint] = []
    var lootAvailable = false
    var visitedBuildings: Set<Int> = []
    var hint = ""
    var hintTicks = 0
    var cooldown = 0
    var cargo = false
    var finished = false
    var won = false
    var pickup = CityPoint(x:320,y:160)
    var destination = CityPoint(x:640,y:320)
    var traffic: [CityCar] = [
        CityCar(position:CityPoint(x:190,y:148),angle:0,color:0,speed:1.9),
        CityCar(position:CityPoint(x:470,y:332),angle:.pi,color:1,speed:1.7),
        CityCar(position:CityPoint(x:308,y:510),angle:.pi/2,color:2,speed:2.1),
        CityCar(position:CityPoint(x:492,y:680),angle: -.pi/2,color:0,speed:1.6),
        CityCar(position:CityPoint(x:710,y:628),angle:0,color:2,speed:2.0),
        CityCar(position:CityPoint(x:820,y:172),angle:.pi,color:1,speed:1.3),
        CityCar(position:CityPoint(x:652,y:210),angle:.pi/2,color:1,speed:1.8)
    ]
    var police: [CityCar] = [
        CityCar(position:CityPoint(x:800,y:800),angle:.pi,color:3,speed:2.4),
        CityCar(position:CityPoint(x:800,y:160),angle:.pi,color:3,speed:2.5)
    ]

    var objective: CityPoint { cargo ? destination : pickup }
    var objectiveName: String {
        if hintTicks>0 { return hint }
        if interior { return lootAvailable ? "Zbierz zapasy" : "Wyjdź przez drzwi" }
        return cargo ? "Dostarcz paczkę" : "Odbierz paczkę"
    }
    var nearCar: Bool { onFoot && !interior && player.distance(parkedCar)<24 }
    static let doors: [CityPoint] = {
        var result: [CityPoint] = []
        for x in 0..<6 {
            for y in 0..<6 {
                if (x + y) % 5 == 0 { continue }
                let doorX: Double = Double(x) * 160.0 + 77.0
                let doorY: Double = Double(y) * 160.0 + 117.0
                result.append(CityPoint(x: doorX, y: doorY))
            }
        }
        return result
    }()
    var nearestDoor: CityPoint? {
        guard onFoot && !interior else { return nil }
        return Self.doors.min(by:{$0.distance(player)<$1.distance(player)}).flatMap{$0.distance(player)<25 ? $0 : nil}
    }
    static func walkable(_ p: CityPoint) -> Bool {
        guard p.x>=4 && p.y>=4 && p.x<=extent-4 && p.y<=extent-4 else { return false }
        let bx = Int(p.x/spacing), by = Int(p.y/spacing)
        if (bx+by)%5==0 { return true }
        let x = p.x.truncatingRemainder(dividingBy:spacing)
        let y = p.y.truncatingRemainder(dividingBy:spacing)
        return !(x>36 && x<119 && y>35 && y<115)
    }
    static func interiorWalkable(_ p: CityPoint) -> Bool {
        guard p.x>12 && p.y>12 && p.x<208 && p.y<208 else { return false }
        return !(p.x>26 && p.x<79 && p.y>30 && p.y<60) && !(p.x>137 && p.x<197 && p.y>35 && p.y<58)
    }
    mutating func flashHint(_ s: String) { hint = s; hintTicks = 25 }
    mutating func toggleVehicle() {
        guard !interior else { flashHint("Najpierw wyjdź"); return }
        if !onFoot {
            parkedCar = player; parkedHeading = heading; speed = 0; braking = true; boostTicks = 0; onFoot = true
            let side = player.moved(-sin(heading)*13,cos(heading)*13)
            if Self.walkable(side) { player = side }
            flashHint("Tryb pieszy")
        } else if nearCar {
            player = parkedCar; heading = parkedHeading; desiredHeading = heading; onFoot = false; braking = true; speed = 0
            flashHint("W samochodzie")
        } else { flashHint("Podejdź do auta") }
    }
    mutating func interactDoor() {
        if interior {
            guard player.distance(CityPoint(x:110,y:190))<28 else { flashHint("Podejdź do drzwi"); return }
            interior = false; player = entrance; speed = 0; braking = true; shots.removeAll(); drones.removeAll()
            flashHint("Na ulicy")
        } else if let door = nearestDoor {
            entrance = door; player = CityPoint(x:110,y:181); interior = true; speed = 0; braking = true
            shots.removeAll()
            let id = Int(door.x/160)*6+Int(door.y/160)
            lootAvailable = !visitedBuildings.contains(id)
            drones = lootAvailable && id%3==0 ? [CityPoint(x:110,y:64)] : []
            flashHint("W budynku")
        } else { flashHint(onFoot ? "Podejdź do drzwi" : "Wyjdź z auta") }
    }
    mutating func fire() {
        guard onFoot else { flashHint("Wyjdź z auta"); return }
        guard ammo>0 else { flashHint("Brak amunicji"); return }
        guard shotCooldown==0 else { return }
        ammo -= 1; shotCooldown = 5
        let a = desiredHeading
        shots.append(CityShot(position:player.moved(cos(a)*7,sin(a)*7),angle:a))
        if !interior { wanted = min(3,max(1,wanted)) }
    }
    var distance: Int { Int(player.distance(objective)) }
    static func roadAxis(_ v: Double) -> Bool {
        let r = v.truncatingRemainder(dividingBy:spacing)
        return min(abs(r),abs(spacing-r)) <= road/2-5
    }
    static func drivable(_ p: CityPoint) -> Bool {
        p.x>=7 && p.y>=7 && p.x<=extent-7 && p.y<=extent-7 && (roadAxis(p.x)||roadAxis(p.y))
    }
    mutating func steer(_ angle: Double) {
        desiredHeading = angle; braking = false
    }
    mutating func turn(_ angle: Double) { steer(desiredHeading+angle) }
    mutating func nitro() {
        guard !onFoot && boost>=25 else { return }
        boost -= 25; boostTicks = 30; braking = false
    }
    mutating func end(_ success: Bool = false) { finished = true; won = success }
    static func angleDelta(_ a: Double,_ b: Double) -> Double {
        atan2(sin(a-b),cos(a-b))
    }
    mutating func newMission() {
        let spots = [CityPoint(x:160,y:480),CityPoint(x:320,y:640),CityPoint(x:480,y:160),CityPoint(x:640,y:640),CityPoint(x:800,y:320),CityPoint(x:160,y:800),CityPoint(x:800,y:800)]
        pickup = spots.filter{$0.distance(player)>170}.randomElement() ?? spots[0]
        destination = spots.filter{$0.distance(pickup)>250}.randomElement() ?? spots[1]
    }
    mutating func hit(_ amount: Int) {
        if cooldown==0 {
            cooldown = 20; health = max(0,health-amount); speed *= 0.45
            if health==0 { end() }
        }
    }
    mutating func advance(frames:Int) {
        for _ in 0..<max(0,frames) where !finished { step() }
    }
    mutating func step() {
        guard !finished else { return }
        time += 1
        if cooldown>0 { cooldown -= 1 }
        if hintTicks>0 { hintTicks -= 1 }
        if shotCooldown>0 { shotCooldown -= 1 }
        for i in policeStun.indices where policeStun[i]>0 { policeStun[i] -= 1 }
        if boostTicks>0 { boostTicks -= 1 }
        boost = min(100,boost+0.12)
        let d = Self.angleDelta(desiredHeading,heading)
        heading += max(-0.15,min(0.15,d))
        let top = onFoot ? 1.65 : boostTicks>0 ? 5.2 : 3.0
        speed = braking ? max(0,speed-0.42) : min(top,speed+0.15)
        let newPosition = player.moved(cos(heading)*speed,sin(heading)*speed)
        let roomMode = interior, walking = onFoot
        func allowed(_ p: CityPoint) -> Bool {
            if roomMode { return Self.interiorWalkable(p) }
            return walking ? Self.walkable(p) : Self.drivable(p)
        }
        let canMove = allowed(newPosition)
        if canMove {
            player = newPosition
        } else {
            // Slide along street edge instead of getting permanently stuck.
            let px = player.moved(cos(heading)*speed,0)
            let py = player.moved(0,sin(heading)*speed)
            if allowed(px) { player = px; speed *= 0.75 }
            else if allowed(py) { player = py; speed *= 0.75 }
            else { speed = 0 }
        }
        if !onFoot { parkedCar = player; parkedHeading = heading }
        var activeShots: [CityShot] = []
        for var shot in shots {
            let mid = shot.position.moved(cos(shot.angle)*4,sin(shot.angle)*4)
            shot.position = shot.position.moved(cos(shot.angle)*8,sin(shot.angle)*8); shot.life -= 1
            if shot.life<=0 || !allowed(mid) || !allowed(shot.position) { continue }
            if interior {
                if let hit = drones.firstIndex(where:{$0.distance(shot.position)<12}) {
                    drones.remove(at:hit); score += 12; continue
                }
            } else if wanted>0 {
                if let hit = police.indices.prefix(min(wanted,2)).first(where:{police[$0].position.distance(shot.position)<15 && policeStun[$0]==0}) {
                    policeStun[hit] = 100; score += 10; continue
                }
            }
            activeShots.append(shot)
        }
        shots = activeShots
        if interior {
            if lootAvailable && drones.isEmpty && player.distance(CityPoint(x:110,y:45))<23 {
                lootAvailable = false; ammo = 12; health = min(100,health+25); score += 20
                visitedBuildings.insert(Int(entrance.x/160)*6+Int(entrance.y/160))
                flashHint("Zapasy zdobyte!")
            }
            if !drones.isEmpty {
                for i in drones.indices {
                    let p = drones[i], a = atan2(player.y-p.y,player.x-p.x)
                    let next = p.moved(cos(a)*0.65,sin(a)*0.65)
                    if Self.interiorWalkable(next) { drones[i] = next }
                    if next.distance(player)<12 { hit(8) }
                }
            }
            if time>=6000 { end() }
            return
        }
        for i in traffic.indices {
            let c = traffic[i]
            var p = c.position.moved(cos(c.angle)*c.speed,sin(c.angle)*c.speed)
            if p.x<15 { p.x = 945 }; if p.x>945 { p.x = 15 }
            if p.y<15 { p.y = 945 }; if p.y>945 { p.y = 15 }
            traffic[i].position = p
            if p.distance(player)<14 { hit(8) }
        }
        if player.distance(objective)<20 {
            if cargo {
                cargo = false; deliveries += 1; score += 60
                wanted = max(0,wanted-1); health = min(100,health+12)
                if deliveries==5 { end(true); return }
                newMission()
            } else {
                cargo = true; score += 15; wanted = min(3,wanted+1)
            }
        }
        if wanted>0 {
            for i in 0..<min(wanted,2) {
                if policeStun[i]>0 { continue }
                var car = police[i]
                let p = car.position
                let ix = (p.x/Self.spacing).rounded()*Self.spacing
                let iy = (p.y/Self.spacing).rounded()*Self.spacing
                // Follow the fictional road grid, turning mainly at intersections.
                if abs(p.x-ix)<8 && abs(p.y-iy)<8 {
                    car.position = CityPoint(x:ix,y:iy)
                    let dx = player.x-p.x, dy = player.y-p.y
                    let candidates: [Double] = [0,.pi,.pi/2,-.pi/2]
                    let preferred = abs(dx)>=abs(dy) ? (dx>=0 ? 0.0 : Double.pi) : (dy>=0 ? Double.pi/2 : -Double.pi/2)
                    let options = candidates.filter{Self.drivable(car.position.moved(cos($0)*18,sin($0)*18))}
                    if options.contains(preferred) { car.angle = preferred }
                    else { car.angle = options.first ?? car.angle }
                    // Move clear of the intersection before making another choice.
                    car.position = car.position.moved(cos(car.angle)*9,sin(car.angle)*9)
                }
                let step = car.speed+Double(wanted)*0.15
                let next = car.position.moved(cos(car.angle)*step,sin(car.angle)*step)
                if Self.drivable(next) { car.position = next }
                else { car.angle += .pi; car.position = car.position.moved(cos(car.angle)*step,sin(car.angle)*step) }
                police[i] = car
                if car.position.distance(player)<16 { hit(16) }
            }
        }
        if time>=6000 { end() } // Five minutes at 20 updates/s.
    }
}
