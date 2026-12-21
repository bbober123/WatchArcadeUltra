import SwiftUI

enum TacticalArt {
    static func draw(_ ctx:inout GraphicsContext,size:CGSize,e:Engine,accent:Color) {
        var c = ctx; c.scaleBy(x:size.width/100,y:size.height/100)
        let step = 100/Double(e.size)
        func center(_ p:Cell)->ArcadePos { ArcadePos(x:(Double(p.x)+0.5)*step,y:(Double(p.y)+0.5)*step) }
        func tile(_ p:Cell,_ color:Color,_ inset:Double=0.5) {
            let v = center(p); ActionArt.rect(&c,v.x-step/2+inset,v.y-step/2+inset,step-inset*2,step-inset*2,color,step*0.12)
        }
        func block(_ p:Cell,_ color:Color) {
            let v = center(p); let r = step/2-0.8
            ArcadeInk.bevel(&c,v.x-r,v.y-r,r*2,r*2,color,1.3)
            ActionArt.line(&c,[v.moved(-r+1,r-2),v.moved(-r+1,-r+1),v.moved(r-1,-r+1)],.white.opacity(0.35),0.8)
            ActionArt.line(&c,[v.moved(-r+1,r-1),v.moved(r-1,r-1),v.moved(r-1,-r+1)],.black.opacity(0.3),1.1)
        }
        func grid(_ a:Color,_ b:Color) {
            for y in 0..<e.size { for x in 0..<e.size {
                tile(Cell(x:x,y:y),(x+y)%2==0 ? a : b,0.2)
            }}
        }
        let dark = Color(red:0.07,green:0.10,blue:0.15)
        ArcadeInk.backdrop(&c,Color(red:0.14,green:0.20,blue:0.29),dark)
        switch e.game {
        case .trail:
            grid(Color(red:0.15,green:0.27,blue:0.20),Color(red:0.17,green:0.30,blue:0.22))
            for p in e.walls { block(p,.gray) }
            let f = center(e.target)
            ActionArt.ellipse(&c,f.x,f.y+0.9,step*0.33,step*0.28,.black.opacity(0.3))
            ArcadeInk.orb(&c,f.x,f.y,step*0.29,.red)
            ActionArt.line(&c,[f.moved(0,-step*0.22),f.moved(1,-step*0.4)],.green,1)
            let points = e.body.map{center($0)}
            ActionArt.line(&c,points,.black.opacity(0.3),step*0.88)
            ActionArt.line(&c,points,accent,step*0.68)
            for p in points.dropFirst() {
                ActionArt.ellipse(&c,p.x,p.y,step*0.28,step*0.28,accent)
                ActionArt.ellipse(&c,p.x-step*0.12,p.y-step*0.12,step*0.12,step*0.07,.white.opacity(0.25))
            }
            let head = center(e.player)
            ArcadeInk.orb(&c,head.x,head.y,step*0.37,accent)
            let dx = Double(e.direction.x),dy = Double(e.direction.y)
            for side in [-1.0,1.0] {
                let x = head.x+dx*step*0.19-dy*step*0.16*side
                let y = head.y+dy*step*0.19+dx*step*0.16*side
                ActionArt.ellipse(&c,x,y,step*0.105,step*0.105,.white)
                ActionArt.ellipse(&c,x+dx*0.55,y+dy*0.55,step*0.046,step*0.046,.black)
            }
        case .blast:
            grid(Color(red:0.20,green:0.22,blue:0.26),Color(red:0.23,green:0.25,blue:0.29))
            for p in e.fixed { block(p,Color(red:0.36,green:0.41,blue:0.47)) }
            for p in e.walls {
                block(p,Color(red:0.57,green:0.37,blue:0.19))
                let v = center(p); ActionArt.line(&c,[v.moved(-3,-3),v.moved(3,3)],.black.opacity(0.3),1)
                ActionArt.line(&c,[v.moved(-3,3),v.moved(3,-3)],.white.opacity(0.2),1)
            }
            for p in e.blastFlash { tile(p,.orange.opacity(0.7)); ActionArt.ellipse(&c,center(p).x,center(p).y,step*0.35,step*0.35,.yellow) }
            for p in e.foes { let v = center(p); ArcadeInk.orb(&c,v.x,v.y,step*0.31,.purple);ActionArt.label(&c,"••",v,.white,5) }
            if let b = e.bomb {
                let v = center(b)
                ArcadeInk.orb(&c,v.x,v.y,step*0.35,.black)
                ActionArt.line(&c,[v.moved(0,-3),v.moved(2,-5)],.orange,1.3)
                ActionArt.label(&c,String(e.wait),v,.yellow,5)
            }
            ActionArt.person(&c,center(e.player),accent,Double(e.ticks)*0.7)
        case .mining:
            grid(Color(red:0.18,green:0.13,blue:0.13),Color(red:0.23,green:0.16,blue:0.13))
            for i in 8..<e.values.count {
                let p = e.cell(i),v = center(p),hp = e.values[i]
                block(p,hp>=4 ? Color(red:0.34,green:0.31,blue:0.46) : Color(red:0.43,green:0.33,blue:0.26))
                ActionArt.gem(&c,v,hp>=4 ? .purple : hp>=2 ? .yellow : .cyan)
                ActionArt.ellipse(&c,v.x-2.8,v.y+1.6,0.7,0.7,.white.opacity(0.48))
                ActionArt.ellipse(&c,v.x+2.9,v.y-2.2,0.6,0.6,.white.opacity(0.32))
                ActionArt.rect(&c,v.x-3,v.y+4,Double(hp)*1.1,0.7,.white.opacity(0.6))
            }
            let buttons = [(0,"↑",Color.green),(1,"R",Color.cyan),(2,"$",Color.yellow)]
            for (i,label,color) in buttons {
                let p = e.cell(i); tile(p,color.opacity(0.20)); ActionArt.label(&c,label,center(p),color,7)
            }
            ActionArt.label(&c,"\(e.energy)◆",ArcadePos(x:67,y:6),.yellow,6)
            if e.workers>0 { for i in 0..<min(5,e.workers) { let p = ArcadePos(x:39+Double(i)*8,y:6); ActionArt.ellipse(&c,p.x,p.y,1.5,1.5,.cyan.opacity(0.7)) } }
        case .tower:
            grid(Color(red:0.13,green:0.26,blue:0.18),Color(red:0.15,green:0.30,blue:0.20))
            for p in e.route {
                tile(p,Color(red:0.49,green:0.39,blue:0.25),0.1)
                let v=center(p);ActionArt.ellipse(&c,v.x,v.y,step*0.08,step*0.08,.white.opacity(0.16))
            }
            if let last = e.route.last { block(last,.green) }
            for p in e.fixed {
                let v = center(p),lv = e.upgrades[p] ?? 1
                ActionArt.ellipse(&c,v.x,v.y,step*0.43,step*0.40,.black.opacity(0.5))
                ArcadeInk.orb(&c,v.x,v.y,step*0.32,accent)
                ActionArt.rect(&c,v.x-1.6,v.y-5,3.2,6,.gray,1)
                ActionArt.label(&c,String(lv),v,.black,4.2)
            }
            for p in e.foes {
                let v = center(p); ArcadeInk.orb(&c,v.x,v.y,step*0.26,.pink)
                ActionArt.rect(&c,v.x-3,v.y-5,Double(min(7,e.armor[p] ?? 1))*0.9,0.9,.red)
            }
            for p in e.blastFlash {
                if let tower = e.fixed.min(by:{$0.distance(p)<$1.distance(p)}) { ActionArt.line(&c,[center(tower),center(p)],.yellow,1) }
                ActionArt.ellipse(&c,center(p).x,center(p).y,2,2,.yellow)
            }
        case .blocks:
            grid(Color(red:0.10,green:0.13,blue:0.20),Color(red:0.13,green:0.16,blue:0.23))
            let colors: [Color] = [.clear,.gray,accent,.green,.pink,.indigo,.yellow]
            for p in e.walls { block(p,colors[min(6,max(0,e.coloredBlocks[p] ?? 5))]) }
            var ghost = e.piece
            while e.validPiece(ghost.moved(0,1),e.shape) { ghost.y += 1 }
            for o in e.shape {
                tile(ghost.moved(o.x,o.y),colors[e.pieceColor].opacity(0.22),1)
                block(e.piece.moved(o.x,o.y),colors[e.pieceColor])
            }
        case .merge:
            grid(Color(red:0.14,green:0.13,blue:0.19),Color(red:0.16,green:0.15,blue:0.22))
            let shades: [Color] = [.gray,.teal,.cyan,.mint,.green,.yellow,.orange,.pink,.purple,.indigo]
            for i in e.values.indices where e.values[i]>0 {
                let n = e.values[i],p = e.cell(i),v = center(p)
                let k = min(shades.count-1,Int(log2(Double(n))))
                block(p,shades[k])
                ActionArt.label(&c,String(n),v,n<=32 ? .black : .white,n>=100 ? 9 : 12)
            }
        case .dungeon:
            grid(Color(red:0.24,green:0.22,blue:0.26),Color(red:0.28,green:0.25,blue:0.29))
            for p in e.walls {
                block(p,Color(red:0.34,green:0.34,blue:0.39))
                let v = center(p); ActionArt.line(&c,[v.moved(-4,0),v.moved(4,0)],.black.opacity(0.28),0.7)
            }
            let d = center(e.target);ArcadeInk.bevel(&c,d.x-4,d.y-5,8,10,e.key ? .green : .brown,1);ActionArt.label(&c,e.key ? "↓" : "×",d,.white,5)
            for p in e.fixed { ActionArt.gem(&c,center(p),.yellow) }
            for p in e.objects { let v = center(p); ActionArt.rect(&c,v.x-3,v.y-3,6,6,.green,2);ActionArt.label(&c,"+",v,.white,5) }
            for p in e.foes { let v = center(p); ArcadeInk.orb(&c,v.x,v.y,4,.purple); ActionArt.label(&c,"••",v,.pink,5); ActionArt.rect(&c,v.x-3,v.y-6,Double(e.armor[p] ?? 1)*1.2,0.9,.red) }
            ActionArt.person(&c,center(e.player),accent,Double(e.ticks)*0.5)
        default: break
        }
    }
}
