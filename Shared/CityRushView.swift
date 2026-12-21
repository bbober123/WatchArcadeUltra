import SwiftUI
import Combine

struct CityRushView: View {
    @ObservedObject var store: ArcadeStore
    @State private var engine = CityEngine()
    @State private var started = false
    @State private var introTick = 0
    @AppStorage("city-intro-seen") private var introSeen = false
    @State private var replayIntro = false
    @AppStorage("city-eco-render") private var eco = true
    @State private var paused = false
    @State private var saved = false
    @State private var crown = 0.0
    @State private var lastCrown = 0.0
    @State private var contextChoice = false
    @Environment(\.scenePhase) private var scenePhase
    private var showIntro:Bool { !introSeen || replayIntro }
    private var renderSteps:Int {
        #if os(watchOS)
        return eco ? 2 : 1
        #else
        return 1
        #endif
    }
    private var clockMode:Int {
        guard scenePhase == .active else { return 0 }
        if showIntro { return 10+renderSteps }
        if started && !paused && !engine.finished && !contextChoice { return 20+renderSteps }
        return 0
    }
    private func finishIntro() { introSeen = true; replayIntro = false; introTick = 0 }
    @MainActor private func clock(_ mode:Int) async {
        guard mode != 0 else { return }
        let steps = mode%10
        while !Task.isCancelled {
            do { try await Task.sleep(nanoseconds:UInt64(steps)*50_000_000) } catch { return }
            guard !Task.isCancelled,clockMode==mode else { return }
            if mode<20 {
                introTick += steps
                if introTick>=112 { finishIntro(); return }
            } else {
                var next = engine
                next.advance(frames:steps)
                engine = next // one render for one or two simulation updates
                if engine.finished { save(); return }
            }
        }
    }
    private func save() {
        if started && !saved { store.record(.city,score:engine.score,won:engine.won); saved = true }
    }
    private func reset() { engine = CityEngine(); started = true; paused = false; saved = false }
    var body: some View {
        Group {
            if showIntro {
                CityIntroView(progress:Double(introTick)/112.0) { finishIntro() }
            } else if !started {
                ScrollView {
                    VStack(spacing:8) {
                        Canvas {c,size in CityRenderer.draw(&c,size:size,engine:engine)}
                            .frame(height:68).arcadeBoard(.orange)
                        Text("CITY RUSH").font(.system(size:20,weight:.black,design:.rounded))
                        Text("Dotknij mapy, by skręcić. Korona zmienia kierunek. Przycisk akcji dostosowuje się do sytuacji.").font(.system(size:14)).multilineTextAlignment(.center)
                        Button("W drogę") { reset() }.buttonStyle(ArcadePrimary(tint:.yellow))
                        #if os(watchOS)
                        Toggle("Oszczędny obraz",isOn:$eco).font(.system(size:13))
                        #endif
                        Button("Obejrzyj intro") { introTick = 0; replayIntro = true }.font(.system(size:13))
                    }
                }
            } else if engine.finished {
                VStack(spacing:8) {
                    ArcadeResult(title:engine.won ? "Misje zakończone!" : "Koniec jazdy",score:engine.score,won:engine.won,tint:.yellow,detail:"Dostawy \(engine.deliveries)/5")
                    Button("Jedź ponownie") { reset() }.buttonStyle(ArcadePrimary(tint:.yellow))
                }
            } else if paused {
                VStack {
                    Text("Pauza").font(.headline)
                    Text("\(engine.score) pkt • Dostawy \(engine.deliveries)/5").font(.system(size:13))
                    #if os(watchOS)
                    Toggle("Oszczędny obraz",isOn:$eco).font(.system(size:13))
                    #endif
                    Button("Wznów") { paused = false }
                    Button("Zakończ") { engine.end(); save() }
                }
            } else {
                ZStack {
                    cityBoard
                    VStack(spacing:3) {
                        HStack(alignment:.top,spacing:4) {
                            VStack(alignment:.leading,spacing:2) {
                                Text("\(engine.score) pkt").foregroundStyle(.yellow)
                                HStack(spacing:3) {
                                    Text("♥\(engine.health)").foregroundStyle(.pink)
                                    Text(String(repeating:"★",count:engine.wanted)).foregroundStyle(.orange)
                                }
                            }.font(.system(size:13,weight:.heavy,design:.rounded))
                            .padding(5).background(.black.opacity(0.75),in:RoundedRectangle(cornerRadius:7))
                            Spacer(minLength:0)
                            Button { paused = true } label: {
                                Image(systemName:"pause.fill").font(.system(size:17,weight:.bold)).frame(width:44,height:44)
                            }.buttonStyle(.plain).background(.black.opacity(0.75),in:RoundedRectangle(cornerRadius:10)).accessibilityLabel("Pauza")
                        }
                        Spacer(minLength:6)
                        HStack(spacing:4) {
                            if !engine.interior {
                                Image(systemName:engine.cargo ? "location.fill" : "shippingbox.fill")
                                Text("\(engine.distance)m")
                            }
                            if engine.hintTicks>0 { Text(engine.hint).lineLimit(1) }
                            else if engine.interior { Text(engine.lootAvailable ? "Zapasy" : "Wyjście") }
                        }.font(.system(size:13,weight:.bold)).foregroundStyle(.yellow)
                        .padding(.horizontal,6).padding(.vertical,3)
                        .background(.black.opacity(0.76),in:Capsule())
                        HStack(spacing:4) {
                            action(engine.braking ? "play.fill" : "stop.fill",engine.braking ? "Rusz" : "Stop",.white) { engine.braking.toggle() }
                            if !engine.onFoot {
                                action("bolt.fill","\(Int(engine.boost))",.yellow) { engine.nitro() }
                                action("figure.walk","Wyjdź",.cyan) { engine.toggleVehicle() }
                            } else {
                                let door = engine.interior || engine.nearestDoor != nil
                                action(door ? "door.left.hand.open" : "car.fill",door ? "Drzwi" : "Auto",door || engine.nearCar ? .green : .white) {
                                    if door && engine.nearCar { contextChoice = true; engine.braking = true }
                                    else if door { engine.interactDoor() } else { engine.toggleVehicle() }
                                }
                                action("scope","\(engine.ammo)",.orange) { engine.fire() }
                            }
                        }
                    }.padding(3)
                }.frame(maxWidth:380,maxHeight:.infinity)
            }
        }.navigationTitle(started ? "" : "City Rush").arcadeScreen(.orange)
        .task(id:clockMode) { await clock(clockMode) }
        .confirmationDialog("Wybierz akcję",isPresented:$contextChoice,titleVisibility:.visible) {
            Button("Wejdź do budynku") { engine.interactDoor() }
            Button("Wsiądź do auta") { engine.toggleVehicle() }
            Button("Anuluj",role:.cancel) {}
        }
        .onChange(of:scenePhase) { phase in if phase != .active && started && !engine.finished { paused = true } }
        .onDisappear { save() }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
    private func action(_ icon: String,_ label: String,_ tint: Color,perform: @escaping ()->Void) -> some View {
        Button(action:perform) {
            VStack(spacing:1) {
                Image(systemName:icon).font(.system(size:16,weight:.bold))
                Text(label).font(.system(size:12,weight:.semibold)).lineLimit(1).minimumScaleFactor(0.9)
            }.frame(maxWidth:.infinity,minHeight:44)
        }.buttonStyle(.plain)
        .foregroundStyle(tint)
        .background(.black.opacity(0.84),in:RoundedRectangle(cornerRadius:9))
        .accessibilityLabel(label)
    }
    @ViewBuilder private var cityBoard: some View {
        #if os(watchOS)
        map.focusable().digitalCrownRotation($crown,from:-10000,through:10000,by:1,sensitivity:.medium,isContinuous:true,isHapticFeedbackEnabled:false)
            .onChange(of:crown) { v in let d = v-lastCrown; lastCrown = v; engine.turn(d*0.19) }
        #else
        map
        #endif
    }
    private var map: some View {
        GeometryReader { geo in
            Canvas { context,size in
                CityRenderer.draw(&context,size:size,engine:engine)
            }
            .arcadeBoard(.orange)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0).onChanged { v in
                let dx = Double(v.location.x-geo.size.width/2), dy = Double(v.location.y-geo.size.height/2)
                if hypot(dx,dy)>8 { engine.steer(atan2(dy,dx)) }
            })
        }.frame(maxWidth:.infinity,maxHeight:.infinity)
    }
}

enum CityRenderer {
    static let grass = Color(red:0.15,green:0.30,blue:0.24)
    static let road = Color(red:0.12,green:0.16,blue:0.22)
    static let sidewalk = Color(red:0.40,green:0.43,blue:0.40)
    static let roof = [Color(red:0.50,green:0.35,blue:0.28),Color(red:0.40,green:0.48,blue:0.56),Color(red:0.61,green:0.49,blue:0.33)]
    static func rect(_ ctx: inout GraphicsContext,_ r: CGRect,_ c: Color,_ radius: CGFloat = 0) {
        ctx.fill(radius>0 ? Path(roundedRect:r,cornerRadius:radius) : Path(r),with:.color(c))
    }
    static func circle(_ ctx: inout GraphicsContext,_ x: CGFloat,_ y: CGFloat,_ r: CGFloat,_ c: Color) {
        ctx.fill(Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2)),with:.color(c))
    }
    static func draw(_ ctx: inout GraphicsContext,size:CGSize,engine e:CityEngine) {
        if e.interior { drawInterior(&ctx,size:size,engine:e); return }
        let scale = min(size.width,size.height)/(e.onFoot ? 170 : 220)
        let cx = size.width/2, cy = size.height/2
        let origin = CGPoint(x:cx-CGFloat(e.player.x)*scale,y:cy-CGFloat(e.player.y)*scale)
        func pt(_ p: CityPoint) -> CGPoint { CGPoint(x:origin.x+CGFloat(p.x)*scale,y:origin.y+CGFloat(p.y)*scale) }
        func wr(_ x:Double,_ y:Double,_ w:Double,_ h:Double) -> CGRect {
            CGRect(x:origin.x+CGFloat(x)*scale,y:origin.y+CGFloat(y)*scale,width:CGFloat(w)*scale,height:CGFloat(h)*scale)
        }
        rect(&ctx,CGRect(origin:.zero,size:size),grass)
        for k in 0...6 {
            let d = Double(k)*160
            rect(&ctx,wr(d-28,0,56,960),road)
            rect(&ctx,wr(0,d-28,960,56),road)
            rect(&ctx,wr(d-27,0,1.3,960),.white.opacity(0.13))
            rect(&ctx,wr(0,d-27,960,1.3),.white.opacity(0.13))
        }
        for x in 0..<6 { for y in 0..<6 {
            let bx = Double(x)*160, by = Double(y)*160
            let block = wr(bx+28,by+28,104,104)
            if !block.intersects(CGRect(origin:.zero,size:size)) { continue }
            rect(&ctx,block,sidewalk,3*scale)
            if (x+y)%5==0 {
                rect(&ctx,wr(bx+34,by+34,92,92),grass,3*scale)
                rect(&ctx,wr(bx+74,by+38,10,84),.white.opacity(0.14),2*scale)
                rect(&ctx,wr(bx+38,by+74,84,10),.white.opacity(0.14),2*scale)
                for (dx,dy) in [(45.0,45.0),(112,51),(47,112),(110,108),(79,74)] {
                    let p = pt(CityPoint(x:bx+dx,y:by+dy))
                    circle(&ctx,p.x+2*scale,p.y+3*scale,8*scale,.black.opacity(0.35))
                    circle(&ctx,p.x,p.y,7*scale,Color(red:0.17,green:0.44,blue:0.25))
                    circle(&ctx,p.x-1.6*scale,p.y-2*scale,4.6*scale,Color(red:0.33,green:0.62,blue:0.34))
                }
            } else {
                let col = roof[(x+2*y)%roof.count]
                rect(&ctx,wr(bx+45,by+44,77,74),.black.opacity(0.32),3*scale)
                let rooftop=wr(bx+39,by+38,77,74)
                ctx.fill(Path(roundedRect:rooftop,cornerRadius:3*scale),with:.linearGradient(Gradient(colors:[col,col.opacity(0.90),.black.opacity(0.72)]),startPoint:CGPoint(x:rooftop.minX,y:rooftop.minY),endPoint:CGPoint(x:rooftop.maxX,y:rooftop.maxY)))
                rect(&ctx,wr(bx+39,by+38,77,3),.white.opacity(0.28),1*scale)
                rect(&ctx,wr(bx+112,by+42,4,70),.black.opacity(0.42),1*scale)
                ctx.stroke(Path(roundedRect:wr(bx+42,by+41,71,68),cornerRadius:2*scale),with:.color(.white.opacity(0.22)),lineWidth:1*scale)
                rect(&ctx,wr(bx+72,by+62,17,14),.black.opacity(0.26),1*scale)
                rect(&ctx,wr(bx+74,by+64,13,10),.gray.opacity(0.65),1*scale)
                for q in 0..<3 {
                    rect(&ctx,wr(bx+48+Double(q)*20,by+93,10,5),.black.opacity(0.38),1*scale)
                    rect(&ctx,wr(bx+49+Double(q)*20,by+93,8,2),.cyan.opacity(0.22),1*scale)
                }
                for q in 0..<3 { rect(&ctx,wr(bx+48+Double(q)*21,by+45,12,4),.white.opacity(0.28)) }
                rect(&ctx,wr(bx+71,by+108,12,11),Color(red:0.14,green:0.15,blue:0.16),1*scale)
                rect(&ctx,wr(bx+72,by+115,10,3),.green.opacity(0.85))
            }
            // Crosswalks, street edge markings and dashed center lines.
            for j in 0..<4 {
                let shift = Double(j)*10
                rect(&ctx,wr(bx+35+shift,by-19,4,38),.white.opacity(j%2==0 ? 0.35 : 0.16))
                rect(&ctx,wr(bx-19,by+35+shift,38,4),.white.opacity(j%2==0 ? 0.35 : 0.16))
            }
            for j in 0..<4 {
                let s = 79+Double(j)*12
                rect(&ctx,wr(bx+s,by-1,7,2),.yellow.opacity(0.5))
                rect(&ctx,wr(bx-1,by+s,2,7),.yellow.opacity(0.5))
            }
        }}
        let target = pt(e.objective)
        let marker = CGPoint(x:min(max(10,target.x),size.width-10),y:min(max(10,target.y),size.height-10))
        let pulse=CGFloat(10+2*sin(Double(e.time)*0.12))
        ctx.stroke(Path(ellipseIn:CGRect(x:marker.x-pulse,y:marker.y-pulse,width:pulse*2,height:pulse*2)),with:.color((e.cargo ? Color.green : Color.yellow).opacity(0.45)),lineWidth:1)
        circle(&ctx,marker.x,marker.y,9,.black.opacity(0.6))
        circle(&ctx,marker.x,marker.y,6,e.cargo ? .green : .yellow)
        ctx.draw(Text(e.cargo ? "H" : "◆").font(.system(size:8,weight:.black)).foregroundColor(.black),at:marker)
        let visible = CGRect(origin:.zero,size:size).insetBy(dx:-18,dy:-18)
        for car in e.traffic where visible.contains(pt(car.position)) {
            let colors: [Color] = [.orange,.white,.blue]
            drawCar(ctx,at:pt(car.position),angle:car.angle,scale:scale,color:colors[car.color%3],police:false,flash:false)
        }
        if e.wanted>0 { for car in e.police.prefix(min(e.wanted,2)) where visible.contains(pt(car.position)) {
            drawCar(ctx,at:pt(car.position),angle:car.angle,scale:scale,color:.white,police:true,flash:e.time%10<5)
        }}
        if e.onFoot {
            if visible.contains(pt(e.parkedCar)) { drawCar(ctx,at:pt(e.parkedCar),angle:e.parkedHeading,scale:scale,color:.cyan,police:false,flash:false) }
            drawPerson(ctx,at:CGPoint(x:cx,y:cy),angle:e.heading,scale:scale,color:.cyan)
        } else {
            drawCar(ctx,at:CGPoint(x:cx,y:cy),angle:e.heading,scale:scale,color:.cyan,police:false,flash:false)
        }
        for shot in e.shots { let p = pt(shot.position); circle(&ctx,p.x,p.y,2.1*scale,.yellow) }
        if e.cooldown>0 { circle(&ctx,cx,cy,14*scale,.red.opacity(0.13)) }
        if e.boostTicks>0 {
            let tail = CGPoint(x:cx-CGFloat(cos(e.heading))*13*scale,y:cy-CGFloat(sin(e.heading))*13*scale)
            circle(&ctx,tail.x,tail.y,3*scale,.orange)
        }
    }
    static func drawPerson(_ ctx:GraphicsContext,at p:CGPoint,angle:Double,scale:CGFloat,color:Color) {
        var c = ctx
        c.translateBy(x:p.x,y:p.y); c.rotate(by:.radians(angle)); c.scaleBy(x:scale,y:scale)
        rect(&c,CGRect(x:-6,y:-4,width:12,height:8),.black.opacity(0.3),3)
        rect(&c,CGRect(x:-5,y:-3,width:8,height:6),color,2)
        circle(&c,2,0,3,Color(red:1,green:0.75,blue:0.52))
        rect(&c,CGRect(x:3,y:2,width:7,height:2),.white.opacity(0.85),1)
    }
    static func drawInterior(_ ctx:inout GraphicsContext,size:CGSize,engine e:CityEngine) {
        let scale = min(size.width,size.height)/170
        let cx = size.width/2, cy = size.height/2
        let origin = CGPoint(x:cx-CGFloat(e.player.x)*scale,y:cy-CGFloat(e.player.y)*scale)
        func pt(_ p:CityPoint)->CGPoint { CGPoint(x:origin.x+CGFloat(p.x)*scale,y:origin.y+CGFloat(p.y)*scale) }
        func wr(_ x:Double,_ y:Double,_ w:Double,_ h:Double)->CGRect {
            CGRect(x:origin.x+CGFloat(x)*scale,y:origin.y+CGFloat(y)*scale,width:CGFloat(w)*scale,height:CGFloat(h)*scale)
        }
        rect(&ctx,CGRect(origin:.zero,size:size),Color(red:0.08,green:0.10,blue:0.13))
        rect(&ctx,wr(8,8,204,204),Color(red:0.57,green:0.47,blue:0.36),4*scale)
        for i in 0..<10 { for j in 0..<10 {
            rect(&ctx,wr(12+Double(i)*19.6,12+Double(j)*19.6,19,19),.black.opacity((i+j)%2==0 ? 0.045 : 0.1))
        }}
        rect(&ctx,wr(8,8,204,5),.white.opacity(0.4)); rect(&ctx,wr(8,8,5,204),.black.opacity(0.5))
        rect(&ctx,wr(207,8,5,204),.black.opacity(0.5)); rect(&ctx,wr(8,207,204,5),.black.opacity(0.5))
        for x in [26.0,137.0] {
            rect(&ctx,wr(x,30,53,30),Color(red:0.20,green:0.24,blue:0.29),3*scale)
            rect(&ctx,wr(x+3,33,47,5),.white.opacity(0.3),1*scale)
            for i in 0..<4 { rect(&ctx,wr(x+4+Double(i)*12,40,9,10),i%2==0 ? .orange : .blue,1*scale) }
        }
        rect(&ctx,wr(93,201,34,10),.green.opacity(0.85),2*scale)
        let exit = pt(CityPoint(x:110,y:190)); circle(&ctx,exit.x,exit.y,7*scale,.green.opacity(0.85))
        ctx.draw(Text("↧").font(.system(size:8,weight:.black)).foregroundColor(.black),at:exit)
        if e.lootAvailable {
            let item = pt(CityPoint(x:110,y:45))
            rect(&ctx,CGRect(x:item.x-9*scale,y:item.y-7*scale,width:18*scale,height:14*scale),.yellow,2*scale)
            ctx.draw(Text("+").font(.system(size:10,weight:.black)).foregroundColor(.black),at:item)
        }
        for drone in e.drones {
            let p = pt(drone); circle(&ctx,p.x,p.y,7*scale,.red); circle(&ctx,p.x,p.y,3*scale,.white)
        }
        for shot in e.shots { let p = pt(shot.position); circle(&ctx,p.x,p.y,2*scale,.yellow) }
        drawPerson(ctx,at:CGPoint(x:cx,y:cy),angle:e.heading,scale:scale,color:.cyan)
    }
    static func drawCar(_ ctx:GraphicsContext,at p:CGPoint,angle:Double,scale:CGFloat,color:Color,police:Bool,flash:Bool) {
        var c = ctx
        c.translateBy(x:p.x,y:p.y); c.rotate(by:.radians(angle)); c.scaleBy(x:scale,y:scale)
        rect(&c,CGRect(x:-10,y:-6,width:22,height:13),.black.opacity(0.45),3)
        for x in [-7.0,6.0] { for y in [-7.0,5.0] { rect(&c,CGRect(x:x,y:y,width:5,height:3),.black,1) } }
        rect(&c,CGRect(x:-10,y:-5,width:21,height:10),color,2.4)
        rect(&c,CGRect(x:-8,y:-4.3,width:16,height:1.0),.white.opacity(0.48),0.4)
        rect(&c,CGRect(x:-8,y:3.3,width:16,height:0.8),.black.opacity(0.3),0.4)
        rect(&c,CGRect(x:-3,y:-4,width:7,height:8),Color(red:0.08,green:0.17,blue:0.22),1)
        rect(&c,CGRect(x:1.5,y:-3.4,width:1.2,height:6.8),.cyan.opacity(0.52),0.4)
        rect(&c,CGRect(x:-7.7,y:-3,width:3,height:6),.black.opacity(0.25),0.6)
        rect(&c,CGRect(x:7,y:-4,width:2,height:2),.yellow,0.5)
        rect(&c,CGRect(x:7,y:2,width:2,height:2),.yellow,0.5)
        rect(&c,CGRect(x:-10,y:-4,width:2,height:2),.red,0.5)
        rect(&c,CGRect(x:-10,y:2,width:2,height:2),.red,0.5)
        if police {
            rect(&c,CGRect(x:-2,y:-5,width:3,height:5),flash ? .red : .blue)
            rect(&c,CGRect(x:-2,y:0,width:3,height:5),flash ? .blue : .red)
        }
    }
}
