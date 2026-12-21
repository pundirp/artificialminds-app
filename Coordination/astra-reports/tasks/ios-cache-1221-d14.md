# QA-057 · ios-cache-1221-d14

Astra / Cache D14. astra/ios-cache-1221-d14 0bcde413f35414b6471b91e0406b5dc56c774399, direct C13 child 3f72a26dc01025ec259af4c99345408130ca544e. Frozen for isolated assembly. Remote matched all three files.

The delayed refresh behind a stale copy is an unstructured task that outlived the Keep pass. The monitor now cancels the active Keep on entry into Low Data Mode and reports the constraint to the Fetcher before replanning. The Fetcher tracks and cancels only background refresh tasks, releases their cooldown and suppresses new refreshes while constrained. A foreground miss still loads. The transport can still have a request in flight when the system reports a change.

## Evidence

The isolated Swift 6 probe below uses the extracted path callback, Keep pass and completion handler with actual Fetcher, Ledger, KeepPass, OfflinePolicy and disk store. Models and network transport are reduced fixtures. Seed the newest essay as an old copy with a newer expected hash. Seed search text. Hold the background refresh while the original pass exits, transition to constrained, then answer the pending request. On C13 a 503 caused request two and the latest essay arrived while constrained. A delayed 200 also overwrote the old bytes while constrained. On D14 both cases retained the original with just one request, then a second request stored the fresh copy after the constraint lifted.

The new RevalidationTests uses a held task handle to avoid timing-dependent assertions. Isolated RevalidationTests, FetcherCancellationTests and ImageResponseTests passed 10/10. D12 direct gallery checks using real SVG bodies still pause at the first request and resume 11 with Keep or 6 without it. No change to preference or explicit reader fetch. Three Swift files parsed. No actual Network.framework, URLSession, device, workflow or runner checks. Independent retest pending.

```swift
actor RefreshProbe:HTTPClient {
 var count=0
 var held:CheckedContinuation<HTTPResponse,Never>?
 func send(_ request:HTTPRequest)async throws -> HTTPResponse {
  count+=1
  if count==1{return await withCheckedContinuation{held=$0}}
  return HTTPResponse(status:200,body:Data("fresh".utf8))
 }
 func finish(_ code:Int){held?.resume(returning:.init(status:code,body:Data("fresh".utf8)));held=nil}
}
@MainActor func replay(_ status:Int)async throws{
 let folder=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
 defer {try? FileManager.default.removeItem(at:folder)}
 let store=try FileStore(root:folder),client=RefreshProbe()
 let f=Fetcher(client:client,store:store)
 let m=Model()
 let url=SiteURL.root.appendingPathComponent("newest.html")
 let expected=SHA256Hex.hash(Data("fresh".utf8))
 _=await f.seed([(url,Data("old".utf8)),(SiteURL.root.appendingPathComponent("search-index.json"),Data("[]".utf8))])
 let piece=Piece(id:"newest",status:.live,kind:.essay,url:url,hash:expected,bytes:5,date:1,files:[])
 m.index=ContentIndex(pictures:[],pieces:[piece]);m.fetcher=f;m.store=store
 m.planKeeping()
 await m.keeping?.value
 for _ in 0..<1000 {if await client.count>0{break};await Task.yield()}
 print(status,"pass ended",m.keeping==nil,"pending",await client.count)
 await m.changePath(true,true);await m.keeping?.value
 await client.finish(status)
 try await Task.sleep(nanoseconds:50_000_000)
 print("constrained",m.lowData,"calls",await client.count,"kept",String(decoding:await f.localFile(url)!.data,as:UTF8.self))
 await m.changePath(true,false);await m.keeping?.value
 try await Task.sleep(nanoseconds:50_000_000)
 print("resumed",await client.count,"kept",String(decoding:await f.localFile(url)!.data,as:UTF8.self))
}
for status in [503,200]{try await replay(status)}
```