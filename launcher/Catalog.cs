using System;
using System.IO;
using System.Security.Cryptography;

class Catalog {
    static void Main(string[] args) {
        var cp = new CspParameters(24) { KeyContainerName="GocChoi.Publisher.v1",
            Flags=CspProviderFlags.NoPrompt | CspProviderFlags.UseNonExportableKey };
        if(args[0]!="init") cp.Flags = CspProviderFlags.NoPrompt | CspProviderFlags.UseExistingKey;
        using(var rsa=new RSACryptoServiceProvider(3072,cp)){
            var pub=rsa.ToXmlString(false);
            if(args[0]=="init"){
                using(var w=new StreamWriter(File.Open(args[1], FileMode.CreateNew))) w.Write(pub);
                return;
            }
            if(pub!=File.ReadAllText(args[1])) throw new Exception("Wrong signing key");
            var m=new Release { sequence=int.Parse(args[4]), version=args[5],
                url=Release.Prefix+args[3]+"/"+Path.GetFileName(args[2]),
                bytes=new FileInfo(args[2]).Length, sha256=Files.Hash(args[2]) };
            if(m.sequence==10 && (m.sha256!="a5aba7d946f13547f373510174e7f1a93da1359a7ca778ea4339dedada8c60db" || m.version!="D10"))
                throw new Exception("Unexpected D10");
            Files.Inspect(args[2],null,m);
            var signed=Release.Sign(m,rsa);
            Release.Verify(signed,pub);
            Files.Atomic(args[6],signed);
            Console.WriteLine("Signed "+m.version+" "+m.sha256);
        }
    }
}
