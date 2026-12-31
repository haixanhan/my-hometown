using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Security.Cryptography;
using System.Web.Script.Serialization;

class Release {
    public const string Prefix="https://github.com/haixanhan/my-hometown/releases/download/";
    public const string Feed="https://haixanhan.github.io/my-hometown/channel.json";
    public string game="PhoNhaMinh", channel="beta", profile="MyHomeTown-Beta10";
    public int sequence { get; set; }
    public int minimum=1;
    public string version { get; set; }
    public string url { get; set; }
    public string sha256 { get; set; }
    public string exe,pck;
    public long bytes { get; set; }
    public long expanded;
    public static string Sign(Release m,RSACryptoServiceProvider rsa){
        byte[] payload=Encoding.UTF8.GetBytes(new JavaScriptSerializer().Serialize(m));
        return new JavaScriptSerializer().Serialize(new [] { Convert.ToBase64String(payload),
            Convert.ToBase64String(rsa.SignData(payload,"SHA256")) });
    }
    public static Release Verify(string envelope,string key){
        if(envelope.Length>16384) throw new InvalidDataException();
        var json=new JavaScriptSerializer {MaxJsonLength=16384,RecursionLimit=5};
        var pair=json.Deserialize<string[]>(envelope);
        byte[] payload=Convert.FromBase64String(pair[0]);
        using(var rsa=new RSACryptoServiceProvider(new CspParameters(24){Flags=CspProviderFlags.CreateEphemeralKey})){
            rsa.FromXmlString(key);
            if(pair.Length!=2 || !rsa.VerifyData(payload,"SHA256",Convert.FromBase64String(pair[1])))
                throw new InvalidDataException("Chữ ký không hợp lệ.");
        }
        var m=json.Deserialize<Release>(Encoding.UTF8.GetString(payload));
        if(m.game!="PhoNhaMinh" || m.channel!="beta" || m.profile!="MyHomeTown-Beta10" ||
           m.sequence<10 || m.minimum!=1 || m.bytes<=0 || m.bytes>1024L*1024*1024 ||
           m.expanded<=0 || m.expanded>Files.Limit ||
           !Regex.IsMatch(m.version,@"\A[A-Za-z0-9.-]{1,24}\z") ||
           !Regex.IsMatch(m.url,@"\A"+Regex.Escape(Prefix)+@"[A-Za-z0-9][\w.-]*/PhoNhaMinh-[\w.-]+-Windows\.zip\z"))
            throw new InvalidDataException("Gói không tương thích với launcher.");
        foreach(string s in new[]{m.sha256,m.exe,m.pck})
            if(!Regex.IsMatch(s,@"\A[a-f0-9]{64}\z")) throw new InvalidDataException();
        return m;
    }
}

static class Files {
    public const long Limit=2000000000;
    public const string Exe="PhoNhaMinh.exe", Pack="PhoNhaMinh.pck";
    public static string Hash(string path){
        using(var stream=File.OpenRead(path)) return Digest(stream);
    }
    static string Digest(Stream s){
        using(var h=SHA256.Create()) return BitConverter.ToString(h.ComputeHash(s)).Replace("-","").ToLowerInvariant();
    }
    public static void Atomic(string path,string contents){
        string tmp=path+"."+Guid.NewGuid().ToString("N");
        File.WriteAllText(tmp,contents);
        if(File.Exists(path)) File.Replace(tmp,path,null); else File.Move(tmp,path);
    }
    public static bool Matches(string dir,Release m){
        string e=Path.Combine(dir,Exe),p=Path.Combine(dir,Pack);
        return File.Exists(e) && File.Exists(p) && Hash(e)==m.exe && Hash(p)==m.pck;
    }
    public static void Inspect(string zip,string target,Release m){
        using(var stream=File.OpenRead(zip)){
            if(target!=null && (stream.Length!=m.bytes || Digest(stream)!=m.sha256))
                throw new InvalidDataException("Gói tải không khớp.");
            stream.Position=0;
            using(var z=new ZipArchive(stream,ZipArchiveMode.Read)){
                var names=new HashSet<string>();
                long total=0;
                foreach(var entry in z.Entries){
                    string name=entry.FullName;
                    if((name!=Exe && name!=Pack && name!="DOC-TRUOC.txt") || !names.Add(name)
                        || entry.Length<=0 || entry.Length>Limit-total) throw new InvalidDataException();
                    total+=entry.Length;
                    using(var src=entry.Open()){
                        if(target==null){
                            if(name==Exe) m.exe=Digest(src);
                            if(name==Pack) m.pck=Digest(src);
                            continue;
                        }
                        using(var dst=File.Open(Path.Combine(target,name),FileMode.CreateNew)){
                            byte[] buf=new byte[65536]; int count;
                            while((count=src.Read(buf,0,buf.Length))>0){
                                if(dst.Length+count>entry.Length) throw new InvalidDataException();
                                dst.Write(buf,0,count);
                            }
                            if(dst.Length!=entry.Length) throw new InvalidDataException();
                        }
                    }
                }
                if(!names.Contains(Exe)||!names.Contains(Pack)) throw new InvalidDataException();
                if(target==null) m.expanded=total;
                else if(total!=m.expanded || !Matches(target,m)) throw new InvalidDataException();
            }
        }
    }
}

class Library {
    public readonly string Root,Key;
    string Index {get{return Path.Combine(Root,"installed.txt");}}
    public Library(string root,string key){
        Root=Path.GetFullPath(root); Key=key;
        Directory.CreateDirectory(Root);
    }
    public string[] Slots(){
        string[] ids=File.Exists(Index)?File.ReadAllLines(Index):new string[0];
        if(ids.Length>2) throw new InvalidDataException();
        foreach(var id in ids) if(!Regex.IsMatch(id,@"\Av-[a-f0-9]{32}\z")) throw new InvalidDataException();
        return ids;
    }
    public string DirectoryOf(string id){return Path.Combine(Root,id);}
    public Release Read(string id){
        return Release.Verify(File.ReadAllText(Path.Combine(DirectoryOf(id),"release.json")),Key);
    }
    public void Space(Release m){
        if(new DriveInfo(Path.GetPathRoot(Root)).AvailableFreeSpace < m.bytes+m.expanded+16777216)
            throw new IOException("Không đủ dung lượng trống.");
    }
    public void Install(string signed,string path,bool import){
        Release m=Release.Verify(signed,Key);
        var ids=Slots();
        if(ids.Length>0 && Read(ids[0]).sequence>m.sequence) throw new InvalidDataException();
        string id="v-"+Guid.NewGuid().ToString("N"),dir=DirectoryOf(id);
        Directory.CreateDirectory(dir);
        try{
            if(import){
                foreach(string f in new[]{Files.Exe,Files.Pack}) File.Copy(Path.Combine(path,f),Path.Combine(dir,f));
                if(!Files.Matches(dir,m)) throw new InvalidDataException("Thư mục không đúng bản D10.");
            }else Files.Inspect(path,dir,m);
            File.WriteAllText(Path.Combine(dir,"release.json"),signed);
            Files.Atomic(Index,id+(ids.Length>0?"\n"+ids[0]:""));
        }catch{Clean(id);throw;}
        if(ids.Length>1 && ids[1]!=ids[0]) Clean(ids[1]);
    }
    void Clean(string id){
        string dir=DirectoryOf(id);
        try{
            if(!Directory.Exists(dir) || (File.GetAttributes(dir)&FileAttributes.ReparsePoint)!=0)return;
            foreach(string name in new[]{Files.Exe,Files.Pack,"DOC-TRUOC.txt","release.json"}) File.Delete(Path.Combine(dir,name));
            Directory.Delete(dir,false);
        }catch(IOException){}catch(UnauthorizedAccessException){}
    }
    public void Rollback(){
        var ids=Slots();
        if(ids.Length!=2 || !Files.Matches(DirectoryOf(ids[1]),Read(ids[1])))throw new InvalidDataException();
        Files.Atomic(Index,ids[1]+"\n"+ids[0]);
    }
    public void Remove(){
        var ids=Slots();
        foreach(var id in ids)Read(id);
        File.Delete(Index);
        foreach(var id in ids)Clean(id);
    }
}

static class Network {
    static HttpWebResponse Open(string url,long start,int timeout){
        for(int hop=0;hop<5;hop++){
            var uri=new Uri(url);
            if(uri.Scheme!="https"|| !uri.IsDefaultPort || (uri.Host!="github.com" && uri.Host!="haixanhan.github.io"
                && uri.Host!="release-assets.githubusercontent.com" && uri.Host!="objects.githubusercontent.com"))
                throw new InvalidDataException();
            var req=(HttpWebRequest)WebRequest.Create(uri);
            req.UserAgent="GocChoi/1.0";req.AllowAutoRedirect=false;
            req.Timeout=req.ReadWriteTimeout=timeout;
            if(start>0)req.AddRange(start);
            var resp=(HttpWebResponse)req.GetResponse();
            if((int)resp.StatusCode<300)return resp;
            using(resp)url=new Uri(uri,resp.Headers["Location"]).AbsoluteUri;
        }
        throw new InvalidDataException();
    }
    public static string Fetch(){
        using(var resp=Open(Release.Feed,0,8000))
        using(var s=new StreamReader(resp.GetResponseStream())){
            char[] data=new char[16385];
            return new string(data,0,s.ReadBlock(data,0,data.Length));
        }
    }
    public static void Download(Release m,string path,Action<int> progress,ManualResetEventSlim gate,CancellationToken token){
        using(var file=new FileStream(path,FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)){
            if(file.Length>m.bytes)file.SetLength(0);
            if(file.Length<m.bytes){
                using(var response=Open(m.url,file.Length,30000)){
                    if(response.StatusCode==HttpStatusCode.OK)file.SetLength(0);
                    else if(response.StatusCode!=HttpStatusCode.PartialContent ||
                        response.Headers["Content-Range"]!="bytes "+file.Length+"-"+(m.bytes-1)+"/"+m.bytes){
                        file.SetLength(0);throw new InvalidDataException();
                    }
                    file.Position=file.Length;
                    using(var src=response.GetResponseStream()){
                        byte[] buf=new byte[65536];int count,last=-1;
                        while(true){
                            gate.Wait(token);
                            count=src.Read(buf,0,buf.Length);
                            if(count==0)break;
                            if(file.Position+count>m.bytes)throw new InvalidDataException();
                            file.Write(buf,0,count);
                            int pct=(int)(file.Position*100/m.bytes);
                            if(pct!=last){last=pct;progress(pct);}
                        }
                    }
                }
            }
            if(file.Length!=m.bytes)throw new IOException("Tải chưa đủ. Hãy thử lại.");
        }
        if(Files.Hash(path)!=m.sha256){File.Delete(path);throw new InvalidDataException("Gói tải không hợp lệ.");}
    }
}
