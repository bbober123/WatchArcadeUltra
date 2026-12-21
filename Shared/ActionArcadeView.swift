import SwiftUI
import Combine

struct ActionArcadeView: View {
    let game:Game
    @ObservedObject var store:ArcadeStore
    @State private var engine:ActionArcade
    @State private var started = false
    @State private var paused = false
    @State private var saved = false
    @State private var crown = 50.0
    @State private var waitingForInput = false
    @State private var touched = false
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every:0.05,on:.main,in:.common).autoconnect()
    init(game:Game,store:ArcadeStore) { self.game = game; self.store = store; _engine = State(initialValue:ActionArcade(game)) }
    private func save() { if started && !saved { store.record(game,score:engine.score,won:engine.won); saved = true } }
    private func reset() { engine = ActionArcade(game); started = true; paused = false; saved = false; crown = 50; waitingForInput = waitsForFirstMove; touched = false }
    private var waitsForFirstMove: Bool {
        [.drift,.survival,.laser,.wing,.defense,.orbit,.runner,.ninja,.pong,.plane,.moto,.alien].contains(game)
    }
    private var continuousTouch: Bool {
        [.drift,.survival,.orbit,.alien,.pong,.runner,.plane].contains(game)
    }
    private var immediateTouch: Bool { [.wing,.laser,.moto,.ninja,.hoop].contains(game) }
    private func move(_ location:CGPoint, size:CGSize) {
        guard let p = PlayfieldGeometry.position(location,in:size) else { return }
        waitingForInput = false
        engine.input(ArcadePos(x:Double(p.x),y:Double(p.y)))
        if engine.finished { save() }
    }
    var body: some View {
        Group {
            if !started {
                ScrollView {
                    VStack(spacing:6) {
                        Canvas { ctx,size in ActionArt.draw(&ctx,size:size,e:engine,accent:store.accent) }
                            .frame(height:75).arcadeBoard(ArcadePalette.game(game))
                        Text(game.name).font(.system(size:17,weight:.black,design:.rounded))
                        Text(instructions).font(.system(size:14)).multilineTextAlignment(.center)
                        Text("Rekord: \(store.records[game.rawValue] ?? 0)").font(.system(size:12)).foregroundStyle(.secondary)
                        Button("Graj") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                    }
                }
            } else if engine.finished {
                VStack(spacing:7) {
                    ArcadeResult(title:engine.won ? "Wygrana!" : "Koniec rundy",score:engine.score,won:engine.won,tint:store.accent,detail:"Rekord \(store.records[game.rawValue] ?? 0)")
                    Button("Jeszcze raz") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                }
            } else if paused {
                VStack {
                    Text("Pauza").font(.headline)
                    Button("Wznów") { paused = false }
                    Button("Zakończ") { engine.end(); save() }
                }
            } else {
                VStack(spacing:3) {
                    HStack(spacing:3) {
                        Text(game == .pong ? "\(engine.score):\(engine.opponent)" : "\(engine.score) pkt").foregroundStyle(store.accent)
                        Spacer(minLength:0)
                        if engine.timed { Text("\(engine.timeLeft)s") }
                        if game != .pong && game != .wing { Text("♥\(max(0,engine.hp))").foregroundStyle(.pink) }
                        Button { paused = true } label: { Image(systemName:"pause.fill").font(.system(size:16,weight:.bold)).frame(width:44,height:36) }.buttonStyle(.plain).accessibilityLabel("Pauza")
                    }.font(.system(size:13,weight:.bold,design:.rounded)).arcadeHUD(store.accent)
                    arena
                    if let action = engine.actionTitle {
                        HStack(spacing:4) {
                            if game != .drift {
                                Text(engine.status).font(.system(size:13,weight:.semibold))
                                    .lineLimit(2).minimumScaleFactor(0.85).frame(maxWidth:.infinity,alignment:.leading)
                            }
                            Button { waitingForInput = false; engine.action(); if engine.finished { save() } } label: {
                                Text(game == .drift ? "Nitro \(engine.energy)%" : action)
                                    .font(.system(size:14,weight:.bold)).lineLimit(1).minimumScaleFactor(0.8)
                                    .frame(maxWidth:game == .drift ? .infinity : nil,minHeight:40)
                                    .padding(.horizontal,6).contentShape(Rectangle())
                            }.buttonStyle(.plain).foregroundStyle(store.accent).background(store.accent.opacity(0.20),in:RoundedRectangle(cornerRadius:7))
                        }.fixedSize(horizontal:false,vertical:true)
                    }
                }.frame(maxWidth:380,maxHeight:.infinity)
            }
        }.navigationTitle(started ? "" : game.name).arcadeGameplay(started && !paused && !engine.finished).arcadeScreen(ArcadePalette.game(game))
        .onReceive(timer) { _ in
            if started && !paused && !waitingForInput && !engine.finished && scenePhase == .active { engine.tick(); if engine.finished { save() } }
        }
        .onChange(of:scenePhase) { phase in if phase != .active && started && !engine.finished { paused = true } }
        .onDisappear { save() }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
    private var instructions:String {
        switch game {
        case .drift: return "Przesuwaj palcem lub koroną, omijaj auta i zbieraj bonusy. Nitro przyspiesza."
        case .football: return "Wybierz miejsce bramki i strzel. Masz 5 prób, bramkarz się porusza."
        case .survival: return "Dotknij miejsca, by iść. Strzał w najbliższego przeciwnika, zbieraj zapasy. Przetrwaj fale."
        case .laser: return "Dotknij ekranu, by skakać nad przeszkodami. Zbieraj kryształy."
        case .wing: return "Dotykaj, aby machać skrzydłami. Przeleć przez przesuwające się bramy."
        case .defense: return "Dotykaj nadciągających przeciwników. Impuls usuwa falę, gdy masz energię."
        case .orbit,.alien: return "Dotyk lub korona przesuwa statek. Automatyczny ostrzał i dodatkowy strzał."
        case .hoop: return "Naciśnij rzut, kiedy wskaźnik jest w zielonej strefie. Traf 3 z 5 prób."
        case .runner: return "Dotyk lub korona zmienia tor. Skacz nad barierkami i omijaj pociągi."
        case .fish: return "Wybierz miejsce zarzucenia. Gdy ryba bierze, szybko naciskaj Zwijaj."
        case .ninja: return "Dotykaj obu ścian, przeskakuj nad kolcami."
        case .pong: return "Steruj dolną paletką i ograj przeciwnika. Zdobądź 5 punktów."
        case .plane: return "Dotknij miejsca, aby sterować samolotem. Unikaj burz i zbieraj pierścienie."
        case .moto: return "Dotykaj ekranu, by skakać nad przeszkodami. Przejedź 500 metrów."
        default: return game.hint
        }
    }
    @ViewBuilder private var arena:some View {
        #if os(watchOS)
        if engine.usesCrown {
            board.focusable().digitalCrownRotation($crown,from:6,through:94,by:2,sensitivity:.medium,isContinuous:false,isHapticFeedbackEnabled:false)
                .onChange(of:crown) { v in if !paused { waitingForInput = false; engine.steer(v) } }
        } else { board }
        #else
        board
        #endif
    }
    private var board:some View {
        GeometryReader { geo in
            Canvas { ctx,size in ActionArt.draw(&ctx,size:size,e:engine,accent:store.accent) }
                .arcadeBoard(ArcadePalette.game(game))
                .overlay {
                    if waitingForInput { ArcadeStartHint(title:engine.usesCrown ? "Dotknij lub obróć koronę" : "Dotknij, aby zacząć") }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0)
                    .onChanged { v in
                        if continuousTouch || (immediateTouch && !touched) {
                            touched = true; move(v.location,size:geo.size)
                        }
                    }
                    .onEnded { v in
                        if continuousTouch || !touched { move(v.location,size:geo.size) }
                        touched = false
                    })
        }.arcadePlayfield()
    }
}

enum ActionArt {
    static func rect(_ c:inout GraphicsContext,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ color:Color,_ r:Double=0) {
        let q = CGRect(x:x,y:y,width:w,height:h)
        c.fill(r>0 ? Path(roundedRect:q,cornerRadius:r) : Path(q),with:.color(color))
    }
    static func ellipse(_ c:inout GraphicsContext,_ x:Double,_ y:Double,_ rx:Double,_ ry:Double,_ color:Color) {
        c.fill(Path(ellipseIn:CGRect(x:x-rx,y:y-ry,width:rx*2,height:ry*2)),with:.color(color))
    }
    static func line(_ c:inout GraphicsContext,_ points:[ArcadePos],_ color:Color,_ width:Double=1) {
        let p = Path { p in if let first = points.first { p.move(to:CGPoint(x:first.x,y:first.y)); for v in points.dropFirst() { p.addLine(to:CGPoint(x:v.x,y:v.y)) } } }
        c.stroke(p,with:.color(color),style:StrokeStyle(lineWidth:width,lineCap:.round,lineJoin:.round))
    }
    static func polygon(_ c:inout GraphicsContext,_ points:[ArcadePos],_ color:Color) {
        let p = Path { p in if let first = points.first { p.move(to:CGPoint(x:first.x,y:first.y)); for v in points.dropFirst() { p.addLine(to:CGPoint(x:v.x,y:v.y)) }; p.closeSubpath() } }
        c.fill(p,with:.color(color))
    }
    static func label(_ c:inout GraphicsContext,_ text:String,_ p:ArcadePos,_ color:Color,_ size:Double=6) {
        c.draw(Text(text).font(.system(size:size,weight:.heavy,design:.rounded)).foregroundColor(color),at:CGPoint(x:p.x,y:p.y))
    }
    static func car(_ c:inout GraphicsContext,_ p:ArcadePos,_ color:Color,_ lean:Double=0) {
        var g = c
        g.translateBy(x:p.x,y:p.y); g.rotate(by:.radians(lean))
        rect(&g,-5,-9,10,19,.black.opacity(0.5),3)
        for x in [-5.0,3.8] { rect(&g,x,-6,2,4,.black,0.5); rect(&g,x,4,2,4,.black,0.5) }
        ArcadeInk.bevel(&g,-4,-9,8,17,color,2)
        rect(&g,-3,-5,6,6,Color(red:0.08,green:0.17,blue:0.25),1)
        rect(&g,-2.5,-4.8,4.9,1.1,.cyan.opacity(0.52),0.4)
        rect(&g,-3,2,6,2.4,.black.opacity(0.42),0.8)
        rect(&g,-3.7,-1,0.6,6,.white.opacity(0.5),0.3)
        rect(&g,3,-1,0.6,6,.black.opacity(0.28),0.3)
        rect(&g,-3,-8,2,1.5,.yellow);rect(&g,1,-8,2,1.5,.yellow)
        rect(&g,-3,6,2,1.5,.red);rect(&g,1,6,2,1.5,.red)
    }
    static func ship(_ c:inout GraphicsContext,_ p:ArcadePos,_ color:Color,_ plane:Bool=false) {
        var g = c; g.translateBy(x:p.x,y:p.y)
        ellipse(&g,0,3,7,5,.black.opacity(0.25))
        polygon(&g,[ArcadePos(x:0,y:-9),ArcadePos(x:plane ? 9 : 6,y:6),ArcadePos(x:3,y:4),ArcadePos(x:0,y:8),ArcadePos(x:-3,y:4),ArcadePos(x:plane ? -9 : -6,y:6)],color)
        polygon(&g,[ArcadePos(x:0,y:-9),ArcadePos(x:0,y:6),ArcadePos(x:plane ? -9 : -6,y:6)],.white.opacity(0.22))
        polygon(&g,[ArcadePos(x:0,y:-9),ArcadePos(x:0,y:6),ArcadePos(x:plane ? 9 : 6,y:6)],.black.opacity(0.22))
        ellipse(&g,0,-1,2.1,3.5,Color(red:0.10,green:0.20,blue:0.31))
        ellipse(&g,-0.6,-2,0.8,1.5,.cyan.opacity(0.75))
        if !plane {
            polygon(&g,[ArcadePos(x:-2,y:6),ArcadePos(x:0,y:12),ArcadePos(x:2,y:6)],.orange)
            polygon(&g,[ArcadePos(x:-1,y:6),ArcadePos(x:0,y:10),ArcadePos(x:1,y:6)],.yellow)
        }
    }
    static func person(_ c:inout GraphicsContext,_ p:ArcadePos,_ color:Color,_ animation:Double=0) {
        let stride = sin(animation)*1.5
        ellipse(&c,p.x,p.y+5,4,1.5,.black.opacity(0.3))
        line(&c,[p.moved(-1,1),p.moved(-2-stride,5)],.black,2)
        line(&c,[p.moved(1,1),p.moved(2+stride,5)],.black,2)
        ArcadeInk.bevel(&c,p.x-3,p.y-4,6,6,color,1.5)
        rect(&c,p.x-2.8,p.y+0.4,5.6,0.9,.black.opacity(0.45),0.3)
        ellipse(&c,p.x,p.y-5,2.7,2.7,Color(red:0.90,green:0.69,blue:0.49))
        rect(&c,p.x-2.2,p.y-7.3,4.4,1.4,.black.opacity(0.75),0.7)
        line(&c,[p.moved(-3,-2),p.moved(-4,1)],color,1.5)
        line(&c,[p.moved(3,-2),p.moved(4,1)],color,1.5)
    }
    static func gem(_ c:inout GraphicsContext,_ p:ArcadePos,_ color:Color) {
        polygon(&c,[p.moved(0,-4),p.moved(3,0),p.moved(0,4),p.moved(-3,0)],color)
        polygon(&c,[p.moved(0,-4),p.moved(3,0),p.moved(0,0)],.white.opacity(0.38))
        polygon(&c,[p.moved(0,0),p.moved(3,0),p.moved(0,4)],.black.opacity(0.30))
        line(&c,[p.moved(0,-3),p.moved(-2,0),p],.white.opacity(0.8),0.7)
    }
    static func draw(_ ctx:inout GraphicsContext,size:CGSize,e:ActionArcade,accent:Color) {
        var c = ctx; c.scaleBy(x:size.width/100,y:size.height/100)
        let game = e.game
        switch game {
        case .drift:
            ArcadeInk.backdrop(&c,Color(red:0.10,green:0.24,blue:0.22),Color(red:0.04,green:0.12,blue:0.13))
            ArcadeInk.gradient(&c,9,0,82,100,[Color(red:0.24,green:0.27,blue:0.35),Color(red:0.10,green:0.13,blue:0.18)])
            rect(&c,9,0,2,100,.white.opacity(0.7));rect(&c,89,0,2,100,.white.opacity(0.7))
            let off = e.distance.truncatingRemainder(dividingBy:20)
            for x in [31.0,50,69] { for j in -1...5 { rect(&c,x,Double(j)*20+off,0.9,10,.white.opacity(0.48)) } }
            for j in -1...5 {
                rect(&c,4,Double(j)*20+off,3,10,.red,1);rect(&c,93,Double(j)*20+off,3,10,.red,1)
            }
            for j in -1...5 {
                let y=Double(j)*20+off
                ellipse(&c,3,y,2,4,.green.opacity(0.35));ellipse(&c,97,y,2,4,.green.opacity(0.35))
            }
            for a in e.actors { if a.kind==2 { gem(&c,a.p,.yellow) } else { car(&c,a.p,.orange) } }
            car(&c,e.player,accent,e.drift*0.08)
        case .football:
            ArcadeInk.backdrop(&c,Color(red:0.12,green:0.55,blue:0.30),Color(red:0.04,green:0.25,blue:0.15))
            for i in 0..<6 { if i%2==0 { rect(&c,Double(i)*17,0,17,100,.white.opacity(0.04)) } }
            c.stroke(Path(ellipseIn:CGRect(x:35,y:36,width:30,height:23)),with:.color(.white.opacity(0.30)),lineWidth:0.8)
            rect(&c,0,64,100,0.7,.white.opacity(0.25))
            let net = Color.white.opacity(0.68)
            rect(&c,13,3,74,15,.black.opacity(0.16),2)
            for x in stride(from:14.0,through:86,by:6) { line(&c,[ArcadePos(x:x,y:4),ArcadePos(x:x,y:17)],net,0.5) }
            for y in [4.0,8,12,17] { line(&c,[ArcadePos(x:13,y:y),ArcadePos(x:87,y:y)],net,0.5) }
            line(&c,[ArcadePos(x:13,y:19),ArcadePos(x:13,y:3),ArcadePos(x:87,y:3),ArcadePos(x:87,y:19)],.white,1.5)
            line(&c,[ArcadePos(x:8,y:25),ArcadePos(x:8,y:43),ArcadePos(x:92,y:43),ArcadePos(x:92,y:25)],.white.opacity(0.7))
            person(&c,ArcadePos(x:e.enemyPaddle,y:19),.orange,Double(e.ticks)*0.4)
            if e.phase==0 { line(&c,[e.ball,ArcadePos(x:e.target,y:14)],.yellow.opacity(0.55),0.8); ellipse(&c,e.target,14,2.8,2.8,.yellow) }
            ArcadeInk.orb(&c,e.ball.x,e.ball.y,3.4,.white);polygon(&c,[e.ball.moved(-1.1,-0.8),e.ball.moved(0,-1.7),e.ball.moved(1.3,-0.5),e.ball.moved(0.7,1),e.ball.moved(-0.9,1)],.black.opacity(0.8))
        case .survival,.defense:
            ArcadeInk.backdrop(&c,Color(red:0.16,green:0.28,blue:0.25),Color(red:0.055,green:0.10,blue:0.13))
            for i in 0..<12 { let x = Double((i*37)%95); let y = Double((i*59)%98); rect(&c,x,y,5,1.5,.black.opacity(0.2),1) }
            for i in 0..<7 {
                let x=Double((i*37+5)%100),y=Double((i*29+11)%83)
                rect(&c,x,y,3,2,.gray.opacity(0.22),0.5)
            }
            if game == .defense {
                rect(&c,0,89,100,11,Color(red:0.30,green:0.31,blue:0.28))
                for i in 0..<10 { rect(&c,Double(i)*10+0.5,87,9,5,.gray,1.5) }
                rect(&c,5,95,90*Double(max(0,e.hp))/5,2,.green,1)
            }
            for a in e.actors {
                if a.kind==2 { ArcadeInk.bevel(&c,a.p.x-4,a.p.y-4,8,8,.green,2); label(&c,"+",a.p,.white,6) }
                else { person(&c,a.p,a.kind==3 ? .purple : .green,Double(e.ticks)*0.45); if a.hp>1 { rect(&c,a.p.x-4,a.p.y-10,Double(a.hp)*2.6,1,.red) } }
            }
            if game == .survival { person(&c,e.player,accent,Double(e.ticks)*0.4) }
        case .laser,.moto:
            ArcadeInk.backdrop(&c,game == .laser ? Color(red:0.18,green:0.07,blue:0.32) : Color(red:0.27,green:0.48,blue:0.67),game == .laser ? Color(red:0.04,green:0.02,blue:0.11) : Color(red:0.80,green:0.47,blue:0.27))
            if game == .laser {ArcadeInk.stars(&c,18,0);ellipse(&c,77,21,13,13,.pink.opacity(0.12))}
            else {ellipse(&c,77,18,9,9,.yellow.opacity(0.84))}
            for i in 0..<3 { let y = 55+Double(i)*8; polygon(&c,[ArcadePos(x:0,y:y),ArcadePos(x:24,y:y-18),ArcadePos(x:49,y:y-5),ArcadePos(x:80,y:y-20),ArcadePos(x:100,y:y),ArcadePos(x:100,y:84),ArcadePos(x:0,y:84)],game == .laser ? .purple.opacity(0.15) : .green.opacity(0.22)) }
            rect(&c,0,87,100,13,game == .laser ? .indigo : .brown)
            rect(&c,0,86,100,2,accent)
            let off = e.distance.truncatingRemainder(dividingBy:14)
            for i in -1...7 { line(&c,[ArcadePos(x:Double(i)*14-off,y:88),ArcadePos(x:Double(i)*14-off-6,y:100)],.white.opacity(0.12)) }
            for a in e.actors {
                if a.kind==2 { gem(&c,a.p,.yellow) }
                else { polygon(&c,[a.p.moved(-a.radius,7),a.p.moved(0,-a.radius),a.p.moved(a.radius,7)],game == .laser ? .pink : .brown) }
            }
            if game == .moto {
                ellipse(&c,e.player.x-5,e.player.y+4,3,3,.black);ellipse(&c,e.player.x+5,e.player.y+4,3,3,.black)
                line(&c,[e.player.moved(-5,4),e.player.moved(0,-2),e.player.moved(5,4),e.player.moved(-5,4)],accent,2)
                person(&c,e.player.moved(0,-5),.orange)
            } else { ArcadeInk.bevel(&c,e.player.x-4,e.player.y-4,8,8,accent,1.3);rect(&c,e.player.x-2,e.player.y-2,4,4,.white.opacity(0.55),1) }
        case .wing:
            ArcadeInk.backdrop(&c,Color(red:0.09,green:0.40,blue:0.70),Color(red:0.48,green:0.76,blue:0.69))
            ellipse(&c,77,17,11,11,.yellow.opacity(0.7))
            for i in 0..<5 { let x=Double(i)*24;ellipse(&c,x,98,22,17,.teal.opacity(0.5)) }
            for i in 0..<5 { let x = (Double(i)*29-Double(e.ticks)*0.25).truncatingRemainder(dividingBy:120); ellipse(&c,x,16+Double(i%3)*15,10,3,.white.opacity(0.5)) }
            for (x,gap) in [(e.gateX,e.gateGap),(e.gateSecondX,e.gateSecondGap)] {
                ArcadeInk.bevel(&c,x-6,0,12,max(0,gap-14),Color(red:0.15,green:0.52,blue:0.47),2)
                ArcadeInk.bevel(&c,x-6,gap+14,12,max(0,86-gap),Color(red:0.15,green:0.52,blue:0.47),2)
                rect(&c,x-8,gap-17,16,3,.green,1);rect(&c,x-8,gap+14,16,3,.green,1)
            }
            ellipse(&c,e.player.x,e.player.y+0.7,5.4,3.7,.black.opacity(0.18));ellipse(&c,e.player.x,e.player.y,5,3.5,.yellow);ellipse(&c,e.player.x-2,e.player.y+sin(Double(e.ticks)*0.8)*2,3.4,2,.orange)
            ellipse(&c,e.player.x+3,e.player.y-1,1.1,1.1,.black)
            polygon(&c,[e.player.moved(5,0),e.player.moved(8,1),e.player.moved(5,2)],.orange)
        case .orbit,.alien:
            ArcadeInk.backdrop(&c,game == .orbit ? Color(red:0.06,green:0.11,blue:0.29) : Color(red:0.21,green:0.07,blue:0.29),Color(red:0.02,green:0.03,blue:0.09))
            ellipse(&c,game == .orbit ? 83 : 15,21,16,16,.purple.opacity(0.12))
            ellipse(&c,game == .orbit ? 83 : 15,21,12,12,.indigo.opacity(0.20))
            for i in 0..<30 { let x = Double((i*41)%100); let y = (Double((i*23)%100)+Double(e.ticks)*0.22).truncatingRemainder(dividingBy:100); ellipse(&c,x,y,i%4==0 ? 0.8 : 0.35,i%4==0 ? 0.8 : 0.35,.white.opacity(0.65)) }
            for a in e.actors {
                if a.kind==3 { ellipse(&c,a.p.x,a.p.y,12,6,.purple);rect(&c,a.p.x-12,a.p.y-2,24,4,.pink,2);rect(&c,a.p.x-10,a.p.y-9,Double(a.hp)*2,1.5,.red) }
                else { ellipse(&c,a.p.x,a.p.y+1,5.5,3.2,.black.opacity(0.3));ellipse(&c,a.p.x,a.p.y,5,3.5,.pink);ellipse(&c,a.p.x,a.p.y-1.5,2.6,2.3,.purple);rect(&c,a.p.x-4,a.p.y+1,8,1,.yellow);ellipse(&c,a.p.x-1,a.p.y-2,0.7,0.5,.white) }
            }
            ship(&c,e.player,accent)
        case .hoop:
            ArcadeInk.backdrop(&c,Color(red:0.09,green:0.16,blue:0.26),Color(red:0.45,green:0.26,blue:0.14))
            for i in 0..<12 {rect(&c,Double(i)*9,53,6,3,.white.opacity(i%3==0 ? 0.30 : 0.10),1)}
            rect(&c,0,58,100,2,.white.opacity(0.18))
            ArcadeInk.gradient(&c,0,66,100,34,[Color(red:0.73,green:0.46,blue:0.23),Color(red:0.40,green:0.23,blue:0.12)])
            for j in 0..<9 { rect(&c,Double(j)*12,66,0.6,34,.white.opacity(0.16)) }
            rect(&c,0,68,100,0.7,.white.opacity(0.45))
            rect(&c,79,22,18,18,.white.opacity(0.85),1);rect(&c,82,28,10,8,.orange,0.4)
            line(&c,[ArcadePos(x:65,y:40),ArcadePos(x:89,y:40)],.orange,2)
            for j in 0..<5 { line(&c,[ArcadePos(x:65+Double(j)*6,y:41),ArcadePos(x:71+Double(j)*3,y:49)],.white.opacity(0.65),0.6) }
            person(&c,ArcadePos(x:18,y:87),accent)
            ArcadeInk.orb(&c,e.ball.x,e.ball.y,3.6,.orange);line(&c,[e.ball.moved(-3,0),e.ball.moved(3,0)],.black,0.5)
            if e.phase==0 { rect(&c,12,8,76,6,.white.opacity(0.12),2);rect(&c,43,8,14,6,.green,2);rect(&c,12+e.meter*76,6,2,10,.white,1) }
        case .runner:
            ArcadeInk.backdrop(&c,Color(red:0.13,green:0.20,blue:0.30),Color(red:0.06,green:0.08,blue:0.13))
            rect(&c,0,0,11,100,.black.opacity(0.35));rect(&c,89,0,11,100,.black.opacity(0.35))
            let off = e.distance.truncatingRemainder(dividingBy:12)
            for x in [24.0,50,76] {
                for j in -1...9 { rect(&c,x-10,Double(j)*12+off,20,1.8,.brown.opacity(0.8)) }
                rect(&c,x-8,0,1.4,100,.gray);rect(&c,x+8,0,1.4,100,.gray)
            }
            for a in e.actors {
                if a.kind==2 { ArcadeInk.orb(&c,a.p.x,a.p.y,3,.yellow);ellipse(&c,a.p.x,a.p.y,1.8,1.8,.orange) }
                else if a.kind==3 { rect(&c,a.p.x-8,a.p.y-3,16,6,.orange,1);rect(&c,a.p.x-6,a.p.y-1,12,2,.white) }
                else { ArcadeInk.bevel(&c,a.p.x-8,a.p.y-13,16,25,.red,3);rect(&c,a.p.x-6,a.p.y+2,12,6,.black.opacity(0.7),1);rect(&c,a.p.x-6,a.p.y+9,3,1.5,.yellow);rect(&c,a.p.x+3,a.p.y+9,3,1.5,.yellow) }
            }
            person(&c,e.player,accent,Double(e.ticks)*0.7)
        case .fish:
            ArcadeInk.backdrop(&c,Color(red:0.10,green:0.48,blue:0.62),Color(red:0.02,green:0.13,blue:0.26))
            for i in 0..<4 {let x=Double(i)*30+4;polygon(&c,[ArcadePos(x:x,y:18),ArcadePos(x:x+5,y:18),ArcadePos(x:x+25,y:91),ArcadePos(x:x+13,y:91)],.white.opacity(0.045))}
            for i in 0..<7 {let x=Double(i)*16;line(&c,[ArcadePos(x:x,y:100),ArcadePos(x:x+3,y:91),ArcadePos(x:x+1,y:83)],.green.opacity(0.3),1.6)}
            rect(&c,0,0,100,18,Color(red:0.32,green:0.70,blue:0.76))
            for i in 0..<12 { let x = Double((i*17)%100); let y = 22+(Double(i*19)+Double(e.ticks)*0.25).truncatingRemainder(dividingBy:78); ellipse(&c,x,y,1,0.6,.white.opacity(0.22)) }
            rect(&c,e.player.x-8,8,16,5,.brown,2);person(&c,e.player.moved(0,-3),.orange)
            for a in e.actors {
                let color = a.kind==3 ? Color.yellow : Color.cyan
                ellipse(&c,a.p.x,a.p.y,a.radius,2.7,color)
                let dx = a.vx>0 ? -1.0 : 1.0
                polygon(&c,[a.p.moved(dx*a.radius,0),a.p.moved(dx*(a.radius+4),-3),a.p.moved(dx*(a.radius+4),3)],color)
                ellipse(&c,a.p.x-dx*a.radius*0.5,a.p.y-0.5,0.65,0.65,.black)
                line(&c,[a.p.moved(0,-1),a.p.moved(dx*a.radius*0.5,-1)],.white.opacity(0.38),0.6)
            }
            if e.phase==1 { line(&c,[ArcadePos(x:e.player.x,y:14),ArcadePos(x:e.player.x,y:e.meter)],.white);ellipse(&c,e.player.x,e.meter,1.5,2,.yellow) }
        case .ninja:
            ArcadeInk.backdrop(&c,Color(red:0.20,green:0.14,blue:0.34),Color(red:0.035,green:0.06,blue:0.12))
            ellipse(&c,60,15,12,12,.yellow.opacity(0.55))
            for i in 0..<6 {let x=Double(i)*17;rect(&c,x,70-Double(i%3)*9,13,30+Double(i%3)*9,.black.opacity(0.30),1)}
            rect(&c,0,0,9,100,.gray.opacity(0.6));rect(&c,91,0,9,100,.gray.opacity(0.6))
            for i in -1...8 { let y = Double(i)*14+(Double(e.ticks)*0.7).truncatingRemainder(dividingBy:14); rect(&c,0,y,8,1,.black.opacity(0.55)); rect(&c,92,y,8,1,.black.opacity(0.55)) }
            for a in e.actors { let dx = a.p.x<50 ? 1.0 : -1.0; polygon(&c,[a.p.moved(-dx*3,-6),a.p.moved(dx*7,0),a.p.moved(-dx*3,6)],.pink) }
            person(&c,e.player,accent,Double(e.ticks)*0.4)
        case .pong:
            ArcadeInk.backdrop(&c,Color(red:0.12,green:0.36,blue:0.43),Color(red:0.035,green:0.13,blue:0.22))
            c.stroke(Path(roundedRect:CGRect(x:2,y:2,width:96,height:96),cornerRadius:4),with:.color(.white.opacity(0.28)),lineWidth:0.8)
            for i in 0..<8 { rect(&c,Double(i)*13,49.5,7,1,.white.opacity(0.5)) }
            ArcadeInk.bevel(&c,e.enemyPaddle-13,11,26,4,.orange,2);ArcadeInk.bevel(&c,e.player.x-15,86,30,4,accent,2)
            ArcadeInk.orb(&c,e.ball.x,e.ball.y,2.7,.white)
        case .plane:
            ArcadeInk.backdrop(&c,Color(red:0.16,green:0.42,blue:0.70),Color(red:0.34,green:0.72,blue:0.84))
            for i in 0..<5 {let x=Double(i)*24;ellipse(&c,x,95,20,6,.white.opacity(0.15))}
            for i in 0..<7 { let y = (Double(i*17)+Double(e.ticks)*0.7).truncatingRemainder(dividingBy:100); ellipse(&c,Double((i*37)%100),y,10,4,.white.opacity(0.2)) }
            for a in e.actors {
                if a.kind==2 { ellipse(&c,a.p.x,a.p.y,5,5,.yellow);ellipse(&c,a.p.x,a.p.y,2.7,2.7,.blue) }
                else { ellipse(&c,a.p.x,a.p.y,a.radius,a.radius*0.6,Color(red:0.25,green:0.30,blue:0.39));ellipse(&c,a.p.x-3,a.p.y-2,a.radius*0.55,a.radius*0.45,.gray);polygon(&c,[a.p.moved(-1,1),a.p.moved(3,1),a.p.moved(0,7),a.p.moved(0,3),a.p.moved(-3,3)],.yellow) }
            }
            ship(&c,e.player,accent,true)
        default: rect(&c,0,0,100,100,.black)
        }
        ArcadeInk.vignette(&c)
        for shot in e.shots { ellipse(&c,shot.p.x,shot.p.y,1.1,2,shot.kind==9 ? .pink : .yellow) }
        for p in e.particles { ellipse(&c,p.p.x,p.p.y,0.8,0.8,(p.kind==4 ? Color.orange : Color.yellow).opacity(Double(p.life)/12)) }
        if e.safe>0 && e.safe%6<3 {
            c.stroke(Path(roundedRect:CGRect(x:1,y:1,width:98,height:98),cornerRadius:5),with:.color(.pink.opacity(0.7)),lineWidth:1.4)
        }
    }
}
