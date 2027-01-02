/// The website's vertical subjects are different from its horizontal band crops.
/// Coordinates are fractions of the original illustration, in home-art card order.
public extension SliceFrame {
    static func book(_ card: HomeArt.Card, index: Int = 0, w: Double, h: Double, hover: Bool = false) -> SlicePlacement? {
        guard card.pics.indices.contains(index), w > 0, h > 0 else { return nil }
        let pic = card.pics[index], nw = pic.width, nh = pic.height
        let n = card.number
        func place(_ s: Double, _ x: Double, _ y: Double) -> SlicePlacement {
            SlicePlacement(scale: s, x: x, y: y, width: s * nw, height: s * nh)
        }
        if card.kind == .mosaic {
            let tiles: [[Double]] = [
                [0.118,0.490,0.912,0.870,0.510,0.660], [0.046,0.245,0.954,0.795,0.500,0.510],
                [0.221,0.400,0.939,0.980,0.580,0.660], [0.085,0.010,0.635,0.510,0.360,0.250],
                [0.472,0.440,0.928,0.800,0.720,0.620], [0.088,0.250,0.912,0.750,0.500,0.500]
            ]
            guard tiles.indices.contains(index) else { return nil }
            let t = tiles[index]
            let cover = max(w / ((t[2]-t[0])*nw), h / ((t[3]-t[1])*nh))
            if hover {
                return place(cover, (w - cover*(t[0]+t[2])*nw)/2, (h - cover*(t[1]+t[3])*nh)/2)
            }
            let s = 1.3 * cover
            return place(s, clamp(w/2 - s*t[4]*nw, w - s*t[2]*nw, -s*t[0]*nw),
                         clamp(h/2 - s*t[5]*nh, h - s*t[3]*nh, -s*t[1]*nh))
        }
        let subjects: [Int: [Double]] = [
            2: [0.30,0.07,0.49,0.99], 3: [0.430,0.020,0.570,0.860],
            4: [0.200,0.175,0.315,0.640], 5: [0.596,0.040,0.716,0.960],
            6: [0.393,0.098,0.607,0.874], 7: [0.482,0.490,0.538,0.850],
            8: [0.215,0.090,0.345,0.640], 9: [0.482,0.1195,0.698,0.9857],
            10: [0.7249,0.2629,0.8702,0.8506], 11: [0.560,0.060,0.760,0.900],
            12: [0.170,0.340,0.330,0.960]
        ]
        guard let v = subjects[n] else { return single(card, w: w, h: h, hover: hover) }
        let ink = card.frame?.ink ?? [0,0,1,1]
        let iw = ink[2] - ink[0], ih = ink[3] - ink[1]
        guard iw > 0, ih > 0 else { return nil }
        let base = max(min(h / ((v[3]-v[1])*nh), w / ((v[2]-v[0])*nw)), w / (iw*nw))
        let cx = clamp((v[0]+v[2])/2, ink[0]+w/(2*base*nw), ink[2]-w/(2*base*nw))
        let half = h/(2*base*nh)
        let cy = 2*half >= ih ? (ink[1]+ink[3])/2 : clamp((v[1]+v[3])/2, ink[1]+half, ink[3]-half)
        let rest = n == 3 || n == 11 ? 0.6 : 0.85
        let out = n == 3 ? 0.4235 : n == 11 ? 0.38 : 0.6
        let s = max(base * (hover ? out : rest), w / (iw*nw))
        let hx = w/(2*s*nw), hy = h/(2*s*nh)
        var x = clamp(cx, ink[0]+hx, ink[2]-hx)
        if hover && n == 5 { x = max(ink[0]+hx, min(x, 0.580+hx)) }
        let y = hover ? (2*hy >= ih ? (ink[1]+ink[3])/2 : clamp(cy, ink[1]+hy, ink[3]-hy)) : cy
        return place(s, w/2 - s*x*nw, h/2 - s*y*nh + (n == 11 ? 0.08*h : 0))
    }
}
