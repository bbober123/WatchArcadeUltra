import SwiftUI
import Combine
#if os(watchOS)
import WatchKit
#elseif os(iOS)
import UIKit
#endif

struct CrownArchive:View {
    @ObservedObject var store:ArcadeStore
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:6) {
                ForEach(CrownGame.allCases) { g in
                    NavigationLink {CrownGameView(game:g,store:store)} label:{
                        ArcadeRow(icon:g.icon,title:g.name,subtitle:"Rekord \(store.records["crown."+g.rawValue] ?? 0)",tint:ArcadePalette.crown(g))
                    }.buttonStyle(.plain)
                }
                NavigationLink {BonusActionView(game:.breakout,store:store)} label:{
                    ArcadeRow(icon:BonusGame.breakout.icon,title:"Neon Breakout",subtitle:"Rekord \(store.records["bonus.breakout"] ?? 0)",tint:.purple)
                }.buttonStyle(.plain)
            }.padding(.horizontal,4)
        }.navigationTitle("Gry na zegarek").arcadeScreen(.orange)
    }
}
struct CrownGameView:View {
    let game:CrownGame
    @ObservedObject var store:ArcadeStore
    @State private var vault=VaultEngine()
    @State private var lander=LandingEngine()
    @State private var tower=TowerEngine()
    @State private var echo=EchoEngine()
    @State private var started=false
    @State private var paused=false
    @State private var saved=false
    @State private var crown=0.0
    @State private var visualHint=false
    @Environment(\.scenePhase) private var phase
    private let timer=Timer.publish(every:0.05,on:.main,in:.common).autoconnect()
    private static let palette:[Color]=[.cyan,.pink,.green,.orange]
    private var score:Int {switch game {case .vault:return vault.score;case .lander:return lander.score;case .tower:return tower.score;case .echo:return echo.score}}
    private var ended:Bool {switch game {case .vault:return vault.ended;case .lander:return lander.ended;case .tower:return tower.ended;case .echo:return echo.ended}}
    private var won:Bool {switch game {case .vault:return vault.won;case .lander:return lander.won;case .tower:return tower.won;case .echo:return echo.won}}
    private func persist() {if started && !saved {store.recordCrown(game,score:score,won:won);saved=true}}
    private func feedback(_ f:CrownFeedback) {
        #if os(watchOS)
        switch f {case .none:break;case .tap:WKInterfaceDevice.current().play(.click);case .good:WKInterfaceDevice.current().play(.success);case .bad:WKInterfaceDevice.current().play(.failure)}
        #elseif os(iOS)
        switch f {case .none:break;case .tap:UIImpactFeedbackGenerator(style:.light).impactOccurred();case .good:UINotificationFeedbackGenerator().notificationOccurred(.success);case .bad:UINotificationFeedbackGenerator().notificationOccurred(.error)}
        #endif
    }
    private func start() {
        persist();vault=VaultEngine();lander=LandingEngine();tower=TowerEngine();echo=EchoEngine()
        crown=0;started=true;paused=false;saved=false
        if game == .vault && vault.correct { feedback(.good) }
    }
    private func tick() {
        guard started,!paused,!ended,phase == .active else{return}
        switch game {
        case .vault:vault.tick()
        case .lander:feedback(lander.tick())
        case .tower:tower.tick()
        case .echo:feedback(echo.tick())
        }
        if ended {persist()}
    }
    private func chooseDigit(_ n:Int) {feedback(vault.setDigit(n));crown=Double(vault.digit)}
    private func confirm() {feedback(vault.confirm());if !vault.ended && vault.correct {feedback(.good)};if ended {persist()}}
    private func thrust(_ v:Double) {lander.setThrust(v);crown=lander.thrust*100}
    private func drop() {feedback(tower.drop());if ended {persist()}}
    private func push(_ i:Int) {feedback(echo.push(i));if ended {persist()}}
    var body: some View {
        Group {
            if !started {
                ScrollView {
                    VStack(spacing:8) {
                        ArcadeHero(icon:game.icon,title:game.name,tint:ArcadePalette.crown(game))
                        Text(game.hint).font(.system(size:14)).multilineTextAlignment(.center)
                        if game == .vault { Toggle("Podpowiedź kolorem",isOn:$visualHint).font(.system(size:13)) }
                        Button("Graj") {start()}.buttonStyle(ArcadePrimary(tint:store.accent))
                    }
                }
            } else if ended {
                VStack(spacing:9) {
                    ArcadeResult(title:won ? "Wygrana!" : "Koniec rundy",score:score,won:won,tint:store.accent,detail:"Rekord \(store.records["crown."+game.rawValue] ?? 0)")
                    Button("Jeszcze raz") {start()}.buttonStyle(ArcadePrimary(tint:store.accent))
                }
            } else if paused {
                VStack(spacing:8) {
                    Text("Pauza").font(.headline)
                    Button("Wznów") {paused=false;if game == .vault && vault.correct {feedback(.good)}}
                    Button("Zakończ") {persist();started=false;paused=false}
                }
            } else {
                VStack(spacing:3) {
                    HStack(spacing:5) {
                        Text("\(score) pkt")
                        Spacer(minLength:0)
                        Button {paused=true} label:{ Image(systemName:"pause.fill").frame(width:38,height:31) }.buttonStyle(.plain).accessibilityLabel("Pauza")
                    }.font(.system(size:13,weight:.bold))
                    switch game {
                    case .vault:vaultField
                    case .lander:landerField
                    case .tower:towerField
                    case .echo:echoField
                    }
                }.frame(maxWidth:380,maxHeight:.infinity)
            }
        }.navigationTitle(started ? "" : game.name).arcadeGameplay(started && !paused && !ended).arcadeScreen(ArcadePalette.crown(game))
        .onReceive(timer) {_ in tick()}
        .onChange(of:phase) {p in if p != .active && started && !ended {paused=true}}
        .onDisappear {persist()}
    }
    private var vaultField:some View {
        VStack(spacing:3) {
            HStack {Text("Kod \(vault.level)/5");Spacer();Text("\(vault.seconds) s").foregroundStyle(vault.seconds<6 ? .pink : .white)}.font(.system(size:14,weight:.bold))
            HStack(spacing:4) {
                ForEach(vault.code.indices,id:\.self) { i in
                    Capsule().fill(i<vault.cursor ? Color.green : i==vault.cursor ? store.accent : Color.white.opacity(0.13)).frame(height:5)
                }
            }
            vaultDial
            HStack(spacing:4) {
                Button {chooseDigit(vault.digit-1)} label:{Image(systemName:"minus").frame(width:34,height:39)}.buttonStyle(.plain).accessibilityLabel("Cofnij cyfrę")
                Button("OK") {confirm()}.font(.system(size:16,weight:.bold)).frame(maxWidth:.infinity)
                Button {chooseDigit(vault.digit+1)} label:{Image(systemName:"plus").frame(width:34,height:39)}.buttonStyle(.plain).accessibilityLabel("Następna cyfra")
            }
        }
    }
    private var dialArt:some View {
        ZStack {
            Circle().fill(LinearGradient(colors:[Color(red:0.19,green:0.23,blue:0.28),ArcadePalette.ink],startPoint:.topLeading,endPoint:.bottomTrailing))
            Circle().strokeBorder(.white.opacity(0.20),lineWidth:1)
            GeometryReader { geo in
                let r=min(geo.size.width,geo.size.height)
                ForEach(0..<40) { i in
                    Capsule().fill(i%4==0 ? Color.yellow.opacity(0.68) : Color.white.opacity(0.2))
                        .frame(width:i%4==0 ? 1.8 : 1,height:i%4==0 ? 7 : 3.5)
                        .offset(y:-r*0.41)
                        .rotationEffect(.degrees(Double(i)*9))
                        .frame(maxWidth:.infinity,maxHeight:.infinity)
                }
            }.accessibilityHidden(true)
            Circle().stroke(visualHint && vault.correct ? Color.green : Color.yellow.opacity(0.38),lineWidth:2).padding(10)
            VStack(spacing:0) {
                Image(systemName:"lock.fill").font(.system(size:12)).foregroundStyle(.yellow.opacity(0.75))
                Text("\(vault.digit)").font(.system(size:43,weight:.black,design:.monospaced)).minimumScaleFactor(0.6)
            }
        }.frame(maxWidth:.infinity,maxHeight:.infinity).accessibilityLabel("Cyfra \(vault.digit)")
    }
    @ViewBuilder private var vaultDial:some View {
        #if os(watchOS)
        dialArt.focusable().digitalCrownRotation($crown,from:0,through:9,by:1,sensitivity:.low,isContinuous:true,isHapticFeedbackEnabled:false)
            .onChange(of:crown) {v in feedback(vault.setDigit(Int(v.rounded())))}
        #else
        dialArt
        #endif
    }
    private var landerField:some View {
        VStack(spacing:3) {
            HStack(spacing:3) {Text("M\(lander.level)/5");Spacer(minLength:0);Text(String(format:"%.1f",lander.speed)).foregroundStyle(lander.speed>3.8 ? .orange : .green);Text("⛽\(Int(lander.fuel))")}.font(.system(size:13,weight:.bold)).monospacedDigit()
            landerBoard
            if lander.landed {
                Button("Następna misja") {lander.next();crown=0}.font(.system(size:14,weight:.bold))
            } else {
                HStack(spacing:4) {
                    Button {thrust(lander.thrust-0.1)} label:{Image(systemName:"minus").frame(width:34,height:36)}.buttonStyle(.plain)
                    Text("Ciąg \(Int(lander.thrust*100))%").font(.system(size:14,weight:.bold)).frame(maxWidth:.infinity)
                    Button {thrust(lander.thrust+0.1)} label:{Image(systemName:"plus").frame(width:34,height:36)}.buttonStyle(.plain)
                }
            }
        }
    }
    private var landerArt:some View {
        Canvas {ctx,size in
            var c=ctx;c.scaleBy(x:size.width/100,y:size.height/100)
            ArcadeInk.backdrop(&c,Color(red:0.10,green:0.20,blue:0.36),Color(red:0.018,green:0.035,blue:0.085))
            ActionArt.ellipse(&c,15,20,16,16,.purple.opacity(0.22))
            ActionArt.ellipse(&c,15,20,13,13,.indigo.opacity(0.34))
            for i in 0..<18 {
                let x=Double((i*37+9)%100),y=Double((i*23+5)%75)
                ActionArt.ellipse(&c,x,y,0.65,0.65,.white.opacity(0.5))
            }
            ActionArt.polygon(&c,[ArcadePos(x:0,y:96),ArcadePos(x:10,y:83),ArcadePos(x:23,y:91),ArcadePos(x:30,y:88),ArcadePos(x:74,y:88),ArcadePos(x:86,y:82),ArcadePos(x:100,y:94),ArcadePos(x:100,y:100),ArcadePos(x:0,y:100)],.indigo.opacity(0.32))
            ArcadeInk.gradient(&c,0,93,100,7,[.gray,Color(red:0.14,green:0.18,blue:0.25)])
            for j in 0..<4 {ActionArt.rect(&c,31+Double(j)*10,92,6,1,.white.opacity(0.50))}
            let indicator=lander.speed>3.8 ? Color.orange : .green
            ActionArt.rect(&c,30,91,40,2,indicator,1)
            let y=85-lander.altitude*0.78
            ActionArt.polygon(&c,[ArcadePos(x:50,y:y-9),ArcadePos(x:43,y:y+2),ArcadePos(x:57,y:y+2)],.white)
            ArcadeInk.bevel(&c,44,y+2,12,4,.cyan,2)
            ActionArt.ellipse(&c,50,y-2,2.1,2.2,.blue)
            ActionArt.ellipse(&c,49.5,y-2.8,0.6,0.7,.white)
            ActionArt.line(&c,[ArcadePos(x:44,y:y+2),ArcadePos(x:40,y:y+7)],.white,1.6)
            ActionArt.line(&c,[ArcadePos(x:56,y:y+2),ArcadePos(x:60,y:y+7)],.white,1.6)
            if lander.thrust>0 && lander.fuel>0 && !lander.landed {
                let flame=lander.thrust*(10+2*sin(Double(lander.ticks)*1.1))
                ActionArt.polygon(&c,[ArcadePos(x:46,y:y+6),ArcadePos(x:54,y:y+6),ArcadePos(x:50,y:y+7+flame)],.orange)
                ActionArt.polygon(&c,[ArcadePos(x:48,y:y+6),ArcadePos(x:52,y:y+6),ArcadePos(x:50,y:y+7+flame*0.63)],.yellow)
            }
            ActionArt.label(&c,String(format:"%.1f m/s",lander.speed),ArcadePos(x:77,y:9),indicator,7)
        }.arcadeBoard(.cyan).frame(maxHeight:.infinity)
    }
    @ViewBuilder private var landerBoard:some View {
        #if os(watchOS)
        landerArt.focusable().digitalCrownRotation($crown,from:0,through:100,by:5,sensitivity:.medium,isContinuous:false,isHapticFeedbackEnabled:false)
            .onChange(of:crown) {v in lander.setThrust(v/100)}
        #else
        landerArt
        #endif
    }
    private var towerField:some View {
        VStack(spacing:3) {
            Text("Piętra \(tower.height)"+(tower.streak>1 ? " • ×\(tower.streak)" : "")).font(.system(size:13,weight:.bold))
            Canvas {ctx,size in
                var c=ctx;c.scaleBy(x:size.width/100,y:size.height/100)
                ArcadeInk.backdrop(&c,Color(red:0.18,green:0.12,blue:0.28),Color(red:0.035,green:0.07,blue:0.13))
                for i in 0..<5 {
                    let x=Double(i)*24, h=Double(16+(i*17)%25)
                    ActionArt.rect(&c,x,100-h,17,h,.black.opacity(0.28),1)
                    for j in 0..<3 {ActionArt.rect(&c,x+3,100-h+Double(j)*6+3,2,2,.yellow.opacity(0.15))}
                }
                let top=93-Double(min(7,tower.blocks.count))*10
                ActionArt.rect(&c,0,94,100,6,.white.opacity(0.06))
                for (i,b) in tower.blocks.suffix(7).reversed().enumerated() {
                    let y=top+Double(i)*10
                    let color=Self.palette[(tower.height-i+4*100)%4]
                    ArcadeInk.bevel(&c,b.x,y,b.width,8,color.opacity(0.85),1.2)
                    ActionArt.rect(&c,b.x,y,b.width,1.4,.white.opacity(0.35),0.7)
                }
                ArcadeInk.bevel(&c,tower.movingX,top-12,tower.width,8,Self.palette[(tower.height+1)%4],1.2)
                ActionArt.rect(&c,tower.movingX,top-12,tower.width,1.4,.white.opacity(0.6),0.7)
            }.arcadeBoard(.orange).contentShape(Rectangle()).onTapGesture {drop()}
            Button("Zrzuć") {drop()}.font(.system(size:15,weight:.bold))
        }
    }
    private var echoField:some View {
        VStack(spacing:4) {
            Text(echo.playback ? "Zapamiętaj • \(echo.sequence.count)" : "Powtórz \(echo.input)/\(echo.sequence.count)")
                .font(.system(size:14,weight:.bold)).lineLimit(1)
            LazyVGrid(columns:[GridItem(.flexible(),spacing:5),GridItem(.flexible(),spacing:5)],spacing:5) {
                ForEach(0..<4) {i in
                    let active=echo.current==i
                    Button {push(i)} label:{
                        Text(String(i+1)).font(.system(size:25,weight:.black,design:.rounded))
                            .foregroundStyle(active || !echo.playback ? .black : .white.opacity(0.7))
                            .frame(maxWidth:.infinity,minHeight:44)
                            .frame(maxHeight:.infinity)
                            .background(LinearGradient(colors:[Self.palette[i].opacity(active || !echo.playback ? 0.95 : 0.18),Self.palette[i].opacity(active || !echo.playback ? 0.66 : 0.08)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:10))
                            .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(.white.opacity(active ? 0.8 : 0.16),lineWidth:active ? 2 : 0.7))
                    }.buttonStyle(.plain).disabled(echo.playback).accessibilityLabel("Kolor \(i+1)")
                }
            }
        }.frame(maxHeight:.infinity)
    }
}
