// 归位·劫 外壳启动器（.NET Framework 4.x，WinForms，单文件小 exe，无控制台）
// 作用：先画与游戏内启动画面同一张白底「归位·劫」，等游戏首帧真正绘制后再淡出交接。
// 编译：见同目录 build.ps1（用 Windows 自带 csc.exe，无需额外安装运行时）。
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

static class Native
{
    [DllImport("user32.dll")]
    public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
    [DllImport("user32.dll")]
    public static extern bool SetProcessDPIAware();

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern IntPtr CreateMutexW(IntPtr attr, bool owner, string name);
    [DllImport("kernel32.dll")]
    public static extern uint GetLastError();

    public delegate bool EnumProc(IntPtr hwnd, IntPtr lparam);
    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumProc cb, IntPtr lparam);
    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")]
    public static extern bool GetClientRect(IntPtr hwnd, out RECT rect);
    [DllImport("user32.dll")]
    public static extern bool ClientToScreen(IntPtr hwnd, ref POINT pt);
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hwnd);
    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")]
    public static extern bool BringWindowToTop(IntPtr hwnd);
    [DllImport("user32.dll")]
    public static extern IntPtr SetFocus(IntPtr hwnd);
    [DllImport("user32.dll")]
    public static extern bool AllowSetForegroundWindow(int pid);
    [DllImport("user32.dll")]
    public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool attach);
    [DllImport("kernel32.dll")]
    public static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")]
    public static extern bool SetWindowPos(IntPtr hwnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
    public static readonly IntPtr HWND_TOPMOST = new IntPtr(-1);
    public static readonly IntPtr HWND_NOTOPMOST = new IntPtr(-2);
    public const uint SWP_NOSIZE = 0x0001;
    public const uint SWP_NOMOVE = 0x0002;
    public const uint SWP_NOACTIVATE = 0x0010;

    // 抢前台：直接 SetForegroundWindow → 附到当前前台线程 → 短暂置顶闪烁兜底
    public static bool ForceForeground(IntPtr hwnd)
    {
        if (hwnd == IntPtr.Zero) return false;
        if (GetForegroundWindow() == hwnd) return true;
        try
        {
            if (SetForegroundWindow(hwnd) && GetForegroundWindow() == hwnd) return true;

            uint pid;
            IntPtr fg = GetForegroundWindow();
            uint fgTid = (fg != IntPtr.Zero) ? GetWindowThreadProcessId(fg, out pid) : 0;
            uint cur = GetCurrentThreadId();
            bool attached = false;
            try
            {
                if (fgTid != 0 && fgTid != cur) attached = AttachThreadInput(cur, fgTid, true);
                BringWindowToTop(hwnd);
                SetFocus(hwnd);
                if (SetForegroundWindow(hwnd) && GetForegroundWindow() == hwnd) return true;
            }
            finally
            {
                if (attached) AttachThreadInput(cur, fgTid, false);
            }

            // Windows 前台锁的兜底：置顶闪一下再撤销
            SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
            SetForegroundWindow(hwnd);
            SetWindowPos(hwnd, HWND_NOTOPMOST, 0, 0, 0, 0,
                SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
            return GetForegroundWindow() == hwnd;
        }
        catch { return false; }
    }
    [DllImport("winmm.dll")]
    public static extern uint timeBeginPeriod(uint ms);
    [DllImport("winmm.dll")]
    public static extern uint timeEndPeriod(uint ms);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int X, Y; }

    public static IntPtr FindGameWindow(int pid)
    {
        IntPtr found = IntPtr.Zero;
        int best = 0;
        EnumWindows(delegate(IntPtr h, IntPtr l)
        {
            uint p;
            GetWindowThreadProcessId(h, out p);
            if (p != (uint)pid) return true;
            if (!IsWindowVisible(h)) return true;
            RECT r;
            if (!GetClientRect(h, out r)) return true;
            int w = r.Right - r.Left;
            int hh = r.Bottom - r.Top;
            if (w < 200 || hh < 200) return true;
            if (w * hh > best) { best = w * hh; found = h; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static Rectangle ClientScreenRect(IntPtr hwnd)
    {
        RECT r;
        GetClientRect(hwnd, out r);
        POINT p = new POINT();
        p.X = 0; p.Y = 0;
        ClientToScreen(hwnd, ref p);
        return new Rectangle(p.X, p.Y, r.Right - r.Left, r.Bottom - r.Top);
    }
}

class SplashForm : Form
{
    readonly Bitmap _image;
    readonly Stopwatch _clock;
    readonly string _logPath;
    bool _logged;

    public SplashForm(Bitmap image, Stopwatch clock, string logPath)
    {
        _image = image;
        _clock = clock;
        _logPath = logPath;

        AutoScaleMode = AutoScaleMode.None;
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        TopMost = true;
        StartPosition = FormStartPosition.Manual;
        BackColor = Color.White;
        DoubleBuffered = true;
        SetStyle(ControlStyles.AllPaintingInWmPaint |
                 ControlStyles.UserPaint |
                 ControlStyles.OptimizedDoubleBuffer, true);
        // 先设成近乎不透明，让窗口一开始就是 layered，淡出时不会在 1.0 处切换模式
        try { Opacity = 0.996; } catch { }
    }

    protected override CreateParams CreateParams
    {
        get
        {
            CreateParams cp = base.CreateParams;
            cp.ExStyle |= 0x00000080; // WS_EX_TOOLWINDOW：不进任务栏
            return cp;
        }
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        if (_image != null)
        {
            e.Graphics.DrawImageUnscaled(_image, 0, 0);
        }
        else
        {
            e.Graphics.Clear(Color.White);
        }
        if (!_logged)
        {
            _logged = true;
            Program.Log(_logPath, "LAUNCHER_LOGO_MS", _clock.ElapsedMilliseconds);
            Program.Log(_logPath, "LAUNCHER_LOGO_WALL_MS", Program.WallMs());
        }
    }

    public bool Painted
    {
        get { return _logged; }
    }
}

static class Program
{
    static Stopwatch Clock;
    static string LogPath = "";
    static string ReadyPath = "";
    static Process Game;
    static SplashForm Form;
    static int Result = 1;
    static long GameStartMs;
    static bool Fading;
    static double OpacityValue = 0.996;
    static IntPtr GameHwnd = IntPtr.Zero;
    static bool GameTopmostFallback;

    static int OutW = 1280;
    static int OutH = 720;
    static int OutX;
    static int OutY;
    static bool HavePos;
    static bool HaveRes;
    static bool Fullscreen;
    static string RootOverride = "";

    [STAThread]
    static int Main(string[] args)
    {
        Clock = Stopwatch.StartNew();
        Native.timeBeginPeriod(1);
        try
        {
            if (!Native.SetProcessDpiAwarenessContext(new IntPtr(-4)))
                Native.SetProcessDPIAware();
        }
        catch
        {
            try { Native.SetProcessDPIAware(); } catch { }
        }

        string exePath = "";
        List<string> pass = new List<string>();
        ParseArgs(args, ref exePath, pass);

        // 一律按 exe 自身位置解析，不依赖双击时的工作目录
        string appDir = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
        string projectRoot = null;
        if (!string.IsNullOrEmpty(RootOverride))
        {
            string r = Path.IsPathRooted(RootOverride) ? RootOverride : Path.Combine(appDir, RootOverride);
            if (File.Exists(Path.Combine(r, "project.godot"))) projectRoot = r;
            else
            {
                Log(LogPath, "LAUNCHER_ERROR", 0);
                Log(LogPath, "LAUNCHER_ERROR_DETAIL", 0, "root_not_found " + r);
                ShowError("--root 指定的目录不是工程根目录（缺少 project.godot）：\n\n" + r);
                return 2;
            }
        }
        else
        {
            projectRoot = FindProjectRoot(appDir);
        }

        if (!string.IsNullOrEmpty(exePath))
        {
            if (!Path.IsPathRooted(exePath)) exePath = Path.Combine(appDir, exePath);
        }
        else
        {
            exePath = FindBuildGame(projectRoot);
            if (exePath == null)
            {
                string local = Path.Combine(appDir, "GuiWeiJie.exe");
                if (File.Exists(local)) exePath = local;
            }
        }

        if (exePath == null || !File.Exists(exePath))
        {
            Log(LogPath, "LAUNCHER_ERROR", 0);
            Log(LogPath, "LAUNCHER_ERROR_DETAIL", 0, "game_not_found " + (exePath == null ? "auto" : exePath));
            StringBuilder msg = new StringBuilder();
            msg.AppendLine("找不到游戏可执行文件，启动已取消。");
            msg.AppendLine();
            msg.AppendLine("已查找：");
            if (projectRoot != null)
                msg.AppendLine("  " + Path.Combine(projectRoot, "build") + "\\*.exe（需有同名 .pck）");
            else
                msg.AppendLine("  从 " + appDir + " 向上未找到 project.godot，无法定位工程根目录");
            msg.AppendLine("  " + Path.Combine(appDir, "GuiWeiJie.exe"));
            if (!string.IsNullOrEmpty(exePath)) msg.AppendLine("  " + exePath + "（--game 指定，但文件不存在）");
            msg.AppendLine();
            msg.Append("可用 --game=<游戏 exe 路径> 手动指定。");
            ShowError(msg.ToString());
            return 2;
        }

        // 单实例：第二个外壳直接退出，不叠窗口
        IntPtr mutex = Native.CreateMutexW(IntPtr.Zero, false, "Local\\GuiWeiJieBootLauncher");
        if (Native.GetLastError() == 183)
        {
            Log(LogPath, "LAUNCHER_SECOND_INSTANCE", Clock.ElapsedMilliseconds);
            return 0;
        }

        Rectangle screen = Screen.PrimaryScreen.Bounds;
        if (!HaveRes) { OutW = 1280; OutH = 720; }
        if (!HavePos)
        {
            OutX = (screen.Width - OutW) / 2;
            OutY = (screen.Height - OutH) / 2;
        }
        if (Fullscreen)
        {
            OutW = screen.Width;
            OutH = screen.Height;
            OutX = 0;
            OutY = 0;
        }

        Bitmap image;
        try { image = LoadSplash(OutW, OutH); }
        catch (Exception ex)
        {
            Log(LogPath, "LAUNCHER_ERROR", 0);
            Log(LogPath, "LAUNCHER_ERROR_DETAIL", 0, "splash_load_failed " + ex.Message);
            ShowError("内置启动图读取失败：\n\n" + ex.Message +
                "\n\n请重新编译外壳：tools\\boot-launcher\\build.ps1");
            return 3;
        }

        Form = new SplashForm(image, Clock, LogPath);
        Form.Bounds = new Rectangle(OutX, OutY, OutW, OutH);
        Form.Show();
        Log(LogPath, "LAUNCHER_SHOW_MS", Clock.ElapsedMilliseconds);

        // 双击时资源管理器仍是前台窗口：主动激活并抢前端，失败走 AttachThreadInput 兜底
        try { Form.Activate(); } catch { }
        bool fgOk = Native.ForceForeground(Form.Handle);
        Native.SetWindowPos(Form.Handle, Native.HWND_TOPMOST, 0, 0, 0, 0,
            Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE);
        Log(LogPath, "LAUNCHER_FG_MS", Clock.ElapsedMilliseconds);
        Log(LogPath, "LAUNCHER_FG_OK", fgOk ? 1 : 0);

        // 先把 logo 真正画到屏幕上，再拉起游戏，避免 StartProcess 的耗时拖后首帧
        Form.Update();
        for (int i = 0; i < 60 && !Form.Painted; i++)
        {
            Application.DoEvents();
            System.Threading.Thread.Sleep(2);
        }
        Log(LogPath, "LAUNCHER_PAINT_PUMP_MS", Clock.ElapsedMilliseconds);

        ReadyPath = Path.Combine(Path.GetTempPath(),
            "GuiWeiJieBoot_" + Process.GetCurrentProcess().Id + "_" +
            Guid.NewGuid().ToString("N") + ".ready");
        try { if (File.Exists(ReadyPath)) File.Delete(ReadyPath); } catch { }

        string argLine = BuildGameArgs(pass);
        Log(LogPath, "LAUNCHER_GAME_EXE", 0, exePath);
        Log(LogPath, "LAUNCHER_GAME_ARGS", 0, argLine);
        Log(LogPath, "LAUNCHER_READY_FILE", 0, ReadyPath);

        try
        {
            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = exePath;
            psi.Arguments = argLine;
            psi.WorkingDirectory = Path.GetDirectoryName(exePath);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            Game = Process.Start(psi);
            GameStartMs = Clock.ElapsedMilliseconds;
            Log(LogPath, "LAUNCHER_GAME_START_MS", GameStartMs);
            Log(LogPath, "LAUNCHER_GAME_START_WALL_MS", WallMs());
            Log(LogPath, "LAUNCHER_GAME_PID", 0, Game.Id.ToString());
        }
        catch (Exception ex)
        {
            Log(LogPath, "LAUNCHER_ERROR", Clock.ElapsedMilliseconds);
            Log(LogPath, "LAUNCHER_ERROR_DETAIL", 0, "start_failed " + ex.Message);
            try { Form.Close(); } catch { }
            ShowError("无法启动游戏：\n\n" + exePath + "\n\n" + ex.Message);
            return 4;
        }

        Timer timer = new Timer();
        timer.Interval = 10;
        timer.Tick += OnTick;
        timer.Start();
        Application.Run(Form);
        timer.Stop();

        try { if (File.Exists(ReadyPath)) File.Delete(ReadyPath); } catch { }
        GC.KeepAlive(mutex);
        return Result;
    }

    static void OnTick(object sender, EventArgs e)
    {
        if (Form == null) return;
        // 游戏若带 --always-on-top 会盖住外壳（引擎先给一块白底），这里持续把外壳拉回最上层
        Native.SetWindowPos(Form.Handle, Native.HWND_TOPMOST, 0, 0, 0, 0,
            Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE);
        if (Fading) { StepFade(); return; }

        if (Game == null) { Fail("no_game"); return; }
        if (Game.HasExited) { Fail("game_exited"); return; }

        long now = Clock.ElapsedMilliseconds;
        if (!string.IsNullOrEmpty(ReadyPath) && File.Exists(ReadyPath))
        {
            Log(LogPath, "LAUNCHER_GAME_READY_MS", now);
            Log(LogPath, "LAUNCHER_GAME_READY_WALL_MS", WallMs());

            IntPtr hwnd = Native.FindGameWindow(Game.Id);
            if (hwnd != IntPtr.Zero)
            {
                Rectangle cr = Native.ClientScreenRect(hwnd);
                if (cr.Width == Form.Width && cr.Height == Form.Height)
                {
                    if (cr.X != Form.Left || cr.Y != Form.Top)
                    {
                        // 只做位置微调：两边同一张图，移动不可见
                        Form.Location = new Point(cr.X, cr.Y);
                    }
                }
                GameHwnd = hwnd;
                // 交接时把游戏窗口顶到前台：外壳此刻是前台进程，SetForegroundWindow 通常直接成功；
                // 被系统拒绝时临时置顶游戏窗口，淡出结束后再恢复普通层级
                Native.AllowSetForegroundWindow(Game.Id);
                bool gameFg = Native.ForceForeground(hwnd);
                if (!gameFg)
                {
                    GameTopmostFallback = Native.SetWindowPos(hwnd, Native.HWND_TOPMOST, 0, 0, 0, 0,
                        Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE);
                }
                Log(LogPath, "LAUNCHER_GAME_FG", gameFg ? 1 : 0);
            }
            StartFade();
            return;
        }

        if (now - GameStartMs > 15000) { Fail("timeout"); }
    }

    static void StartFade()
    {
        Fading = true;
        Log(LogPath, "LAUNCHER_FADE_START_MS", Clock.ElapsedMilliseconds);
        Log(LogPath, "LAUNCHER_FADE_START_WALL_MS", WallMs());
    }

    static void StepFade()
    {
        OpacityValue -= 0.06;
        if (OpacityValue <= 0.0)
        {
            try { Form.Opacity = 0.0; } catch { }
            Log(LogPath, "LAUNCHER_FADE_DONE_MS", Clock.ElapsedMilliseconds);
            Log(LogPath, "LAUNCHER_FADE_DONE_WALL_MS", WallMs());
            Log(LogPath, "LAUNCHER_RESULT", 0, "ok");
            Result = 0;
            // 交接用的临时置顶在这里恢复，避免游戏窗口长期占着 topmost
            if (GameTopmostFallback && GameHwnd != IntPtr.Zero)
            {
                Native.SetWindowPos(GameHwnd, Native.HWND_NOTOPMOST, 0, 0, 0, 0,
                    Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE);
                Log(LogPath, "LAUNCHER_GAME_TOPMOST_RESTORED", Clock.ElapsedMilliseconds);
            }
            Form.Close();
            // 外壳关闭后确认焦点在游戏窗口上，避免出现"窗口在但需要点一下才响应"
            if (GameHwnd != IntPtr.Zero && Native.GetForegroundWindow() != GameHwnd)
            {
                bool ok = Native.ForceForeground(GameHwnd);
                Log(LogPath, "LAUNCHER_EXIT_GAME_FG", ok ? 1 : 0);
            }
            return;
        }
        try { Form.Opacity = OpacityValue; } catch { }
    }

    static void Fail(string reason)
    {
        Log(LogPath, "LAUNCHER_ERROR", Clock.ElapsedMilliseconds);
        Log(LogPath, "LAUNCHER_ERROR_DETAIL", 0, reason);
        Log(LogPath, "LAUNCHER_RESULT", 0, "fail");
        Result = 1;
        if (Form != null) Form.Close();
    }

    static void ShowError(string text)
    {
        try
        {
            MessageBox.Show(text, "归位·劫 启动器",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
        catch { }
    }

    // 从 exe 所在目录向上最多 4 级查找 project.godot
    static string FindProjectRoot(string startDir)
    {
        try
        {
            DirectoryInfo d = new DirectoryInfo(startDir.TrimEnd('\\'));
            for (int i = 0; i <= 4 && d != null; i++)
            {
                if (File.Exists(Path.Combine(d.FullName, "project.godot"))) return d.FullName;
                d = d.Parent;
            }
        }
        catch { }
        return null;
    }

    // 工程根 build\ 下找一个带同名 .pck 的导出 exe
    static string FindBuildGame(string projectRoot)
    {
        if (string.IsNullOrEmpty(projectRoot)) return null;
        try
        {
            string dir = Path.Combine(projectRoot, "build");
            if (!Directory.Exists(dir)) return null;
            string[] exes = Directory.GetFiles(dir, "*.exe");
            Array.Sort(exes, StringComparer.OrdinalIgnoreCase);
            for (int i = 0; i < exes.Length; i++)
            {
                if (File.Exists(Path.ChangeExtension(exes[i], ".pck"))) return exes[i];
            }
        }
        catch { }
        return null;
    }

    static void ParseArgs(string[] args, ref string exePath, List<string> pass)
    {
        for (int i = 0; i < args.Length; i++)
        {
            string a = args[i];
            if (a.StartsWith("--game="))
            {
                exePath = a.Substring("--game=".Length);
                continue;
            }
            if (a.StartsWith("--launcher-log="))
            {
                LogPath = a.Substring("--launcher-log=".Length);
                continue;
            }
            if (a.StartsWith("--root="))
            {
                RootOverride = a.Substring("--root=".Length);
                continue;
            }
            pass.Add(a);

            if (a == "--resolution" && i + 1 < args.Length)
            {
                int w, h;
                if (ParseSize(args[i + 1], out w, out h)) { OutW = w; OutH = h; HaveRes = true; }
            }
            else if (a.StartsWith("--resolution="))
            {
                int w, h;
                if (ParseSize(a.Substring("--resolution=".Length), out w, out h)) { OutW = w; OutH = h; HaveRes = true; }
            }
            else if (a == "--position" && i + 1 < args.Length)
            {
                int x, y;
                if (ParsePos(args[i + 1], out x, out y)) { OutX = x; OutY = y; HavePos = true; }
            }
            else if (a.StartsWith("--position="))
            {
                int x, y;
                if (ParsePos(a.Substring("--position=".Length), out x, out y)) { OutX = x; OutY = y; HavePos = true; }
            }
            else if (a == "--fullscreen")
            {
                Fullscreen = true;
            }
        }
    }

    static bool ParseSize(string s, out int w, out int h)
    {
        w = 0; h = 0;
        string[] p = s.ToLowerInvariant().Split('x');
        return p.Length == 2 && int.TryParse(p[0], out w) && int.TryParse(p[1], out h) && w > 0 && h > 0;
    }

    static bool ParsePos(string s, out int x, out int y)
    {
        x = 0; y = 0;
        string[] p = s.Split(',');
        return p.Length == 2 && int.TryParse(p[0], out x) && int.TryParse(p[1], out y);
    }

    static string BuildGameArgs(List<string> pass)
    {
        bool hasWindowed = false;
        bool hasFullscreen = false;
        bool hasReady = false;
        foreach (string s in pass)
        {
            if (s == "--windowed") hasWindowed = true;
            if (s == "--fullscreen") hasFullscreen = true;
            if (s.StartsWith("--boot-ready-file=")) hasReady = true;
        }

        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < pass.Count; i++)
        {
            if (sb.Length > 0) sb.Append(' ');
            sb.Append(Quote(pass[i]));
        }

        if (Fullscreen)
        {
            if (!hasFullscreen) sb.Append(" --fullscreen");
        }
        else
        {
            if (!HaveRes)
            {
                if (sb.Length > 0) sb.Append(' ');
                sb.Append("--resolution ").Append(OutW).Append('x').Append(OutH);
            }
            if (!HavePos)
            {
                if (sb.Length > 0) sb.Append(' ');
                sb.Append("--position ").Append(OutX).Append(',').Append(OutY);
            }
            if (!hasWindowed && !hasFullscreen)
            {
                if (sb.Length > 0) sb.Append(' ');
                sb.Append("--windowed");
            }
        }

        if (!hasReady)
        {
            if (sb.Length > 0) sb.Append(' ');
            sb.Append("--boot-ready-file=").Append(Quote(ReadyPath));
        }
        return sb.ToString();
    }

    static string Quote(string s)
    {
        if (s.Length > 0 && s.IndexOfAny(new char[] { ' ', '\t', '"' }) < 0) return s;
        StringBuilder sb = new StringBuilder();
        sb.Append('"');
        int bs = 0;
        foreach (char c in s)
        {
            if (c == '\\') { bs++; sb.Append(c); }
            else if (c == '"') { sb.Append('\\', bs + 1); sb.Append('"'); bs = 0; }
            else { sb.Append(c); bs = 0; }
        }
        sb.Append('"');
        return sb.ToString();
    }

    static Bitmap LoadSplash(int w, int h)
    {
        Bitmap src;
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("GuiWeiJieSplash"))
        {
            if (s == null) throw new Exception("embedded splash missing");
            using (Bitmap tmp = new Bitmap(s)) { src = new Bitmap(tmp); }
        }

        // 内嵌图已经是目标尺寸时直接使用，省掉解码后的二次缩放开销
        if (src.Width == w && src.Height == h) return src;

        Bitmap dst = new Bitmap(w, h, PixelFormat.Format32bppPArgb);
        using (Graphics g = Graphics.FromImage(dst))
        {
            g.Clear(Color.White);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.SmoothingMode = SmoothingMode.HighQuality;
            double scale = Math.Min((double)w / src.Width, (double)h / src.Height);
            int dw = (int)Math.Round(src.Width * scale);
            int dh = (int)Math.Round(src.Height * scale);
            g.DrawImage(src, (w - dw) / 2, (h - dh) / 2, dw, dh);
        }
        src.Dispose();
        return dst;
    }

    public static long WallMs()
    {
        return (long)(DateTime.UtcNow - new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc)).TotalMilliseconds;
    }

    public static void Log(string path, string key, long ms)
    {
        Log(path, key, ms, null);
    }

    public static void Log(string path, string key, long ms, string detail)
    {
        if (string.IsNullOrEmpty(path)) return;
        try
        {
            string line = (detail == null)
                ? string.Format("{0} {1}", key, ms)
                : string.Format("{0} {1} {2}", key, ms, detail);
            File.AppendAllText(path, line + Environment.NewLine);
        }
        catch { }
    }
}
