import Foundation

/// Maps a touch in the actual (possibly rectangular) displayed board to game coordinates.
struct PlayfieldGeometry {
    static func position(_ point: CGPoint, in size: CGSize) -> CGPoint? {
        guard size.width > 0, size.height > 0 else { return nil }
        return CGPoint(x: min(100, max(0, point.x / size.width * 100)),
                       y: min(100, max(0, point.y / size.height * 100)))
    }
    static func cell(_ point: CGPoint, in size: CGSize, count: Int) -> Cell? {
        guard count > 0, let p = position(point, in: size) else { return nil }
        return Cell(x: min(count-1, Int(p.x * CGFloat(count) / 100)),
                    y: min(count-1, Int(p.y * CGFloat(count) / 100)))
    }
}

enum Game: String, CaseIterable, Identifiable {
    case blockcraft,city,drift,football,survival,laser,wing,trail,defense,orbit,hoop,blast,runner,mining,tower,fish,ninja,blocks,merge,pong,plane,moto,alien,dungeon
    var id: String { rawValue }
    var name: String {
        switch self {
        case .blockcraft: return "BlockCraft"
        case .city: return "City Rush"
        case .drift: return "Turbo Drift"
        case .football: return "Mini Football"
        case .survival: return "Undead Survival"
        case .laser: return "Neon Pulse"
        case .wing: return "Wing Hop"
        case .trail: return "Neon Snake"
        case .defense: return "Undead Defense"
        case .orbit: return "Star Blaster"
        case .hoop: return "Street Hoops"
        case .blast: return "Blast Maze"
        case .runner: return "Metro Sprint"
        case .mining: return "Mining Empire"
        case .tower: return "Tower Guard"
        case .fish: return "Deep Fishing"
        case .ninja: return "Ninja Leap"
        case .blocks: return "Block Stack"
        case .merge: return "Fusion 512"
        case .pong: return "Pocket Ping Pong"
        case .plane: return "Sky Escape"
        case .moto: return "Moto Trial"
        case .alien: return "Alien Swarm"
        case .dungeon: return "Dungeon Quest"
        }
    }
    var icon: String {
        switch self {
        case .blockcraft: return "cube.fill"
        case .city: return "car.side.fill"
        case .drift: return "steeringwheel"
        case .football: return "soccerball"
        case .survival: return "figure.run"
        case .laser: return "square.diamond.fill"
        case .wing: return "bird.fill"
        case .trail: return "point.topleft.down.curvedto.point.bottomright.up"
        case .defense: return "shield.lefthalf.filled"
        case .orbit: return "sparkle"
        case .hoop: return "basketball.fill"
        case .blast: return "burst.fill"
        case .runner: return "tram.fill"
        case .mining: return "hammer.fill"
        case .tower: return "building.columns.fill"
        case .fish: return "fish.fill"
        case .ninja: return "figure.jump"
        case .blocks: return "square.grid.3x3.fill"
        case .merge: return "number.square.fill"
        case .pong: return "circle.lefthalf.filled"
        case .plane: return "airplane"
        case .moto: return "bicycle"
        case .alien: return "ant.fill"
        case .dungeon: return "key.fill"
        }
    }
    var category: String {
        switch self {
        case .blockcraft,.blast,.mining,.tower,.blocks,.merge,.dungeon: return "Strategia"
        case .football,.hoop,.fish,.pong,.moto,.drift: return "Sport"
        default: return "Zręczność"
        }
    }
    var hint: String {
        switch self {
        case .blockcraft: return "Eksploruj świat, wydobywaj surowce, buduj i przetrwaj noc."
        case .city: return "Prowadź auto przez miasto. Dotykaj sąsiednich ulic, odbieraj paczki ◆ i dostarczaj do zielonej bazy."
        case .drift: return "Steruj koroną lub dotykiem. Omijaj blokady × i zbieraj diamenty ◆."
        case .football: return "Dotknij kolumny bramki, by strzelić. Omijaj poruszającego się bramkarza."
        case .survival: return "Poruszaj się po planszy. Dotknij zombi obok, by je pokonać. Przetrwaj falę."
        case .laser: return "Dotknij planszy, by skoczyć nad nadciągającym laserem."
        case .wing: return "Dotykaj, by podbijać skrzydłami. Przeleć przez przesuwające się bramy."
        case .trail: return "Wskaż kierunek lub przesuń palcem. Zbieraj kulki i unikaj zderzeń."
        case .defense: return "Dotykaj intruzów zanim dotrą do barykady. Broń bazy."
        case .orbit: return "Steruj okrętem koroną lub dotykiem. Dotknięcie wystrzeliwuje pocisk w wybraną kolumnę."
        case .hoop: return "Dotknij w chwili, gdy wskaźnik znajdzie się w zielonej strefie, by trafić do kosza."
        case .blast: return "Przejdź do sąsiedniego pola. Dotknij siebie, by położyć ładunek. Odsuń się i zniszcz przeszkody."
        case .runner: return "Zmieniaj tor koroną lub dotykiem. Unikaj pociągów, zbieraj monety."
        case .mining: return "Kop skały i zbieraj rudę. Pierwszy rząd: ulepsz kilof, kup robotnika lub sprzedaj rudę."
        case .tower: return "Buduj wieże poza drogą za 3 energii. Dotknięcie wieży ulepsza zasięg i siłę."
        case .fish: return "Ustaw haczyk w kolumnie ryby, gdy dopłynie na dół. Złote ryby dają więcej punktów."
        case .ninja: return "Dotykaj lewej lub prawej połowy: przeskocz na drugą ścianę i unikaj kolców."
        case .blocks: return "Dotknij kolumny, by przesunąć klocki; góra obraca, dół przyspiesza. Wypełniaj rzędy."
        case .merge: return "Przesuwaj palcem lub dotykaj brzegu. Łącz równe liczby do 512."
        case .pong: return "Steruj dolną paletką koroną lub dotykiem. Odbij piłkę."
        case .plane: return "Steruj samolotem po planszy. Omijaj nadlatujące burzowe chmury."
        case .moto: return "Dotykaj, by unieść motocykl nad przeszkodą. Przy lądowaniu puść. Przejedź 20 przeszkód."
        case .alien: return "Dotykaj obcych zanim wystrzelą. Ich pociski lecą w dół – zmieniaj pozycję dotykając dolnego rzędu."
        case .dungeon: return "Eksploruj trzy piętra. Dotknij sąsiedniego wroga, by walczyć. Zbieraj mikstury i klucze."
        }
    }
}
struct Cell: Hashable {
    var x: Int
    var y: Int
    func moved(_ dx: Int,_ dy: Int) -> Cell { Cell(x:x+dx,y:y+dy) }
    func distance(_ p: Cell) -> Int { abs(x-p.x)+abs(y-p.y) }
}
struct Tile: Equatable { var color = 0; var label = "" }
struct Engine {
    let game: Game
    var size = 8
    var score = 0
    var lives = 3
    var ticks = 0
    var finished = false
    var won = false
    var player = Cell(x:3,y:7)
    var direction = Cell(x:1,y:0)
    var body: [Cell] = []
    var foes: [Cell] = []
    var objects: [Cell] = []
    var shots: [Cell] = []
    var walls: Set<Cell> = []
    var fixed: Set<Cell> = []
    var target = Cell(x:5,y:3)
    var ball = Cell(x:3,y:5)
    var velocity = Cell(x:1,y:-1)
    var values: [Int] = []
    var energy = 0
    var level = 1
    var cargo = false
    var phase = 0
    var jump = 0
    var meter = 0
    var wait = 0
    var bomb: Cell? = nil
    var shape: [Cell] = []
    var piece = Cell(x:3,y:0)
    var gap = 3
    var key = false
    var workers = 0
    var xp = 0
    var blastFlash: Set<Cell> = []
    var flashTicks = 0
    var route: [Cell] = []
    var upgrades: [Cell:Int] = [:]
    var armor: [Cell:Int] = [:]
    var coloredBlocks: [Cell:Int] = [:]
    var pieceColor = 2
    var combo = 0
    init(_ game: Game) {
        self.game = game
        switch game {
        case .blockcraft:
            values = Array(repeating:0,count:64)
            for i in 32..<64 { values[i] = Int.random(in:1...3) }
        case .city:
            player = Cell(x:0,y:0); target = Cell(x:6,y:6)
            for y in [1,3,5,7] { for x in [1,3,5,7] { walls.insert(Cell(x:x,y:y)) } }
            fixed = [Cell(x:0,y:0)]
        case .football:
            ball = Cell(x:3,y:0); player = Cell(x:3,y:7); direction = Cell(x:1,y:0)
        case .survival,.blast,.dungeon:
            player = Cell(x:0,y:0)
            if game == .survival { foes = [Cell(x:7,y:0),Cell(x:7,y:7)] }
            if game == .blast { newBlastStage() }
            if game == .dungeon { lives = 5; newDungeon() }
        case .laser,.moto: player = Cell(x:1,y:6)
        case .wing: player = Cell(x:2,y:3)
        case .trail: player = Cell(x:3,y:4); body = [player,player.moved(-1,0),player.moved(-2,0)]; target = freeCell()
        case .hoop: gap = Int.random(in:2...5)
        case .runner: player = Cell(x:3,y:7)
        case .mining: values = (0..<64).map{_ in Int.random(in:1...4)}; for i in 0..<8 { values[i] = 0 }
        case .tower:
            energy = 10; lives = 5
            route = (0..<8).map{Cell(x:$0,y:0)}
            route.append(Cell(x:7,y:1)); route.append(contentsOf:(0..<8).reversed().map{Cell(x:$0,y:2)})
            route.append(Cell(x:0,y:3)); route.append(contentsOf:(0..<8).map{Cell(x:$0,y:4)})
            route.append(Cell(x:7,y:5)); route.append(contentsOf:(0..<8).reversed().map{Cell(x:$0,y:6)})
            route.append(Cell(x:0,y:7))
        case .ninja: player = Cell(x:0,y:6)
        case .blocks: newPiece()
        case .merge: size = 4; values = Array(repeating:0,count:16); spawnNumber(); spawnNumber()
        case .plane: player = Cell(x:3,y:6)
        case .alien: foes = (0..<6).map{Cell(x:$0+1,y:1)}
        default: break
        }
    }
    func inside(_ p: Cell) -> Bool { p.x>=0 && p.y>=0 && p.x<size && p.y<size }
    func index(_ p: Cell) -> Int { p.y*size+p.x }
    func cell(_ i: Int) -> Cell { Cell(x:i%size,y:i/size) }
    func near(_ p: Cell) -> [Cell] { [(1,0),(-1,0),(0,1),(0,-1)].map{p.moved($0.0,$0.1)}.filter{inside($0)} }
    func freeCell() -> Cell { (0..<size*size).map{cell($0)}.filter{!body.contains($0) && !walls.contains($0)}.randomElement() ?? player }
    mutating func newBlastStage() {
        player = Cell(x:0,y:0); walls.removeAll(); fixed.removeAll(); foes.removeAll(); bomb = nil
        for y in 1..<7 { for x in 1..<7 where x%2==1 && y%2==1 { fixed.insert(Cell(x:x,y:y)) } }
        let possible = (0..<64).map{cell($0)}.filter{!fixed.contains($0) && $0.distance(player)>2}
        walls = Set(possible.shuffled().prefix(12+level*2))
        if level>1 { foes = possible.filter{!walls.contains($0)}.shuffled().prefix(level).map{$0} }
    }
    mutating func newDungeon() {
        size = 7; player = Cell(x:0,y:0); target = Cell(x:6,y:6); key = false
        walls = Set((0..<49).map{cell($0)}); var stack = [player]; walls.remove(player)
        while let p = stack.last {
            let next = [(2,0),(-2,0),(0,2),(0,-2)].map{p.moved($0.0,$0.1)}.filter{inside($0) && walls.contains($0)}
            if let n = next.randomElement() {
                walls.remove(Cell(x:(p.x+n.x)/2,y:(p.y+n.y)/2)); walls.remove(n); stack.append(n)
            } else { stack.removeLast() }
        }
        let spots = (0..<49).map{cell($0)}.filter{!walls.contains($0) && $0 != player && $0 != target}.shuffled()
        fixed = Set(spots.prefix(1)); foes = Array(spots.dropFirst().prefix(2+level)); objects = Array(spots.dropFirst(3+level).prefix(4))
        armor = Dictionary(uniqueKeysWithValues:foes.map{($0,1+level)})
    }
    mutating func end(_ success: Bool = false) { finished = true; won = success }
    mutating func damage() { lives -= 1; if lives<=0 { end() } }
    mutating func spawnNumber() {
        if let n = values.indices.filter({values[$0]==0}).randomElement() { values[n] = 2 }
    }
    mutating func moveMerge(dx: Int,dy: Int) {
        guard dx != 0 || dy != 0 else { return }
        let old = values
        for line in 0..<size {
            let ids = (0..<size).map{ n -> Int in
                if dx != 0 { return line*size+(dx<0 ? n : size-1-n) }
                return (dy<0 ? n : size-1-n)*size+line
            }
            let items = ids.map{values[$0]}.filter{$0 != 0}
            var output: [Int] = []; var i = 0
            while i<items.count {
                if i+1<items.count && items[i]==items[i+1] { output.append(items[i]*2); score += items[i]*2; i += 2 }
                else { output.append(items[i]); i += 1 }
            }
            while output.count<size { output.append(0) }
            for (n,id) in ids.enumerated() { values[id] = output[n] }
        }
        if values.contains(512) { end(true); return }
        if old != values { spawnNumber() }
        if !values.contains(0) && !values.indices.contains(where:{i in near(cell(i)).contains(where:{values[index($0)]==values[i]})}) { end() }
    }
    mutating func newPiece() {
        // Original pieces: two-block bar, three-block corner or single square.
        shape = [[Cell(x:0,y:0),Cell(x:1,y:0)],[Cell(x:0,y:0),Cell(x:0,y:1),Cell(x:1,y:1)],[Cell(x:0,y:0)],[Cell(x:0,y:0),Cell(x:1,y:0),Cell(x:2,y:0)],[Cell(x:0,y:0),Cell(x:1,y:0),Cell(x:2,y:0),Cell(x:1,y:1),Cell(x:1,y:2)]].randomElement()!
        pieceColor = Int.random(in:2...6); piece = Cell(x:3,y:0)
        if !validPiece(piece,shape) { end() }
    }
    func validPiece(_ p: Cell,_ offsets: [Cell]) -> Bool {
        offsets.allSatisfy{let a = p.moved($0.x,$0.y); return inside(a) && !walls.contains(a)}
    }
    mutating func fallBlock() {
        if validPiece(piece.moved(0,1),shape) { piece.y += 1 }
        else {
            for s in shape { let p = piece.moved(s.x,s.y); walls.insert(p); coloredBlocks[p] = pieceColor }
            var y = size-1
            while y>=0 {
                if (0..<size).allSatisfy({walls.contains(Cell(x:$0,y:y))}) {
                    walls = Set(walls.filter{$0.y != y}.map{$0.y<y ? $0.moved(0,1) : $0})
                    coloredBlocks = Dictionary(uniqueKeysWithValues:coloredBlocks.filter{$0.key.y != y}.map{($0.key.y<y ? $0.key.moved(0,1) : $0.key,$0.value)})
                    combo += 1; score += 12+combo*2; level = min(7,1+score/60)
                } else { y -= 1 }
            }
            score += 1; newPiece()
        }
    }
    mutating func steer(_ x: Int) {
        guard !finished else { return }
        let c = min(size-1,max(0,x))
        switch game {
        case .drift,.orbit,.fish,.pong,.plane,.alien: player.x = c
        case .runner: player.x = c < 3 ? 1 : c<5 ? 3 : 6
        case .blocks:
            let p = Cell(x:c,y:piece.y)
            if validPiece(p,shape) { piece = p }
        default: break
        }
    }
    mutating func swipe(_ dx: Int,_ dy: Int) {
        guard !finished else { return }
        if game == .trail {
            guard abs(dx)+abs(dy)==1 else { return }
            if body.count>1 && player.moved(dx,dy)==body[1] { return }
            direction = Cell(x:dx,y:dy)
        } else if game == .merge { moveMerge(dx:dx,dy:dy) }
    }
    mutating func tap(_ p: Cell) {
        guard !finished, inside(p) else { return }
        let i = index(p)
        switch game {
        case .blockcraft:
            if p.y>=4 && values[i]>0 { values[i] = 0; energy += 1 }
            else if p.y<4 && values[i]==0 && energy>0 { values[i] = 1+score%3; energy -= 1; score += 3 }
            else if p.y<4 && values[i]>0 { values[i] = 0; energy += 1; score = max(0,score-3) }
            if values.prefix(32).filter({$0>0}).count>=12 { end(true) }
        case .city:
            guard player.distance(p)==1 && !walls.contains(p) else { return }
            player = p
            if !cargo && p==target { cargo = true }
            if cargo && fixed.contains(p) {
                cargo = false; score += 15
                target = (0..<64).map{cell($0)}.filter{!walls.contains($0) && !fixed.contains($0)}.randomElement() ?? Cell(x:6,y:6)
                if score>=75 { end(true) }
            }
        case .drift,.runner,.pong,.fish: steer(p.x)
        case .football:
            guard wait==0 else { return }
            if p.x>=1 && p.x<=6 && abs(p.x-ball.x)>1 { score += 5 } else { damage() }
            wait = 3
        case .survival:
            if let n = foes.firstIndex(of:p),player.distance(p)<=1 { foes.remove(at:n); score += 5 }
            else if player.distance(p)==1 && !foes.contains(p) { player = p }
        case .laser,.moto: if jump==0 { jump = game == .laser ? 6 : 8 }
        case .wing: player.y = max(0,player.y-2); phase = 0
        case .trail:
            let dx = p.x-player.x, dy = p.y-player.y
            if abs(dx)>abs(dy) { swipe(dx>0 ? 1 : -1,0) }
            else if dy != 0 { swipe(0,dy>0 ? 1 : -1) }
        case .defense:
            if let n = foes.firstIndex(of:p) { foes.remove(at:n); score += 4 }
        case .orbit:
            player.x = p.x
            if shots.count<5 { shots.append(player.moved(0,-1)) }
        case .hoop:
            guard wait==0 else { return }
            if abs(meter-gap)<=1 { score += 3; gap = Int.random(in:2...5) } else { damage() }
            wait = 2
        case .blast:
            if p==player && bomb==nil { bomb = p; wait = 8 }
            else if player.distance(p)==1 && !walls.contains(p) && !fixed.contains(p) && !foes.contains(p) { player = p }
        case .mining:
            if i==0 && energy>=10+level*5 { energy -= 10+level*5; level += 1 }
            else if i==1 && energy>=18+workers*9 { energy -= 18+workers*9; workers += 1 }
            else if i==2 && energy>=5 { energy -= 5; score += 12 }
            else if i>=8 {
                values[i] -= min(3,level)
                if values[i]<=0 { score += level*2; energy += level*3; values[i] = Int.random(in:1...5) }
            }
        case .tower:
            if fixed.contains(p) && energy>=5 && (upgrades[p] ?? 1)<3 { energy -= 5; upgrades[p,default:1] += 1 }
            else if !route.contains(p) && !fixed.contains(p) && energy>=3 { fixed.insert(p); upgrades[p] = 1; energy -= 3 }
        case .ninja: player.x = p.x<4 ? 0 : 7
        case .blocks:
            if p.y==0 {
                let raw = shape.map{Cell(x: -$0.y,y:$0.x)}
                let minX = raw.map{$0.x}.min() ?? 0, minY = raw.map{$0.y}.min() ?? 0
                let rotated = raw.map{Cell(x:$0.x-minX,y:$0.y-minY)}
                for offset in [0,-1,1,-2,2] {
                    let p = piece.moved(offset,0)
                    if validPiece(p,rotated) { shape = rotated; piece = p; break }
                }
            } else if p.y>=6 { fallBlock() } else { steer(p.x) }
        case .merge:
            let dx = Double(p.x)-1.5, dy = Double(p.y)-1.5
            if abs(dx)>abs(dy) { moveMerge(dx:dx>0 ? 1 : -1,dy:0) } else { moveMerge(dx:0,dy:dy>0 ? 1 : -1) }
        case .plane: player = p
        case .alien:
            if let n = foes.firstIndex(of:p) { foes.remove(at:n); score += 4 }
            else if p.y>=6 { steer(p.x) }
        case .dungeon:
            guard player.distance(p)==1, !walls.contains(p) else { return }
            if let n = foes.firstIndex(of:p) {
                let left = (armor[p] ?? 2) - (1+xp/3)
                if left<=0 { foes.remove(at:n); armor.removeValue(forKey:p); xp += 1; score += 8 }
                else { armor[p] = left; if level>1 || xp>1 { damage() } }
                return
            }
            player = p
            if let n = objects.firstIndex(of:p) { objects.remove(at:n); lives = min(5,lives+1); score += 2 }
            if fixed.remove(p) != nil { key = true; score += 15 }
            if p==target && key { score += 50; if level>=3 { end(true) } else { level += 1; lives = min(5,lives+1); newDungeon() } }
        }
    }
    mutating func tick() {
        guard !finished else { return }
        ticks += 1
        switch game {
        case .blockcraft,.city,.merge,.dungeon: break
        case .drift,.runner,.fish:
            if ticks%3==0 {
                objects = objects.map{$0.moved(0,1)}
                foes = foes.map{$0.moved(0,1)}
                for p in objects where p.y==7 && p.x==player.x { score += game == .fish && p.x%2==0 ? 8 : 4 }
                for p in foes where p.y==7 { if p.x==player.x { damage() } else { score += 1 } }
                objects.removeAll{$0.y>=7}; foes.removeAll{$0.y>=7}
            }
            if ticks%6==0 {
                if game == .fish { objects.append(Cell(x:Int.random(in:0..<size),y:0)) }
                else {
                    let lanes = game == .runner ? [1,3,6] : Array(0..<8)
                    let shuffled = lanes.shuffled()
                    foes.append(Cell(x:shuffled[0],y:0)); objects.append(Cell(x:shuffled[1],y:0))
                    if game == .runner && ticks%12==0 { foes.append(Cell(x:shuffled[2],y:0)) }
                }
            }
        case .football:
            ball.x += direction.x
            if ball.x<=1 || ball.x>=6 { direction.x *= -1 }
            if wait>0 { wait -= 1 }
        case .survival:
            if ticks%5==0 {
                let current = player
                foes = foes.map { p in
                    let options = near(p).sorted{$0.distance(current)<$1.distance(current)}
                    return options.first ?? p
                }
                let hits = foes.filter{$0==player}.count
                for _ in 0..<hits { damage() }
                foes.removeAll{$0==current}
            }
            if ticks%12==0 {
                let edges = (0..<64).map{cell($0)}.filter{($0.x==0 || $0.x==7 || $0.y==0 || $0.y==7)&&$0.distance(player)>3}
                if let p = edges.randomElement() { foes.append(p) }
            }
        case .laser,.moto:
            if jump>0 { jump -= 1 }
            player.y = jump>0 ? (game == .moto && jump>=5 ? 3 : 4) : 6
            if ticks%2==0 {
                foes = foes.map{$0.moved(-1,0)}
                if foes.contains(player) { damage(); foes.removeAll{$0.x==1} }
                let passed = foes.filter{$0.x==0}.count
                score += passed*3
                foes.removeAll{$0.x<0}
                if game == .moto && score>=60 { end(true) }
            }
            if ticks%(game == .laser ? 10 : 14)==0 {
                foes.append(Cell(x:7,y:6))
                if game == .moto && ticks%28==0 { foes.append(Cell(x:7,y:5)) }
            }
        case .wing:
            if ticks%2==0 {
                player.y += 1
                walls = Set(walls.map{$0.moved(-1,0)}.filter{inside($0)})
                if !inside(player) || walls.contains(player) { end(); return }
                if walls.contains(Cell(x:1,y:0)) { score += 1 }
            }
            if ticks%8==0 {
                gap = Int.random(in:1...4)
                for y in 0..<8 where y<gap || y>gap+2 { walls.insert(Cell(x:7,y:y)) }
            }
        case .trail:
            if ticks%(level>=6 ? 2 : 3)==0 {
                let next = player.moved(direction.x,direction.y), growing = next==target
                let occupied = growing ? body : Array(body.dropLast())
                if !inside(next)||occupied.contains(next)||walls.contains(next) { end(); return }
                player = next; body.insert(next,at:0)
                if growing {
                    score += 5; level = 1+score/20
                    if body.count+walls.count>=64 { end(true); return }
                    if score%20==0 && walls.count<6 && walls.count+body.count<63 {
                        if let rock = (0..<64).map({cell($0)}).filter({!body.contains($0) && !walls.contains($0) && $0.distance(player)>2}).randomElement() { walls.insert(rock) }
                    }
                    target = freeCell()
                }
                else { body.removeLast() }
            }
        case .tower:
            level = 1+ticks/55
            blastFlash.removeAll()
            if ticks%2==0 {
                for turret in fixed {
                    let upgrade = upgrades[turret] ?? 1
                    if let n = foes.indices.filter({foes[$0].distance(turret)<=1+upgrade}).max(by:{(route.firstIndex(of:foes[$0]) ?? 0)<(route.firstIndex(of:foes[$1]) ?? 0)}) {
                        let p = foes[n]; blastFlash.insert(p)
                        let left = (armor[p] ?? 1)-upgrade
                        if left<=0 { foes.remove(at:n); armor.removeValue(forKey:p); score += 4; energy += 1 }
                        else { armor[p] = left }
                    }
                }
                var moved:[Cell] = []; var hp:[Cell:Int] = [:]
                for p in foes {
                    let n = (route.firstIndex(of:p) ?? 0)+1
                    if n>=route.count { damage() } else { let q = route[n]; moved.append(q); hp[q] = armor[p] ?? 1 }
                }
                foes = moved; armor = hp
            }
            if ticks%max(4,9-level)==0,let start = route.first,!foes.contains(start) { foes.append(start); armor[start] = min(7,level+1) }
            if ticks%8==0 { energy += 1 }
        case .defense,.orbit:
            if ticks%3==0 {
                if game == .orbit {
                    shots = shots.map{$0.moved(0,-1)}
                    for s in shots {
                        if let n = foes.firstIndex(of:s) { foes.remove(at:n); score += 5; fixed.insert(s) }
                    }
                    shots = shots.filter{inside($0) && !fixed.contains($0)}; fixed.removeAll()
                }
                if game == .tower {
                    for turret in fixed {
                        if let n = foes.indices.filter({foes[$0].x==turret.x && foes[$0].y<turret.y && turret.y-foes[$0].y<=3}).max(by:{foes[$0].y<foes[$1].y}) {
                            foes.remove(at:n); score += 3; energy += 1
                        }
                    }
                }
                foes = foes.map{$0.moved(0,1)}
                if game == .orbit {
                    var hits: Set<Cell> = []
                    for s in shots {
                        if let n = foes.firstIndex(of:s) { foes.remove(at:n); score += 5; hits.insert(s) }
                    }
                    shots.removeAll{hits.contains($0)}
                }
                for _ in foes.filter({$0.y>=7}) { damage() }
                foes.removeAll{$0.y>=7}
            }
            if ticks%6==0 { foes.append(Cell(x:Int.random(in:0..<size),y:0)) }
            if game == .tower && ticks%10==0 { energy += 1 }
        case .hoop:
            if wait>0 { wait -= 1 }
            meter = (ticks/1)%14
            if meter>7 { meter = 14-meter }
        case .blast:
            if flashTicks>0 { flashTicks -= 1 } else { blastFlash.removeAll() }
            if ticks%6==0 && level>1 {
                let current = player
                foes = foes.map { p in near(p).filter{!walls.contains($0) && !fixed.contains($0) && $0 != bomb}.min(by:{$0.distance(current)<$1.distance(current)}) ?? p }
                if foes.contains(current) { damage(); foes.removeAll{$0==current} }
            }
            if let b = bomb {
                wait -= 1
                if wait==0 {
                    var area: Set<Cell> = [b]
                    for (dx,dy) in [(1,0),(-1,0),(0,1),(0,-1)] {
                        for distance in 1...2 {
                            let p = b.moved(dx*distance,dy*distance)
                            if !inside(p)||fixed.contains(p) { break }
                            area.insert(p)
                            if walls.contains(p) { break }
                        }
                    }
                    let n = walls.intersection(area).count; walls.subtract(area); score += n*5
                    let defeated = foes.filter{area.contains($0)}.count; foes.removeAll{area.contains($0)}; score += defeated*8
                    blastFlash = area; flashTicks = 3; bomb = nil
                    if area.contains(player) { damage() }
                    if walls.isEmpty && !finished { if level>=3 { end(true) } else { level += 1; newBlastStage() } }
                }
            }
        case .mining:
            if ticks%5==0 && workers>0 { energy += workers*level; score += workers }
        case .ninja:
            if ticks%2==0 {
                foes = foes.map{$0.moved(0,1)}
                if foes.contains(player) { damage(); let position = player; foes.removeAll{$0==position} }
                score += foes.filter{$0.y==7}.count*2; foes.removeAll{$0.y>=7}
            }
            if ticks%5==0 { foes.append(Cell(x:Bool.random() ? 0 : 7,y:0)) }
        case .blocks: if ticks%max(1,4-level/2)==0 { fallBlock() }
        case .pong:
            if ticks%2==0 {
                var next = ball.moved(velocity.x,velocity.y)
                if next.x<0 || next.x>=size { velocity.x *= -1; next.x = ball.x+velocity.x }
                if next.y<0 { velocity.y = 1; next.y = 1 }
                if next.y>=7 {
                    if abs(next.x-player.x)<=1 { velocity.y = -1; next.y = 6; score += 3 }
                    else { damage(); next = Cell(x:3,y:4); velocity.y = -1 }
                }
                ball = next
            }
        case .plane:
            if ticks%2==0 {
                foes = foes.map{$0.moved(0,1)}
                if foes.contains(player) { damage(); let p = player; foes.removeAll{$0==p} }
                score += foes.filter{$0.y>=8}.count; foes.removeAll{$0.y>=8}
            }
            if ticks%5==0 {
                let x = Int.random(in:0...6); foes.append(Cell(x:x,y:0)); foes.append(Cell(x:x+1,y:0))
            }
        case .alien:
            if ticks%3==0 {
                shots = shots.map{$0.moved(0,1)}
                if shots.contains(player) { damage(); let p = player; shots.removeAll{$0==p} }
                shots.removeAll{$0.y>=8}
            }
            if ticks%6==0,let enemy = foes.randomElement() { shots.append(enemy.moved(0,1)) }
            if ticks%4==0 {
                let dx = direction.x
                if foes.contains(where:{!inside($0.moved(dx,0))}) { direction.x *= -1; foes = foes.map{$0.moved(0,1)} }
                else { foes = foes.map{$0.moved(dx,0)} }
                if foes.contains(where:{$0.y>=6}) { end(); return }
            }
            if foes.isEmpty { level += 1; foes = (0..<6).map{Cell(x:$0+1,y:1)}; shots.removeAll() }
        }
        if timed && ticks>=durationTicks && !finished { end(true) }
    }
    var durationTicks:Int { [.tower,.mining].contains(game) ? 300 : 200 }
    var timed: Bool { [.drift,.football,.survival,.defense,.orbit,.hoop,.runner,.mining,.tower,.fish,.ninja,.plane,.alien].contains(game) }
    var usesCrown: Bool { [.drift,.orbit,.runner,.fish,.blocks,.pong,.plane,.alien].contains(game) }
    var tiles: [Tile] {
        var t = Array(repeating:Tile(),count:size*size)
        func put(_ p: Cell,_ color: Int,_ label: String = "") {
            if inside(p) { t[index(p)] = Tile(color:color,label:label) }
        }
        switch game {
        case .blockcraft:
            for i in values.indices {
                let v = values[i]
                if v>0 { t[i] = Tile(color:v==1 ? 3 : v==2 ? 5 : 6,label:v==3 ? "◆" : "") }
            }
        case .city:
            for p in walls { put(p,5,"▦") }
            for p in fixed { put(p,3,"H") }
            if !cargo { put(target,6,"◆") }
            put(player,2,cargo ? "▣" : "▲")
        case .drift,.runner,.fish:
            if game == .runner {
                for y in 0..<8 { for x in [0,2,4,5,7] { put(Cell(x:x,y:y),1) } }
            }
            for p in foes { put(p,4,"×") }
            for p in objects { put(p,3,game == .fish ? "◀" : "◆") }
            put(player,2,game == .fish ? "J" : "▲")
        case .football:
            for x in 1...6 { put(Cell(x:x,y:0),3) }
            for dx in -1...1 { put(ball.moved(dx,0),4,"") }
            put(player,2,"●")
            for x in 0..<8 { put(Cell(x:x,y:4),1) }
        case .survival:
            for p in foes { put(p,4,"Z") }
            put(player,2,"●")
        case .laser,.moto:
            for x in 0..<size { put(Cell(x:x,y:7),5) }
            for p in foes { put(p,4,"▲") }
            put(player,2,game == .moto ? "◉" : "■")
        case .wing:
            for p in walls { put(p,5) }
            put(player,3,"◀")
        case .trail:
            put(target,3,"●")
            for p in body { put(p,2) }
            put(player,2,"●")
        case .defense,.tower,.orbit:
            for x in 0..<8 { if game != .orbit { put(Cell(x:x,y:7),5) } }
            for p in fixed { put(p,2,"T") }
            for p in foes { put(p,4,game == .defense ? "Z" : "✦") }
            for p in shots { put(p,6,"•") }
            if game == .orbit { put(player,2,"▲") }
        case .hoop:
            put(Cell(x:3,y:1),4,"U"); put(Cell(x:4,y:1),4,"U")
            for x in 0..<8 { put(Cell(x:x,y:5),abs(x-gap)<=1 ? 3 : 1) }
            put(Cell(x:meter,y:5),6,"●")
            put(Cell(x:3,y:7),2,"●")
        case .blast:
            for p in fixed { put(p,5) }
            for p in walls { put(p,3,"▩") }
            if let b = bomb { put(b,4,String(max(1,wait))) }
            put(player,2,bomb==player ? "!" : "●")
        case .mining:
            for i in values.indices where i>0 {
                t[i] = Tile(color:values[i]==1 ? 6 : 5,label:String(values[i]))
            }
            t[0] = Tile(color:3,label:"↑")
        case .ninja:
            for y in 0..<8 { put(Cell(x:0,y:y),5); put(Cell(x:7,y:y),5) }
            for p in foes { put(p,4,"Z") }
            put(player,2,"●")
        case .blocks:
            for p in walls { put(p,5) }
            for s in shape { put(piece.moved(s.x,s.y),2) }
        case .merge:
            for i in values.indices where values[i]>0 { t[i] = Tile(color:2+(Int(log2(Double(values[i])))%4),label:String(values[i])) }
        case .pong:
            put(ball,6,"●")
            for dx in -1...1 { put(player.moved(dx,0),2) }
        case .plane:
            for p in foes { put(p,5,"~") }
            put(player,2,"▲")
        case .alien:
            for p in foes { put(p,4,"✦") }
            for p in shots { put(p,6,"•") }
            put(player,2,"▲")
        case .dungeon:
            for p in walls { put(p,5) }
            put(target,3,"⚑")
            for p in fixed { put(p,6,"◆") }
            for p in foes { put(p,4,"×") }
            for p in objects { put(p,3,"+") }
            put(player,2,"●")
        }
        return t
    }
    var message: String {
        switch game {
        case .blockcraft: return "Bloki: \(energy) • Zbuduj 12"
        case .city: return cargo ? "Jedź do bazy H" : "Odbierz paczkę ◆"
        case .mining: return "Ruda \(energy) • Kilof \(level) • R. \(workers)"
        case .tower: return "Energia \(energy) • Fala \(level)"
        case .dungeon: return "P. \(level) • XP \(xp) • "+(key ? "Wyjście" : "Klucz")
        case .blast: return "Etap \(level)/3"
        case .blocks,.trail: return "Poziom \(level)"
        case .hoop: return "Traf w zielone!"
        default: return ""
        }
    }
}
