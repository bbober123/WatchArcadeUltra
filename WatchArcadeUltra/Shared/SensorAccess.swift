import Foundation
import Combine
import CoreMotion
#if HEALTHKIT_ENABLED
import HealthKit
#endif

final class LiftSensor:ObservableObject {
    @Published var ready=false
    @Published var available=true
    private let manager=CMMotionManager()
    private var reference:CMAcceleration?
    private var lowCount=0
    private var fired=false
    func start(onLift:@escaping ()->Void) {
        stop();ready=false;available=manager.isDeviceMotionAvailable
        guard available else{return}
        manager.deviceMotionUpdateInterval=0.1
        manager.startDeviceMotionUpdates(to:.main) { [weak self] value,error in
            guard let self=self else{return}
            if error != nil {self.stop();self.available=false;return}
            guard let g=value?.gravity else{return}
            if self.reference==nil {self.reference=g}
            if self.lowCount<6 {self.lowCount += 1;if self.lowCount==6 {self.reference=g;self.ready=true};return}
            guard let base=self.reference else{return}
            let dot=max(-1,min(1,g.x*base.x+g.y*base.y+g.z*base.z))
            if dot<0.92 && !self.fired {self.fired=true;onLift()}
        }
    }
    func stop() {manager.stopDeviceMotionUpdates();reference=nil;lowCount=0;fired=false;ready=false}
    deinit {manager.stopDeviceMotionUpdates()}
}
final class StepAccess:ObservableObject {
    @Published var status="Nie połączono"
    private let pedometer=CMPedometer()
    private var generation=0
    func refresh(_ callback:@escaping (Int,String)->Void) {
        generation += 1
        let request=generation
        guard CMPedometer.isStepCountingAvailable() else{status="Krokomierz niedostępny";return}
        status="Odczyt…"
        let now=Date(),start=Calendar.current.startOfDay(for:now)
        let day=String(Int(start.timeIntervalSince1970))
        pedometer.queryPedometerData(from:start,to:now) { [weak self] value,error in
            DispatchQueue.main.async {
                guard let self=self,self.generation==request else{return}
                guard error==nil,let steps=value?.numberOfSteps.intValue else{self.status="Brak dostępu do kroków";return}
                self.status="Odczytano kroki dzisiaj"
                callback(steps,day)
            }
        }
    }
    func cancel(){generation+=1}
}
final class PulseAccess:ObservableObject {
    @Published var status="Bez pomiaru"
    @Published var bpm:Double?
    @Published var enabled=false
    #if HEALTHKIT_ENABLED
    private let store=HKHealthStore()
    private var generation=0
    #endif
    func connect() {
        #if HEALTHKIT_ENABLED
        guard HKHealthStore.isHealthDataAvailable(),let type=HKObjectType.quantityType(forIdentifier:.heartRate) else{status="Puls niedostępny";return}
        generation += 1
        let request=generation
        status="Zgoda na odczyt…"
        store.requestAuthorization(toShare:[],read:[type]) { [weak self] accepted,_ in
            DispatchQueue.main.async {
                guard let self=self,self.generation==request else{return}
                if accepted {self.enabled=true;self.refresh()} else{self.status="Brak dostępu"}
            }
        }
        #else
        status="Wymagany wariant HealthKit"
        #endif
    }
    func refresh() {
        #if HEALTHKIT_ENABLED
        guard enabled,let type=HKObjectType.quantityType(forIdentifier:.heartRate) else{return}
        let request=generation
        let now=Date()
        let predicate=HKQuery.predicateForSamples(withStart:now.addingTimeInterval(-120),end:now,options:.strictEndDate)
        let sort=NSSortDescriptor(key:HKSampleSortIdentifierEndDate,ascending:false)
        let query=HKSampleQuery(sampleType:type,predicate:predicate,limit:1,sortDescriptors:[sort]) { [weak self] _, samples,error in
            let sample=samples?.first as? HKQuantitySample
            DispatchQueue.main.async {
                guard let self=self,self.enabled,self.generation==request else{return}
                guard error==nil,let sample=sample,Date().timeIntervalSince(sample.endDate)<=120 else {
                    self.bpm=nil;self.status="Brak świeżego odczytu";return
                }
                self.bpm=sample.quantity.doubleValue(for:HKUnit.count().unitDivided(by:HKUnit.minute()))
                self.status="Puls orientacyjny"
            }
        }
        store.execute(query)
        #endif
    }
    func stop() {
        #if HEALTHKIT_ENABLED
        generation+=1
        #endif
        enabled=false;bpm=nil;status="Bez pomiaru"
    }
}
