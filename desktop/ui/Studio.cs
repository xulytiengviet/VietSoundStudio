// SPDX-License-Identifier: MIT
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Media;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

[assembly: System.Reflection.AssemblyCompany("Long Ngo")]
[assembly: System.Reflection.AssemblyProduct("VietSoundStudio")]
[assembly: System.Reflection.AssemblyVersion("0.1.0.1")]

sealed class Studio : Form {
    static readonly Color Ink = Color.FromArgb(23, 46, 54);
    static readonly Color Teal = Color.FromArgb(12, 84, 96);
    static readonly Color Muted = Color.FromArgb(80, 105, 115);
    static readonly Color Paper = Color.FromArgb(241, 246, 247);
    const AnchorStyles Wide = AnchorStyles.Left | AnchorStyles.Right | AnchorStyles.Top;
    const AnchorStyles Fill = Wide | AnchorStyles.Bottom;
    const AnchorStyles BottomLeft = AnchorStyles.Left | AnchorStyles.Bottom;
    const AnchorStyles BottomRight = AnchorStyles.Right | AnchorStyles.Bottom;
    readonly string library = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyMusic), "VietSoundStudio");
    readonly SoundPlayer player = new SoundPlayer();
    readonly TextBox editor = new TextBox();
    readonly ListBox history = new ListBox();
    readonly NumericUpDown rate = new NumericUpDown();
    readonly ProgressBar bar = new ProgressBar();
    readonly Label status, count;
    readonly Button export, preview, stop;
    CancellationTokenSource current;
    string sample;
    bool closing;

    Label Caption(Control parent, string text, int x, int y, int w, int h, float pt, Color ink, bool bold=false) {
        var l = new Label { Text=text, ForeColor=ink, AutoEllipsis=true, TextAlign=ContentAlignment.MiddleLeft,
            Font=new Font("Segoe UI",pt,bold ? FontStyle.Bold : FontStyle.Regular), UseMnemonic=false };
        l.SetBounds(x,y,w,h);
        parent.Controls.Add(l);
        return l;
    }
    Button ActionButton(Control parent, string text, int x, int y, int w, EventHandler click, bool primary=false) {
        var b = new Button { Text=text, FlatStyle=FlatStyle.Flat, BackColor=primary ? Teal : Paper,
            ForeColor=primary ? Color.White : Teal, Cursor=Cursors.Hand, Font=new Font("Segoe UI",10,FontStyle.Bold) };
        b.FlatAppearance.BorderSize = 0;
        b.SetBounds(x,y,w,42);
        b.Click += click;
        parent.Controls.Add(b);
        return b;
    }
    Studio() {
        Text = "VietSoundStudio";
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        Font = new Font("Segoe UI",10);
        ForeColor = Ink;
        BackColor = Paper;
        StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size(1000, 634);
        MinimumSize = new Size(850,560);
        AutoScaleDimensions = new SizeF(96,96);
        AutoScaleMode = AutoScaleMode.Dpi;
        var badge = Caption(this,"VSS",24,18,62,42,14,Color.White,true);
        badge.BackColor=Teal; badge.TextAlign=ContentAlignment.MiddleCenter;
        Caption(this,"VietSoundStudio   ·   Beta 1",100,16,320,45,17,Ink,true);
        Caption(this,"●   Ngoại tuyến",821,17,155,43,10,Teal,true).Anchor=AnchorStyles.Top|AnchorStyles.Right;
        var side = new Panel { BackColor=Color.White, Bounds=new Rectangle(24,80,274,490),
            Anchor=AnchorStyles.Left | AnchorStyles.Top | AnchorStyles.Bottom };
        Controls.Add(side);
        Caption(side,"GIỌNG ĐỌC",18,16,235,25,9,Muted,true);
        Caption(side,"Tiếng Việt",18,44,235,35,15,Ink,true);
        Caption(side,"VAIS1000   •   INT8   •   CPU",18,81,240,24,10,Muted);
        Caption(side,"Tốc độ",18,128,100,32,11,Ink,true);
        rate.SetBounds(144,130,104,32);
        rate.Minimum=.65m; rate.Maximum=1.50m; rate.DecimalPlaces=2; rate.Increment=.05m;
        rate.Value=1m; rate.AccessibleName="Tốc độ đọc"; rate.Font=new Font("Segoe UI",12);
        side.Controls.Add(rate);
        Caption(side,"LỊCH SỬ WAV",18,193,230,26,9,Muted,true);
        history.SetBounds(22,229,230,175);
        history.Anchor=Fill; history.BorderStyle=BorderStyle.None; history.ForeColor=Ink;
        history.IntegralHeight=false; history.AccessibleName="Lịch sử WAV";
        history.DoubleClick += (s,e) => PlaySelection();
        history.KeyDown += (s,e) => { if(e.KeyCode==Keys.Enter) PlaySelection(); };
        side.Controls.Add(history);
        ActionButton(side,"Phát",18,428,78,(s,e)=>PlaySelection()).Anchor=BottomLeft;
        ActionButton(side,"Mở thư mục",104,428,151,(s,e)=>OpenFolder()).Anchor=BottomLeft;
        var main = new Panel { BackColor=Color.White, Bounds=new Rectangle(314,80,662,490), Anchor=Fill };
        Controls.Add(main);
        Caption(main,"Soạn nội dung",19,13,292,40,15,Ink,true);
        count=Caption(main,"0 / 6.000",458,19,180,30,10,Muted);
        count.TextAlign=ContentAlignment.MiddleRight; count.Anchor=AnchorStyles.Top|AnchorStyles.Right;
        var outline=new Panel { Bounds=new Rectangle(22,68,618,333),BackColor=Paper, Anchor=Fill };
        main.Controls.Add(outline);
        editor.SetBounds(14,14,590,305); editor.Multiline=true; editor.ScrollBars=ScrollBars.Vertical;
        editor.Font=new Font("Segoe UI",13); editor.ForeColor=Ink; editor.BackColor=Paper;
        editor.AccessibleName="Văn bản cần đọc"; editor.MaxLength=6000; editor.Anchor=Fill;
        editor.BorderStyle=BorderStyle.None;
        editor.TextChanged += (s,e)=>count.Text=editor.TextLength+" / 6.000";
        outline.Controls.Add(editor);
        preview=ActionButton(main,"Nghe thử",22,428,125,async (s,e)=>await Create(true));
        preview.Anchor=BottomLeft;
        stop=ActionButton(main,"Dừng",156,428,95,(s,e)=>Stop());
        stop.Anchor=BottomLeft;
        export=ActionButton(main,"Xuất WAV",478,428,162,async (s,e)=>await Create(false),true);
        export.Anchor=BottomRight;
        status=Caption(this,"Sẵn sàng   •   WAV 22.050 Hz, 16 bit, mono",24,580,720,40,10,Muted);
        status.Anchor=BottomLeft|AnchorStyles.Right;
        bar.SetBounds(760,593,216,10); bar.Anchor=BottomRight; Controls.Add(bar);
        Shown += (s,e)=>{ RefreshList(); editor.Focus(); };
        FormClosing += (s,e)=>{
            Stop();
            if (current!=null) { closing=true; e.Cancel=true; }
            else { player.Dispose(); ClearSample(); }
        };
    }

    void Stop() {
        player.Stop();
        if (current!=null) { current.Cancel(); status.Text="Đang dừng sau đoạn hiện tại…"; }
        else status.Text="Đã dừng.";
    }
    void ClearSample() {
        try { if (sample!=null) File.Delete(sample); } catch (IOException) {} catch (UnauthorizedAccessException) {}
    }
    void RefreshList() {
        try {
            history.Items.Clear();
            if (Directory.Exists(library))
                history.Items.AddRange(Directory.GetFiles(library,"VSS-*.wav")
                    .OrderByDescending(x=>x).Take(100).Select(x=>Path.GetFileName(x)).ToArray());
            if(history.Items.Count>0) history.SelectedIndex=0;
        } catch (Exception e) { status.Text=e.Message; }
    }
    void PlaySelection() {
        if (current!=null) return;
        if (history.SelectedItem==null) { status.Text="Chưa có bản ghi. Hãy xuất WAV trước."; return; }
        Play(Path.Combine(library,history.SelectedItem.ToString()));
    }
    void Play(string path) {
        try {
            player.Stop(); player.SoundLocation=path; player.Load(); player.Play();
            status.Text=path==sample ? "Nghe thử tối đa 240 ký tự đầu." : "Phát  •  "+Path.GetFileName(path);
        } catch (Exception e) { status.Text=e.Message; }
    }
    void OpenFolder() {
        try { Directory.CreateDirectory(library); Process.Start(new ProcessStartInfo(library){UseShellExecute=true}); }
        catch (Exception e) { status.Text=e.Message; }
    }
    async Task Create(bool trial) {
        if (current!=null) return;
        string text=editor.Text.Trim();
        if (text.Length==0 && trial) text="Xin chào. Đây là giọng đọc tiếng Việt trên máy tính của bạn.";
        if (text.Length==0) { editor.Focus(); status.Text="Hãy nhập nội dung cần đọc."; return; }
        if (trial && text.Length>240) {
            int cut=text.LastIndexOf(' ',239);
            text=text.Substring(0,cut>0 ? cut : (char.IsHighSurrogate(text[239]) ? 239 : 240));
        }
        player.Stop(); ClearSample();
        current=new CancellationTokenSource();
        export.Enabled=preview.Enabled=rate.Enabled=history.Enabled=false;
        editor.ReadOnly=true; bar.Value=0; status.Text="Đang chuẩn bị giọng đọc…";
        try {
            if (!trial) Directory.CreateDirectory(library);
            string path=trial ? Path.Combine(Path.GetTempPath(),"VSS-"+Guid.NewGuid().ToString("N")+".wav")
                              : Path.Combine(library,"VSS-"+DateTime.Now.ToString("yyyyMMdd-HHmmss-fff")+".wav");
            if (trial) sample=path;
            float speed=(float)rate.Value;
            var token=current.Token;
            await Task.Run(()=>Engine.Render(text,path,speed,token,(done,total)=>{
                BeginInvoke((Action)(()=>{
                    bar.Value=Math.Min(99,100*done/total);
                    status.Text="Đang tạo giọng đọc   •   "+done+" / "+total+" đoạn";
                }));
            }));
            bar.Value=100;
            if (trial && !closing) Play(path);
            else { RefreshList(); status.Text="Đã lưu trong Nhạc / VietSoundStudio   •   "+Path.GetFileName(path); }
        } catch (OperationCanceledException) { bar.Value=0; status.Text="Đã hủy. Không lưu bản dở dang."; }
          catch (Exception ex) { bar.Value=0; status.Text=ex.Message; }
        finally {
            current.Dispose(); current=null;
            export.Enabled=preview.Enabled=rate.Enabled=history.Enabled=true; editor.ReadOnly=false;
            if (closing) Close();
        }
    }

    [STAThread]
    static int Main(string[] args) {
        if (args.Length==2 && args[0]=="--self-test") {
            try { return Engine.Test(args[1]); }
            catch (Exception ex) { Console.Error.WriteLine(ex); return 16; }
        }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new Studio());
        return 0;
    }
}
