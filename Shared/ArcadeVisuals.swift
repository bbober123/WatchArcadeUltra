import SwiftUI

/// A compact, offline art system. Colors are game-specific; the player's unlocked
/// accent remains the color of controllable objects and active controls.
enum ArcadePalette {
    static let ink=Color(red:0.035,green:0.052,blue:0.09)
    static let panel=Color(red:0.085,green:0.11,blue:0.17)
    static func game(_ g:Game)->Color {
        switch g {
        case .city:return .orange
        case .blockcraft,.trail:return .green
        case .drift:return .red
        case .football:return .mint
        case .survival:return .purple
        case .laser:return .pink
        case .wing:return .yellow
        case .defense:return .orange
        case .orbit:return .cyan
        case .hoop:return .orange
        case .blast:return .red
        case .runner:return .yellow
        case .mining:return .purple
        case .tower:return .mint
        case .fish:return .teal
        case .ninja:return .pink
        case .blocks:return .indigo
        case .merge:return .orange
        case .pong:return .cyan
        case .plane:return .blue
        case .moto:return .orange
        case .alien:return .purple
        case .dungeon:return .yellow
        }
    }
    static func bonus(_ g:BonusGame)->Color {
        switch g {
        case .pulse:return .cyan
        case .sudoku:return .indigo
        case .mines:return .pink
        case .crates:return .orange
        case .sort:return .mint
        case .maze:return .teal
        case .breakout:return .purple
        case .reversi:return .green
        case .tiles:return .orange
        case .spider:return .pink
        case .billiards:return .green
        case .royal:return .yellow
        }
    }
    static func crown(_ g:CrownGame)->Color {
        switch g {case .vault:return .yellow;case .lander:return .cyan;case .tower:return .orange;case .echo:return .pink}
    }
    static func sensor(_ g:SensorGame)->Color {
        switch g {case .duel:return .orange;case .heart:return .pink;case .sonar:return .teal;case .pet:return .mint}
    }
}

struct ArcadeCover:View {
    let icon:String
    let tint:Color
    var body:some View {
        ZStack {
            RoundedRectangle(cornerRadius:11).fill(
                LinearGradient(colors:[tint.opacity(0.47),ArcadePalette.panel,ArcadePalette.ink],startPoint:.topLeading,endPoint:.bottomTrailing)
            )
            GeometryReader { geo in
                let s=min(geo.size.width,geo.size.height)
                Circle().trim(from:0.08,to:0.81).stroke(tint.opacity(0.32),lineWidth:1)
                    .frame(width:s*0.9,height:s*0.9).position(x:geo.size.width*0.76,y:s*0.22)
                Circle().stroke(tint.opacity(0.12),lineWidth:1)
                    .frame(width:s*1.16,height:s*1.16).position(x:geo.size.width*0.18,y:geo.size.height*0.89)
            }.accessibilityHidden(true)
            Image(systemName:icon)
                .font(.system(size:22,weight:.semibold))
                .foregroundStyle(LinearGradient(colors:[.white,tint],startPoint:.topLeading,endPoint:.bottomTrailing))
                .shadow(color:tint.opacity(0.5),radius:3,x:0,y:1)
        }
        .clipShape(RoundedRectangle(cornerRadius:11))
        .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(tint.opacity(0.28),lineWidth:0.7))
        .accessibilityHidden(true)
    }
}
struct ArcadeRow:View {
    let icon:String
    let title:String
    let subtitle:String
    let tint:Color
    var body:some View {
        HStack(spacing:8) {
            ArcadeCover(icon:icon,tint:tint).frame(width:38,height:38)
            VStack(alignment:.leading,spacing:2) {
                Text(title).font(.system(size:14,weight:.bold,design:.rounded)).lineLimit(2)
                if !subtitle.isEmpty {Text(subtitle).font(.system(size:12,weight:.medium)).foregroundStyle(.secondary).lineLimit(1)}
            }
            Spacer(minLength:0)
            Image(systemName:"chevron.right").font(.system(size:10,weight:.bold)).foregroundStyle(tint.opacity(0.8))
        }.padding(.horizontal,6).padding(.vertical,4)
        .frame(minHeight:47)
        .background(ArcadePalette.panel,in:RoundedRectangle(cornerRadius:13))
        .overlay(RoundedRectangle(cornerRadius:13).strokeBorder(tint.opacity(0.13),lineWidth:0.6))
    }
}
struct ArcadeFeature:View {
    let game:Game
    let score:Int
    var body:some View {
        let color=ArcadePalette.game(game)
        VStack(spacing:3) {
            ArcadeCover(icon:game.icon,tint:color).frame(height:38)
            Text(game.name).font(.system(size:13,weight:.bold,design:.rounded)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.85)
            Label(String(score),systemImage:"trophy.fill").font(.system(size:11,weight:.semibold,design:.rounded)).foregroundStyle(.secondary).labelStyle(.titleAndIcon)
        }.padding(5).frame(maxWidth:.infinity,minHeight:85)
            .background(ArcadePalette.panel,in:RoundedRectangle(cornerRadius:13))
            .overlay(RoundedRectangle(cornerRadius:13).strokeBorder(color.opacity(0.18),lineWidth:0.65))
    }
}
struct ArcadeHero:View {
    let icon:String
    let title:String
    let tint:Color
    var body:some View {
        VStack(spacing:5) {
            ArcadeCover(icon:icon,tint:tint).frame(maxWidth:112).frame(height:51)
            Text(title).font(.system(size:19,weight:.heavy,design:.rounded)).multilineTextAlignment(.center).lineLimit(2)
        }.frame(maxWidth:.infinity)
    }
}
struct ArcadeResult:View {
    let title:String
    let score:Int
    let won:Bool
    let tint:Color
    var detail:String?=nil
    var body:some View {
        VStack(spacing:4) {
            HStack(spacing:6) {
                ArcadeCover(icon:won ? "trophy.fill" : "flag.checkered",tint:won ? .yellow : tint).frame(width:32,height:31)
                Text(title).font(.system(size:14,weight:.bold,design:.rounded)).multilineTextAlignment(.center).lineLimit(2)
            }
            HStack(alignment:.firstTextBaseline,spacing:4) {
                Text(String(score)).font(.system(size:27,weight:.black,design:.rounded)).monospacedDigit().foregroundStyle(tint)
                Text("pkt").font(.system(size:13,weight:.semibold)).foregroundStyle(.secondary)
            }
            if let detail=detail {Text(detail).font(.system(size:12,weight:.medium)).foregroundStyle(.secondary).lineLimit(2)}
        }.padding(.vertical,6).frame(maxWidth:.infinity)
        .background(LinearGradient(colors:[tint.opacity(0.13),ArcadePalette.panel],startPoint:.top,endPoint:.bottom),in:RoundedRectangle(cornerRadius:16))
        .overlay(RoundedRectangle(cornerRadius:16).strokeBorder(tint.opacity(0.24),lineWidth:0.8))
    }
}
struct ArcadePrimary:ButtonStyle {
    let tint:Color
    func makeBody(configuration:Configuration)->some View {
        configuration.label
            .font(.system(size:15,weight:.bold,design:.rounded))
            .foregroundStyle(Color.black)
            .frame(maxWidth:.infinity,minHeight:44)
            .background(LinearGradient(colors:[tint.opacity(0.85),tint],startPoint:.top,endPoint:.bottom),in:RoundedRectangle(cornerRadius:11))
            .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(.white.opacity(0.26),lineWidth:0.8))
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}
/// A gameplay board takes the remaining height; do not ask GeometryReader
/// for an intrinsic square (it can collapse to its 10pt ideal size on watchOS).
extension View {
    @ViewBuilder func arcadePlayfield() -> some View {
        #if os(watchOS)
        self.frame(maxWidth: .infinity, maxHeight: .infinity)
        #else
        self.aspectRatio(1, contentMode: .fit)
        #endif
    }
    @ViewBuilder func arcadeGameplay(_ playing: Bool) -> some View {
        #if os(watchOS)
        self.toolbar(playing ? .hidden : .automatic)
        #else
        self
        #endif
    }
    func arcadeScreen(_ tint:Color)->some View {
        self.background {
            LinearGradient(colors:[tint.opacity(0.10),ArcadePalette.ink,.black],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
        }
    }
    func arcadeBoard(_ tint:Color)->some View {
        self.clipShape(RoundedRectangle(cornerRadius:11))
            .overlay(RoundedRectangle(cornerRadius:11).strokeBorder(tint.opacity(0.35),lineWidth:0.75).allowsHitTesting(false))
    }
    func arcadeHUD(_ tint:Color)->some View {
        self.padding(.horizontal,4).background(ArcadePalette.panel.opacity(0.86),in:RoundedRectangle(cornerRadius:9))
            .overlay(RoundedRectangle(cornerRadius:9).strokeBorder(tint.opacity(0.13),lineWidth:0.6).allowsHitTesting(false))
            .monospacedDigit().fixedSize(horizontal:false,vertical:true)
    }
}

struct ArcadeStartHint: View {
    let title: String
    var body: some View {
        Text(title).font(.system(size:14,weight:.heavy,design:.rounded))
            .multilineTextAlignment(.center).foregroundStyle(.white)
            .padding(8).background(.black.opacity(0.82),in:RoundedRectangle(cornerRadius:10))
            .allowsHitTesting(false)
    }
}

/// Normalized 100×100 Canvas brush kit. No animated background textures/assets
/// or offscreen blur passes; just gradients, silhouettes and small highlights.
enum ArcadeInk {
    static func gradient(_ c:inout GraphicsContext,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ colors:[Color],_ radius:Double=0) {
        guard w>0,h>0 else{return}
        let box=CGRect(x:x,y:y,width:w,height:h)
        let path=radius>0 ? Path(roundedRect:box,cornerRadius:radius) : Path(box)
        c.fill(path,with:.linearGradient(Gradient(colors:colors),startPoint:CGPoint(x:x,y:y),endPoint:CGPoint(x:x+w*0.18,y:y+h)))
    }
    static func backdrop(_ c:inout GraphicsContext,_ top:Color,_ bottom:Color) {
        gradient(&c,0,0,100,100,[top,bottom])
    }
    static func vignette(_ c:inout GraphicsContext,_ color:Color = .black) {
        c.fill(Path(CGRect(x:0,y:0,width:100,height:100)),with:.radialGradient(Gradient(stops:[.init(color:.clear,location:0.52),.init(color:color.opacity(0.23),location:1)]),center:CGPoint(x:50,y:50),startRadius:0,endRadius:71))
    }
    static func bevel(_ c:inout GraphicsContext,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ tint:Color,_ radius:Double=2) {
        guard w>0,h>0 else{return}
        let box=CGRect(x:x,y:y,width:w,height:h)
        ActionArt.rect(&c,x,y,w,h,tint,radius)
        gradient(&c,x,y,w,h,[.white.opacity(0.20),.clear,.black.opacity(0.22)],radius)
        c.stroke(Path(roundedRect:box.insetBy(dx:0.35,dy:0.35),cornerRadius:radius),with:.color(.white.opacity(0.2)),lineWidth:0.6)
    }
    static func orb(_ c:inout GraphicsContext,_ x:Double,_ y:Double,_ r:Double,_ color:Color) {
        guard r>0 else{return}
        ActionArt.ellipse(&c,x+0.5,y+0.8,r,r,.black.opacity(0.34))
        let path=Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
        c.fill(path,with:.color(color))
        c.fill(path,with:.radialGradient(Gradient(colors:[.white.opacity(0.38),.clear,.black.opacity(0.3)]),center:CGPoint(x:x-r*0.32,y:y-r*0.32),startRadius:0,endRadius:r*1.6))
        ActionArt.ellipse(&c,x-r*0.28,y-r*0.33,r*0.19,r*0.12,.white.opacity(0.65))
    }
    static func rings(_ c:inout GraphicsContext,_ p:ArcadePos,_ radius:Double,_ tint:Color) {
        for k in 0..<2 {
            let r=radius+Double(k)*3
            c.stroke(Path(ellipseIn:CGRect(x:p.x-r,y:p.y-r,width:r*2,height:r*2)),with:.color(tint.opacity(k==0 ? 0.35 : 0.12)),lineWidth:0.7)
        }
    }
    static func stars(_ c:inout GraphicsContext,_ count:Int,_ offset:Double=0) {
        for i in 0..<count {
            let x=Double((i*37+9)%100),y=(Double((i*61+5)%100)+offset).truncatingRemainder(dividingBy:100)
            ActionArt.ellipse(&c,x,y,i%6==0 ? 0.75 : 0.36,i%6==0 ? 0.75 : 0.36,.white.opacity(i%6==0 ? 0.75 : 0.27))
        }
    }
}
