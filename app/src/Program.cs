using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("ScreenCycle")]
[assembly: AssemblyDescription("Rotates apps and websites on a display screen")]
[assembly: AssemblyProduct("ScreenCycle")]
[assembly: AssemblyCompany("NovaFox")]
[assembly: AssemblyVersion("1.2.1.0")]
[assembly: AssemblyFileVersion("1.2.1.0")]

namespace ScreenCycle
{
    public static class Program
    {
        internal static readonly bool Test = !string.IsNullOrEmpty(Environment.GetEnvironmentVariable("SCREENCYCLE_HOME"));
        private static readonly string Id = "Local\\ScreenCycle-6f1c1c2e-instance" + (Test ? "-test" : "");
        private static string ShowEvent { get { return Id + "-show"; } }
        private static string ExitEvent { get { return Id + "-exit"; } }

        internal static string Script;
        internal static string AppDir;
        internal static string Root;
        internal static Form Splash;
        internal static bool IsExe;
        internal static string PackageFamily;
        internal static bool Packaged { get { return PackageFamily != null; } }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] private static extern int GetCurrentPackageFamilyName(ref uint length, StringBuilder name);

        private static string FindPackage()
        {
            try
            {
                uint len = 256;
                StringBuilder sb = new StringBuilder((int)len);
                return GetCurrentPackageFamilyName(ref len, sb) == 0 && sb.Length > 0 ? sb.ToString() : null;
            }
            catch { return null; }
        }

        public static string Version
        {
            get { Version v = typeof(Program).Assembly.GetName().Version; return v.Major + "." + v.Minor + "." + v.Build; }
        }

        internal static string AppRoot { get { return AppDir == null ? null : IsExe ? AppDir : Path.GetDirectoryName(AppDir); } }
        internal static string DataDir { get { return Root == null ? null : Path.Combine(Root, "data"); } }
        internal static string LogsDir { get { return Root == null ? null : Path.Combine(Root, "logs"); } }
        internal static string AssetsDir { get { return AppRoot == null ? null : Path.Combine(AppRoot, "assets"); } }
        internal static string LocalDir
        {
            get
            {
                if (Test || Packaged) return Path.Combine(DataDir, "local");
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "ScreenCycle");
            }
        }

        internal static string LauncherExe { get { return Path.Combine(Environment.SystemDirectory, "conhost.exe"); } }

        internal static string ArgsFor(string script)
        {
            return "--headless \"" + Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe") +
                   "\" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script + "\"";
        }

        internal static string LaunchCommand { get { return IsExe ? "\"" + Script + "\"" : "\"" + LauncherExe + "\" " + ArgsFor(Script); } }

        internal static void OpenPath(string path)
        {
            try { Process.Start(new ProcessStartInfo(path) { UseShellExecute = true }); }
            catch (Exception ex) { Log.Warn("Could not open " + path + ": " + ex.Message); }
        }

        internal static Image LoadNova()
        {
            try
            {
                string f = Path.Combine(AssetsDir, "nova.png");
                if (File.Exists(f)) return Image.FromStream(new MemoryStream(File.ReadAllBytes(f)));
            }
            catch { }
            return null;
        }

        public static int RunFromExe(string exe, string[] args)
        {
            IsExe = true;
            PackageFamily = FindPackage();
            string home = null;
            if (PackageFamily != null) home = Path.Combine(Path.Combine(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Packages"), PackageFamily), "LocalState");
            if (PackageFamily != null && Startup.LaunchedByTask()) { string[] b = new string[(args ?? new string[0]).Length + 1]; if (args != null) args.CopyTo(b, 0); b[b.Length - 1] = "--autostart"; args = b; }
            return Start(exe, args, null, home);
        }

        public static int RunFromScript(string scriptPath, string[] args, object splash)
        {
            return Start(scriptPath, args, splash, null);
        }

        private static int Start(string scriptPath, string[] args, object splash, string fixedRoot)
        {
            Script = Path.GetFullPath(scriptPath);
            AppDir = Path.GetDirectoryName(Script);
            Splash = splash as Form;
            string home = Environment.GetEnvironmentVariable("SCREENCYCLE_HOME");
            Root = fixedRoot ?? (string.IsNullOrEmpty(home) ? AppRoot : home);
            try { Native.SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { }
            try { return Run(new List<string>(args ?? new string[0])); }
            finally { CloseSplash(); }
        }

        private static int Run(List<string> a)
        {
            if (a.Contains("--exit")) { Signal(ExitEvent); return 0; }
            int render = a.IndexOf("--render-ui");
            if (render >= 0 && render + 1 < a.Count) { DevTools.RenderUi(a[render + 1]); return 0; }
            int assets = a.IndexOf("--write-assets");
            if (assets >= 0 && assets + 1 < a.Count) { Install.WriteAssets(a[assets + 1]); return 0; }
            int tiles = a.IndexOf("--store-images");
            if (tiles >= 0 && tiles + 1 < a.Count) { Install.WriteStoreImages(a[tiles + 1]); return 0; }
            if (a.Contains("--selftest")) return DevTools.InstallTest();

            bool autostart = a.Contains("--autostart");
            bool openWindow = a.Contains("--settings");
            bool noStart = a.Contains("--no-start");

            try { Application.EnableVisualStyles(); } catch { }
            try { Application.SetCompatibleTextRenderingDefault(false); } catch { }
            try { Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException); } catch { }
            Application.ThreadException += delegate(object s, ThreadExceptionEventArgs e) { Log.Error("Unhandled: " + e.Exception); };
            AppDomain.CurrentDomain.UnhandledException += delegate(object s, UnhandledExceptionEventArgs e) { Log.Error("Fatal: " + e.ExceptionObject); };

            if (a.Contains("--uninstall"))
            {
                CloseSplash();
                AppConfig c = AppConfig.Load();
                L.Lang = c.Language;
                Theme.Apply(c.Theme);
                if (!Dialogs.Confirm(null, L.T("uninstallTitle"), L.T("uninstallAsk"), L.T("uninstall"), true)) return 0;
                Signal(ExitEvent);
                WaitGone(10000);
                Install.Uninstall();
                Dialogs.Info(null, L.T("uninstallTitle"), L.T("uninstallDone"));
                return 0;
            }

            if (a.Contains("--wait")) WaitGone(10000);

            if (IsRunning())
            {
                CloseSplash();
                if (!autostart) Signal(ShowEvent);
                return 0;
            }

            AppConfig cfg = AppConfig.Load();
            L.Lang = cfg.Language;
            Theme.Apply(cfg.Theme);

            if (!autostart && !Packaged && Install.NeedsWelcome)
            {
                CloseSplash();
                string installed;
                DialogResult r = WelcomeForm.Ask(cfg, out installed);
                if (r != DialogResult.OK) return 0;
                if (installed != null)
                {
                    Install.Launch(installed);
                    return 0;
                }
                cfg = AppConfig.Load();
                openWindow = true;
            }

            bool created;
            using (Mutex mutex = new Mutex(true, Id, out created))
            {
                if (!created)
                {
                    CloseSplash();
                    if (!autostart) Signal(ShowEvent);
                    return 0;
                }
                Log.Info("ScreenCycle " + Version + " starting" + (autostart ? " (autostart)" : "") + ", settings " + AppConfig.FilePath);
                Taskbar.RepairAfterCrash();
                Install.RefreshIcon();
                using (EventWaitHandle show = new EventWaitHandle(false, EventResetMode.AutoReset, ShowEvent))
                using (EventWaitHandle exit = new EventWaitHandle(false, EventResetMode.AutoReset, ExitEvent))
                {
                    TrayApp app = new TrayApp(cfg, autostart, openWindow, noStart, false);
                    Thread watcher = new Thread(delegate()
                    {
                        try
                        {
                            WaitHandle[] handles = { show, exit };
                            while (true)
                            {
                                int i = WaitHandle.WaitAny(handles);
                                if (i == 0) app.InvokeOnUi(delegate { app.OpenWindow(); });
                                else { app.InvokeOnUi(app.ExitApp); return; }
                            }
                        }
                        catch { }
                    });
                    watcher.IsBackground = true;
                    watcher.Start();
                    CloseSplash();
                    Application.Run(app);
                }
                Log.Info("ScreenCycle stopped");
            }
            return 0;
        }

        internal static void CloseSplash()
        {
            Form s = Splash;
            Splash = null;
            if (s == null) return;
            try { s.Close(); s.Dispose(); } catch { }
        }

        internal static bool IsRunning()
        {
            try { using (Mutex.OpenExisting(Id)) return true; }
            catch { return false; }
        }

        private static void WaitGone(int ms)
        {
            Stopwatch sw = Stopwatch.StartNew();
            while (IsRunning() && sw.ElapsedMilliseconds < ms) Thread.Sleep(150);
        }

        internal static void Signal(string name)
        {
            try { Native.AllowSetForegroundWindow(-1); } catch { }
            try
            {
                using (EventWaitHandle ev = EventWaitHandle.OpenExisting(name)) ev.Set();
            }
            catch { }
        }
    }

    internal static class Startup
    {
        private const string RunKey = @"Software\Microsoft\Windows\CurrentVersion\Run";
        private static string Name { get { return Program.Test ? "ScreenCycle-Test" : "ScreenCycle"; } }

        public static void Set(bool on)
        {
            if (Program.Packaged) { StoreCall("Set", on); return; }
            try
            {
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(RunKey))
                {
                    if (on) k.SetValue(Name, Program.LaunchCommand + " --autostart");
                    else if (k.GetValue(Name) != null) k.DeleteValue(Name, false);
                }
                Log.Info(on ? "Start with Windows on" : "Start with Windows off");
            }
            catch (Exception ex) { Log.Error("Could not update start with Windows: " + ex.Message); }
        }

        public static bool IsSet()
        {
            if (Program.Packaged) { object r = StoreCall("IsSet", null); return r is bool && (bool)r; }
            try
            {
                using (RegistryKey k = Registry.CurrentUser.OpenSubKey(RunKey))
                {
                    string v = k == null ? null : k.GetValue(Name) as string;
                    return v != null && v.IndexOf(Program.Script, StringComparison.OrdinalIgnoreCase) >= 0;
                }
            }
            catch { return false; }
        }

        public static bool LaunchedByTask() { object r = StoreCall("AtStartup", null); return r is bool && (bool)r; }

        private static object StoreCall(string name, object arg)
        {
            try
            {
                Type t = typeof(Program).Assembly.GetType("ScreenCycle.StoreTask");
                if (t == null) return null;
                MethodInfo m = t.GetMethod(name);
                return m.Invoke(null, m.GetParameters().Length == 0 ? null : new[] { arg });
            }
            catch (Exception ex) { Log.Warn("Startup task: " + (ex.InnerException ?? ex).Message); return null; }
        }

        public static void Remove()
        {
            if (Program.Packaged) return;
            try
            {
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(RunKey))
                    if (k.GetValue(Name) != null) k.DeleteValue(Name, false);
            }
            catch { }
        }
    }
}
