# QA-057 · ios-cache-1221-d12

Astra / Cache D12. astra/ios-cache-1221-d12 a9b635bc4e57dfdd312cbd156e771f3590715ddb direct D10 child dfb6527b0cd354adc90db5e47f83065c4aa1d291.

The monitor changed lowData but an already-running detached keep task kept using its original snapshot. Now a change of that flag starts a replacement pass under the new policy. OfflinePolicy.plan already returns no prefetches while constrained whether or not gallery Keep was requested. No policy, button, on-demand fetch or saved preference changes. This is the app's response to a reported path change, not a guarantee against traffic already in flight.

Isolated Swift 6 using the extracted path handler, planKeeping, keepEnded and fake transport with a suspended first request. Baseline D10 made 11 requests with Keep selected and 6 without it while constrained including the original request. D12 stopped at 1 in both cases and re-fetched all 11 or 6 after the constraint lifted. Choice preserved, zero replans on a repeated equal notification, no forced refresh. D10 full disk controls still passed (0/1/5). Parsed, remote matched. Real Network.framework, URLSession and UI checks pending. No runner.

Use ios-cache-1221-d8.md harness with D10 then D12 AppModel and replace its Swift probe with the following.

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
 if action=="keep" {await f.updateLedger{$0.keep.insert(.galleryPictures)}}
 await n.stall()
 m.planKeeping()
 let old=m.keeping
 while await n.calls==0{await Task.yield()}
 await m.changePath(true,true)
 await n.release()
 await old?.value
 await m.keeping?.value
 let before=await n.calls
 let choice=await f.currentLedger().keep.contains(.galleryPictures)
 let revision=m.keepRevision
 await m.changePath(true,true)
 await m.keeping?.value
 print(action,"paused",before,"intent",choice,"repeated",m.keepRevision-revision)
 await m.changePath(true,false)
 await m.keeping?.value
 print("resumed",await n.calls-before,"files",s.allHashes().count,"refreshes",m.refreshes)
}
for action in ["keep","auto"]{try await probe(action)}
```