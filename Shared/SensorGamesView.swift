import SwiftUI
import Combine
#if os(watchOS)
import WatchKit
#elseif os(iOS)
import UIKit
#endif

enum SensorFeedback {
    static func play(_ f:CrownFeedback) {
        #if os(watchOS)
        switch f {case .none:break;case .tap:WKInterfaceDevice.current().play(.click);case .good:WKInterfaceDevice.current().play(.success);case .bad:WKInterfaceDevice.current().play(.failure)}
        #elseif os(iOS)
        switch f {case .none:break;case .tap:UIImpactFeedbackGenerator(style:.light).impactOccurred();case .good:UINotificationFeedbackGenerator().notificationOccurred(.success);case .bad:UINotificationFeedbackGenerator().notificationOccurred(.error)}
        #endif
    }
}
struct SensorArchive:View {
    @ObservedObject var store:ArcadeStore
    var body:some View {
        ScrollView {
            VStack(spacing:6) {
                ForEach(SensorGame.allCases) {g in
                    NavigationLink {
                        if g == .pet { PocketPetView(store:store) }
                        else {SensorGameView(game:g,store:store)}
                    } label:{
                        ArcadeRow(icon:g.icon,title:g.name,subtitle:"Rekord \(store.records["sensor."+g.rawValue] ?? 0)",tint:ArcadePalette.sensor(g))
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal,4)
        }.navigationTitle("Gry z czujnikami").arcadeScreen(.mint)
    }
}
struct SensorGameView:View {
    let game:SensorGame
    @ObservedObject var store:ArcadeStore
    @State private var duel=ReflexDuel()
    @State private var heart=HeartPuzzle()
    @State private var sonar=SonarEngine()
    @StateObject private var lift=LiftSensor()
    @StateObject private var pulse=PulseAccess()
    @State private var liftOpt=false
    @State private var started=false
    @State private var paused=false
    @State private var saved=false
    @State private var direction=0.0
    @State private var counter=0
    @State private var visualSonar=false
    @Environment(\.scenePhase) private var phase
    private let timer=Timer.publish(every:0.05,on:.main,in:.common).autoconnect()
    private static let palette:[Color]=[.cyan,.pink,.green,.orange]
    private var score:Int {switch game {case .duel:return duel.score;case .heart:return heart.score;case .sonar:return sonar.score;case .pet:return 0}}
    private var ended:Bool {switch game {case .duel:return duel.ended;case .heart:return heart.ended;case .sonar:return sonar.ended;case .pet:return false}}
    private var won:Bool {switch game {case .duel:return duel.won;case .heart:return heart.won;case .sonar:return sonar.won;case .pet:return false}}
    private func persist(){if started && !saved {store.recordSensor(game,score:score,won:won);saved=true}}
    private func feedback(_ f:CrownFeedback) {
        if game != .heart || !pulse.enabled { SensorFeedback.play(f) }
    }
    private func start() {
        persist();duel=ReflexDuel();heart=HeartPuzzle();sonar=SonarEngine();direction=0
        started=true;paused=false;saved=false;counter=0
        duel.requiresLift=game == .duel && liftOpt
        if duel.requiresLift {startLift()}
        if game == .heart {heart.updatePulse(pulse.bpm)}
    }
    private func startLift() {
        lift.start {
            guard started,!paused,!ended,phase == .active else{return}
            feedback(duel.lift())
            if ended {finish()}
        }
    }
    private func finish() {persist();lift.stop();pulse.stop()}
    private func pause() {paused=true;lift.stop();pulse.stop();heart.updatePulse(nil)}
    private func tick() {
        guard started,!ended,!paused,phase == .active else{return}
        switch game {
        case .duel:
            if duel.requiresLift && !lift.available {duel.requiresLift=false}
            if !duel.requiresLift || lift.ready {feedback(duel.tick())}
        case .heart:
            heart.tick();counter+=1
            if pulse.enabled && counter%200==0 {pulse.refresh()}
        case .sonar:feedback(sonar.tick())
        case .pet:break
        }
        if ended {finish()}
    }
    private func tapDuel() {
        guard !duel.requiresLift || lift.ready else{return}
        feedback(duel.tap());if ended {finish()}
    }
    private func turn(_ angle:Double) {sonar.turn(angle);direction=sonar.angle}
    var body:some View {
        Group {
            if !started {
                ScrollView {
                    VStack(spacing:8) {
                        ArcadeHero(icon:game.icon,title:game.name,tint:ArcadePalette.sensor(game))
                        Text(game.hint).font(.system(size:13)).multilineTextAlignment(.center)
                        if game == .duel {Toggle("Opcjonalny ruch",isOn:$liftOpt).font(.system(size:13))}
                        if game == .sonar {Toggle("Podpowiedź graficzna",isOn:$visualSonar).font(.system(size:13))}
                        if game == .heart {
                            #if HEALTHKIT_ENABLED
                            Button(pulse.enabled ? "Odłącz puls" : "Odczytaj puls") {if pulse.enabled {pulse.stop()} else {pulse.connect()}}
                            #else
                            Text("Puls: wymagany wariant HealthKit. Możesz grać bez pomiaru.").font(.system(size:12)).foregroundStyle(.secondary)
                            #endif
                            Text(pulse.status).font(.system(size:12)).foregroundStyle(.secondary)
                        }
                        Button("Graj"){start()}.buttonStyle(ArcadePrimary(tint:store.accent))
                    }
                }
            } else if ended {
                VStack(spacing:8) {
                    ArcadeResult(title:game == .duel ? duel.reason : won ? "Wygrana!" : "Koniec rundy",score:score,won:won,tint:store.accent,detail:game == .duel && won ? "\(duel.reaction) ms" : "Rekord \(store.records["sensor."+game.rawValue] ?? 0)")
                    Button("Od nowa"){start()}.buttonStyle(ArcadePrimary(tint:store.accent))
                }
            } else if paused {
                VStack(spacing:8) {
                    Text("Pauza").font(.headline)
                    Button("Wznów") {
                        paused=false
                        // A duel restarts after interruption; no unfair early movement.
                        if game == .duel {duel=ReflexDuel();duel.requiresLift=liftOpt;if liftOpt {startLift()}}
                    }
                    Button("Zakończ"){persist();started=false;paused=false}
                }
            } else {
                VStack(spacing:4) {
                    HStack {Text("\(score) pkt");Spacer(minLength:0);Button {pause()} label:{Image(systemName:"pause.fill").frame(width:38,height:31)}.buttonStyle(.plain).accessibilityLabel("Pauza")}.font(.system(size:13,weight:.bold))
                    switch game {
                    case .duel:duelBoard
                    case .heart:heartBoard
                    case .sonar:sonarBoard
                    case .pet:EmptyView()
                    }
                }.frame(maxWidth:380,maxHeight:.infinity)
            }
        }.navigationTitle(started ? "" : game.name).arcadeGameplay(started && !paused && !ended).arcadeScreen(ArcadePalette.sensor(game))
        .onReceive(timer){_ in tick()}
        .onChange(of:phase){p in
            if p != .active { if started && !ended {pause()} else {pulse.stop();lift.stop()} }
        }
        .onChange(of:pulse.bpm){v in heart.updatePulse(v)}
        .onDisappear {persist();lift.stop();pulse.stop()}
    }
    private var duelBoard:some View {
        VStack(spacing:5) {
            ZStack {
                RoundedRectangle(cornerRadius:13).fill(LinearGradient(colors:[(duel.ready ? Color.green : Color.orange).opacity(0.37),ArcadePalette.ink],startPoint:.topLeading,endPoint:.bottomTrailing))
                Circle().trim(from:0.1,to:0.9).stroke((duel.ready ? Color.green : Color.orange).opacity(0.35),lineWidth:2).padding(8)
                VStack(spacing:7) {
                    Image(systemName:duel.ready ? "bolt.fill" : "hourglass").font(.system(size:38,weight:.bold)).foregroundStyle(duel.ready ? .green : .orange)
                    Text(duel.requiresLift && !lift.ready ? "Kalibracja…" : duel.ready ? duel.requiresLift && !duel.raised ? "Unieś i stuknij" : "TERAZ!" : "Czekaj")
                        .font(.system(size:17,weight:.black)).multilineTextAlignment(.center)
                }
            }.contentShape(Rectangle()).onTapGesture {tapDuel()}
            if !duel.reason.isEmpty {Text(duel.reason).font(.system(size:12)).lineLimit(1)}
            Button("Stuknij"){tapDuel()}.buttonStyle(ArcadePrimary(tint:duel.ready ? .green : .orange)).disabled(duel.requiresLift && !lift.ready)
        }
    }
    private var heartBoard:some View {
        VStack(spacing:4) {
            HStack {Text("Kod \(heart.level)/5");Spacer();Text("\(Int(ceil(heart.time))) s").foregroundStyle(heart.time<6 ? .pink : .white)}.font(.system(size:14,weight:.bold))
            HStack(spacing:3) {
                ForEach(heart.target.indices,id:\.self) {i in
                    RoundedRectangle(cornerRadius:4).fill(LinearGradient(colors:[Self.palette[heart.target[i]].opacity(i<heart.cursor ? 0.18 : 1),Self.palette[heart.target[i]].opacity(i<heart.cursor ? 0.08 : 0.68)],startPoint:.top,endPoint:.bottom)).frame(height:19)
                        .overlay(Text(String(heart.target[i]+1)).font(.system(size:11,weight:.bold)).foregroundStyle(.black.opacity(0.85)))
                }
            }
            LazyVGrid(columns:[GridItem(.flexible(),spacing:5),GridItem(.flexible(),spacing:5)],spacing:5) {
                ForEach(0..<4) {i in
                    Button {feedback(heart.push(i));if ended {finish()}} label:{
                        Text(String(i+1)).font(.system(size:23,weight:.black)).foregroundStyle(.black).frame(maxWidth:.infinity,minHeight:40).background(LinearGradient(colors:[Self.palette[i],Self.palette[i].opacity(0.65)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:9)).overlay(RoundedRectangle(cornerRadius:9).strokeBorder(.white.opacity(0.25),lineWidth:0.8))
                    }.buttonStyle(.plain)
                }
            }
            Text(pulse.enabled ? pulse.status+" • ×"+String(format:"%.2f",heart.speed) : "Bez pomiaru pulsu").font(.system(size:12)).foregroundStyle(.secondary).lineLimit(1)
        }
    }
    private var sonarBoard:some View {
        VStack(spacing:3) {
            HStack {Text("Echo \(sonar.stage)/5");Spacer();Text("\((sonar.remaining+19)/20) s")}.font(.system(size:13,weight:.bold))
            radarControl
            HStack(spacing:4) {
                Button {turn(sonar.angle-5)} label:{Image(systemName:"arrow.left").frame(width:33,height:36)}.buttonStyle(.plain)
                Button("Namierz"){feedback(sonar.locate());if ended {finish()}}.font(.system(size:13,weight:.bold))
                Button {turn(sonar.angle+5)} label:{Image(systemName:"arrow.right").frame(width:33,height:36)}.buttonStyle(.plain)
            }
        }
    }
    private var radar:some View {
        Canvas {ctx,size in
            var c=ctx;c.scaleBy(x:size.width/100,y:size.height/100)
            ArcadeInk.backdrop(&c,Color(red:0.045,green:0.21,blue:0.22),Color(red:0.01,green:0.045,blue:0.07))
            for radius in [13.0,26,40] { c.stroke(Path(ellipseIn:CGRect(x:50-radius,y:50-radius,width:radius*2,height:radius*2)),with:.color(.mint.opacity(0.23)),lineWidth:0.65) }
            for i in 0..<12 {
                let t=Double(i)*Double.pi/6
                let inner=ArcadePos(x:50+sin(t)*43,y:50-cos(t)*43)
                let outer=ArcadePos(x:50+sin(t)*46,y:50-cos(t)*46)
                ActionArt.line(&c,[inner,outer],.mint.opacity(0.45),0.7)
            }
            ActionArt.line(&c,[ArcadePos(x:9,y:50),ArcadePos(x:91,y:50)],.mint.opacity(0.12),0.6)
            ActionArt.line(&c,[ArcadePos(x:50,y:9),ArcadePos(x:50,y:91)],.mint.opacity(0.12),0.6)
            let a=sonar.angle*Double.pi/180
            let tip=ArcadePos(x:50+sin(a)*40,y:50-cos(a)*40)
            let left=ArcadePos(x:50+sin(a-0.18)*40,y:50-cos(a-0.18)*40)
            let right=ArcadePos(x:50+sin(a+0.18)*40,y:50-cos(a+0.18)*40)
            ActionArt.polygon(&c,[ArcadePos(x:50,y:50),left,right],.mint.opacity(0.15))
            ActionArt.line(&c,[ArcadePos(x:50,y:50),tip],.mint,1.5)
            ActionArt.ellipse(&c,50,50,3,3,.mint)
            if visualSonar {
                for i in 0..<3 {ActionArt.rect(&c,35+Double(i)*11,91,9,3,i<sonar.band ? .mint : .white.opacity(0.15),1)}
            }
        }.arcadePlayfield().clipShape(RoundedRectangle(cornerRadius:9))
    }
    @ViewBuilder private var radarControl:some View {
        #if os(watchOS)
        radar.focusable().digitalCrownRotation($direction,from:0,through:355,by:5,sensitivity:.medium,isContinuous:true,isHapticFeedbackEnabled:false)
            .onChange(of:direction){a in sonar.turn(a)}
        #else
        radar
        #endif
    }
}
struct PocketPetView:View {
    @ObservedObject var store:ArcadeStore
    @StateObject private var steps=StepAccess()
    @State private var pet: PocketPet = {
        guard let data=UserDefaults.standard.data(forKey:"pet-v1"),let state=try? JSONDecoder().decode(PocketPet.self,from:data) else{return PocketPet()}
        return state
    }()
    @State private var battle=PetBattle(level:1)
    @State private var fighting=false
    private func save(){if let data=try? JSONEncoder().encode(pet){UserDefaults.standard.set(data,forKey:"pet-v1")}}
    private func move(_ guarding:Bool) {
        SensorFeedback.play(battle.move(guarding:guarding,level:pet.level))
        if battle.finished {
            if battle.won {pet.battleWin();save()}
            store.recordSensor(.pet,score:battle.won ? 25+pet.wins : 0,won:battle.won)
        }
    }
    var body:some View {
        ScrollView {
            VStack(spacing:6) {
                HStack {Text("Poz. \(pet.level)").font(.system(size:14,weight:.bold));Spacer();Text("⭐ \(pet.xp)").font(.system(size:13,weight:.bold))}
                petArt.frame(height:75)
                if fighting {
                    HStack {Text("Ja \(battle.hp)");Spacer();Text("Rywal \(battle.enemy)")}.font(.system(size:13,weight:.bold))
                    Text(battle.message).font(.system(size:12)).foregroundStyle(.secondary)
                    if battle.finished {
                        Button(battle.won ? "Wygrana • wróć" : "Koniec • wróć"){fighting=false}
                    } else {
                        HStack(spacing:4){Button("Atak"){move(false)};Button("Blok"){move(true)}}.font(.system(size:13,weight:.bold))
                    }
                } else {
                    Button("Pojedynek"){battle=PetBattle(level:pet.level);fighting=true}
                    Button("Odczytaj kroki") {steps.refresh { n,day in pet.credit(steps:n,day:day);save() }}.font(.system(size:13))
                    Text(steps.status).font(.system(size:12)).foregroundStyle(.secondary)
                    Text("Rośnie też za wygrane pojedynki.").font(.system(size:12)).foregroundStyle(.secondary)
                }
            }.padding(.horizontal,3)
        }.navigationTitle("Stwór").arcadeScreen(.mint).onDisappear{steps.cancel();save()}
    }
    private var petArt:some View {
        Canvas {ctx,size in
            let scale=min(size.width,size.height)/100
            var c=ctx;c.translateBy(x:(size.width-100*scale)/2,y:(size.height-100*scale)/2);c.scaleBy(x:scale,y:scale)
            let r=22+Double(min(8,pet.level))*2
            ActionArt.ellipse(&c,50,84,30,7,.black.opacity(0.3))
            ActionArt.ellipse(&c,50,53,r,r*0.86,.mint.opacity(0.85))
            let body=Path(ellipseIn:CGRect(x:50-r,y:53-r*0.86,width:r*2,height:r*1.72))
            c.fill(body,with:.linearGradient(Gradient(colors:[.white.opacity(0.38),.clear,.black.opacity(0.2)]),startPoint:CGPoint(x:35,y:24),endPoint:CGPoint(x:65,y:80)))
            ActionArt.polygon(&c,[ArcadePos(x:30,y:34),ArcadePos(x:22,y:12),ArcadePos(x:42,y:31)],.mint)
            ActionArt.polygon(&c,[ArcadePos(x:70,y:34),ArcadePos(x:78,y:12),ArcadePos(x:58,y:31)],.mint)
            ActionArt.ellipse(&c,41,49,5,7,.black);ActionArt.ellipse(&c,59,49,5,7,.black)
            ActionArt.ellipse(&c,39,47,1.5,2,.white);ActionArt.ellipse(&c,57,47,1.5,2,.white)
            ActionArt.ellipse(&c,50,62,4,2,.black)
            ActionArt.ellipse(&c,31,59,3.8,2,.pink.opacity(0.65));ActionArt.ellipse(&c,69,59,3.8,2,.pink.opacity(0.65))
            ActionArt.ellipse(&c,39,76,7,3.7,.mint);ActionArt.ellipse(&c,61,76,7,3.7,.mint)
            ActionArt.ellipse(&c,47,37,5,2,.white.opacity(0.26))
            if pet.level>2 {ActionArt.ellipse(&c,50,27,6,6,.yellow)}
        }
        .background(Color.mint.opacity(0.07),in:RoundedRectangle(cornerRadius:12))
    }
}
