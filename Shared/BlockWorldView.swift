import SwiftUI
import Combine

struct BlockWorldView: View {
    @ObservedObject var store: ArcadeStore
    @Environment(\.dismiss) private var dismiss
    @State private var world = BlockWorld.decode(UserDefaults.standard.data(forKey:"blockworld-v1")) ?? BlockWorld()
    @State private var mode: WorldMode = .move
    @State private var structure = WorldBuild.woodWall
    @State private var bag = false
    @State private var showHelp = true
    @State private var newWorld = false
    @State private var sessionStart = 0
    @State private var sessionSaved = false
    @State private var crown = 0.0
    @State private var queuedTarget:WorldPoint? = nil
    @State private var queuedMode:WorldMode = .mine
    @State private var queuedEnemyID:Int? = nil
    @State private var bagPage = 0
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every:0.25,on:.main,in:.common).autoconnect()
    private func persist() {
        if let data = world.encoded() { UserDefaults.standard.set(data,forKey:"blockworld-v1") }
    }
    private func saveSession() {
        persist()
        if !sessionSaved {
            let gained = max(0,world.score-sessionStart)
            if gained>0 { store.record(.blockcraft,score:gained,won:false) }
            sessionSaved = true
        }
    }
    private func tap(_ p:WorldPoint) {
        queuedTarget = nil; queuedEnemyID = nil; world.route.removeAll()
        if mode == .move {
            if world.enemies.contains(where:{$0.position==p}) { queue(p,.fight) }
            else {
                let object = world.tile(p).object
                if [.tree,.rock,.ore,.berries].contains(object) { queue(p,.mine) }
                else if object == .woodWall || object == .stoneWall { world.say("Plecak: Usuń blok") }
                else { world.move(to:p) }
            }
        } else if mode == .mine { queue(p,.mine) }
        else if mode == .fight { queue(p,.fight) }
        else { queue(p,.build) }
    }
    private func queue(_ p:WorldPoint,_ action:WorldMode) {
        guard world.inside(p) else { return }
        queuedTarget = p; queuedMode = action
        queuedEnemyID = action == .fight ? world.enemies.first(where:{$0.position==p})?.id : nil
        if !world.close(p) {
            if !world.approach(p) { queuedTarget = nil }
        } else { performQueued() }
    }
    private func performQueued() {
        guard var p = queuedTarget else { return }
        guard !world.dead else { queuedTarget = nil; return }
        if queuedMode == .fight {
            guard let enemy = world.enemies.first(where:{$0.id==queuedEnemyID}) else { queuedTarget = nil; return }
            if enemy.position != p { p = enemy.position; queuedTarget = p; if !world.close(p) { _ = world.approach(p) } }
        }
        guard world.close(p) else { if world.route.isEmpty { queuedTarget = nil }; return }
        switch queuedMode {
        case .mine:
            if world.tile(p).object == .clear { queuedTarget = nil; return }
            world.mine(p)
            if world.tile(p).object == .clear { queuedTarget = nil }
        case .fight:
            world.attack(p)
            if !world.enemies.contains(where:{$0.position==p}) { queuedTarget = nil }
        case .build: world.build(structure,at:p); queuedTarget = nil
        case .move: queuedTarget = nil
        }
    }
    var body: some View {
        Group {
            if showHelp {
                ScrollView {
                    VStack(spacing:8) {
                        Canvas { c,size in BlockWorldRenderer.draw(&c,size:size,world:world) }
                            .frame(height:68).arcadeBoard(.green)
                        Text("BLOCKCRAFT").font(.system(size:19,weight:.black,design:.rounded))
                        Text("Eksploruj świat 40×40. Zbieraj zasoby, wytwarzaj narzędzia i buduj schronienie.").font(.system(size:14)).multilineTextAlignment(.center)
                        Text("Auto: dotknij zasobu lub cienia. Postać podejdzie, wydobędzie lub zaatakuje. Wybierz Buduj, aby stawiać bloki.").font(.system(size:14)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button("Graj") { showHelp = false }.buttonStyle(ArcadePrimary(tint:.green))
                    }
                }
            } else if world.dead {
                VStack(spacing:8) {
                    ArcadeResult(title:"Koniec wyprawy",score:world.score,won:false,tint:.green,detail:"Dzień \(world.day)")
                    Button("Odrodź się") { world.respawn(); persist() }.buttonStyle(ArcadePrimary(tint:.green))
                }
            } else {
                VStack(spacing:3) {
                    HStack(spacing:3) {
                        Button { saveSession(); dismiss() } label: {
                            Image(systemName:"chevron.left").font(.system(size:15,weight:.bold)).frame(width:28,height:36)
                        }.buttonStyle(.plain).accessibilityLabel("Wróć")
                        VStack(alignment:.leading,spacing:1) {
                            Text((world.night ? "☾ " : "☀ ")+"Dzień \(world.day)").foregroundStyle(.yellow)
                            HStack(spacing:3) {
                                Text("♥\(world.health)").foregroundStyle(.pink)
                                Text("◈\(world.hunger)").foregroundStyle(.orange)
                            }
                        }.font(.system(size:12,weight:.bold)).lineLimit(1)
                        Spacer(minLength:0)
                        Button { queuedTarget = nil; world.route.removeAll(); bag = true } label: {
                            Image(systemName:"backpack.fill").font(.system(size:18,weight:.bold)).foregroundStyle(.green).frame(width:38,height:36)
                        }.buttonStyle(.plain).accessibilityLabel("Plecak")
                    }.arcadeHUD(.green)
                    worldMap
                        .overlay(alignment:.topLeading) {
                            if world.ticks < world.noticeUntil {
                                Text(world.status).font(.system(size:12,weight:.semibold)).lineLimit(1)
                                    .padding(3).background(.black.opacity(0.72),in:Capsule()).padding(3)
                                    .allowsHitTesting(false)
                            }
                        }
                    #if os(watchOS)
                    HStack(spacing:5) {
                        modeButton(.move,"Auto","figure.walk")
                        modeButton(.build,"Buduj","cube.fill")
                    }.fixedSize(horizontal:false,vertical:true)
                    #else
                    HStack(spacing:5) {
                        modeButton(.move,"Auto","figure.walk")
                        modeButton(.mine,"Kop","hammer.fill")
                        modeButton(.build,"Buduj","cube.fill")
                        modeButton(.fight,"Broń","scope")
                    }
                    #endif
                }.frame(maxWidth:380,maxHeight:.infinity)
            }
        }
        .navigationTitle(showHelp ? "BlockCraft" : "").arcadeGameplay(!showHelp && !world.dead).arcadeScreen(.green)
        .onAppear { sessionStart = world.score; sessionSaved = false }
        .onReceive(timer) { _ in
            if !showHelp && !bag && scenePhase == .active && !world.dead {
                world.tick()
                if world.ticks%2==0 { performQueued() }
                if world.ticks%20==0 || world.dead { persist() }
            }
        }
        .onChange(of:scenePhase) { phase in if phase != .active { persist() } }
        .onDisappear { saveSession() }
        .sheet(isPresented:$bag,onDismiss:{persist()}) {
            ScrollView {
                VStack(alignment:.leading,spacing:8) {
                    Text("Plecak").font(.headline)
                    Text("Drewno \(world.wood) • Kamień \(world.stone)\nRuda \(world.ore) • Jagody \(world.food)\nDeski \(world.planks) • Lampy \(world.lamps)")
                        .font(.system(size:13,weight:.medium))
                    HStack(spacing:4) {
                        Button("Craft") { bagPage = 0 }.tint(bagPage==0 ? .green : .gray)
                        Button("Buduj") { bagPage = 1 }.tint(bagPage==1 ? .green : .gray)
                    }.font(.system(size:13,weight:.bold))
                    if bagPage==0 {
                    Button("Zjedz jagody (+25)") { world.eat() }.disabled(world.food==0)
                    Text("Wytwarzanie").font(.caption.bold()).foregroundStyle(.green)
                    ForEach(WorldRecipe.allCases,id:\.rawValue) { recipe in
                        Button { world.craft(recipe) } label: {
                            VStack(alignment:.leading,spacing:1) {
                                Text(recipe.label).font(.system(size:14,weight:.bold))
                                Text(recipe.cost).font(.system(size:12)).foregroundStyle(.secondary)
                            }.frame(maxWidth:.infinity,minHeight:44,alignment:.leading)
                        }.disabled(!world.canCraft(recipe))
                    }
                    } else {
                    Text("Konstrukcja").font(.system(size:14,weight:.bold)).foregroundStyle(.green)
                    Button("Usuń blok") { mode = .mine; bag = false }.font(.system(size:14,weight:.bold))
                    ForEach(WorldBuild.allCases,id:\.rawValue) { b in
                        Button {
                            structure = b; mode = .build; crown = 1; bag = false
                        } label: {
                            VStack(alignment:.leading,spacing:1) {
                                Text((structure==b ? "✓ " : "")+b.label).font(.system(size:14,weight:.bold))
                                Text(b.cost).font(.system(size:12)).foregroundStyle(.secondary)
                            }.frame(maxWidth:.infinity,minHeight:44,alignment:.leading)
                        }
                    }
                    }
                    Text("Świat: \(world.placed) bloków • \(world.defeated) pokonanych cieni").font(.system(size:12))
                    Button("Zapisz i wróć") { persist(); bag = false }
                    Button("Nowy świat") { newWorld = true }.tint(.red)
                }
            }.padding(5)
                .confirmationDialog("Usunąć obecny świat?",isPresented:$newWorld,titleVisibility:.visible) {
                    Button("Nowy świat",role:.destructive) {
                        saveSession(); world = BlockWorld(); sessionStart = 0; sessionSaved = false; persist(); bag = false
                    }
                    Button("Anuluj",role:.cancel) {}
                }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
    private func modeButton(_ m:WorldMode,_ title:String,_ icon:String)->some View {
        Button {
            queuedTarget = nil; world.route.removeAll(); mode = m; crown = m == .build ? 1 : 0
            if m == .build && world.planks==0 && world.stone<2 && world.lamps==0 { bagPage = 1; bag = true }
        } label: {
            HStack(spacing:4) {
                Image(systemName:icon).font(.system(size:16,weight:.bold))
                Text(title).font(.system(size:13,weight:.bold)).lineLimit(1)
            }.frame(maxWidth:.infinity,minHeight:40).contentShape(Rectangle())
        }.buttonStyle(.plain).foregroundStyle((mode==m || (m == .move && mode == .mine)) ? Color.green : Color.white)
            .background(.black.opacity(0.83),in:RoundedRectangle(cornerRadius:9))
    }
    @ViewBuilder private var worldMap: some View {
        #if os(watchOS)
        map.focusable().digitalCrownRotation($crown,from:0,through:1,by:1,sensitivity:.medium,isContinuous:false,isHapticFeedbackEnabled:false)
            .onChange(of:crown) { v in queuedTarget = nil; world.route.removeAll(); mode = v>=0.5 ? .build : .move }
        #else
        map
        #endif
    }
    private var map: some View {
        GeometryReader { geo in
            Canvas { ctx,size in BlockWorldRenderer.draw(&ctx,size:size,world:world) }
                .arcadeBoard(.green)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:0).onEnded { v in
                    let p = BlockWorldRenderer.target(v.location,size:geo.size,world:world,building:mode == .build)
                    tap(p)
                })
        }.frame(maxWidth:.infinity,maxHeight:.infinity)
    }
}

enum BlockWorldRenderer {
    static var zoomDivisor:CGFloat {
        #if os(watchOS)
        return 3.6
        #else
        return 5.5
        #endif
    }
    static func projection(_ p:WorldPoint,size:CGSize,player:WorldPoint)->CGPoint {
        let w = min(size.width,size.height*1.30)/zoomDivisor,h = w*0.51
        let dx = CGFloat(p.x-player.x),dy = CGFloat(p.y-player.y)
        return CGPoint(x:size.width/2+(dx-dy)*w/2,y:size.height*0.51+(dx+dy)*h/2)
    }
    static func unproject(_ p:CGPoint,size:CGSize,player:WorldPoint)->WorldPoint {
        let w = max(1,min(size.width,size.height*1.30)/zoomDivisor),h = w*0.51
        let x = (p.x-size.width/2)/w,y = (p.y-size.height*0.51)/h
        return WorldPoint(x:player.x+Int((x+y).rounded()),y:player.y+Int((y-x).rounded()))
    }
    /// Raised objects are drawn above the center of their tile. Prefer the
    /// visible silhouette when mining or fighting; building uses the ground grid.
    static func target(_ point:CGPoint,size:CGSize,world:BlockWorld,building:Bool)->WorldPoint {
        let ground = unproject(point,size:size,player:world.player)
        guard !building else { return ground }
        let w = min(size.width,size.height*1.30)/zoomDivisor
        guard w>0 else { return ground }
        var best:WorldPoint? = nil
        var distance = CGFloat.infinity
        for dx in -7...7 { for dy in -7...7 {
            let p = world.player.moved(dx,dy)
            guard world.inside(p) else { continue }
            let object = world.tile(p).object
            let enemy = world.enemies.contains(where:{$0.position==p})
            if !enemy && ![WorldObject.tree,.rock,.ore,.berries,.woodWall,.stoneWall,.lantern].contains(object) { continue }
            let center = projection(p,size:size,player:world.player)
            let height:CGFloat = enemy ? 0.53 : object == .tree ? 0.76 : (object == .woodWall || object == .stoneWall) ? 0.65 : 0.32
            let lifted = CGPoint(x:center.x,y:center.y-w*height*0.52)
            let x = abs(point.x-lifted.x), y = abs(point.y-lifted.y)
            let reach = w*(height*0.52+0.12)
            if x<w*0.34 && y<reach {
                let d = hypot(x,y*0.75)
                if d<distance { best=p; distance=d }
            }
        }}
        return best ?? ground
    }
    static func poly(_ pts:[CGPoint])->Path {
        Path { p in if let first = pts.first { p.move(to:first); for q in pts.dropFirst() { p.addLine(to:q) }; p.closeSubpath() } }
    }
    static func diamond(_ c:CGPoint,_ w:CGFloat,_ h:CGFloat)->[CGPoint] {
        [CGPoint(x:c.x,y:c.y-h/2),CGPoint(x:c.x+w/2,y:c.y),CGPoint(x:c.x,y:c.y+h/2),CGPoint(x:c.x-w/2,y:c.y)]
    }
    static func fill(_ ctx:inout GraphicsContext,_ pts:[CGPoint],_ color:Color) { ctx.fill(poly(pts),with:.color(color)) }
    static func cube(_ ctx:inout GraphicsContext,base:CGPoint,w:CGFloat,h:CGFloat,depth:CGFloat,top:Color,left:Color,right:Color) {
        let t = diamond(CGPoint(x:base.x,y:base.y-depth),w,h)
        let b = diamond(base,w,h)
        fill(&ctx,[t[3],t[2],b[2],b[3]],left)
        fill(&ctx,[t[2],t[1],b[1],b[2]],right)
        fill(&ctx,t,top)
        ctx.stroke(poly(t),with:.color(.white.opacity(0.17)),lineWidth:0.5)
        ctx.stroke(poly([t[2],b[2]]),with:.color(.black.opacity(0.22)),lineWidth:0.45)
    }
    static func circle(_ ctx:inout GraphicsContext,_ p:CGPoint,_ r:CGFloat,_ color:Color) {
        ctx.fill(Path(ellipseIn:CGRect(x:p.x-r,y:p.y-r,width:r*2,height:r*2)),with:.color(color))
    }
    static func draw(_ ctx:inout GraphicsContext,size:CGSize,world:BlockWorld) {
        let w = min(size.width,size.height*1.30)/zoomDivisor,h = w*0.51
        let area = CGRect(origin:.zero,size:size)
        ctx.fill(Path(area),with:.linearGradient(Gradient(colors:[Color(red:0.18,green:0.32,blue:0.39),Color(red:0.045,green:0.085,blue:0.13)]),startPoint:.zero,endPoint:CGPoint(x:0,y:size.height)))
        let range = (-7...7)
        var points: [WorldPoint] = []
        for dy in range { for dx in range {
            let p = world.player.moved(dx,dy)
            if world.inside(p) { points.append(p) }
        }}
        points.sort { a,b in a.x+a.y == b.x+b.y ? a.x<b.x : a.x+a.y<b.x+b.y }
        for p in points {
            let center = projection(p,size:size,player:world.player)
            if !area.insetBy(dx:-w,dy:-w*2).contains(center) { continue }
            let tile = world.tile(p)
            let variation = Double(world.noise(p,2)%12)/100
            let ground: Color
            switch tile.ground {
            case .grass: ground = Color(red:0.22+variation,green:0.48+variation,blue:0.22+variation/2)
            case .sand: ground = Color(red:0.71+variation,green:0.57+variation,blue:0.32)
            case .water: ground = Color(red:0.12,green:0.36+variation,blue:0.56+variation)
            case .earth: ground = Color(red:0.46+variation,green:0.33,blue:0.20)
            }
            let corners = diamond(center,w+0.3,h+0.3)
            fill(&ctx,corners,ground)
            ctx.stroke(poly(corners),with:.color(.black.opacity(0.13)),lineWidth:0.5)
            if tile.ground == .water {
                let offset=CGFloat(sin(Double(world.ticks)*0.15+Double(p.x+p.y)))*w*0.06
                let q=CGPoint(x:center.x-w*0.14+offset,y:center.y)
                ctx.fill(Path(CGRect(x:q.x,y:q.y,width:w*0.28,height:0.8)),with:.color(.cyan.opacity(0.48)))
            } else if tile.ground == .grass && tile.object == .clear && world.noise(p,3)%5==0 {
                let q=CGPoint(x:center.x+w*0.12,y:center.y-h*0.08)
                circle(&ctx,q,w*0.035,.green.opacity(0.55))
                if world.noise(p,3)%2==0 {circle(&ctx,CGPoint(x:q.x+w*0.10,y:q.y+h*0.12),w*0.035,.yellow.opacity(0.65))}
            }
            switch tile.object {
            case .tree:
                fill(&ctx,diamond(CGPoint(x:center.x+w*0.08,y:center.y+h*0.12),w*0.72,h*0.64),.black.opacity(0.22))
                cube(&ctx,base:center,w:w*0.21,h:h*0.27,depth:w*0.37,top:.brown,left:Color(red:0.30,green:0.19,blue:0.12),right:.brown)
                cube(&ctx,base:CGPoint(x:center.x,y:center.y-w*0.28),w:w*0.69,h:h*0.75,depth:w*0.47,top:Color(red:0.33,green:0.66,blue:0.27),left:Color(red:0.13,green:0.37,blue:0.17),right:Color(red:0.20,green:0.48,blue:0.22))
                fill(&ctx,diamond(CGPoint(x:center.x,y:center.y-w*0.76),w*0.39,h*0.40),Color(red:0.45,green:0.73,blue:0.35))
            case .rock,.ore:
                fill(&ctx,diamond(CGPoint(x:center.x+w*0.06,y:center.y+h*0.08),w*0.68,h*0.64),.black.opacity(0.18))
                cube(&ctx,base:center,w:w*0.63,h:h*0.68,depth:w*0.32,top:.gray.opacity(0.95),left:Color(red:0.26,green:0.29,blue:0.32),right:Color(red:0.43,green:0.45,blue:0.48))
                if tile.object == .ore {
                    for dx in [-0.13,0.12] { circle(&ctx,CGPoint(x:center.x+w*dx,y:center.y-w*0.31),w*0.065,.yellow) }
                }
            case .berries:
                cube(&ctx,base:center,w:w*0.54,h:h*0.63,depth:w*0.21,top:.green,left:Color(red:0.18,green:0.38,blue:0.21),right:Color(red:0.23,green:0.47,blue:0.21))
                for dx in [-0.14,0.0,0.13] { circle(&ctx,CGPoint(x:center.x+w*dx,y:center.y-w*0.21),w*0.055,.pink) }
            case .woodWall,.stoneWall:
                let wooden = tile.object == .woodWall
                cube(&ctx,base:center,w:w*0.96,h:h*0.95,depth:w*0.65,top:wooden ? Color(red:0.69,green:0.47,blue:0.26) : .gray,left:wooden ? .brown : Color(red:0.30,green:0.33,blue:0.36),right:wooden ? Color(red:0.51,green:0.32,blue:0.20) : .gray.opacity(0.8))
            case .woodFloor:
                fill(&ctx,diamond(center,w*0.98,h*0.98),Color(red:0.65,green:0.44,blue:0.23))
                let a=CGPoint(x:center.x-w*0.34,y:center.y+h*0.16),b=CGPoint(x:center.x+w*0.16,y:center.y-h*0.34)
                let path=Path {p in p.move(to:a);p.addLine(to:b)}
                ctx.stroke(path,with:.color(.brown.opacity(0.7)),lineWidth:0.6)
                ctx.stroke(poly(diamond(center,w*0.84,h*0.84)),with:.color(.brown),lineWidth:1)
            case .lantern:
                circle(&ctx,center,w*0.47,.yellow.opacity(0.18))
                cube(&ctx,base:center,w:w*0.17,h:h*0.2,depth:w*0.25,top:.brown,left:.brown,right:.brown)
                circle(&ctx,CGPoint(x:center.x,y:center.y-w*0.27),w*0.10,.yellow)
            case .clear: break
            }
            if tile.hits>0 { circle(&ctx,CGPoint(x:center.x+w*0.28,y:center.y-w*0.35),2,.white) }
            if world.route.first==p { circle(&ctx,center,w*0.09,.cyan.opacity(0.8)) }
            if world.swingTarget==p && world.ticks<world.swingUntil {
                ctx.stroke(poly(diamond(center,w,h)),with:.color(.yellow),lineWidth:1.6)
            }
            if let e = world.enemies.first(where:{$0.position==p}) {
                cube(&ctx,base:center,w:w*0.37,h:h*0.45,depth:w*0.53,top:Color(red:0.50,green:0.32,blue:0.58),left:Color(red:0.23,green:0.15,blue:0.30),right:Color(red:0.34,green:0.22,blue:0.42))
                circle(&ctx,CGPoint(x:center.x-w*0.08,y:center.y-w*0.36),w*0.035,.pink)
                circle(&ctx,CGPoint(x:center.x+w*0.08,y:center.y-w*0.36),w*0.035,.pink)
                ctx.fill(Path(CGRect(x:center.x-w*0.17,y:center.y-w*0.68,width:w*0.34*CGFloat(e.hp)/3,height:2)),with:.color(.pink))
            }
            if world.player==p {
                fill(&ctx,diamond(CGPoint(x:center.x+w*0.03,y:center.y+h*0.08),w*0.48,h*0.42),.black.opacity(0.32))
                cube(&ctx,base:center,w:w*0.29,h:h*0.4,depth:w*0.34,top:.cyan,left:Color(red:0.08,green:0.38,blue:0.48),right:Color(red:0.13,green:0.66,blue:0.73))
                cube(&ctx,base:CGPoint(x:center.x,y:center.y-w*0.33),w:w*0.26,h:h*0.31,depth:w*0.20,top:Color(red:0.89,green:0.67,blue:0.46),left:Color(red:0.64,green:0.44,blue:0.27),right:Color(red:0.78,green:0.54,blue:0.36))
                circle(&ctx,CGPoint(x:center.x,y:center.y-w*0.63),w*0.045,.white)
            }
            if world.night && !world.lit(p) { fill(&ctx,corners,Color(red:0.04,green:0.07,blue:0.22).opacity(0.33)) }
        }
        if world.hurtCooldown>0 { ctx.stroke(Path(roundedRect:area.insetBy(dx:2,dy:2),cornerRadius:9),with:.color(.red.opacity(0.65)),lineWidth:3) }
    }
}
