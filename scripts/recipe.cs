// Valoria car recipe: rebuilds a car or an engine sound from the player's own levels.rpf or audio.rpf. The game file is only read.
// Copyright 2026 Valoria. CC BY-NC-SA 4.0.
// recipe.bin = "VRV1", then a deflate stream: archive name, block count, table (offset, stored size, size, sha256 before, sha256 after), then
// per block a list of (new byte count, new bytes, copy length, copy source in the joined stock blocks).
// Beside each car\*.bin a car\*.z is made: the same block packed as levels.rpf stores it, for the native engines.
using System;using System.IO;using System.IO.Compression;using System.Security.Cryptography;using System.Text;using System.Collections.Generic;using System.Threading.Tasks;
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
  // Two packs made apart can each hold their own rows of one table of the game (car lamps). Gives the block with the rows of both,
  // from the game's own block; null if both changed the same byte in two ways. The game file is only read.
  public static byte[] Merge(string game,long at,byte[] mine,byte[] other){
    if(mine.Length!=other.Length)return null;byte[] own;
    using(var g=new FileStream(game,FileMode.Open,FileAccess.Read,FileShare.ReadWrite)){
      var z=new byte[(int)Math.Min(mine.Length+mine.Length/100+4096L,g.Length-at)];g.Position=at;int k=0,m;while(k<z.Length&&(m=g.Read(z,k,z.Length-k))>0)k+=m;
      own=new byte[mine.Length];k=0;using(var d=new DeflateStream(new MemoryStream(z,2,z.Length-2),CompressionMode.Decompress))while(k<own.Length&&(m=d.Read(own,k,own.Length-k))>0)k+=m;
      if(k!=own.Length)throw new InvalidDataException(Wrong(game));
    }
    var o=new byte[own.Length];
    for(int i=0;i<o.Length;i++){if(mine[i]!=own[i]&&other[i]!=own[i]&&mine[i]!=other[i])return null;o[i]=mine[i]!=own[i]?mine[i]:other[i];}
    return o;
  }
  static string Wrong(string game){return "this game file is not the unmodified GTA VI 1.0.2.1 file: "+game+". Another car mod wrote into it, or it is another build. Put the original file back (uninstall that mod, or use your own untouched copy), then try again. Nothing was changed.";}
  const string Cut="this download is incomplete. Extract the whole ZIP again. Nothing was changed.";
  // writes outDir\car\*.bin and *.z and outDir\patches.txt, returns the number of blocks
  public static int Build(string recipe,string game,string outDir,string name){
    try{return Make(recipe,game,outDir,name);}catch(EndOfStreamException){throw new InvalidDataException(Cut);}
  }
  static int Make(string recipe,string game,string outDir,string name){
    using(var f=File.OpenRead(recipe)){
      var head=new byte[4];if(f.Read(head,0,4)!=4)throw new InvalidDataException(Cut);if(Encoding.ASCII.GetString(head)!="VRV1")throw new InvalidDataException("Unknown recipe format.");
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
            if(b.At+b.Stored>g.Length)throw new InvalidDataException(Wrong(game));
            var z=new byte[b.Stored];g.Position=b.At;int k=0,m;while(k<z.Length&&(m=g.Read(z,k,z.Length-k))>0)k+=m;byte[] o;
            try{if(k!=z.Length)throw new InvalidDataException();o=raw?z:Inflate(z,b.Size);}catch(InvalidDataException){throw new InvalidDataException(Wrong(game));}
            if(!Same(Sha(o,0,o.Length),b.Before))throw new InvalidDataException(Wrong(game));
            Buffer.BlockCopy(o,0,src,(int)p,o.Length);p+=o.Length;
          }
        }
        Directory.CreateDirectory(Path.Combine(outDir,sub));var t=new StringBuilder("# "+name+", game version 1.0.2.1\r\n");var pack=new List<Tuple<string,byte[],int>>();
        foreach(var b in T){
          var o=new byte[b.Size];int k=0;
          while(k<o.Length){
            long a=Num(r);if(a>o.Length-k)throw new InvalidDataException("Damaged recipe.");int q=0,m;while(q<a){m=r.Read(o,k+q,(int)a-q);if(m<=0)throw new InvalidDataException("Damaged recipe.");q+=m;}k+=(int)a;
            long c=Num(r);if(c>0){long s=Num(r);if(c>o.Length-k||s<0||s+c>total)throw new InvalidDataException("Damaged recipe.");Buffer.BlockCopy(src,(int)s,o,k,(int)c);k+=(int)c;}
          }
          if(!Same(Sha(o,0,o.Length),b.After))throw new InvalidDataException("Damaged recipe. Extract the whole ZIP again.");
          string fn=b.At.ToString("x")+".bin";File.WriteAllBytes(Path.Combine(outDir,sub,fn),o);if(!raw)pack.Add(Tuple.Create(Path.Combine(outDir,sub,b.At.ToString("x")+".z"),o,b.Stored));t.Append(arc+"\t0x"+b.At.ToString("x")+"\t"+o.Length+"\t"+sub+"\\"+fn+"\r\n");
        }
        // a block that would not fit is left out: the native engines then keep the game's own, the others do not need it
        Parallel.ForEach(pack,new ParallelOptions{MaxDegreeOfParallelism=Math.Max(1,Math.Min(6,Environment.ProcessorCount/2))},x=>{int e;var z=ValoriaDeflate.Fit(x.Item2,x.Item3,out e);if(z!=null)File.WriteAllBytes(x.Item1,z);});
        File.WriteAllText(Path.Combine(outDir,"patches.txt"),t.ToString(),new ASCIIEncoding());return n;
      }
    }
  }
}
// A small, thorough zlib packer. The native engines read each block of levels.rpf as it is stored, so a rebuilt block has to fit in the space of
// the one it replaces. Shortest-path parsing with measured symbol costs and searched block borders, the method of Zopfli (own code).
public static class ValoriaDeflate{
  static readonly int[] LB={3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258};
  static readonly int[] LE={0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0};
  static readonly int[] DB={1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577};
  static readonly int[] DE={0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13};
  static readonly int[] ORDER={16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15};
  static readonly byte[] LS=new byte[259],D1=new byte[256],D2=new byte[256];
  const int NL=286,ND=30,NS=316,SEG=1000000,STEP=512;
  static ValoriaDeflate(){
    for(int s=0;s<29;s++)for(int l=LB[s];l<=(s==28?258:Math.Min(257,LB[s]+(1<<LE[s])-1));l++)LS[l]=(byte)s;
    for(int s=0;s<30;s++)for(int d=DB[s]-1;d<DB[s]-1+(1<<DE[s]);d++){if(d<256)D1[d]=(byte)s;else D2[d>>7]=(byte)s;}
  }
  static int DS(int d){return d<256?D1[d]:D2[d>>7];}   // d = distance-1
  // a token is a byte value, or length<<16 | distance-1
  class Seg{public int S,E,N;public int[] T;public List<int> Cut;public long Bits=long.MaxValue;}
  class Bits{
    public byte[] B;public long N;public Bits(long n){B=new byte[(n+7)/8+8];}
    public void Put(int v,int n){for(int k=0;k<n;){int o=(int)(N&7),m=Math.Min(8-o,n-k);B[N>>3]|=(byte)(((v>>k)&((1<<m)-1))<<o);N+=m;k+=m;}}
  }
  // ---- Huffman code lengths
  static void Lengths(int[] f,int o,int n,int max,byte[] len,int lo){
    var key=new long[n];int m=0;for(int i=0;i<n;i++){len[lo+i]=0;if(f[o+i]>0)key[m++]=((long)f[o+i]<<10)|(uint)i;}
    if(m==0)return;if(m==1){len[lo+(int)(key[0]&1023)]=1;return;}
    Array.Sort(key,0,m);
    var w=new long[2*m];var up=new int[2*m];for(int i=0;i<m;i++)w[i]=key[i]>>10;
    int a=0,b=m;for(int t=m;t<2*m-1;t++){int x=a<m&&(b>=t||w[a]<=w[b])?a++:b++,y=a<m&&(b>=t||w[a]<=w[b])?a++:b++;w[t]=w[x]+w[y];up[x]=t;up[y]=t;}
    var dep=new int[2*m];int deep=0;for(int i=2*m-3;i>=0;i--){dep[i]=dep[up[i]]+1;if(i<m&&dep[i]>deep)deep=dep[i];}
    if(deep<=max){for(int i=0;i<m;i++)len[lo+(int)(key[i]&1023)]=(byte)dep[i];return;}
    // package-merge
    var cnt=new int[m];long[] pw=new long[0];List<int>[] ps=new List<int>[0];
    for(int l=0;l<max;l++){
      int np=l==0?0:pw.Length/2;var nw=new long[m+np];var ns=new List<int>[m+np];int i=0,j=0;
      for(int k=0;k<m+np;k++){long c=j<np?pw[2*j]+pw[2*j+1]:long.MaxValue;if(i<m&&w[i]<=c){nw[k]=w[i];ns[k]=new List<int>{i};i++;}else{nw[k]=c;var q=new List<int>(ps[2*j]);q.AddRange(ps[2*j+1]);ns[k]=q;j++;}}
      pw=nw;ps=ns;
    }
    for(int k=0;k<2*m-2;k++)foreach(int i in ps[k])cnt[i]++;
    for(int i=0;i<m;i++)len[lo+(int)(key[i]&1023)]=(byte)cnt[i];
  }
  static int[] Codes(byte[] len,int o,int n){
    var c=new int[17];var r=new int[n];for(int i=0;i<n;i++)c[len[o+i]]++;c[0]=0;var nx=new int[17];int code=0;for(int b=1;b<17;b++){code=(code+c[b-1])<<1;nx[b]=code;}
    for(int i=0;i<n;i++){int l=len[o+i];if(l==0)continue;int v=nx[l]++,q=0;for(int k=0;k<l;k++){q=(q<<1)|(v&1);v>>=1;}r[i]=q;}return r;
  }
  // the code lengths' own coding; u says which repeat codes are used. Returns its bits, writes it if o is given.
  static int Tree(byte[] len,int u,Bits o){
    int hl=29,hd=29;while(hl>0&&len[257+hl-1]==0)hl--;while(hd>0&&len[NL+hd]==0)hd--;int n=257+hl+hd+1;
    var a=new byte[n];Buffer.BlockCopy(len,0,a,0,257+hl);Buffer.BlockCopy(len,NL,a,257+hl,hd+1);
    var y=new int[n];var x=new int[n];int m=0;var f=new int[19];
    for(int i=0;i<n;){
      int v=a[i],c=1;while(i+c<n&&a[i+c]==v)c++;i+=c;
      if(v==0){while((u&4)!=0&&c>=11){int k=Math.Min(138,c);y[m]=18;x[m++]=k-11;f[18]++;c-=k;}while((u&2)!=0&&c>=3){int k=Math.Min(10,c);y[m]=17;x[m++]=k-3;f[17]++;c-=k;}}
      else if((u&1)!=0&&c>=4){c--;y[m++]=v;f[v]++;while(c>=3){int k=Math.Min(6,c);y[m]=16;x[m++]=k-3;f[16]++;c-=k;}}
      while(c-->0){y[m++]=v;f[v]++;}
    }
    var cl=new byte[19];Lengths(f,0,19,7,cl,0);int hc=15;while(hc>0&&cl[ORDER[hc+3]]==0)hc--;
    int bits=14+(hc+4)*3;for(int i=0;i<19;i++)bits+=f[i]*cl[i];bits+=f[16]*2+f[17]*3+f[18]*7;
    if(o!=null){
      o.Put(hl,5);o.Put(hd,5);o.Put(hc,4);for(int i=0;i<hc+4;i++)o.Put(cl[ORDER[i]],3);var co=Codes(cl,0,19);
      for(int i=0;i<m;i++){o.Put(co[y[i]],cl[y[i]]);if(y[i]==16)o.Put(x[i],2);else if(y[i]==17)o.Put(x[i],3);else if(y[i]==18)o.Put(x[i],7);}
    }
    return bits;
  }
  static int BestTree(byte[] len,out int use){int b=int.MaxValue;use=0;for(int u=0;u<8;u++){int s=Tree(len,u,null);if(s<b){b=s;use=u;}}return b;}
  static long Data(int[] f,byte[] len){long b=0;for(int i=0;i<NS;i++)b+=(long)f[i]*len[i];for(int i=8;i<28;i++)b+=(long)f[257+i]*LE[i];for(int i=4;i<30;i++)b+=(long)f[NL+i]*DE[i];return b;}
  // evens out frequencies so that the code lengths repeat more
  static void Even(int[] f,int o,int n){
    while(n>0&&f[o+n-1]==0)n--;if(n==0)return;var good=new bool[n];int sy=f[o],st=0;
    for(int i=0;i<=n;i++)if(i==n||f[o+i]!=sy){if((sy==0&&st>=5)||(sy!=0&&st>=7))for(int k=0;k<st;k++)good[i-k-1]=true;st=1;if(i!=n)sy=f[o+i];}else st++;
    st=0;long lim=f[o],sum=0;
    for(int i=0;i<=n;i++){
      if(i==n||good[i]||Math.Abs(f[o+i]-lim)>=4){
        if(st>=4||(st>=3&&sum==0)){int c=(int)((sum+st/2)/st);if(c<1)c=1;if(sum==0)c=0;for(int k=0;k<st;k++)f[o+i-k-1]=c;}
        st=0;sum=0;if(i<n-3)lim=((long)f[o+i]+f[o+i+1]+f[o+i+2]+f[o+i+3]+2)/4;else if(i<n)lim=f[o+i];else lim=0;
      }
      st++;if(i!=n)sum+=f[o+i];
    }
  }
  static void Two(int[] f){int c=0;for(int i=0;i<30;i++)if(f[NL+i]>0)c++;if(c<2){if(f[NL]==0)f[NL]=1;else f[NL+1]=1;if(c==0)f[NL+1]=1;}}   // always a complete distance code
  static long Size(int[] f,bool fine,out byte[] len,out int use){
    var g=(int[])f.Clone();g[256]=1;Two(g);len=new byte[NS];Lengths(g,0,NL,15,len,0);Lengths(g,NL,ND,15,len,NL);f[256]=1;
    long b;if(!fine){b=Data(f,len)+Tree(len,7,null);use=7;return b;}
    b=Data(f,len)+BestTree(len,out use);
    Even(g,0,NL);Even(g,NL,ND);var l2=new byte[NS];int u2;Lengths(g,0,NL,15,l2,0);Lengths(g,NL,ND,15,l2,NL);long c=Data(f,l2)+BestTree(l2,out u2);
    for(int i=0;i<NS;i++)if(f[i]>0&&l2[i]==0)c=long.MaxValue;
    if(c<b){len=l2;use=u2;return c;}return b;
  }
  static long Fixed(int[] f){long b=0;for(int i=0;i<NL;i++)b+=(long)f[i]*(i<144?8:i<256?9:i<280?7:8);for(int i=0;i<ND;i++)b+=5L*f[NL+i];for(int i=8;i<28;i++)b+=(long)f[257+i]*LE[i];for(int i=4;i<30;i++)b+=(long)f[NL+i]*DE[i];return b;}
  static void Count(int[] T,int a,int b,int[] f){for(int i=a;i<b;i++){int t=T[i],l=t>>16;if(l==0)f[t]++;else{f[257+LS[l]]++;f[NL+DS(t&0xffff)]++;}}}
  // ---- matches: for each place, the nearest distance of every reachable length
  class Matches{public int[] At,M;public int S;}
  static Matches Find(byte[] d,int S,int E,int depth){
    var r=new Matches{S=S,At=new int[E-S+1],M=new int[(E-S)*2+1024]};int n=0;var head=new int[65536];var prev=new int[32768];for(int i=0;i<65536;i++)head[i]=-1;int L=d.Length;
    for(int i=Math.Max(0,S-32768);i<E;i++){
      int h=i+2<L?((d[i]<<8|d[i+1])*40503^d[i+2]*2654435)&0xffff:-1;
      if(i>=S){
        r.At[i-S]=n;
        if(h>=0){
          if(n+260>r.M.Length)Array.Resize(ref r.M,r.M.Length*2);
          int max=Math.Min(258,L-i),best=2,p=head[h],k=depth;
          while(p>=0&&i-p<=32768&&k-->0){
            if(d[p+best]==d[i+best]&&d[p]==d[i]&&d[p+1]==d[i+1]){int l=0;while(l<max&&d[p+l]==d[i+l])l++;if(l>best){best=l;r.M[n++]=l<<16|(i-p-1);if(l==max)break;}}
            int q=prev[p&32767];if(q>=p)break;p=q;
          }
        }
      }
      if(h>=0){prev[i&32767]=head[h];head[h]=i;}
    }
    r.At[E-S]=n;return r;
  }
  // ---- cheapest way through [a,b) with these symbol costs
  class Room{public float[] C=new float[SEG+1];public int[] W=new int[SEG+1];}
  static int Walk(byte[] d,Matches m,int a,int b,float[] cs,Room r,int[] T,int at){
    int n=b-a;var C=r.C;var W=r.W;for(int i=1;i<=n;i++)C[i]=float.MaxValue;C[0]=0;
    var lc=new float[259];for(int l=3;l<259;l++)lc[l]=cs[257+LS[l]]+LE[LS[l]];var dc=new float[30];for(int i=0;i<30;i++)dc[i]=cs[NL+i]+DE[i];var M=m.M;
    for(int i=0;i<n;i++){
      float c=C[i],x=c+cs[d[a+i]];if(x<C[i+1]){C[i+1]=x;W[i+1]=d[a+i];}
      int k=m.At[a+i-m.S],e=m.At[a+i-m.S+1];if(k==e)continue;int rest=n-i,l=3;
      if(M[e-1]>>16==258&&rest>=258){int q=M[e-1];x=c+dc[DS(q&0xffff)]+lc[258];if(x<C[i+258]){C[i+258]=x;W[i+258]=q;}continue;}
      for(;k<e&&l<=rest;k++){
        int dd=M[k]&0xffff,ml=Math.Min(rest,M[k]>>16);float bc=c+dc[DS(dd)];
        for(;l<=ml;l++){x=bc+lc[l];if(x<C[i+l]){C[i+l]=x;W[i+l]=l<<16|dd;}}
      }
    }
    int cnt=0;for(int i=n;i>0;){int t=W[i];cnt++;i-=t>>16==0?1:t>>16;}
    int o=at+cnt;for(int i=n;i>0;){int t=W[i];T[--o]=t;i-=t>>16==0?1:t>>16;}return at+cnt;
  }
  static float[] Costs(int[] f){
    var c=new float[NS];for(int p=0;p<2;p++){int o=p*NL,n=p==0?NL:ND;long s=0;for(int i=0;i<n;i++)s+=f[o+i];double t=s>0?Math.Log(s,2):5;for(int i=0;i<n;i++)c[o+i]=(float)(f[o+i]>0?Math.Max(0,t-Math.Log(f[o+i],2)):t+(s>0?0:0));}return c;
  }
  // ---- block borders
  class Hist{
    int[] T;List<int[]> H=new List<int[]>();
    public Hist(int[] t,int n){T=t;var f=new int[NS];for(int i=0;i<n;i+=STEP){H.Add((int[])f.Clone());Count(t,i,Math.Min(n,i+STEP),f);}H.Add(f);}
    public int[] Of(int a,int b){var f=new int[NS];int x=a/STEP,y=b/STEP;var p=H[x];var q=H[y];for(int i=0;i<NS;i++)f[i]=q[i]-p[i];Count(T,y*STEP,b,f);var g=new int[NS];Count(T,x*STEP,a,g);for(int i=0;i<NS;i++)f[i]-=g[i];return f;}
  }
  static long Est(Hist h,int a,int b){var f=h.Of(a,b);byte[] l;int u;f[256]=1;return 3+Math.Min(Size(f,false,out l,out u),Fixed(f));}
  static List<int> Split(int[] T,int n,int most){
    var h=new Hist(T,n);var cut=new List<int>{0,n};var todo=new Stack<int[]>();todo.Push(new[]{0,n});
    while(todo.Count>0&&cut.Count-1<most){
      var r=todo.Pop();int a=r[0],b=r[1];if(b-a<12)continue;long whole=Est(h,a,b),best=long.MaxValue;int at=-1,lo=a+1,hi=b;
      while(true){
        int w=hi-lo;if(w<=0)break;int P=Math.Min(9,w),pick=-1;long pb=long.MaxValue;var ps=new int[P];
        for(int i=0;i<P;i++){ps[i]=w<=9?lo+i:lo+(i+1)*(w/10);long c=Est(h,a,ps[i])+Est(h,ps[i],b);if(c<pb){pb=c;pick=i;}}
        if(pb>=best)break;best=pb;at=ps[pick];if(w<=9)break;int l2=pick==0?lo:ps[pick-1],h2=pick==P-1?hi:ps[pick+1];lo=l2;hi=h2;
      }
      if(at<0||best>=whole)continue;cut.Add(at);todo.Push(new[]{a,at});todo.Push(new[]{at,b});
    }
    cut.Sort();return cut;
  }
  static long Total(int[] T,List<int> cut){long s=0;for(int i=0;i+1<cut.Count;i++){var f=new int[NS];Count(T,cut[i],cut[i+1],f);byte[] l;int u;f[256]=1;s+=3+Math.Min(Size(f,true,out l,out u),Fixed(f));}return s;}
  static int Span(int[] T,int a,int b){int s=0;for(int i=a;i<b;i++)s+=T[i]>>16==0?1:T[i]>>16;return s;}
  static void Work(byte[] d,Seg s,int depth,int rounds,int inner,int most,Room r){
    var m=Find(d,s.S,s.E,depth);int[] T=s.T;int n=s.N;List<int> cut=s.Cut;
    if(T==null){
      var c=new float[NS];for(int i=0;i<256;i++)c[i]=8;for(int i=256;i<NL;i++)c[i]=6;for(int i=NL;i<NS;i++)c[i]=5;
      T=new int[s.E-s.S];n=Walk(d,m,s.S,s.E,c,r,T,0);cut=Split(T,n,most);
    }
    for(int k=0;k<rounds;k++){
      // each block is walked again with its own costs, then the borders are looked for again
      var U=new int[s.E-s.S];int un=0,at=s.S;var uc=new List<int>{0};long bits=0;var tmp=new int[0];
      for(int i=0;i+1<cut.Count;i++){
        int len=Span(T,cut[i],cut[i+1]);if(len==0)continue;var f=new int[NS];Count(T,cut[i],cut[i+1],f);byte[] l;int u;f[256]=1;
        long best=Math.Min(Size(f,true,out l,out u),Fixed(f));int bn=cut[i+1]-cut[i];Array.Copy(T,cut[i],U,un,bn);if(tmp.Length<len)tmp=new int[len];
        for(int j=0;j<inner;j++){
          int tn=Walk(d,m,at,at+len,Costs(f),r,tmp,0);var g=new int[NS];Count(tmp,0,tn,g);g[256]=1;long c=Math.Min(Size(g,true,out l,out u),Fixed(g));
          if(c<best){best=c;Array.Copy(tmp,0,U,un,tn);bn=tn;}
          bool same=true;for(int q=0;q<NS;q++){if(g[q]!=f[q])same=false;if(j>2)g[q]=(g[q]+f[q]+1)/2;}f=g;if(same)break;
        }
        un+=bn;uc.Add(un);at+=len;bits+=best+3;
      }
      if(bits<s.Bits){s.Bits=bits;s.T=U;s.N=un;s.Cut=uc;}else if(k>1)break;
      T=U;n=un;cut=Split(U,un,most);long tb=Total(U,cut);if(tb>=bits)cut=uc;else if(tb<s.Bits){s.Bits=tb;s.T=U;s.N=un;s.Cut=cut;}
    }
    if(s.T.Length>s.N+4096){var t=s.T;Array.Resize(ref t,s.N);s.T=t;}
  }
  static byte[] Write(byte[] d,Seg[] S){
    long n=0;foreach(var s in S)n+=s.Bits;var o=new Bits(n+64);
    for(int q=0;q<S.Length;q++){var s=S[q];for(int i=0;i+1<s.Cut.Count;i++){
      bool last=q==S.Length-1&&i+2==s.Cut.Count;var f=new int[NS];Count(s.T,s.Cut[i],s.Cut[i+1],f);f[256]=1;byte[] l;int u;long dy=Size(f,true,out l,out u);bool fx=Fixed(f)<=dy;
      o.Put(last?1:0,1);o.Put(fx?1:2,2);if(fx){l=new byte[NL+2+ND];for(int k=0;k<288;k++)l[k]=(byte)(k<144?8:k<256?9:k<280?7:8);}
      int[] lc,dc;if(fx){lc=Codes(l,0,288);dc=new int[30];for(int k=0;k<30;k++){int v=0;for(int j=0;j<5;j++)v|=((k>>j)&1)<<(4-j);dc[k]=v;}}else{Tree(l,u,o);lc=Codes(l,0,NL);dc=Codes(l,NL,ND);}
      for(int k=s.Cut[i];k<s.Cut[i+1];k++){int t=s.T[k],m=t>>16;if(m==0){o.Put(lc[t],l[t]);continue;}int a=LS[m],b=DS(t&0xffff);o.Put(lc[257+a],l[257+a]);o.Put(m-LB[a],LE[a]);o.Put(dc[b],fx?5:l[NL+b]);o.Put((t&0xffff)+1-DB[b],DE[b]);}
      o.Put(lc[256],l[256]);
    }}
    return Wrap(o.B,(int)((o.N+7)/8),d);
  }
  static byte[] Wrap(byte[] raw,int n,byte[] d){
    uint a=1,b=0;for(int i=0;i<d.Length;){int e=Math.Min(d.Length,i+5552);for(;i<e;i++){a+=d[i];b+=a;}a%=65521;b%=65521;}
    var z=new byte[n+6];z[0]=0x78;z[1]=0xDA;Buffer.BlockCopy(raw,0,z,2,n);z[n+2]=(byte)(b>>8);z[n+3]=(byte)b;z[n+4]=(byte)(a>>8);z[n+5]=(byte)a;return z;
  }
  // a zlib stream of at most room bytes, followed by zeros up to room; null if it cannot be made that small
  public static byte[] Fit(byte[] d,int room,out int effort){
    effort=0;byte[] z;
    using(var m=new MemoryStream()){using(var s=new DeflateStream(m,CompressionLevel.Optimal,true))s.Write(d,0,d.Length);z=m.Length+6<=room?Wrap(m.ToArray(),(int)m.Length,d):null;}
    if(z==null){
      int n=(d.Length+SEG-1)/SEG;var S=new Seg[n];for(int i=0;i<n;i++)S[i]=new Seg{S=i*SEG,E=Math.Min(d.Length,(i+1)*SEG)};var r=new Room();
      int[][] levels={new[]{48,1,1,16},new[]{256,3,3,40},new[]{2048,8,8,400},new[]{32768,30,20,4000}};
      foreach(var v in levels){
        effort++;long bits=0;foreach(var s in S){Work(d,s,v[0],v[1],v[2],v[3],r);bits+=s.Bits;}
        if((bits+7)/8+6<=room){z=Write(d,S);if(z.Length<=room)break;z=null;}
      }
      if(z==null)return null;
    }
    var o=new byte[room];Buffer.BlockCopy(z,0,o,0,z.Length);return o;
  }
}
