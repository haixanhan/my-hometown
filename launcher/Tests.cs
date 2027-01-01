using System;
using System.IO;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Security.Cryptography;
using System.Diagnostics;
using System.Net;

class Tests {
    static void Automatic(string home,string key,string first,string next,string zip,Release m,string updateZip=null){
        var lib=new Library(Path.Combine(home,"Games","PhoNhaMinh"),key);
        lib.Install(first,zip,false);
        // Simulate a fully downloaded update after a restart. No fixture is published.
        File.Copy(updateZip??zip,Path.Combine(home,m.sha256+".part"));
        var ui=new Launcher(home,key,first,()=>next);
        var w=ui.Window;w.ShowActivated=false;w.ShowInTaskbar=false;w.Left=-5000;
        ui.Start();w.Show();
        var limit=Stopwatch.StartNew();
        var message=(TextBlock)w.FindName("Message");
        while(!message.Text.Contains(m.version+" thành công") && limit.Elapsed.TotalSeconds<60){
            System.Windows.Forms.Application.DoEvents();
            Thread.Sleep(30);
        }
        Expect(lib.Read(lib.Slots()[0]).sequence==m.sequence && lib.Slots().Length==2 &&
            Files.Matches(lib.DirectoryOf(lib.Slots()[0]),m),"WPF automatic update "+m.version);
        lib.Rollback();
        Expect(lib.Read(lib.Slots()[0]).sequence==Release.Verify(first,key).sequence,"restore previous build");
        w.Close();lib.Remove();
    }
    static void Expect(bool ok,string name){
        if(!ok)throw new Exception(name);
        Console.WriteLine("OK "+name);
    }
    static void Reject(Action f,string n){
        try{f();}catch(InvalidDataException){Console.WriteLine("Rejected "+n);return;}
        throw new Exception(n);
    }
    static void Shot(string home,string path,int width){
        var ui=new Launcher(home);
        var w=ui.Window;
        w.Width=width;w.Height=800;w.ShowActivated=false;w.ShowInTaskbar=false;w.Left=-5000;w.Top=-5000;w.Show();
        w.UpdateLayout();
        var grid=(UniformGrid)w.FindName("Cards");
        Expect(grid.Children.Count==5 && !grid.Children[1].IsEnabled && !grid.Children[4].IsEnabled,"library");
        var panel=(FrameworkElement)w.Content;
        var bmp=new RenderTargetBitmap((int)panel.ActualWidth,(int)panel.ActualHeight,96,96,PixelFormats.Pbgra32);
        bmp.Render(panel);
        var png=new PngBitmapEncoder();png.Frames.Add(BitmapFrame.Create(bmp));
        using(var s=File.Create(path))png.Save(s);
        w.Close();
    }
    [STAThread] static int Main(string[] args){
        try{
            var root=Path.Combine(Path.GetTempPath(),"gocchoi-test-"+Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(root);Console.WriteLine(root);
            var app=new Application{ShutdownMode=ShutdownMode.OnExplicitShutdown};
            var build=AppDomain.CurrentDomain.BaseDirectory;
            if(args.Length==3){
                var pub=Program.Text("key");
                var initial=Program.Text("d10");
                var candidate=File.ReadAllText(args[1]);
                var release=Release.Verify(candidate,pub);
                if(args[2]=="live"){
                    ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
                    Expect(Release.Verify(Network.Fetch(),pub).sha256==release.sha256,"published channel");
                    args[2]=Path.Combine(root,"online.zip");
                    Network.Download(release,args[2],p=>{},new ManualResetEventSlim(true),CancellationToken.None);
                }
                Automatic(Path.Combine(root,"upgrade"),pub,initial,candidate,args[0],release,args[2]);
                return 0;
            }
            var setup=Path.Combine(build,"GocPhoNho-Setup.exe");
            var dest=Path.Combine(root,"GocChoi.exe");
            string startFolder=Path.Combine(root,"Start"),desktop=Path.Combine(root,"Desktop");
            Directory.CreateDirectory(startFolder);
            dynamic shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
            string old=Path.Combine(startFolder,"Góc Chơi.lnk");
            dynamic previous=shell.CreateShortcut(old);
            previous.TargetPath=dest;previous.Save();
            Program.CopyApp(setup,dest,startFolder,desktop);
            Program.CopyApp(setup,dest,startFolder,desktop);
            Expect(Files.Hash(setup)==Files.Hash(dest)&&!File.Exists(old),"upgrade");
            foreach(var folder in new[]{startFolder,desktop}){
                string path=Path.Combine(folder,"Góc phố nhỏ.lnk");
                Expect(File.Exists(path)&&Directory.GetFiles(folder,"*.lnk").Length==1 &&
                    Program.MatchesLink(path,dest,true),"shortcut "+folder);
            }
            var key=Program.Text("key");var signed=Program.Text("d10");
            var m=Release.Verify(signed,key);
            Shot(root,Path.Combine(build,"preview.png"),1160);
            string zip=args[0];
            if(args.Length>1){
                ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
                if(args[1]=="live")Expect(Release.Verify(Network.Fetch(),key).sha256==m.sha256,"online feed");
                zip=Path.Combine(root,"download.part");
                using(var src=File.OpenRead(args[0]))using(var dst=File.Create(zip)){
                    byte[] prefix=new byte[1000000];src.Read(prefix,0,prefix.Length);dst.Write(prefix,0,prefix.Length);
                }
                Network.Download(m,zip,p=>{},new ManualResetEventSlim(true),CancellationToken.None);
                Expect(Files.Hash(zip)==m.sha256,"resumed D10 download");
            }
            var lib=new Library(Path.Combine(root,"Games","PhoNhaMinh"),key);
            lib.Install(signed,zip,false);
            string id=lib.Slots()[0],dir=lib.DirectoryOf(id);
            Expect(Files.Matches(dir,m),"D10 install");
            Shot(root,Path.Combine(build,"installed.png"),850);
            var start=new ProcessStartInfo(Path.Combine(dir,Files.Exe),"--resolution 640x360 --log-file \""+Path.Combine(root,"game.log")+"\""){WorkingDirectory=dir,UseShellExecute=false};
            start.EnvironmentVariables["APPDATA"]=root;
            using(var game=Process.Start(start)){
                try{
                    var wait=Stopwatch.StartNew();
                    while(!game.HasExited && game.MainWindowHandle==IntPtr.Zero && wait.Elapsed.TotalSeconds<35){
                        Thread.Sleep(250);game.Refresh();
                    }
                    Thread.Sleep(5000);
                    Expect(!game.HasExited && game.CloseMainWindow() && game.WaitForExit(30000) && game.ExitCode==0,
                        "game launch and normal window close");
                    Expect(!File.ReadAllText(Path.Combine(root,"game.log")).Contains("ERROR:"),"clean game log");
                }finally{if(!game.HasExited)game.Kill();}
            }
            var imported=new Library(Path.Combine(root,"import"),key);
            imported.Install(signed,dir,true);
            imported.Remove();
            Expect(Files.Matches(dir,m),"import and uninstall preserve original");
            using(var rsa=new RSACryptoServiceProvider(2048,new CspParameters(24){Flags=CspProviderFlags.CreateEphemeralKey})){
                var other=rsa.ToXmlString(false);
                Reject(()=>Release.Verify(signed,other),"foreign signature");
                var fake=new Library(Path.Combine(root,"fixture"),other);
                var first=Release.Sign(m,rsa);
                fake.Install(first,zip,false);
                m.sequence=11;m.version="Fixture11";
                var next=Release.Sign(m,rsa);
                Automatic(Path.Combine(root,"automatic"),other,first,next,zip,m);
                var bad=Path.Combine(root,"corrupt.zip");File.WriteAllText(bad,"bad");
                Reject(()=>fake.Install(next,bad,false),"corrupt archive");
                Expect(fake.Read(fake.Slots()[0]).sequence==10,"failed update preserved D10");
                fake.Install(next,zip,false);
                Expect(fake.Read(fake.Slots()[0]).sequence==11,"update");
                fake.Rollback();
                Expect(fake.Read(fake.Slots()[0]).sequence==10,"rollback");
                File.Delete(Path.Combine(fake.DirectoryOf(fake.Slots()[0]),Files.Pack));
                Expect(!Files.Matches(fake.DirectoryOf(fake.Slots()[0]),m),"damage detected");
                fake.Install(next,zip,false);
                Expect(Files.Matches(fake.DirectoryOf(fake.Slots()[0]),m),"repair");
                fake.Remove();
            }
            lib.Remove();
            Expect(lib.Slots().Length==0,"uninstall");
            Console.WriteLine("Launcher tests failures: 0");
            return 0;
        }catch(Exception e){Console.Error.WriteLine(e);return 1;}
    }
}
