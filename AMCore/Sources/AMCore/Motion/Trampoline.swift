import Foundation

// Approved take 03. Coordinates are in a 390 by 810 stage, seconds from first draw.
public enum Trampoline {
    public static let hits = [2.445, 2.565, 2.475]
    public static let scale = 309.0 / 2203
    public static func fit(_ w: Double, _ h: Double) -> Double { min(w/390, h/810, 1.9) }
    public static func ease(_ t: Double, _ a: Double, _ b: Double) -> Double { LogoOpening.portion(t, a, b) }
    static func beat(_ t: Double, _ a: Double, _ b: Double, _ c: Double) -> Double { ease(t,a,b) - ease(t,b,c) }
    static func mix(_ x: Double, _ y: Double, _ q: Double) -> Double { x + (y-x)*q }
    static func arc(_ t: Double) -> Double { let q = min(1,max(0,t)); return 4*q*(1-q) }
    public static func sag(_ t: Double) -> Double { 46*beat(t,1.25,1.43,1.535) }
    public static func bend(_ t: Double) -> Double { sag(t) - 13*beat(t,1.535,1.615,1.73) + 5*beat(t,1.73,1.8,1.93) }
    public static func give(_ i: Int, _ t: Double) -> LogoOpening.Give {
        LogoOpening.give(i, at: [1273.0,1356.6,1297.7][i] + (t-hits[i])*1000)
    }
    public struct Dot { public var x,y,rx,ry: Double }
    public static func dot(_ i: Int, _ t: Double) -> Dot {
        let start = i == 1 ? 0.69 : 0.79, hit = hits[i]
        let from = 195 + Double(i-1)*109*450/1024, y = 232 + (i == 1 ? 357.0 : 391.0)*450/1024
        let x = [111.0,195,279][i], landing = 40.5 + LogoOpening.dots[i]*scale
        let rest = 423 + 53*scale, d = t-hit
        if t < start {
            let p = beat(t,start-0.14,start-0.046,start)
            return Dot(x:from,y:y+2*p,rx:14.4+1.2*p,ry:14.4-1.8*p)
        }
        if t < 1.535 {
            let q = min(1,(t-start)/0.56), stretch = sag(t)*q*q
            let ry = 14.4+3*q
            let bottom = mix(y,614-ry,q)-59*arc(q)+stretch*(i == 1 ? 1 : 0.77)
            return Dot(x:mix(from,x,q),y:bottom+9*stretch/76,rx:14.4-2*q+9*stretch/76,ry:ry-9*stretch/76)
        }
        if t < hit {
            let q = (t-1.535)/(hit-1.535), r = mix(14.4,9,ease(q,0.08,0.93))
            let elong = 1+0.2*(1-ease(q,0,0.2))+0.18*ease(q,0.73,0.96)-0.30*ease(q,0.96,1)
            let height = [342.0,400,344][i]-(614-rest-7.92)/2
            return Dot(x:mix(x,landing,q),y:mix(614,rest+7.92,q)-arc(q)*height-r*elong,rx:r/elong,ry:r*elong)
        }
        let k = 1-0.38*beat(d,-0.018,0.034,0.089)-0.24*beat(d,0.293,0.34,0.38)-0.10*beat(d,0.48,0.506,0.55)
        let r = mix(9,5.5,ease(d,0.04,0.31))-(5.5-23*scale)*ease(d,0.34,0.507)
        let rise = [50.0,69,55][i]*arc((d-0.05)/0.263)+14*arc((d-0.346)/0.158)
        return Dot(x:landing,y:rest+give(i,t).down*scale-rise-(r*k-23*scale)*ease(d,-0.01,0.045),rx:r/k,ry:r*k)
    }
}
