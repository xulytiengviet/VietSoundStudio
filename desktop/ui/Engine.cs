// SPDX-License-Identifier: MIT
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

internal static class Engine {
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
    delegate int Sink(IntPtr samples, int count, int done, int total);

    [DllImport("vss.dll", CallingConvention=CallingConvention.Cdecl, ExactSpelling=true)]
    [DefaultDllImportSearchPaths(DllImportSearchPath.ApplicationDirectory | DllImportSearchPath.System32)]
    static extern int vss_render(byte[] root, byte[] text, float speed, Sink callback);

    static byte[] Utf8(string s) { return Encoding.UTF8.GetBytes(s + "\0"); }
    static readonly string[] Numbers = "không một hai ba bốn năm sáu bảy tám chín".Split(' ');

    internal static string Prepare(string s) {
        if (s.Length > 6000) throw new ArgumentException("Giới hạn 6.000 ký tự.");
        s = s.Normalize().ToLowerInvariant();
        s = Regex.Replace(s, "[0-9]", m => " " + Numbers[m.Value[0]-'0'] + " ");
        s = Regex.Replace(s, @"[\r\n]+", " . ");
        s = Regex.Replace(s, @"[;:–—]", " , ");
        s = Regex.Replace(s, @"([,.!?])", " $1 ");
        return Regex.Replace(s, @"[^\p{L},.!?]+", " ").Trim();
    }

    static void Header(BinaryWriter w, int size) {
        w.Write(Encoding.ASCII.GetBytes("RIFF"));
        w.Write(36 + size);
        w.Write(Encoding.ASCII.GetBytes("WAVEfmt "));
        w.Write(16); w.Write((short)1); w.Write((short)1);
        w.Write(22050); w.Write(44100); w.Write((short)2); w.Write((short)16);
        w.Write(Encoding.ASCII.GetBytes("data")); w.Write(size);
    }

    internal static void Render(string text, string dest, float rate,
                                CancellationToken token, Action<int,int> progress) {
        var normalized = Prepare(text);
        if (!Regex.IsMatch(normalized, @"\p{L}")) throw new ArgumentException("Hãy nhập nội dung cần đọc.");
        var temp = dest + "." + Guid.NewGuid().ToString("N") + ".part";
        try {
            using (var w = new BinaryWriter(new FileStream(temp, FileMode.CreateNew, FileAccess.Write, FileShare.None))) {
                Header(w, 0);
                Exception failed = null;
                Sink sink = delegate(IntPtr samples, int count, int done, int total) {
                    try {
                        token.ThrowIfCancellationRequested();
                        if (count > 0) {
                            var bytes = new byte[checked(count * 2)];
                            Marshal.Copy(samples, bytes, 0, bytes.Length);
                            w.Write(bytes);
                        }
                        progress(done, total);
                        return 1;
                    } catch (Exception ex) { failed = ex; return 0; }
                };
                int result = vss_render(Utf8(AppDomain.CurrentDomain.BaseDirectory),
                                        Utf8(normalized), rate, sink);
                if (failed != null) throw failed;
                if (result == 1) throw new InvalidDataException("Có ký tự chưa hỗ trợ. Hãy dùng chữ tiếng Việt hoặc chữ số.");
                if (result != 0 || w.BaseStream.Length <= 44)
                    throw new InvalidDataException("Không đọc được mô hình hoặc bảng phát âm VSS. Mã " + result);
                var size = checked((int)w.BaseStream.Length - 44);
                w.Seek(0, SeekOrigin.Begin);
                Header(w, size);
            }
            token.ThrowIfCancellationRequested();
            File.Move(temp, dest);
        } finally {
            if (File.Exists(temp)) File.Delete(temp);
        }
    }

    internal static int Test(string folder) {
        Directory.CreateDirectory(folder);
        var path = Path.Combine(folder, "vss-" + Guid.NewGuid().ToString("N") + ".wav");
        if (Prepare("Việt 20!") != "việt hai không !") return 11;
        if (Prepare("Vie\u0323\u0302t") != "việt") return 17;
        using (var c = new CancellationTokenSource()) {
            try {
                Render("Một. Hai.", path, 1, c.Token, (i,n) => c.Cancel());
                return 12;
            } catch (OperationCanceledException) { if (File.Exists(path)) return 13; }
        }
        Render("Xin chào Việt Nam. Hôm nay trời đẹp.", path, 1, CancellationToken.None, (i,n) => {});
        byte[] bytes = File.ReadAllBytes(path);
        if (bytes.Length < 22050 || BitConverter.ToInt32(bytes,40) != bytes.Length - 44 ||
            BitConverter.ToInt32(bytes,24) != 22050) return 14;
        for (int i=44; i<bytes.Length; ++i) if (bytes[i] != 0) return 0;
        return 15;
    }
}
