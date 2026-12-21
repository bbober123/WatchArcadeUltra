import Foundation
@main struct Smoke {
    static func main() {
        let viewport = CGSize(width:150,height:104)
        let center = PlayfieldGeometry.position(CGPoint(x:75,y:52),in:viewport)
        precondition(center?.x==50 && center?.y==50)
        precondition(PlayfieldGeometry.cell(CGPoint(x:149,y:103),in:viewport,count:8)==Cell(x:7,y:7))
        precondition(PlayfieldGeometry.cell(CGPoint(x:150,y:104),in:viewport,count:8)==Cell(x:7,y:7))
        precondition(PlayfieldGeometry.cell(CGPoint(x:-5,y:10),in:viewport,count:8)==Cell(x:0,y:0))
        precondition(PlayfieldGeometry.position(CGPoint(x:0,y:0),in:CGSize(width:0,height:0))==nil)
        var snakeInput = Engine(.trail)
        snakeInput.swipe(0,-1); snakeInput.swipe(-1,0)
        precondition(snakeInput.direction==Cell(x:0,y:-1))
        precondition(Game.allCases.count == 24)
        precondition(Set(Game.allCases.map(\.id)).count == 24)
        for game in Game.allCases {
            for _ in 0..<20 {
                var e = Engine(game)
                for _ in 0..<400 {
                    precondition(e.tiles.count==e.size*e.size,game.rawValue)
                    precondition(e.score>=0,game.rawValue)
                    if e.finished { break }
                    if Bool.random() { e.tap(Cell(x:Int.random(in:0..<e.size),y:Int.random(in:0..<e.size))) }
                    if e.usesCrown { e.steer(Int.random(in:0..<e.size)) }
                    e.tick()
                }
            }
        }
        var fusion = Engine(.merge)
        fusion.values = [2,2,2,2]+Array(repeating:0,count:12)
        fusion.moveMerge(dx:-1,dy:0)
        precondition(fusion.values[0]==4 && fusion.values[1]==4 && fusion.score==8)
        var craft = Engine(.blockcraft)
        craft.tap(Cell(x:0,y:4)); craft.tap(Cell(x:0,y:0))
        precondition(craft.values[32]==0 && craft.values[0]>0 && craft.score==3)
        var city = Engine(.city)
        city.player = Cell(x:5,y:6); city.tap(Cell(x:6,y:6))
        precondition(city.cargo)
        city.player = Cell(x:0,y:1); city.tap(Cell(x:0,y:0))
        precondition(!city.cargo && city.score==15)
        var tower = Engine(.tower)
        tower.tap(Cell(x:2,y:1)); precondition(tower.energy==7 && tower.fixed.contains(Cell(x:2,y:1)))
        tower.tap(Cell(x:2,y:1)); precondition(tower.energy==2 && tower.upgrades[Cell(x:2,y:1)]==2)
        var blast = Engine(.blast)
        blast.tap(blast.player); precondition(blast.bomb != nil)
        for _ in 0..<8 { blast.tick() }
        precondition(blast.bomb==nil && blast.lives==2)
        var drive = CityEngine()
        for _ in 0..<90 { drive.step() }
        precondition(drive.cargo && drive.wanted==1)
        precondition(CityEngine.drivable(drive.player))
        drive.player = drive.destination; drive.step()
        precondition(drive.deliveries==1 && drive.score==75)
        drive.nitro(); precondition(drive.boost<100)
        for _ in 0..<1500 {
            if drive.finished { break }
            if Bool.random() { drive.turn(Double.random(in:-0.8...0.8)) }
            drive.step()
            precondition(CityEngine.drivable(drive.player))
        }
        var walk = CityEngine()
        walk.toggleVehicle()
        precondition(walk.onFoot && walk.nearCar)
        walk.toggleVehicle()
        precondition(!walk.onFoot)
        walk.toggleVehicle()
        walk.player = CityEngine.doors[0]
        walk.interactDoor()
        precondition(walk.interior && walk.onFoot)
        walk.fire()
        precondition(walk.ammo==11 && walk.shots.count==1)
        walk.drones.removeAll()
        walk.player = CityPoint(x:110,y:45)
        walk.step()
        precondition(!walk.lootAvailable && walk.ammo==12 && walk.score==20)
        walk.player = CityPoint(x:110,y:190)
        walk.interactDoor()
        precondition(!walk.interior && walk.onFoot)
        var sandbox = BlockWorld(seed:12345)
        precondition(sandbox.cells.count==1600)
        sandbox.move(to:WorldPoint(x:18,y:20))
        sandbox.tick(); sandbox.tick()
        precondition(sandbox.player==WorldPoint(x:18,y:20))
        for _ in 0..<3 { sandbox.mine(WorldPoint(x:17,y:20)) }
        precondition(sandbox.wood==3 && sandbox.tile(WorldPoint(x:17,y:20)).object == .clear)
        sandbox.player = WorldPoint(x:20,y:18)
        for _ in 0..<3 { sandbox.mine(WorldPoint(x:20,y:17)) }
        precondition(sandbox.stone==3)
        sandbox.craft(.pick)
        precondition(sandbox.pick && sandbox.stone==0 && sandbox.wood==1)
        sandbox.wood += 2; sandbox.craft(.planks)
        sandbox.build(.woodWall,at:WorldPoint(x:21,y:18))
        precondition(sandbox.tile(WorldPoint(x:21,y:18)).object == .woodWall && sandbox.planks==3)
        sandbox.hunger = 60; sandbox.eat()
        precondition(sandbox.hunger==85)
        sandbox.enemies = [WorldEnemy(id:1,position:WorldPoint(x:20,y:19),hp:1)]
        sandbox.attack(WorldPoint(x:20,y:19))
        precondition(sandbox.enemies.isEmpty && sandbox.defeated==1)
        sandbox.ticks = 167; sandbox.tick()
        precondition(sandbox.night)
        let restored = BlockWorld.decode(sandbox.encoded())!
        precondition(restored.pick && restored.placed==1 && restored.score==sandbox.score && restored.player==sandbox.player)
        precondition(ActionArcade.games.count==15)
        for g in ActionArcade.games {
            for _ in 0..<8 {
                var a = ActionArcade(g)
                for _ in 0..<1300 {
                    if a.finished { break }
                    if Int.random(in:0...8)==0 {
                        a.input(ArcadePos(x:Double.random(in:2...98),y:Double.random(in:2...98)))
                    }
                    if Int.random(in:0...8)==0 { a.action() }
                    a.tick()
                    precondition(a.score>=0 && a.player.x.isFinite && a.player.y.isFinite,g.rawValue)
                }
            }
        }
        var soccer = ActionArcade(.football)
        soccer.target = 20; soccer.action()
        for _ in 0..<20 { soccer.tick() }
        precondition(soccer.score==10)
        var basket = ActionArcade(.hoop)
        basket.meter = 0.5; basket.action()
        for _ in 0..<60 { basket.tick() }
        precondition(basket.score==3)
        var table = ActionArcade(.pong)
        table.ball = ArcadePos(x:50,y:84); table.vx = 0; table.vy = 2
        table.tick(); precondition(table.vy<0)
        var runner = ActionArcade(.runner)
        runner.steer(90); precondition(runner.lane==2)
        runner.player.y = 78; runner.action(); runner.tick(); precondition(runner.player.y<78)
        var miner = Engine(.mining)
        miner.energy = 20; miner.tap(Cell(x:1,y:0))
        precondition(miner.workers==1 && miner.energy==2)
        for _ in 0..<5 { miner.tick() }
        precondition(miner.energy==3)
        // Eco rendering groups two 20 Hz simulation steps into each displayed frame.
        var normal = CityEngine(), eco = CityEngine()
        normal.braking = true; eco.braking = true
        for _ in 0..<20 { normal.advance(frames:1) }
        for _ in 0..<10 { eco.advance(frames:2) }
        precondition(normal.time==eco.time && normal.player==eco.player)
        precondition(normal.traffic.map(\.position)==eco.traffic.map(\.position))
        var autoWorld = BlockWorld(seed:12345)
        precondition(autoWorld.approach(WorldPoint(x:17,y:20)))
        for _ in 0..<8 { autoWorld.tick() }
        precondition(autoWorld.close(WorldPoint(x:17,y:20)))
        precondition(BonusGame.allCases.count==12)
        var sudoku = BonusPuzzle(.sudoku)
        sudoku.board = [1,2,3,4,3,4,1,2,2,1,4,3,4,3,2,1]
        precondition(sudoku.validSudoku())
        var mines = BonusPuzzle(.mines)
        let first = mines.fixed.first!
        mines.tap(first)
        precondition(!mines.fixed.contains(first) && mines.open.contains(first))
        var sort = BonusPuzzle(.sort)
        sort.tubes = [[1,1,2,2],[2,2,3,3],[3,3,1,1],[],[]]
        for (a,b) in [(0,3),(1,4),(1,3),(2,0),(2,4)] { sort.tap(a); sort.tap(b) }
        precondition(sort.won && sort.sortedTubes)
        var discs = BonusPuzzle(.reversi)
        let legal = discs.board.indices.first{!discs.flips($0,1).isEmpty}!
        discs.tap(legal)
        precondition(discs.moves==1)
        var pulse = BonusAction(.pulse)
        pulse.tap(pulse.actors[0].p); pulse.action()
        precondition(pulse.score>=10 && pulse.energy==85)
        var breakout = BonusAction(.breakout)
        breakout.tick()
        precondition(breakout.ball.y != 64)
        var billiards = BonusAction(.billiards)
        billiards.action()
        precondition(billiards.moving && billiards.lives==11)
        precondition(LabDevice.allCases.count==12)
        precondition(LabDevice.allCases.filter{$0.classic}.count==6)
        precondition(LabDevice.ak47.name=="AK-47")
        for d in LabDevice.allCases {
            var lab = LabEngine()
            lab.select(d)
            for _ in 0..<d.capacity {
                precondition(lab.activate())
                precondition(!lab.activate())
                for _ in 0..<d.duration { lab.tick() }
            }
            precondition(lab.charge==0 && !lab.activate())
            precondition(lab.recharge())
            for _ in 0..<d.recharge { lab.tick() }
            precondition(lab.charge==d.capacity && !lab.active)
        }
        var detector = LabGestureDetector()
        for _ in 0..<5 { precondition(detector.input(0.1)==nil) }
        precondition(detector.input(0.6) == .activate)
        precondition(detector.input(0.6)==nil)
        precondition(detector.input(0.1)==nil)
        precondition(detector.input(-0.4) == .recharge)
        precondition(CrownGame.allCases.count==4)
        var vault=VaultEngine()
        vault.code=[2,4,7]
        _=vault.setDigit(1); _=vault.confirm()
        precondition(vault.ticks==440)
        for digit in [2,4,7] { _=vault.setDigit(digit); precondition(vault.correct); _=vault.confirm() }
        precondition(vault.level==2 && vault.score>0)
        var lander=LandingEngine()
        lander.altitude=0.1;lander.speed=2
        _=lander.tick()
        precondition(lander.landed && !lander.ended && lander.score>0)
        lander.next();precondition(lander.level==2 && !lander.landed)
        lander.altitude=0.1;lander.speed=12;_=lander.tick();precondition(lander.ended)
        var stackTower=TowerEngine()
        stackTower.movingX=28;_=stackTower.drop()
        precondition(stackTower.width==54 && stackTower.height==1)
        stackTower.movingX=28;_=stackTower.drop()
        precondition(stackTower.width==54 && stackTower.streak==1)
        var echo=EchoEngine()
        echo.sequence=[2]
        var beats=0
        for _ in 0..<echo.interval {if case .tap=echo.tick() {beats += 1}}
        precondition(beats==3 && !echo.playback)
        _=echo.push(2);precondition(echo.sequence.count==2 && echo.score==10)
        var paddle=BonusAction(.breakout)
        paddle.ball=ArcadePos(x:50,y:83);paddle.vx=0;paddle.vy=2
        paddle.tick();precondition(paddle.vy<0)
        precondition(SensorGame.allCases.count==4)
        var duel=ReflexDuel()
        duel.delay=3;duel.requiresLift=true
        _=duel.lift();precondition(duel.ended && !duel.won)
        duel=ReflexDuel();duel.delay=3;duel.requiresLift=true
        for _ in 0..<4 {_=duel.tick()}
        _=duel.lift();_=duel.tap()
        precondition(duel.won && duel.reaction==50)
        var heart=HeartPuzzle()
        heart.updatePulse(75);heart.updatePulse(130)
        precondition(heart.speed==1.25)
        heart.updatePulse(nil);precondition(heart.speed==1)
        heart.target=[1];_=heart.push(1);precondition(heart.level==2 && heart.score==25)
        var sonar=SonarEngine()
        sonar.target=355;sonar.turn(3)
        precondition(sonar.distance==8 && sonar.band==3)
        _=sonar.locate();precondition(sonar.stage==2)
        var pet=PocketPet()
        pet.credit(steps:1000,day:"a");precondition(pet.xp==20)
        pet.credit(steps:1000,day:"a");precondition(pet.xp==20)
        pet.credit(steps:1250,day:"a");precondition(pet.xp==25)
        pet.battleWin();precondition(pet.wins==1 && pet.xp==37)
        print("44 games and Wrist Lab: engine smoke tests passed")
    }
}
