import Foundation
import AVFoundation
import CoreGraphics
let tag = CommandLine.arguments[1]
let dir = URL(fileURLWithPath:"m55-out",isDirectory:true)
let movie = AVMutableComposition()
let video = AVMutableVideoComposition()
video.frameDuration = CMTime(value:1,timescale:30)
let instruction = AVMutableVideoCompositionInstruction()
var layers = [AVMutableVideoCompositionLayerInstruction]()
var span = 6.8
func time(_ x: Double)->CMTime { CMTime(seconds:x,preferredTimescale:600) }
for (j,v) in ["today","tv"].enumerated() {
 let src = AVURLAsset(url:dir.appendingPathComponent(tag+"-"+v+".mp4"))
 guard let tr=src.tracks(withMediaType:.video).first else {exit(1)}
 let duration=src.duration.seconds
 let g=AVAssetImageGenerator(asset:src)
 g.appliesPreferredTrackTransform=true
 g.maximumSize=CGSize(width:120,height:180)
 g.requestedTimeToleranceBefore=time(0.024); g.requestedTimeToleranceAfter=time(0.024)
 let ctx=CGContext(data:nil,width:48,height:64,bitsPerComponent:8,bytesPerRow:192,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
 let bytes=ctx.data!.assumingMemoryBound(to:UInt8.self)
 var first:Double?,white=0,peak=0,red=0,rows="seconds,whitePercent,redPercent,redChannel\n"
 for k in 0..<Int(duration*25) {
  let t=Double(k)/25
  guard let im=try? g.copyCGImage(at:time(t),actualTime:nil) else{continue}
  ctx.draw(im,in:CGRect(x:0,y:0,width:48,height:64))
  var w=0,r=0,total=0
  for i in 0..<(48*64) {
    let a=Int(bytes[i*4]), b=Int(bytes[i*4+1]),c=Int(bytes[i*4+2])
    if min(a,b,c)>235 {w+=1}
    if a>110 && b<65 && c<65 {r+=1;total+=a}
  }
  if first==nil && (j==0 ? w>1800 : r>750) {first=t}
  if let s=first,t-s<1.0 {if w>2750 {white+=1};peak=max(peak,w);red=max(red,r)}
  rows+="\(t),\(w*100/3072),\(r*100/3072),\(total/max(1,r))\n"
  if let s=first,t-s>5.5 {break}
 }
 try rows.write(to:dir.appendingPathComponent(tag+"-"+v+".csv"),atomically:true,encoding:.utf8)
 guard let first=first else{print("PAIR missing transition "+tag+v);exit(1)}
 let start=max(0,first-0.85)
 span=min(span,duration-start-0.08)
 print("PAIR",tag,v,"first",first,"white samples",white,"peak white %",peak*100/3072,"peak red %",red*100/3072)
 let track=movie.addMutableTrack(withMediaType:.video,preferredTrackID:kCMPersistentTrackID_Invalid)!
 try track.insertTimeRange(CMTimeRange(start:time(start),duration:time(span)),of:tr,at:.zero)
 let layer=AVMutableVideoCompositionLayerInstruction(assetTrack:track)
 let dim=tr.naturalSize.applying(tr.preferredTransform)
 let h:CGFloat=1280, scale=h/abs(dim.height), w=ceil(abs(dim.width)*scale/2)*2
 let transform=tr.preferredTransform.concatenating(CGAffineTransform(scaleX:scale,y:scale)).concatenating(CGAffineTransform(translationX:CGFloat(j)*(w+8),y:0))
 layer.setTransform(transform,at:.zero)
 video.renderSize=CGSize(width:2*w+8,height:h)
 layers.append(layer)
}
instruction.timeRange=CMTimeRange(start:.zero,duration:time(span))
instruction.layerInstructions=layers
video.instructions=[instruction]
let ex=AVAssetExportSession(asset:movie,presetName:AVAssetExportPresetHighestQuality)!
ex.outputURL=dir.appendingPathComponent(tag+"-comparison.mp4")
ex.outputFileType = .mp4
ex.videoComposition=video
ex.timeRange=instruction.timeRange
ex.exportAsynchronously { print("PAIR",tag,"status",ex.status.rawValue,"duration",span);exit(ex.status == .completed ? 0:1) }
dispatchMain()
