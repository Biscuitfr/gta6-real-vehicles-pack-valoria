// Valoria car recipe: rebuilds a car or an engine sound from the player's own levels.rpf or audio.rpf. The game file is only read.
// Copyright 2026 Valoria. CC BY-NC-SA 4.0.
// recipe.bin = "VRV1", then a deflate stream: archive name, block count, table (offset, stored size, size, sha256 before, sha256 after), then
// per block a list of (new byte count, new bytes, copy length, copy source in the joined stock blocks).
using System;using System.IO;using System.IO.Compression;using System.Security.Cryptography;using System.Text;using System.Collections.Generic;
public static class ValoriaRecipe{
  public class Block{public long At;public int Stored,Size;public byte[] Before,After;}
  static byte[] Sha(byte[] b,int o,int n){using(var s=SHA256.Create())return s.ComputeHash(b,o,n);}
  static bool Same(byte[] a,byte[] b){if(a.Length!=b.Length)return false;for(int i=0;i<a.Length;i++)if(a[i]!=b[i])return false;return true;}
  static long Num(BinaryReader r){long v=0;int s=0;while(true){byte b=r.ReadByte();v|=(long)(b&127)<<s;if(b<128)return v;s+=7;if(s>56)throw new InvalidDataException("Damaged recipe. Extract the whole ZIP again.");}}
  // zlib stream followed by zero padding
  public static byte[] Inflate(byte[] z,int size){
    var o=new byte[size];int k=0;
    using(var d=new DeflateStream(new MemoryStream(z,2,z.Length-2),CompressionMode.Decompress)){int n;while(k<size&&(n=d.Read(o,k,size-k))>0)k+=n;if(k!=size||d.ReadByte()!=-1)throw new InvalidDataException();}
    return o;
  }
  const string Wrong="this game file is not the unmodified GTA VI 1.0.2.1 file. Another build, or a mod that edited it. Nothing was changed.";
  // writes outDir\car\*.bin and outDir\patches.txt, returns the number of blocks
  public static int Build(string recipe,string game,string outDir,string name){
    using(var f=File.OpenRead(recipe)){
      var head=new byte[4];if(f.Read(head,0,4)!=4||Encoding.ASCII.GetString(head)!="VRV1")throw new InvalidDataException("Unknown recipe format.");
      using(var r=new BinaryReader(new BufferedStream(new DeflateStream(f,CompressionMode.Decompress),65536))){
        string arc=r.ReadString();if(arc!="levels.rpf"&&arc!="audio.rpf")throw new InvalidDataException("Unknown archive.");
        bool raw=arc=="audio.rpf";string sub=raw?"sound":"car";   // sound banks are stored as they are, car blocks are zlib streams
        game=Path.Combine(Path.GetDirectoryName(Path.GetFullPath(game)),arc);if(!File.Exists(game))throw new InvalidDataException("no "+arc+" beside levels.rpf. Nothing was changed.");
        int n=(int)Num(r);if(n<1||n>4096)throw new InvalidDataException("Damaged recipe.");var T=new List<Block>();long total=0;
        for(int i=0;i<n;i++){var b=new Block();b.At=Num(r);b.Stored=(int)Num(r);b.Size=(int)Num(r);b.Before=r.ReadBytes(32);b.After=r.ReadBytes(32);if(b.Stored<8||b.Stored>16000000||b.Size<1||b.Size>64000000||(raw&&b.Stored!=b.Size))throw new InvalidDataException("Damaged recipe.");total+=b.Size;T.Add(b);}
        if(total>1000000000)throw new InvalidDataException("Damaged recipe.");
        var src=new byte[total];long p=0;
        using(var g=new FileStream(game,FileMode.Open,FileAccess.Read,FileShare.ReadWrite)){
          foreach(var b in T){
            if(b.At+b.Stored>g.Length)throw new InvalidDataException(Wrong);
            var z=new byte[b.Stored];g.Position=b.At;int k=0,m;while(k<z.Length&&(m=g.Read(z,k,z.Length-k))>0)k+=m;byte[] o;
            try{if(k!=z.Length)throw new InvalidDataException();o=raw?z:Inflate(z,b.Size);}catch(InvalidDataException){throw new InvalidDataException(Wrong);}
            if(!Same(Sha(o,0,o.Length),b.Before))throw new InvalidDataException(Wrong);
            Buffer.BlockCopy(o,0,src,(int)p,o.Length);p+=o.Length;
          }
        }
        Directory.CreateDirectory(Path.Combine(outDir,sub));var t=new StringBuilder("# "+name+", game version 1.0.2.1\r\n");
        foreach(var b in T){
          var o=new byte[b.Size];int k=0;
          while(k<o.Length){
            long a=Num(r);if(a>o.Length-k)throw new InvalidDataException("Damaged recipe.");int q=0,m;while(q<a){m=r.Read(o,k+q,(int)a-q);if(m<=0)throw new InvalidDataException("Damaged recipe.");q+=m;}k+=(int)a;
            long c=Num(r);if(c>0){long s=Num(r);if(c>o.Length-k||s<0||s+c>total)throw new InvalidDataException("Damaged recipe.");Buffer.BlockCopy(src,(int)s,o,k,(int)c);k+=(int)c;}
          }
          if(!Same(Sha(o,0,o.Length),b.After))throw new InvalidDataException("Damaged recipe. Extract the whole ZIP again.");
          string fn=b.At.ToString("x")+".bin";File.WriteAllBytes(Path.Combine(outDir,sub,fn),o);t.Append(arc+"\t0x"+b.At.ToString("x")+"\t"+o.Length+"\t"+sub+"\\"+fn+"\r\n");
        }
        File.WriteAllText(Path.Combine(outDir,"patches.txt"),t.ToString(),new ASCIIEncoding());return n;
      }
    }
  }
}
