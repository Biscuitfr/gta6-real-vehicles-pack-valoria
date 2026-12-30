// Valoria Real Vehicles - the installer's window. Windows only, .NET Framework 4 (part of Windows).
// It asks what to install and where, then runs scripts\cars.ps1, the same script as install.bat, and shows its progress. No network access, no administrator rights.
// Folders given on the command line, or dropped on the window, are used instead of a search: a launcher's folder, or the game's.
using System;using System.Collections.Generic;using System.Diagnostics;using System.Globalization;using System.IO;using System.Linq;using System.Reflection;
using System.Runtime.InteropServices;using System.Text;using System.Text.RegularExpressions;using System.Windows;using System.Windows.Controls;using System.Windows.Input;
using System.Windows.Interop;using System.Windows.Markup;using System.Windows.Media;using System.Windows.Media.Animation;using System.Windows.Media.Imaging;using System.Windows.Shapes;using System.Windows.Threading;using Path=System.Windows.Shapes.Path;
[assembly:AssemblyTitle("Valoria Real Vehicles installer")][assembly:AssemblyProduct("Valoria Real Vehicles")][assembly:AssemblyCompany("Valoria")][assembly:AssemblyVersion("1.0.0.0")]

class Pack{public string Name,Title;public bool Sound;public long Size;}
class Place{public string Dir,Kind;public string[] Names;public CheckBox Box;}

class Installer{
  const string Invite="https://discord.gg/JAhaAT8bnj";
  static readonly string Root=AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\'),Script=System.IO.Path.Combine(Root,"scripts","cars.ps1");
  static readonly string Temp=System.IO.Path.Combine(System.IO.Path.GetTempPath(),"valoria-setup-"+Guid.NewGuid().ToString("N").Substring(0,8));
  static bool French=CultureInfo.CurrentUICulture.TwoLetterISOLanguageName=="fr",discord=true;
  static string T(string fr,string en){return French?fr:en;}

  readonly Window w;readonly List<Pack> packs=new List<Pack>();readonly List<Place> places=new List<Place>();readonly List<string> games=new List<string>();
  readonly DispatcherTimer tick=new DispatcherTimer{Interval=TimeSpan.FromMilliseconds(50)};
  string game,version="";Func<string> note;bool searching=true,gameSearch=true,busy,late,closing,choseGame;double shown,goal,speed;int step;
  Func<string> workTitle,workText,stepText;Action end;
  X F<X>(string n)where X:class{return (X)w.FindName(n);}

  [STAThread]static int Main(string[] args){
    if(!File.Exists(Script)){
      MessageBox.Show(T("Extrais d'abord tout le ZIP dans un dossier, puis ouvre Valoria-Installer.exe depuis ce dossier.","Extract the whole ZIP to a folder first, then open Valoria-Installer.exe from that folder."),"Valoria",MessageBoxButton.OK,MessageBoxImage.Information);return 1;
    }
    var a=args.Select(x=>x.Trim('"')).ToList();if(a.Remove("--no-discord"))discord=false;if(a.Remove("--en"))French=false;if(a.Remove("--fr"))French=true;
    try{Directory.CreateDirectory(Temp);return new Application().Run(new Installer(a).w);}
    catch(Exception x){MessageBox.Show(T("La fenêtre n'a pas pu s'ouvrir. Utilise install.bat à la place.","The window could not open. Use install.bat instead.")+"\n\n"+x.Message,"Valoria",MessageBoxButton.OK,MessageBoxImage.Warning);return 1;}
    finally{try{Directory.Delete(Temp,true);}catch{}}
  }
  static Stream Res(string n){return Assembly.GetExecutingAssembly().GetManifestResourceStream(n);}
  static BitmapSource Pic(string n){var b=new BitmapImage();b.BeginInit();b.CacheOption=BitmapCacheOption.OnLoad;b.StreamSource=Res(n);b.EndInit();b.Freeze();return b;}

  Installer(List<string> given){
    w=(Window)XamlReader.Load(Res("window.xaml"));F<Image>("Back").Source=Pic("background.jpg");F<ImageBrush>("Glass").ImageSource=Pic("glass.png");
    w.Icon=BitmapFrame.Create(Res("icon.ico"),BitmapCreateOptions.None,BitmapCacheOption.OnLoad);
    var area=SystemParameters.WorkArea;double s=Math.Min(1,Math.Min(area.Width*.94/1180,area.Height*.94/738));w.Width=1180*s;w.Height=738*s;
    w.SourceInitialized+=(o,e)=>{int round=2;try{DwmSetWindowAttribute(new WindowInteropHelper(w).Handle,33,ref round,4);}catch{}};
    ReadPacks();
    F<Grid>("Bar").MouseLeftButtonDown+=(o,e)=>{if(e.ButtonState==MouseButtonState.Pressed)w.DragMove();};
    Click("Min",()=>w.WindowState=WindowState.Minimized);Click("Shut",()=>w.Close());Click("Lang",()=>{French=!French;Texts();});
    Click("Discord",()=>Open(Invite));Click("Add",()=>{var d=PickFolder(T("Choisis le dossier de ton launcher","Choose your launcher folder"));if(d!=null){note=null;AddPlace(d,true,null);}});
    Click("GameBtn",GameMenu);Click("Go",Start);Click("Cancel",Stop);Click("EndGo",()=>{if(end!=null)end();});Click("Again",()=>{if(failed)Open(Invite);else Back();});
    foreach(var n in new[]{"DoIn","DoOut","Both","OnlyCars","OnlySounds"})F<RadioButton>(n).Checked+=(o,e)=>{note=null;Texts();};
    if(!packs.Any(p=>p.Sound)||!packs.Any(p=>!p.Sound)){F<RadioButton>("Both").IsChecked=true;F<RadioButton>("OnlyCars").IsEnabled=F<RadioButton>("OnlySounds").IsEnabled=false;}
    w.AllowDrop=true;w.Drop+=(o,e)=>{var f=e.Data.GetData(DataFormats.FileDrop)as string[];if(f!=null&&!busy){note=null;Given(f.ToList(),null);}};
    w.Closing+=(o,e)=>{if(!busy)return;e.Cancel=true;closing=true;Stop();};
    tick.Tick+=(o,e)=>Tick();
    w.Loaded+=(o,e)=>{Fall();if(given.Count>0)Given(given,()=>{searching=false;if(game==null)FindGame();else{gameSearch=false;Texts();}});else FindPlaces();};
    Texts();
  }
  void Click(string n,Action a){F<Button>(n).Click+=(o,e)=>a();}
  static void Open(string u){try{Process.Start(new ProcessStartInfo(u){UseShellExecute=true});}catch{}}

  // ---- what this download holds: the first line of each CREDITS.txt names the car
  void ReadPacks(){
    foreach(var d in new[]{"cars","sounds"}){
      var at=System.IO.Path.Combine(Root,d);if(!Directory.Exists(at))continue;
      foreach(var p in Directory.GetDirectories(at).OrderBy(x=>x,StringComparer.OrdinalIgnoreCase)){
        var r=System.IO.Path.Combine(p,"recipe.bin");if(!File.Exists(r))continue;
        packs.Add(new Pack{Name=System.IO.Path.GetFileName(p),Title=TitleOf(p),Sound=d=="sounds",Size=new FileInfo(r).Length});
      }
    }
    try{var m=Regex.Match(File.ReadLines(System.IO.Path.Combine(Root,"START-HERE.txt")).First(),@"v(\d+\.\d+\.\d+)");if(m.Success)version=m.Value;}catch{}
  }
  static string TitleOf(string dir){
    try{
      var l=File.ReadLines(System.IO.Path.Combine(dir,"CREDITS.txt")).First();
      var m=Regex.Match(l,@"^(.+?), replaces the ");if(m.Success)return m.Groups[1].Value;
      m=Regex.Match(l,@" for the [^(]+\(([^)]+)\)");if(m.Success)return m.Groups[1].Value;
    }catch{}
    return Plain(System.IO.Path.GetFileName(dir));
  }
  static string Plain(string n){return Regex.Replace(n,"^Valoria-(Sound-)?","").Replace('-',' ');}
  string Named(string n){var p=packs.FirstOrDefault(x=>x.Name==n);bool s=n.StartsWith("Valoria-Sound-");return(s?T("Son : ","Sound: "):"")+(p!=null?p.Title:Plain(n));}
  static string Count(int c,int s){
    var a=new List<string>();if(c>0)a.Add(c+T(c>1?" voitures":" voiture",c>1?" cars":" car"));if(s>0)a.Add(s+T(s>1?" sons moteur":" son moteur",s>1?" engine sounds":" engine sound"));
    return string.Join(T(" et "," and "),a);
  }

  // ---- the words on screen, again after each change
  bool Removing{get{return F<RadioButton>("DoOut").IsChecked==true;}}
  string What{get{return F<RadioButton>("OnlyCars").IsChecked==true?"cars":F<RadioButton>("OnlySounds").IsChecked==true?"sounds":"both";}}
  IEnumerable<Pack> Wanted{get{return packs.Where(p=>What=="both"||p.Sound==(What=="sounds"));}}
  void Say(string n,string t){var o=w.FindName(n);var b=o as TextBlock;if(b!=null)b.Text=t;else ((ContentControl)o).Content=t;}
  void Texts(){
    int c=packs.Count(p=>!p.Sound),s=packs.Count(p=>p.Sound);bool rm=Removing;
    Say("Lang",French?"EN":"FR");Say("Discord",T("Rejoindre le Discord Valoria","Join the Valoria Discord"));
    AutomationName("Lang",French?"English":"Français");AutomationName("Min",T("Réduire","Minimize"));AutomationName("Shut",T("Fermer","Close"));
    Say("Title",c==1?packs.First(p=>!p.Sound).Title:"Real Vehicles");Say("Sub",Count(c,s)+T(" pour GTA VI"," for GTA VI")+(version==""?"":", "+version));
    Say("DoIn",T("Installer","Install"));Say("DoOut",T("Désinstaller","Uninstall"));Say("WhereT",T("Dans quel launcher ?","Which launcher?"));Say("Add",T("Ajouter un dossier","Add a folder"));
    Say("WhatT",rm?T("Que veux-tu enlever ?","What do you want to remove?"):T("Que veux-tu installer ?","What do you want to install?"));
    Say("Both",s==0||c==0?T("Tout","Everything"):T("Voitures et sons","Cars and sounds"));Say("OnlyCars",T("Voitures","Cars"));Say("OnlySounds",T("Sons","Sounds"));
    var sounds=string.Join(", ",Wanted.Where(p=>p.Sound).Select(p=>p.Title));
    Say("List",rm?T("Seuls les fichiers installés par Valoria sont enlevés.","Only the files installed by Valoria are removed."):What=="sounds"?sounds:string.Join(", ",Wanted.Where(p=>!p.Sound).Select(p=>p.Title)));
    F<FrameworkElement>("GameRow").Visibility=rm?Visibility.Hidden:Visibility.Visible;
    Say("GameT",game!=null?T("Jeu : ","Game: ")+System.IO.Path.GetDirectoryName(game):gameSearch?T("Recherche de ton jeu...","Looking for your game..."):T("Jeu introuvable, choisis son dossier.","Game not found, choose its folder."));
    F<TextBlock>("GameT").ToolTip=game;Say("GameBtn",game==null?T("Choisir","Choose"):T("Changer","Change"));
    F<Button>("GameBtn").Visibility=Visibility.Visible;
    Cards();
    bool any=places.Any(p=>p.Box.IsChecked==true&&p.Box.Visibility==Visibility.Visible);
    Say("Go",rm?T("Désinstaller","Uninstall"):T("Installer","Install"));F<Button>("Go").IsEnabled=any&&(rm||game!=null);
    var foot=F<TextBlock>("Foot");foot.Text=note!=null?note():(!any&&!searching&&places.Count>0?T("Coche au moins un launcher.","Tick at least one launcher."):rm?"":T("Le jeu est seulement lu, jamais modifié. Version 1.0.2.1 uniquement.","Your game is only read, never changed. Build 1.0.2.1 only."));
    foot.Foreground=(Brush)w.FindResource(note==null?"Text3":"Rose");foot.ToolTip=note==null?null:foot.Text;
    if(workTitle!=null){Say("WorkT",workTitle());Say("WorkS",workText());Say("Step",stepText());Say("Cancel",T("Annuler","Cancel"));}
    if(F<FrameworkElement>("End").Visibility==Visibility.Visible&&endTexts!=null)endTexts();
  }
  void AutomationName(string n,string t){System.Windows.Automation.AutomationProperties.SetName((DependencyObject)w.FindName(n),t);((FrameworkElement)w.FindName(n)).ToolTip=t;}
  static string KindOf(string k){return !French?k:k=="LARP More Better 0.9 or later"?"LARP More Better 0.9 ou plus récent":Regex.Replace(k,@"^Compatible engine \((.+)\), untested$","Moteur compatible ($1), pas encore testé");}
  void Cards(){
    var box=F<StackPanel>("Cards");bool rm=Removing;
    foreach(var p in places){
      if(p.Box==null){var q=p;p.Box=new CheckBox{Style=(Style)w.FindResource("Card")};p.Box.Click+=(o,e)=>{note=null;Texts();};box.Children.Add(p.Box);}
      int s=p.Names.Count(n=>n.StartsWith("Valoria-Sound-")),c=p.Names.Length-s;
      var t=new StackPanel();var head=new DockPanel();
      if(p.Names.Length>0){var k=new TextBlock{Text=Count(c,s)+T(" en place"," in place"),FontSize=12.5,Foreground=(Brush)w.FindResource("Rose"),VerticalAlignment=VerticalAlignment.Center};DockPanel.SetDock(k,Dock.Right);head.Children.Add(k);}
      head.Children.Add(new TextBlock{Text=KindOf(p.Kind),FontWeight=FontWeights.SemiBold,FontSize=15.5,TextTrimming=TextTrimming.CharacterEllipsis});t.Children.Add(head);
      t.Children.Add(new TextBlock{Text=p.Dir,FontSize=12.5,Foreground=(Brush)w.FindResource("Text3"),TextTrimming=TextTrimming.CharacterEllipsis});
      p.Box.Content=t;p.Box.ToolTip=p.Dir;System.Windows.Automation.AutomationProperties.SetName(p.Box,p.Kind+", "+p.Dir);p.Box.Visibility=rm&&p.Names.Length==0?Visibility.Collapsed:Visibility.Visible;
    }
    bool none=!places.Any(p=>p.Box.Visibility==Visibility.Visible);
    Say("Empty",!none?"":searching?T("Recherche de tes launchers...","Looking for your launchers..."):rm?T("Rien n'est installé par Valoria dans les launchers trouvés.","Nothing is installed by Valoria in the launchers found."):
      T("Aucun launcher trouvé. Clique sur « Ajouter un dossier » et choisis celui qui contient vodka.exe, larp.exe, tequila.exe ou jaxe.exe. Tu peux aussi le glisser ici.","No launcher found. Click \"Add a folder\" and choose the one that contains vodka.exe, larp.exe, tequila.exe or jaxe.exe. You can also drop it here."));
  }

  // ---- the script
  static string Quote(string s){return "'"+Regex.Replace(s,"['\u2018\u2019\u201a\u201b]","$0$0")+"'";}
  static string Text64(string s){return Encoding.UTF8.GetString(Convert.FromBase64String(s));}
  void Run(string args,Action<string> line,Action<int,string> done){
    string stopped=null;
    var p=new Process{EnableRaisingEvents=true,StartInfo=new ProcessStartInfo(System.IO.Path.Combine(Environment.SystemDirectory,@"WindowsPowerShell\v1.0\powershell.exe"),
      "-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command \"[Console]::OutputEncoding=New-Object Text.UTF8Encoding $false; & "+Quote(Script)+" "+args+"; if($?){exit $LASTEXITCODE}; exit 1\""){UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,RedirectStandardError=true,RedirectStandardInput=true,WorkingDirectory=Root,
      StandardOutputEncoding=Encoding.UTF8,StandardErrorEncoding=Encoding.UTF8}};
    p.StartInfo.EnvironmentVariables["TEMP"]=Temp;p.StartInfo.EnvironmentVariables["TMP"]=Temp;
    p.OutputDataReceived+=(o,e)=>{if(e.Data!=null)w.Dispatcher.BeginInvoke((Action)(()=>{var m=Regex.Match(e.Data,"^Stopped: (.*)");if(m.Success)stopped=m.Groups[1].Value;else if(stopped!=null)stopped+="\n"+e.Data;if(line!=null)line(e.Data);}));};
    var err=new StringBuilder();p.ErrorDataReceived+=(o,e)=>{if(e.Data!=null)lock(err)err.AppendLine(e.Data);};
    try{p.Start();}catch(Exception x){done(1,x.Message);return;}
    w.Closed+=(o,e)=>{try{p.Kill();}catch{}};   // only a search can still be running then: the window stays open during an install
    p.StandardInput.Close();p.BeginOutputReadLine();p.BeginErrorReadLine();
    System.Threading.ThreadPool.QueueUserWorkItem(o=>{p.WaitForExit();int c=p.ExitCode;p.Dispose();w.Dispatcher.BeginInvoke((Action)(()=>{string x;lock(err)x=err.ToString().Trim();done(c,stopped!=null?stopped.Trim():x);}));});
  }
  bool Listed(string l,bool check){
    var a=l.Split('|');if(a.Length!=4||a[0]!="@launcher")return false;
    var d=Text64(a[1]);var n=Text64(a[3]).Split(new[]{','},StringSplitOptions.RemoveEmptyEntries);var p=places.FirstOrDefault(x=>string.Equals(x.Dir,d,StringComparison.OrdinalIgnoreCase));
    if(p==null)places.Add(p=new Place{Dir=d});p.Kind=Text64(a[2]);p.Names=n;Cards();if(check)p.Box.IsChecked=true;Texts();return true;
  }
  void FindPlaces(){
    Run("-Action launchers",l=>Listed(l,false),(c,e)=>{
      searching=false;var all=places.Where(p=>p.Names.Length>0).ToList();if(places.Count==1)places[0].Box.IsChecked=true;else if(all.Count==1&&!places.Any(p=>p.Box.IsChecked==true))all[0].Box.IsChecked=true;
      if(c!=0)note=()=>Error(e);   // the search itself failed: say why, instead of "none found"
      var box=F<StackPanel>("Cards");box.Children.Clear();foreach(var p in places.OrderBy(p=>p.Names.Length==0))box.Children.Add(p.Box);   // those that already have our cars first
      Texts();FindGame();});
  }
  void AddPlace(string d,bool tell,Action then){
    Run("-Action launchers -Launcher "+Quote(d),l=>Listed(l,true),(c,e)=>{if(c!=0&&tell)note=()=>Error(e);Texts();if(then!=null)then();});
  }
  // a dropped shortcut stands for the folder or the program it opens
  static string Target(string f){
    if(!f.EndsWith(".lnk",StringComparison.OrdinalIgnoreCase))return f;
    try{var t=Type.GetTypeFromProgID("WScript.Shell");var k=t.InvokeMember("CreateShortcut",BindingFlags.InvokeMethod,null,Activator.CreateInstance(t),new object[]{f});var s=(string)k.GetType().InvokeMember("TargetPath",BindingFlags.GetProperty,null,k,null);if(s!="")return s;}catch{}
    return f;
  }
  void Given(List<string> l,Action then){
    if(l.Count==0){if(then!=null)then();return;}
    var d=Target(l[0]);l=l.Skip(1).ToList();var g=File.Exists(d)?d:System.IO.Path.Combine(d,"levels.rpf");
    if(string.Equals(System.IO.Path.GetFileName(g),"levels.rpf",StringComparison.OrdinalIgnoreCase)&&File.Exists(g))UseGame(g,()=>Given(l,then));else AddPlace(d,true,()=>Given(l,then));
  }
  void FindGame(){
    if(game!=null){gameSearch=false;Texts();return;}
    var near=places.Count==0?"":" -Launcher "+string.Join(",",places.Select(p=>Quote(p.Dir)));
    Run("-Action game"+near,l=>{if(l.StartsWith("@game|")){var g=Text64(l.Substring(6));if(!games.Contains(g))games.Add(g);if(game==null&&!choseGame)game=g;Texts();}},(c,e)=>{gameSearch=false;Texts();});
  }
  void UseGame(string g,Action then){
    Run("-Action game -Game "+Quote(g),l=>{if(l.StartsWith("@game|")){game=Text64(l.Substring(6));choseGame=true;if(!games.Contains(game))games.Add(game);}},(c,e)=>{if(c!=0)note=()=>Error(e);Texts();if(then!=null)then();});
  }
  void GameMenu(){
    Action pick=()=>{var d=PickFolder(T("Choisis le dossier de GTA VI (celui qui contient levels.rpf)","Choose your GTA VI folder (the one with levels.rpf)"));if(d!=null){note=null;UseGame(d,null);}};
    if(games.Count<2){pick();return;}
    var m=new ContextMenu{PlacementTarget=F<Button>("GameBtn")};
    foreach(var g in games){var q=g;var i=new MenuItem{Header=new TextBlock{Text=System.IO.Path.GetDirectoryName(g)},IsChecked=g==game};i.Click+=(o,e)=>{game=q;choseGame=true;Texts();};m.Items.Add(i);}
    m.Items.Add(new Separator());var x=new MenuItem{Header=T("Autre dossier...","Another folder...")};x.Click+=(o,e)=>pick();m.Items.Add(x);m.IsOpen=true;
  }

  // ---- work
  string CancelFile{get{return System.IO.Path.Combine(Temp,"cancel");}}
  void Show(string n){foreach(var p in new[]{"Home","Work","End"})F<FrameworkElement>(p).Visibility=p==n?Visibility.Visible:Visibility.Collapsed;
    if(SystemParameters.ClientAreaAnimation)F<FrameworkElement>(n).BeginAnimation(UIElement.OpacityProperty,new DoubleAnimation(0,1,TimeSpan.FromMilliseconds(260)));}
  void Start(){
    var to=places.Where(p=>p.Box.IsChecked==true&&p.Box.Visibility==Visibility.Visible).ToList();bool rm=Removing;if(to.Count==0||(!rm&&game==null)||busy)return;
    try{File.Delete(CancelFile);}catch{}
    var list=Wanted.ToList();double all=Math.Max(1,list.Sum(p=>(double)p.Size)),before=0;var log=new List<string>();var kinds=to.Select(p=>p.Kind).ToList();int moves=0,total=Math.Max(1,list.Count*to.Count);
    bool finished=false;Place at=null;var bad=new List<string[]>();busy=true;late=rm;shown=goal=0;speed=.02;note=null;step=0;
    workTitle=()=>rm?T("Désinstallation","Uninstalling"):T("Installation","Installing");workText=()=>rm?"":T("Les voitures sont reconstruites sur ton PC. Compte une à trois minutes.","The cars are rebuilt on your PC. This takes one to three minutes.");
    stepText=()=>T("Démarrage...","Starting...");F<Button>("Cancel").Visibility=rm?Visibility.Hidden:Visibility.Visible;F<Button>("Cancel").IsEnabled=true;Texts();Show("Work");tick.Start();
    if(!rm&&discord)Open(Invite);
    var args="-Action "+(rm?"uninstall":"install")+" -Launcher "+string.Join(",",to.Select(p=>Quote(p.Dir)))+" -Content "+What+" -Yes"+(rm?"":" -Game "+Quote(game)+" -Cancel "+Quote(CancelFile));
    if(rm)goal=.9;
    Run(args,l=>{
      if(l.StartsWith("Done."))finished=true;at=to.FirstOrDefault(p=>l==p.Kind+"  "+p.Dir)??at;   // the launcher it is working on
      var m=Regex.Match(l,@"^  building (\S+)\.\.\.");
      if(m.Success){var n=m.Groups[1].Value;var p=list.FirstOrDefault(x=>x.Name==n);if(p!=null){shown=Math.Max(shown,before/all*.92);before+=p.Size;goal=before/all*.92;speed=Math.Max(.02,.12-p.Size/all*.4);}step++;stepText=()=>Named(n);Texts();return;}
      if(l=="@install"){late=true;F<Button>("Cancel").IsEnabled=false;shown=Math.Max(shown,.92);goal=.93;speed=.2;stepText=()=>T("Copie dans ton launcher...","Copying to your launcher...");Texts();return;}
      m=Regex.Match(l,@"^  (installed|updated|already installed|shared lamps updated): (\S+)$");
      if(m.Success){if(m.Groups[1].Value!="shared lamps updated"){moves++;goal=.93+.07*Math.Min(1,(double)moves/total);log.Add(m.Groups[1].Value+"|"+m.Groups[2].Value);}return;}
      m=Regex.Match(l,@"^  (\d+) modified file");if(m.Success)log.Add("kept|"+m.Groups[1].Value);
      if(l.StartsWith("  not done: ")&&at!=null)bad.Add(new[]{KindOf(at.Kind)+", "+at.Dir,l.Substring(12)});   // the others are still done
      if(l.StartsWith("  Mods are switched off"))log.Add("off|"+KindOf(at==null?to[0].Kind:at.Kind));
    },(c,e)=>{
      busy=false;tick.Stop();workTitle=null;
      if(e=="Cancelled. Nothing was changed."){if(closing){w.Close();return;}Back();note=()=>T("Annulé. Rien n'a été changé.","Cancelled. Nothing was changed.");Texts();return;}
      foreach(var p in to)AddPlace(p.Dir,false,null);
      bool ok=c==0&&finished;if(ok)Done(rm,log,kinds);else Failed(rm,e,log,bad);
      if(closing&&ok)w.Close();closing=false;
    });
  }
  void Stop(){if(late||!busy)return;try{File.WriteAllText(CancelFile,"");}catch{return;}F<Button>("Cancel").IsEnabled=false;stepText=()=>T("Annulation, encore quelques secondes...","Cancelling, a few more seconds...");Texts();}
  void Tick(){shown+=(goal-shown)*speed;F<FrameworkElement>("Fill").Width=Math.Max(10,444*shown);Say("Pct",(int)Math.Floor(shown*100+.5)+(French?" %":"%"));}
  Action endTexts;
  void Finish(bool ok,Action t){F<Path>("MarkP").Data=Geometry.Parse(ok?"M20,33 L29,42 L45,23":"M22,22 L42,42 M42,22 L22,42");endTexts=t;Show("End");Texts();F<Button>("EndGo").Focus();}
  void Done(bool rm,List<string> log,List<string> kinds){
    end=()=>w.Close();
    Finish(true,()=>{
      Say("EndT",rm?T("C'est désinstallé","Uninstalled"):T("C'est installé","Installed"));Say("EndGo",T("Fermer","Close"));Say("Again",T("Retour","Back"));
      Say("EndS",rm?T("Les fichiers de Valoria ont été enlevés.","Valoria's files were removed."):T("Lance le jeu avec ton launcher habituel.","Start the game with your usual launcher.")+(kinds.Contains("Suspect")?T(" Sur Suspect, choisis le moteur Classic."," In Suspect, choose the Classic engine."):""));
      var r=new List<string>();foreach(var x in log.Distinct().OrderBy(q=>q.StartsWith("off|")||q.StartsWith("kept|")?0:1)){var a=x.Split('|');r.Add(a[0]=="off"?T("Attention : les mods sont désactivés dans "+a[1]+". Active-les dans sa page Mods, sinon les voitures n'apparaîtront pas.","Warning: mods are switched off in "+a[1]+". Switch them on in its Mods page, or the cars will not show."):a[0]=="kept"?a[1]+T(" fichier(s) que tu as modifié(s) laissé(s) en place"," file(s) you changed were left in place"):Named(a[1])+(a[0]=="updated"?T(", mis à jour",", updated"):a[0]=="already installed"?T(", déjà en place",", already in place"):""));}
      Say("EndL",string.Join("\n",r));});
  }
  void Failed(bool rm,string e,List<string> log,List<string[]> bad){
    end=Back;if(bad.Count>0)e=bad[0][1];
    Finish(false,()=>{Say("EndT",rm?T("Désinstallation arrêtée","Uninstall stopped"):T("Installation arrêtée","Install stopped"));Say("EndS",Error(e));var done=string.Join(", ",log.Where(x=>x.StartsWith("installed|")||x.StartsWith("updated|")).Select(x=>Named(x.Split('|')[1])).Distinct());
      Say("EndL",string.Concat(bad.Select((x,i)=>T("Pas fait : ","Not done: ")+x[0]+(i==0||x[1]==e?"":" : "+Error(x[1]))+"\n"))+(done==""?"":(bad.Count>0?T("Fait dans les autres launchers : ","Done in the other launchers: "):T("Déjà fait avant l'arrêt : ","Done before it stopped: "))+done+"\n")+(French&&Error(e)!=e?"Message d'origine : "+e:""));Say("EndGo",T("Retour","Back"));Say("Again",T("Demander de l'aide sur Discord","Ask for help on Discord"));});
    failed=true;
  }
  bool failed;
  void Back(){failed=false;endTexts=null;Show("Home");Texts();}

  // the script speaks English; the messages a player can meet, in French
  static string Error(string e){
    if(string.IsNullOrEmpty(e))return T("L'installation s'est arrêtée sans message.","The installer stopped without a message.");
    if(!French)return e;
    var t=new[]{
      @"^No supported launcher in: (.+?)(\. Choose.*)?$|Aucun launcher pris en charge dans ce dossier : $1. Choisis celui qui contient vodka.exe, larp.exe, tequila.exe ou jaxe.exe.",
      @"^Folder not found: (.+?)\. Nothing.*$|Dossier introuvable : $1",
      @"^Suspect has no engine yet.*$|Suspect n'a pas encore de moteur. Ouvre-le une fois, laisse-le en installer un, puis recommence. Rien n'a été changé.",
      @"^No levels\.rpf there.*$|Il n'y a pas de levels.rpf ici. Choisis le dossier qui contient GTA6.exe et levels.rpf. Rien n'a été changé.",
      @"^This levels\.rpf is not.*$|Ce jeu n'est pas la version 1.0.2.1, ou son levels.rpf a été modifié. Rien n'a été changé.",
      @"^Close the game and this launcher first.*$|Ferme d'abord le jeu et ce launcher, puis recommence.",
      @"^(\S+) replaces the same car or sound as '(.+)', already.*$|$1 remplace la même voiture ou le même son que « $2 », déjà dans ce launcher. Rien n'a été changé.",
      @"^(\S+) and (\S+) replace the same car or sound.*$|$1 et $2 remplacent la même voiture ou le même son. Supprime ce dossier et extrais le ZIP dans un dossier neuf. Rien n'a été changé.",
      @"^A different '(.+)' is already installed.*yourself: (.+)\. Nothing.*$|Une autre version de $1 est déjà installée. Désinstalle-la d'abord. Si c'est déjà fait, supprime toi-même ce dossier : $2. Rien n'a été changé.",
      @"^Another version of (\S+) is already in mods.*$|Une autre version de $1 est déjà dans le dossier mods. Rien n'a été changé.",
      @"^(\S+) is in two mods folders.*$|$1 est dans deux dossiers mods. Garde-en un seul, puis recommence. Rien n'a été changé.",
      @"^(.+) is a link\. Choose.*$|$1 est un raccourci de dossier. Choisis le vrai dossier.",
      @"^Valoria-Sound-\S+: this game file is not.*$|Ton audio.rpf n'est pas celui d'origine de GTA VI 1.0.2.1 : un autre mod l'a modifié, ou c'est une autre version du jeu. Remets le fichier d'origine (désinstalle ce mod ou reprends ta copie intacte), puis recommence. Rien n'a été changé.",
      @"^\S+: this game file is not.*$|Ton levels.rpf n'est pas celui d'origine de GTA VI 1.0.2.1 : un autre mod de voitures l'a modifié, ou c'est une autre version du jeu. Remets le fichier d'origine (désinstalle ce mod ou reprends ta copie intacte), puis recommence. Rien n'a été changé.",
      @"^\S+: no audio\.rpf beside.*$|Il manque audio.rpf à côté de levels.rpf, dans le dossier du jeu. Rien n'a été changé.",
      @"^This download is incomplete\. loader.*$|Ce téléchargement est incomplet : il manque un fichier du dossier loader, peut-être enlevé par ton antivirus. Extrais de nouveau tout le ZIP.",
      @"^The list of installed files is damaged.*$|La liste des fichiers installés est abîmée. Installe de nouveau la même version pour la réparer, puis désinstalle. Rien n'a été changé.",
      @"^\S+: (Damaged recipe|Unknown |this download is incomplete).*$|Un fichier de ce téléchargement est abîmé. Télécharge le ZIP de nouveau et extrais-le en entier. Rien n'a été changé.",
      @"^cars or mods is a link\..*$|Le dossier cars ou mods de ce launcher est un raccourci de dossier. Rien n'a été changé.",
      @"^The install record was modified.*$|La liste des fichiers installés a été modifiée. Rien de plus n'a été enlevé.",
      @"^(No car or sound found|.+ is incomplete)\..*$|Il manque des fichiers. Extrais de nouveau tout le ZIP.",
      @"^.*(denied|refus).*$|Windows refuse l'accès à ce dossier. Rien de plus n'a été écrit. Si ton launcher est dans Program Files, ouvre l'installateur en tant qu'administrateur."};
    foreach(var x in t){int i=x.IndexOf("$|",StringComparison.Ordinal);var r=new Regex(x.Substring(0,i+1),RegexOptions.IgnoreCase|RegexOptions.Singleline);if(r.IsMatch(e))return r.Replace(e,x.Substring(i+2));}
    return e;
  }

  // ---- a few petals of the logo, falling. Off when Windows animations are off
  void Fall(){
    if(!SystemParameters.ClientAreaAnimation)return;
    var c=F<Canvas>("Petals");c.Clip=new RectangleGeometry(new Rect(0,0,636,738));var r=new Random();
    for(int i=0;i<9;i++){
      double size=9+r.NextDouble()*13,time=13+r.NextDouble()*12,x=r.NextDouble()*620;
      var p=new Path{Data=Geometry.Parse("M0,10 C1,3 7,-1 15,0 C20,4 19,12 12,16 C7,18 2,16 0,10 Z"),Stretch=Stretch.Uniform,Width=size,Fill=new LinearGradientBrush(Color.FromRgb(255,120,146),Color.FromRgb(206,28,66),70),Opacity=.55+r.NextDouble()*.4};
      var turn=new RotateTransform();var flat=new ScaleTransform();var move=new TranslateTransform();p.RenderTransformOrigin=new Point(.5,.5);p.RenderTransform=new TransformGroup{Children={flat,turn,move}};c.Children.Add(p);
      var start=TimeSpan.FromSeconds(-time*i/9);
      Play(move,TranslateTransform.YProperty,-40,790,time,start,false);Play(move,TranslateTransform.XProperty,x-70,x+90,3+r.NextDouble()*3,start,true);
      Play(turn,RotateTransform.AngleProperty,0,r.Next(2)==0?360:-360,7+r.NextDouble()*6,start,false);Play(flat,ScaleTransform.ScaleYProperty,1,.35,2+r.NextDouble()*2,start,true);
    }
  }
  static void Play(Animatable o,DependencyProperty p,double a,double b,double s,TimeSpan start,bool back){
    var d=new DoubleAnimation(a,b,TimeSpan.FromSeconds(s)){BeginTime=start,RepeatBehavior=RepeatBehavior.Forever,AutoReverse=back};if(back)d.EasingFunction=new SineEase{EasingMode=EasingMode.EaseInOut};Timeline.SetDesiredFrameRate(d,30);o.BeginAnimation(p,d);
  }

  // ---- Windows: round corners, and the folder window that accepts a pasted path and shows hidden folders
  [DllImport("dwmapi.dll")]static extern int DwmSetWindowAttribute(IntPtr h,int a,ref int v,int n);
  [ComImport,Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")]class OpenDialog{}
  [ComImport,Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]interface IItem{void BindToHandler();void GetParent();void GetDisplayName(uint n,[MarshalAs(UnmanagedType.LPWStr)]out string s);}
  [ComImport,Guid("42f85136-db7e-439c-85f1-e4075d135fc8"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]interface IDialog{
    [PreserveSig]int Show(IntPtr h);void SetFileTypes();void SetFileTypeIndex();void GetFileTypeIndex();void Advise();void Unadvise();void SetOptions(uint o);void GetOptions(out uint o);void SetDefaultFolder();void SetFolder();void GetFolder();void GetCurrentSelection();
    void SetFileName();void GetFileName();void SetTitle([MarshalAs(UnmanagedType.LPWStr)]string s);void SetOkButtonLabel();void SetFileNameLabel();void GetResult(out IItem i);}
  string PickFolder(string title){
    var d=(IDialog)new OpenDialog();uint o;d.GetOptions(out o);d.SetOptions(o|0x20|0x40|0x10000000);d.SetTitle(title);   // folders only, real folders only, hidden ones too
    if(d.Show(new WindowInteropHelper(w).Handle)!=0)return null;IItem i;d.GetResult(out i);string s;i.GetDisplayName(0x80058000,out s);return s;
  }
}
