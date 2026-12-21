import Foundation

struct WorldPoint: Hashable, Codable {
    var x: Int
    var y: Int
    func moved(_ dx:Int,_ dy:Int) -> WorldPoint { WorldPoint(x:x+dx,y:y+dy) }
    func distance(_ p:WorldPoint) -> Int { abs(x-p.x)+abs(y-p.y) }
}
enum WorldGround: Int, Codable { case grass,sand,water,earth }
enum WorldObject: Int, Codable { case clear,tree,rock,ore,berries,woodWall,stoneWall,woodFloor,lantern }
struct WorldTile: Codable {
    var ground: WorldGround
    var object: WorldObject = .clear
    var hits: Int = 0
}
struct WorldEnemy: Codable, Identifiable {
    var id: Int
    var position: WorldPoint
    var hp: Int
}
enum WorldMode: String, CaseIterable {
    case move,mine,build,fight
    var label: String {
        switch self { case .move:return "Idź"; case .mine:return "Kop"; case .build:return "Buduj"; case .fight:return "Broń" }
    }
    var icon: String {
        switch self { case .move:return "figure.walk"; case .mine:return "hammer.fill"; case .build:return "cube.fill"; case .fight:return "scope" }
    }
}
enum WorldRecipe: String, CaseIterable {
    case pick,axe,blade,planks,lantern
    var label: String {
        switch self { case .pick:return "Kilof"; case .axe:return "Siekiera"; case .blade:return "Ostrze"; case .planks:return "Deski ×4"; case .lantern:return "Lampy ×2" }
    }
    var cost: String {
        switch self { case .pick:return "3 kam. + 2 drew."; case .axe:return "2 kam. + 2 drew."; case .blade:return "2 rudy + 1 drew."; case .planks:return "2 drew."; case .lantern:return "1 ruda + 1 drew." }
    }
}
enum WorldBuild: String, CaseIterable {
    case woodWall,stoneWall,floor,lantern
    var label: String {
        switch self { case .woodWall:return "Drewniana ściana"; case .stoneWall:return "Kamienna ściana"; case .floor:return "Podłoga"; case .lantern:return "Lampa" }
    }
    var cost: String {
        switch self { case .woodWall:return "1 deska"; case .stoneWall:return "2 kamienie"; case .floor:return "1 deska"; case .lantern:return "1 lampa" }
    }
}
struct BlockWorld: Codable {
    static let side = 40
    var seed: UInt64
    var cells: [WorldTile] = []
    var player = WorldPoint(x:20,y:20)
    var route: [WorldPoint] = []
    var enemies: [WorldEnemy] = []
    var nextEnemy = 1
    var ticks = 0
    var health = 100
    var hunger = 100
    var wood = 0
    var stone = 0
    var ore = 0
    var food = 3
    var planks = 0
    var lamps = 0
    var pick = false
    var axe = false
    var blade = false
    var score = 0
    var defeated = 0
    var placed = 0
    var dead = false
    var facing = WorldPoint(x:1,y:0)
    var notice = "Wyrusz w świat!"
    var noticeUntil = 16
    var attackCooldown = 0
    var hurtCooldown = 0
    var swingUntil = 0
    var swingTarget: WorldPoint? = nil

    init(seed:UInt64 = UInt64.random(in:1...UInt64.max)) {
        self.seed = seed
        for y in 0..<Self.side { for x in 0..<Self.side {
            let p = WorldPoint(x:x,y:y)
            let v = noise(p,0)
            let lakeA = (x-10)*(x-10)+(y-12)*(y-12)
            let lakeB = (x-31)*(x-31)+(y-28)*(y-28)
            if lakeA<35 || lakeB<27 {
                cells.append(WorldTile(ground:.water))
            } else {
                let ground: WorldGround = lakeA<54 || lakeB<44 ? .sand : (v<8 ? .earth : .grass)
                var o: WorldObject = .clear
                let r = noise(p,1)
                if r<13 && ground == .grass { o = .tree }
                else if r<21 { o = .rock }
                else if r<25 { o = .ore }
                else if r<33 && ground == .grass { o = .berries }
                cells.append(WorldTile(ground:ground,object:o))
            }
        }}
        // A safe starting clearing and nearby resources, for every seed.
        for y in 18...22 { for x in 18...22 { set(WorldPoint(x:x,y:y),WorldTile(ground:.grass)) } }
        for (p,o) in [(WorldPoint(x:17,y:20),WorldObject.tree),(WorldPoint(x:20,y:17),.rock),(WorldPoint(x:23,y:20),.ore),(WorldPoint(x:20,y:23),.berries),(WorldPoint(x:18,y:17),.tree)] {
            set(p,WorldTile(ground:.grass,object:o))
        }
    }
    func noise(_ p:WorldPoint,_ salt:Int)->Int {
        var n = seed ^ (UInt64(p.x+113) &* 0x9E3779B185EBCA87) ^ (UInt64(p.y+151) &* 0xC2B2AE3D27D4EB4F) ^ (UInt64(salt+1) &* 0x165667B19E3779F9)
        n ^= n >> 30; n = n &* 0xBF58476D1CE4E5B9; n ^= n >> 27; n = n &* 0x94D049BB133111EB; n ^= n >> 31
        return Int(n%100)
    }
    var night: Bool { ticks%240>=160 }
    var day: Int { ticks/240+1 }
    var status: String { ticks<noticeUntil ? notice : night ? "Noc • uważaj na cienie" : "Dzień \(day) • eksploruj" }
    func inside(_ p:WorldPoint)->Bool { p.x>=0 && p.y>=0 && p.x<Self.side && p.y<Self.side }
    func index(_ p:WorldPoint)->Int { p.y*Self.side+p.x }
    func tile(_ p:WorldPoint)->WorldTile { inside(p) ? cells[index(p)] : WorldTile(ground:.water) }
    mutating func set(_ p:WorldPoint,_ t:WorldTile) { if inside(p) { cells[index(p)] = t } }
    func walkable(_ p:WorldPoint)->Bool {
        guard inside(p) else { return false }
        let t = tile(p)
        return t.ground != .water && [.clear,.woodFloor,.lantern,.berries].contains(t.object)
    }
    func neighbors(_ p:WorldPoint)->[WorldPoint] { [p.moved(1,0),p.moved(-1,0),p.moved(0,1),p.moved(0,-1)].filter{inside($0)} }
    mutating func say(_ text:String) { notice = text; noticeUntil = ticks+16 }
    func close(_ p:WorldPoint)->Bool { inside(p) && player.distance(p)<=2 }
    mutating func move(to p:WorldPoint) {
        guard !dead else { return }
        guard walkable(p) else { say("Droga zablokowana"); return }
        if p==player { route = []; return }
        var parent: [WorldPoint:WorldPoint] = [player:player], queue = [player], head = 0
        while head<queue.count && parent[p]==nil {
            let q = queue[head]; head += 1
            for n in neighbors(q) where walkable(n) && parent[n]==nil {
                parent[n] = q; queue.append(n)
            }
        }
        guard parent[p] != nil else { say("Nie ma przejścia"); return }
        var path: [WorldPoint] = []; var q = p
        while q != player { path.append(q); q = parent[q]! }
        route = Array(path.reversed())
    }
    /// One breadth-first search to the nearest reachable point within action range.
    @discardableResult
    mutating func approach(_ target:WorldPoint,range:Int=2)->Bool {
        guard !dead,inside(target) else { return false }
        route.removeAll()
        if player.distance(target)<=range { return true }
        var parent:[WorldPoint:WorldPoint] = [player:player], queue = [player], head = 0
        var reached:WorldPoint? = nil
        while head<queue.count && reached==nil {
            let p = queue[head]; head += 1
            if p.distance(target)<=range { reached = p; break }
            for n in neighbors(p) where walkable(n) && parent[n]==nil {
                parent[n] = p; queue.append(n)
            }
        }
        guard var p = reached else { say("Nie ma przejścia"); return false }
        var path:[WorldPoint] = []
        while p != player { path.append(p); guard let previous = parent[p] else { return false }; p = previous }
        route = Array(path.reversed()); return true
    }
    mutating func mine(_ p:WorldPoint) {
        guard !dead,close(p) else { say("Podejdź bliżej"); return }
        route.removeAll()
        var t = tile(p)
        let power: Int
        let strength: Int
        switch t.object {
        case .tree: strength = 3; power = axe ? 3 : 1
        case .rock: strength = 3; power = pick ? 3 : 1
        case .ore: strength = 4; power = pick ? 4 : 1
        case .berries,.woodWall,.stoneWall,.woodFloor,.lantern: strength = 1; power = 1
        case .clear: say("Tu nic nie ma"); return
        }
        t.hits += power; swingTarget = p; swingUntil = ticks+2
        if t.hits<strength { set(p,t); say("Wydobycie \(t.hits)/\(strength)"); return }
        switch t.object {
        case .tree: wood += 3; score += 3; say("+3 drewna")
        case .rock: stone += 3; score += 3; say("+3 kamienia")
        case .ore: ore += 2; score += 5; say("+2 rudy")
        case .berries: food += 2; score += 2; say("+2 jagody")
        case .woodWall,.woodFloor: planks += 1; placed = max(0,placed-1); say("Odzyskano deskę")
        case .stoneWall: stone += 2; placed = max(0,placed-1); say("Odzyskano kamień")
        case .lantern: lamps += 1; placed = max(0,placed-1); say("Odzyskano lampę")
        case .clear: break
        }
        t.object = .clear; t.hits = 0; set(p,t)
    }
    func canCraft(_ r:WorldRecipe)->Bool {
        switch r {
        case .pick: return !pick && stone>=3 && wood>=2
        case .axe: return !axe && stone>=2 && wood>=2
        case .blade: return !blade && ore>=2 && wood>=1
        case .planks: return wood>=2
        case .lantern: return ore>=1 && wood>=1
        }
    }
    mutating func craft(_ r:WorldRecipe) {
        guard !dead,canCraft(r) else { say("Brak materiałów"); return }
        switch r {
        case .pick: stone -= 3; wood -= 2; pick = true
        case .axe: stone -= 2; wood -= 2; axe = true
        case .blade: ore -= 2; wood -= 1; blade = true
        case .planks: wood -= 2; planks += 4
        case .lantern: ore -= 1; wood -= 1; lamps += 2
        }
        score += 3; say("Wytworzono: "+r.label)
    }
    mutating func build(_ kind:WorldBuild,at p:WorldPoint) {
        guard !dead,close(p) else { say("Podejdź bliżej"); return }
        guard p != player && !enemies.contains(where:{$0.position==p}) else { say("Pole zajęte"); return }
        var t = tile(p)
        guard t.ground != .water,t.object == .clear else { say("Wybierz wolne pole"); return }
        switch kind {
        case .woodWall: guard planks>=1 else { say("Potrzebujesz deski"); return }; planks -= 1; t.object = .woodWall
        case .stoneWall: guard stone>=2 else { say("Potrzebujesz kamieni"); return }; stone -= 2; t.object = .stoneWall
        case .floor: guard planks>=1 else { say("Potrzebujesz deski"); return }; planks -= 1; t.object = .woodFloor
        case .lantern: guard lamps>=1 else { say("Wytwórz lampę"); return }; lamps -= 1; t.object = .lantern
        }
        set(p,t); route.removeAll(); placed += 1; score += 2; say("Zbudowano!")
    }
    mutating func eat() {
        guard !dead, food>0, hunger<100 || health<100 else { say("Nie potrzeba jedzenia"); return }
        food -= 1; hunger = min(100,hunger+25); health = min(100,health+5); say("Zjedzono jagody")
    }
    mutating func attack(_ p:WorldPoint) {
        guard !dead,close(p),attackCooldown==0 else { return }
        guard let i = enemies.firstIndex(where:{$0.position==p}) else { say("Wybierz cień"); return }
        route.removeAll(); attackCooldown = 3; swingUntil = ticks+2; swingTarget = p
        enemies[i].hp -= blade ? 3 : 1
        if enemies[i].hp<=0 { enemies.remove(at:i); defeated += 1; score += 10; food += 1; say("Cień pokonany") }
        else { say("Cień trafiony") }
    }
    func lit(_ p:WorldPoint)->Bool {
        for dy in -2...2 { for dx in -2...2 {
            if tile(p.moved(dx,dy)).object == .lantern { return true }
        }}
        return false
    }
    mutating func spawnEnemy() {
        let options = (-6...6).flatMap{dx in (-6...6).map{dy in player.moved(dx,dy)}}.filter{walkable($0) && $0.distance(player)>=5 && $0.distance(player)<=8 && !lit($0)}
        if let p = options.randomElement() { enemies.append(WorldEnemy(id:nextEnemy,position:p,hp:3)); nextEnemy += 1 }
    }
    mutating func tick() {
        guard !dead else { return }
        ticks += 1
        if attackCooldown>0 { attackCooldown -= 1 }
        if hurtCooldown>0 { hurtCooldown -= 1 }
        if let p = route.first {
            if walkable(p) && !enemies.contains(where:{$0.position==p}) {
                facing = WorldPoint(x:p.x-player.x,y:p.y-player.y); player = p; route.removeFirst()
            } else { route.removeAll() }
        }
        if ticks%24==0 { hunger = max(0,hunger-2); if hunger==0 { health = max(0,health-3) } }
        if ticks%32==0 && hunger>=80 { health = min(100,health+1) }
        if night && ticks%12==0 && enemies.count<5 { spawnEnemy() }
        if !night && ticks%16==0 && !enemies.isEmpty { enemies.removeFirst() }
        if night && ticks%4==0 {
            var occupied = Set(enemies.map{$0.position})
            for i in enemies.indices {
                let p = enemies[i].position
                if p.distance(player)<=1 {
                    if hurtCooldown==0 { health = max(0,health-7); hurtCooldown = 6; say("Uważaj!") }
                    continue
                }
                let targets = neighbors(p).filter{walkable($0) && !occupied.contains($0) && $0 != player && !lit($0)}
                if let step = targets.min(by:{$0.distance(player)<$1.distance(player)}),step.distance(player)<p.distance(player) {
                    occupied.remove(p); occupied.insert(step); enemies[i].position = step
                }
            }
        }
        if health==0 { dead = true; route.removeAll(); say("Koniec wyprawy") }
    }
    mutating func respawn() {
        player = WorldPoint(x:20,y:20)
        if !walkable(player) { set(player,WorldTile(ground:.grass)) }
        route.removeAll(); enemies.removeAll(); ticks = (ticks/240+1)*240
        health = 100; hunger = 80; dead = false; food = max(2,food); say("Nowy dzień")
    }
    static func decode(_ data:Data?)->BlockWorld? {
        guard let data = data,let value = try? JSONDecoder().decode(BlockWorld.self,from:data),
              value.cells.count==side*side,value.inside(value.player) else { return nil }
        return value
    }
    func encoded()->Data? { try? JSONEncoder().encode(self) }
}
