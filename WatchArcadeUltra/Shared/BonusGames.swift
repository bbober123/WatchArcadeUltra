import Foundation

enum BonusGame:String,CaseIterable,Identifiable {
    case pulse,sudoku,mines,crates,sort,maze,breakout,reversi,tiles,spider,billiards,royal
    var id:String { rawValue }
    var name:String {
        switch self {
        case .pulse:return "Pulse Gauntlet"
        case .sudoku:return "Mini Sudoku"
        case .mines:return "Crystal Mines"
        case .crates:return "Crate Lab"
        case .sort:return "Color Lab"
        case .maze:return "Maze Runner"
        case .breakout:return "Neon Breakout"
        case .reversi:return "Reversi Mini"
        case .tiles:return "Twin Tiles"
        case .spider:return "Spider Mini"
        case .billiards:return "Pocket Billiards"
        case .royal:return "Royal Duel"
        }
    }
    var icon:String {
        switch self {
        case .pulse:return "sparkles"
        case .sudoku:return "number.square"
        case .mines:return "burst.fill"
        case .crates:return "shippingbox.fill"
        case .sort:return "testtube.2"
        case .maze:return "map.fill"
        case .breakout:return "rectangle.grid.3x2.fill"
        case .reversi:return "circle.lefthalf.filled"
        case .tiles:return "square.stack"
        case .spider:return "suit.spade.fill"
        case .billiards:return "circle.inset.filled"
        case .royal:return "crown.fill"
        }
    }
    var action:Bool { [.pulse,.breakout,.billiards].contains(self) }
    var hint:String {
        switch self {
        case .pulse:return "Wybierz tarczę dotykiem lub koroną, uruchom impuls. Opcjonalnie delikatnie przechyl nadgarstek po kalibracji."
        case .sudoku:return "Mini Sudoku 4×4: wybierz cyfrę i dotknij pustego pola. Wiersze, kolumny oraz bloki 2×2 mają zawierać 1–4."
        case .mines:return "Odkrywaj kryształy bez min; liczby pokazują pobliskie miny. Przycisk flagi przełącza oznaczanie."
        case .crates:return "Przepchnij skrzynie na zielone pola. Dotknij sąsiedniego pola lub przesuń palcem. Trzy magazyny."
        case .sort:return "Wybierz probówkę, potem drugą. Przelewaj tylko na ten sam kolor lub do pustej probówki."
        case .maze:return "Wskaż kierunek, by dojść do portalu przez losowy labirynt."
        case .breakout:return "Steruj paletką dotykiem lub koroną. Odbijaj kulę i niszcz neonowe bloki."
        case .reversi:return "Graj jasnymi pionkami. Zajmuj pola, odwracając pionki przeciwnika w linii."
        case .tiles:return "Znajdź pary symboli dostępne z lewej lub prawej strony. Usuń wszystkie płytki."
        case .spider:return "Wybierz stos, potem drugi. Układaj jednokolorowe sekwencje 7–1. Rozdaj z talii, gdy potrzebujesz."
        case .billiards:return "Dotknij stołu, aby ustawić kierunek. Wybierz moc koroną lub przyciskiem, potem uderz i wbij kolorowe kule."
        case .royal:return "Pojedynek na planszy 5×5: dotknij swojej figury, potem pola docelowego. Zdobądź koronę rywala."
        }
    }
}
struct BonusPuzzle {
    let game:BonusGame
    var size = 5
    var board:[Int] = []
    var fixed:Set<Int> = []
    var flags:Set<Int> = []
    var open:Set<Int> = []
    var walls:Set<Cell> = []
    var goals:Set<Cell> = []
    var crates:Set<Cell> = []
    var player = Cell(x:1,y:1)
    var target = Cell(x:3,y:3)
    var tubes:[[Int]] = []
    var columns:[[Int]] = []
    var stock:[Int] = []
    var selected:Int? = nil
    var digit = 1
    var flagMode = false
    var stage = 1
    var moves = 0
    var score = 0
    var ended = false
    var won = false
    var status = ""
    var firstMine = true
    init(_ game:BonusGame) {
        self.game = game
        switch game {
        case .sudoku:
            size = 4
            let digits = Array(1...4).shuffled()
            let order = [0,1,2,3,2,3,0,1,1,0,3,2,3,2,1,0]
            board = order.map{digits[$0]}
            fixed = Set(Array(0..<16).shuffled().prefix(8))
            for i in board.indices where !fixed.contains(i) { board[i] = 0 }
        case .mines:
            size = 6; board = Array(repeating:0,count:36); fixed = Set(Array(0..<36).shuffled().prefix(6)); recount()
        case .crates: size = 7; loadCrates()
        case .sort:
            size = 5
            let c = Array(1...3).shuffled()
            // Solvable layout, with randomized colors and tube order.
            tubes = [[c[0],c[0],c[1],c[1]],[c[1],c[1],c[2],c[2]],[c[2],c[2],c[0],c[0]],[],[]].shuffled()
        case .maze: size = 9; generateMaze()
        case .reversi:
            size = 6; board = Array(repeating:0,count:36); board[14]=1; board[21]=1; board[15]=2; board[20]=2
        case .tiles:
            size = 4; board = Array(repeating:0,count:16)
            let pairs = Array(1...8).shuffled()
            for y in 0..<4 { board[y*4]=pairs[y*2]; board[y*4+3]=pairs[y*2]; board[y*4+1]=pairs[y*2+1]; board[y*4+2]=pairs[y*2+1] }
        case .spider:
            size = 5
            var deck = (Array(1...7)+Array(1...7)+Array(1...7)).shuffled()
            columns = (0..<5).map{_ in [deck.removeLast(),deck.removeLast(),deck.removeLast()]}; stock = deck
        case .royal:
            size = 5; board = [ -2,-3,-4,-3,-2, -1,-1,-1,-1,-1, 0,0,0,0,0, 1,1,1,1,1, 2,3,4,3,2 ]
        default: break
        }
    }
    func inside(_ p:Cell)->Bool { p.x>=0 && p.y>=0 && p.x<size && p.y<size }
    func index(_ p:Cell)->Int { p.y*size+p.x }
    func cell(_ i:Int)->Cell { Cell(x:i%size,y:i/size) }
    func adjacent(_ i:Int,diagonal:Bool=false)->[Int] {
        let p = cell(i)
        var v = [(1,0),(-1,0),(0,1),(0,-1)]
        if diagonal { v += [(1,1),(-1,1),(1,-1),(-1,-1)] }
        return v.map{p.moved($0.0,$0.1)}.filter{inside($0)}.map{index($0)}
    }
    mutating func finish(_ win:Bool) { ended = true; won = win; if win { score += max(10,100-moves) } }
    mutating func recount() {
        for i in board.indices { board[i] = fixed.contains(i) ? -1 : adjacent(i,diagonal:true).filter{fixed.contains($0)}.count }
    }
    mutating func loadCrates() {
        player = Cell(x:1,y:1)
        walls = Set((0..<49).map{cell($0)}.filter{$0.x==0 || $0.x==6 || $0.y==0 || $0.y==6})
        crates = [Cell(x:2,y:2),Cell(x:4,y:3)]; goals = [Cell(x:2,y:4),Cell(x:4,y:5)]
        if stage>=2 { walls.insert(Cell(x:3,y:3)); crates.insert(Cell(x:4,y:2)); goals.insert(Cell(x:5,y:2)) }
        if stage>=3 { walls.insert(Cell(x:3,y:4)); player = Cell(x:1,y:2) }
    }
    mutating func generateMaze() {
        player = Cell(x:0,y:0); target = Cell(x:8,y:8); walls = Set((0..<81).map{cell($0)}); walls.remove(player)
        var stack = [player]
        while let p = stack.last {
            let options = [(2,0),(-2,0),(0,2),(0,-2)].map{p.moved($0.0,$0.1)}.filter{inside($0) && walls.contains($0)}
            if let n = options.randomElement() { walls.remove(Cell(x:(p.x+n.x)/2,y:(p.y+n.y)/2));walls.remove(n);stack.append(n) }
            else { stack.removeLast() }
        }
    }
    var sortedTubes:Bool { tubes.allSatisfy{$0.isEmpty || ($0.count==4 && Set($0).count==1)} }
    func validSudoku()->Bool {
        let range = Set(1...4)
        for i in 0..<4 {
            if Set(board[i*4..<i*4+4]) != range || Set((0..<4).map{board[$0*4+i]}) != range { return false }
        }
        for i in [0,2,8,10] { if Set([board[i],board[i+1],board[i+4],board[i+5]]) != range { return false } }
        return true
    }
    mutating func step(_ dx:Int,_ dy:Int) {
        guard !ended,abs(dx)+abs(dy)==1 else { return }
        let p = player.moved(dx,dy)
        guard inside(p),!walls.contains(p) else { return }
        if game == .crates {
            if crates.contains(p) {
                let n = p.moved(dx,dy); guard inside(n),!walls.contains(n),!crates.contains(n) else { return }
                crates.remove(p); crates.insert(n)
            }
            player = p; moves += 1
            if crates==goals { score += 40; if stage==3 { finish(true) } else { stage += 1; loadCrates() } }
        } else if game == .maze {
            player = p; moves += 1; if p==target { finish(true) }
        }
    }
    func flips(_ i:Int,_ side:Int)->[Int] {
        guard i>=0,i<board.count,board[i]==0 else { return [] }
        let p = cell(i); var result:[Int] = []
        for dx in -1...1 { for dy in -1...1 where dx != 0 || dy != 0 {
            var q = p.moved(dx,dy),line:[Int] = []
            while inside(q) && board[index(q)]==3-side { line.append(index(q)); q = q.moved(dx,dy) }
            if inside(q) && board[index(q)]==side { result += line }
        }}
        return result
    }
    mutating func placeDisc(_ i:Int,_ side:Int) {
        let f = flips(i,side); guard !f.isEmpty else { return }
        board[i] = side; for n in f { board[n] = side }
    }
    mutating func aiDisc() {
        var count = 0
        repeat {
            let options = board.indices.filter{!flips($0,2).isEmpty}
            if let corner = options.first(where:{[0,5,30,35].contains($0)}) { placeDisc(corner,2) }
            else if let i = options.max(by:{flips($0,2).count<flips($1,2).count}) { placeDisc(i,2) }
            count += 1
            let human = board.indices.contains{!flips($0,1).isEmpty}
            let computer = board.indices.contains{!flips($0,2).isEmpty}
            if !human && !computer { score = board.filter{$0==1}.count; finish(score>board.filter{$0==2}.count); return }
            if human { return }
        } while count<36
    }
    func freeTile(_ i:Int)->Bool {
        guard i>=0,i<board.count,board[i]>0 else { return false }
        return i%4==0 || board[i-1]==0 || i%4==3 || board[i+1]==0
    }
    func royalMoves(_ i:Int)->[Int] {
        guard i>=0,i<board.count,board[i] != 0 else { return [] }
        let side = board[i]>0 ? 1 : -1, kind = abs(board[i]), p = cell(i)
        var result:[Int] = []
        if kind==1 {
            let step = -side, q = p.moved(0,step)
            if inside(q) && board[index(q)]==0 { result.append(index(q)) }
            for dx in [-1,1] { let q = p.moved(dx,step); if inside(q) && board[index(q)]*side<0 { result.append(index(q)) } }
        } else if kind==2 {
            for (dx,dy) in [(1,0),(-1,0),(0,1),(0,-1)] {
                var q = p.moved(dx,dy)
                while inside(q) {
                    let v = board[index(q)]
                    if v*side<=0 { result.append(index(q)) }
                    if v != 0 { break }; q = q.moved(dx,dy)
                }
            }
        } else {
            let offsets = kind==3 ? [(2,1),(2,-1),(-2,1),(-2,-1),(1,2),(-1,2),(1,-2),(-1,-2)] : [(-1,-1),(-1,0),(-1,1),(0,-1),(0,1),(1,-1),(1,0),(1,1)]
            for (dx,dy) in offsets { let q = p.moved(dx,dy); if inside(q) && board[index(q)]*side<=0 { result.append(index(q)) } }
        }
        return result
    }
    mutating func moveRoyal(_ from:Int,_ to:Int) {
        let v = board[from], captured = board[to]; board[to] = v; board[from] = 0
        if abs(v)==1 && (to/5==0 || to/5==4) { board[to] = v>0 ? 2 : -2 }
        if v>0 && captured<0 { score += abs(captured)*3 }
        if abs(captured)==4 { finish(v>0) }
    }
    mutating func aiRoyal() {
        var choices:[(Int,Int,Int)] = []
        for i in board.indices where board[i]<0 {
            for j in royalMoves(i) { choices.append((i,j,board[j]*5+Int.random(in:0...3))) }
        }
        if let m = choices.max(by:{$0.2<$1.2}) { moveRoyal(m.0,m.1) } else { finish(true) }
        if !ended && !board.indices.contains(where:{board[$0]>0 && !royalMoves($0).isEmpty}) { finish(false) }
    }
    mutating func tap(_ i:Int) {
        guard !ended else { return }
        switch game {
        case .sudoku:
            guard board.indices.contains(i),!fixed.contains(i) else { return }
            board[i] = digit; moves += 1; if validSudoku() { finish(true) }
        case .mines:
            guard board.indices.contains(i),!open.contains(i) else { return }
            if flagMode { if flags.contains(i) { flags.remove(i) } else { flags.insert(i) }; return }
            guard !flags.contains(i) else { return }
            if firstMine {
                firstMine = false
                if fixed.remove(i) != nil { if let n = board.indices.first(where:{$0 != i && !fixed.contains($0)}) { fixed.insert(n) }; recount() }
            }
            moves += 1
            if fixed.contains(i) { open.insert(i); finish(false); return }
            var queue = [i]
            while let n = queue.popLast() {
                if open.contains(n) || flags.contains(n) || fixed.contains(n) { continue }
                open.insert(n); score += 1
                if board[n]==0 { queue += adjacent(n,diagonal:true) }
            }
            if open.count==board.count-fixed.count { finish(true) }
        case .crates,.maze:
            guard i>=0,i<size*size else { return }
            let p = cell(i),dx = p.x-player.x,dy = p.y-player.y
            if abs(dx)>abs(dy) { step(dx>0 ? 1 : -1,0) }
            else if dy != 0 { step(0,dy>0 ? 1 : -1) }
        case .sort:
            guard tubes.indices.contains(i) else { return }
            guard let from = selected else { if !tubes[i].isEmpty { selected = i }; return }
            selected = nil
            if from==i { return }
            guard let v = tubes[from].last,tubes[i].count<4,(tubes[i].isEmpty || tubes[i].last==v) else { status = "Ten sam kolor"; return }
            while tubes[from].last==v && tubes[i].count<4 { let value = tubes[from].removeLast(); tubes[i].append(value) }
            moves += 1; if sortedTubes { finish(true) }
        case .reversi:
            guard !flips(i,1).isEmpty else { return }; placeDisc(i,1); moves += 1; aiDisc()
        case .tiles:
            guard freeTile(i) else { return }
            if let a = selected {
                selected = nil
                if a != i && board[a]==board[i] { board[a] = 0; board[i] = 0; score += 10; moves += 1; if board.allSatisfy({$0==0}) { finish(true) } }
                else { selected = i }
            } else { selected = i }
        case .spider:
            guard columns.indices.contains(i) else { return }
            guard let a = selected else { if !columns[i].isEmpty { selected = i };return }
            selected = nil; if a==i { return }
            if let rank = columns[a].last {
                var start = columns[a].count-1
                while start>0 && columns[a][start-1]==columns[a][start]+1 { start -= 1 }
                let possible = (start..<columns[a].count).first{columns[i].last==nil || columns[i].last==columns[a][$0]+1}
                if let n = possible { let moved = Array(columns[a][n...]); columns[a].removeSubrange(n...); columns[i] += moved; moves += 1; checkSpider() }
                else { status = "Ułóż malejąco \(rank)" }
            }
        case .royal:
            guard board.indices.contains(i) else { return }
            if board[i]>0 { selected = i; return }
            if let a = selected,royalMoves(a).contains(i) { selected = nil; moves += 1; moveRoyal(a,i); if !ended { aiRoyal() } }
        default: break
        }
    }
    mutating func deal() {
        guard game == .spider,!ended,!stock.isEmpty else { return }
        for i in columns.indices where !stock.isEmpty { columns[i].append(stock.removeLast()) }; moves += 1; checkSpider()
    }
    mutating func checkSpider() {
        for i in columns.indices {
            if columns[i].suffix(7).elementsEqual([7,6,5,4,3,2,1]) { columns[i].removeLast(7); score += 30 }
        }
        if stock.isEmpty && columns.allSatisfy({$0.isEmpty}) { finish(true) }
    }
}

struct BonusAction {
    let game:BonusGame
    var ticks = 0
    var score = 0
    var lives = 3
    var stage = 1
    var energy = 100
    var ended = false
    var won = false
    var aim = ArcadePos(x:50,y:22)
    var paddle = 50.0
    var paddleGoal = 50.0
    var ball = ArcadePos(x:50,y:64)
    var vx = 1.15
    var vy = 1.6
    var actors:[ArcadeActor] = []
    var serial = 0
    var pulse = 0
    var cooldown = 0
    var mode = 0
    var shots = 0
    var power = 65.0
    var flash = false
    var status = ""
    var moving:Bool { actors.contains{hypot($0.vx,$0.vy)>0.08} }
    init(_ game:BonusGame) {
        self.game = game
        if game == .pulse { lives = 5; spawnTargets() }
        if game == .breakout { bricks() }
        if game == .billiards {
            lives = 12; ball = ArcadePos(x:50,y:80); vx = 0; vy = 0
            add(ball,kind:0,r:3)
            for i in 0..<6 { add(ArcadePos(x:42+Double(i%3)*8,y:25+Double(i/3)*8),kind:i+1,r:3) }
        }
    }
    mutating func add(_ p:ArcadePos,kind:Int,r:Double,hp:Int=1,vx:Double=0,vy:Double=0) {
        serial += 1; actors.append(ArcadeActor(id:serial,p:p,vx:vx,vy:vy,kind:kind,hp:hp,radius:r))
    }
    mutating func spawnTargets() {
        for i in 0..<min(5,2+stage) {
            add(ArcadePos(x:Double.random(in:14...86),y:Double.random(in:15...70)),kind:i%3,r:6,hp:stage>=3 && i%3==0 ? 2 : 1,vx:Bool.random() ? 0.4 : -0.4)
        }
    }
    mutating func bricks() {
        actors.removeAll()
        for row in 0..<4 { for col in 0..<6 {
            add(ArcadePos(x:9+Double(col)*16.4,y:12+Double(row)*7),kind:row%4+1,r:4,hp:stage>=2 && row==0 ? 2 : 1)
        }}
    }
    mutating func finish(_ win:Bool) { ended = true; won = win }
    mutating func tap(_ p:ArcadePos) {
        guard !ended else { return }
        switch game {
        case .pulse: aim = p
        case .breakout: paddleGoal = min(86,max(14,p.x))
        case .billiards: if !moving { aim = p }
        default: break
        }
    }
    mutating func action() {
        guard !ended else { return }
        if game == .pulse {
            guard cooldown==0,energy>=15 else { return }
            energy -= 15; pulse = 7; cooldown = 7
            let limit = mode==0 ? 16.0 : mode==1 ? 25.0 : 11.0
            if let i = actors.indices.min(by:{actors[$0].p.distance(aim)<actors[$1].p.distance(aim)}),actors[i].p.distance(aim)<limit {
                actors[i].hp -= mode==2 ? 2 : 1
                if actors[i].hp<=0 { actors.remove(at:i); score += 10 }
                else { score += 2 }
                status = "Trafienie"
            } else { status = "Spróbuj ponownie" }
            if actors.isEmpty { stage += 1; energy = min(100,energy+25); if stage>=7 { finish(true) } else { spawnTargets() } }
        } else if game == .billiards {
            guard !moving,let cue = actors.firstIndex(where:{$0.kind==0}),lives>0 else { return }
            let p = actors[cue].p
            guard p.distance(aim)>1 else { return }
            let angle = atan2(aim.y-p.y,aim.x-p.x),speed = 1.2+power/22
            actors[cue].vx = cos(angle)*speed; actors[cue].vy = sin(angle)*speed; lives -= 1; shots += 1
        }
    }
    mutating func charge() { if game == .pulse { energy = 100; cooldown = max(cooldown,5); status = "Naładowano" } }
    mutating func tick() {
        guard !ended else { return }
        ticks += 1
        if cooldown>0 { cooldown -= 1 }; if pulse>0 { pulse -= 1 }
        switch game {
        case .pulse:
            if ticks%3==0 { energy = min(100,energy+1) }
            for i in actors.indices {
                actors[i].p.x += actors[i].vx
                if actors[i].p.x<9 || actors[i].p.x>91 { actors[i].vx *= -1 }
                actors[i].p.y += 0.055+Double(stage)*0.012
            }
            if actors.contains(where:{$0.p.y>90}) {
                actors.removeAll{$0.p.y>90}; lives -= 1; if lives<=0 { finish(false); return }
                if actors.isEmpty { spawnTargets() }
            }
            if ticks>=800 { finish(score>=80) }
        case .breakout:
            paddle += max(-6,min(6,paddleGoal-paddle))
            let oldY=ball.y
            ball = ball.moved(vx,vy)
            if ball.x<3 || ball.x>97 { vx *= -1; ball.x = min(97,max(3,ball.x)) }
            if ball.y<3 { vy = abs(vy); ball.y = 3 }
            if let hit = actors.firstIndex(where:{abs($0.p.x-ball.x)<9 && abs($0.p.y-ball.y)<4}) {
                vy *= -1; actors[hit].hp -= 1
                if actors[hit].hp<=0 { actors.remove(at:hit); score += 5 }
                ball.y += vy*2
            }
            if oldY<84 && ball.y>=84 && vy>0 && abs(ball.x-paddle)<16 { ball.y = 83.5; vy = -min(3.2,abs(vy)+0.04); vx = (ball.x-paddle)*0.12 }
            if ball.y>103 { lives -= 1; if lives<=0 { finish(false) } else { ball = ArcadePos(x:50,y:64);vy = -1.6 } }
            if actors.isEmpty && !ended { if stage==3 { finish(true) } else { stage += 1; bricks(); ball = ArcadePos(x:50,y:64); vy = -2 } }
        case .billiards:
            for i in actors.indices {
                actors[i].p = actors[i].p.moved(actors[i].vx,actors[i].vy)
                let p = actors[i].p
                if p.x<5 || p.x>95 { actors[i].vx *= -1; actors[i].p.x = min(95,max(5,p.x)) }
                if p.y<5 || p.y>95 { actors[i].vy *= -1; actors[i].p.y = min(95,max(5,p.y)) }
                actors[i].vx *= 0.966; actors[i].vy *= 0.966
                if hypot(actors[i].vx,actors[i].vy)<0.08 { actors[i].vx = 0; actors[i].vy = 0 }
            }
            if actors.count>1 {
                for i in 0..<(actors.count-1) { for j in (i+1)..<actors.count {
                    let dx = actors[j].p.x-actors[i].p.x,dy = actors[j].p.y-actors[i].p.y,d = hypot(dx,dy)
                    if d<6 && d>0.01 {
                        let nx = dx/d,ny = dy/d,overlap = (6-d)/2
                        actors[i].p = actors[i].p.moved(-nx*overlap,-ny*overlap); actors[j].p = actors[j].p.moved(nx*overlap,ny*overlap)
                        let relative = (actors[i].vx-actors[j].vx)*nx+(actors[i].vy-actors[j].vy)*ny
                        if relative>0 {
                            actors[i].vx -= relative*nx; actors[i].vy -= relative*ny
                            actors[j].vx += relative*nx; actors[j].vy += relative*ny
                        }
                    }
                }}
            }
            let pockets = [ArcadePos(x:5,y:5),ArcadePos(x:95,y:5),ArcadePos(x:5,y:95),ArcadePos(x:95,y:95)]
            var kept:[ArcadeActor] = []
            for var a in actors {
                if pockets.contains(where:{$0.distance(a.p)<6}) {
                    if a.kind==0 { a.p = ArcadePos(x:50,y:80); a.vx = 0; a.vy = 0; kept.append(a); status = "Faul" }
                    else { score += 10; status = "Wbita!" }
                } else { kept.append(a) }
            }
            actors = kept
            if actors.count==1 { finish(true) } else if lives<=0 && !moving { finish(false) }
        default: break
        }
    }
}
