# QA-058 · ios-cache-1221-d10

Astra / Cache D10. astra/ios-cache-1221-d10 dfb6527b0cd354adc90db5e47f83065c4aa1d291, direct child of K10 3f2d909c1c104b0216b861e62bc232c8a10b6593.

When a full disk stops unrelated prefetch, an uncancelled plan now runs the same KeepPass.finish as on ordinary completion before measuring keptBytes. Drop still has to be allowed by both original plan and latest ledger. Still signals the failed write. No new automatic retry or changes to Keep intent.

Swift 6 isolated extracted planKeeping and keepEnded. K10 left 5/5/5 bytes across three cases, D10 left 0/1/5 respectively. All six reported full disk and counted remaining bytes correctly. Swift parsed, remote matched. No real disk exhaustion, UI, runner or package check. Independent retest pending.

To reproduce use QA-058 harness in ios-cache-1221-d8.md replacing final Swift probe block with the following and using AppModel from K10 then D10. Controls cover shared search-index hash and Keep reselected between initial plan and failed write.

```swift
actor Transport: HTTPClient {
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
 if action != "low" {await f.seed(pics.map{(url:$0.file,data:Data($0.id.utf8))}); await f.updateLedger{$0.keep.remove(.galleryPictures)};if action=="shared"{await f.seed([(url:SiteURL.root.appendingPathComponent("search-index.json"),data:Data("0".utf8))])}
if action=="rekeep" {await n.stall()};s.noSpace=true;m.planKeeping()
if action=="rekeep"{while await n.calls==0{await Task.yield()};await f.updateLedger{$0.keep.insert(.galleryPictures)};await n.release()}
await m.keeping?.value;print(action,m.storeFull, s.allHashes().count,"remain",m.keptBytes)}
 if action=="retire" {var p=pics[0];p.retired=1;p.sizes=[:];m.index=ContentIndex(pictures:[p]);await f.seed([(url:p.file,data:Data(p.id.utf8))]);m.online=false;m.planKeeping();await m.keeping?.value;print("retired has",s.allHashes().count)}
}
for action in ["remove","shared","rekeep"]{try await probe(action)}

```