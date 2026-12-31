using System;
using System.IO;
using System.Diagnostics;
using System.Reflection;
using System.Threading;
using System.Threading.Tasks;
using System.Net;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Markup;
using System.Windows.Threading;
using System.Windows.Shapes;
using Path=System.IO.Path;
using System.Linq;
using System.Security.Cryptography;

[assembly: AssemblyTitle("Góc phố nhỏ")]
[assembly: AssemblyProduct("Góc phố nhỏ")]
[assembly: AssemblyDescription("Góc phố nhỏ")]
class Program {
    [System.Runtime.InteropServices.ComImport, System.Runtime.InteropServices.Guid("000214F9-0000-0000-C000-000000000046"),
     System.Runtime.InteropServices.InterfaceType(System.Runtime.InteropServices.ComInterfaceType.InterfaceIsIUnknown)]
    interface IShellLinkW {
        void GetPath([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)]System.Text.StringBuilder path,int count,IntPtr data,int flags);
        void GetIDList(); void SetIDList(); void GetDescription();
        void SetDescription([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)]string text);
        void GetWorkingDirectory();
        void SetWorkingDirectory([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)]string path);
        void GetArguments(); void SetArguments(); void GetHotkey(); void SetHotkey(); void GetShowCmd(); void SetShowCmd();
        void GetIconLocation([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)]System.Text.StringBuilder path,int count,out int index);
        void SetIconLocation([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)]string path,int index);
        void SetRelativePath(); void Resolve();
        void SetPath([System.Runtime.InteropServices.MarshalAs(System.Runtime.InteropServices.UnmanagedType.LPWStr)]string path);
    }
    static IShellLinkW NewLink(){
        return (IShellLinkW)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("00021401-0000-0000-C000-000000000046")));
    }
    public static bool MatchesLink(string path,string target,bool icon){
        if(!File.Exists(path))return false;
        var link=NewLink();
        ((System.Runtime.InteropServices.ComTypes.IPersistFile)link).Load(path,0);
        var value=new System.Text.StringBuilder(1024);
        link.GetPath(value,value.Capacity,IntPtr.Zero,0);
        if(!string.Equals(value.ToString(),target,StringComparison.OrdinalIgnoreCase))return false;
        if(!icon)return true;
        int index;
        link.GetIconLocation(value,value.Capacity,out index);
        return index==0 && string.Equals(value.ToString(),target,StringComparison.OrdinalIgnoreCase);
    }
    static readonly string Home=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"GocChoi");
    static readonly string Target=Path.Combine(Home,"GocChoi.exe");
    const string LinkName="Góc phố nhỏ.lnk";
    public static Stream Resource(string name){return Assembly.GetExecutingAssembly().GetManifestResourceStream(name);}
    public static string Text(string name){using(var r=new StreamReader(Resource(name)))return r.ReadToEnd();}
    public static bool Ask(string s){return MessageBox.Show(s,"Góc phố nhỏ",MessageBoxButton.YesNo,MessageBoxImage.Question)==MessageBoxResult.Yes;}
    public static void CopyApp(string source,string target,string programs,string desktop){
        Directory.CreateDirectory(Path.GetDirectoryName(target));
        string tmp=target+"."+Guid.NewGuid().ToString("N");
        File.Copy(source,tmp);
        if(File.Exists(target))File.Replace(tmp,target,null);else File.Move(tmp,target);
        foreach(string folder in new[]{programs,desktop}){
            if(string.IsNullOrWhiteSpace(folder))throw new DirectoryNotFoundException();
            Directory.CreateDirectory(folder);
            var link=NewLink();
            link.SetPath(target);
            link.SetWorkingDirectory(Path.GetDirectoryName(target));
            link.SetIconLocation(target,0);
            link.SetDescription("Góc phố nhỏ");
            ((System.Runtime.InteropServices.ComTypes.IPersistFile)link).Save(Path.Combine(folder,LinkName),true);
        }
        foreach(string name in new[]{"Góc Chơi.lnk","Góc Choi.lnk"}){
            string old=Path.Combine(programs,name);
            if(MatchesLink(old,target,false))File.Delete(old);
        }
    }
    [STAThread] public static void Main(){
        try{
            string current=Assembly.GetExecutingAssembly().Location;
            if(!string.Equals(current,Target,StringComparison.OrdinalIgnoreCase)){
                if(!Ask("Cài Góc phố nhỏ cho tài khoản Windows này?\n\n"+Home+"\n\nTạo lối tắt trên Desktop và trong menu Start. Game được cài riêng sau khi mở launcher."))return;
                CopyApp(current,Target,Environment.GetFolderPath(Environment.SpecialFolder.Programs),
                    Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory));
                Process.Start(Target);return;
            }
            bool owner;
            using(var mutex=new Mutex(true,@"Local\GocChoi.Launcher",out owner)){
                if(!owner){MessageBox.Show("Góc phố nhỏ đang mở.");return;}
                ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
                var app=new Application();
                var ui=new Launcher(Home);
                ui.Start();
                app.Run(ui.Window);
            }
        }catch(Exception e){MessageBox.Show("Không thể mở Góc phố nhỏ. Hãy đóng bản đang chạy và thử lại.\n"+e.Message,"Góc phố nhỏ");}
    }
}

class Launcher {
    public readonly Window Window;
    readonly Button go,extra,options;
    readonly CheckBox auto;
    readonly ProgressBar bar;
    readonly TextBlock msg;
    TextBlock badge;
    readonly string home,key,d10,cache,location;
    readonly Func<string> fetch;
    string signed;
    Release available,installed;
    Library lib;
    bool busy,checking,running,closing,failed;
    CancellationTokenSource cancel;
    ManualResetEventSlim gate;
    DateTime checkedAt=DateTime.MinValue;
    readonly DispatcherTimer timer=new DispatcherTimer();
    T Find<T>(string name) where T:class{return (T)Window.FindName(name);}
    static Brush ColorOf(string s){return (Brush)new BrushConverter().ConvertFromString(s);}
    public Launcher(string folder):this(folder,Program.Text("key"),Program.Text("d10"),Network.Fetch){}
    internal Launcher(string folder,string publicKey,string first,Func<string> getChannel){
        home=folder;key=publicKey;d10=first;fetch=getChannel;
        cache=Path.Combine(home,"channel.json");location=Path.Combine(home,"library.txt");
        signed=d10;available=Release.Verify(d10,key);
        if(File.Exists(cache))try{Accept(File.ReadAllText(cache),false);}catch(Exception){}
        lib=new Library(File.Exists(location)?File.ReadAllText(location):Path.Combine(home,"Games","PhoNhaMinh"),key);
        using(var x=Program.Resource("ui"))Window=(Window)XamlReader.Load(x);
        using(var image=Program.Resource("logo")){
            var logo=BitmapFrame.Create(image,BitmapCreateOptions.None,BitmapCacheOption.OnLoad);
            Window.Icon=logo;Find<Image>("Logo").Source=logo;
        }
        go=Find<Button>("Go");extra=Find<Button>("Extra");options=Find<Button>("Options");
        auto=Find<CheckBox>("Auto");bar=Find<ProgressBar>("Bar");msg=Find<TextBlock>("Message");
        using(var stream=Program.Resource("town")){
            var bmp=BitmapFrame.Create(stream,BitmapCreateOptions.None,BitmapCacheOption.OnLoad);
            Find<Image>("Town").Source=bmp;Cards(bmp);
        }
        auto.IsChecked=!File.Exists(Path.Combine(home,"manual"));
        auto.Click+=delegate{
            try{SetAuto(auto.IsChecked==true);if(auto.IsChecked==true)Check(true);}
            catch(Exception e){Error(e);}
        };
        go.Click+=delegate{Primary();};
        extra.Click+=delegate{if(cancel!=null){cancel.Cancel();gate.Set();}else Play();};
        options.Click+=delegate{Menu();};
        Window.Closing+=(s,e)=>{
            if(busy){
                e.Cancel=true;
                if(cancel!=null && Program.Ask("Dừng tải và đóng launcher? Tệp tải dở được giữ lại.")){
                    closing=true;cancel.Cancel();gate.Set();
                }else if(cancel==null)msg.Text="Đang hoàn tất thao tác. Vui lòng đợi.";
            }else{closing=true;timer.Stop();}
        };
        Window.SizeChanged+=delegate{
            double w=Window.ActualWidth;
            Find<Image>("Town").Opacity=w<980?.42:1;
        };
        LoadInstalled();Render(null);
    }
    void SetAuto(bool enabled){
        string f=Path.Combine(home,"manual");
        if(enabled)File.Delete(f);else Files.Atomic(f,"manual");
        auto.IsChecked=enabled;
    }
    void Cards(BitmapSource bmp){
        var grid=Find<UniformGrid>("Cards");
        for(int i=0;i<5;i++){
            var panel=new StackPanel();
            var cover=new Grid{Height=90,Background=ColorOf(i==1?"#753D39":"#213B40"),ClipToBounds=true};
            if(i==0){
                var img=new Image{Source=bmp,Stretch=Stretch.UniformToFill};
                RenderOptions.SetBitmapScalingMode(img,BitmapScalingMode.NearestNeighbor);
                cover.Children.Add(img);
            }else if(i==1){
                var c=new Canvas{Width=120,Height=60};
                Shape(c,"#D44F35","M78 9H100V45H78Z");
                Shape(c,"#FFCE62","M89 16L96 23 89 30 82 23Z");
                Shape(c,"#3E2227","M4 52H12V45H19V36H26V25H31V14H35V27H42V31H31V40H24V49H16V55H4Z");
                Shape(c,"#395D38","M44 19H83V55H44Z");
                Shape(c,"#679756","M44 19H83V48H44Z");
                Shape(c,"#FFE392","F1 M54 19H57V55H54Z M69 19H72V55H69Z M44 26H83V29H44Z M44 38H83V41H44Z");
                foreach(var p in new[]{new Point(18,35),new Point(33,14),new Point(41,28),new Point(98,42),new Point(108,31)}){
                    var flower=Shape(c,"#FFCA44","M4 0H8V4H12V8H8V12H4V8H0V4H4Z");
                    Canvas.SetLeft(flower,p.X-6);Canvas.SetTop(flower,p.Y-6);
                }
                cover.Children.Add(new Viewbox{Child=c,Margin=new Thickness(4)});
            }else{
                var icon=new Canvas{Width=32,Height=32,HorizontalAlignment=HorizontalAlignment.Center,VerticalAlignment=VerticalAlignment.Center};
                Shape(icon,"#8CA49F","M8 14V7H11V4H21V7H24V14H28V29H4V14Z M12 14H20V8H12Z M14 19H18V24H14Z");
                cover.Children.Add(icon);
            }
            panel.Children.Add(cover);
            panel.Children.Add(new TextBlock{Text=new[]{"Phố Nhà Mình","Game Tết","Game 03","Game 04","Game 05"}[i],
                FontSize=15,FontWeight=FontWeights.SemiBold,Foreground=ColorOf(i==0?"#FFE0A4":"#D0DDD6"),
                TextAlignment=TextAlignment.Center,Margin=new Thickness(0,7,0,3)});
            var label=new TextBlock{Text="Coming soon",TextAlignment=TextAlignment.Center,FontSize=14,Foreground=ColorOf("#BED6CB")};
            if(i==0)badge=label;
            panel.Children.Add(label);
            grid.Children.Add(new Border{Margin=new Thickness(6,0,6,0),Background=ColorOf("#1A3237"),
                IsEnabled=i==0,Focusable=false,BorderBrush=ColorOf(i==0?"#FFCC75":"#456064"),
                BorderThickness=new Thickness(i==0?2:1),CornerRadius=new CornerRadius(9),Child=panel});
        }
    }
    static System.Windows.Shapes.Path Shape(Canvas c,string fill,string data){
        var p=new System.Windows.Shapes.Path{Fill=ColorOf(fill),Data=Geometry.Parse(data)};c.Children.Add(p);return p;
    }
    void Accept(string value,bool save){
        Release r=Release.Verify(value,key);
        if(r.sequence<available.sequence || (r.sequence==available.sequence && r.sha256!=available.sha256))
            throw new InvalidDataException("Danh mục cũ hoặc không nhất quán.");
        if(save)Files.Atomic(cache,value);
        available=r;signed=value;
    }
    void LoadInstalled(){
        var ids=lib.Slots();installed=ids.Length==0?null:lib.Read(ids[0]);
        if(installed!=null && installed.sequence>available.sequence)
            Accept(File.ReadAllText(Path.Combine(lib.DirectoryOf(ids[0]),"release.json")),false);
    }
    bool Update {get{return installed!=null && installed.sequence<available.sequence;}}
    bool Active(){
        foreach(var p in Process.GetProcessesByName("PhoNhaMinh"))using(p){if(!p.HasExited)return true;}
        return running;
    }
    public void Start(){
        timer.Interval=TimeSpan.FromMinutes(30);timer.Tick+=delegate{Check(true);};timer.Start();
        Window.Loaded+=delegate{go.Focus();Check(true);};
    }
    void Render(string note){
        if(busy)return;
        go.IsEnabled=!running;options.IsEnabled=!running;auto.IsEnabled=true;
        bar.Visibility=Visibility.Collapsed;
        badge.Text=installed==null?"Chưa cài đặt":installed.version+(running?" · Đang chơi":" · Đã cài");
        go.Content=running?"Đang chơi":installed==null?"⇩   Cài đặt":Update?"Cập nhật "+available.version:"▶   Chơi ngay";
        extra.Content="Chơi bản đã cài";extra.Visibility=Update&&!running?Visibility.Visible:Visibility.Collapsed;
        msg.Text=note??(installed==null?available.version+"  ·  Tải về "+(available.bytes/1000000.0).ToString("F1")+" MB":
            Update?"Đã có bản "+available.version:installed.version+"  ·  Sẵn sàng chơi");
    }
    async void Check(bool automatic){
        if(checking||busy||closing)return;
        checking=true;
        msg.Text="Đang kiểm tra phiên bản…";
        string note=null;
        try{
            var value=await Task.Run(fetch);
            if(busy||closing)return;
            Accept(value,true);checkedAt=DateTime.UtcNow;failed=false;
        }catch(Exception e){
            failed=true;
            note=e is WebException?(installed==null?"Dùng danh mục đã lưu · "+available.version+" · "+(available.bytes/1000000.0).ToString("F1")+" MB":
                "Chưa kết nối kênh cập nhật. Có thể chơi bản đã cài."):"Không xác minh được bản mới. Đã giữ bản cũ.";
        }finally{checking=false;}
        Render(note);
        if(automatic && !failed && auto.IsChecked==true && Update && !Active())Install(false,null);
    }
    async void Primary(){
        if(busy){
            if(cancel==null)return;
            if(gate.IsSet){gate.Reset();go.Content="Tiếp tục";msg.Text="Đã tạm dừng tải.";}
            else{gate.Set();go.Content="Tạm dừng";}
            return;
        }
        if(installed==null){Choose(null);return;}
        if(Update){Install(false,null);return;}
        if(checking || (!failed && (DateTime.UtcNow-checkedAt).TotalMinutes>=30)){
            if(!checking)Check(true);
            while(checking)await Task.Delay(100);
            if(busy||Update||closing)return;
        }
        Play();
    }
    void Choose(string import){
        using(var dialog=new System.Windows.Forms.FolderBrowserDialog()){
            dialog.Description=import==null?"Chọn thư mục chứa game. Góc phố nhỏ sẽ tạo thư mục PhoNhaMinh riêng.":"Chọn thư mục chứa bản D10 đã giải nén.";
            dialog.SelectedPath=import==null?Path.Combine(home,"Games"):Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
            if(dialog.ShowDialog()!=System.Windows.Forms.DialogResult.OK)return;
            try{
                string folder=import==null?Path.Combine(dialog.SelectedPath,"PhoNhaMinh"):lib.Root;
                var m=import==null?available:Release.Verify(d10,key);
                if(!Program.Ask((import==null?"Cài ":"Sao chép ")+m.version+" vào\n"+folder+
                    "\n\nCần khoảng "+Math.Ceiling((m.bytes+m.expanded+16777216)/1000000.0)+" MB trống. Tiếp tục?"))return;
                var selected=new Library(folder,key);
                if(selected.Slots().Length>0)throw new IOException("Thư mục đã chứa game. Chọn thư mục khác.");
                selected.Space(m);
                Files.Atomic(location,folder);lib=selected;
                Install(false,import==null?null:dialog.SelectedPath);
            }catch(Exception e){Error(e);}
        }
    }

    void LockUI(string message){
        busy=true;go.IsEnabled=options.IsEnabled=auto.IsEnabled=false;
        extra.Visibility=Visibility.Collapsed;
        msg.Text=message;
    }
    async void Install(bool repair,string import){
        if(busy||closing)return;
        if(Active()){Render("Hãy thoát game trước khi cài đặt.");return;}
        string note=null;
        LockUI("Chuẩn bị cài đặt…");
        try{
            string data=import!=null?d10:repair?File.ReadAllText(Path.Combine(lib.DirectoryOf(lib.Slots()[0]),"release.json")):signed;
            var m=Release.Verify(data,key);
            lib.Space(m);
            string path=import??Path.Combine(home,m.sha256+".part");
            if(import==null){
                cancel=new CancellationTokenSource();gate=new ManualResetEventSlim(true);
                go.Content="Tạm dừng";go.IsEnabled=true;
                extra.Visibility=Visibility.Visible;extra.Content="Hủy";
                bar.Visibility=Visibility.Visible;bar.Value=0;
                string label=installed==null?"Đang tải ":"Đang cập nhật ";
                msg.Text=label+m.version+"…";
                var token=cancel.Token;
                await Task.Run(()=>Network.Download(m,path,pct=>Window.Dispatcher.Invoke(()=>{
                    bar.Value=pct;
                    if(gate.IsSet)msg.Text=label+m.version+"  ·  "+pct+"%";
                }),gate,token));
                token.ThrowIfCancellationRequested();
            }
            LockUI("Đang kiểm tra và cài đặt…");
            DisposeTransfer();
            if(Active())throw new IOException("Hãy đóng game rồi thử lại.");
            await Task.Run(()=>lib.Install(data,path,import!=null));
            LoadInstalled();
            note="Đã cài "+m.version+" thành công.";
            if(import==null)try{File.Delete(path);}catch(IOException){}catch(UnauthorizedAccessException){}
        }catch(OperationCanceledException){note="Đã dừng. Lần tải sau sẽ tiếp tục nếu máy chủ hỗ trợ.";}
        catch(Exception e){Error(e);note="Không thể cài đặt. Hãy thử lại.";}
        finally{
            DisposeTransfer();busy=false;Render(note);
            if(closing)Window.Close();
        }
    }
    void DisposeTransfer(){
        if(cancel!=null){cancel.Dispose();cancel=null;}
        if(gate!=null){gate.Dispose();gate=null;}
    }
    async void Play(){
        if(busy||installed==null||closing)return;
        if(Active()){Render("Game đang chạy.");return;}
        LockUI("Đang xác minh tệp game…");
        try{
            string dir=lib.DirectoryOf(lib.Slots()[0]);
            if(!await Task.Run(()=>Files.Matches(dir,installed))){
                busy=false;
                if(Program.Ask("Tệp game thiếu hoặc đã thay đổi. Tải lại bản đã cài?"))Install(true,null);
                else Render("Chọn Quản lý để sửa game.");
                return;
            }
            if(Active())throw new IOException("Game đang chạy.");
            var proc=Process.Start(new ProcessStartInfo(Path.Combine(dir,Files.Exe)){WorkingDirectory=dir,UseShellExecute=false});
            running=true;busy=false;Render("Chúc bạn chơi vui!");
            using(proc){
                await Task.Run(()=>proc.WaitForExit());
                running=false;
                if(closing)return;
                if(proc.ExitCode!=0){Render("Game đã dừng bất thường. Chọn Quản lý để sửa hoặc khôi phục.");return;}
            }
            Render(null);Check(true);
        }catch(Exception e){busy=false;running=false;Error(e);Render("Không thể mở game. Kiểm tra trong Quản lý.");}
    }
    void Item(ContextMenu menu,string label,Action action){
        var item=new MenuItem{Header=label,Padding=new Thickness(10,6,14,6)};
        item.Click+=delegate{
            try{if(!busy&&!closing)action();}catch(Exception e){Error(e);}
        };
        menu.Items.Add(item);
    }
    void Menu(){
        var menu=new ContextMenu{PlacementTarget=options,Placement=PlacementMode.Bottom,FontSize=15};
        Item(menu,"Kiểm tra cập nhật",()=>Check(true));
        if(installed==null)Item(menu,"Nhập bản D10 có sẵn",()=>Choose("D10"));
        else{
            Item(menu,"Mở thư mục game",()=>Process.Start("explorer.exe","\""+lib.DirectoryOf(lib.Slots()[0])+"\""));
            Item(menu,"Sửa game",()=>Install(true,null));
            if(lib.Slots().Length==2)Item(menu,"Khôi phục bản trước",()=>{
                if(!Active()&&Program.Ask("Khôi phục phiên bản trước và tắt cập nhật tự động? Bản lưu không thay đổi.")){
                    SetAuto(false);lib.Rollback();LoadInstalled();Render("Đã khôi phục. Tự động cập nhật đã tắt.");
                }
            });
            Item(menu,"Gỡ game",()=>{
                if(Active()){Render("Hãy đóng game trước khi gỡ.");return;}
                if(Program.Ask("Gỡ các bản Phố Nhà Mình do launcher quản lý? Giữ lại bản lưu và cài đặt.")){
                    lib.Remove();LoadInstalled();Render("Đã gỡ game.");
                }
            });
        }
        menu.IsOpen=true;
    }
    void Error(Exception e){
        try{File.AppendAllText(Path.Combine(home,"launcher.log"),DateTime.Now+" "+e.GetType().Name+" "+e.Message+Environment.NewLine);}catch(IOException){}catch(UnauthorizedAccessException){}
        if(!closing)MessageBox.Show(Window,e is WebException?"Không thể kết nối máy chủ. Hãy kiểm tra mạng rồi thử lại.":e.Message,"Góc phố nhỏ");
    }
}
