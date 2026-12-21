import SwiftUI
import Combine
import CoreMotion
import AVFoundation
#if os(watchOS)
import WatchKit
#endif

final class LabMotion: ObservableObject {
    @Published var status = "Wyłączone"
    private let manager=CMMotionManager()
    private var detector=LabGestureDetector()
    func start(_ callback:@escaping (LabGesture)->Void) {
        stop()
        guard manager.isDeviceMotionAvailable else { status="Brak czujnika";return }
        detector=LabGestureDetector();status="Kalibracja…"
        manager.deviceMotionUpdateInterval=0.1
        manager.startDeviceMotionUpdates(to:.main) { [weak self] motion,error in
            guard let self=self else {return}
            if error != nil {self.stop();self.status="Gest niedostępny";return}
            guard let roll=motion?.attitude.roll else {return}
            let event=self.detector.input(roll)
            if self.detector.neutral != nil && self.status != "Gotowe" {self.status="Gotowe"}
            if let event=event {callback(event)}
        }
    }
    func stop() {manager.stopDeviceMotionUpdates();status="Wyłączone"}
    deinit {manager.stopDeviceMotionUpdates()}
}
final class LabAudio: ObservableObject {
    private var player:AVAudioPlayer?
    func stop() {player?.stop()}
    // Procedural, non-realistic electronic chirps; no recordings or copyrighted assets.
    func play(_ device:LabDevice,recharge:Bool=false) {
        stop()
        let rate=16000
        let length=recharge ? 4000 : 2400+device.index*420
        var data=Data()
        func ascii(_ s:String) {data.append(contentsOf:s.utf8)}
        func u32(_ n:Int) {for k in 0..<4 {data.append(UInt8(truncatingIfNeeded:n >> (k*8)))}}
        func u16(_ n:Int) {data.append(UInt8(truncatingIfNeeded:n));data.append(UInt8(truncatingIfNeeded:n>>8))}
        ascii("RIFF");u32(36+length*2);ascii("WAVEfmt ");u32(16);u16(1);u16(1);u32(rate);u32(rate*2);u16(2);u16(16);ascii("data");u32(length*2)
        for i in 0..<length {
            let t=Double(i)/Double(rate),p=Double(i)/Double(length)
            let f=Double(190+device.index*85),sweep=recharge ? 1000.0 : -180.0
            let phase=2*Double.pi*(f*t+sweep*t*t)
            let envelope=min(1,p*22)*pow(1-p,2)
            let sample=(sin(phase)+0.23*sin(phase*2.7))*envelope*4500
            u16(Int(sample))
        }
        do { let p=try AVAudioPlayer(data:data);p.volume=0.5;player=p;p.play() }
        catch { player=nil }
    }
}

struct WristLabView:View {
    @State private var engine=LabEngine()
    @StateObject private var motion=LabMotion()
    @StateObject private var audio=LabAudio()
    @State private var config=false
    @State private var entered=false
    @State private var gestures=false
    @State private var sound=false
    @State private var haptics=true
    @State private var crown=0.0
    @Environment(\.scenePhase) private var phase
    private let timer=Timer.publish(every:0.05,on:.main,in:.common).autoconnect()
    private var sense:Bool { entered && gestures && !engine.device.classic && !config && phase == .active }
    private var accent:Color { LabArt.colors[engine.device.index] }
    private func senseMotion() {
        if sense { motion.start { event in
            guard sense else { return }
            if event == .activate { activate() } else { recharge() }
        } } else { motion.stop() }
    }
    private func activate() {
        guard engine.activate() else { return }
        if sound {audio.play(engine.device)}
        #if os(watchOS)
        if haptics {WKInterfaceDevice.current().play(.click)}
        #endif
    }
    private func recharge() {
        guard engine.recharge() else {return}
        if sound {audio.play(engine.device,recharge:true)}
        #if os(watchOS)
        if haptics {WKInterfaceDevice.current().play(.directionUp)}
        #endif
    }
    private func select(_ d:LabDevice) {engine.select(d);crown=Double(d.index)}
    var body:some View {
        VStack(spacing:4) {
            if config {
                ScrollView {
                    VStack(alignment:.leading,spacing:9) {
                        ForEach([false,true],id:\.self) { classic in
                            Text(classic ? "Klasyki arcade" : "Sci-fi").font(.headline)
                            ForEach(LabDevice.allCases.filter{$0.classic==classic}) { d in
                                Button {select(d);config=false} label:{
                                    HStack {
                                        Image(systemName:classic ? "gamecontroller" : "sparkle").foregroundStyle(LabArt.colors[d.index])
                                        Text(d.name).font(.system(size:14,weight:.semibold))
                                        Spacer(minLength:0)
                                        if engine.device==d {Image(systemName:"checkmark")}
                                    }.frame(minHeight:44)
                                }.buttonStyle(.plain)
                            }
                        }
                        Toggle("Gesty sci-fi",isOn:$gestures).font(.system(size:13))
                        if gestures {Text("Przytrzymaj urządzenie nieruchomo przy powrocie. Mały przechył w jedną stronę uruchamia efekt, w drugą ładuje. Wróć do pozycji neutralnej.").font(.system(size:12)).foregroundStyle(.secondary)}
                        Toggle("Wibracje",isOn:$haptics).font(.system(size:13))
                        Toggle("Dźwięk",isOn:$sound).font(.system(size:13))
                        Button("Wróć") {config=false}
                    }
                }
            } else {
                HStack(spacing:3) {
                    Spacer(minLength:0)
                    Text(engine.device.name).font(.system(size:13,weight:.bold,design:.rounded)).lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength:0)
                    Button {config=true} label:{Image(systemName:"slider.horizontal.3").frame(width:40,height:30)}.buttonStyle(.plain).accessibilityLabel("Urządzenia i ustawienia")
                }
                field
                HStack(spacing:3) {
                    ForEach(0..<engine.device.capacity,id:\.self) { i in
                        Capsule().fill(i<engine.charge ? accent : Color.white.opacity(0.14)).frame(height:5)
                    }
                }.accessibilityLabel("Energia \(engine.charge) z \(engine.device.capacity)")
                HStack(spacing:4) {
                    Button {activate()} label:{Text(engine.device.classic ? "Efekt" : "Impuls").font(.system(size:14,weight:.bold)).frame(maxWidth:.infinity,minHeight:38)}
                        .buttonStyle(.plain).background(accent.opacity(0.23),in:RoundedRectangle(cornerRadius:11)).disabled(engine.charge==0 || engine.active)
                    Button {recharge()} label:{Image(systemName:"arrow.clockwise").font(.system(size:17,weight:.bold)).frame(width:44,height:38)}
                        .buttonStyle(.plain).background(Color.white.opacity(0.10),in:RoundedRectangle(cornerRadius:11)).disabled(engine.reload>0 || engine.charge==engine.device.capacity).accessibilityLabel("Ładuj")
                }
                Text(engine.reload>0 ? "Ładowanie…" : engine.charge==0 ? "Naładuj energię" : engine.device.classic ? "Arcade • dotyk" : gestures ? motion.status : "Tryb swobodny")
                    .font(.system(size:12,weight:.medium)).foregroundStyle(.secondary).lineLimit(1)
            }
        }.padding(.horizontal,2).navigationTitle(config ? "Wrist Lab" : "").arcadeScreen(accent)
        .onAppear {entered=true}
        .onDisappear {entered=false;motion.stop();audio.stop()}
        .onChange(of:sense) {_ in senseMotion()}
        .onChange(of:phase) {p in if p != .active {motion.stop();audio.stop()}}
        .onChange(of:sound) {s in if !s {audio.stop()}}
        .onReceive(timer) {_ in if entered && !config && phase == .active && engine.active {engine.tick()}}
    }
    @ViewBuilder private var field:some View {
        #if os(watchOS)
        board.focusable().digitalCrownRotation($crown,from:0,through:Double(LabDevice.allCases.count-1),by:1,sensitivity:.low,isContinuous:false,isHapticFeedbackEnabled:true)
            .onChange(of:crown) { v in let d=LabDevice.allCases[min(LabDevice.allCases.count-1,max(0,Int(v.rounded())))];if d != engine.device {engine.select(d)} }
        #else
        board
        #endif
    }
    private var board:some View {
        Canvas {ctx,size in LabArt.draw(&ctx,size:size,e:engine)}
            .arcadeBoard(accent).contentShape(Rectangle())
            .onTapGesture {activate()}.accessibilityLabel("Animacja urządzenia")
            .accessibilityAddTraits(.isButton).accessibilityAction {activate()}
            .frame(maxWidth:350,maxHeight:.infinity)
    }
}
enum LabArt {
    static let colors:[Color]=[.cyan,.purple,.green,.mint,.orange,.pink,.orange,.cyan,.mint,.yellow,.pink,.purple]
    static func draw(_ ctx:inout GraphicsContext,size:CGSize,e:LabEngine) {
        let factor=min(size.width,size.height)/100
        guard factor>0 else {return}
        var c=ctx
        c.translateBy(x:(size.width-100*factor)/2,y:(size.height-100*factor)/2)
        c.scaleBy(x:factor,y:factor)
        let color=colors[e.device.index]
        let origin=ArcadePos(x:50,y:60)
        ArcadeInk.backdrop(&c,Color(red:0.13,green:0.17,blue:0.29),Color(red:0.025,green:0.04,blue:0.09))
        for i in 0..<10 {
            let v=Double(i)*10
            ActionArt.line(&c,[ArcadePos(x:v,y:0),ArcadePos(x:v,y:100)],.white.opacity(0.035),0.4)
            ActionArt.line(&c,[ArcadePos(x:0,y:v),ArcadePos(x:100,y:v)],.white.opacity(0.035),0.4)
        }
        if e.device.classic {
            classic(&c,e:e,color:color)
            return
        }
        // Each device is an abstract energy artifact, with its own geometry and effect.
        let sides=[6,8,12,4,5,10][e.device.index]
        func ring(_ radius:Double,_ rot:Double,_ shade:Color,_ width:Double) {
            var points:[ArcadePos]=[]
            for i in 0...sides {
                let a=Double(i)/Double(sides)*2*Double.pi+rot
                points.append(origin.moved(cos(a)*radius,sin(a)*radius))
            }
            ActionArt.line(&c,points,shade,width)
        }
        ActionArt.ellipse(&c,50,60,30,30,color.opacity(0.07))
        ring(31,0,color.opacity(0.22),1)
        ring(24,Double(e.device.index)*0.3,color.opacity(0.85),4)
        ring(18,Double(e.device.index)*0.4+0.2,.white.opacity(0.75),1.4)
        for i in 0..<sides {
            let a=Double(i)/Double(sides)*2*Double.pi
            let p=origin.moved(cos(a)*26,sin(a)*26)
            ActionArt.ellipse(&c,p.x,p.y,2,2,color)
        }
        ArcadeInk.rings(&c,origin,12,color);ActionArt.ellipse(&c,50,60,11,11,color.opacity(0.35))
        ArcadeInk.orb(&c,50,60,6,color)
        ActionArt.ellipse(&c,50,60,2.4,2.4,.white)
        if e.effect>0 {
            let progress=1-Double(e.effect)/Double(e.device.duration)
            let alpha=max(0.12,1-progress)
            switch e.device {
            case .prism:
                ActionArt.line(&c,[origin,ArcadePos(x:50,y:0)],color.opacity(alpha),12)
                ActionArt.line(&c,[origin,ArcadePos(x:50,y:0)],.white.opacity(alpha),2)
                for x in [30.0,70] {ActionArt.line(&c,[origin,ArcadePos(x:x,y:0)],color.opacity(alpha*0.7),2)}
            case .arc:
                for k in 0..<3 {
                    var p=[origin]
                    for i in 1...8 {p.append(ArcadePos(x:50+sin(Double(i*17+k*5+e.effect))*Double(i+2),y:60-Double(i)*7))}
                    ActionArt.line(&c,p,color.opacity(alpha),3)
                    ActionArt.line(&c,p,.white.opacity(alpha),0.8)
                }
            case .gravity,.nova:
                for i in 0..<4 {ring(12+progress*43+Double(i)*5,progress*3,color.opacity(alpha*Double(4-i)/4),2)}
            case .frost:
                for i in 0..<12 {
                    let a=Double(i)*0.54, r=10+progress*43
                    ActionArt.line(&c,[origin,origin.moved(cos(a)*r,sin(a)*r)],color.opacity(alpha),1.5)
                }
            case .ak47,.m4,.mp5,.eagle,.revolver,.shotgun: break
            case .flare:
                for i in 0..<20 {
                    let x=50+sin(Double(i*5))*Double(i)*1.3, y=60-progress*70-Double(i%5)*7
                    ActionArt.ellipse(&c,x,y,3+progress*2,5,color.opacity(alpha*0.6))
                }
            }
        }
        if e.reload>0 {
            let progress=1-Double(e.reload)/Double(e.device.recharge)
            ring(34,progress*6,color,3)
            ActionArt.rect(&c,15,91,70,3,.white.opacity(0.14),1)
            ActionArt.rect(&c,15,91,70*progress,3,color,1)
        }
        ActionArt.label(&c,String(e.impulses),ArcadePos(x:50,y:8),.white.opacity(0.7),7)
    }
    static func classic(_ c:inout GraphicsContext,e:LabEngine,color:Color) {
        let steel=Color(red:0.31,green:0.39,blue:0.47)
        let dark=Color(red:0.11,green:0.16,blue:0.22)
        let wood=Color(red:0.57,green:0.31,blue:0.16)
        ActionArt.ellipse(&c,50,53,43,32,color.opacity(0.08))
        ActionArt.line(&c,[ArcadePos(x:12,y:78),ArcadePos(x:88,y:78)],color.opacity(0.18),0.8)
        var g=c
        let lift=e.effect>0 ? Double(e.effect)/Double(e.device.duration)*2 : 0
        g.translateBy(x:0,y:-lift)
        // Cartoon display silhouettes only: no functional mechanical detail.
        switch e.device {
        case .ak47:
            ActionArt.polygon(&g,[ArcadePos(x:7,y:46),ArcadePos(x:24,y:39),ArcadePos(x:29,y:51),ArcadePos(x:11,y:56)],wood)
            ActionArt.rect(&g,25,40,29,13,steel,2)
            ActionArt.rect(&g,53,43,15,9,wood,2)
            ActionArt.rect(&g,67,44,18,5,steel,1)
            ActionArt.polygon(&g,[ArcadePos(x:40,y:50),ArcadePos(x:53,y:50),ArcadePos(x:56,y:65),ArcadePos(x:48,y:70),ArcadePos(x:42,y:61)],dark)
            ActionArt.rect(&g,28,51,7,13,wood,1)
        case .m4:
            ActionArt.rect(&g,9,43,19,10,dark,2)
            ActionArt.rect(&g,27,39,30,15,steel,2)
            ActionArt.rect(&g,57,43,15,10,dark,2)
            ActionArt.rect(&g,72,45,13,4,steel,1)
            ActionArt.rect(&g,43,53,10,15,dark,1)
            ActionArt.rect(&g,31,53,7,11,dark,2)
        case .mp5:
            ActionArt.rect(&g,14,41,43,13,steel,4)
            ActionArt.rect(&g,57,44,20,7,dark,2)
            ActionArt.rect(&g,77,45,7,4,steel,1)
            ActionArt.rect(&g,27,53,8,12,dark,1)
            ActionArt.polygon(&g,[ArcadePos(x:43,y:53),ArcadePos(x:51,y:53),ArcadePos(x:53,y:66),ArcadePos(x:47,y:68)],dark)
        case .eagle:
            ActionArt.rect(&g,23,37,52,16,steel,3)
            ActionArt.rect(&g,26,52,35,6,dark,2)
            ActionArt.polygon(&g,[ArcadePos(x:27,y:51),ArcadePos(x:42,y:51),ArcadePos(x:41,y:75),ArcadePos(x:23,y:75)],dark)
            ActionArt.rect(&g,30,39,39,2,.white.opacity(0.35),1)
        case .revolver:
            ActionArt.rect(&g,38,43,41,8,steel,2)
            ActionArt.ellipse(&g,37,50,11,11,steel)
            ActionArt.polygon(&g,[ArcadePos(x:23,y:48),ArcadePos(x:38,y:56),ArcadePos(x:32,y:76),ArcadePos(x:19,y:72)],wood)
        case .shotgun:
            ActionArt.polygon(&g,[ArcadePos(x:8,y:49),ArcadePos(x:27,y:40),ArcadePos(x:34,y:51),ArcadePos(x:10,y:63)],wood)
            ActionArt.rect(&g,29,40,27,14,steel,3)
            ActionArt.rect(&g,53,41,34,7,steel,1)
            ActionArt.rect(&g,54,49,21,9,wood,2)
        default: break
        }
        if e.effect>0 {
            let p=1-Double(e.effect)/Double(e.device.duration)
            let alpha=max(0.1,1-p)
            let x=82+5*p,y=46.0
            // Colorful comic stars and pixels, not a ballistic simulation.
            for j in 0..<8 {
                let a=Double(j)*Double.pi/4
                let r=4+12*p
                let start=ArcadePos(x:x+cos(a)*r,y:y+sin(a)*r)
                let end=ArcadePos(x:x+cos(a)*(r+5),y:y+sin(a)*(r+5))
                ActionArt.line(&c,[start,end],color.opacity(alpha),1.6)
            }
            ActionArt.ellipse(&c,x,y,5*(1-p)+1,5*(1-p)+1,color.opacity(alpha))
            ActionArt.ellipse(&c,x,y,2,2,.white.opacity(alpha))
        }
        if e.reload>0 {
            let progress=1-Double(e.reload)/Double(e.device.recharge)
            ActionArt.rect(&c,18,88,64,3,.white.opacity(0.16),1)
            ActionArt.rect(&c,18,88,64*progress,3,color,1)
        }
        ActionArt.label(&c,"ARCADE",ArcadePos(x:50,y:15),color,7)
        ActionArt.label(&c,String(e.impulses),ArcadePos(x:50,y:82),.white.opacity(0.65),7)
    }

}
