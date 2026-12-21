import SwiftUI

/// Original six-second title sequence: animated city flyover, sunset skyline and logo reveal.
/// Uses Canvas instead of streamed video, so it remains fully offline.
struct CityIntroView: View {
    let progress: Double
    let finish: ()->Void
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Canvas { ctx,size in
                    let p = min(1,max(0,progress))
                    if p<0.44 {
                        var e = CityEngine()
                        e.player = CityPoint(x:190+p*680,y:170+p*350)
                        e.heading = 0.6
                        for i in e.traffic.indices { e.traffic[i].position.x += p*90 }
                        CityRenderer.draw(&ctx,size:size,engine:e)
                        let shade = 0.28+0.12*sin(p*18)
                        ctx.fill(Path(CGRect(origin:.zero,size:size)),with:.color(.black.opacity(shade)))
                    } else {
                        drawSkyline(&ctx,size:size,progress:p)
                    }
                }
                VStack(spacing:2) {
                    if progress<0.44 {
                        Spacer()
                        Text("PO ZMROKU").font(.system(size:12,weight:.black,design:.monospaced)).tracking(3)
                            .opacity(min(1,progress*8))
                        Text("Miasto nigdy nie śpi.").font(.system(size:9,weight:.medium))
                            .opacity(min(1,progress*7))
                        Spacer().frame(height:12)
                    } else {
                        Spacer()
                        Text("CITY").font(.system(size:min(geo.size.width*0.25,44),weight:.black,design:.rounded))
                            .tracking(-1).foregroundStyle(.white)
                            .shadow(color:.pink.opacity(0.8),radius:5)
                        Text("RUSH").font(.system(size:min(geo.size.width*0.25,44),weight:.black,design:.rounded))
                            .tracking(-1).foregroundStyle(LinearGradient(colors:[.yellow,.orange,.pink],startPoint:.topLeading,endPoint:.bottomTrailing))
                            .shadow(color:.orange.opacity(0.6),radius:6)
                        Spacer()
                        Text("ARCADE ULTRA").font(.system(size:9,weight:.bold,design:.monospaced)).tracking(2)
                    }
                }
                .opacity(progress<0.44 ? 1 : min(1,max(0,(progress-0.44)*8)))
                .scaleEffect(progress<0.44 ? 1 : 0.83+0.17*min(1,(progress-0.44)*5))
                .foregroundStyle(.white)
                .padding(6)
                VStack { HStack { Spacer(); Button("Pomiń",action:finish).font(.system(size:12,weight:.semibold)).buttonStyle(.plain).frame(minWidth:44,minHeight:44).background(.black.opacity(0.5),in:Capsule()) }; Spacer() }
                    .padding(3)
                VStack { Spacer(); GeometryReader { p in
                    Capsule().fill(.orange).frame(width:p.size.width*CGFloat(min(1,max(0,progress))))
                }.frame(height:2) }.padding(.horizontal,7)
            }.clipShape(RoundedRectangle(cornerRadius:11))
        }
    }
    private func drawSkyline(_ ctx:inout GraphicsContext,size:CGSize,progress p:Double) {
        let w = size.width,h = size.height
        let sky = Gradient(colors:[Color(red:0.12,green:0.07,blue:0.32),Color(red:0.79,green:0.18,blue:0.40),Color(red:1,green:0.56,blue:0.22)])
        ctx.fill(Path(CGRect(origin:.zero,size:size)),with:.linearGradient(sky,startPoint:.zero,endPoint:CGPoint(x:0,y:h*0.78)))
        let sun = CGRect(x:w*0.60-w*0.23,y:h*0.12,width:w*0.46,height:w*0.46)
        ctx.fill(Path(ellipseIn:sun),with:.color(Color(red:1,green:0.71,blue:0.37)))
        for i in 0..<7 {
            let y = sun.minY+sun.height*0.55+CGFloat(i)*sun.height*0.07
            let band = CGRect(x:sun.minX-5,y:y,width:sun.width+10,height:1.5)
            ctx.fill(Path(band),with:.color(.pink.opacity(0.35)))
        }
        for i in 0..<12 {
            let offset = CGFloat((p-0.44)*35)
            let bw = w/8.5
            let x = CGFloat(i-2)*bw-offset
            let height = h*(0.14+CGFloat((i*13)%7)*0.024)
            let r = CGRect(x:x,y:h*0.63-height,width:bw-2,height:height)
            ctx.fill(Path(r),with:.color(Color(red:0.17,green:0.10,blue:0.24)))
            for row in 0..<5 { for col in 0..<2 where (row+i+col)%3 != 0 {
                let light = CGRect(x:x+3+CGFloat(col)*bw*0.43,y:r.minY+4+CGFloat(row)*5,width:2,height:2)
                if light.maxY<r.maxY { ctx.fill(Path(light),with:.color(.yellow.opacity(0.65))) }
            }}
        }
        let road = Path { path in
            path.move(to:CGPoint(x:w*0.43,y:h*0.63));path.addLine(to:CGPoint(x:w*0.61,y:h*0.63))
            path.addLine(to:CGPoint(x:w*1.2,y:h));path.addLine(to:CGPoint(x:-w*0.2,y:h));path.closeSubpath()
        }
        ctx.fill(road,with:.color(Color(red:0.10,green:0.09,blue:0.20)))
        for i in 0..<6 {
            let shift = CGFloat((p*7).truncatingRemainder(dividingBy:1))
            let t = (CGFloat(i)+shift)/6
            let y = h*(0.63+t*0.37)
            let width = 2+t*3
            ctx.fill(Path(CGRect(x:w*0.51-width/2,y:y,width:width,height:2+t*6)),with:.color(.yellow.opacity(0.7)))
        }
        var c = ctx
        c.translateBy(x:w*0.52,y:h*0.83); c.scaleBy(x:w/180,y:w/180)
        CityRenderer.rect(&c,CGRect(x:-31,y:-14,width:62,height:30),Color(red:0.13,green:0.16,blue:0.23),8)
        CityRenderer.rect(&c,CGRect(x:-23,y:-24,width:46,height:18),Color(red:0.28,green:0.34,blue:0.40),5)
        CityRenderer.rect(&c,CGRect(x:-25,y:2,width:14,height:5),.red,2)
        CityRenderer.rect(&c,CGRect(x:11,y:2,width:14,height:5),.red,2)
        CityRenderer.rect(&c,CGRect(x:-9,y:8,width:18,height:4),.yellow.opacity(0.8),1)
    }
}
