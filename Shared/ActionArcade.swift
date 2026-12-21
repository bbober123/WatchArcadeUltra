import Foundation

struct ArcadePos: Equatable {
    var x: Double
    var y: Double
    func distance(_ p:ArcadePos)->Double { hypot(x-p.x,y-p.y) }
    func moved(_ dx:Double,_ dy:Double)->ArcadePos { ArcadePos(x:x+dx,y:y+dy) }
}
struct ArcadeActor: Identifiable {
    var id: Int
    var p: ArcadePos
    var vx: Double = 0
    var vy: Double = 0
    var kind: Int = 0
    var hp: Int = 1
    var radius: Double = 4
}
struct ArcadeParticle: Identifiable {
    var id: Int
    var p:ArcadePos
    var vx:Double
    var vy:Double
    var life:Int
    var kind:Int
}

/// Frame-based original arcade games; all coordinates are normalized to a 100 × 100 arena.
struct ActionArcade {
    static let games: Set<Game> = [.drift,.football,.survival,.laser,.wing,.defense,.orbit,.hoop,.runner,.fish,.ninja,.pong,.plane,.moto,.alien]
    let game:Game
    var ticks = 0
    var score = 0
    var hp = 3
    var level = 1
    var coins = 0
    var finished = false
    var won = false
    var player = ArcadePos(x:50,y:84)
    var goal = ArcadePos(x:50,y:84)
    var ball = ArcadePos(x:50,y:84)
    var vx = 0.0
    var vy = 0.0
    var enemyPaddle = 50.0
    var actors:[ArcadeActor] = []
    var shots:[ArcadeActor] = []
    var particles:[ArcadeParticle] = []
    var serial = 0
    var cooldown = 0
    var safe = 0
    var phase = 0
    var energy = 100
    var ammo = 8
    var attempts = 0
    var meter = 0.0
    var target = 50.0
    var drift = 0.0
    var distance = 0.0
    var message = ""
    var messageUntil = 0
    var lane = 1
    var gateGap = 40.0
    var gateX = 108.0
    var gateSecondX = 160.0
    var gateSecondGap = 65.0
    var combo = 0
    var boss = false
    var fishOn = false
    var fishValue = 0
    var fishPower = 0
    var fishTime = 0
    var reel = 0
    var opponent = 0
    init(_ game:Game) {
        self.game = game
        if game == .survival { player = ArcadePos(x:50,y:50); goal = player; hp = 5; spawnZombie(); spawnZombie() }
        if game == .defense { hp = 5; player = ArcadePos(x:50,y:88) }
        if game == .laser || game == .moto { player = ArcadePos(x:22,y:78); goal = player }
        if game == .wing { player = ArcadePos(x:24,y:45); goal = player }
        if game == .ninja { player = ArcadePos(x:13,y:72); goal = player }
        if game == .pong { ball = ArcadePos(x:50,y:50); vx = 1.1; vy = 1.6 }
        if game == .fish { player = ArcadePos(x:50,y:14); goal = player; for _ in 0..<4 { spawnFish() } }
        if game == .football { target = 50; ball = ArcadePos(x:50,y:83); hp = 5 }
        if game == .hoop { target = 50; ball = ArcadePos(x:22,y:82); hp = 5 }
        if game == .alien { spawnFormation() }
        if game == .plane { player = ArcadePos(x:50,y:78); goal = player }
    }
    var timed:Bool { [.survival,.defense,.orbit,.fish,.plane,.alien].contains(game) }
    var timeLeft:Int { max(0,(1200-ticks+19)/20) }
    var status:String {
        if ticks<messageUntil { return message }
        switch game {
        case .football: return "Strzały \(attempts)/5"
        case .hoop: return "Traf w zielone pole!"
        case .survival: return "Fala \(level) • Energia \(ammo)"
        case .defense,.orbit,.alien: return boss ? "BOSS" : "Fala \(level)"
        case .drift: return "Nitro \(energy)%"
        case .runner: return "Monety \(coins) • \(Int(distance)) m"
        case .fish: return fishOn ? "Zwijaj! \(reel)/\(fishPower)" : phase==1 ? "Czekaj na branie" : "Wybierz miejsce i zarzuć"
        case .pong: return "\(score) : \(opponent)"
        case .moto: return "Trasa \(Int(distance))/500 m"
        default: return "Poziom \(level)"
        }
    }
    var actionTitle:String? {
        switch game {
        case .drift:return "Nitro"
        case .survival:return ammo>0 ? "Strzał \(ammo)" : "Załaduj"
        case .defense:return "Impuls \(energy)%"
        case .orbit,.alien:return "Strzał"
        case .runner:return "Skok"
        case .fish:return fishOn ? "Zwijaj" : phase==1 ? "Podciągnij" : "Zarzuć"
        case .plane:return "Dopalacz"
        case .football:return "Strzał"
        case .hoop:return "Rzut"
        case .moto:return "Skok"
        default:return nil
        }
    }
    var usesCrown:Bool { [.drift,.football,.orbit,.runner,.fish,.pong,.plane,.alien].contains(game) }
    mutating func say(_ s:String) { message = s; messageUntil = ticks+24 }
    mutating func end(_ success:Bool=false) { finished = true; won = success }
    mutating func hit() {
        guard safe==0 else { return }
        hp = max(0,hp-1); safe = 24; burst(player,kind:4)
        if hp<=0 { end() }
    }
    mutating func add(_ p:ArcadePos,vx:Double=0,vy:Double=0,kind:Int=0,hp:Int=1,r:Double=4) {
        serial += 1; actors.append(ArcadeActor(id:serial,p:p,vx:vx,vy:vy,kind:kind,hp:hp,radius:r))
    }
    mutating func shoot(_ p:ArcadePos,vx:Double,vy:Double,kind:Int=0) {
        serial += 1; shots.append(ArcadeActor(id:serial,p:p,vx:vx,vy:vy,kind:kind,hp:1,radius:1.6))
    }
    mutating func burst(_ p:ArcadePos,kind:Int=1) {
        for _ in 0..<7 { serial += 1; particles.append(ArcadeParticle(id:serial,p:p,vx:Double.random(in:-1...1),vy:Double.random(in:-1...1),life:12,kind:kind)) }
        if particles.count>80 { particles.removeFirst(particles.count-80) }
    }
    mutating func spawnZombie() {
        let side = Int.random(in:0...3), n = Double.random(in:7...93)
        let p = side==0 ? ArcadePos(x:2,y:n) : side==1 ? ArcadePos(x:98,y:n) : side==2 ? ArcadePos(x:n,y:2) : ArcadePos(x:n,y:98)
        add(p,kind:1,hp:min(3,level),r:4)
    }
    mutating func spawnFish() {
        let speed = Double.random(in:0.35...0.85),right = Bool.random()
        let rare = Int.random(in:0...4)==0
        add(ArcadePos(x:right ? -5 : 105,y:Double.random(in:40...88)),vx:right ? speed : -speed,kind:rare ? 3 : 1,hp:1,r:rare ? 6 : 4)
    }
    mutating func spawnFormation() {
        for row in 0..<2 { for col in 0..<5 {
            add(ArcadePos(x:15+Double(col)*17,y:12+Double(row)*12),vx:0.35,kind:1,hp:level>3 ? 2 : 1,r:4)
        }}
    }
    mutating func steer(_ x:Double) {
        guard !finished else { return }
        let x = min(94,max(6,x))
        switch game {
        case .runner: lane = min(2,max(0,Int(x/33.4))); goal.x = [24,50,76][lane]
        case .football: target = x
        case .fish: if phase==0 { goal.x = x }
        default: goal.x = x
        }
    }
    mutating func input(_ p:ArcadePos) {
        guard !finished else { return }
        let p = ArcadePos(x:max(4,min(96,p.x)),y:max(4,min(96,p.y)))
        switch game {
        case .drift,.orbit,.alien,.pong,.runner: steer(p.x)
        case .football: target = p.x; if phase==0 { action() }
        case .hoop: action()
        case .laser,.wing,.moto: action()
        case .survival: goal = p
        case .defense:
            if cooldown==0 {
                cooldown = 5
                if let i = actors.indices.min(by:{actors[$0].p.distance(p)<actors[$1].p.distance(p)}),actors[i].p.distance(p)<10 {
                    actors[i].hp -= 1; burst(actors[i].p,kind:4)
                    if actors[i].hp<=0 { actors.remove(at:i); score += 5; energy = min(100,energy+5) }
                }
            }
        case .fish: if phase==0 { steer(p.x) } else { action() }
        case .ninja: goal.x = p.x<50 ? 13 : 87; vy = -1.6
        case .plane: goal = p
        default: break
        }
    }
    mutating func action() {
        guard !finished else { return }
        switch game {
        case .drift,.plane:
            if energy>=25 { energy -= 25; phase = 35; safe = max(safe,8); say("Dopalacz!") }
        case .football:
            guard phase==0 && attempts<5 else { return }
            phase = 1; ball = ArcadePos(x:50,y:83); vx = (target-50)/14; vy = -5; attempts += 1
        case .hoop:
            guard phase==0 && attempts<5 else { return }
            phase = 1; ball = ArcadePos(x:22,y:82); vx = 1.6
            // The release timing controls the arc. Sweet spot is around meter 0.5.
            vy = -5.7+(meter-0.5)*5.5; attempts += 1
        case .laser,.runner,.moto:
            if player.y>=77.5 { vy = game == .moto ? -4.7 : -4.1; say("Skok") }
        case .wing: vy = -2.35; if phase==0 { phase = 1 }
        case .survival:
            guard cooldown==0 else { return }
            if ammo==0 { ammo = 8; cooldown = 18; say("Przeładowano"); return }
            if let e = actors.filter({$0.kind==1}).min(by:{$0.p.distance(player)<$1.p.distance(player)}) {
                let a = atan2(e.p.y-player.y,e.p.x-player.x)
                shoot(player,vx:cos(a)*4.5,vy:sin(a)*4.5); ammo -= 1; cooldown = 6
            }
        case .defense:
            if energy>=50 {
                energy -= 50
                let before = actors.count
                for a in actors { burst(a.p,kind:4) }; actors.removeAll(); score += before*3; say("Impuls!")
            }
        case .orbit,.alien:
            if cooldown==0 { shoot(player,vx:0,vy:-4.7); cooldown = 5 }
        case .fish:
            if phase==0 { phase = 1; meter = 15; fishTime = 0; say("Zarzucasz...") }
            else if fishOn { reel += 1; if reel>=fishPower { score += fishValue; burst(ArcadePos(x:player.x,y:meter)); fishOn = false; phase = 0; say("Złowiono!") } }
            else if meter>=88 { phase = 0; say("Spróbuj ponownie") }
        default: break
        }
    }
    mutating func tick() {
        guard !finished else { return }
        ticks += 1
        if cooldown>0 { cooldown -= 1 }; if safe>0 { safe -= 1 }
        for i in particles.indices { particles[i].p = particles[i].p.moved(particles[i].vx,particles[i].vy); particles[i].life -= 1 }
        particles.removeAll{$0.life<=0}
        switch game {
        case .drift: raceTick()
        case .football: footballTick()
        case .survival: survivalTick()
        case .laser,.moto: jumpTick()
        case .wing: wingTick()
        case .defense: defenseTick()
        case .orbit,.alien: shooterTick()
        case .hoop: hoopTick()
        case .runner: runnerTick()
        case .fish: fishTick()
        case .ninja: ninjaTick()
        case .pong: pongTick()
        case .plane: planeTick()
        default: break
        }
        if timed && ticks>=1200 && !finished { end(true) }
    }
    mutating func moveToward(_ speed:Double=1.5,vertical:Bool=false) {
        let dx = goal.x-player.x, dy = goal.y-player.y
        player.x += min(speed,max(-speed,dx))
        if vertical { player.y += min(speed,max(-speed,dy)) }
    }
    mutating func raceTick() {
        let speed = phase>0 ? 2.65 : 1.45+Double(level-1)*0.13
        if phase>0 { phase -= 1 } else if ticks%3==0 { energy = min(100,energy+1) }
        drift = (goal.x-player.x)*0.13
        moveToward(2.1)
        player.x = min(85,max(15,player.x))
        distance += speed*0.7
        level = min(7,1+Int(distance)/120)
        if ticks%20==0 { score += 1 }
        if ticks%max(12,23-level)==0 {
            let lanes = [22.0,41,59,78]
            let a = lanes.randomElement()!
            add(ArcadePos(x:a,y:-10),vy:speed*0.85,kind:1,r:6)
            if ticks%40==0 { add(ArcadePos(x:lanes.filter{$0 != a}.randomElement()!,y:-8),vy:speed,kind:2,r:3) }
        }
        for i in actors.indices { actors[i].p.y += speed }
        var keep:[ArcadeActor] = []
        for a in actors {
            if a.p.distance(player)<a.radius+4 {
                if a.kind==2 { score += 5; coins += 1; energy = min(100,energy+10); burst(a.p) }
                else { hit() }
            } else if a.p.y<110 { keep.append(a) }
            else if a.kind==1 && abs(a.p.x-player.x)<12 { score += 2; say("Blisko!") }
        }
        actors = keep
        if distance>=1000 { end(true) }
    }
    mutating func footballTick() {
        enemyPaddle = 50+sin(Double(ticks)*0.11)*31
        if phase==1 {
            ball = ball.moved(vx,vy)
            if ball.y<=14 {
                if abs(ball.x-enemyPaddle)>12 && ball.x>14 && ball.x<86 {
                    score += 10; combo += 1; burst(ball); say("GOOOL!")
                } else { hp -= 1; combo = 0; say("Obrona!") }
                phase = 2; cooldown = 18
            }
        } else if phase==2 && cooldown==0 {
            if attempts>=5 { end(score>=30) }
            else { phase = 0; ball = ArcadePos(x:50,y:83) }
        }
    }
    mutating func survivalTick() {
        moveToward(1.25,vertical:true)
        level = min(8,1+ticks/160)
        if ticks%max(12,32-level*2)==0 && actors.count<18 { spawnZombie() }
        if ticks%130==0 { add(ArcadePos(x:Double.random(in:12...88),y:Double.random(in:12...88)),kind:2,r:4) }
        for i in actors.indices where actors[i].kind==1 {
            let a = atan2(player.y-actors[i].p.y,player.x-actors[i].p.x)
            let speed = 0.4+Double(level)*0.045
            actors[i].p = actors[i].p.moved(cos(a)*speed,sin(a)*speed)
        }
        var keep:[ArcadeActor] = []
        for a in actors {
            if a.p.distance(player)<a.radius+3 {
                if a.kind==2 { ammo = min(8,ammo+4); hp = min(5,hp+1); burst(a.p) }
                else { hit(); keep.append(a) }
            } else { keep.append(a) }
        }
        actors = keep; solveShots()
    }
    mutating func jumpTick() {
        let speed = game == .moto ? 1.6+Double(level)*0.10 : 1.5+Double(level)*0.11
        vy += game == .moto ? 0.21 : 0.23
        player.y = min(78,player.y+vy)
        if player.y>=78 { vy = 0 }
        distance += speed*0.67
        level = min(8,1+Int(distance)/80)
        if ticks%max(18,34-level*2)==0 {
            add(ArcadePos(x:108,y:80),vx:-speed,kind:1,r:game == .moto ? Double.random(in:4...7) : 5)
            if ticks%68==0 { add(ArcadePos(x:113,y:55),vx:-speed,kind:2,r:3) }
        }
        advanceActors()
        var keep:[ArcadeActor] = []
        for a in actors {
            if a.p.distance(player)<a.radius+3 {
                if a.kind==2 { score += 5; burst(a.p) } else { hit() }
            } else if a.p.x > -10 { keep.append(a) }
            else if a.kind==1 { score += 2 }
        }
        actors = keep
        if distance>=(game == .moto ? 500 : 800) { end(true) }
    }
    mutating func wingTick() {
        if phase==0 { return }
        vy += 0.115; player.y += vy
        let speed = 0.95+Double(level)*0.10
        gateX -= speed; gateSecondX -= speed
        if player.y<4 || player.y>96 { end(); return }
        for (x,gap) in [(gateX,gateGap),(gateSecondX,gateSecondGap)] {
            if abs(x-player.x)<8 && abs(player.y-gap)>13 { end(); return }
        }
        if gateX < -10 { gateX = gateSecondX+60; gateGap = Double.random(in:25...75); score += 5; level = min(8,1+score/20) }
        if gateSecondX < -10 { gateSecondX = gateX+60; gateSecondGap = Double.random(in:25...75); score += 5; level = min(8,1+score/20) }
    }
    mutating func defenseTick() {
        level = min(9,1+ticks/150)
        if ticks%max(12,30-level*2)==0 {
            let heavy = level>=3 && Int.random(in:0...4)==0
            add(ArcadePos(x:Double.random(in:8...92),y:-5),vy:0.43+Double(level)*0.07,kind:heavy ? 3 : 1,hp:heavy ? 3 : 1,r:heavy ? 6 : 4)
        }
        advanceActors()
        var keep:[ArcadeActor] = []
        for a in actors { if a.p.y>=87 { safe = 0; hit() } else { keep.append(a) } }
        actors = keep
    }
    mutating func shooterTick() {
        moveToward(2.5)
        level = min(9,1+ticks/160)
        if game == .orbit {
            if ticks%max(12,26-level)==0 {
                add(ArcadePos(x:Double.random(in:10...90),y:-5),vx:Double.random(in:-0.35...0.35),vy:0.7+Double(level)*0.06,kind:1,hp:level>=4 ? 2 : 1,r:4)
            }
            if ticks%220==0 && !boss { add(ArcadePos(x:50,y:-10),vy:0.2,kind:3,hp:10,r:10); boss = true }
            for i in actors.indices { if actors[i].kind==3 && actors[i].p.y>18 { actors[i].vy = 0; actors[i].vx = sin(Double(ticks)/15)*0.8 } }
            advanceActors()
        } else {
            if actors.isEmpty { spawnFormation(); level += 1; score += 10 }
            if actors.contains(where:{$0.p.x<7 || $0.p.x>93}) {
                for i in actors.indices { actors[i].vx *= -1; actors[i].p.x = min(92,max(8,actors[i].p.x)); actors[i].p.y += 5 }
            }
            advanceActors()
        }
        if ticks%max(12,30-level*2)==0,let a = actors.randomElement(),a.p.y<76 { shoot(a.p,vx:(player.x-a.p.x)*0.018,vy:2.4,kind:9) }
        if ticks%10==0 && cooldown==0 { action() }
        var keep:[ArcadeActor] = []
        for a in actors {
            if a.p.y>94 || a.p.distance(player)<a.radius+4 { hit(); if a.kind==3 { boss = false } } else { keep.append(a) }
        }
        actors = keep; solveShots()
    }
    mutating func hoopTick() {
        if phase==0 { meter = (sin(Double(ticks)*0.18)+1)/2 }
        else if phase==1 {
            let previous = ball
            vy += 0.24; ball = ball.moved(vx,vy)
            let crossed = previous.y<40 && ball.y>=40 && ball.x>63 && ball.x<89 && vy>0
            if crossed {
                score += 3; combo += 1; burst(ball); say("SWISH!"); phase = 2; cooldown = 18
            } else if ball.y>103 || ball.x>110 || ball.x < -5 {
                hp -= 1; combo = 0; say("Pudło"); phase = 2; cooldown = 18
            }
        } else if cooldown==0 {
            if attempts>=5 { end(score>=9) }
            else { ball = ArcadePos(x:22,y:82); phase = 0 }
        }
    }
    mutating func runnerTick() {
        moveToward(2.3)
        vy += 0.27; player.y = min(78,player.y+vy); if player.y>=78 { vy = 0 }
        distance += 0.9+Double(level)*0.08; level = min(9,1+Int(distance)/100)
        if ticks%max(12,28-level*2)==0 {
            let xs = [24.0,50,76].shuffled()
            add(ArcadePos(x:xs[0],y:-8),vy:1.5+Double(level)*0.10,kind:1,r:7)
            add(ArcadePos(x:xs[1],y:-8),vy:1.5+Double(level)*0.10,kind:2,r:3)
        }
        advanceActors()
        var keep:[ArcadeActor] = []
        for a in actors {
            // Jumping avoids short barriers (kind 3); full trains still require lane movement.
            if abs(a.p.x-player.x)<7 && abs(a.p.y-78)<7 {
                if a.kind==2 { score += 5; coins += 1; burst(a.p) }
                else if !(a.kind==3 && player.y<67) { hit() } else { score += 2 }
            } else if a.p.y<110 { keep.append(a) }
        }
        actors = keep
        if ticks%68==0 { add(ArcadePos(x:[24.0,50,76].randomElement()!,y:-8),vy:1.7,kind:3,r:5) }
        if ticks%20==0 { score += 1 }
        if distance>=1000 { end(true) }
    }
    mutating func fishTick() {
        moveToward(1.75)
        if ticks%55==0 { spawnFish() }
        advanceActors()
        actors.removeAll{$0.p.x < -12 || $0.p.x>112}
        if phase==1 && !fishOn {
            meter = min(88,meter+1.6); fishTime += 1
            if let n = actors.firstIndex(where:{abs($0.p.x-player.x)<$0.radius+2 && abs($0.p.y-meter)<5}) {
                let fish = actors.remove(at:n); fishOn = true; fishValue = fish.kind==3 ? 15 : 6; fishPower = fish.kind==3 ? 8 : 4; reel = 0; fishTime = 0; say("BRANIE!")
            } else if fishTime>95 { phase = 0; say("Zarzuć ponownie") }
        } else if fishOn {
            fishTime += 1
            if fishTime>52 { fishOn = false; phase = 0; say("Ryba uciekła") }
        }
    }
    mutating func ninjaTick() {
        moveToward(4.0)
        if ticks%25==0 {
            add(ArcadePos(x:Bool.random() ? 13 : 87,y:-6),vy:1.4+Double(level)*0.13,kind:1,r:6)
        }
        advanceActors()
        for a in actors where a.p.distance(player)<a.radius+3 { hit() }
        let before = actors.count; actors.removeAll{$0.p.y>106}
        score += (before-actors.count)*3; level = min(8,1+score/20)
        if score>=100 { end(true) }
    }
    mutating func pongTick() {
        moveToward(2.5)
        enemyPaddle += min(1.15,max(-1.15,ball.x-enemyPaddle))
        ball = ball.moved(vx,vy)
        if ball.x<3 || ball.x>97 { vx *= -1; ball.x = min(97,max(3,ball.x)) }
        if ball.y>=86 && vy>0 && abs(ball.x-player.x)<15 {
            ball.y = 85; vy = -min(3.0,abs(vy)+0.13); vx = (ball.x-player.x)*0.14; burst(ball)
        }
        if ball.y<=14 && vy<0 && abs(ball.x-enemyPaddle)<13 {
            ball.y = 15; vy = abs(vy); vx = (ball.x-enemyPaddle)*0.12
        }
        if ball.y<0 || ball.y>100 {
            if ball.y<0 { score += 1; say("Punkt!") } else { opponent += 1; say("Rywal +1") }
            if score>=5 || opponent>=5 { end(score>=5); return }
            ball = ArcadePos(x:50,y:50); vx = Bool.random() ? 1.0 : -1.0; vy = Bool.random() ? 1.7 : -1.7
        }
    }
    mutating func planeTick() {
        moveToward(phase>0 ? 3.2 : 1.8,vertical:true)
        if phase>0 { phase -= 1 } else if ticks%4==0 { energy = min(100,energy+1) }
        level = min(9,1+ticks/160)
        if ticks%max(10,25-level)==0 { add(ArcadePos(x:Double.random(in:7...93),y:-10),vy:1+Double(level)*0.13,kind:1,r:Double.random(in:5...9)) }
        if ticks%85==0 { add(ArcadePos(x:Double.random(in:10...90),y:-6),vy:1.4,kind:2,r:5) }
        advanceActors()
        var keep:[ArcadeActor] = []
        for a in actors {
            if a.p.distance(player)<a.radius+4 {
                if a.kind==2 { score += 8; energy = min(100,energy+25); burst(a.p) } else { hit() }
            } else if a.p.y<110 { keep.append(a) } else { score += 1 }
        }
        actors = keep
    }
    mutating func advanceActors() {
        for i in actors.indices { actors[i].p = actors[i].p.moved(actors[i].vx,actors[i].vy) }
    }
    mutating func solveShots() {
        var keep:[ArcadeActor] = []
        for var shot in shots {
            shot.p = shot.p.moved(shot.vx,shot.vy)
            if shot.p.x < -4 || shot.p.x>104 || shot.p.y < -4 || shot.p.y>104 { continue }
            if shot.kind==9 {
                if shot.p.distance(player)<5 { hit() } else { keep.append(shot) }
            } else if let i = actors.firstIndex(where:{$0.kind != 2 && $0.p.distance(shot.p)<$0.radius+2}) {
                actors[i].hp -= 1; burst(actors[i].p,kind:4)
                if actors[i].hp<=0 {
                    let a = actors.remove(at:i); score += a.kind==3 ? 25 : 5
                    if a.kind==3 { boss = false; say("Boss pokonany") }
                }
            } else { keep.append(shot) }
        }
        shots = keep
    }
}
