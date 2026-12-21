import Foundation

enum SensorGame:String,CaseIterable,Identifiable {
    case duel,heart,sonar,pet
    var id:String { rawValue }
    var name:String {
        switch self {
        case .duel:return "Pojedynek"
        case .heart:return "Zimne serce"
        case .sonar:return "Sonar"
        case .pet:return "Kieszonkowy stwór"
        }
    }
    var icon:String {
        switch self {
        case .duel:return "bolt.circle"
        case .heart:return "heart.circle"
        case .sonar:return "scope"
        case .pet:return "pawprint.fill"
        }
    }
    var hint:String {
        switch self {
        case .duel:return "Czekaj na sygnał. Po wibracji stuknij ekran. W opcjonalnym trybie ruchu najpierw lekko unieś nadgarstek. Falstart kończy rundę."
        case .heart:return "Powtarzaj kod kolorów, zanim skończy się czas. Opcjonalny puls działa tylko orientacyjnie i zwiększa tempo maksymalnie o 25%."
        case .sonar:return "Obracaj koroną, szukając sygnału w ciemności. Im bliżej echa, tym częstsze stukanie. Gdy je namierzysz, zatwierdź."
        case .pet:return "Opiekuj się stworem, który rośnie dzięki zdobywanemu doświadczeniu. Za zgodą wykorzystaj kroki z dzisiaj albo graj bez danych ruchu."
        }
    }
}
struct ReflexDuel {
    var delay=Int.random(in:30...85)
    var elapsed=0
    var reaction=0
    var raised=false
    var requiresLift=false
    var ended=false
    var won=false
    var score=0
    var reason=""
    var ready:Bool {elapsed>=delay}
    mutating func tick()->CrownFeedback {
        guard !ended else{return .none}
        elapsed += 1
        if elapsed==delay {return .good}
        if ready && elapsed-delay>60 {ended=true;reason="Za późno";return .bad}
        return .none
    }
    mutating func lift()->CrownFeedback {
        guard !ended,requiresLift else{return .none}
        if !ready {ended=true;reason="Falstart";return .bad}
        raised=true;return .tap
    }
    mutating func tap()->CrownFeedback {
        guard !ended else{return .none}
        if !ready {ended=true;reason="Falstart";return .bad}
        guard !requiresLift || raised else{reason="Najpierw unieś nadgarstek";return .none}
        reaction=max(1,elapsed-delay)*50;score=max(1,100-reaction/30);ended=true;won=true;reason="Trafiony moment"
        return .good
    }
}
struct HeartPuzzle {
    var target=(0..<4).map{_ in Int.random(in:0...3)}
    var cursor=0
    var time=30.0
    var speed=1.0
    var level=1
    var score=0
    var ended=false
    var won=false
    var baseline:Double?
    mutating func updatePulse(_ bpm:Double?) {
        guard let bpm=bpm,bpm.isFinite,bpm>0 else {speed=1;baseline=nil;return}
        if baseline==nil {baseline=bpm}
        let delta=max(0,bpm-(baseline ?? bpm))
        speed=1+min(0.25,delta/120)
    }
    mutating func tick() {
        guard !ended else{return}
        time=max(0,time-0.05*speed)
        if time==0 {ended=true}
    }
    mutating func push(_ symbol:Int)->CrownFeedback {
        guard !ended,target.indices.contains(cursor) else{return .none}
        if symbol != target[cursor] {
            time=max(0,time-2)
            if time==0 {ended=true}
            return .bad
        }
        cursor += 1;score += 5
        if cursor==target.count {
            score += 20
            if level==5 {ended=true;won=true}
            else {level += 1;target=(0..<min(7,level+3)).map{_ in Int.random(in:0...3)};cursor=0;time=min(30,time+8)}
            return .good
        }
        return .tap
    }
}
struct SonarEngine {
    var angle=0.0
    var target=Double.random(in:0..<360)
    var remaining=500
    var ticks=0
    var stage=1
    var score=0
    var ended=false
    var won=false
    var distance:Double {
        let d=abs(angle-target).truncatingRemainder(dividingBy:360)
        return min(d,360-d)
    }
    var band:Int {distance<=12 ? 3 : distance<=40 ? 2 : distance<=80 ? 1 : 0}
    mutating func turn(_ a:Double) {angle=(a.truncatingRemainder(dividingBy:360)+360).truncatingRemainder(dividingBy:360)}
    mutating func tick()->CrownFeedback {
        guard !ended else{return .none}
        ticks += 1;remaining-=1
        if remaining<=0 {ended=true;return .bad}
        let period=band==3 ? 12 : band==2 ? 19 : 30
        return band>0 && ticks%period==0 ? .tap : .none
    }
    mutating func locate()->CrownFeedback {
        guard !ended else{return .none}
        if band==3 {
            score += 50+remaining/20
            if stage==5 {ended=true;won=true}
            else {stage+=1;target=Double.random(in:0..<360);remaining=500}
            return .good
        }
        remaining=max(0,remaining-60)
        if remaining==0 {ended=true}
        return .bad
    }
}
struct PocketPet:Codable {
    var xp=0
    var wins=0
    var day=""
    var credited=0
    var level:Int {1+xp/40}
    mutating func credit(steps:Int,day:String) {
        if self.day != day {self.day=day;credited=0}
        let units=max(0,steps)/250
        if units>credited {xp += (units-credited)*5;credited=units}
    }
    mutating func battleWin() {wins+=1;xp+=12}
}
struct PetBattle {
    var hp=30
    var enemy=24
    var turn=0
    var guardReady=false
    var finished=false
    var won=false
    var message="Twój ruch"
    init(level:Int) {
        hp=30+min(15,level-1)*2
        enemy=24+min(15,level-1)*2
    }
    mutating func move(guarding:Bool,level:Int)->CrownFeedback {
        guard !finished else{return .none}
        turn += 1
        if guarding {
            guardReady=true
            hp=max(1,hp-1)
            message="Blok • następny atak +5"
            if turn>=15 {finished=true;return .bad}
            return .tap
        }
        enemy=max(0,enemy-7-min(8,level-1)-(guardReady ? 5 : 0));guardReady=false
        if enemy==0 {finished=true;won=true;message="Wygrana";return .good}
        hp=max(0,hp-(turn%3==0 ? 9 : 6));message="Kontra"
        if hp==0 || turn>=15 {finished=true;return .bad}
        return .tap
    }
}
