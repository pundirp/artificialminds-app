import Cocoa
import WebKit
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let root = URL(fileURLWithPath:FileManager.default.currentDirectoryPath)
let cases:[(String,Int,Int,String,Double)] = [
 ("A-Salon-of-Witnesses/who-killed-aldous-finch.html",390,540,"#the-people-in-this-story",1),
 ("AI-future-canon/ai-future-canon.html",320,620,".shelf-head",1.35),
 ("folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html",320,500,".gcard",1.35),
 ("can-artificial-minds-feel/c03-two-reports.html",320,540,".choices",1.35),
 ("artificial-mind-of-your-own/a-talking-machine-of-your-own.html",375,580,".clip-close",1),
 ("AI-future-canon/ai-future-canon.html",375,600,".modal-close",1),
 ("folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html",1100,700,".netside .stick",1.35),
 ("can-artificial-minds-feel/c03-two-reports.html",280,540,".choices",1.35),
 ("AI-future-canon/ai-future-canon.html",390,600,".shelf-head",1),
 ("AI-future-canon/ai-future-canon.html",390,600,"#the-next-50",1)]
@MainActor func capture(_ index:Int, _ mode:String) async throws {
 let (path,w,h,sel,factor)=cases[index-1]
 let folder=root.appendingPathComponent(mode)
 let src=try String(contentsOf:folder.appendingPathComponent(path),encoding:.utf8)
 let policy = "<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline' file:; img-src data: file:; font-src data: file:; connect-src 'none'; base-uri 'none'\">"
 let url=folder.appendingPathComponent(path+".test.html")
 try src.replacingOccurrences(of:"(prefers-reduced-motion:reduce)",with:"all").replacingOccurrences(of:"(prefers-reduced-motion:no-preference)",with:"not all").replacingOccurrences(of:"<head>",with:"<head>"+policy).write(to:url,atomically:true,encoding:.utf8)
 let config=WKWebViewConfiguration()
 config.websiteDataStore = .nonPersistent()
 let web=WKWebView(frame:NSRect(x:0,y:0,width:w,height:h),configuration:config)
 let window=NSWindow(contentRect:web.frame,styleMask:.borderless,backing:.buffered,defer:false)
 window.contentView=web
 defer {web.stopLoading();window.contentView=nil}
 web.loadFileURL(url,allowingReadAccessTo:folder)
 for _ in 0..<100 {
  try await Task.sleep(nanoseconds:100_000_000)
  if !web.isLoading { break }
 }
 let initJS="""
 (function(){
 let r=document.documentElement;
 r.style.fontSize=(parseFloat(getComputedStyle(r).fontSize)*\(factor))+'px';
 r.style.scrollBehavior='auto';
 if([5,6,7].includes(\(index))){
 r.style.setProperty('--am-top','64px');r.style.setProperty('--am-bottom','34px');
 for(let [edge,h] of [['top',64],['bottom',34]]){let bar=document.createElement('div');bar.style='position:fixed;left:0;right:0;'+edge+':0;height:'+h+'px;z-index:99999;background:#eee;border:1px solid #ccc;text-align:center;font:14px/'+h+'px system-ui;color:#555';bar.textContent='Reader '+edge+' inset';document.body.append(bar)}
 }
 if(\(index)==5)document.querySelector('.clip-more a').click();
 if(\(index)==6)document.querySelector('.shelf-card').click();
 if(\(index)==7)document.querySelector('.netside .stick').style.top='80px';
 return true;
 })()
 """
 _ = try await web.evaluateJavaScript(initJS)
 let position="""
 (function(){let a=document.querySelector('\(sel)');if(!a)return 'no anchor';
 if(![5,6].includes(\(index)))scrollBy(0,a.getBoundingClientRect().top-([4,8].includes(\(index))?250:\(index)==7?80:[2,9].includes(\(index))?100:12));
 if(\(index)==7)a.scrollTop=a.scrollHeight;let b=a.getBoundingClientRect();return [b.x,b.y,b.width,b.height,a.scrollHeight,document.documentElement.scrollWidth].map(Math.round).join(',')})()
 """
 var metrics=""
 for delay:UInt64 in [250,550,800] {
 try await Task.sleep(nanoseconds:delay*1_000_000)
 metrics=try await web.evaluateJavaScript(position) as? String ?? "unknown"
 }
 let snap=WKSnapshotConfiguration()
 snap.snapshotWidth=NSNumber(value:Double(w)*min(1.0,900.0/Double(max(w,h))))
 let img=try await web.takeSnapshot(configuration:snap)
 guard let t=img.tiffRepresentation, let b=NSBitmapImageRep(data:t),let data=b.representation(using:.jpeg,properties:[.compressionFactor:0.9]) else {throw NSError(domain:"capture",code:1)}
 let name="\(index)-\(mode).jpg"
 try data.write(to:root.appendingPathComponent("result/"+name))
 let info="\(index) \(mode) \(sel) \(name) \(metrics)\n\n"
 let handle=try FileHandle(forWritingTo:root.appendingPathComponent("result/index.md"))
 handle.seekToEndOfFile();handle.write(Data(info.utf8));handle.closeFile()
}
Task { @MainActor in
 for n in 1...cases.count {for mode in ["original","patched"] {
 do {try await capture(n,mode)} catch {print("case failed",n,mode)}
 }}
 exit(0)
}
app.run()
