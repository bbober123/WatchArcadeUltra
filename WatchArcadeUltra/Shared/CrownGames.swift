import Foundation

enum CrownGame:String,CaseIterable,Identifiable {
    case vault,lander,tower,echo
    var id:String { rawValue }
    var name:String {
        switch self {
        case .vault: return "Sejf"
        case .lander: return "Lądownik"
        case .tower: return "Wieża"
        case .echo: return "Kod wibracji"
        }
    }
    var icon:String {
        switch self {
        case .vault: return "lock.rotation"
        case .lander: return "airplane"
        case .tower: return "square.stack.3d.up.fill"
        case .echo: return "waveform.path"
        }
    }
    var hint:String {
        switch self {
        case .vault: return "Kręć koroną lub dotknij strzałek. Gdy poczujesz wibrację właściwej cyfry, zatwierdź. Masz 25 sekund na pierwszy kod. Pomyłka zabiera 3 sekundy."
        case .lander: return "Korona reguluje moc silnika. Hamuj opadanie, by miękko dotknąć lądowiska. Paliwo jest ograniczone. Pięć misji."
        case .tower: return "Dotknij planszy, by zrzucić ruchomy blok. Wystające części zostaną odcięte. Buduj jak najwyżej."
        case .echo: return "Zapamiętaj kolory, cyfry i liczbę stuknięć (1–4), potem powtórz kolejność. Każda runda dodaje jeden element."
        }
    }
}
enum CrownFeedback { case none, tap, good, bad }

struct VaultEngine {
    var code:[Int] = (0..<3).map{_ in Int.random(in:0...9)}
    var cursor = 0
    var digit = 0
    var ticks = 500
    var level = 1
    var score = 0
    var ended = false
    var won = false
    var correct:Bool { !ended && code.indices.contains(cursor) && digit==code[cursor] }
    var seconds:Int { max(0,(ticks+19)/20) }
    mutating func setDigit(_ next:Int)->CrownFeedback {
        guard !ended else { return .none }
        let n=(next%10+10)%10
        guard n != digit else {return .none}
        digit=n
        return correct ? .good : .none
    }
    mutating func confirm()->CrownFeedback {
        guard !ended else {return .none}
        if correct {
            score += 5; cursor += 1
            if cursor==code.count {
                score += 25+seconds
                if level==5 {ended=true;won=true;return .good}
                level += 1
                code=(0..<min(6,level+2)).map{_ in Int.random(in:0...9)}
                cursor=0; ticks=max(320,500-level*20)
            }
            return .good
        }
        ticks=max(0,ticks-60)
        if ticks==0 {ended=true}
        return .bad
    }
    mutating func tick() {
        guard !ended else{return}
        ticks=max(0,ticks-1)
        if ticks==0 {ended=true}
    }
}
struct LandingEngine {
    var altitude=75.0
    var speed=0.0 // positive means descent
    var thrust=0.0
    var fuel=22.0
    var level=1
    var score=0
    var ended=false
    var won=false
    var landed=false
    var ticks=0
    var gravity:Double { 7.5+Double(level-1)*0.7 }
    mutating func setThrust(_ value:Double) { thrust=min(1,max(0,value)) }
    mutating func tick()->CrownFeedback {
        guard !ended,!landed else{return .none}
        ticks += 1
        let actual=fuel>0 ? min(thrust,fuel/0.115) : 0
        fuel=max(0,fuel-actual*0.115)
        speed += (gravity-actual*19.5)*0.05
        altitude -= speed*0.05
        if altitude>95 {altitude=95; if speed<0 {speed=0}}
        if altitude<=0 {
            altitude=0
            if speed<=3.8 {
                score += 50+Int(fuel*2);landed=true
                if level==5 {ended=true;won=true}
                return .good
            }
            ended=true;return .bad
        }
        if ticks>=2400 {ended=true;return .bad}
        return .none
    }
    mutating func next() {
        guard landed,!ended else{return}
        level += 1; altitude=70+Double(level)*3;speed=0;thrust=0
        fuel=max(14,22-Double(level-1));landed=false;ticks=0
    }
}
struct StackBlock {
    var x:Double
    var width:Double
}
struct TowerEngine {
    var blocks=[StackBlock(x:18,width:64)]
    var movingX=0.0
    var direction=1.0
    var score=0
    var ended=false
    var won=false
    var streak=0
    var width:Double { blocks.last?.width ?? 0 }
    var height:Int { blocks.count-1 }
    mutating func tick() {
        guard !ended else{return}
        let speed=min(4.5,1.35+Double(height)*0.12)
        movingX += speed*direction
        if movingX<=0 {movingX=0;direction=1}
        if movingX>=100-width {movingX=100-width;direction = -1}
    }
    mutating func drop()->CrownFeedback {
        guard !ended,let base=blocks.last else{return .none}
        let left=max(base.x,movingX),right=min(base.x+base.width,movingX+width)
        if right-left<0.7 {ended=true;return .bad}
        let perfect=abs(base.x-movingX)<=1.4
        if perfect {streak += 1;blocks.append(base);score += 15+min(streak,5)}
        else {streak=0;blocks.append(StackBlock(x:left,width:right-left));score += 10}
        if height==100 {ended=true;won=true;return .good}
        direction = height%2==0 ? 1 : -1
        movingX=direction>0 ? 0 : 100-width
        return perfect ? .good : .tap
    }
}
struct EchoEngine {
    var sequence:[Int]=[Int.random(in:0...3)]
    var playback=true
    var frame=0
    var input=0
    var score=0
    var ended=false
    var won=false
    var interval=24 // 1.2 s per symbol at 20 Hz
    var current:Int? {
        guard playback,!ended else{return nil}
        let i=frame/interval,local=frame%interval
        guard sequence.indices.contains(i),local<17 else{return nil}
        return sequence[i]
    }
    mutating func tick()->CrownFeedback {
        guard playback,!ended else{return .none}
        let i=frame/interval,local=frame%interval
        guard sequence.indices.contains(i) else{playback=false;input=0;return .none}
        let pulse=local%4==0 && local/4<=sequence[i] && local<16
        frame += 1
        if frame>=sequence.count*interval {playback=false;input=0}
        return pulse ? .tap : .none
    }
    mutating func push(_ symbol:Int)->CrownFeedback {
        guard !playback,!ended,sequence.indices.contains(input) else{return .none}
        if sequence[input] != symbol {ended=true;return .bad}
        input += 1
        if input==sequence.count {
            score += sequence.count*10
            if sequence.count==15 {ended=true;won=true}
            else {sequence.append(Int.random(in:0...3));frame=0;playback=true;input=0}
            return .good
        }
        return .tap
    }
}
