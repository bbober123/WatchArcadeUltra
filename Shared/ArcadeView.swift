import SwiftUI
import Combine

final class ArcadeStore: ObservableObject {
    @Published private(set) var coins: Int
    @Published private(set) var records: [String:Int]
    @Published private(set) var rounds: Int
    @Published var theme: Int { didSet { UserDefaults.standard.set(theme,forKey:"theme") } }
    @Published private(set) var skins: [Int]
    init() {
        let d = UserDefaults.standard
        coins = d.integer(forKey:"coins")
        records = d.dictionary(forKey:"records-v2") as? [String:Int] ?? [:]
        rounds = d.integer(forKey:"rounds")
        theme = d.integer(forKey:"theme")
        skins = d.array(forKey:"skins") as? [Int] ?? [0]
    }
    func record(_ game: Game, score: Int, won: Bool) {
        recordKey(game.rawValue,score:score,won:won)
    }
    func recordBonus(_ game:BonusGame,score:Int,won:Bool) {
        recordKey("bonus."+game.rawValue,score:score,won:won)
    }
    func recordCrown(_ game:CrownGame,score:Int,won:Bool) {
        recordKey("crown."+game.rawValue,score:score,won:won)
    }
    func recordSensor(_ game:SensorGame,score:Int,won:Bool) {
        recordKey("sensor."+game.rawValue,score:score,won:won)
    }
    private func recordKey(_ key:String,score:Int,won:Bool) {
        records[key] = max(score,records[key] ?? 0)
        coins += score > 0 ? max(1,score/5)+(won ? 5 : 0) : 0
        rounds += 1
        let d = UserDefaults.standard
        d.set(records,forKey:"records-v2"); d.set(coins,forKey:"coins"); d.set(rounds,forKey:"rounds")
    }
    func choose(_ n: Int) {
        if !skins.contains(n) {
            guard coins >= 30 else { return }
            coins -= 30; skins.append(n)
            UserDefaults.standard.set(coins,forKey:"coins"); UserDefaults.standard.set(skins,forKey:"skins")
        }
        theme = n
    }
    var accent: Color { [Color.cyan,.pink,.mint,.orange][min(3,max(0,theme))] }
}

struct ArcadeView: View {
    @StateObject private var store = ArcadeStore()
    static let featured:[Game] = [.trail,.wing,.laser,.merge,.pong,.drift,.city,.blockcraft]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:9) {
                    HStack(alignment:.center,spacing:4) {
                        VStack(alignment:.leading,spacing:0) {
                            Text("ARCADE").font(.system(size:20,weight:.black,design:.rounded)).tracking(-0.5)
                            Text("ULTRA").font(.system(size:13,weight:.heavy,design:.rounded)).foregroundStyle(store.accent).tracking(2)
                        }
                        Spacer(minLength:0)
                        NavigationLink { ShopView(store:store) } label: {
                            Label("\(store.coins)",systemImage:"circle.hexagongrid.fill").font(.system(size:13,weight:.bold,design:.rounded)).foregroundStyle(.yellow)
                                .padding(.horizontal,7).frame(minHeight:40)
                                .background(Color.yellow.opacity(0.10),in:Capsule())
                        }.buttonStyle(.plain)
                    }
                    NavigationLink { CrownArchive(store:store) } label: {
                        ArcadeRow(icon:"dial.medium.fill",title:"Gry na zegarek",subtitle:"Sejf • 4 inne gry",tint:.orange)
                    }.buttonStyle(.plain)
                    NavigationLink { SensorArchive(store:store) } label: {
                        ArcadeRow(icon:"waveform.path.ecg",title:"Gry z czujnikami",subtitle:"Sonar • Stwór • 2 inne",tint:.mint)
                    }.buttonStyle(.plain)
                    NavigationLink { WristLabView() } label: {
                        ArcadeRow(icon:"sparkles",title:"Wrist Lab",subtitle:"12 efektów",tint:.cyan)
                    }.buttonStyle(.plain)
                    Text("Najlepsze gry").font(.system(size:14,weight:.bold,design:.rounded))
                    LazyVGrid(columns:[GridItem(.flexible(),spacing:6),GridItem(.flexible(),spacing:6)],spacing:6) {
                        ForEach(Self.featured) { game in
                            NavigationLink { GameDestination(game:game,store:store) } label: {
                                ArcadeFeature(game:game,score:store.records[game.rawValue] ?? 0)
                            }.buttonStyle(.plain)
                        }
                    }
                    NavigationLink { GameArchive(store:store) } label: {
                        ArcadeRow(icon:"square.grid.3x3",title:"Więcej gier",subtitle:"16 gier",tint:.indigo)
                    }.buttonStyle(.plain)
                    NavigationLink { BonusArchive(store:store) } label: {
                        ArcadeRow(icon:"square.stack",title:"Nowe gry",subtitle:"12 gier",tint:.pink)
                    }.buttonStyle(.plain)
                    #if os(iOS)
                    Text("44 gry offline i Wrist Lab. Rekordy są lokalne na każdym urządzeniu.").font(.footnote).foregroundStyle(.secondary)
                    #endif
                }.padding(.horizontal,3)
            }.navigationTitle("").arcadeScreen(store.accent)
        }.preferredColorScheme(.dark).tint(store.accent)
    }
}
struct GameDestination: View {
    let game:Game
    @ObservedObject var store:ArcadeStore
    var body: some View {
        if game == .city { CityRushView(store:store) }
        else if game == .blockcraft { BlockWorldView(store:store) }
        else if ActionArcade.games.contains(game) { ActionArcadeView(game:game,store:store) }
        else { GameView(game:game,store:store) }
    }
}
struct GameArchive: View {
    @ObservedObject var store:ArcadeStore
    var body: some View {
        ScrollView {
            LazyVStack(alignment:.leading,spacing:8) {
                ForEach(["Zręczność","Strategia","Sport"],id:\.self) { category in
                    let games = Game.allCases.filter{!ArcadeView.featured.contains($0) && $0.category==category}
                    if !games.isEmpty {
                        Text(category).font(.system(size:14,weight:.bold)).foregroundStyle(.secondary)
                        ForEach(games) { game in
                            NavigationLink { GameDestination(game:game,store:store) } label: {
                                ArcadeRow(icon:game.icon,title:game.name,subtitle:"Rekord \(store.records[game.rawValue] ?? 0)",tint:ArcadePalette.game(game))
                            }.buttonStyle(.plain)
                        }
                    }
                }
            }.padding(.horizontal,4)
        }.navigationTitle("Więcej gier").arcadeScreen(.indigo)
    }
}
struct ShopView: View {
    @ObservedObject var store: ArcadeStore
    let names = ["Neon","Róż","Mięta","Ogień"]
    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:8) {
                ArcadeHero(icon:"circle.hexagongrid.fill",title:"\(store.coins) monet",tint:.yellow)
                Text("Rundy: \(store.rounds)").font(.caption)
                ForEach(0..<4) { i in
                    Button { store.choose(i) } label: {
                        HStack { ArcadeCover(icon:"paintpalette.fill",tint:[Color.cyan,.pink,.mint,.orange][i]).frame(width:34,height:34)
                            Text(names[i]); Spacer(); Text(store.theme==i ? "✓" : store.skins.contains(i) ? "Graj" : "30")
                        }.font(.system(size:14,weight:.semibold)).frame(minHeight:44)
                    }.disabled(!store.skins.contains(i) && store.coins<30)
                }
            }
        }.navigationTitle("Skórki").arcadeScreen(.yellow)
    }
}
struct GameView: View {
    let game: Game
    @ObservedObject var store: ArcadeStore
    @State private var engine: Engine
    @State private var started = false
    @State private var paused = false
    @State private var saved = false
    @State private var crown = 3.0
    @State private var waitingForInput = false
    @State private var turnedThisGesture = false
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every:0.2,on:.main,in:.common).autoconnect()
    init(game:Game,store:ArcadeStore) {
        self.game = game; self.store = store; _engine = State(initialValue:Engine(game))
    }
    private func save() {
        if started && !saved { store.record(game,score:engine.score,won:engine.won); saved = true }
    }
    private func reset() { engine = Engine(game); saved = false; started = true; paused = false; crown = 3; waitingForInput = game == .trail; turnedThisGesture = false }
    private func color(_ n: Int) -> Color {
        switch n { case 1:return Color.white.opacity(0.13); case 2:return store.accent; case 3:return .green; case 4:return .pink; case 5:return .indigo; case 6:return .yellow; default:return Color.white.opacity(0.055) }
    }
    var body: some View {
        Group {
            if !started {
                ScrollView {
                    VStack(spacing:8) {
                        Canvas { ctx,size in TacticalArt.draw(&ctx,size:size,e:engine,accent:store.accent) }
                            .frame(height:70).arcadeBoard(ArcadePalette.game(game))
                        Text(game.name).font(.system(size:19,weight:.black,design:.rounded)).multilineTextAlignment(.center)
                        Text(game.hint).font(.system(size:14)).multilineTextAlignment(.center)
                        Text("Rekord: \(store.records[game.rawValue] ?? 0)").font(.caption2).foregroundStyle(.secondary)
                        Button("Graj") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                    }
                }
            } else if engine.finished {
                VStack(spacing:8) {
                    ArcadeResult(title:engine.won ? "Super!" : "Koniec rundy",score:engine.score,won:engine.won,tint:store.accent,detail:"Rekord \(store.records[game.rawValue] ?? 0)")
                    Button("Jeszcze raz") { reset() }.buttonStyle(ArcadePrimary(tint:store.accent))
                }
            } else if paused {
                VStack(spacing:10) {
                    Text("Pauza").font(.headline)
                    Button("Wznów") { paused = false }
                    Button("Zakończ") { engine.end(); save() }
                }
            } else {
                VStack(spacing:3) {
                    HStack(spacing:4) {
                        Text("\(engine.score) pkt").foregroundStyle(store.accent)
                        Spacer(minLength:0)
                        if engine.timed { Text("\(max(0,(engine.durationTicks-engine.ticks+4)/5))s") }
                        if game != .merge && game != .trail && game != .blocks { Text("♥\(engine.lives)").foregroundStyle(.pink) }
                        Button { paused = true } label: { Image(systemName:"pause.fill").font(.system(size:16,weight:.bold)).frame(minWidth:36,minHeight:36) }.buttonStyle(.plain).accessibilityLabel("Pauza")
                    }.font(.system(size:13,weight:.bold,design:.monospaced)).arcadeHUD(store.accent)
                    playableBoard
                    if game != .trail && !engine.message.isEmpty { Text(engine.message).font(.system(size:13,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.8).fixedSize(horizontal:false,vertical:true) }
                }.frame(maxWidth:350,maxHeight:.infinity)
            }
        }
        .onReceive(timer) { _ in
            if started && !paused && !waitingForInput && !engine.finished && scenePhase == .active { engine.tick(); if engine.finished { save() } }
        }
        .onChange(of:scenePhase) { phase in if phase != .active && started && !engine.finished { paused = true } }
        .onDisappear { save() }
        .navigationTitle(started ? "" : game.name).arcadeGameplay(started && !paused && !engine.finished).arcadeScreen(ArcadePalette.game(game))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
    @ViewBuilder private var playableBoard: some View {
        #if os(watchOS)
        if engine.usesCrown {
            board.focusable().digitalCrownRotation($crown,from:0,through:Double(engine.size-1),by:1,sensitivity:.medium,isContinuous:false,isHapticFeedbackEnabled:false)
                .onChange(of:crown) { v in if !paused { engine.steer(Int(v.rounded())) } }
        } else { board }
        #else
        board
        #endif
    }
    private var board: some View {
        GeometryReader { proxy in
            Canvas { ctx,size in TacticalArt.draw(&ctx,size:size,e:engine,accent:store.accent) }
                .arcadeBoard(ArcadePalette.game(game))
                .overlay {
                    if waitingForInput { ArcadeStartHint(title:"Przesuń palcem, aby zacząć") }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0,coordinateSpace:.local)
                    .onChanged { v in
                        guard game == .trail, !turnedThisGesture else { return }
                        let dx = v.translation.width, dy = v.translation.height
                        if max(abs(dx),abs(dy)) >= 8 {
                            waitingForInput = false; turnedThisGesture = true
                            if abs(dx)>abs(dy) { engine.swipe(dx>0 ? 1 : -1,0) }
                            else { engine.swipe(0,dy>0 ? 1 : -1) }
                        }
                    }
                    .onEnded { v in
                        let alreadyTurned = turnedThisGesture; turnedThisGesture = false
                        guard !alreadyTurned else { return }
                        let dx = v.translation.width, dy = v.translation.height
                        waitingForInput = false
                        if (game == .trail || game == .merge) && max(abs(dx),abs(dy)) >= 8 {
                            if abs(dx)>abs(dy) { engine.swipe(dx>0 ? 1 : -1,0) } else { engine.swipe(0,dy>0 ? 1 : -1) }
                        } else if let p = PlayfieldGeometry.cell(v.location,in:proxy.size,count:engine.size) {
                            engine.tap(p)
                        }
                        if engine.finished { save() }
                    })
        }.arcadePlayfield()
    }
}
