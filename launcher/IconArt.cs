using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;

class IconArt {
    static readonly string[] pixels={
        "....tttttttt....",
        "..tttttttttttt..",
        ".ttttttyytttytt.",
        ".tttttyooyttytt.",
        "tttttyorroytwttt",
        "ttttyorroorytttt",
        "tttyorroorro yttt".Replace(" ",""),
        "ttyooooooooooytt",
        "trrrrrrrrrrrrrrt",
        "tttyyyyyyyyyyttt",
        "tttwwtwwwwrwwttt",
        "tttwtttwwwwb wttt".Replace(" ",""),
        ".ttwwtwwwwwwwtt.",
        ".ttyyyyyyyyyytt.",
        "..tttttttttttt..",
        "....tttttttt...."
    };
    static void Main(){
        int[] sizes={16,24,32,48,64,96,128,256};
        using(var writer=new BinaryWriter(File.Create("GocPhoNho.ico"))){
            writer.Write((short)0);writer.Write((short)1);writer.Write((short)sizes.Length);
            int offset=6+16*sizes.Length;
            foreach(int n in sizes){
                using(var bitmap=new Bitmap(n,n))
                using(var png=new MemoryStream()){
                    for(int y=0;y<n;y++)for(int x=0;x<n;x++){
                        char c=pixels[y*16/n][x*16/n];
                        int rgb=c=='t'?0x103638:c=='y'?0xffc464:c=='o'?0xff863e:
                            c=='r'?0xd54a32:c=='b'?0x1c9485:0xffedba;
                        if(c!='.')bitmap.SetPixel(x,y,Color.FromArgb(rgb | unchecked((int)0xff000000)));
                    }
                    bitmap.Save(png,ImageFormat.Png);
                    if(n==256)File.WriteAllBytes("GocPhoNho.png",png.ToArray());
                    writer.Write((byte)n);writer.Write((byte)n);writer.Write((short)0);
                    writer.Write((short)1);writer.Write((short)32);writer.Write((int)png.Length);
                    writer.Write(offset);
                    long pos=writer.BaseStream.Position;
                    writer.BaseStream.Position=offset;writer.Write(png.ToArray());
                    offset+=(int)png.Length;writer.BaseStream.Position=pos;
                }
            }
        }
    }
}
