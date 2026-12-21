# QA-055 | A substituted HTML page was stored as an image

Astra / Cache D8, ios-cache-1221-d8. [Proposed repair](https://github.com/pundirp/artificialminds-app/commit/920edc600e382ae15f4347afa25876fb087a138d) at 920edc600e382ae15f4347afa25876fb087a138d on astra/ios-cache-1221-d8. [Diff](https://github.com/pundirp/artificialminds-app/compare/293c1a2cd8802e1ad4def850649124beb5738f75...920edc600e382ae15f4347afa25876fb087a138d) against designated C10 293c1a2cd8802e1ad4def850649124beb5738f75. C10 was 126 commits ahead of main dd24f65 with none missing. D4 Fetcher matched before handoff. Only Fetcher.swift and ImageResponseTests.swift changed.

## Failure and scope

A simulated HTTP 200 with a text/html sign-in page for a gallery original was reported as image/jpeg, persisted by address, and satisfied the gallery availability check. A fresh fetcher with the saved ledger received HTML from storage even when the simulated site had a good image ready. Only one HTTP request was ever made. Reproduced in the original candidate and C9 using their fetchers, an in-memory store and fake network. No live site.

D8 rejects explicit HTML and XHTML headers or recognizable HTML document prefixes at image URLs. It does not require an image MIME type or a list of image formats for the body. Once per fetcher, before a ledger snapshot or cache lookup, it checks up to 2 KiB of each legacy image mapping. A matching HTML entry loses its image address. An HTML page sharing the same file stays valid. The regular Keep cleanup can reclaim orphaned files. Existing selection and offline policy are unchanged. This is a targeted check for HTML substitution, not a general image integrity checker. A portal without an HTML header or recognizable prefix may evade it. Check launch I/O on heavily populated caches.

## Reproduction and verification

Run ImageResponseTests and FetcherCancellationTests in AMCore. The new tests exercise 200 HTML with and without an HTML MIME, shared content-addressed bytes, offline availability and plan inclusion, valid PNG with generic MIME, persisted relaunch and no extra fetch, SVG and real HTML pages. Isolated Swift 6 XCTest on macOS with the real Fetcher, Ledger, FileStore, KeepPass and OfflinePolicy, simplified fixture and helper dependencies and a fake transport. C10 recorded 13 failing assertions in the three-case image suite. D8 passed 3/3 and retained 4/4 cancellation passes. Both files parsed, uploaded and matched readback. ImageIO decoded the PNG as 1 by 1. No full package build or interactive test by the writer. Independent lead to run package tests and exercise a loopback image fixture, Keep, bad-to-good recovery and relaunch.

## Separate read-only probes for the lead

These findings are outside D8. Reproduced against bdb1572 and C9 34570812cbfbb9dbf6519ec293e32f270f7a812a. The exact test below uses a fake network, in-memory store, minimal index and extracted application callbacks. Run as Python 3 from either of those checkout roots on macOS with Swift 6. It does not contact any site or use a real disk-full condition.

- QA-057. Start with a satisfied, unconstrained path, stall request 1 and deliver a satisfied, constrained path. In both builds the old pass ran all 11 requests, including the ten queued after the change, and scheduled zero refreshes. The first six are automatic, one search index and five thumbnails. The last five are gallery originals under previously recorded intent. No Settings button was tapped during the test. The source explicitly suppresses prefetch in Low Data Mode. It does not decide whether a separate user-initiated action should be allowed to override it. Exercise automatic prefetch in isolation by omitting the line inserting galleryPictures. The fixture then has six automatic requests and needs no Keep selection.
- QA-058. Five seeded unwanted originals. Remove, then a missing automatic file reaches StoreError.full. Both builds returned with all five originals still present and five bytes counted. The pass exited before the normal revalidated cleanup. This requires no cancelled task.
- QA-059. Keep one original whose picture now has a retirement date and no alternate sizes. Offline cleanup left one stored hash in both builds because the stand-in exemption applies to retired entries too. Visible size-less pictures should remain protected. Follow-up review must preserve any other active reference to the same bytes.

```python
from pathlib import Path
import subprocess, sys
def file(path):
    return Path(path).read_text()
def am(path):
    return file("AMCore/Sources/AMCore/"+path+".swift")
def part(body, start, end):
    i=body.index(start)
    return body[i:body.index(end,i)]
s=file("App/Shell/AppModel.swift")
source="\n".join([
r'''import Foundation
import CryptoKit
enum SHA256Hex { static func hash(_ data:Data)->String { SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()} }
enum SiteURL { static func key(_ url:URL)->String { url.absoluteString } }
enum PageAssets { static func fromHTML(_ t:String,page:URL)->[URL]{[]};static func fromCSS(_ t:String,sheet:URL)->[URL]{[]} }
public enum StoreError: Error,Sendable,Equatable{case full; case io(String)}
public final class FileStore:@unchecked Sendable{
var noSpace=false;var all=[String:Data]()
func has(_ h:String)->Bool { all[h] != nil }
func data(_ h:String)->Data? {all[h]}
@discardableResult func put(_ d:Data)throws -> String {if noSpace {throw StoreError.full};let h=SHA256Hex.hash(d);all[h]=d;return h}
func remove(_ h:String){all.removeValue(forKey:h)}
func allHashes()->Set<String>{ Set(all.keys) }
func size()->Int{all.values.map(\.count).reduce(0,+)}
}

''',
am("Store/Ledger"), am("Sync/FetchPolicy"), am("Sync/HTTP").split("/// URLSession with")[0], am("Sync/Fetcher"),
r'''extension SiteURL{static let root=URL(string:"https://fixture.invalid")!}
public struct Picture:Sendable {let id:String;let file:URL;var sizes:[Int:URL];var retired:Int?;var smallFile:URL{sizes.keys.sorted().first.flatMap{sizes[$0]} ?? file}}
public struct ContentIndex:Sendable {var pictures:[Picture]; var retired:[Picture]=[];var pieces:[Piece]=[];var gallery:Gallery?}
struct Gallery:Sendable{var data:URL?}
struct Asset:Sendable{var url:URL;var hash:String?;var bytes:Int?}
public struct Piece:Sendable {
enum Kind {case essay,experiment}
enum Status {case withdrawn,live; var isShown:Bool{self == .live}}
var id:String;var status:Status;var kind:Kind;var url:URL;var hash:String?;var bytes:Int?;var date:Int?;var files:[Asset];var card:Asset?;var image:Asset?;var text:Asset?;var companion:Asset?
}
struct Day{var pictureID:String}
enum TodaysPicture {
    public static func isShown(_ picture: Picture, in index: ContentIndex) -> Bool {
        picture.retired == nil && !index.retired.contains { $0.id == picture.id }
    }
static func timeline(index:ContentIndex,count:Int)->[Day]{[]}
}
enum MissingPictures {static let urls=Set<URL>()}
struct Card {var pics:[Asset]=[]}
struct Art {var cards:[Card]=[]}
''',
am("Sync/Connectivity"),am("Store/OfflinePolicy"),am("Store/KeepPass"),
r'''@MainActor final class Model {
var keepProgress:(done:Int,total:Int)?,keptBytes=0
var keepingSets=Set<KeepSet>(),incompleteSets=Set<KeepSet>()
var keepRevision=0,online=true, lowData=false,storeFull=false
var keeping:Task<Void,Never>?
var index:ContentIndex?,store:FileStore?,fetcher:Fetcher?
let homeArt=Art()
var link=Connectivity()
var refreshes=0
func setLink(_ f:(inout Connectivity)->Void){f(&link);online=link.online}
func refresh(force:Bool)async{refreshes+=1;planKeeping(restart:false)}
func changePath(_ ok:Bool,_ constrained:Bool)async {
''',
part(s, "                let siteHadFailed =", "\n            }"),"}",
part(s, "    func planKeeping(restart:", "    /// A pass ended").replace("@ObservationIgnored ", ""),
part(s, "    private func keepEnded", "\n    }"),"}","}",
r'''actor Transport: HTTPClient {
var calls=0
var gate:CheckedContinuation<Void,Never>?
var hold=false
func stall(){hold=true}
func release(){gate?.resume();gate=nil}
func send(_ request:HTTPRequest) async throws -> HTTPResponse {
 calls+=1;if hold && calls==1 {await withCheckedContinuation{gate=$0}}
 return .init(status:200,body:Data(request.url.absoluteString.utf8))
}
}
@MainActor func probe(_ action:String) async throws{
 let m=Model(),n=Transport(),s=FileStore(),f=Fetcher(client:n,store:s)
 let pics = (0..<5).map{Picture(id:"\($0)",file:SiteURL.root.appendingPathComponent("\($0).jpg"),sizes:[1:SiteURL.root.appendingPathComponent("thumb\($0).jpg")])}
 m.store=s;m.fetcher=f;m.index=ContentIndex(pictures:pics)
 await f.updateLedger{$0.keep.insert(.galleryPictures)}
 if action=="low" { await n.stall();m.planKeeping();while await n.calls==0{await Task.yield()};await m.changePath(true,true);await n.release();await m.keeping?.value;print("low",m.lowData,await n.calls,"refresh",m.refreshes)}
 if action=="remove" {await f.seed(pics.map{(url:$0.file,data:Data($0.id.utf8))}); await f.updateLedger{$0.keep.remove(.galleryPictures)};s.noSpace=true;m.planKeeping();await m.keeping?.value;print("remove",m.storeFull, s.allHashes().count,"remain",m.keptBytes)}
 if action=="retire" {var p=pics[0];p.retired=1;p.sizes=[:];m.index=ContentIndex(pictures:[p]);await f.seed([(url:p.file,data:Data(p.id.utf8))]);m.online=false;m.planKeeping();await m.keeping?.value;print("retired has",s.allHashes().count)}
}
for action in ["low","remove","retire"]{try await probe(action)}
'''
])
subprocess.run(["swift","-swift-version","6","-"],input=source,text=True,check=True)

```
