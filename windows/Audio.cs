// Windows native audio backend. No external DLLs or audio recording files.
using System;
using System.Runtime.InteropServices;
using System.Threading;
namespace NourVolume {
 [ComImport,Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class DeviceEnumerator {}
 [ComImport,Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IDevices {
  void EnumAudioEndpoints(int f,int mask,out IntPtr collection);
  void GetDefaultAudioEndpoint(int flow,int role,out IDevice device);
 }
 [ComImport,Guid("D666063F-1587-4E43-81F1-B948E807363F"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IDevice {
  void Activate(ref Guid iid,int cls,IntPtr p,[MarshalAs(UnmanagedType.IUnknown)] out object result);
  void OpenPropertyStore(int access,out IPropertyStore store);
  void GetId([MarshalAs(UnmanagedType.LPWStr)]out string id);
 }
 [StructLayout(LayoutKind.Sequential)] struct PropertyKey { public Guid Format; public uint Id; }
 [StructLayout(LayoutKind.Explicit,Size=24)] struct PropVariant { [FieldOffset(0)]public ushort Type; [FieldOffset(8)]public IntPtr Pointer; }
 [ComImport,Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IPropertyStore {
  void GetCount(out uint count); void GetAt(uint index,out PropertyKey key); void GetValue(ref PropertyKey key,out PropVariant value);
 }
 [ComImport,Guid("5CDF2C82-841E-4546-9722-0CF74078229A"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IEndpointVolume {
  void RegisterControlChangeNotify(IntPtr p); void UnregisterControlChangeNotify(IntPtr p); void GetChannelCount(out uint count);
  void SetMasterVolumeLevel(float level,ref Guid context); void SetMasterVolumeLevelScalar(float level,ref Guid context);
  void GetMasterVolumeLevel(out float level); void GetMasterVolumeLevelScalar(out float level);
  void SetChannelVolumeLevel(uint ch,float level,ref Guid context); void SetChannelVolumeLevelScalar(uint ch,float level,ref Guid context);
  void GetChannelVolumeLevel(uint ch,out float level); void GetChannelVolumeLevelScalar(uint ch,out float level);
  void SetMute([MarshalAs(UnmanagedType.Bool)]bool mute,ref Guid context); void GetMute([MarshalAs(UnmanagedType.Bool)]out bool mute);
 }
 [ComImport,Guid("1CB9AD4C-DBFA-4C32-B178-C2F568A703B2"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface IAudioClient {
  void Initialize(int share,uint flags,long duration,long periodicity,IntPtr format,IntPtr session);
  void GetBufferSize(out uint size); void GetStreamLatency(out long latency); void GetCurrentPadding(out uint padding);
  void IsFormatSupported(int share,IntPtr format,out IntPtr closest); void GetMixFormat(out IntPtr format);
  void GetDevicePeriod(out long defaultPeriod,out long minimumPeriod);
  void Start(); void Stop(); void Reset(); void SetEventHandle(IntPtr handle);
  void GetService(ref Guid iid,[MarshalAs(UnmanagedType.IUnknown)]out object service);
 }
 [ComImport,Guid("C8ADBD64-E71E-48A0-A4DE-185C395CD317"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] interface ICapture {
  void GetBuffer(out IntPtr data,out uint frames,out uint flags,out ulong position,out ulong qpc);
  void ReleaseBuffer(uint frames); void GetNextPacketSize(out uint frames);
 }
 internal sealed class Audio : IDisposable {
  [DllImport("ole32.dll")] static extern int PropVariantClear(ref PropVariant v);
  static void Release(object obj){if(obj!=null && Marshal.IsComObject(obj))Marshal.ReleaseComObject(obj);}
  IDevices devices; IEndpointVolume endpoint; string id; public string Name="System output"; public double Volume=.5; public bool Muted,Available;
  public volatile bool Live, CaptureConnected; public volatile double[] Bands=new double[64]; public volatile string CaptureError="";
  volatile bool stopped; Thread captureThread; public Audio(bool capture){if(capture){captureThread=new Thread(Capture);captureThread.IsBackground=true;captureThread.Start();}}
  static T Activate<T>(IDevice d) { Guid iid=typeof(T).GUID; object o; d.Activate(ref iid,23,IntPtr.Zero,out o); return (T)o; }
  public void Poll(){ IDevice dev=null; try {
   if(devices==null)devices=(IDevices)new DeviceEnumerator(); devices.GetDefaultAudioEndpoint(0,1,out dev);
   string current;dev.GetId(out current);
   if(endpoint==null || current!=id){Release(endpoint);endpoint=null;endpoint=Activate<IEndpointVolume>(dev);id=current;
    Name="System output"; IPropertyStore store=null;try{dev.OpenPropertyStore(0,out store);PropertyKey key=new PropertyKey{Format=new Guid("A45C254E-DF1C-4EFD-8020-67D146A850E0"),Id=14};PropVariant v;store.GetValue(ref key,out v);try{if(v.Type==31)Name=Marshal.PtrToStringUni(v.Pointer)??Name;}finally{PropVariantClear(ref v);}}catch{}finally{Release(store);}
   }float value; bool mute;endpoint.GetMasterVolumeLevelScalar(out value);endpoint.GetMute(out mute);Volume=value;Muted=mute;Available=true;
  }catch{Release(endpoint);endpoint=null;Available=false;Name="No audio output";}finally{Release(dev);}}
  public void Set(double value){if(endpoint==null)Poll();if(endpoint==null)return;try{Guid g=Guid.Empty;value=Math.Max(0,Math.Min(1,value));if(Muted&&value>.001)endpoint.SetMute(false,ref g);endpoint.SetMasterVolumeLevelScalar((float)value,ref g);Poll();}catch{Poll();}}
  public void Toggle(){if(endpoint==null)Poll();if(endpoint!=null)try{Guid g=Guid.Empty;endpoint.SetMute(!Muted,ref g);Poll();}catch{Poll();}}
  void Capture(){ IDevices en=null;try{en=(IDevices)new DeviceEnumerator();while(!stopped){IDevice dev=null;IAudioClient client=null;ICapture cap=null;IntPtr format=IntPtr.Zero;
   try{en.GetDefaultAudioEndpoint(0,1,out dev);string initial;dev.GetId(out initial);client=Activate<IAudioClient>(dev);client.GetMixFormat(out format);
    int tag=Marshal.ReadInt16(format,0),channels=Marshal.ReadInt16(format,2),rate=Marshal.ReadInt32(format,4),align=Marshal.ReadInt16(format,12),bits=Marshal.ReadInt16(format,14);
    bool floating=tag==3||(tag==65534 && Marshal.ReadInt32(format,24)==3);
    if(channels<1||align<1||rate<1||!(floating&&bits==32||!floating&&(bits==16||bits==24||bits==32)))throw new NotSupportedException("Unsupported endpoint sample format");
    client.Initialize(0,0x20000,1000000,0,format,IntPtr.Zero);Guid iid=typeof(ICapture).GUID;object obj;client.GetService(ref iid,out obj);cap=(ICapture)obj;client.Start();CaptureConnected=true;CaptureError="";
    var fft=new Spectrum();double[] ring=new double[2048];int pos=0;DateTime lastSound=DateTime.MinValue,lastFrame=DateTime.MinValue,lastCheck=DateTime.UtcNow;
    while(!stopped){uint n;bool received=false;cap.GetNextPacketSize(out n);while(n>0){IntPtr data;uint flags;ulong p,q;cap.GetBuffer(out data,out n,out flags,out p,out q);try{int bytes=checked((int)n*align);byte[] buf=new byte[bytes];if((flags&2)==0)Marshal.Copy(data,buf,0,bytes);double energy=0;
     for(int i=0;i<n;i++){double sum=0;for(int c=0;c<channels;c++){int off=i*align+c*(bits/8);double s=0;if(floating)s=BitConverter.ToSingle(buf,off);else if(bits==16)s=BitConverter.ToInt16(buf,off)/32768.0;else if(bits==32)s=BitConverter.ToInt32(buf,off)/2147483648.0;else{int x=buf[off]|buf[off+1]<<8|buf[off+2]<<16;if((x&0x800000)!=0)x|=unchecked((int)0xff000000);s=x/8388608.0;}sum+=s;energy+=s*s;}ring[pos]=sum/channels;pos=(pos+1)%2048;}
     if(energy/Math.Max(1,n*channels)>0.0000001)lastSound=DateTime.UtcNow;received=true;
    }finally{cap.ReleaseBuffer(n);}cap.GetNextPacketSize(out n);}
    DateTime now=DateTime.UtcNow;if(received)lastFrame=now;Live=(now-lastFrame).TotalMilliseconds<120&&(now-lastSound).TotalMilliseconds<450;
    if(Live)Bands=fft.Compute(ring,pos,rate);
    if((now-lastCheck).TotalSeconds>2){lastCheck=now;IDevice current=null;try{en.GetDefaultAudioEndpoint(0,1,out current);string next;current.GetId(out next);if(next!=initial)break;}finally{Release(current);}}
    Thread.Sleep(15);
    }
   }catch(Exception ex){CaptureError=ex.Message;Live=false;if(!stopped)Thread.Sleep(500);}
   finally{Live=false;CaptureConnected=false;if(client!=null)try{client.Stop();}catch{}Release(cap);Release(client);if(format!=IntPtr.Zero)Marshal.FreeCoTaskMem(format);Release(dev);}
  }}catch(Exception ex){CaptureError=ex.Message;}finally{Release(en);Live=false;}}
  public void Dispose(){stopped=true;if(captureThread!=null)captureThread.Join(1500);Release(endpoint);Release(devices);}
 }
 internal sealed class Spectrum {
  double agc=.15;double[] sm=new double[64];
  public double[] Compute(double[] ring,int pos,int rate){int N=2048;double[] re=new double[N],im=new double[N],mag=new double[N/2+1];
   for(int i=0;i<N;i++)re[i]=ring[(pos+i)%N]*(.5-.5*Math.Cos(2*Math.PI*i/(N-1)));
   for(int i=1,j=0;i<N;i++){int b=N>>1;for(; (j&b)!=0;b>>=1)j^=b;j^=b;if(i<j){double t=re[i];re[i]=re[j];re[j]=t;}}
   for(int len=2;len<=N;len*=2){double a=-2*Math.PI/len;for(int i=0;i<N;i+=len)for(int j=0;j<len/2;j++){int p=i+j,q=p+len/2;double c=Math.Cos(a*j),s=Math.Sin(a*j),r=re[q]*c-im[q]*s,m=re[q]*s+im[q]*c;re[q]=re[p]-r;im[q]=im[p]-m;re[p]+=r;im[p]+=m;}}
   for(int i=0;i<mag.Length;i++)mag[i]=Math.Sqrt(re[i]*re[i]+im[i]*im[i])*2/N;
   double[] raw=new double[64],norm=new double[64],result=new double[64];double max=.025,high=Math.Min(18000,rate*.49);
   for(int b=0;b<64;b++){double f0=30*Math.Pow(high/30,b/64.0),f1=30*Math.Pow(high/30,(b+1)/64.0),lo=f0*N/rate,hi=f1*N/rate,v=0;
    if(hi-lo<1){double m=Math.Max(1,(lo+hi)/2);int k=Math.Min(mag.Length-2,(int)m);v=mag[k]+(mag[k+1]-mag[k])*(m-k);}
    else{int k0=Math.Max(1,(int)lo),k1=Math.Min(mag.Length-1,(int)Math.Ceiling(hi));double sum=0,peak=0;for(int k=k0;k<=k1;k++){sum+=mag[k];peak=Math.Max(peak,mag[k]);}v=.6*sum/Math.Max(1,k1-k0+1)+.4*peak;}
    raw[b]=v*Math.Pow(Math.Sqrt(f0*f1)/180,.36);max=Math.Max(max,raw[b]);}
   agc+=(max-agc)*(max>agc?.18:.015);for(int b=0;b<64;b++)norm[b]=Math.Min(1,Math.Pow(Math.Log(1+Math.Min(1.35,Math.Max(0,raw[b]/(agc*1.05)))*3.8)/Math.Log(4.8),1.15));
   for(int b=0;b<64;b++){double v=.16*norm[Math.Max(0,b-1)]+.68*norm[b]+.16*norm[Math.Min(63,b+1)];sm[b]+=(v-sm[b])*(v>sm[b]?.58:.24);result[b]=sm[b];}return result;
  }
 }
}
