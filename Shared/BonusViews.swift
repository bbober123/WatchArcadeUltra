import SwiftUI
import Combine
import CoreMotion
#if os(watchOS)
import WatchKit
#endif

struct BonusArchive:View {
    @ObservedObject var store:ArcadeStore
    var body: some View {
        ScrollView {
            LazyVStack(alignment:.leading,spacing:7) {
                ForEach(BonusGame.allCases) { g in
                    NavigationLink {
                        if g.action { BonusActionView(game:g,store:store) }
                        else { BonusPuzzleView(game:g,store:store) }
                    } label: {
                        ArcadeRow(icon:g.icon,title:g.name,subtitle:"Rekord \(store.records["bonus."+g.rawValue] ?? 0)",tint:ArcadePalette.bonus(g))
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal,4)
        }.navigationTitle("Nowe gry").arcadeScreen(.pink)
    }
}

struct BonusPuzzleView:View {
    let game:BonusGame
    @ObservedObject var store:ArcadeStore
    @Environment(\.dismiss) private var dismiss
    @State private var puzzle:BonusPuzzle
    @State private var started = false
    @State private var saved = false
    init(game:BonusGame,store:ArcadeStore) { self.game=game; self.store=store; _puzzle=State(initialValue:BonusPuzzle(game)) }
    private func persist() { if started && !saved { store.recordBonus(game,score:puzzle.score,won:puzzle.won); saved = true } }
    private func reset() { persist(); puzzle = BonusPuzzle(game); started = true; saved = false }
    var body: some View {
        Group {
            if !started {
                ScrollView {
                    VStack(spacing:8) {
                        ArcadeHero(icon:game.icon,title:game.name,tint:ArcadePalette.bonus(game))
                        Text(game.hint).font(.system(size:13)).multilineTextAlignment(.center)
                        Button("Graj") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                    }
                }
            } else if puzzle.ended {
                VStack(spacing:8) {
                    ArcadeResult(title:puzzle.won ? "Wygrana!" : "Koniec rundy",score:puzzle.score,won:puzzle.won,tint:store.accent,detail:"Rekord \(store.records["bonus."+game.rawValue] ?? 0)")
                    Button("Od nowa") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                }
            } else {
                VStack(spacing:3) {
                    HStack(spacing:4) {
                        Button { persist(); dismiss() } label: { Image(systemName:"chevron.left").frame(width:30,height:34) }.buttonStyle(.plain).accessibilityLabel("Wróć")
                        Text(game == .reversi ? "\(puzzle.board.filter{$0==1}.count):\(puzzle.board.filter{$0==2}.count)" : "Ruchy \(puzzle.moves)")
                        Spacer(minLength:0)
                        Button { reset() } label: { Image(systemName:"arrow.clockwise").frame(width:32,height:32) }.buttonStyle(.plain).accessibilityLabel("Nowa plansza")
                    }.font(.system(size:13,weight:.bold)).arcadeHUD(store.accent)
                    board
                    if game == .sudoku {
                        HStack(spacing:3) { ForEach(1..<5) { d in
                            Button { puzzle.digit = d } label: { Text(String(d)).font(.system(size:15,weight:.bold)).frame(maxWidth:.infinity,minHeight:40) }
                                .buttonStyle(.plain).background((puzzle.digit==d ? Color.cyan : Color.gray).opacity(0.25),in:RoundedRectangle(cornerRadius:7))
                        }}
                    } else if game == .mines {
                        Button(puzzle.flagMode ? "🚩 Oznaczanie" : "Odkrywaj") { puzzle.flagMode.toggle() }.font(.system(size:14,weight:.bold))
                    } else if game == .spider {
                        Button("Rozdaj (\(puzzle.stock.count))") { puzzle.deal(); if puzzle.ended { persist() } }.disabled(puzzle.stock.isEmpty)
                    } else if game == .crates { Text("Magazyn \(puzzle.stage)/3").font(.system(size:12,weight:.bold)) }
                    else if !puzzle.status.isEmpty { Text(puzzle.status).font(.system(size:12)).lineLimit(1) }
                }.frame(maxWidth:380,maxHeight:.infinity)
            }
        }.navigationTitle(started ? "" : game.name).arcadeGameplay(started && !puzzle.ended).arcadeScreen(ArcadePalette.bonus(game)).onDisappear { persist() }
    }
    private var board:some View {
        GeometryReader { geo in
            Canvas { ctx,size in BonusArt.puzzle(&ctx,size:size,e:puzzle,accent:store.accent) }
                .arcadeBoard(ArcadePalette.bonus(game)).contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0).onEnded { v in
                    guard let p = PlayfieldGeometry.position(v.location,in:geo.size) else { return }
                    let dx = v.translation.width,dy = v.translation.height
                    if (game == .crates || game == .maze) && max(abs(dx),abs(dy))>11 {
                        if abs(dx)>abs(dy) { puzzle.step(dx>0 ? 1 : -1,0) } else { puzzle.step(0,dy>0 ? 1 : -1) }
                    } else if game == .sort || game == .spider {
                        puzzle.tap(min(4,max(0,Int(p.x/20))))
                    } else {
                        let n = puzzle.size
                        let x = min(n-1,Int(p.x*CGFloat(n)/100))
                        let y = min(n-1,Int(p.y*CGFloat(n)/100))
                        puzzle.tap(y*n+x)
                    }
                    if puzzle.ended { persist() }
                })
        }.arcadePlayfield()
    }
}

/// Motion is opt-in. A small roll from neutral emits one fictional pulse; the sensor stops offscreen.
final class PulseMotion:ObservableObject {
    private let manager = CMMotionManager()
    @Published var available = true
    private var neutral:Double?
    private var armed = true
    func start(onPulse:@escaping ()->Void) {
        stop()
        guard manager.isDeviceMotionAvailable else { available = false; return }
        available = true; neutral = nil; armed = true
        manager.deviceMotionUpdateInterval = 0.1
        manager.startDeviceMotionUpdates(to:.main) { [weak self] motion,error in
            guard let self = self else { return }
            if error != nil { self.available = false; self.stop(); return }
            guard let roll = motion?.attitude.roll else { return }
            if self.neutral==nil { self.neutral = roll; return }
            let delta = abs(atan2(sin(roll-(self.neutral ?? roll)),cos(roll-(self.neutral ?? roll))))
            if self.armed && delta>0.38 { self.armed = false; onPulse() }
            if !self.armed && delta<0.16 { self.armed = true }
        }
    }
    func stop() { manager.stopDeviceMotionUpdates(); neutral = nil; armed = true }
    deinit { manager.stopDeviceMotionUpdates() }
}
struct BonusActionView:View {
    let game:BonusGame
    @ObservedObject var store:ArcadeStore
    @StateObject private var motion = PulseMotion()
    @State private var engine:BonusAction
    @State private var started = false
    @State private var saved = false
    @State private var paused = false
    @State private var gestures = false
    @State private var crown = 50.0
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every:0.1,on:.main,in:.common).autoconnect()
    init(game:BonusGame,store:ArcadeStore) { self.game=game;self.store=store;_engine=State(initialValue:BonusAction(game)) }
    private var motionActive:Bool { game == .pulse && gestures && started && !paused && !engine.ended && scenePhase == .active }
    private func syncMotion() {
        if motionActive { motion.start { if motionActive { fire() } } }
        else { motion.stop() }
    }
    private func fire() {
        let before = engine.energy
        engine.action()
        #if os(watchOS)
        if game == .pulse && engine.energy<before { WKInterfaceDevice.current().play(.click) }
        #endif
    }
    private func persist() { if started && !saved { store.recordBonus(game,score:engine.score,won:engine.won);saved=true } }
    private func reset() { persist(); engine=BonusAction(game);started=true;paused=false;saved=false;crown=50 }
    var body:some View {
        Group {
            if !started {
                ScrollView {
                    VStack(spacing:8) {
                        ArcadeHero(icon:game.icon,title:game.name,tint:ArcadePalette.bonus(game))
                        Text(game.hint).font(.system(size:13)).multilineTextAlignment(.center)
                        if game == .pulse {
                            Toggle("Delikatny gest",isOn:$gestures).font(.system(size:13))
                            Text("Przytrzymaj nadgarstek w neutralnym położeniu podczas startu. Nie musisz machać ręką.").font(.system(size:12)).foregroundStyle(.secondary)
                        }
                        Button("Graj") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                    }
                }
            } else if engine.ended {
                VStack(spacing:8) {
                    ArcadeResult(title:engine.won ? "Wygrana!" : "Koniec rundy",score:engine.score,won:engine.won,tint:store.accent,detail:"Rekord \(store.records["bonus."+game.rawValue] ?? 0)")
                    Button("Jeszcze raz") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                }
            } else if paused {
                VStack {
                    Text("Pauza").font(.headline)
                    if game == .pulse { Toggle("Delikatny gest",isOn:$gestures).font(.system(size:13)) }
                    Button("Wznów") { paused=false }
                    Button("Zakończ") { engine.finish(false);persist() }
                }
            } else {
                VStack(spacing:3) {
                    HStack(spacing:3) {
                        Text("\(engine.score) pkt")
                        Spacer(minLength:0)
                        Text(game == .billiards ? "\(engine.lives) prób" : "♥\(engine.lives)").foregroundStyle(.pink)
                        Button { paused=true } label: { Image(systemName:"pause.fill").frame(width:36,height:32) }.buttonStyle(.plain).accessibilityLabel("Pauza")
                    }.font(.system(size:13,weight:.bold)).arcadeHUD(store.accent)
                    field
                    if game == .pulse {
                        HStack(spacing:3) {
                            Button("Impuls") { fire() }.font(.system(size:13,weight:.bold)).disabled(engine.energy<15)
                            Button("Ładuj") { engine.charge() }.font(.system(size:13,weight:.bold))
                        }.fixedSize(horizontal:false,vertical:true)
                        Button(["Iskra","Fala","Pryzmat"][engine.mode]+" • \(engine.energy)%") { engine.mode=(engine.mode+1)%3 }
                            .buttonStyle(.plain).font(.system(size:12,weight:.bold)).foregroundStyle(.cyan)
                            .frame(minHeight:22)
                        if gestures && !motion.available { Text("Użyj dotyku").font(.system(size:12)) }
                    } else if game == .billiards {
                        HStack(spacing:4) {
                            Button("Moc \(Int(engine.power))") { engine.power = engine.power>=90 ? 30 : engine.power+20 }.font(.system(size:12))
                            Button("Uderz") { fire() }.disabled(engine.moving || engine.lives==0).font(.system(size:14,weight:.bold))
                        }.fixedSize(horizontal:false,vertical:true)
                    }
                }.frame(maxWidth:380,maxHeight:.infinity)
            }
        }.navigationTitle(started ? "" : game.name).arcadeGameplay(started && !paused && !engine.ended).arcadeScreen(ArcadePalette.bonus(game))
        .onReceive(timer) { _ in
            if started && !paused && !engine.ended && scenePhase == .active {
                var next=engine; for _ in 0..<2 where !next.ended { next.tick() }; engine=next
                if engine.ended { persist(); motion.stop() }
            }
        }
        .onChange(of:motionActive) { _ in syncMotion() }
        .onChange(of:scenePhase) { phase in if phase != .active && started && !engine.ended { paused=true; motion.stop() } }
        .onDisappear { motion.stop();persist() }
    }
    @ViewBuilder private var field:some View {
        #if os(watchOS)
        board.focusable().digitalCrownRotation($crown,from:5,through:95,by:1,sensitivity:game == .breakout ? .high : .medium,isContinuous:false,isHapticFeedbackEnabled:false)
            .onChange(of:crown) { v in
                if game == .billiards { engine.power=v }
                else if game == .pulse { engine.aim.x=v }
                else { engine.tap(ArcadePos(x:v,y:90)) }
            }
        #else
        board
        #endif
    }
    private var board:some View {
        GeometryReader { geo in
            Canvas { ctx,size in BonusArt.action(&ctx,size:size,e:engine,accent:store.accent) }
                .arcadeBoard(ArcadePalette.bonus(game)).contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0).onChanged { v in
                    guard game == .breakout, let p = PlayfieldGeometry.position(v.location,in:geo.size) else {return}
                    engine.tap(ArcadePos(x:Double(p.x),y:90))
                }.onEnded { v in
                    guard let p = PlayfieldGeometry.position(v.location,in:geo.size) else { return }
                    engine.tap(ArcadePos(x:Double(p.x),y:Double(p.y)))
                    if game == .breakout {crown=engine.paddleGoal}
                })
        }.arcadePlayfield()
    }
}
enum BonusArt {
    static func puzzle(_ ctx:inout GraphicsContext,size:CGSize,e:BonusPuzzle,accent:Color) {
        var c=ctx;c.scaleBy(x:size.width/100,y:size.height/100)
        let n=e.size,step=100/Double(n)
        let shades:[Color]=[.gray,.cyan,.orange,.pink,.green,.purple,.yellow,.blue,.mint]
        func center(_ p:Cell)->ArcadePos { ArcadePos(x:(Double(p.x)+0.5)*step,y:(Double(p.y)+0.5)*step) }
        func tile(_ p:Cell,_ color:Color) { let a=center(p);ActionArt.rect(&c,a.x-step/2+0.6,a.y-step/2+0.6,step-1.2,step-1.2,color,step*0.12) }
        ArcadeInk.backdrop(&c,ArcadePalette.bonus(e.game).opacity(0.25),Color(red:0.035,green:0.055,blue:0.09))
        if e.game == .sort {
            for i in e.tubes.indices {
                let x=Double(i)*20+10,selected=e.selected==i
                ArcadeInk.bevel(&c,x-8,20,16,67,selected ? .white.opacity(0.38) : .white.opacity(0.15),5)
                for (j,v) in e.tubes[i].enumerated() { ArcadeInk.bevel(&c,x-6,71-Double(j)*14,12,13,shades[v],2) }
                ActionArt.line(&c,[ArcadePos(x:x-8,y:20),ArcadePos(x:x+8,y:20)],.white.opacity(0.65),1.2)
            }
            return
        }
        if e.game == .spider {
            for i in e.columns.indices {
                let x=Double(i)*20+10,selected=e.selected==i
                ActionArt.rect(&c,x-9,3,18,93,.white.opacity(0.08),3)
                for (j,v) in e.columns[i].suffix(10).enumerated() {
                    let y=4+Double(j)*7
                    ArcadeInk.bevel(&c,x-8,y,16,17,selected ? .cyan.opacity(0.8) : .white,2)
                    ActionArt.label(&c,String(v),ArcadePos(x:x,y:y+4.5),.black,6)
                    ActionArt.label(&c,"♠",ArcadePos(x:x,y:y+11),.black,6)
                }
            }
            return
        }
        for y in 0..<n { for x in 0..<n {
            let p=Cell(x:x,y:y),i=e.index(p),a=center(p)
            let base=(x+y)%2==0 ? Color.white.opacity(0.08) : Color.white.opacity(0.13)
            tile(p,base)
            switch e.game {
            case .sudoku:
                if e.fixed.contains(i) { tile(p,.indigo.opacity(0.7)) }
                if e.board[i]>0 { ActionArt.label(&c,String(e.board[i]),a,e.fixed.contains(i) ? .white : accent,13) }
                if x==1 || y==1 { if x==1 { ActionArt.rect(&c,a.x+step/2-0.8,a.y-step/2,1.3,step,.white.opacity(0.4)) }; if y==1 { ActionArt.rect(&c,a.x-step/2,a.y+step/2-0.8,step,1.3,.white.opacity(0.4)) } }
            case .mines:
                if e.open.contains(i) {
                    tile(p,.white.opacity(0.03))
                    if e.board[i] != 0 { ActionArt.label(&c,e.board[i]<0 ? "✶" : String(e.board[i]),a,e.board[i]<0 ? .pink : .cyan,8) }
                } else {
                    ArcadeInk.bevel(&c,a.x-step/2+0.8,a.y-step/2+0.8,step-1.6,step-1.6,.indigo.opacity(0.62),2)
                    if e.flags.contains(i) { ActionArt.label(&c,"⚑",a,.yellow,9) }
                    else {ActionArt.ellipse(&c,a.x,a.y,0.75,0.75,.white.opacity(0.18))}
                }
            case .crates,.maze:
                if e.walls.contains(p) { ArcadeInk.bevel(&c,a.x-step/2+0.7,a.y-step/2+0.7,step-1.4,step-1.4,Color(red:0.28,green:0.37,blue:0.43),1.2) }
                if e.goals.contains(p) || (e.game == .maze && e.target==p) { ArcadeInk.rings(&c,a,step*0.21,.green);ActionArt.ellipse(&c,a.x,a.y,step*0.20,step*0.20,.green.opacity(0.9)) }
                if e.crates.contains(p) { ArcadeInk.bevel(&c,a.x-step/2+1.1,a.y-step/2+1.1,step-2.2,step-2.2,e.goals.contains(p) ? .green : .brown,1.8);ActionArt.line(&c,[a.moved(-3,-3),a.moved(3,3)],.white.opacity(0.5),1) }
                if e.player==p { ArcadeInk.orb(&c,a.x,a.y,step*0.34,accent);ActionArt.ellipse(&c,a.x,a.y,step*0.12,step*0.12,.white) }
            case .reversi:
                tile(p,Color(red:0.16,green:0.35,blue:0.27))
                let v=e.board[i]
                if v>0 { ActionArt.ellipse(&c,a.x,a.y+0.8,step*0.36,step*0.36,.black.opacity(0.5));ArcadeInk.orb(&c,a.x,a.y,step*0.36,v==1 ? .white : .black) }
                else if !e.flips(i,1).isEmpty { ActionArt.ellipse(&c,a.x,a.y,1.1,1.1,.yellow) }
            case .tiles:
                let v=e.board[i]
                if v>0 { ArcadeInk.bevel(&c,a.x-step/2+1,a.y-step/2+1,step-2,step-2,e.selected==i ? .white.opacity(0.8) : shades[v].opacity(e.freeTile(i) ? 0.85 : 0.32),2);ActionArt.label(&c,["","◆","●","★","■","✿","▲","✦","✚"][v],a,e.freeTile(i) ? .black : .white,11) }
            case .royal:
                if e.selected==i { tile(p,.yellow.opacity(0.7)) }
                else if let from=e.selected,e.royalMoves(from).contains(i) { ActionArt.ellipse(&c,a.x,a.y,1.6,1.6,.green) }
                let v=e.board[i]
                if v != 0 { ActionArt.ellipse(&c,a.x,a.y+1,step*0.35,step*0.30,.black.opacity(0.33));ActionArt.label(&c,["","●","▣","♞","♛"][abs(v)],a,v>0 ? .white : .pink,13) }
            default: break
            }
        }}
    }
    static func action(_ ctx:inout GraphicsContext,size:CGSize,e:BonusAction,accent:Color) {
        var c=ctx;c.scaleBy(x:size.width/100,y:size.height/100)
        ArcadeInk.backdrop(&c,Color(red:0.12,green:0.10,blue:0.27),Color(red:0.025,green:0.04,blue:0.10))
        switch e.game {
        case .pulse:
            let color:[Color]=[.cyan,.purple,.orange]
            for i in 0..<8 { let x=Double(i)*14;ActionArt.line(&c,[ArcadePos(x:x,y:0),ArcadePos(x:x,y:100)],.white.opacity(0.04));ActionArt.line(&c,[ArcadePos(x:0,y:x),ArcadePos(x:100,y:x)],.white.opacity(0.04)) }
            for a in e.actors {
                ArcadeInk.rings(&c,a.p,5.8,.purple);ArcadeInk.orb(&c,a.p.x,a.p.y,5.5,.pink)
                ActionArt.ellipse(&c,a.p.x,a.p.y,3,3,.white)
            }
            ActionArt.ellipse(&c,e.aim.x,e.aim.y,9,9,color[e.mode].opacity(0.25));ActionArt.ellipse(&c,e.aim.x,e.aim.y,2,2,color[e.mode])
            ActionArt.line(&c,[e.aim.moved(-9,0),e.aim.moved(-4,0)],.white,1)
            ActionArt.line(&c,[e.aim.moved(4,0),e.aim.moved(9,0)],.white,1)
            if e.pulse>0 {
                ActionArt.line(&c,[ArcadePos(x:50,y:96),e.aim],color[e.mode].opacity(0.65),5)
                ActionArt.line(&c,[ArcadePos(x:50,y:96),e.aim],.white,1.5)
                ActionArt.ellipse(&c,e.aim.x,e.aim.y,Double(8-e.pulse)*3,Double(8-e.pulse)*3,color[e.mode].opacity(0.2))
            }
            ActionArt.rect(&c,21,94,58,3,.white.opacity(0.15),1);ActionArt.rect(&c,21,94,58*Double(e.energy)/100,3,color[e.mode],1)
        case .breakout:
            let colors:[Color]=[.cyan,.pink,.orange,.green,.purple]
            for a in e.actors {
                ArcadeInk.bevel(&c,a.p.x-7,a.p.y-2.7,14,5.4,colors[a.kind%colors.count].opacity(a.hp>1 ? 1 : 0.8),1.4)
                ActionArt.rect(&c,a.p.x-6,a.p.y-2,12,0.7,.white.opacity(0.4),0.4)
            }
            ArcadeInk.orb(&c,e.ball.x,e.ball.y,2.4,.white)
            ArcadeInk.bevel(&c,e.paddle-14,86,28,4,accent,2)
        case .billiards:
            ArcadeInk.bevel(&c,0,0,100,100,Color(red:0.39,green:0.23,blue:0.12),4)
            ArcadeInk.gradient(&c,4,4,92,92,[Color(red:0.13,green:0.54,blue:0.35),Color(red:0.04,green:0.26,blue:0.19)],3)
            for x in [5.0,95] { for y in [5.0,95] { ActionArt.ellipse(&c,x,y,5,5,.black) } }
            let colors:[Color]=[.white,.red,.yellow,.blue,.pink,.orange,.purple]
            for a in e.actors { ActionArt.ellipse(&c,a.p.x,a.p.y+1,3.4,3.4,.black.opacity(0.35));ArcadeInk.orb(&c,a.p.x,a.p.y,3,colors[a.kind%7]) }
            if !e.moving,let cue=e.actors.first(where:{$0.kind==0}) { ActionArt.line(&c,[cue.p,e.aim],.white.opacity(0.6),0.9) }
        default: break
        }
    }
}
