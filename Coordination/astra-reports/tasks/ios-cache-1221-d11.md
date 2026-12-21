# QA-055 · ios-cache-1221-d11

Astra / Cache D11. astra/ios-cache-1221-d11 9eb2873f90832374a0f456121c70064ecd88b0d7, direct D8 child 920edc600e382ae15f4347afa25876fb087a138d. Use the follow-up for testing. D8 alone failed independent review.

## Failure and repair

The D8 HTML prefix check missed unauthenticated text and fragments, long leading comments, JSON and truncated PNGs. It skipped a missing hash used by a page and two image mappings. Restoring the page made both aliases appear available and allowed offline gallery completion.

The Apple path now checks a decodable frame via ImageIO, with an XML root check for SVG. The non-Apple package fallback recognizes common binary containers and SVG, with less stringent validation than the app's decoder. PNG needs an end chunk. No content-type whitelist or requirement that file extension and encoding agree. Image addresses are still identified by supported file extension. The app's bundle is trusted. Legacy missing or invalid image mappings are detached, while page references and bytes stay. No automatic download is initiated by this migration. Previously verified content hashes are recorded on the ledger, read optionally for compatibility, and rechecked for file existence. The app trusts the content-addressed store for a hash it already verified. This does not detect later arbitrary disk corruption under an unchanged hash.

## Checks and limits

Four Swift files parsed and matched the remote. Isolated Swift 6 XCTest with real FileStore, Fetcher, Ledger, KeepPass, OfflinePolicy, simplified site and index fixtures and local HTTP mocks. Expanded checks on D8 first produced 26 assertion failures. Final D11 passed 8/8 with ImageIO, then 8/8 when forcing the portable fallback on macOS. D9 retirement test also passed with D11. Cancellation tests use .bin for generic text payloads and still check all previous cancellation behavior.

Replay ImageResponseTests including the removed shared blob, restored HTML page, local lookup, expected and unversioned file lookup, gallery completion, valid generic MIME PNG recovery, vector image and ordinary HTML. Run FetcherCancellationTests and complete AMCore package. Check real gallery formats and device start time offline. No UI, runner or live site used. Independent verification pending.

## Cache timing

Swift 6 macOS interpreter using the following isolated probe with the real store. 99 square JPEGs per size, unique hashes, approximately 66 MB. Elapsed milliseconds for first currentLedger() per fresh fetcher with the previous ledger. D8 7.32/5.46/5.45/5.55. D11 329.08/3.04/2.88/2.95 including first migration. This is a warm-filesystem synthetic cache check, excluding app launch, ledger loading and UI. First migration cost varies by device and image collection.

```swift
import ImageIO
import CoreGraphics
struct NoNetwork:HTTPClient {func send(_ r:HTTPRequest)async throws ->HTTPResponse{throw NetError.offline}}
func bench()async throws{
let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer {try? FileManager.default.removeItem(at:root)}
let s=try FileStore(root:root)
var l=Ledger()
for dim in [1600,480]{
let ctx=CGContext(data:nil,width:dim,height:dim,bitsPerComponent:8,bytesPerRow:dim*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
for i in 0..<4000{ctx.setFillColor(red:CGFloat((37*i)%255)/255,green:CGFloat((29*i)%255)/255,blue:CGFloat((11*i)%255)/255,alpha:1);ctx.fill(CGRect(x:(53*i)%dim,y:(109*i)%dim,width:43,height:19))}
let dest=NSMutableData()
let out=CGImageDestinationCreateWithData(dest,"public.jpeg" as CFString,1,nil)!
CGImageDestinationAddImage(out,ctx.makeImage()!,nil)
precondition(CGImageDestinationFinalize(out))
print(dim,dest.length)
for i in 0..<99{
var d=dest as Data
d.insert(contentsOf:[255,254,0,3,UInt8(i)],at:2)
l.files[SiteURL.key(SiteURL.root.appendingPathComponent("\(dim)-\(i).jpg"))]=try s.put(d)
}}
for _ in 0..<4{
let f=Fetcher(client:NoNetwork(),store:s,ledger:l,ledgerURL:root.appendingPathComponent("ledger.json"))
let start=Date()
let a=await f.currentLedger()
let first=Date()
let _=await f.currentLedger()
print(a.files.count, first.timeIntervalSince(start)*1000,Date().timeIntervalSince(first)*1000)
l=a
}}
try await bench()

```