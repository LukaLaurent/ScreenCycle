using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Windows.Forms;
using System.Xml.Serialization;

namespace ScreenCycle
{
    public enum ItemKind { Website, Application, Window }
    public enum WindowMode { Fullscreen, Maximized, AsIs }
    public enum BrowserKind { Auto, Edge, Chrome, Firefox, Brave, Default }
    public enum TransitionKind { Crossfade, FadeThroughBlack, None }

    public class RotationItem
    {
        public string Id = Guid.NewGuid().ToString("N");
        public string Name = "";
        public bool Enabled = true;
        public ItemKind Kind = ItemKind.Website;
        public int DurationSeconds = 30;
        public WindowMode Mode = WindowMode.Fullscreen;
        public bool RefreshOnShow = false;
        public int TitleBarCrop = 0;
        public string Url = "";
        public BrowserKind Browser = BrowserKind.Auto;
        public string BrowserProfile = "";
        public string Path = "";
        public string Arguments = "";
        public string TitleContains = "";
        public string ProcessName = "";

        public RotationItem Clone()
        {
            return (RotationItem)MemberwiseClone();
        }

        [XmlIgnore]
        public string DisplayName
        {
            get
            {
                if (!string.IsNullOrWhiteSpace(Name)) return Name.Trim();
                switch (Kind)
                {
                    case ItemKind.Website: return string.IsNullOrWhiteSpace(Url) ? L.T("kindWebsite") : Url;
                    case ItemKind.Application: return string.IsNullOrWhiteSpace(Path) ? L.T("kindApp") : System.IO.Path.GetFileNameWithoutExtension(Path);
                    default:
                        if (!string.IsNullOrWhiteSpace(TitleContains)) return TitleContains;
                        if (!string.IsNullOrWhiteSpace(ProcessName)) return ProcessName;
                        return L.T("kindWindow");
                }
            }
        }

        [XmlIgnore]
        public string TargetDescription
        {
            get
            {
                switch (Kind)
                {
                    case ItemKind.Website: return Url;
                    case ItemKind.Application: return string.IsNullOrEmpty(Arguments) ? Path : Path + " " + Arguments;
                    default:
                        List<string> p = new List<string>();
                        if (!string.IsNullOrWhiteSpace(TitleContains)) p.Add(L.F("targetTitle", TitleContains));
                        if (!string.IsNullOrWhiteSpace(ProcessName)) p.Add(L.F("targetProcess", ProcessName));
                        return string.Join(", ", p.ToArray());
                }
            }
        }
    }

    public class HotkeySpec
    {
        public Keys Key = Keys.None;
        public bool Ctrl, Alt, Shift, Win;

        public HotkeySpec() { }
        public HotkeySpec(Keys key, bool ctrl, bool alt, bool shift)
        {
            Key = key; Ctrl = ctrl; Alt = alt; Shift = shift;
        }

        [XmlIgnore]
        public bool IsEmpty { get { return Key == Keys.None; } }

        public HotkeySpec Clone() { return (HotkeySpec)MemberwiseClone(); }

        public string Serialize()
        {
            if (IsEmpty) return "";
            StringBuilder sb = new StringBuilder();
            if (Ctrl) sb.Append("Ctrl+");
            if (Alt) sb.Append("Alt+");
            if (Shift) sb.Append("Shift+");
            if (Win) sb.Append("Win+");
            sb.Append(Key.ToString());
            return sb.ToString();
        }

        public static HotkeySpec Parse(string text)
        {
            HotkeySpec h = new HotkeySpec();
            if (string.IsNullOrWhiteSpace(text)) return h;
            foreach (string part in text.Split('+'))
            {
                string s = part.Trim();
                if (s.Equals("Ctrl", StringComparison.OrdinalIgnoreCase)) h.Ctrl = true;
                else if (s.Equals("Alt", StringComparison.OrdinalIgnoreCase)) h.Alt = true;
                else if (s.Equals("Shift", StringComparison.OrdinalIgnoreCase)) h.Shift = true;
                else if (s.Equals("Win", StringComparison.OrdinalIgnoreCase)) h.Win = true;
                else
                {
                    try { h.Key = (Keys)Enum.Parse(typeof(Keys), s, true); }
                    catch { h.Key = Keys.None; }
                }
            }
            return h;
        }

        public string Display()
        {
            if (IsEmpty) return L.T("none");
            StringBuilder sb = new StringBuilder();
            if (Ctrl) sb.Append("Ctrl + ");
            if (Alt) sb.Append("Alt + ");
            if (Shift) sb.Append(L.T("keyShift")).Append(" + ");
            if (Win) sb.Append("Win + ");
            sb.Append(KeyName(Key));
            return sb.ToString();
        }

        public override string ToString() { return Serialize(); }

        public static string KeyName(Keys k)
        {
            switch (k)
            {
                case Keys.Next: return L.T("keyPageDown");
                case Keys.Prior: return L.T("keyPageUp");
                case Keys.Oemcomma: return ",";
                case Keys.OemPeriod: return ".";
                case Keys.OemMinus: return "-";
                case Keys.Oemplus: return "+";
                case Keys.Space: return L.T("keySpace");
                case Keys.Return: return L.T("keyEnter");
                case Keys.Escape: return "Esc";
                case Keys.Pause: return "Pause";
                case Keys.Left: return L.T("keyLeft");
                case Keys.Right: return L.T("keyRight");
                case Keys.Up: return L.T("keyUp");
                case Keys.Down: return L.T("keyDown");
            }
            if (k >= Keys.D0 && k <= Keys.D9) return ((char)('0' + (k - Keys.D0))).ToString();
            return k.ToString();
        }
    }

    public class HotkeySet
    {
        public HotkeySpec PauseResume = new HotkeySpec(Keys.P, true, true, false);
        public HotkeySpec Next = new HotkeySpec(Keys.Right, true, true, false);
        public HotkeySpec Previous = new HotkeySpec(Keys.Left, true, true, false);
        public HotkeySpec StartStop = new HotkeySpec();
        public HotkeySpec Settings = new HotkeySpec(Keys.S, true, true, false);
        public HotkeySpec Exit = new HotkeySpec(Keys.Q, true, true, false);

        public HotkeySet Clone()
        {
            HotkeySet c = new HotkeySet();
            c.PauseResume = PauseResume.Clone();
            c.Next = Next.Clone();
            c.Previous = Previous.Clone();
            c.StartStop = StartStop.Clone();
            c.Settings = Settings.Clone();
            c.Exit = Exit.Clone();
            return c;
        }

        public HotkeySpec[] All { get { return new[] { PauseResume, Next, Previous, StartStop, Settings, Exit }; } }
    }

    [XmlRoot("ScreenCycle")]
    public class AppConfig
    {
        public int Version = 2;
        public List<RotationItem> Items = new List<RotationItem>();

        public string MonitorDevice = "";
        public TransitionKind Transition = TransitionKind.Crossfade;
        public int TransitionMs = 600;
        public int DefaultDurationSeconds = 30;

        public bool StartRotationOnLaunch = false;
        public bool StartWithWindows = false;
        public int StartupDelaySeconds = 10;

        public bool KeepScreenAwake = true;
        public bool PauseOnUserActivity = false;
        public int ResumeAfterIdleSeconds = 60;
        public bool ShowProgressBar = false;
        public bool ParkMouseCursor = false;
        public bool AutoHideTaskbar = false;
        public bool CloseLaunchedAppsOnExit = false;
        public bool ShowNotifications = false;
        public bool RelaunchClosedItems = true;

        public string Language = "en";
        public string Theme = "system";

        public HotkeySet Hotkeys = new HotkeySet();

        public AppConfig Clone()
        {
            AppConfig c = (AppConfig)MemberwiseClone();
            c.Items = new List<RotationItem>();
            foreach (RotationItem i in Items) c.Items.Add(i.Clone());
            c.Hotkeys = Hotkeys.Clone();
            return c;
        }

        public static string FilePath { get { return Path.Combine(Program.DataDir, "settings.json"); } }

        public static AppConfig Load()
        {
            string path = FilePath;
            if (File.Exists(path))
            {
                try { return LoadFrom(path); }
                catch (Exception ex)
                {
                    Log.Error("Could not read settings " + path + ": " + ex.Message);
                    try
                    {
                        string bak = path + ".broken-" + DateTime.Now.ToString("yyyyMMdd-HHmmss");
                        File.Copy(path, bak, true);
                        Log.Info("Broken settings backed up to " + bak);
                    }
                    catch { }
                }
            }
            else
            {
                foreach (string old in LegacyPaths())
                {
                    if (!File.Exists(old)) continue;
                    try
                    {
                        AppConfig c = LoadFrom(old);
                        Log.Info("Settings moved from " + old);
                        c.Save();
                        return c;
                    }
                    catch (Exception ex) { Log.Warn("Old settings " + old + ": " + ex.Message); }
                }
            }
            AppConfig d = new AppConfig();
            if (System.Globalization.CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "fr") d.Language = "fr";
            d.Normalize();
            return d;
        }

        private static IEnumerable<string> LegacyPaths()
        {
            yield return Path.Combine(Program.AppDir, "ScreenCycle.config.xml");
            if (!Program.Test) yield return Path.Combine(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "ScreenCycle"), "config.xml");
        }

        public void Save()
        {
            SaveTo(FilePath);
        }

        public void SaveTo(string path)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            string tmp = path + ".tmp";
            File.WriteAllText(tmp, Json.Write(ToJson(), true), new UTF8Encoding(false));
            if (File.Exists(path))
            {
                try { File.Replace(tmp, path, null); return; }
                catch { File.Delete(path); }
            }
            File.Move(tmp, path);
        }

        public static AppConfig LoadFrom(string path)
        {
            string text = File.ReadAllText(path, Encoding.UTF8).TrimStart('﻿', ' ', '\r', '\n', '\t');
            AppConfig c;
            if (text.StartsWith("<"))
            {
                XmlSerializer xs = new XmlSerializer(typeof(AppConfig));
                using (StringReader r = new StringReader(text)) c = (AppConfig)xs.Deserialize(r);
            }
            else c = FromJson(Json.Parse(text));
            c.Normalize();
            return c;
        }

        private JObj ToJson()
        {
            JObj hk = new JObj()
                .Put("pauseResume", Hotkeys.PauseResume.Serialize())
                .Put("next", Hotkeys.Next.Serialize())
                .Put("previous", Hotkeys.Previous.Serialize())
                .Put("startStop", Hotkeys.StartStop.Serialize())
                .Put("open", Hotkeys.Settings.Serialize())
                .Put("quit", Hotkeys.Exit.Serialize());
            List<object> screens = new List<object>();
            foreach (RotationItem i in Items)
            {
                screens.Add(new JObj()
                    .Put("id", i.Id).Put("name", i.Name).Put("enabled", i.Enabled).Put("kind", i.Kind.ToString())
                    .Put("seconds", i.DurationSeconds).Put("display", i.Mode.ToString()).Put("refresh", i.RefreshOnShow)
                    .Put("titleBar", i.TitleBarCrop).Put("url", i.Url).Put("browser", i.Browser.ToString())
                    .Put("profile", i.BrowserProfile).Put("path", i.Path).Put("arguments", i.Arguments)
                    .Put("windowTitle", i.TitleContains).Put("process", i.ProcessName));
            }
            return new JObj()
                .Put("version", Version)
                .Put("language", Language)
                .Put("theme", Theme)
                .Put("monitor", MonitorDevice)
                .Put("transition", Transition.ToString())
                .Put("transitionMs", TransitionMs)
                .Put("defaultSeconds", DefaultDurationSeconds)
                .Put("startOnLaunch", StartRotationOnLaunch)
                .Put("startWithWindows", StartWithWindows)
                .Put("startupDelay", StartupDelaySeconds)
                .Put("keepAwake", KeepScreenAwake)
                .Put("pauseWhenUsed", PauseOnUserActivity)
                .Put("resumeAfter", ResumeAfterIdleSeconds)
                .Put("progressLine", ShowProgressBar)
                .Put("movePointer", ParkMouseCursor)
                .Put("hideTaskbar", AutoHideTaskbar)
                .Put("closeOnQuit", CloseLaunchedAppsOnExit)
                .Put("messages", ShowNotifications)
                .Put("reopen", RelaunchClosedItems)
                .Put("hotkeys", hk)
                .Put("screens", screens);
        }

        private static T Enum<T>(string s, T fallback)
        {
            if (string.IsNullOrEmpty(s)) return fallback;
            try { return (T)System.Enum.Parse(typeof(T), s, true); }
            catch { return fallback; }
        }

        private static AppConfig FromJson(JObj o)
        {
            AppConfig c = new AppConfig();
            if (o == null) return c;
            c.Language = o.Str("language") == "fr" ? "fr" : "en";
            string theme = o.Str("theme");
            c.Theme = theme == "light" || theme == "dark" ? theme : "system";
            c.MonitorDevice = o.Str("monitor") ?? "";
            c.Transition = Enum(o.Str("transition"), c.Transition);
            c.TransitionMs = o.Int("transitionMs", c.TransitionMs);
            c.DefaultDurationSeconds = o.Int("defaultSeconds", c.DefaultDurationSeconds);
            c.StartRotationOnLaunch = o.Bool("startOnLaunch", c.StartRotationOnLaunch);
            c.StartWithWindows = o.Bool("startWithWindows", c.StartWithWindows);
            c.StartupDelaySeconds = o.Int("startupDelay", c.StartupDelaySeconds);
            c.KeepScreenAwake = o.Bool("keepAwake", c.KeepScreenAwake);
            c.PauseOnUserActivity = o.Bool("pauseWhenUsed", c.PauseOnUserActivity);
            c.ResumeAfterIdleSeconds = o.Int("resumeAfter", c.ResumeAfterIdleSeconds);
            c.ShowProgressBar = o.Bool("progressLine", c.ShowProgressBar);
            c.ParkMouseCursor = o.Bool("movePointer", c.ParkMouseCursor);
            c.AutoHideTaskbar = o.Bool("hideTaskbar", c.AutoHideTaskbar);
            c.CloseLaunchedAppsOnExit = o.Bool("closeOnQuit", c.CloseLaunchedAppsOnExit);
            c.ShowNotifications = o.Bool("messages", c.ShowNotifications);
            c.RelaunchClosedItems = o.Bool("reopen", c.RelaunchClosedItems);
            object hv;
            JObj hk = o.TryGetValue("hotkeys", out hv) ? hv as JObj : null;
            if (hk != null)
            {
                if (hk.ContainsKey("pauseResume")) c.Hotkeys.PauseResume = HotkeySpec.Parse(hk.Str("pauseResume"));
                if (hk.ContainsKey("next")) c.Hotkeys.Next = HotkeySpec.Parse(hk.Str("next"));
                if (hk.ContainsKey("previous")) c.Hotkeys.Previous = HotkeySpec.Parse(hk.Str("previous"));
                if (hk.ContainsKey("startStop")) c.Hotkeys.StartStop = HotkeySpec.Parse(hk.Str("startStop"));
                if (hk.ContainsKey("open")) c.Hotkeys.Settings = HotkeySpec.Parse(hk.Str("open"));
                if (hk.ContainsKey("quit")) c.Hotkeys.Exit = HotkeySpec.Parse(hk.Str("quit"));
            }
            object sv;
            IList screens = o.TryGetValue("screens", out sv) ? sv as IList : null;
            if (screens != null)
            {
                foreach (object x in screens)
                {
                    JObj s = x as JObj;
                    if (s == null) continue;
                    RotationItem i = new RotationItem();
                    i.Id = s.Str("id") ?? i.Id;
                    i.Name = s.Str("name") ?? "";
                    i.Enabled = s.Bool("enabled", true);
                    i.Kind = Enum(s.Str("kind"), ItemKind.Website);
                    i.DurationSeconds = s.Int("seconds", 30);
                    i.Mode = Enum(s.Str("display"), WindowMode.Fullscreen);
                    i.RefreshOnShow = s.Bool("refresh", false);
                    i.TitleBarCrop = s.Int("titleBar", 0);
                    i.Url = s.Str("url") ?? "";
                    i.Browser = Enum(s.Str("browser"), BrowserKind.Auto);
                    i.BrowserProfile = s.Str("profile") ?? "";
                    i.Path = s.Str("path") ?? "";
                    i.Arguments = s.Str("arguments") ?? "";
                    i.TitleContains = s.Str("windowTitle") ?? "";
                    i.ProcessName = s.Str("process") ?? "";
                    c.Items.Add(i);
                }
            }
            return c;
        }

        public void Normalize()
        {
            if (Items == null) Items = new List<RotationItem>();
            if (Hotkeys == null) Hotkeys = new HotkeySet();
            HotkeySet def = new HotkeySet();
            if (Hotkeys.PauseResume == null) Hotkeys.PauseResume = def.PauseResume;
            if (Hotkeys.Next == null) Hotkeys.Next = def.Next;
            if (Hotkeys.Previous == null) Hotkeys.Previous = def.Previous;
            if (Hotkeys.StartStop == null) Hotkeys.StartStop = def.StartStop;
            if (Hotkeys.Settings == null) Hotkeys.Settings = def.Settings;
            if (Hotkeys.Exit == null) Hotkeys.Exit = def.Exit;
            HashSet<string> ids = new HashSet<string>();
            foreach (RotationItem i in Items)
            {
                if (string.IsNullOrEmpty(i.Id) || ids.Contains(i.Id)) i.Id = Guid.NewGuid().ToString("N");
                ids.Add(i.Id);
                if (i.DurationSeconds < 1) i.DurationSeconds = 1;
                if (i.Name == null) i.Name = "";
                if (i.Url == null) i.Url = "";
                if (i.Path == null) i.Path = "";
                if (i.Arguments == null) i.Arguments = "";
                if (i.TitleContains == null) i.TitleContains = "";
                if (i.ProcessName == null) i.ProcessName = "";
                if (i.BrowserProfile == null) i.BrowserProfile = "";
            }
            if (TransitionMs < 0) TransitionMs = 0;
            if (TransitionMs > 5000) TransitionMs = 5000;
            if (ResumeAfterIdleSeconds < 1) ResumeAfterIdleSeconds = 1;
            if (StartupDelaySeconds < 0) StartupDelaySeconds = 0;
            if (DefaultDurationSeconds < 1) DefaultDurationSeconds = 1;
            if (MonitorDevice == null) MonitorDevice = "";
            if (Language != "fr") Language = "en";
            if (Theme != "light" && Theme != "dark") Theme = "system";
            Version = 2;
        }
    }

    internal static class Log
    {
        private static readonly object Gate = new object();
        private static string cleanedFor;

        public static void Info(string msg) { Write("INFO ", msg); }
        public static void Warn(string msg) { Write("WARN ", msg); }
        public static void Error(string msg) { Write("ERROR", msg); }

        private static void Write(string level, string msg)
        {
            try
            {
                lock (Gate)
                {
                    string dir = Program.LogsDir;
                    if (dir == null) return;
                    Directory.CreateDirectory(dir);
                    string day = DateTime.Now.ToString("yyyy-MM-dd");
                    if (cleanedFor != day)
                    {
                        cleanedFor = day;
                        foreach (string f in Directory.GetFiles(dir, "ScreenCycle-*.log"))
                            if (File.GetLastWriteTime(f) < DateTime.Now.AddDays(-14)) File.Delete(f);
                    }
                    File.AppendAllText(Path.Combine(dir, "ScreenCycle-" + day + ".log"),
                        DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff") + " " + level + " " + msg + Environment.NewLine, Encoding.UTF8);
                }
            }
            catch { }
        }
    }
}
