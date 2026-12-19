$ErrorActionPreference = 'Stop'
$scriptPath = $MyInvocation.MyCommand.Path
$splash = $null
$argList = @($args)
$quiet = @('--selftest', '--render-ui', '--exit', '--write-assets', '--uninstall', '--autostart') | Where-Object { $argList -contains $_ }

function Show-Splash {
    $existing = $null
    if ([System.Threading.Mutex]::TryOpenExisting('Local\ScreenCycle-6f1c1c2e-instance', [ref]$existing)) { $existing.Dispose(); return $null }
    $ab = [AppDomain]::CurrentDomain.DefineDynamicAssembly((New-Object Reflection.AssemblyName 'ScreenCycleSplash'), 'Run')
    $tb = $ab.DefineDynamicModule('ScreenCycleSplash').DefineType('ScreenCycleSplash.Native', 'Public,Class')
    [void]$tb.DefinePInvokeMethod('SetProcessDpiAwarenessContext', 'user32.dll', 'Public,Static,PinvokeImpl', 'Standard', [bool], [Type[]]@([IntPtr]), 'Winapi', 'Auto')
    [void]$tb.DefinePInvokeMethod('DwmSetWindowAttribute', 'dwmapi.dll', 'Public,Static,PinvokeImpl', 'Standard', [int], [Type[]]@([IntPtr], [int], [int].MakeByRefType(), [int]), 'Winapi', 'Auto')
    $native = $tb.CreateType()
    try { [void]$native::SetProcessDpiAwarenessContext([IntPtr](-4)) } catch { }
    $root = Split-Path -Parent (Split-Path -Parent $scriptPath)
    $assets = Join-Path $root 'assets'
    $g = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
    $sc = $g.DpiX / 96.0
    $g.Dispose()
    $fonts = New-Object System.Drawing.Text.PrivateFontCollection
    foreach ($f in 'Poppins-SemiBold.ttf', 'Inter-Regular.ttf') {
        $p = Join-Path $assets ('fonts\' + $f)
        if (Test-Path $p) { $fonts.AddFontFile($p) }
    }
    $head = 'Segoe UI Semibold'; $body = 'Segoe UI'
    foreach ($fam in $fonts.Families) {
        if ($fam.Name -like '*Poppins*') { $head = $fam }
        if ($fam.Name -like '*Inter*') { $body = $fam }
    }
    $charcoal = [System.Drawing.Color]::FromArgb(32, 37, 43)
    $form = New-Object System.Windows.Forms.Form
    $form.FormBorderStyle = 'None'
    $form.StartPosition = 'CenterScreen'
    $form.ShowInTaskbar = $true
    $form.Text = 'ScreenCycle'
    $form.BackColor = $charcoal
    $form.ClientSize = New-Object System.Drawing.Size ([int](360 * $sc)), ([int](250 * $sc))
    $ico = Join-Path $assets 'icon.ico'
    if (Test-Path $ico) { $form.Icon = New-Object System.Drawing.Icon $ico }
    $logoPath = Join-Path $assets 'logo.png'
    if (Test-Path $logoPath) {
        $logo = New-Object System.Windows.Forms.PictureBox
        $logo.SizeMode = 'Zoom'
        $logo.Image = [System.Drawing.Image]::FromFile($logoPath)
        $logo.Size = New-Object System.Drawing.Size ([int](72 * $sc)), ([int](72 * $sc))
        $logo.Location = New-Object System.Drawing.Point ([int](($form.ClientSize.Width - $logo.Width) / 2)), ([int](40 * $sc))
        $form.Controls.Add($logo)
    }
    $title = New-Object System.Windows.Forms.Label
    $title.UseCompatibleTextRendering = $true
    $title.Text = 'ScreenCycle'
    $title.ForeColor = [System.Drawing.Color]::FromArgb(245, 243, 239)
    $title.Font = New-Object System.Drawing.Font($head, [single](20 * $sc), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $title.TextAlign = 'MiddleCenter'
    $title.SetBounds(0, [int](122 * $sc), $form.ClientSize.Width, [int](34 * $sc))
    $form.Controls.Add($title)
    $sub = New-Object System.Windows.Forms.Label
    $sub.UseCompatibleTextRendering = $true
    $sub.Text = if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'fr') { 'Chargement...' } else { 'Loading...' }
    $sub.ForeColor = [System.Drawing.Color]::FromArgb(163, 170, 177)
    $sub.Font = New-Object System.Drawing.Font($body, [single](13 * $sc), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $sub.TextAlign = 'MiddleCenter'
    $sub.SetBounds(0, [int](158 * $sc), $form.ClientSize.Width, [int](22 * $sc))
    $form.Controls.Add($sub)
    $novaPath = Join-Path $assets 'nova.png'
    $powered = New-Object System.Windows.Forms.Label
    $powered.UseCompatibleTextRendering = $true
    $powered.Text = 'Powered by Nova'
    $powered.ForeColor = [System.Drawing.Color]::FromArgb(111, 118, 126)
    $powered.Font = New-Object System.Drawing.Font($body, [single](11.5 * $sc), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
    $powered.AutoSize = $true
    $form.Controls.Add($powered)
    $pw = $powered.PreferredWidth
    $nw = [int](18 * $sc)
    $x = [int](($form.ClientSize.Width - $pw - $nw - 6 * $sc) / 2)
    $y = [int](212 * $sc)
    if (Test-Path $novaPath) {
        $nova = New-Object System.Windows.Forms.PictureBox
        $nova.SizeMode = 'Zoom'
        $nova.Image = [System.Drawing.Image]::FromFile($novaPath)
        $nova.SetBounds($x, $y, $nw, $nw)
        $form.Controls.Add($nova)
        $x += $nw + [int](6 * $sc)
    }
    $powered.Location = New-Object System.Drawing.Point $x, ([int]($y + ($nw - $powered.PreferredHeight) / 2))
    $form.Show()
    try {
        $round = 2
        [void]$native::DwmSetWindowAttribute($form.Handle, 33, [ref]$round, 4)
        $dark = 1
        [void]$native::DwmSetWindowAttribute($form.Handle, 20, [ref]$dark, 4)
    } catch { }
    $form.Refresh()
    [System.Windows.Forms.Application]::DoEvents()
    return $form
}

$sources = @(
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Text;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal class BrowserLaunch
    {
        public string Exe;
        public string Args;
        public string ProcessName;
        public bool SelfFullscreen;
        public bool UserProfile;
    }

    internal class BrowserProfileInfo
    {
        public string Id;
        public string Label;
    }

    internal static class Browsers
    {
        private static readonly Dictionary<BrowserKind, string> Cache = new Dictionary<BrowserKind, string>();

        public static string Find(BrowserKind kind)
        {
            lock (Cache)
            {
                string cached;
                if (Cache.TryGetValue(kind, out cached)) return cached;
                string found = FindUncached(kind);
                Cache[kind] = found;
                return found;
            }
        }

        public static void ClearCache() { lock (Cache) Cache.Clear(); }

        private static string FindUncached(BrowserKind kind)
        {
            string exe;
            List<string> candidates = new List<string>();
            string pf = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles);
            string pf86 = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86);
            string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            switch (kind)
            {
                case BrowserKind.Edge:
                    exe = "msedge.exe";
                    candidates.Add(Path.Combine(pf86, @"Microsoft\Edge\Application\msedge.exe"));
                    candidates.Add(Path.Combine(pf, @"Microsoft\Edge\Application\msedge.exe"));
                    break;
                case BrowserKind.Chrome:
                    exe = "chrome.exe";
                    candidates.Add(Path.Combine(pf, @"Google\Chrome\Application\chrome.exe"));
                    candidates.Add(Path.Combine(pf86, @"Google\Chrome\Application\chrome.exe"));
                    candidates.Add(Path.Combine(local, @"Google\Chrome\Application\chrome.exe"));
                    break;
                case BrowserKind.Firefox:
                    exe = "firefox.exe";
                    candidates.Add(Path.Combine(pf, @"Mozilla Firefox\firefox.exe"));
                    candidates.Add(Path.Combine(pf86, @"Mozilla Firefox\firefox.exe"));
                    break;
                case BrowserKind.Brave:
                    exe = "brave.exe";
                    candidates.Add(Path.Combine(pf, @"BraveSoftware\Brave-Browser\Application\brave.exe"));
                    candidates.Add(Path.Combine(local, @"BraveSoftware\Brave-Browser\Application\brave.exe"));
                    break;
                case BrowserKind.Auto:
                    foreach (BrowserKind k in new BrowserKind[] { BrowserKind.Edge, BrowserKind.Chrome, BrowserKind.Firefox, BrowserKind.Brave })
                    {
                        string p = Find(k);
                        if (p != null) return p;
                    }
                    return null;
                default:
                    return null;
            }
            string fromReg = AppPath(exe);
            if (fromReg != null) candidates.Insert(0, fromReg);
            foreach (string c in candidates)
            {
                try { if (File.Exists(c)) return c; } catch { }
            }
            return null;
        }

        private static string AppPath(string exe)
        {
            foreach (RegistryKey root in new RegistryKey[] { Registry.CurrentUser, Registry.LocalMachine })
            {
                try
                {
                    using (RegistryKey k = root.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\" + exe))
                    {
                        if (k == null) continue;
                        string v = k.GetValue(null) as string;
                        if (!string.IsNullOrEmpty(v))
                        {
                            v = v.Trim('"');
                            if (File.Exists(v)) return v;
                        }
                    }
                }
                catch { }
            }
            return null;
        }

        public static BrowserKind KindOfExe(string exePath)
        {
            string n = Path.GetFileName(exePath ?? "").ToLowerInvariant();
            if (n == "msedge.exe") return BrowserKind.Edge;
            if (n == "chrome.exe") return BrowserKind.Chrome;
            if (n == "firefox.exe") return BrowserKind.Firefox;
            if (n == "brave.exe") return BrowserKind.Brave;
            return BrowserKind.Default;
        }

        public static string Describe(BrowserKind kind)
        {
            switch (kind)
            {
                case BrowserKind.Auto:
                    string p = Find(BrowserKind.Auto);
                    return p == null ? L.T("brNone") : L.F("brAuto", Pretty(KindOfExe(p)));
                case BrowserKind.Default: return L.T("brDefault");
                default:
                    return Pretty(kind) + (Find(kind) == null ? " " + L.T("brMissing") : "");
            }
        }

        public static string Pretty(BrowserKind k)
        {
            switch (k)
            {
                case BrowserKind.Edge: return "Microsoft Edge";
                case BrowserKind.Chrome: return "Google Chrome";
                case BrowserKind.Firefox: return "Mozilla Firefox";
                case BrowserKind.Brave: return "Brave";
                default: return k.ToString();
            }
        }

        public static string ProfileDir(RotationItem item)
        {
            return Path.Combine(Program.LocalDir, "profiles", item.Id);
        }

        private static string Q(string s)
        {
            return "\"" + s.Replace("\"", "\\\"") + "\"";
        }

        public static string NormalizeUrl(string url)
        {
            url = (url ?? "").Trim();
            if (url.Length == 0) return url;
            if (url.IndexOf("://", StringComparison.Ordinal) < 0 && !url.StartsWith("about:", StringComparison.OrdinalIgnoreCase)
                && !url.StartsWith("file:", StringComparison.OrdinalIgnoreCase))
            {
                if (File.Exists(url)) return new Uri(url).AbsoluteUri;
                url = "https://" + url;
            }
            return url;
        }

        public static BrowserLaunch Build(RotationItem item, Rectangle bounds)
        {
            if (item.Browser == BrowserKind.Default) return null;
            string exe = Find(item.Browser);
            if (exe == null && item.Browser != BrowserKind.Auto) exe = Find(BrowserKind.Auto);
            if (exe == null) return null;

            BrowserKind kind = KindOfExe(exe);
            string url = NormalizeUrl(item.Url);
            if (!string.IsNullOrEmpty(item.BrowserProfile) && ProfileExists(kind, item.BrowserProfile))
                return BuildForUserProfile(item, exe, kind, url, bounds);
            string profile = ProfileDir(item);
            Directory.CreateDirectory(profile);
            bool full = item.Mode == WindowMode.Fullscreen;

            BrowserLaunch bl = new BrowserLaunch();
            bl.Exe = exe;
            bl.ProcessName = Path.GetFileNameWithoutExtension(exe);
            bl.SelfFullscreen = full;
            StringBuilder a = new StringBuilder();

            if (kind == BrowserKind.Firefox)
            {
                WriteFirefoxPrefs(profile);
                a.Append("-no-remote -profile ").Append(Q(profile)).Append(' ');
                if (full) a.Append("--kiosk ");
                a.Append("-new-window ").Append(Q(url));
            }
            else
            {
                a.Append("--user-data-dir=").Append(Q(profile)).Append(' ');
                a.Append("--no-first-run --no-default-browser-check --disable-session-crashed-bubble --hide-crash-restore-bubble ");
                a.Append("--disable-features=Translate,msEdgeSidebarV2,msUndersideButton,TranslateUI --disable-infobars ");
                a.Append("--autoplay-policy=no-user-gesture-required ");
                a.Append("--window-position=").Append(bounds.X).Append(',').Append(bounds.Y).Append(' ');
                if (kind == BrowserKind.Edge) a.Append("--edge-skip-compat-layer-relaunch --no-service-autorun ");
                if (full)
                {
                    a.Append("--kiosk ");
                    if (kind == BrowserKind.Edge) a.Append("--edge-kiosk-type=fullscreen ");
                    a.Append(Q(url));
                }
                else
                {
                    a.Append("--window-size=").Append(Math.Max(800, bounds.Width * 3 / 4)).Append(',').Append(Math.Max(600, bounds.Height * 3 / 4)).Append(' ');
                    a.Append("--app=").Append(Q(url));
                }
            }
            bl.Args = a.ToString();
            return bl;
        }

        private static BrowserLaunch BuildForUserProfile(RotationItem item, string exe, BrowserKind kind, string url, Rectangle bounds)
        {
            BrowserLaunch bl = new BrowserLaunch();
            bl.Exe = exe;
            bl.ProcessName = Path.GetFileNameWithoutExtension(exe);
            bl.UserProfile = true;
            bl.SelfFullscreen = false;
            StringBuilder a = new StringBuilder();
            if (kind == BrowserKind.Firefox)
            {
                a.Append("-profile ").Append(Q(item.BrowserProfile)).Append(" -new-window ").Append(Q(url));
            }
            else
            {
                a.Append("--profile-directory=").Append(Q(item.BrowserProfile)).Append(' ');
                a.Append("--no-first-run --no-default-browser-check ");
                a.Append("--window-position=").Append(bounds.X + 40).Append(',').Append(bounds.Y + 40).Append(' ');
                a.Append("--window-size=").Append(Math.Max(800, bounds.Width * 3 / 4)).Append(',').Append(Math.Max(600, bounds.Height * 3 / 4)).Append(' ');
                a.Append("--new-window --app=").Append(Q(url));
            }
            bl.Args = a.ToString();
            return bl;
        }

        private static string ChromiumUserData(BrowserKind kind)
        {
            string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            switch (kind)
            {
                case BrowserKind.Chrome: return Path.Combine(local, @"Google\Chrome\User Data");
                case BrowserKind.Edge: return Path.Combine(local, @"Microsoft\Edge\User Data");
                case BrowserKind.Brave: return Path.Combine(local, @"BraveSoftware\Brave-Browser\User Data");
                default: return null;
            }
        }

        public static BrowserKind Resolve(BrowserKind kind)
        {
            if (kind == BrowserKind.Default) return BrowserKind.Default;
            string exe = Find(kind);
            if (exe == null && kind != BrowserKind.Auto) exe = Find(BrowserKind.Auto);
            return exe == null ? BrowserKind.Default : KindOfExe(exe);
        }

        private static bool ProfileExists(BrowserKind kind, string id)
        {
            try
            {
                if (kind == BrowserKind.Firefox) return Directory.Exists(id);
                string ud = ChromiumUserData(kind);
                return ud != null && Directory.Exists(Path.Combine(ud, id));
            }
            catch { return false; }
        }

        public static List<BrowserProfileInfo> ListProfiles(BrowserKind kind)
        {
            List<BrowserProfileInfo> list = new List<BrowserProfileInfo>();
            try
            {
                if (kind == BrowserKind.Firefox) ListFirefoxProfiles(list);
                else ListChromiumProfiles(kind, list);
            }
            catch (Exception ex) { Log.Warn("Could not list " + kind + " profiles: " + ex.Message); }
            return list;
        }

        private static void ListChromiumProfiles(BrowserKind kind, List<BrowserProfileInfo> list)
        {
            string ud = ChromiumUserData(kind);
            if (ud == null || !Directory.Exists(ud)) return;
            string state = Path.Combine(ud, "Local State");
            if (File.Exists(state))
            {
                string json;
                using (FileStream fs = new FileStream(state, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                using (StreamReader r = new StreamReader(fs)) json = r.ReadToEnd();
                System.Web.Script.Serialization.JavaScriptSerializer js = new System.Web.Script.Serialization.JavaScriptSerializer();
                js.MaxJsonLength = int.MaxValue;
                Dictionary<string, object> root = js.DeserializeObject(json) as Dictionary<string, object>;
                Dictionary<string, object> profile = Get(root, "profile");
                Dictionary<string, object> cache = Get(profile, "info_cache");
                if (cache != null)
                {
                    foreach (KeyValuePair<string, object> kv in cache)
                    {
                        if (!Directory.Exists(Path.Combine(ud, kv.Key))) continue;
                        Dictionary<string, object> p = kv.Value as Dictionary<string, object>;
                        string name = Str(p, "name"), user = Str(p, "user_name");
                        if (name.Length == 0) name = kv.Key;
                        list.Add(new BrowserProfileInfo { Id = kv.Key, Label = user.Length > 0 && user != name ? name + "  (" + user + ")" : name });
                    }
                }
            }
            if (list.Count == 0 && Directory.Exists(Path.Combine(ud, "Default")))
                list.Add(new BrowserProfileInfo { Id = "Default", Label = "Default" });
            list.Sort(delegate(BrowserProfileInfo x, BrowserProfileInfo y)
            {
                if (x.Id == "Default") return -1;
                if (y.Id == "Default") return 1;
                return string.Compare(x.Label, y.Label, StringComparison.CurrentCultureIgnoreCase);
            });
        }

        private static Dictionary<string, object> Get(Dictionary<string, object> d, string key)
        {
            object o;
            return d != null && d.TryGetValue(key, out o) ? o as Dictionary<string, object> : null;
        }

        private static string Str(Dictionary<string, object> d, string key)
        {
            object o;
            return d != null && d.TryGetValue(key, out o) && o != null ? o.ToString().Trim() : "";
        }

        private static void ListFirefoxProfiles(List<BrowserProfileInfo> list)
        {
            string baseDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), @"Mozilla\Firefox");
            string ini = Path.Combine(baseDir, "profiles.ini");
            if (!File.Exists(ini)) return;
            string section = null, name = "", path = "";
            bool relative = true;
            string defaultPath = null;
            List<string[]> found = new List<string[]>();
            Action flush = delegate
            {
                if (section != null && section.StartsWith("Profile", StringComparison.OrdinalIgnoreCase) && path.Length > 0)
                {
                    string full = relative ? Path.Combine(baseDir, path.Replace('/', '\\')) : path;
                    if (Directory.Exists(full)) found.Add(new string[] { full, name.Length > 0 ? name : Path.GetFileName(full) });
                }
                else if (section != null && section.StartsWith("Install", StringComparison.OrdinalIgnoreCase) && path.Length > 0)
                    defaultPath = Path.Combine(baseDir, path.Replace('/', '\\'));
                name = ""; path = ""; relative = true;
            };
            foreach (string raw in File.ReadAllLines(ini))
            {
                string line = raw.Trim();
                if (line.StartsWith("[") && line.EndsWith("]")) { flush(); section = line.Substring(1, line.Length - 2); continue; }
                int eq = line.IndexOf('=');
                if (eq <= 0) continue;
                string k = line.Substring(0, eq).Trim(), v = line.Substring(eq + 1).Trim();
                if (k == "Name") name = v;
                else if (k == "Path" || k == "Default" && section != null && section.StartsWith("Install")) path = v;
                else if (k == "IsRelative") relative = v != "0";
            }
            flush();
            foreach (string[] p in found)
            {
                bool isDefault = defaultPath != null && string.Equals(Path.GetFullPath(p[0]), Path.GetFullPath(defaultPath), StringComparison.OrdinalIgnoreCase);
                BrowserProfileInfo info = new BrowserProfileInfo { Id = p[0], Label = p[1] + (isDefault ? "  (the one Firefox normally opens)" : "") };
                if (isDefault) list.Insert(0, info); else list.Add(info);
            }
        }
        private static void WriteFirefoxPrefs(string profile)
        {
            try
            {
                string[] prefs = new string[]
                {
                    "user_pref(\"browser.shell.checkDefaultBrowser\", false);",
                    "user_pref(\"browser.aboutwelcome.enabled\", false);",
                    "user_pref(\"trailhead.firstrun.didSeeAboutWelcome\", true);",
                    "user_pref(\"startup.homepage_welcome_url\", \"\");",
                    "user_pref(\"startup.homepage_welcome_url.additional\", \"\");",
                    "user_pref(\"startup.homepage_override_url\", \"\");",
                    "user_pref(\"browser.startup.homepage_override.mstone\", \"ignore\");",
                    "user_pref(\"datareporting.policy.dataSubmissionPolicyBypassNotification\", true);",
                    "user_pref(\"datareporting.policy.firstRunURL\", \"\");",
                    "user_pref(\"toolkit.telemetry.reportingpolicy.firstRun\", false);",
                    "user_pref(\"browser.sessionstore.resume_from_crash\", false);",
                    "user_pref(\"browser.sessionstore.max_resumed_crashes\", -1);",
                    "user_pref(\"browser.startup.page\", 0);",
                    "user_pref(\"browser.tabs.warnOnClose\", false);",
                    "user_pref(\"browser.warnOnQuit\", false);",
                    "user_pref(\"browser.disableResetPrompt\", true);",
                    "user_pref(\"browser.translations.automaticallyPopup\", false);",
                    "user_pref(\"browser.translations.panelShown\", true);",
                    "user_pref(\"media.autoplay.default\", 0);",
                    "user_pref(\"browser.newtabpage.activity-stream.feeds.section.highlights\", false);",
                    "user_pref(\"browser.uitour.enabled\", false);",
                    "user_pref(\"browser.messaging-system.whatsNewPanel.enabled\", false);",
                    "user_pref(\"app.update.silent\", true);",
                    "user_pref(\"browser.fullscreen.autohide\", true);",
                    "user_pref(\"full-screen-api.warning.timeout\", 0);",
                    "user_pref(\"browser.privatebrowsing.vpnpromourl\", \"\");",
                    "user_pref(\"extensions.pocket.enabled\", false);",
                    "user_pref(\"browser.vpn_promo.enabled\", false);",
                    "user_pref(\"sidebar.revamp\", false);",
                };
                File.WriteAllLines(Path.Combine(profile, "user.js"), prefs);
            }
            catch (Exception ex) { Log.Warn("Could not write Firefox prefs: " + ex.Message); }
        }
    }
}
'@,
@'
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
'@,
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal static class Ui
    {
        public static Label Text(string text, Font font, Color fore, Color back)
        {
            Label l = new Label();
            l.AutoSize = true;
            l.UseMnemonic = false;
            l.Margin = Padding.Empty;
            l.Padding = Padding.Empty;
            l.Font = font;
            l.ForeColor = fore;
            l.BackColor = back;
            l.Text = text;
            return l;
        }

        public static Label Wrap(string text, Font font, Color fore, Color back, int width)
        {
            Label l = Text(text, font, fore, back);
            l.MaximumSize = new Size(width, 0);
            return l;
        }

        public static Label Centered(string text, Font font, Color fore, Color back, int width, int y)
        {
            Label l = Text(text, font, fore, back);
            l.AutoSize = false;
            l.TextAlign = ContentAlignment.TopCenter;
            Size s = TextRenderer.MeasureText(text, font, new Size(Math.Max(1, width - 12), 0), TextFormatFlags.WordBreak | TextFormatFlags.TextBoxControl);
            l.Bounds = new Rectangle(0, y, width, s.Height + 2);
            return l;
        }

        public static Panel Scroller(Rectangle bounds)
        {
            Panel p = new ScrollPane();
            p.Bounds = bounds;
            p.BackColor = Theme.P.Bg;
            return p;
        }

        public static ContextMenuStrip Menu(float sc)
        {
            ContextMenuStrip m = new ContextMenuStrip();
            m.ShowImageMargin = false;
            m.ShowCheckMargin = false;
            m.Renderer = new MenuRenderer();
            m.BackColor = Theme.P.Surface;
            m.Font = Fonts.Body(14f * sc);
            m.Padding = new Padding(2, 4, 2, 4);
            m.Closed += delegate { m.BeginInvoke((Action)m.Dispose); };
            return m;
        }

        public static ToolStripMenuItem Item(ContextMenuStrip m, float sc, string text, bool enabled, EventHandler click)
        {
            ToolStripMenuItem it = new ToolStripMenuItem(text, null, click);
            it.Enabled = enabled;
            int px = (int)Math.Round(6 * sc), py = (int)Math.Round(5 * sc);
            it.Padding = new Padding(px, py, px, py);
            m.Items.Add(it);
            return it;
        }
    }

    internal class Pane : Panel
    {
        public Pane()
        {
            DoubleBuffered = true;
            SetStyle(ControlStyles.ResizeRedraw, true);
        }
    }

    internal sealed class ScrollPane : Pane
    {
        public ScrollPane()
        {
            AutoScroll = true;
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            try { Native.SetWindowTheme(Handle, Theme.P.Dark ? "DarkMode_Explorer" : "Explorer", null); } catch { }
        }

        protected override Point ScrollToControl(Control activeControl)
        {
            return DisplayRectangle.Location;
        }
    }

    internal sealed class Card : Pane
    {
        private readonly float sc;
        public readonly List<int> Dividers = new List<int>();

        public Card(float sc)
        {
            this.sc = sc;
            BackColor = Theme.P.Surface;
        }

        protected override void OnPaintBackground(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Palette p = Theme.P;
            g.Clear(Parent != null ? Parent.BackColor : p.Bg);
            Icons.Smooth(g);
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * sc))
            using (SolidBrush br = new SolidBrush(p.Surface))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            g.SmoothingMode = SmoothingMode.None;
            using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(sc))))
                foreach (int y in Dividers) g.DrawLine(pen, (int)(20 * sc), y, Width - (int)(20 * sc), y);
        }
    }

    internal abstract class Painted : Control
    {
        protected readonly float Sc;
        protected bool Hover;

        protected Painted(float sc)
        {
            Sc = sc;
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            Cursor = Cursors.Hand;
        }

        protected int D(float v) { return (int)Math.Round(v * Sc); }

        protected Color Under { get { return Parent != null ? Parent.BackColor : Theme.P.Bg; } }

        protected Graphics Prepare(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.Clear(Under);
            Icons.Smooth(g);
            return g;
        }

        protected bool ShowRing { get { return Focused && ShowFocusCues; } }

        protected void Ring(Graphics g, RectangleF r, float radius)
        {
            using (GraphicsPath path = Icons.Rounded(r, radius))
            using (Pen pen = new Pen(Color.FromArgb(110, Theme.P.Orange), 2f * Sc))
                g.DrawPath(pen, path);
        }

        protected override void OnMouseEnter(EventArgs e) { Hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { Hover = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnGotFocus(EventArgs e) { Invalidate(); base.OnGotFocus(e); }
        protected override void OnLostFocus(EventArgs e) { Invalidate(); base.OnLostFocus(e); }
        protected override void OnEnabledChanged(EventArgs e) { Invalidate(); base.OnEnabledChanged(e); }
    }

    internal abstract class HoverRow : Painted
    {
        private bool hot;

        protected HoverRow(float sc) : base(sc)
        {
            BackColor = Theme.P.Surface;
            Cursor = Cursors.Default;
        }

        protected bool Hot { get { return hot; } }

        protected override void OnControlAdded(ControlEventArgs e)
        {
            base.OnControlAdded(e);
            e.Control.MouseEnter += delegate { Check(); };
            e.Control.MouseLeave += delegate { Check(); };
        }

        protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); Check(); }
        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); Check(); }

        protected void Check()
        {
            bool now = IsHandleCreated && ClientRectangle.Contains(PointToClient(Cursor.Position));
            if (now == hot) return;
            hot = now;
            BackColor = hot ? Theme.P.Surface2 : Theme.P.Surface;
            Invalidate(true);
        }

        protected void PaintBase(Graphics g)
        {
            g.Clear(Theme.P.Surface);
            Icons.Smooth(g);
            if (!hot) return;
            using (GraphicsPath path = Icons.Rounded(new RectangleF(0, 0, Width - 1, Height - 1), 10 * Sc))
            using (SolidBrush br = new SolidBrush(Theme.P.Surface2))
                g.FillPath(br, path);
        }
    }

    internal sealed class Toggle : Painted
    {
        private bool on;
        public event EventHandler Changed;

        public Toggle(float sc, bool value) : base(sc)
        {
            on = value;
            Size = new Size(D(50), D(30));
        }

        public bool Checked
        {
            get { return on; }
            set { if (on != value) { on = value; Invalidate(); } }
        }

        protected override void OnClick(EventArgs e)
        {
            base.OnClick(e);
            Focus();
            Flip();
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { Flip(); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Flip()
        {
            on = !on;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            float m = 3 * Sc;
            RectangleF track = new RectangleF(m, m, Width - 2 * m - 1, Height - 2 * m - 1);
            Color fill = on ? (Hover ? p.OrangeHover : p.Orange) : (Hover ? p.Faint : p.Track);
            using (GraphicsPath path = Icons.Rounded(track, track.Height / 2f))
            using (SolidBrush br = new SolidBrush(fill))
                g.FillPath(br, path);
            float k = track.Height - 6 * Sc;
            float kx = on ? track.Right - 3 * Sc - k : track.X + 3 * Sc;
            using (SolidBrush br = new SolidBrush(on ? Theme.Charcoal : Color.White))
                g.FillEllipse(br, kx, track.Y + 3 * Sc, k, k);
            if (ShowRing) Ring(g, RectangleF.Inflate(track, 2 * Sc, 2 * Sc), track.Height / 2f + 2 * Sc);
        }
    }

    internal sealed class Segmented : Painted
    {
        private readonly string[] items;
        private readonly int[] widths;
        private int selected, hover = -1;
        public event EventHandler Changed;

        public Segmented(float sc, string[] items, int selected) : base(sc)
        {
            this.items = items;
            this.selected = Math.Max(0, selected);
            widths = new int[items.Length];
            int total = D(8);
            for (int i = 0; i < items.Length; i++)
            {
                widths[i] = TextRenderer.MeasureText(items[i], Fonts.Strong(13.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width + D(28);
                total += widths[i];
            }
            Size = new Size(total, D(38));
        }

        public int SelectedIndex { get { return selected; } }

        private RectangleF Segment(int i)
        {
            float x = 4 * Sc;
            for (int j = 0; j < i; j++) x += widths[j];
            return new RectangleF(x, 4 * Sc, widths[i], Height - 8 * Sc - 1);
        }

        private int HitTest(Point pt)
        {
            for (int i = 0; i < items.Length; i++) if (Segment(i).Contains(pt)) return i;
            return -1;
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            int h = HitTest(e.Location);
            if (h != hover) { hover = h; Invalidate(); }
            base.OnMouseMove(e);
        }

        protected override void OnMouseLeave(EventArgs e) { hover = -1; base.OnMouseLeave(e); }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            int h = HitTest(e.Location);
            if (h >= 0) Select(h);
        }

        protected override bool IsInputKey(Keys keyData)
        {
            return keyData == Keys.Left || keyData == Keys.Right || base.IsInputKey(keyData);
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Left && selected > 0) { Select(selected - 1); e.Handled = true; }
            else if (e.KeyCode == Keys.Right && selected < items.Length - 1) { Select(selected + 1); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Select(int i)
        {
            if (i == selected) return;
            selected = i;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF box = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(box, 10 * Sc))
            using (SolidBrush br = new SolidBrush(p.Surface2))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            Font f = Fonts.Strong(13.5f * Sc);
            for (int i = 0; i < items.Length; i++)
            {
                RectangleF r = Segment(i);
                Color text = p.Muted;
                if (i == selected)
                {
                    using (GraphicsPath path = Icons.Rounded(r, 7 * Sc))
                    using (SolidBrush br = new SolidBrush(p.Orange))
                        g.FillPath(br, path);
                    text = p.OnOrange;
                }
                else if (i == hover)
                {
                    using (GraphicsPath path = Icons.Rounded(r, 7 * Sc))
                    using (SolidBrush br = new SolidBrush(p.HoverFill))
                        g.FillPath(br, path);
                    text = p.Text;
                }
                TextRenderer.DrawText(g, items[i], f, Rectangle.Round(r), text,
                    TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            }
            if (ShowRing) Ring(g, RectangleF.Inflate(box, -1, -1), 10 * Sc);
        }
    }

    internal sealed class PillButton : Painted
    {
        private readonly bool primary;
        private readonly bool hasGlyph;
        private readonly Glyphs glyph;
        public bool Danger;

        public PillButton(float sc, string text, bool primary, EventHandler click) : this(sc, text, primary, click, 40) { }

        public PillButton(float sc, string text, bool primary, EventHandler click, int height) : this(sc, text, primary, click, height, false, Glyphs.Plus) { }

        public PillButton(float sc, string text, bool primary, EventHandler click, int height, Glyphs glyph) : this(sc, text, primary, click, height, true, glyph) { }

        private PillButton(float sc, string text, bool primary, EventHandler click, int height, bool withGlyph, Glyphs glyph) : base(sc)
        {
            this.primary = primary;
            hasGlyph = withGlyph;
            this.glyph = glyph;
            Text = text;
            Font = Fonts.Strong((height < 38 ? 13f : height > 42 ? 14.5f : 13.5f) * sc);
            Size s = TextRenderer.MeasureText(text, Font, Size.Empty, TextFormatFlags.NoPadding);
            int extra = height < 38 ? 28 : height > 42 ? 44 : 36;
            Size = new Size(s.Width + D(extra) + (hasGlyph ? D(26) : 0), D(height));
            if (click != null) Click += click;
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            Color fill = !Enabled ? p.HoverFill : Danger ? (Hover ? ControlPaint.Dark(p.Danger, 0.05f) : p.Danger) : primary ? (Hover ? p.OrangeHover : p.Orange) : (Hover ? p.HoverFill : p.Surface);
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(fill))
            {
                g.FillPath(br, path);
                if (!primary && !Danger && Enabled) using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc))) g.DrawPath(pen, path);
            }
            Color text = !Enabled ? p.Faint : Danger ? Color.White : primary ? p.OnOrange : p.Text;
            Rectangle tr = ClientRectangle;
            if (hasGlyph)
            {
                Size ts = TextRenderer.MeasureText(Text, Font, Size.Empty, TextFormatFlags.NoPadding);
                int total = D(20) + D(6) + ts.Width;
                int x = (Width - total) / 2;
                Icons.Draw(g, glyph, new RectangleF(x, (Height - D(20)) / 2f, D(20), D(20)), text, 1.8f * Sc);
                tr = new Rectangle(x + D(26), 0, ts.Width + D(4), Height);
                TextRenderer.DrawText(g, Text, Font, tr, text, TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            }
            else
                TextRenderer.DrawText(g, Text, Font, tr, text, TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 10 * Sc);
        }
    }

    internal sealed class TabPill : Painted
    {
        private readonly bool selected;

        public TabPill(float sc, string text, bool selected) : base(sc)
        {
            this.selected = selected;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Text = text;
            Font = Fonts.Strong(14f * sc);
            Size s = TextRenderer.MeasureText(text, Font, Size.Empty, TextFormatFlags.NoPadding);
            Size = new Size(s.Width + D(26), D(34));
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (selected || Hover)
            {
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(selected ? p.OrangeSoft : p.HoverFill))
                    g.FillPath(br, path);
            }
            TextRenderer.DrawText(g, Text, Font, ClientRectangle, selected || Hover ? p.Text : p.Muted,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            if (selected)
            {
                float w = Width * 0.36f;
                using (GraphicsPath bar = Icons.Rounded(new RectangleF((Width - w) / 2f, Height - 4 * Sc, w, 3 * Sc), 1.5f * Sc))
                using (SolidBrush br = new SolidBrush(p.Orange))
                    g.FillPath(br, bar);
            }
        }
    }

    internal sealed class WinButton : Painted
    {
        private readonly bool minimize;

        public WinButton(float sc, bool minimize) : base(sc)
        {
            this.minimize = minimize;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Size = new Size(D(34), D(34));
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (Hover)
            {
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(p.HoverFill))
                    g.FillPath(br, path);
            }
            Color c = Hover ? p.Text : p.Muted;
            if (minimize) Icons.Draw(g, Glyphs.Minimize, new RectangleF(D(7), D(7), D(20), D(20)), c, 1.7f * Sc);
            else Icons.DrawClose(g, r, c, 1.7f * Sc);
        }
    }

    internal sealed class ImageBox : Painted
    {
        private readonly Image image;

        public ImageBox(float sc, Image image) : base(sc)
        {
            this.image = image;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Cursor = Cursors.Default;
            Size = image.Size;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.DrawImage(image, 0, 0, Width, Height);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) image.Dispose();
            base.Dispose(disposing);
        }
    }

    internal sealed class NovaLink : Painted
    {
        private readonly Image nova;
        private readonly string title, sub;

        public NovaLink(float sc, string title, string sub) : base(sc)
        {
            this.title = title;
            this.sub = sub;
            nova = Program.LoadNova();
            AccessibleName = "novafox.fr";
            int tw = Math.Max(TextRenderer.MeasureText(title, Fonts.Strong(14.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width,
                TextRenderer.MeasureText(sub, Fonts.Body(12.5f * sc), Size.Empty, TextFormatFlags.NoPadding).Width);
            Size = new Size(D(14) + D(36) + D(12) + tw + D(22), D(62));
            Click += delegate { Program.OpenPath("https://novafox.fr"); };
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * Sc))
            using (SolidBrush br = new SolidBrush(Hover ? p.Surface2 : p.Surface))
            using (Pen pen = new Pen(Hover ? p.Orange : p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            RectangleF ib = new RectangleF(D(14), (Height - D(36)) / 2f, D(36), D(36));
            if (nova != null)
            {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.DrawImage(nova, ib);
            }
            int tx = (int)ib.Right + D(12);
            TextRenderer.DrawText(g, title, Fonts.Strong(14.5f * Sc), new Rectangle(tx, D(11), Width - tx - D(10), D(22)), p.Text,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, sub, Fonts.Body(12.5f * Sc), new Rectangle(tx, D(32), Width - tx - D(10), D(20)), p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 14 * Sc);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && nova != null) nova.Dispose();
            base.Dispose(disposing);
        }
    }

    internal class TextField : Painted
    {
        protected readonly TextBox Box;
        private string suffix;
        public event EventHandler Changed;

        public TextField(float sc, string value, int width) : base(sc)
        {
            Cursor = Cursors.IBeam;
            SetStyle(ControlStyles.Selectable, false);
            TabStop = false;
            Size = new Size(width, D(40));
            Box = new TextBox();
            Box.BorderStyle = BorderStyle.None;
            Box.Font = Fonts.Body(14f * sc);
            Box.Text = value ?? "";
            Box.MaxLength = 2000;
            Box.BackColor = Theme.P.Surface2;
            Box.AutoSize = false;
            Box.ForeColor = Theme.P.Text;
            Box.TextChanged += delegate { OnValueChanged(); };
            Box.GotFocus += delegate { Invalidate(); };
            Box.LostFocus += delegate { Invalidate(); OnLeave(); };
            Controls.Add(Box);
            Place();
        }

        public string Value { get { return Box.Text; } set { Box.Text = value ?? ""; } }

        public string Suffix { get { return suffix; } set { suffix = value; Place(); Invalidate(); } }

        public void FocusBox() { Box.Focus(); Box.SelectAll(); }

        public bool Digits
        {
            set { if (value) Box.KeyPress += delegate(object s, KeyPressEventArgs e) { if (!char.IsDigit(e.KeyChar) && !char.IsControl(e.KeyChar)) e.Handled = true; }; }
        }

        private void Place()
        {
            int right = D(14);
            if (!string.IsNullOrEmpty(suffix)) right += TextRenderer.MeasureText(suffix, Fonts.Body(13.5f * Sc), Size.Empty, TextFormatFlags.NoPadding).Width + D(8);
            int bh = (int)Math.Ceiling(Box.Font.GetHeight() * 1.35f);
            Box.Bounds = new Rectangle(D(14), (Height - bh) / 2 + D(1), Math.Max(D(20), Width - D(14) - right), bh);
        }

        protected override void OnResize(EventArgs e)
        {
            base.OnResize(e);
            if (Box != null) Place();
        }

        protected virtual void OnValueChanged()
        {
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected virtual void OnLeave() { }

        protected override void OnEnabledChanged(EventArgs e)
        {
            base.OnEnabledChanged(e);
            Box.ForeColor = Enabled ? Theme.P.Text : Theme.P.Faint;
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            Box.Focus();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            bool on = Box.Focused;
            RectangleF r = new RectangleF(Sc, Sc, Width - 2 * Sc - 1, Height - 2 * Sc - 1);
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(p.Surface2))
            using (Pen pen = new Pen(on ? p.Orange : p.Border, on ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            if (!string.IsNullOrEmpty(suffix))
                TextRenderer.DrawText(g, suffix, Fonts.Body(13.5f * Sc), new Rectangle(0, 0, Width - D(14), Height), Enabled ? p.Muted : p.Faint,
                    TextFormatFlags.Right | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
        }
    }

    internal sealed class NumberField : TextField
    {
        private readonly int min, max;
        private int value;
        public event EventHandler ValueChanged;

        public NumberField(float sc, int min, int max, int value, string suffix, int width) : base(sc, "", width)
        {
            this.min = min;
            this.max = max;
            this.value = Math.Max(min, Math.Min(max, value));
            Digits = true;
            Box.MaxLength = 6;
            Box.TextAlign = HorizontalAlignment.Right;
            Box.Text = this.value.ToString();
            Suffix = suffix;
        }

        public int Number
        {
            get { return value; }
            set { this.value = Math.Max(min, Math.Min(max, value)); Box.Text = this.value.ToString(); }
        }

        protected override void OnValueChanged()
        {
            base.OnValueChanged();
            int v;
            if (!int.TryParse(Box.Text, out v) || v < min || v > max || v == value) return;
            value = v;
            EventHandler h = ValueChanged;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnLeave()
        {
            int v;
            if (!int.TryParse(Box.Text, out v)) v = value;
            v = Math.Max(min, Math.Min(max, v));
            bool changed = v != value;
            value = v;
            if (Box.Text != v.ToString()) Box.Text = v.ToString();
            if (changed)
            {
                EventHandler h = ValueChanged;
                if (h != null) h(this, EventArgs.Empty);
            }
        }
    }

    internal sealed class Choice : Painted
    {
        private string[] items;
        private int selected;
        public event EventHandler Changed;

        public Choice(float sc, string[] items, int selected, int width) : base(sc)
        {
            this.items = items;
            this.selected = Math.Max(0, Math.Min(items.Length - 1, selected));
            Size = new Size(width, D(40));
        }

        public int SelectedIndex
        {
            get { return selected; }
            set { selected = Math.Max(0, Math.Min(items.Length - 1, value)); Invalidate(); }
        }

        public void SetItems(string[] list, int index)
        {
            items = list;
            selected = Math.Max(0, Math.Min(list.Length - 1, index));
            Invalidate();
        }

        protected override void OnClick(EventArgs e)
        {
            base.OnClick(e);
            Focus();
            Open();
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter || e.KeyCode == Keys.Down) { Open(); e.Handled = true; }
            base.OnKeyDown(e);
        }

        private void Open()
        {
            if (!Enabled) return;
            ContextMenuStrip m = Ui.Menu(Sc);
            for (int i = 0; i < items.Length; i++)
            {
                int index = i;
                ToolStripMenuItem it = Ui.Item(m, Sc, items[i], true, delegate { Select(index); });
                if (i == selected) it.Font = Fonts.Strong(14f * Sc);
            }
            m.MinimumSize = new Size(Width, 0);
            m.Show(this, new Point(0, Height + D(4)));
        }

        private void Select(int i)
        {
            if (i == selected) return;
            selected = i;
            Invalidate();
            EventHandler h = Changed;
            if (h != null) h(this, EventArgs.Empty);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(Hover && Enabled ? p.HoverFill : p.Surface2))
            using (Pen pen = new Pen(p.Border, Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            Rectangle tr = new Rectangle(D(14), 0, Width - D(48), Height);
            TextRenderer.DrawText(g, items.Length > 0 ? items[selected] : "", Fonts.Body(14f * Sc), tr, Enabled ? p.Text : p.Faint,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
            Icons.Draw(g, Glyphs.Chevron, new RectangleF(Width - D(34), (Height - D(20)) / 2f, D(20), D(20)), Enabled ? p.Muted : p.Faint, 1.8f * Sc);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 10 * Sc);
        }
    }

    internal sealed class KeyBox : Painted
    {
        private HotkeySpec value;
        private string temp;
        public event EventHandler Changed;
        public event Action<bool> Recording;

        public KeyBox(float sc, HotkeySpec value) : base(sc)
        {
            this.value = value == null ? new HotkeySpec() : value.Clone();
            Size = new Size(D(190), D(40));
            TabStop = true;
        }

        public HotkeySpec Value
        {
            get { return value.Clone(); }
            set { this.value = value == null ? new HotkeySpec() : value.Clone(); Invalidate(); }
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (!Focused) Focus();
        }

        protected override void OnGotFocus(EventArgs e)
        {
            temp = L.T("recording");
            RaiseRecording(true);
            base.OnGotFocus(e);
        }

        protected override void OnLostFocus(EventArgs e)
        {
            temp = null;
            RaiseRecording(false);
            base.OnLostFocus(e);
        }

        private void RaiseRecording(bool on)
        {
            Action<bool> h = Recording;
            if (h != null) h(on);
        }

        protected override bool IsInputKey(Keys keyData) { return true; }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (!Focused) return base.ProcessCmdKey(ref msg, keyData);
            Keys key = keyData & Keys.KeyCode;
            Keys mods = keyData & Keys.Modifiers;
            if (key == Keys.Tab && mods == Keys.None) return base.ProcessCmdKey(ref msg, keyData);
            Record(key, mods);
            return true;
        }

        private void Record(Keys key, Keys mods)
        {
            bool win = (Native.GetKeyState(0x5B) & 0x8000) != 0 || (Native.GetKeyState(0x5C) & 0x8000) != 0;
            bool modifierOnly = key == Keys.ControlKey || key == Keys.ShiftKey || key == Keys.Menu || key == Keys.LWin || key == Keys.RWin || key == Keys.None;
            if (modifierOnly)
            {
                string t = "";
                if ((mods & Keys.Control) != 0) t += "Ctrl + ";
                if ((mods & Keys.Alt) != 0) t += "Alt + ";
                if ((mods & Keys.Shift) != 0) t += L.T("keyShift") + " + ";
                if (win) t += "Win + ";
                temp = t.Length > 0 ? t + "..." : L.T("recording");
                Invalidate();
                return;
            }
            if (mods == Keys.None && !win)
            {
                if (key == Keys.Escape) { Done(); return; }
                if (key == Keys.Back || key == Keys.Delete) { Commit(new HotkeySpec()); return; }
                bool fkey = key >= Keys.F1 && key <= Keys.F24;
                if (!fkey && key != Keys.Pause && key != Keys.Scroll)
                {
                    temp = L.T("addModifier");
                    Invalidate();
                    return;
                }
            }
            HotkeySpec h = new HotkeySpec();
            h.Key = key;
            h.Ctrl = (mods & Keys.Control) != 0;
            h.Alt = (mods & Keys.Alt) != 0;
            h.Shift = (mods & Keys.Shift) != 0;
            h.Win = win;
            Commit(h);
        }

        private void Commit(HotkeySpec h)
        {
            value = h;
            temp = null;
            Invalidate();
            EventHandler ev = Changed;
            if (ev != null) ev(this, EventArgs.Empty);
            Done();
        }

        private void Done()
        {
            Form f = FindForm();
            if (f != null && f.ActiveControl == this) f.ActiveControl = null;
            temp = null;
            Invalidate();
        }

        protected override void OnKeyUp(KeyEventArgs e)
        {
            base.OnKeyUp(e);
            if (Focused && temp != null && (temp.EndsWith("...") || temp == L.T("addModifier")) && Control.ModifierKeys == Keys.None)
            {
                temp = L.T("recording");
                Invalidate();
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(Sc, Sc, Width - 2 * Sc - 1, Height - 2 * Sc - 1);
            bool rec = Focused;
            using (GraphicsPath path = Icons.Rounded(r, 10 * Sc))
            using (SolidBrush br = new SolidBrush(rec ? p.OrangeSoft : (Hover ? p.HoverFill : p.Surface2)))
            using (Pen pen = new Pen(rec ? p.Orange : p.Border, rec ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            string text = rec && temp != null ? temp : value.Display();
            Color c = rec ? p.Text : (value.IsEmpty ? p.Faint : p.Text);
            TextRenderer.DrawText(g, text, Fonts.Strong(13.5f * Sc), ClientRectangle, c,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis);
        }
    }

    internal sealed class IconButton : Painted
    {
        private readonly Glyphs glyph;
        private readonly ToolTip tip;

        public IconButton(float sc, Glyphs glyph, string tipText, EventHandler click) : base(sc)
        {
            this.glyph = glyph;
            Size = new Size(D(36), D(36));
            AccessibleName = tipText;
            if (click != null) Click += click;
            if (!string.IsNullOrEmpty(tipText))
            {
                tip = new ToolTip();
                tip.SetToolTip(this, tipText);
            }
        }

        protected override void OnKeyDown(KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space || e.KeyCode == Keys.Enter) { OnClick(EventArgs.Empty); e.Handled = true; }
            base.OnKeyDown(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0, 0, Width - 1, Height - 1);
            if (Hover)
                using (GraphicsPath path = Icons.Rounded(r, 9 * Sc))
                using (SolidBrush br = new SolidBrush(p.HoverFill))
                    g.FillPath(br, path);
            float s = D(20);
            Icons.Draw(g, glyph, new RectangleF((Width - s) / 2f, (Height - s) / 2f, s, s), Hover ? p.Text : p.Muted, 1.7f * Sc);
            if (ShowRing) Ring(g, RectangleF.Inflate(r, -1, -1), 9 * Sc);
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && tip != null) tip.Dispose();
            base.Dispose(disposing);
        }
    }

    internal sealed class OptionRow : Painted
    {
        private readonly string title, text;
        public bool Selected;

        public OptionRow(float sc, string title, string text, bool selected) : base(sc)
        {
            this.title = title;
            this.text = text;
            Selected = selected;
            SetStyle(ControlStyles.Selectable, false);
            Sync();
        }

        public Color Fill { get { Palette p = Theme.P; return Selected ? p.OrangeSoft : (Hover ? p.HoverFill : p.Surface); } }

        public void Sync()
        {
            Color f = Fill;
            BackColor = f;
            foreach (Control c in Controls) if (c is Label) c.BackColor = f;
            Invalidate(true);
        }

        protected override void OnControlAdded(ControlEventArgs e)
        {
            base.OnControlAdded(e);
            e.Control.MouseEnter += delegate { Sync(); };
            e.Control.MouseLeave += delegate { Sync(); };
            if (e.Control is Label) e.Control.BackColor = Fill;
        }

        protected override void OnMouseEnter(EventArgs e) { base.OnMouseEnter(e); Sync(); }
        protected override void OnMouseLeave(EventArgs e) { base.OnMouseLeave(e); Hover = IsHandleCreated && ClientRectangle.Contains(PointToClient(Cursor.Position)); Sync(); }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = Prepare(e);
            Palette p = Theme.P;
            RectangleF r = new RectangleF(0.5f, 0.5f, Width - 1.5f, Height - 1.5f);
            using (GraphicsPath path = Icons.Rounded(r, 14 * Sc))
            using (SolidBrush br = new SolidBrush(Fill))
            using (Pen pen = new Pen(Selected ? p.Orange : p.Border, Selected ? 1.6f * Sc : Math.Max(1f, Sc)))
            {
                g.FillPath(br, path);
                g.DrawPath(pen, path);
            }
            RectangleF dot = new RectangleF(D(18), D(17), D(20), D(20));
            using (Pen pen = new Pen(Selected ? p.Orange : p.Faint, 1.8f * Sc)) g.DrawEllipse(pen, dot);
            if (Selected) using (SolidBrush br = new SolidBrush(p.Orange)) g.FillEllipse(br, RectangleF.Inflate(dot, -D(5), -D(5)));
            TextRenderer.DrawText(g, title, Fonts.Strong(15f * Sc), new Rectangle(D(50), D(14), Width - D(64), D(24)), p.Text,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, text, Fonts.Body(13f * Sc), new Rectangle(D(50), D(40), Width - D(64), D(22)), p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.VerticalCenter | TextFormatFlags.EndEllipsis);
        }
    }

    internal sealed class MenuRenderer : ToolStripProfessionalRenderer
    {
        public MenuRenderer() : base(new MenuColors()) { RoundedEdges = false; }

        protected override void OnRenderItemText(ToolStripItemTextRenderEventArgs e)
        {
            Palette p = Theme.P;
            e.TextColor = e.Item.Enabled ? p.Text : p.Faint;
            if (e.Item.Enabled && (e.TextFormat & TextFormatFlags.Right) != 0) e.TextColor = p.Muted;
            base.OnRenderItemText(e);
        }

        protected override void OnRenderArrow(ToolStripArrowRenderEventArgs e)
        {
            e.ArrowColor = Theme.P.Muted;
            base.OnRenderArrow(e);
        }

        protected override void OnRenderItemCheck(ToolStripItemImageRenderEventArgs e)
        {
            Rectangle r = e.ImageRectangle;
            float s = Math.Min(r.Width, r.Height);
            Icons.Draw(e.Graphics, Glyphs.Check, new RectangleF(r.X + (r.Width - s) / 2f, r.Y + (r.Height - s) / 2f, s, s), Theme.P.Orange, Math.Max(1.6f, s * 0.13f));
        }
    }

    internal sealed class MenuColors : ProfessionalColorTable
    {
        private static Palette P { get { return Theme.P; } }
        public override Color MenuItemSelected { get { return P.HoverFill; } }
        public override Color MenuItemBorder { get { return P.HoverFill; } }
        public override Color MenuBorder { get { return P.Border; } }
        public override Color ToolStripDropDownBackground { get { return P.Surface; } }
        public override Color ImageMarginGradientBegin { get { return P.Surface; } }
        public override Color ImageMarginGradientMiddle { get { return P.Surface; } }
        public override Color ImageMarginGradientEnd { get { return P.Surface; } }
        public override Color SeparatorDark { get { return P.Border; } }
        public override Color SeparatorLight { get { return P.Surface; } }
        public override Color CheckBackground { get { return P.Surface; } }
        public override Color CheckSelectedBackground { get { return P.HoverFill; } }
        public override Color CheckPressedBackground { get { return P.HoverFill; } }
        public override Color ButtonSelectedBorder { get { return P.HoverFill; } }
        public override Color MenuItemSelectedGradientBegin { get { return P.HoverFill; } }
        public override Color MenuItemSelectedGradientEnd { get { return P.HoverFill; } }
        public override Color MenuItemPressedGradientBegin { get { return P.HoverFill; } }
        public override Color MenuItemPressedGradientEnd { get { return P.HoverFill; } }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal static class DevTools
    {
        public static int InstallTest()
        {
            string target = Install.DefaultTarget;
            string script = Install.CopyTo(target);
            Install.Register(target, script);
            Install.Shortcuts(true, true, script, target);
            Startup.Set(true);
            Console.WriteLine("Script: " + script + " exists " + File.Exists(script));
            Console.WriteLine("Cmd: " + File.Exists(Path.Combine(target, "ScreenCycle.cmd")) + " assets: " + Directory.Exists(Path.Combine(target, "assets")) + " settings: " + File.Exists(Path.Combine(Path.Combine(target, "data"), "settings.json")));
            Console.WriteLine("Registered: " + Install.InstalledFolder);
            Console.WriteLine("Desktop: " + File.Exists(Install.DesktopPath) + " Menu: " + File.Exists(Install.StartMenuPath) + " Startup: " + Startup.IsSet());
            Install.Uninstall();
            Console.WriteLine("After uninstall registered: " + (Install.InstalledFolder ?? "none") + " Desktop: " + File.Exists(Install.DesktopPath) + " Menu: " + File.Exists(Install.StartMenuPath) + " Startup: " + Startup.IsSet());
            return 0;
        }

        private static AppConfig Sample()
        {
            AppConfig c = new AppConfig();
            string[][] rows =
            {
                new[] { "Website", "Sales dashboard", "https://example.com/dashboard", "45" },
                new[] { "Website", "", "https://novafox.fr", "30" },
                new[] { "Application", "Weekly slides", @"C:\Users\Public\Documents\Weekly update with a very long file name for testing.pptx", "120" },
                new[] { "Window", "Support queue", "", "60" },
                new[] { "Website", "Weather", "https://example.com/weather", "20" },
                new[] { "Application", "Calculator", @"C:\Windows\System32\calc.exe", "15" },
            };
            for (int i = 0; i < rows.Length; i++)
            {
                RotationItem it = new RotationItem();
                it.Kind = (ItemKind)Enum.Parse(typeof(ItemKind), rows[i][0]);
                it.Name = rows[i][1];
                if (it.Kind == ItemKind.Website) it.Url = rows[i][2];
                else if (it.Kind == ItemKind.Application) it.Path = rows[i][2];
                else { it.TitleContains = "Support"; it.ProcessName = "chrome"; }
                it.DurationSeconds = int.Parse(rows[i][3]);
                it.Enabled = i != 4;
                if (i == 2) it.Mode = WindowMode.Maximized;
                c.Items.Add(it);
            }
            c.Normalize();
            return c;
        }

        public static void RenderUi(string dir)
        {
            Directory.CreateDirectory(dir);
            try { Application.EnableVisualStyles(); } catch { }
            AppConfig full = Sample();
            AppConfig empty = new AppConfig();
            string[] themes = { "light", "dark" };
            string[] langs = { "en", "fr" };
            string[] tabs = { "screens", "behavior", "shortcuts", "settings", "about" };
            foreach (string theme in themes)
            {
                Theme.Apply(theme);
                foreach (string lang in langs)
                {
                    L.Lang = lang;
                    full.Language = empty.Language = lang;
                    string pre = Path.Combine(dir, theme + "-" + lang + "-");
                    TrayApp app = new TrayApp(full.Clone(), false, false, true, true);
                    for (int t = 0; t < tabs.Length; t++)
                    {
                        Shot(app, t, pre + tabs[t] + ".png", 0);
                        if (t == 1 || t == 3) Shot(app, t, pre + tabs[t] + "-end.png", 100000);
                    }
                    app.ExitApp();
                    TrayApp none = new TrayApp(empty.Clone(), false, false, true, true);
                    Shot(none, 0, pre + "empty.png", 0);
                    none.ExitApp();
                    foreach (ItemKind k in new[] { ItemKind.Website, ItemKind.Application, ItemKind.Window })
                    {
                        RotationItem it = full.Items[k == ItemKind.Website ? 0 : k == ItemKind.Application ? 2 : 3].Clone();
                        using (ItemEditorForm e = new ItemEditorForm(it, k == ItemKind.Window)) Snap(e, pre + "editor-" + k.ToString().ToLower() + ".png");
                    }
                    RotationItem own = full.Items[0].Clone();
                    own.Browser = BrowserKind.Default;
                    own.Mode = WindowMode.Fullscreen;
                    own.TitleBarCrop = 60;
                    using (ItemEditorForm e = new ItemEditorForm(own, false)) Snap(e, pre + "editor-default.png");
                    using (WindowPickerForm w = new WindowPickerForm()) Snap(w, pre + "picker.png");
                    using (WelcomeForm w = new WelcomeForm(full)) Snap(w, pre + "welcome.png");
                    using (Form d = Dialogs.Build(null, L.T("removeTitle"), L.F("removeAsk", "Sales dashboard"), L.T("remove"), L.T("cancel"), true)) Snap(d, pre + "dialog.png");
                }
            }
            using (Bitmap sheet = new Bitmap(520, 3 * 140))
            using (Graphics g = Graphics.FromImage(sheet))
            {
                g.Clear(Color.FromArgb(200, 200, 200));
                int[] sizes = { 16, 20, 24, 32, 48, 64, 128, 160 };
                IconState[] states = { IconState.Running, IconState.Paused, IconState.Stopped };
                for (int m = 0; m < states.Length; m++)
                {
                    int x = 4;
                    foreach (int s in sizes)
                    {
                        using (Bitmap b = Icons.App(s, states[m])) g.DrawImage(b, x, m * 140 + 4, s, s);
                        x += s + 4;
                    }
                }
                sheet.Save(Path.Combine(dir, "icons.png"), ImageFormat.Png);
            }
            Theme.Apply("light");
            using (Bitmap glyphs = new Bitmap(18 * 44 + 8, 52))
            using (Graphics g = Graphics.FromImage(glyphs))
            {
                g.Clear(Theme.P.Surface);
                Icons.Smooth(g);
                int i = 0;
                foreach (Glyphs gl in Enum.GetValues(typeof(Glyphs)))
                {
                    Icons.Draw(g, gl, new RectangleF(8 + i * 44, 10, 32, 32), Theme.P.Text, 2.4f);
                    i++;
                }
                glyphs.Save(Path.Combine(dir, "glyphs.png"), ImageFormat.Png);
            }
        }

        private static void Shot(TrayApp app, int tab, string path, int scroll)
        {
            using (MainForm f = new MainForm(app, tab))
            {
                f.StartPosition = FormStartPosition.Manual;
                f.Location = new Point(-30000, -30000);
                f.Show();
                Application.DoEvents();
                if (scroll > 0) { f.ScrollTo(scroll); Application.DoEvents(); }
                Save(f, path);
                f.Close();
            }
        }

        private static void Snap(Form f, string path)
        {
            f.StartPosition = FormStartPosition.Manual;
            f.Location = new Point(-30000, -30000);
            f.Show();
            Application.DoEvents();
            Save(f, path);
            f.Close();
        }

        private static void Save(Form f, string path)
        {
            using (Bitmap b = new Bitmap(f.Width, f.Height))
            {
                f.DrawToBitmap(b, new Rectangle(0, 0, f.Width, f.Height));
                b.Save(path, ImageFormat.Png);
            }
        }
    }
}
'@,
@'
using System;
using System.Drawing;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal static class Dialogs
    {
        public static bool Confirm(IWin32Window owner, string title, string text, string action, bool danger)
        {
            using (Form f = Build(owner, title, text, action, L.T("cancel"), danger))
            {
                if (owner == null) { f.StartPosition = FormStartPosition.CenterScreen; f.ShowInTaskbar = true; }
                return f.ShowDialog(owner) == DialogResult.OK;
            }
        }

        public static void Info(IWin32Window owner, string title, string text)
        {
            using (Form f = Build(owner, title, text, "OK", null, false))
            {
                if (owner == null) { f.StartPosition = FormStartPosition.CenterScreen; f.ShowInTaskbar = true; }
                f.ShowDialog(owner);
            }
        }

        public static Form Build(IWin32Window owner, string title, string text, string action, string cancel, bool danger)
        {
            float sc = Native.ScaleAtCursor();
            Func<float, int> D = delegate(float v) { return (int)Math.Round(v * sc); };
            Palette p = Theme.P;
            Form f = new DialogShell();
            f.Text = "ScreenCycle";
            f.BackColor = p.Bg;
            f.Icon = Icons.MakeIcon(Math.Max(32, D(32)), IconState.Running);
            int w = D(440), pad = D(26);
            Label t = Ui.Text(title, Fonts.Head(19f * sc), p.Text, p.Bg);
            t.Location = new Point(pad, D(24));
            t.MaximumSize = new Size(w - 2 * pad, 0);
            f.Controls.Add(t);
            Label b = Ui.Text(text, Fonts.Body(14f * sc), p.Muted, p.Bg);
            b.Location = new Point(pad, t.Top + t.PreferredHeight + D(10));
            b.MaximumSize = new Size(w - 2 * pad, 0);
            f.Controls.Add(b);
            int y = b.Top + b.PreferredHeight + D(26);
            PillButton ok = new PillButton(sc, action, true, delegate { f.DialogResult = DialogResult.OK; f.Close(); });
            if (danger) ok.Danger = true;
            ok.Location = new Point(w - pad - ok.Width, y);
            f.Controls.Add(ok);
            if (cancel != null)
            {
                PillButton no = new PillButton(sc, cancel, false, delegate { f.DialogResult = DialogResult.Cancel; f.Close(); });
                no.Location = new Point(ok.Left - D(10) - no.Width, y);
                f.Controls.Add(no);
            }
            f.ClientSize = new Size(w, ok.Bottom + D(24));
            f.StartPosition = owner == null ? FormStartPosition.CenterScreen : FormStartPosition.CenterParent;
            f.ActiveControl = ok;
            return f;
        }
    }

    internal class DialogShell : Form
    {
        public DialogShell()
        {
            FormBorderStyle = FormBorderStyle.None;
            AutoScaleMode = AutoScaleMode.None;
            ShowInTaskbar = false;
            KeyPreview = true;
            DoubleBuffered = true;
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ClassStyle |= 0x20000;
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            Frame.Apply(Handle);
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (keyData == Keys.Escape) { DialogResult = DialogResult.Cancel; Close(); return true; }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button == MouseButtons.Left) Native.Drag(Handle);
        }
    }

    internal static class Frame
    {
        public static void Apply(IntPtr hwnd)
        {
            try
            {
                int round = 2;
                Native.DwmSetWindowAttribute(hwnd, 33, ref round, 4);
                Color c = Theme.P.Border;
                int colorRef = c.R | (c.G << 8) | (c.B << 16);
                Native.DwmSetWindowAttribute(hwnd, 34, ref colorRef, 4);
            }
            catch { }
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Windows.Forms;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal enum HotkeyAction { PauseResume = 1, Next, Previous, StartStop, Settings, Exit }

    internal sealed class HotkeyManager : NativeWindow, IDisposable
    {
        private readonly List<int> registered = new List<int>();
        public event Action<HotkeyAction> Pressed;

        public HotkeyManager()
        {
            CreateHandle(new CreateParams());
        }

        public List<string> Apply(HotkeySet set)
        {
            UnregisterAll();
            List<string> failed = new List<string>();
            TryRegister(HotkeyAction.PauseResume, set.PauseResume, L.T("hkPause"), failed);
            TryRegister(HotkeyAction.Next, set.Next, L.T("hkNext"), failed);
            TryRegister(HotkeyAction.Previous, set.Previous, L.T("hkPrev"), failed);
            TryRegister(HotkeyAction.StartStop, set.StartStop, L.T("hkStartStop"), failed);
            TryRegister(HotkeyAction.Settings, set.Settings, L.T("hkOpen"), failed);
            TryRegister(HotkeyAction.Exit, set.Exit, L.T("hkQuit"), failed);
            return failed;
        }

        private void TryRegister(HotkeyAction action, HotkeySpec spec, string label, List<string> failed)
        {
            if (spec == null || spec.IsEmpty) return;
            uint mods = Native.MOD_NOREPEAT;
            if (spec.Ctrl) mods |= Native.MOD_CONTROL;
            if (spec.Alt) mods |= Native.MOD_ALT;
            if (spec.Shift) mods |= Native.MOD_SHIFT;
            if (spec.Win) mods |= Native.MOD_WIN;
            int id = (int)action;
            if (Native.RegisterHotKey(Handle, id, mods, (uint)spec.Key)) registered.Add(id);
            else
            {
                failed.Add(label + " (" + spec.Display() + ")");
                Log.Warn("Shortcut " + spec + " for " + label + " is already in use by another program");
            }
        }

        public void Suspend() { UnregisterAll(); }

        private void UnregisterAll()
        {
            foreach (int id in registered) Native.UnregisterHotKey(Handle, id);
            registered.Clear();
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == Native.WM_HOTKEY)
            {
                SyntheticInput.Mark();
                Action<HotkeyAction> h = Pressed;
                if (h != null)
                {
                    try { h((HotkeyAction)m.WParam.ToInt32()); }
                    catch (Exception ex) { Log.Error("Hotkey handler: " + ex); }
                }
                return;
            }
            base.WndProc(ref m);
        }

        public void Dispose()
        {
            UnregisterAll();
            DestroyHandle();
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

namespace ScreenCycle
{
    internal enum IconState { Running, Paused, Stopped }

    internal enum Glyphs { Plus, More, Edit, Trash, Copy, Play, Up, Down, Globe, Apps, Window, Drag, Chevron, Minimize, Check, Folder, Stop }

    internal static class Icons
    {
        public static GraphicsPath Rounded(RectangleF r, float radius)
        {
            GraphicsPath p = new GraphicsPath();
            float d = Math.Min(radius * 2, Math.Min(r.Width, r.Height));
            if (d <= 0.5f) { p.AddRectangle(r); return p; }
            p.AddArc(r.X, r.Y, d, d, 180, 90);
            p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }

        public static void Smooth(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        }

        public static Bitmap App(int size, IconState state)
        {
            Bitmap bmp = new Bitmap(size, size, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(bmp))
            {
                Smooth(g);
                g.Clear(Color.Transparent);
                float s = size;
                Color back = Theme.Charcoal;
                using (GraphicsPath bg = Rounded(new RectangleF(0, 0, s, s), s * 0.22f))
                using (SolidBrush br = new SolidBrush(back))
                    g.FillPath(br, bg);
                DrawCycle(g, new RectangleF(0, 0, s, s), state == IconState.Stopped ? Theme.Grey : Theme.Orange);
                if (state == IconState.Paused)
                {
                    float bd = s * 0.46f;
                    RectangleF b = new RectangleF(s - bd, s - bd, bd, bd);
                    using (SolidBrush ob = new SolidBrush(Theme.Orange)) g.FillEllipse(ob, b);
                    float bw = bd * 0.14f, bh = bd * 0.44f;
                    float bx = b.X + bd / 2f, by = b.Y + (bd - bh) / 2f;
                    using (SolidBrush wb = new SolidBrush(Theme.Charcoal))
                    {
                        g.FillRectangle(wb, bx - bw * 1.5f, by, bw, bh);
                        g.FillRectangle(wb, bx + bw * 0.5f, by, bw, bh);
                    }
                }
            }
            return bmp;
        }

        public static void DrawCycle(Graphics g, RectangleF box, Color c)
        {
            float s = Math.Min(box.Width, box.Height);
            float cx = box.X + box.Width / 2f, cy = box.Y + box.Height / 2f;
            float r = s * 0.25f;
            float w = Math.Max(1.6f, s * 0.095f);
            using (Pen pen = new Pen(c, w))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Flat;
                RectangleF arc = new RectangleF(cx - r, cy - r, r * 2, r * 2);
                g.DrawArc(pen, arc, 200, 125);
                g.DrawArc(pen, arc, 20, 125);
            }
            Head(g, cx, cy, r, 325, s, c);
            Head(g, cx, cy, r, 145, s, c);
        }

        private static void Head(Graphics g, float cx, float cy, float r, float angleDeg, float s, Color c)
        {
            double a = angleDeg * Math.PI / 180.0;
            PointF tip = new PointF(cx + (float)(r * Math.Cos(a)), cy + (float)(r * Math.Sin(a)));
            double tx = -Math.Sin(a), ty = Math.Cos(a);
            double nx = Math.Cos(a), ny = Math.Sin(a);
            float len = Math.Max(2.5f, s * 0.16f);
            float half = Math.Max(2.2f, s * 0.13f);
            PointF front = new PointF(tip.X + (float)(tx * len * 0.75), tip.Y + (float)(ty * len * 0.75));
            PointF left = new PointF(tip.X + (float)(nx * half - tx * len * 0.25), tip.Y + (float)(ny * half - ty * len * 0.25));
            PointF right = new PointF(tip.X - (float)(nx * half + tx * len * 0.25), tip.Y - (float)(ny * half + ty * len * 0.25));
            using (SolidBrush br = new SolidBrush(c)) g.FillPolygon(br, new PointF[] { front, left, right });
        }

        public static Icon MakeIcon(int size, IconState state)
        {
            using (Bitmap bmp = App(size, state))
            {
                IntPtr h = bmp.GetHicon();
                try
                {
                    using (Icon tmp = Icon.FromHandle(h)) return (Icon)tmp.Clone();
                }
                finally { Native.DestroyIcon(h); }
            }
        }

        public static void WriteIco(string path)
        {
            int[] sizes = { 16, 20, 24, 32, 40, 48, 64, 128, 256 };
            List<byte[]> pngs = new List<byte[]>();
            foreach (int sz in sizes)
            {
                using (Bitmap b = App(sz, IconState.Running))
                using (MemoryStream ms = new MemoryStream())
                {
                    b.Save(ms, ImageFormat.Png);
                    pngs.Add(ms.ToArray());
                }
            }
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            using (FileStream fs = File.Create(path))
            using (BinaryWriter w = new BinaryWriter(fs))
            {
                w.Write((short)0); w.Write((short)1); w.Write((short)sizes.Length);
                int offset = 6 + 16 * sizes.Length;
                for (int i = 0; i < sizes.Length; i++)
                {
                    byte dim = (byte)(sizes[i] >= 256 ? 0 : sizes[i]);
                    w.Write(dim); w.Write(dim);
                    w.Write((byte)0); w.Write((byte)0);
                    w.Write((short)1); w.Write((short)32);
                    w.Write(pngs[i].Length);
                    w.Write(offset);
                    offset += pngs[i].Length;
                }
                foreach (byte[] p in pngs) w.Write(p);
            }
        }

        public static void DrawClose(Graphics g, RectangleF r, Color c, float width)
        {
            float d = r.Width * 0.22f;
            float cx = r.X + r.Width / 2f, cy = r.Y + r.Height / 2f;
            using (Pen pen = new Pen(c, width))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                g.DrawLine(pen, cx - d, cy - d, cx + d, cy + d);
                g.DrawLine(pen, cx + d, cy - d, cx - d, cy + d);
            }
        }

        public static void Draw(Graphics g, Glyphs glyph, RectangleF r, Color c, float stroke)
        {
            Smooth(g);
            float s = Math.Min(r.Width, r.Height);
            float x = r.X + (r.Width - s) / 2f, y = r.Y + (r.Height - s) / 2f;
            using (Pen pen = new Pen(c, stroke))
            using (SolidBrush br = new SolidBrush(c))
            {
                pen.StartCap = LineCap.Round;
                pen.EndCap = LineCap.Round;
                pen.LineJoin = LineJoin.Round;
                switch (glyph)
                {
                    case Glyphs.Plus:
                        g.DrawLine(pen, x + s * 0.5f, y + s * 0.2f, x + s * 0.5f, y + s * 0.8f);
                        g.DrawLine(pen, x + s * 0.2f, y + s * 0.5f, x + s * 0.8f, y + s * 0.5f);
                        break;
                    case Glyphs.Minimize:
                        g.DrawLine(pen, x + s * 0.28f, y + s * 0.5f, x + s * 0.72f, y + s * 0.5f);
                        break;
                    case Glyphs.More:
                        {
                            float d = s * 0.14f;
                            for (int i = 0; i < 3; i++) g.FillEllipse(br, x + s * (0.22f + 0.28f * i) - d / 2f, y + s * 0.5f - d / 2f, d, d);
                            break;
                        }
                    case Glyphs.Drag:
                        {
                            float d = s * 0.13f;
                            for (int i = 0; i < 2; i++)
                                for (int j = 0; j < 3; j++)
                                    g.FillEllipse(br, x + s * (0.38f + 0.24f * i) - d / 2f, y + s * (0.26f + 0.24f * j) - d / 2f, d, d);
                            break;
                        }
                    case Glyphs.Chevron:
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.28f, y + s * 0.4f), new PointF(x + s * 0.5f, y + s * 0.62f), new PointF(x + s * 0.72f, y + s * 0.4f) });
                        break;
                    case Glyphs.Up:
                        g.DrawLine(pen, x + s * 0.5f, y + s * 0.2f, x + s * 0.5f, y + s * 0.8f);
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.28f, y + s * 0.42f), new PointF(x + s * 0.5f, y + s * 0.2f), new PointF(x + s * 0.72f, y + s * 0.42f) });
                        break;
                    case Glyphs.Down:
                        g.DrawLine(pen, x + s * 0.5f, y + s * 0.2f, x + s * 0.5f, y + s * 0.8f);
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.28f, y + s * 0.58f), new PointF(x + s * 0.5f, y + s * 0.8f), new PointF(x + s * 0.72f, y + s * 0.58f) });
                        break;
                    case Glyphs.Check:
                        g.DrawLines(pen, new[] { new PointF(x + s * 0.2f, y + s * 0.52f), new PointF(x + s * 0.42f, y + s * 0.73f), new PointF(x + s * 0.8f, y + s * 0.3f) });
                        break;
                    case Glyphs.Play:
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddPolygon(new[] { new PointF(x + s * 0.3f, y + s * 0.2f), new PointF(x + s * 0.8f, y + s * 0.5f), new PointF(x + s * 0.3f, y + s * 0.8f) });
                            g.FillPath(br, p);
                            g.DrawPath(pen, p);
                        }
                        break;
                    case Glyphs.Stop:
                        using (GraphicsPath p = Rounded(new RectangleF(x + s * 0.25f, y + s * 0.25f, s * 0.5f, s * 0.5f), s * 0.08f)) g.FillPath(br, p);
                        break;
                    case Glyphs.Trash:
                        g.DrawLine(pen, x + s * 0.18f, y + s * 0.27f, x + s * 0.82f, y + s * 0.27f);
                        g.DrawLine(pen, x + s * 0.4f, y + s * 0.15f, x + s * 0.6f, y + s * 0.15f);
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddLine(x + s * 0.27f, y + s * 0.27f, x + s * 0.32f, y + s * 0.85f);
                            p.AddLine(x + s * 0.32f, y + s * 0.85f, x + s * 0.68f, y + s * 0.85f);
                            p.AddLine(x + s * 0.68f, y + s * 0.85f, x + s * 0.73f, y + s * 0.27f);
                            g.DrawPath(pen, p);
                        }
                        break;
                    case Glyphs.Edit:
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddPolygon(new[] { new PointF(x + s * 0.2f, y + s * 0.8f), new PointF(x + s * 0.24f, y + s * 0.62f), new PointF(x + s * 0.64f, y + s * 0.22f), new PointF(x + s * 0.78f, y + s * 0.36f), new PointF(x + s * 0.38f, y + s * 0.76f) });
                            g.DrawPath(pen, p);
                        }
                        g.DrawLine(pen, x + s * 0.56f, y + s * 0.3f, x + s * 0.7f, y + s * 0.44f);
                        break;
                    case Glyphs.Copy:
                        using (GraphicsPath p = Rounded(new RectangleF(x + s * 0.34f, y + s * 0.34f, s * 0.48f, s * 0.48f), s * 0.08f)) g.DrawPath(pen, p);
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddLine(x + s * 0.22f, y + s * 0.62f, x + s * 0.18f, y + s * 0.62f);
                            p.AddLine(x + s * 0.18f, y + s * 0.62f, x + s * 0.18f, y + s * 0.18f);
                            p.AddLine(x + s * 0.18f, y + s * 0.18f, x + s * 0.62f, y + s * 0.18f);
                            p.AddLine(x + s * 0.62f, y + s * 0.18f, x + s * 0.62f, y + s * 0.22f);
                            g.DrawPath(pen, p);
                        }
                        break;
                    case Glyphs.Globe:
                        g.DrawEllipse(pen, x + s * 0.15f, y + s * 0.15f, s * 0.7f, s * 0.7f);
                        g.DrawEllipse(pen, x + s * 0.34f, y + s * 0.15f, s * 0.32f, s * 0.7f);
                        g.DrawLine(pen, x + s * 0.16f, y + s * 0.5f, x + s * 0.84f, y + s * 0.5f);
                        break;
                    case Glyphs.Apps:
                        for (int i = 0; i < 2; i++)
                            for (int j = 0; j < 2; j++)
                                using (GraphicsPath p = Rounded(new RectangleF(x + s * (0.17f + 0.36f * i), y + s * (0.17f + 0.36f * j), s * 0.3f, s * 0.3f), s * 0.07f))
                                    g.DrawPath(pen, p);
                        break;
                    case Glyphs.Window:
                        using (GraphicsPath p = Rounded(new RectangleF(x + s * 0.13f, y + s * 0.2f, s * 0.74f, s * 0.6f), s * 0.09f)) g.DrawPath(pen, p);
                        g.DrawLine(pen, x + s * 0.14f, y + s * 0.37f, x + s * 0.86f, y + s * 0.37f);
                        break;
                    case Glyphs.Folder:
                        using (GraphicsPath p = new GraphicsPath())
                        {
                            p.AddLine(x + s * 0.12f, y + s * 0.78f, x + s * 0.12f, y + s * 0.24f);
                            p.AddLine(x + s * 0.12f, y + s * 0.24f, x + s * 0.4f, y + s * 0.24f);
                            p.AddLine(x + s * 0.4f, y + s * 0.24f, x + s * 0.48f, y + s * 0.33f);
                            p.AddLine(x + s * 0.48f, y + s * 0.33f, x + s * 0.88f, y + s * 0.33f);
                            p.AddLine(x + s * 0.88f, y + s * 0.33f, x + s * 0.88f, y + s * 0.78f);
                            p.CloseFigure();
                            g.DrawPath(pen, p);
                        }
                        break;
                }
            }
        }

        public static Glyphs KindGlyph(ItemKind k)
        {
            return k == ItemKind.Website ? Glyphs.Globe : k == ItemKind.Application ? Glyphs.Apps : Glyphs.Window;
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Management;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal static class Install
    {
        private static string KeyName { get { return Program.Test ? "ScreenCycle-Test" : "ScreenCycle"; } }
        private static string UninstallKey { get { return @"Software\Microsoft\Windows\CurrentVersion\Uninstall\" + KeyName; } }

        public static string DefaultTarget
        {
            get
            {
                string env = Environment.GetEnvironmentVariable("SCREENCYCLE_INSTALL");
                if (!string.IsNullOrEmpty(env)) return env;
                return Path.Combine(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs"), "ScreenCycle");
            }
        }

        private static string FlagPath { get { return Path.Combine(Program.LocalDir, "install.ini"); } }
        public static string IconPath { get { return Path.Combine(Program.LocalDir, "ScreenCycle.ico"); } }

        private static string Folder(Environment.SpecialFolder f, string test)
        {
            if (!Program.Test) return Environment.GetFolderPath(f);
            string dir = Path.Combine(Program.DataDir, test);
            Directory.CreateDirectory(dir);
            return dir;
        }

        public static string DesktopPath { get { return Path.Combine(Folder(Environment.SpecialFolder.DesktopDirectory, "test-desktop"), "ScreenCycle.lnk"); } }
        public static string StartMenuPath { get { return Path.Combine(Folder(Environment.SpecialFolder.Programs, "test-menu"), "ScreenCycle.lnk"); } }

        public static string InstalledFolder
        {
            get
            {
                try
                {
                    using (RegistryKey k = Registry.CurrentUser.OpenSubKey(UninstallKey))
                    {
                        string loc = k == null ? null : k.GetValue("InstallLocation") as string;
                        if (!string.IsNullOrEmpty(loc) && Directory.Exists(loc)) return loc;
                    }
                }
                catch { }
                return null;
            }
        }

        private static bool Same(string a, string b)
        {
            if (a == null || b == null) return false;
            try { return string.Equals(Path.GetFullPath(a).TrimEnd('\\'), Path.GetFullPath(b).TrimEnd('\\'), StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }

        public static bool IsInstalledCopy { get { return Same(Program.AppRoot, InstalledFolder); } }

        public static bool NeedsWelcome { get { return !IsInstalledCopy && !File.Exists(FlagPath); } }

        public static void MarkAsked()
        {
            try
            {
                Directory.CreateDirectory(Program.LocalDir);
                File.WriteAllText(FlagPath, "asked=" + DateTime.Now.ToString("o") + Environment.NewLine + "script=" + (Program.Script ?? "") + Environment.NewLine);
            }
            catch (Exception ex) { Log.Warn("Install flag: " + ex.Message); }
        }

        public static string CopyTo(string target)
        {
            if (Same(target, Program.AppRoot)) return Program.Script;
            string src = Program.AppRoot;
            Directory.CreateDirectory(Path.Combine(target, "app"));
            File.Copy(Path.Combine(src, "ScreenCycle.cmd"), Path.Combine(target, "ScreenCycle.cmd"), true);
            File.Copy(Program.Script, Path.Combine(Path.Combine(target, "app"), "ScreenCycle.ps1"), true);
            CopyDir(Path.Combine(src, "assets"), Path.Combine(target, "assets"), true);
            Directory.CreateDirectory(Path.Combine(target, "data"));
            string dst = Path.Combine(Path.Combine(target, "data"), "settings.json");
            if (File.Exists(AppConfig.FilePath) && !File.Exists(dst)) File.Copy(AppConfig.FilePath, dst);
            ClearWebMark(target);
            Log.Info("Installed to " + target);
            return Path.Combine(Path.Combine(target, "app"), "ScreenCycle.ps1");
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] private static extern bool DeleteFileW(string path);

        private static void ClearWebMark(string dir)
        {
            try
            {
                foreach (string f in Directory.GetFiles(dir, "*", SearchOption.AllDirectories)) DeleteFileW(f + ":Zone.Identifier");
            }
            catch (Exception ex) { Log.Warn("Web mark: " + ex.Message); }
        }

        private static void CopyDir(string from, string to, bool overwrite)
        {
            if (!Directory.Exists(from)) return;
            Directory.CreateDirectory(to);
            foreach (string f in Directory.GetFiles(from))
            {
                string name = Path.GetFileName(f);
                if (name.EndsWith(".tmp")) continue;
                string d = Path.Combine(to, name);
                if (overwrite || !File.Exists(d)) File.Copy(f, d, true);
            }
            foreach (string d in Directory.GetDirectories(from)) CopyDir(d, Path.Combine(to, Path.GetFileName(d)), overwrite);
        }

        public static void Register(string target, string script)
        {
            try
            {
                RefreshIcon();
                string ico = Path.Combine(Path.Combine(target, "assets"), "icon.ico");
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(UninstallKey))
                {
                    k.SetValue("DisplayName", Program.Test ? "ScreenCycle (test)" : "ScreenCycle");
                    k.SetValue("DisplayVersion", Program.Version);
                    k.SetValue("Publisher", "NovaFox");
                    k.SetValue("DisplayIcon", File.Exists(ico) ? ico : IconPath);
                    k.SetValue("InstallLocation", target);
                    k.SetValue("UninstallString", "\"" + Program.LauncherExe + "\" " + Program.ArgsFor(script) + " --uninstall");
                    k.SetValue("NoModify", 1, RegistryValueKind.DWord);
                    k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                    k.SetValue("EstimatedSize", 1024, RegistryValueKind.DWord);
                }
                Log.Info("Registered in Apps");
            }
            catch (Exception ex) { Log.Warn("Register: " + ex.Message); }
        }

        public static void Shortcuts(bool desktop, bool startMenu, string script, string root)
        {
            if (desktop) Create(DesktopPath, script, root); else Remove(DesktopPath);
            if (startMenu) Create(StartMenuPath, script, root); else Remove(StartMenuPath);
        }

        public static void SetShortcut(bool desktop, bool on)
        {
            string lnk = desktop ? DesktopPath : StartMenuPath;
            try
            {
                if (on) Create(lnk, Program.Script, Program.AppRoot);
                else Remove(lnk);
            }
            catch (Exception ex) { Log.Error("Shortcut " + lnk + ": " + ex.Message); }
        }

        public static void RefreshIcon()
        {
            try { Icons.WriteIco(IconPath); }
            catch (Exception ex) { Log.Warn("Icon: " + ex.Message); }
        }

        public static void Launch(string script)
        {
            Spawn("\"" + Program.LauncherExe + "\" " + Program.ArgsFor(script) + " --wait --settings", Path.GetDirectoryName(Path.GetDirectoryName(script)));
            Log.Info("Started installed copy: " + script);
        }

        private static void Spawn(string commandLine, string dir)
        {
            try
            {
                using (ManagementClass mc = new ManagementClass("Win32_Process"))
                {
                    object[] a = { commandLine, dir, null, null };
                    mc.InvokeMethod("Create", a);
                    return;
                }
            }
            catch (Exception ex) { Log.Warn("WMI start: " + ex.Message); }
            ProcessStartInfo psi = new ProcessStartInfo("cmd.exe", "/c start \"\" " + commandLine);
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.WorkingDirectory = dir;
            Process.Start(psi);
        }

        public static void Uninstall()
        {
            string folder = InstalledFolder;
            try { Remove(DesktopPath); } catch (Exception ex) { Log.Warn(ex.Message); }
            try { Remove(StartMenuPath); } catch (Exception ex) { Log.Warn(ex.Message); }
            Startup.Remove();
            try { Registry.CurrentUser.DeleteSubKeyTree(UninstallKey, false); } catch (Exception ex) { Log.Warn(ex.Message); }
            Log.Info("Uninstalled" + (folder != null ? " from " + folder : ""));
            List<string> targets = new List<string>();
            if (folder != null) targets.Add(folder);
            targets.Add(Program.LocalDir);
            StringBuilder list = new StringBuilder();
            foreach (string t in targets) list.Append(list.Length > 0 ? "," : "").Append("'").Append(t.Replace("'", "''")).Append("'");
            string cmd = "$p = " + Process.GetCurrentProcess().Id + "; try { Wait-Process -Id $p -Timeout 60 -ErrorAction SilentlyContinue } catch { }; Start-Sleep -Milliseconds 800; " +
                         "foreach ($f in @(" + list + ")) { for ($i = 0; $i -lt 20 -and (Test-Path -LiteralPath $f); $i++) { Remove-Item -LiteralPath $f -Recurse -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 500 } }";
            string encoded = Convert.ToBase64String(Encoding.Unicode.GetBytes(cmd));
            Spawn("\"" + Program.LauncherExe + "\" --headless \"" + Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe") +
                  "\" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -EncodedCommand " + encoded, Path.GetTempPath());
        }

        private static void Remove(string lnk)
        {
            if (!File.Exists(lnk)) return;
            File.Delete(lnk);
            Log.Info("Shortcut removed: " + lnk);
        }

        private static void Create(string lnk, string script, string root)
        {
            Directory.CreateDirectory(Program.LocalDir);
            RefreshIcon();
            Directory.CreateDirectory(Path.GetDirectoryName(lnk));
            Type t = Type.GetTypeFromProgID("WScript.Shell");
            object shell = Activator.CreateInstance(t);
            try
            {
                object sc = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { lnk });
                Type st = sc.GetType();
                st.InvokeMember("TargetPath", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "explorer.exe") : Program.LauncherExe });
                st.InvokeMember("Arguments", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? "shell:AppsFolder\\" + Program.PackageFamily + "!ScreenCycle" : Program.ArgsFor(script) });
                st.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? Program.DataDir : root });
                st.InvokeMember("Description", BindingFlags.SetProperty, null, sc, new object[] { "ScreenCycle" });
                st.InvokeMember("WindowStyle", BindingFlags.SetProperty, null, sc, new object[] { Program.Packaged ? 1 : 7 });
                st.InvokeMember("IconLocation", BindingFlags.SetProperty, null, sc, new object[] { IconPath + ",0" });
                st.InvokeMember("Save", BindingFlags.InvokeMethod, null, sc, null);
                Marshal.FinalReleaseComObject(sc);
            }
            finally { Marshal.FinalReleaseComObject(shell); }
            Log.Info("Shortcut created: " + lnk);
        }

        public static void WriteStoreImages(string dir)
        {
            Directory.CreateDirectory(dir);
            Tile(dir, "StoreLogo.png", 50, 50, 1f);
            Tile(dir, "Square44x44Logo.png", 44, 44, 1f);
            foreach (int s in new[] { 16, 20, 24, 30, 32, 36, 40, 48, 60, 64, 72, 80, 96, 256 })
            {
                Tile(dir, "Square44x44Logo.targetsize-" + s + ".png", s, s, 1f);
                Tile(dir, "Square44x44Logo.targetsize-" + s + "_altform-unplated.png", s, s, 1f);
                Tile(dir, "Square44x44Logo.targetsize-" + s + "_altform-lightunplated.png", s, s, 1f);
            }
            Tile(dir, "SmallTile.png", 71, 71, 0.8f);
            Tile(dir, "Square150x150Logo.png", 150, 150, 0.66f);
            Tile(dir, "Wide310x150Logo.png", 310, 150, 0.66f);
            Tile(dir, "LargeTile.png", 310, 310, 0.66f);
            Tile(dir, "SplashScreen.png", 620, 300, 0.5f);
        }

        private static void Tile(string dir, string name, int w, int h, float part)
        {
            int s = (int)Math.Round(Math.Min(w, h) * part);
            using (Bitmap b = new Bitmap(w, h, PixelFormat.Format32bppArgb))
            using (Graphics g = Graphics.FromImage(b))
            using (Bitmap icon = Icons.App(s, IconState.Running))
            {
                g.Clear(Color.Transparent);
                Icons.Smooth(g);
                g.DrawImage(icon, (w - s) / 2, (h - s) / 2, s, s);
                b.Save(Path.Combine(dir, name), ImageFormat.Png);
            }
        }

        public static void WriteAssets(string dir)
        {
            Directory.CreateDirectory(dir);
            using (Bitmap b = Icons.App(512, IconState.Running)) b.Save(Path.Combine(dir, "logo.png"), ImageFormat.Png);
            Icons.WriteIco(Path.Combine(dir, "icon.ico"));
            File.WriteAllText(Path.Combine(dir, "icon.svg"), Svg(), new UTF8Encoding(false));
        }

        private static string Svg()
        {
            StringBuilder sb = new StringBuilder();
            sb.Append("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"512\" height=\"512\" viewBox=\"0 0 512 512\">");
            sb.Append("<rect width=\"512\" height=\"512\" rx=\"112.64\" fill=\"#20252B\"/>");
            double cx = 256, cy = 256, r = 128, w = 48.64;
            Func<double, double> X = delegate(double a) { return cx + r * Math.Cos(a * Math.PI / 180); };
            Func<double, double> Y = delegate(double a) { return cy + r * Math.Sin(a * Math.PI / 180); };
            string f = "0.##";
            System.Globalization.CultureInfo ci = System.Globalization.CultureInfo.InvariantCulture;
            foreach (double start in new double[] { 200, 20 })
            {
                double end = start + 125;
                sb.Append("<path d=\"M" + X(start).ToString(f, ci) + " " + Y(start).ToString(f, ci) + " A" + r + " " + r + " 0 0 1 " + X(end).ToString(f, ci) + " " + Y(end).ToString(f, ci) +
                          "\" fill=\"none\" stroke=\"#F28C28\" stroke-width=\"" + w.ToString(f, ci) + "\" stroke-linecap=\"round\"/>");
                double a = end * Math.PI / 180;
                double tx = -Math.Sin(a), ty = Math.Cos(a), nx = Math.Cos(a), ny = Math.Sin(a);
                double len = 512 * 0.16, half = 512 * 0.13;
                double px = X(end), py = Y(end);
                double fx = px + tx * len * 0.75, fy = py + ty * len * 0.75;
                double lx = px + nx * half - tx * len * 0.25, ly = py + ny * half - ty * len * 0.25;
                double rx = px - nx * half - tx * len * 0.25, ry = py - ny * half - ty * len * 0.25;
                sb.Append("<path d=\"M" + fx.ToString(f, ci) + " " + fy.ToString(f, ci) + " L" + lx.ToString(f, ci) + " " + ly.ToString(f, ci) + " L" + rx.ToString(f, ci) + " " + ry.ToString(f, ci) + " Z\" fill=\"#F28C28\"/>");
            }
            sb.Append("</svg>");
            return sb.ToString();
        }
    }

    internal sealed class WelcomeForm : DialogShell
    {
        private readonly AppConfig cfg;
        private readonly float sc;
        private OptionRow installRow, hereRow;
        private Label pathLabel;
        private PillButton change, go;
        private Toggle desktop, startMenu, startup;
        private string target = Install.DefaultTarget;
        private bool install = true;
        public string InstalledScript;

        public static DialogResult Ask(AppConfig cfg, out string installed)
        {
            using (WelcomeForm f = new WelcomeForm(cfg))
            {
                f.StartPosition = FormStartPosition.CenterScreen;
                f.ShowInTaskbar = true;
                DialogResult r = f.ShowDialog();
                installed = f.InstalledScript;
                return r;
            }
        }

        public WelcomeForm(AppConfig cfg)
        {
            this.cfg = cfg;
            sc = Native.ScaleAtCursor();
            Text = "ScreenCycle";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), IconState.Running);
            BackColor = Theme.P.Bg;
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private void Build()
        {
            Palette p = Theme.P;
            int w = D(560), pad = D(28), cw = w - 2 * pad;
            ImageBox logo = new ImageBox(sc, Icons.App(D(60), IconState.Running));
            logo.Location = new Point(pad, D(28));
            Controls.Add(logo);
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(w - D(15) - close.Width, D(15));
            close.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(close);
            Label title = Ui.Text(L.T("wTitle"), Fonts.Head(22f * sc), p.Text, p.Bg);
            Label sub = Ui.Text(L.T("wSub"), Fonts.Body(14f * sc), p.Muted, p.Bg);
            int tx = logo.Right + D(18);
            int block = title.PreferredHeight + D(2) + sub.PreferredHeight;
            title.Location = new Point(tx, logo.Top + (logo.Height - block) / 2);
            sub.Location = new Point(tx + D(1), title.Top + title.PreferredHeight + D(2));
            Controls.Add(title);
            Controls.Add(sub);

            installRow = new OptionRow(sc, L.T("wInstall"), L.T("wInstallText"), true);
            installRow.Bounds = new Rectangle(pad, logo.Bottom + D(26), cw, D(122));
            installRow.Click += delegate { Pick(true); };
            Controls.Add(installRow);
            pathLabel = Ui.Text(target, Fonts.Body(12.5f * sc), p.Text, p.Surface);
            pathLabel.AutoSize = false;
            pathLabel.AutoEllipsis = true;
            change = new PillButton(sc, L.T("change"), false, delegate { ChangeTarget(); }, 34);
            change.Location = new Point(cw - D(16) - change.Width, D(74));
            pathLabel.Bounds = new Rectangle(D(50), change.Top + (change.Height - D(20)) / 2, change.Left - D(62), D(20));
            pathLabel.Click += delegate { Pick(true); };
            installRow.Controls.Add(pathLabel);
            installRow.Controls.Add(change);

            hereRow = new OptionRow(sc, L.T("wHere"), L.T("wHereText"), false);
            hereRow.Bounds = new Rectangle(pad, installRow.Bottom + D(10), cw, D(74));
            hereRow.Click += delegate { Pick(false); };
            Controls.Add(hereRow);

            Card card = new Card(sc);
            int row = D(54);
            card.Bounds = new Rectangle(pad, hereRow.Bottom + D(18), cw, row * 3);
            desktop = new Toggle(sc, true);
            startMenu = new Toggle(sc, true);
            startup = new Toggle(sc, cfg.StartWithWindows);
            string[] keys = { "wDesktop", "wStartMenu", "startup" };
            Toggle[] toggles = { desktop, startMenu, startup };
            for (int i = 0; i < 3; i++)
            {
                if (i > 0) card.Dividers.Add(row * i);
                Label t = Ui.Text(L.T(keys[i]), Fonts.Strong(14f * sc), p.Text, p.Surface);
                t.Location = new Point(D(20), row * i + (row - t.PreferredHeight) / 2);
                toggles[i].Location = new Point(cw - D(20) - toggles[i].Width, row * i + (row - toggles[i].Height) / 2);
                card.Controls.Add(t);
                card.Controls.Add(toggles[i]);
            }
            Controls.Add(card);

            go = new PillButton(sc, L.T("wContinue"), true, delegate { Confirm(); }, 44);
            go.Location = new Point(pad + cw - go.Width, card.Bottom + D(24));
            Controls.Add(go);
            Label version = Ui.Text(L.F("versionLabel", Program.Version), Fonts.Body(13f * sc), p.Muted, p.Bg);
            version.Location = new Point(pad + D(2), go.Top + (go.Height - version.PreferredHeight) / 2);
            Controls.Add(version);
            ClientSize = new Size(w, go.Bottom + D(26));
            ActiveControl = go;
        }

        private void Pick(bool inst)
        {
            install = inst;
            installRow.Selected = inst;
            hereRow.Selected = !inst;
            installRow.Sync();
            hereRow.Sync();
            change.Enabled = inst;
            change.Invalidate();
            pathLabel.ForeColor = inst ? Theme.P.Text : Theme.P.Faint;
            string text = L.T(inst ? "wContinue" : "wStart");
            if (go.Text != text)
            {
                int right = go.Right;
                Control parent = go.Parent;
                PillButton n = new PillButton(sc, text, true, delegate { Confirm(); }, 44);
                n.Location = new Point(right - n.Width, go.Top);
                parent.Controls.Remove(go);
                go.Dispose();
                go = n;
                parent.Controls.Add(go);
                ActiveControl = go;
            }
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            Pick(true);
            Activate();
        }

        private void ChangeTarget()
        {
            using (FolderBrowserDialog d = new FolderBrowserDialog())
            {
                d.Description = L.T("pickInstall");
                d.SelectedPath = Directory.Exists(Path.GetDirectoryName(target)) ? Path.GetDirectoryName(target) : "";
                if (d.ShowDialog(this) != DialogResult.OK) return;
                target = Path.GetFileName(d.SelectedPath).Equals("ScreenCycle", StringComparison.OrdinalIgnoreCase) ? d.SelectedPath : Path.Combine(d.SelectedPath, "ScreenCycle");
                pathLabel.Text = target;
                Pick(true);
            }
        }

        private void Confirm()
        {
            try
            {
                cfg.StartWithWindows = startup.Checked;
                cfg.Save();
                if (install)
                {
                    string script = Install.CopyTo(target);
                    Install.Register(target, script);
                    Install.Shortcuts(desktop.Checked, startMenu.Checked, script, target);
                    InstalledScript = Same(script, Program.Script) ? null : script;
                }
                else Install.Shortcuts(desktop.Checked, startMenu.Checked, Program.Script, Program.AppRoot);
                Install.MarkAsked();
                DialogResult = DialogResult.OK;
                Close();
            }
            catch (Exception ex)
            {
                Log.Error("Install: " + ex);
                Dialogs.Info(this, L.T("installTitle"), L.T("wError"));
            }
        }

        private static bool Same(string a, string b)
        {
            try { return string.Equals(Path.GetFullPath(a), Path.GetFullPath(b), StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal sealed class ItemEditorForm : DialogShell
    {
        public RotationItem Result { get; private set; }
        private readonly RotationItem item;
        private readonly bool isNew;
        private readonly float sc;
        private const int W = 640;
        private static readonly BrowserKind[] BrowserOrder = { BrowserKind.Auto, BrowserKind.Edge, BrowserKind.Chrome, BrowserKind.Firefox, BrowserKind.Brave, BrowserKind.Default };

        private Segmented kind;
        private TextField name, url, path, args, appTitle, winTitle, winProc;
        private Choice browser, profile, mode, crop;
        private NumberField duration, cropPx;
        private Toggle refresh, enabled;
        private Label match;
        private readonly List<string> profileIds = new List<string>();
        private bool collecting;

        public ItemEditorForm(RotationItem source, bool isNew)
        {
            item = source.Clone();
            this.isNew = isNew;
            sc = Native.ScaleAtCursor();
            Text = "ScreenCycle";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), IconState.Running);
            StartPosition = FormStartPosition.CenterParent;
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private void Rebuild()
        {
            if (collecting) return;
            Collect();
            BeginInvoke((Action)Build);
        }

        private void Build()
        {
            SuspendLayout();
            Control[] old = new Control[Controls.Count];
            Controls.CopyTo(old, 0);
            Controls.Clear();
            foreach (Control c in old) c.Dispose();
            name = url = path = args = appTitle = winTitle = winProc = null;
            browser = profile = mode = crop = null;
            cropPx = null;
            match = null;

            Palette p = Theme.P;
            BackColor = p.Bg;
            int w = D(W), pad = D(28), cw = w - 2 * pad, gap = D(16), half = (cw - gap) / 2;

            Label title = Ui.Text(L.T(isNew ? "edAdd" : "edEdit"), Fonts.Head(20f * sc), p.Text, p.Bg);
            title.Location = new Point(pad, D(24));
            Controls.Add(title);
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(w - D(15) - close.Width, D(15));
            close.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(close);
            int y = title.Bottom + D(20);

            kind = new Segmented(sc, new[] { L.T("kindWebsite"), L.T("kindApp"), L.T("kindWindow") }, (int)item.Kind);
            kind.Location = new Point(pad, y);
            kind.Changed += delegate { Rebuild(); };
            Controls.Add(kind);
            y = kind.Bottom + D(18);

            name = new TextField(sc, item.Name, cw);
            y = Field(L.T("fName"), L.T("fNameHint"), name, pad, y);

            if (item.Kind == ItemKind.Website)
            {
                url = new TextField(sc, item.Url, cw);
                y = Field(L.T("fUrl"), null, url, pad, y);
                string[] names = new string[BrowserOrder.Length];
                for (int i = 0; i < names.Length; i++) names[i] = Browsers.Describe(BrowserOrder[i]);
                bool showProfile = item.Browser != BrowserKind.Default;
                browser = new Choice(sc, names, Math.Max(0, Array.IndexOf(BrowserOrder, item.Browser)), showProfile ? half : cw);
                browser.Changed += delegate { Rebuild(); };
                int y1 = Field(L.T("fBrowser"), null, browser, pad, y);
                if (showProfile)
                {
                    profile = new Choice(sc, Profiles(), Math.Max(0, profileIds.IndexOf(item.BrowserProfile ?? "")), half);
                    profile.Changed += delegate { Rebuild(); };
                    Field(L.T("fProfile"), null, profile, pad + half + gap, y);
                }
                y = y1 - D(6);
                y = Hint(BrowserHint(), pad, y, cw) + D(16);
            }
            else if (item.Kind == ItemKind.Application)
            {
                PillButton fromWin = new PillButton(sc, L.T("fFromApp"), false, delegate { PickRunning(true); });
                PillButton browse = new PillButton(sc, L.T("browse"), false, delegate { BrowseProgram(); });
                path = new TextField(sc, item.Path, cw - browse.Width - fromWin.Width - D(16));
                int top = y;
                y = Field(L.T("fPath"), null, path, pad, y);
                browse.Location = new Point(path.Right + D(8), path.Top);
                fromWin.Location = new Point(browse.Right + D(8), path.Top);
                Controls.Add(browse);
                Controls.Add(fromWin);
                args = new TextField(sc, item.Arguments, half);
                appTitle = new TextField(sc, item.TitleContains, half);
                top = y;
                y = Field(L.T("fArgs"), null, args, pad, top);
                Field(L.T("fTitleHas"), null, appTitle, pad + half + gap, top);
                y = Hint(L.T("fAppHint"), pad, y - D(6), cw) + D(16);
            }
            else
            {
                winTitle = new TextField(sc, item.TitleContains, half);
                winProc = new TextField(sc, item.ProcessName, half);
                int top = y;
                y = Field(L.T("fTitleHas"), null, winTitle, pad, top);
                Field(L.T("fProcess"), null, winProc, pad + half + gap, top);
                winTitle.Changed += delegate { UpdateMatch(); };
                winProc.Changed += delegate { UpdateMatch(); };
                PillButton pick = new PillButton(sc, L.T("fPick"), false, delegate { PickRunning(false); }, 34, Glyphs.Window);
                pick.Location = new Point(pad, y - D(4));
                Controls.Add(pick);
                match = Ui.Text("", Fonts.Body(13f * sc), p.Muted, p.Bg);
                match.AutoSize = false;
                match.AutoEllipsis = true;
                match.Bounds = new Rectangle(pick.Right + D(14), pick.Top, cw - pick.Width - D(14), pick.Height);
                match.TextAlign = ContentAlignment.MiddleLeft;
                Controls.Add(match);
                UpdateMatch();
                y = pick.Bottom + D(20);
            }

            Divider(pad, y, cw);
            y += D(20);

            duration = new NumberField(sc, 1, 86400, item.DurationSeconds, L.T("unitSeconds"), D(140));
            int dy = Field(L.T("fShowFor"), null, duration, pad, y);
            mode = new Choice(sc, new[] { L.T("modeFull"), L.T("modeMax"), L.T("modeAsIs") }, (int)item.Mode, D(190));
            mode.Changed += delegate { Rebuild(); };
            Field(L.T("fDisplay"), null, mode, duration.Right + gap, y);
            if (item.Mode == WindowMode.Fullscreen)
            {
                int ci = item.TitleBarCrop < 0 ? 1 : item.TitleBarCrop == 0 ? 0 : 2;
                int left = mode.Right + gap;
                int rest = pad + cw - left;
                cropPx = ci == 2 ? new NumberField(sc, 1, 400, item.TitleBarCrop > 0 ? item.TitleBarCrop : 40, "px", D(96)) : null;
                crop = new Choice(sc, new[] { L.T("cropAuto"), L.T("cropKeep"), L.T("cropCut") }, ci, cropPx == null ? rest : rest - cropPx.Width - D(8));
                crop.Changed += delegate { Rebuild(); };
                Field(L.T("fTitleBar"), null, crop, left, y);
                if (cropPx != null)
                {
                    cropPx.Location = new Point(crop.Right + D(8), crop.Top);
                    Controls.Add(cropPx);
                }
            }
            y = dy + D(2);

            refresh = new Toggle(sc, item.RefreshOnShow);
            enabled = new Toggle(sc, item.Enabled);
            ToggleLine(refresh, L.T("fRefresh"), pad, y);
            ToggleLine(enabled, L.T("fInclude"), pad + half + gap, y);
            y += refresh.Height + D(26);

            PillButton save = new PillButton(sc, L.T("save"), true, delegate { Accept(); });
            save.Location = new Point(pad + cw - save.Width, y);
            Controls.Add(save);
            PillButton cancel = new PillButton(sc, L.T("cancel"), false, delegate { DialogResult = DialogResult.Cancel; Close(); });
            cancel.Location = new Point(save.Left - D(10) - cancel.Width, y);
            Controls.Add(cancel);
            ClientSize = new Size(w, save.Bottom + D(24));
            ResumeLayout();
            if (IsHandleCreated) Frame.Apply(Handle);
            ActiveControl = null;
        }

        private int Field(string label, string hint, Control c, int x, int y)
        {
            Palette p = Theme.P;
            Label l = Ui.Text(label, Fonts.Strong(13.5f * sc), p.Text, p.Bg);
            l.Location = new Point(x, y);
            Controls.Add(l);
            if (hint != null)
            {
                Label h = Ui.Text(hint, Fonts.Body(12.5f * sc), p.Faint, p.Bg);
                h.Location = new Point(l.Right + D(8), y + l.PreferredHeight - h.PreferredHeight);
                Controls.Add(h);
            }
            c.Location = new Point(x, y + l.PreferredHeight + D(6));
            Controls.Add(c);
            return c.Bottom + D(16);
        }

        private int Hint(string text, int x, int y, int width)
        {
            Label h = Ui.Wrap(text, Fonts.Body(13f * sc), Theme.P.Muted, Theme.P.Bg, width);
            h.Location = new Point(x, y);
            Controls.Add(h);
            return h.Top + h.PreferredHeight;
        }

        private void Divider(int x, int y, int width)
        {
            Panel line = new Panel();
            line.BackColor = Theme.P.Border;
            line.Bounds = new Rectangle(x, y, width, Math.Max(1, (int)Math.Floor(sc)));
            Controls.Add(line);
        }

        private void ToggleLine(Toggle t, string text, int x, int y)
        {
            t.Location = new Point(x - D(3), y);
            Controls.Add(t);
            Label l = Ui.Text(text, Fonts.Body(14f * sc), Theme.P.Text, Theme.P.Bg);
            l.Location = new Point(t.Right + D(8), y + (t.Height - l.PreferredHeight) / 2);
            l.Cursor = Cursors.Hand;
            l.Click += delegate { t.Checked = !t.Checked; };
            Controls.Add(l);
        }

        private string[] Profiles()
        {
            profileIds.Clear();
            List<string> names = new List<string>();
            names.Add(L.T("profSeparate"));
            profileIds.Add("");
            BrowserKind real = Browsers.Resolve(item.Browser);
            if (real != BrowserKind.Default)
            {
                foreach (BrowserProfileInfo bp in Browsers.ListProfiles(real))
                {
                    names.Add(L.F("profMine", bp.Label));
                    profileIds.Add(bp.Id);
                }
            }
            string want = item.BrowserProfile ?? "";
            if (want.Length > 0 && profileIds.IndexOf(want) < 0)
            {
                names.Add(L.F("profMissing", want));
                profileIds.Add(want);
            }
            return names.ToArray();
        }

        private string BrowserHint()
        {
            BrowserKind b = item.Browser;
            BrowserKind real = Browsers.Resolve(b);
            if (b != BrowserKind.Default && !string.IsNullOrEmpty(item.BrowserProfile)) return L.F("brHintProfile", Browsers.Pretty(real));
            if (b == BrowserKind.Default) return L.T("brHintDefault");
            if (Browsers.Find(b) == null && b != BrowserKind.Auto) return L.T("brHintMissing");
            return L.T("brHintKiosk");
        }

        private void Collect()
        {
            collecting = true;
            try
            {
                item.Kind = (ItemKind)kind.SelectedIndex;
                item.Name = name.Value;
                if (url != null) item.Url = url.Value;
                if (browser != null)
                {
                    BrowserKind b = BrowserOrder[browser.SelectedIndex];
                    if (b != item.Browser) item.BrowserProfile = "";
                    else if (profile != null && profile.SelectedIndex < profileIds.Count) item.BrowserProfile = profileIds[profile.SelectedIndex];
                    item.Browser = b;
                }
                if (path != null) item.Path = path.Value;
                if (args != null) item.Arguments = args.Value;
                if (appTitle != null) item.TitleContains = appTitle.Value;
                if (winTitle != null) item.TitleContains = winTitle.Value;
                if (winProc != null) item.ProcessName = winProc.Value;
                item.DurationSeconds = duration.Number;
                item.Mode = (WindowMode)mode.SelectedIndex;
                if (crop != null)
                {
                    int ci = crop.SelectedIndex;
                    item.TitleBarCrop = ci == 1 ? -1 : ci == 0 ? 0 : (cropPx != null ? cropPx.Number : 40);
                }
                item.RefreshOnShow = refresh.Checked;
                item.Enabled = enabled.Checked;
            }
            finally { collecting = false; }
        }

        private void UpdateMatch()
        {
            if (match == null) return;
            Palette p = Theme.P;
            RotationItem probe = new RotationItem();
            probe.Kind = ItemKind.Window;
            probe.TitleContains = winTitle.Value;
            probe.ProcessName = winProc.Value;
            if (string.IsNullOrWhiteSpace(probe.TitleContains) && string.IsNullOrWhiteSpace(probe.ProcessName))
            {
                match.ForeColor = p.Muted;
                match.Text = L.T("matchEmpty");
                return;
            }
            int count = 0;
            WindowInfo first = null;
            foreach (WindowInfo w in WindowTools.ListAppWindows(true))
                if (ItemRuntime.MatchesWindowItem(probe, w)) { count++; if (first == null) first = w; }
            if (count == 0)
            {
                match.ForeColor = p.Muted;
                match.Text = L.T("matchNone");
            }
            else
            {
                match.ForeColor = p.Text;
                match.Text = count > 1 ? L.F("matchMany", Trim(first.Title, 50), count - 1) : L.F("matchOne", Trim(first.Title, 60));
            }
        }

        private static string Trim(string s, int n)
        {
            return s.Length <= n ? s : s.Substring(0, n - 3) + "...";
        }

        private void BrowseProgram()
        {
            using (OpenFileDialog d = new OpenFileDialog())
            {
                d.Title = L.T("browseTitle");
                d.Filter = L.T("browseFilter") + "|*.exe;*.lnk;*.bat;*.cmd|" + L.T("allFiles") + "|*.*";
                d.DereferenceLinks = false;
                try { if (File.Exists(path.Value)) d.InitialDirectory = Path.GetDirectoryName(path.Value); } catch { }
                if (d.ShowDialog(this) != DialogResult.OK) return;
                path.Value = d.FileName;
                if (name.Value.Trim().Length == 0) name.Value = Path.GetFileNameWithoutExtension(d.FileName);
            }
        }

        private void PickRunning(bool forApp)
        {
            using (WindowPickerForm p = new WindowPickerForm())
            {
                if (p.ShowDialog(this) != DialogResult.OK || p.Selected == null) return;
                WindowInfo w = p.Selected;
                if (forApp)
                {
                    if (!string.IsNullOrEmpty(w.ProcessPath)) path.Value = w.ProcessPath;
                    if (name.Value.Trim().Length == 0) name.Value = w.Title.Length > 0 ? Trim(w.Title, 40) : w.ProcessName;
                }
                else
                {
                    winTitle.Value = w.Title;
                    winProc.Value = w.ProcessName;
                    if (name.Value.Trim().Length == 0) name.Value = Trim(w.Title, 40);
                }
            }
        }

        private void Accept()
        {
            Collect();
            ItemKind k = item.Kind;
            if (k == ItemKind.Website && item.Url.Trim().Length == 0) { Complain(url, L.T("needUrl")); return; }
            if (k == ItemKind.Application && item.Path.Trim().Length == 0) { Complain(path, L.T("needPath")); return; }
            if (k == ItemKind.Window && item.TitleContains.Trim().Length == 0 && item.ProcessName.Trim().Length == 0) { Complain(winTitle, L.T("needWindow")); return; }
            if (k == ItemKind.Application)
            {
                string pth = Environment.ExpandEnvironmentVariables(item.Path.Trim().Trim('"'));
                bool looksLikePath = pth.Contains("\\") || pth.Contains("/");
                if (looksLikePath && !pth.StartsWith("shell:", StringComparison.OrdinalIgnoreCase) && !File.Exists(pth) && !Directory.Exists(pth))
                    if (!Dialogs.Confirm(this, L.T("missingTitle"), L.F("missingText", pth), L.T("keepIt"), false)) return;
            }
            item.Name = item.Name.Trim();
            item.Url = item.Url.Trim();
            if (item.Browser == BrowserKind.Default) item.BrowserProfile = "";
            item.Path = item.Path.Trim().Trim('"');
            item.Arguments = item.Arguments.Trim();
            item.TitleContains = k == ItemKind.Website ? "" : item.TitleContains.Trim();
            item.ProcessName = k == ItemKind.Window ? item.ProcessName.Trim() : "";
            if (k == ItemKind.Website) item.Url = Browsers.NormalizeUrl(item.Url);
            Result = item;
            DialogResult = DialogResult.OK;
            Close();
        }

        private void Complain(TextField f, string msg)
        {
            Dialogs.Info(this, L.T("missingInfo"), msg);
            if (f != null) f.FocusBox();
        }
    }

    internal sealed class WindowPickerForm : DialogShell
    {
        private readonly float sc;
        private Panel list;
        public WindowInfo Selected { get; private set; }

        public WindowPickerForm()
        {
            sc = Native.ScaleAtCursor();
            Text = "ScreenCycle";
            StartPosition = FormStartPosition.CenterParent;
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private void Build()
        {
            Palette p = Theme.P;
            BackColor = p.Bg;
            int w = D(600), pad = D(28), cw = w - 2 * pad;
            Label title = Ui.Text(L.T("pickTitle"), Fonts.Head(20f * sc), p.Text, p.Bg);
            title.Location = new Point(pad, D(24));
            Controls.Add(title);
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(w - D(15) - close.Width, D(15));
            close.Click += delegate { DialogResult = DialogResult.Cancel; Close(); };
            Controls.Add(close);
            Label hint = Ui.Wrap(L.T("pickHint"), Fonts.Body(13.5f * sc), p.Muted, p.Bg, cw);
            hint.Location = new Point(pad, title.Bottom + D(8));
            Controls.Add(hint);

            Card card = new Card(sc);
            card.Bounds = new Rectangle(pad, hint.Top + hint.PreferredHeight + D(16), cw, 6 * D(56) + D(12));
            list = Ui.Scroller(new Rectangle(D(6), D(6), cw - D(12), card.Height - D(12)));
            list.BackColor = p.Surface;
            card.Controls.Add(list);
            Controls.Add(card);

            int y = card.Bottom + D(20);
            PillButton cancel = new PillButton(sc, L.T("cancel"), false, delegate { DialogResult = DialogResult.Cancel; Close(); });
            cancel.Location = new Point(pad + cw - cancel.Width, y);
            Controls.Add(cancel);
            PillButton again = new PillButton(sc, L.T("refresh"), false, delegate { Fill(); });
            again.Location = new Point(pad, y);
            Controls.Add(again);
            ClientSize = new Size(w, cancel.Bottom + D(24));
            Fill();
        }

        private void Fill()
        {
            list.SuspendLayout();
            Control[] old = new Control[list.Controls.Count];
            list.Controls.CopyTo(old, 0);
            list.Controls.Clear();
            foreach (Control c in old) c.Dispose();
            List<WindowInfo> wins = WindowTools.ListAppWindows(true);
            wins.Sort(delegate(WindowInfo a, WindowInfo b) { return string.Compare(a.Title, b.Title, StringComparison.CurrentCultureIgnoreCase); });
            int rowH = D(56);
            int width = list.Width - SystemInformation.VerticalScrollBarWidth - D(2);
            if (wins.Count == 0)
            {
                Label none = Ui.Centered(L.T("pickNone"), Fonts.Body(14f * sc), Theme.P.Muted, Theme.P.Surface, list.Width, D(140));
                list.Controls.Add(none);
            }
            for (int i = 0; i < wins.Count; i++)
            {
                WindowInfo info = wins[i];
                PickRow r = new PickRow(sc, info.Title, info.ProcessName);
                r.Bounds = new Rectangle(0, i * rowH, width, rowH);
                r.Click += delegate { Selected = info; DialogResult = DialogResult.OK; Close(); };
                list.Controls.Add(r);
            }
            list.ResumeLayout();
        }

        private sealed class PickRow : HoverRow
        {
            private readonly string title, process;

            public PickRow(float sc, string title, string process) : base(sc)
            {
                this.title = title;
                this.process = process;
                Cursor = Cursors.Hand;
            }

            protected override void OnPaint(PaintEventArgs e)
            {
                Graphics g = e.Graphics;
                PaintBase(g);
                Palette p = Theme.P;
                Icons.Draw(g, Glyphs.Window, new RectangleF(D(14), (Height - D(22)) / 2f, D(22), D(22)), Hot ? p.Orange : p.Muted, 1.7f * Sc);
                TextRenderer.DrawText(g, title, Fonts.Strong(14f * Sc), new Rectangle(D(50), D(8), Width - D(64), D(22)), p.Text,
                    TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter);
                TextRenderer.DrawText(g, process, Fonts.Body(12.5f * Sc), new Rectangle(D(50), D(30), Width - D(64), D(18)), p.Muted,
                    TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter);
            }
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Management;
using System.Threading.Tasks;

namespace ScreenCycle
{
    internal class ItemRuntime
    {
        public RotationItem Item;
        public IntPtr Hwnd = IntPtr.Zero;
        public bool LaunchedByUs;
        public uint RootPid;
        public string MatchProcess = "";
        public bool SelfFullscreen;
        public bool UserProfile;
        public bool F11Failed;
        private int f11Misses;
        public string LastError = "";
        public int Failures;

        private DateTime foundAt = DateTime.MinValue;
        private int cachedCaption;
        private bool stylesSaved;
        private long origStyle, origEx;
        private Rectangle origRect;

        public ItemRuntime(RotationItem item) { Item = item; }

        public static string Signature(RotationItem i)
        {
            return string.Join("|", new string[] {
                i.Kind.ToString(), i.Url.Trim(), i.Browser.ToString(), i.BrowserProfile ?? "", i.Path.Trim(), i.Arguments.Trim(),
                i.TitleContains.Trim(), i.ProcessName.Trim(),
                (i.Kind == ItemKind.Website ? i.Mode.ToString() : "") });
        }

        public bool IsAlive { get { return WindowTools.IsAlive(Hwnd); } }

        private static bool TitleOk(RotationItem item, WindowInfo w)
        {
            if (string.IsNullOrWhiteSpace(item.TitleContains)) return true;
            return w.Title.IndexOf(item.TitleContains.Trim(), StringComparison.OrdinalIgnoreCase) >= 0;
        }

        private static string NormProc(string p)
        {
            p = (p ?? "").Trim();
            if (p.EndsWith(".exe", StringComparison.OrdinalIgnoreCase)) p = p.Substring(0, p.Length - 4);
            return p;
        }

        public static bool MatchesWindowItem(RotationItem item, WindowInfo w)
        {
            bool hasTitle = !string.IsNullOrWhiteSpace(item.TitleContains);
            string proc = NormProc(item.ProcessName);
            if (!hasTitle && proc.Length == 0) return false;
            if (!TitleOk(item, w)) return false;
            if (proc.Length > 0 && !string.Equals(proc, w.ProcessName, StringComparison.OrdinalIgnoreCase)) return false;
            return true;
        }

        public bool TryRefind(ICollection<IntPtr> claimed)
        {
            if (IsAlive) return true;
            List<WindowInfo> wins = WindowTools.ListAppWindows(true);
            WindowInfo best = null;
            if (Item.Kind == ItemKind.Window)
            {
                foreach (WindowInfo w in wins)
                {
                    if (claimed.Contains(w.Handle)) continue;
                    if (MatchesWindowItem(Item, w)) { best = Pick(best, w); }
                }
            }
            else if (RootPid != 0 && !UserProfile)
            {
                Dictionary<uint, uint> parents = WindowTools.ParentMap();
                foreach (WindowInfo w in wins)
                {
                    if (claimed.Contains(w.Handle)) continue;
                    if (!TitleOk(Item, w)) continue;
                    bool inTree = WindowTools.IsInTree(w.Pid, RootPid, parents);
                    bool sameProc = Item.Kind == ItemKind.Application && MatchProcess.Length > 0
                        && string.Equals(w.ProcessName, MatchProcess, StringComparison.OrdinalIgnoreCase)
                        && !string.IsNullOrWhiteSpace(Item.TitleContains);
                    if (inTree || sameProc) best = Pick(best, w);
                }
            }
            if (best != null)
            {
                Adopt(best.Handle);
                return true;
            }
            return false;
        }

        private static WindowInfo Pick(WindowInfo a, WindowInfo b)
        {
            if (a == null) return b;
            Rectangle ra = WindowTools.GetRect(a.Handle), rb = WindowTools.GetRect(b.Handle);
            return (long)rb.Width * rb.Height > (long)ra.Width * ra.Height ? b : a;
        }

        private void Adopt(IntPtr h)
        {
            if (h != Hwnd) { stylesSaved = false; cachedCaption = 0; foundAt = DateTime.UtcNow; }
            Hwnd = h;
            uint pid = WindowTools.GetPid(h);
            if (RootPid == 0) RootPid = pid;
            if (MatchProcess.Length == 0) MatchProcess = WindowTools.GetProcessName(pid);
            Failures = 0;
            LastError = "";
            if (UserProfile) WindowMemory.Remember(Item.Id, h);
        }

        public async Task<bool> EnsureAsync(ICollection<IntPtr> claimed, Rectangle bounds, int timeoutMs, Func<bool> cancelled)
        {
            if (IsAlive) return true;
            if (TryRefind(claimed)) return true;
            try
            {
                switch (Item.Kind)
                {
                    case ItemKind.Window:
                        LastError = L.F("eNoMatch", Item.TargetDescription);

                        return await WaitForExisting(claimed, Math.Min(timeoutMs, 3000), cancelled);
                    case ItemKind.Website:
                        return await LaunchWebsite(claimed, bounds, timeoutMs, cancelled);
                    default:
                        return await LaunchApplication(claimed, timeoutMs, cancelled);
                }
            }
            catch (Exception ex)
            {
                LastError = ex.Message;
                Log.Error("Launching '" + Item.DisplayName + "' failed: " + ex);
                Failures++;
                return false;
            }
        }

        private async Task<bool> WaitForExisting(ICollection<IntPtr> claimed, int timeoutMs, Func<bool> cancelled)
        {
            Stopwatch sw = Stopwatch.StartNew();
            while (sw.ElapsedMilliseconds < timeoutMs)
            {
                if (cancelled()) return false;
                await Task.Delay(300);
                if (TryRefind(claimed)) return true;
            }
            Failures++;
            return false;
        }

        private static HashSet<IntPtr> Snapshot()
        {
            HashSet<IntPtr> set = new HashSet<IntPtr>();
            foreach (WindowInfo w in WindowTools.ListAppWindows(false)) set.Add(w.Handle);
            return set;
        }

        private async Task<bool> LaunchWebsite(ICollection<IntPtr> claimed, Rectangle bounds, int timeoutMs, Func<bool> cancelled)
        {
            if (string.IsNullOrWhiteSpace(Item.Url)) { LastError = L.T("eNoUrl"); Failures++; return false; }
            BrowserLaunch bl = Browsers.Build(Item, bounds);

            if (bl != null && bl.UserProfile)
            {
                UserProfile = true;
                F11Failed = false;
                f11Misses = 0;
                MatchProcess = bl.ProcessName;
                SelfFullscreen = false;

                IntPtr known = WindowMemory.Recall(Item.Id, bl.ProcessName);
                if (known != IntPtr.Zero && !claimed.Contains(known))
                {
                    RootPid = WindowTools.GetPid(known);
                    Adopt(known);
                    LaunchedByUs = true;
                    Log.Info("Reusing the window opened earlier for '" + Item.DisplayName + "'");
                    return true;
                }
                HashSet<IntPtr> before = Snapshot();
                ProcessStartInfo psi = new ProcessStartInfo(bl.Exe, bl.Args);
                psi.UseShellExecute = false;
                psi.WorkingDirectory = Path.GetDirectoryName(bl.Exe);
                Log.Info("Launching '" + Item.DisplayName + "' with the browser's own profile: " + bl.Exe + " " + bl.Args);
                Process p = Process.Start(psi);
                RootPid = p != null ? (uint)p.Id : 0;
                LaunchedByUs = true;
                return await WaitForNewWindow(before, claimed, timeoutMs, bl.ProcessName, false, cancelled);
            }
            UserProfile = false;

            if (bl != null)
            {
                string marker = Item.Id;
                string procName = bl.ProcessName;
                uint existing = await Task.Run(delegate { return FindProcessWithMarker(procName + ".exe", marker); });
                if (existing != 0)
                {
                    RootPid = existing;
                    MatchProcess = procName;
                    SelfFullscreen = bl.SelfFullscreen;
                    if (TryRefind(claimed))
                    {
                        LaunchedByUs = true;
                        Log.Info("Reusing running browser for '" + Item.DisplayName + "'");
                        return true;
                    }
                }

                HashSet<IntPtr> before = Snapshot();
                ProcessStartInfo psi = new ProcessStartInfo(bl.Exe, bl.Args);
                psi.UseShellExecute = false;
                psi.WorkingDirectory = Path.GetDirectoryName(bl.Exe);
                Log.Info("Launching '" + Item.DisplayName + "': " + bl.Exe + " " + bl.Args);
                Process p = Process.Start(psi);
                RootPid = p != null ? (uint)p.Id : 0;
                MatchProcess = bl.ProcessName;
                SelfFullscreen = bl.SelfFullscreen;
                LaunchedByUs = true;
                return await WaitForNewWindow(before, claimed, timeoutMs, bl.ProcessName, false, cancelled);
            }
            else
            {
                if (Item.Browser != BrowserKind.Default)
                    Log.Warn("No supported browser found, opening '" + Item.Url + "' with the default browser");
                HashSet<IntPtr> before = Snapshot();
                ProcessStartInfo psi = new ProcessStartInfo(Browsers.NormalizeUrl(Item.Url));
                psi.UseShellExecute = true;
                Process.Start(psi);
                RootPid = 0;
                MatchProcess = "";
                SelfFullscreen = false;
                LaunchedByUs = false;
                return await WaitForNewWindow(before, claimed, timeoutMs, "", true, cancelled);
            }
        }

        private static uint FindProcessWithMarker(string exeName, string marker)
        {
            try
            {
                using (ManagementObjectSearcher s = new ManagementObjectSearcher(
                    "SELECT ProcessId, CommandLine FROM Win32_Process WHERE Name = '" + exeName.Replace("'", "") + "'"))
                {
                    foreach (ManagementObject mo in s.Get())
                    {
                        string cl = mo["CommandLine"] as string;
                        if (cl != null && cl.IndexOf(marker, StringComparison.OrdinalIgnoreCase) >= 0
                            && cl.IndexOf("--type=", StringComparison.OrdinalIgnoreCase) < 0
                            && cl.IndexOf("-contentproc", StringComparison.OrdinalIgnoreCase) < 0)
                            return Convert.ToUInt32(mo["ProcessId"]);
                    }
                }
            }
            catch (Exception ex) { Log.Warn("Process lookup failed: " + ex.Message); }
            return 0;
        }

        private async Task<bool> LaunchApplication(ICollection<IntPtr> claimed, int timeoutMs, Func<bool> cancelled)
        {
            string path = Environment.ExpandEnvironmentVariables((Item.Path ?? "").Trim().Trim('"'));
            if (path.Length == 0) { LastError = L.T("eNoProgram"); Failures++; return false; }

            bool isExe = path.EndsWith(".exe", StringComparison.OrdinalIgnoreCase);
            MatchProcess = NormProc(Item.ProcessName);
            if (MatchProcess.Length == 0 && isExe) MatchProcess = Path.GetFileNameWithoutExtension(path);

            if (!string.IsNullOrWhiteSpace(Item.TitleContains))
            {
                foreach (WindowInfo w in WindowTools.ListAppWindows(true))
                {
                    if (claimed.Contains(w.Handle) || !TitleOk(Item, w)) continue;
                    if (MatchProcess.Length > 0 && !string.Equals(MatchProcess, w.ProcessName, StringComparison.OrdinalIgnoreCase)) continue;
                    Adopt(w.Handle);
                    LaunchedByUs = false;
                    Log.Info("Adopted existing window for '" + Item.DisplayName + "': " + w.Title);
                    return true;
                }
            }

            HashSet<IntPtr> before = Snapshot();
            ProcessStartInfo psi = new ProcessStartInfo(path, Environment.ExpandEnvironmentVariables(Item.Arguments ?? ""));
            psi.UseShellExecute = true;
            try
            {
                string dir = Path.GetDirectoryName(path);
                if (!string.IsNullOrEmpty(dir) && Directory.Exists(dir)) psi.WorkingDirectory = dir;
            }
            catch { }
            Log.Info("Launching '" + Item.DisplayName + "': " + path + " " + Item.Arguments);
            Process p = Process.Start(psi);
            RootPid = 0;
            try { if (p != null) RootPid = (uint)p.Id; } catch { }
            LaunchedByUs = true;
            return await WaitForNewWindow(before, claimed, timeoutMs, MatchProcess, true, cancelled);
        }

        private async Task<bool> WaitForNewWindow(HashSet<IntPtr> before, ICollection<IntPtr> claimed, int timeoutMs,
            string procName, bool allowAnyNew, Func<bool> cancelled)
        {
            Stopwatch sw = Stopwatch.StartNew();
            while (sw.ElapsedMilliseconds < timeoutMs)
            {
                if (cancelled()) return false;
                await Task.Delay(250);
                List<WindowInfo> wins = WindowTools.ListAppWindows(true);
                Dictionary<uint, uint> parents = WindowTools.ParentMap();
                WindowInfo best = null;
                int bestScore = 0;
                foreach (WindowInfo w in wins)
                {
                    if (before.Contains(w.Handle) || claimed.Contains(w.Handle)) continue;
                    if (!TitleOk(Item, w)) continue;
                    int score = 0;
                    if (RootPid != 0 && WindowTools.IsInTree(w.Pid, RootPid, parents)) score = 3;
                    else if (procName.Length > 0 && string.Equals(w.ProcessName, procName, StringComparison.OrdinalIgnoreCase)) score = 2;
                    else if (allowAnyNew && sw.ElapsedMilliseconds > 1500) score = 1;
                    if (score > bestScore || (score == bestScore && score > 0 && Pick(best, w) == w)) { best = w; bestScore = score; }
                }
                if (best != null)
                {
                    if (bestScore < 3 || sw.ElapsedMilliseconds < 800) await Task.Delay(400);
                    if (!WindowTools.IsAlive(best.Handle)) continue;
                    Adopt(best.Handle);
                    if (RootPid == 0 || bestScore < 3) RootPid = best.Pid;
                    Log.Info("Window found for '" + Item.DisplayName + "' after " + sw.ElapsedMilliseconds + " ms: " + best.Title + " [" + best.ProcessName + "]");
                    return true;
                }

                if (sw.ElapsedMilliseconds > 5000 && Item.Kind == ItemKind.Application && procName.Length > 0)
                {
                    foreach (WindowInfo w in wins)
                    {
                        if (claimed.Contains(w.Handle) || !TitleOk(Item, w)) continue;
                        if (string.Equals(w.ProcessName, procName, StringComparison.OrdinalIgnoreCase))
                        {
                            Adopt(w.Handle);
                            RootPid = w.Pid;
                            LaunchedByUs = false;
                            Log.Info("Using existing window of " + procName + " for '" + Item.DisplayName + "'");
                            return true;
                        }
                    }
                }
            }
            LastError = L.F("eNoWindow", timeoutMs / 1000);
            Failures++;
            Log.Warn("'" + Item.DisplayName + "': " + LastError);
            return false;
        }

        public void ApplyMode(Rectangle bounds)
        {
            if (!IsAlive) return;
            switch (Item.Mode)
            {
                case WindowMode.Fullscreen:
                    if (UserProfile && !F11Failed)
                    {
                        if (Native.IsIconic(Hwnd)) Native.ShowWindow(Hwnd, Native.SW_RESTORE);
                        if (!CoversScreen(bounds)) WindowTools.MoveOnto(Hwnd, bounds);
                        return;
                    }
                    if (SelfFullscreen)
                    {
                        if (Native.IsIconic(Hwnd)) Native.ShowWindow(Hwnd, Native.SW_RESTORE);
                        Rectangle r = WindowTools.GetRect(Hwnd);
                        if (r.Contains(bounds)) return;

                        if ((DateTime.UtcNow - foundAt).TotalSeconds < 8 && Item.Kind == ItemKind.Website) return;
                    }
                    SaveStyles();
                    WindowTools.FitFullscreen(Hwnd, bounds, Item.TitleBarCrop, ref cachedCaption);
                    break;
                case WindowMode.Maximized:
                    WindowTools.MaximizeOn(Hwnd, bounds);
                    break;
            }
        }

        public bool CoversScreen(Rectangle bounds)
        {
            return IsAlive && WindowTools.GetRect(Hwnd).Contains(bounds);
        }

        public bool WantsFullscreenKey(Rectangle bounds)
        {
            return UserProfile && !F11Failed && Item.Mode == WindowMode.Fullscreen && IsAlive && !CoversScreen(bounds)
                && Native.GetForegroundWindow() == Hwnd;
        }

        public void CheckFullscreenKey(Rectangle bounds)
        {
            if (!IsAlive) return;
            if (CoversScreen(bounds)) { f11Misses = 0; return; }

            if (++f11Misses < 3)
            {
                Log.Info("'" + Item.DisplayName + "': F11 had no effect (dialog open?), will try again next time");
                WindowTools.MaximizeOn(Hwnd, bounds);
                return;
            }
            F11Failed = true;
            Log.Warn("'" + Item.DisplayName + "': the browser did not go fullscreen with F11, ScreenCycle fits the window instead");
        }
        private void SaveStyles()
        {
            if (stylesSaved) return;
            origStyle = Native.GetWindowLong(Hwnd, Native.GWL_STYLE);
            origEx = Native.GetWindowLong(Hwnd, Native.GWL_EXSTYLE);
            Native.WINDOWPLACEMENT wp = new Native.WINDOWPLACEMENT();
            wp.length = System.Runtime.InteropServices.Marshal.SizeOf(typeof(Native.WINDOWPLACEMENT));
            if (Native.IsZoomed(Hwnd) || Native.IsIconic(Hwnd))
            {
                Native.GetWindowPlacement(Hwnd, ref wp);
                origRect = Rectangle.FromLTRB(wp.rcNormalPosition.Left, wp.rcNormalPosition.Top, wp.rcNormalPosition.Right, wp.rcNormalPosition.Bottom);
            }
            else origRect = WindowTools.GetRect(Hwnd);
            stylesSaved = true;
        }

        public void RestoreIfAdopted()
        {
            if (LaunchedByUs || !stylesSaved || !IsAlive) { stylesSaved = false; return; }
            WindowTools.RestoreStyles(Hwnd, origStyle, origEx, origRect);
            stylesSaved = false;
        }

        public void Release(bool closeLaunched)
        {
            try
            {
                if (LaunchedByUs && closeLaunched)
                {
                    if (IsAlive) Native.PostMessage(Hwnd, Native.WM_CLOSE, IntPtr.Zero, IntPtr.Zero);
                }
                else RestoreIfAdopted();
            }
            catch (Exception ex) { Log.Warn("Release failed: " + ex.Message); }
            Hwnd = IntPtr.Zero;
        }
    }

    internal static class WindowMemory
    {
        private static string FilePath { get { return Path.Combine(Program.LocalDir, "windows.txt"); } }

        private static Dictionary<string, long> Load()
        {
            Dictionary<string, long> d = new Dictionary<string, long>();
            try
            {
                if (!File.Exists(FilePath)) return d;
                foreach (string line in File.ReadAllLines(FilePath))
                {
                    string[] p = line.Split('|');
                    long h;
                    if (p.Length == 2 && long.TryParse(p[1], out h)) d[p[0]] = h;
                }
            }
            catch { }
            return d;
        }

        public static void Remember(string itemId, IntPtr hwnd)
        {
            try
            {
                Dictionary<string, long> d = Load();
                d[itemId] = hwnd.ToInt64();
                List<string> lines = new List<string>();
                foreach (KeyValuePair<string, long> kv in d)
                    if (WindowTools.IsAlive(new IntPtr(kv.Value))) lines.Add(kv.Key + "|" + kv.Value);
                Directory.CreateDirectory(Program.LocalDir);
                File.WriteAllLines(FilePath, lines.ToArray());
            }
            catch (Exception ex) { Log.Warn("Window memory: " + ex.Message); }
        }

        public static IntPtr Recall(string itemId, string processName)
        {
            long v;
            if (!Load().TryGetValue(itemId, out v)) return IntPtr.Zero;
            IntPtr h = new IntPtr(v);
            if (!WindowTools.IsAlive(h) || !WindowTools.IsAppWindow(h)) return IntPtr.Zero;
            if (!string.Equals(WindowTools.GetProcessName(WindowTools.GetPid(h)), processName, StringComparison.OrdinalIgnoreCase)) return IntPtr.Zero;
            return h;
        }
    }
}
'@,
@'
using System;
using System.Collections;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

namespace ScreenCycle
{
    internal sealed class JObj : Dictionary<string, object>
    {
        public string Str(string key)
        {
            object v;
            return TryGetValue(key, out v) && v != null ? Convert.ToString(v, CultureInfo.InvariantCulture) : null;
        }

        public int Int(string key, int fallback)
        {
            object v;
            if (!TryGetValue(key, out v) || v == null) return fallback;
            if (v is double) return (int)(double)v;
            int r;
            return int.TryParse(Convert.ToString(v, CultureInfo.InvariantCulture), out r) ? r : fallback;
        }

        public bool Bool(string key, bool fallback)
        {
            object v;
            if (!TryGetValue(key, out v) || v == null) return fallback;
            return v is bool ? (bool)v : fallback;
        }

        public JObj Put(string key, object value) { this[key] = value; return this; }
    }

    internal static class Json
    {
        public static string Write(object value)
        {
            return Write(value, false);
        }

        public static string Write(object value, bool indent)
        {
            StringBuilder sb = new StringBuilder();
            Emit(sb, value, indent ? 0 : -1);
            return sb.ToString();
        }

        private static void Line(StringBuilder sb, int level)
        {
            if (level < 0) return;
            sb.Append('\n').Append(' ', level * 2);
        }

        private static void Emit(StringBuilder sb, object v, int level)
        {
            if (v == null) { sb.Append("null"); return; }
            if (v is string) { Quote(sb, (string)v); return; }
            if (v is bool) { sb.Append((bool)v ? "true" : "false"); return; }
            if (v is int || v is long || v is double || v is float)
            {
                sb.Append(Convert.ToString(v, CultureInfo.InvariantCulture));
                return;
            }
            int inner = level < 0 ? -1 : level + 1;
            IDictionary d = v as IDictionary;
            if (d != null)
            {
                sb.Append('{');
                bool first = true;
                foreach (DictionaryEntry e in d)
                {
                    if (!first) sb.Append(',');
                    first = false;
                    Line(sb, inner);
                    Quote(sb, Convert.ToString(e.Key, CultureInfo.InvariantCulture));
                    sb.Append(level < 0 ? ":" : ": ");
                    Emit(sb, e.Value, inner);
                }
                if (!first) Line(sb, level);
                sb.Append('}');
                return;
            }
            IEnumerable list = v as IEnumerable;
            if (list != null)
            {
                sb.Append('[');
                bool first = true;
                foreach (object o in list)
                {
                    if (!first) sb.Append(',');
                    first = false;
                    Line(sb, inner);
                    Emit(sb, o, inner);
                }
                if (!first) Line(sb, level);
                sb.Append(']');
                return;
            }
            Quote(sb, v.ToString());
        }

        private static void Quote(StringBuilder sb, string s)
        {
            sb.Append('"');
            foreach (char c in s)
            {
                switch (c)
                {
                    case '"': sb.Append("\\\""); break;
                    case '\\': sb.Append("\\\\"); break;
                    case '\n': sb.Append("\\n"); break;
                    case '\r': sb.Append("\\r"); break;
                    case '\t': sb.Append("\\t"); break;
                    default:
                        if (c < 32) sb.Append("\\u").Append(((int)c).ToString("x4"));
                        else sb.Append(c);
                        break;
                }
            }
            sb.Append('"');
        }

        public static JObj Parse(string text)
        {
            int i = 0;
            return Value(text, ref i) as JObj;
        }

        private static void Skip(string s, ref int i)
        {
            while (i < s.Length && char.IsWhiteSpace(s[i])) i++;
        }

        private static object Value(string s, ref int i)
        {
            Skip(s, ref i);
            if (i >= s.Length) throw new FormatException("Unexpected end");
            char c = s[i];
            if (c == '{')
            {
                JObj o = new JObj();
                i++;
                Skip(s, ref i);
                if (s[i] == '}') { i++; return o; }
                while (true)
                {
                    Skip(s, ref i);
                    string key = (string)Value(s, ref i);
                    Skip(s, ref i);
                    if (s[i] != ':') throw new FormatException("Expected :");
                    i++;
                    o[key] = Value(s, ref i);
                    Skip(s, ref i);
                    if (s[i] == ',') { i++; continue; }
                    if (s[i] == '}') { i++; return o; }
                    throw new FormatException("Expected , or }");
                }
            }
            if (c == '[')
            {
                List<object> list = new List<object>();
                i++;
                Skip(s, ref i);
                if (s[i] == ']') { i++; return list; }
                while (true)
                {
                    list.Add(Value(s, ref i));
                    Skip(s, ref i);
                    if (s[i] == ',') { i++; continue; }
                    if (s[i] == ']') { i++; return list; }
                    throw new FormatException("Expected , or ]");
                }
            }
            if (c == '"')
            {
                StringBuilder sb = new StringBuilder();
                i++;
                while (s[i] != '"')
                {
                    if (s[i] == '\\')
                    {
                        i++;
                        char e = s[i];
                        if (e == 'n') sb.Append('\n');
                        else if (e == 'r') sb.Append('\r');
                        else if (e == 't') sb.Append('\t');
                        else if (e == 'b') sb.Append('\b');
                        else if (e == 'f') sb.Append('\f');
                        else if (e == 'u') { sb.Append((char)Convert.ToInt32(s.Substring(i + 1, 4), 16)); i += 4; }
                        else sb.Append(e);
                        i++;
                    }
                    else sb.Append(s[i++]);
                }
                i++;
                return sb.ToString();
            }
            if (s.Length - i >= 4 && s.Substring(i, 4) == "true") { i += 4; return true; }
            if (s.Length - i >= 5 && s.Substring(i, 5) == "false") { i += 5; return false; }
            if (s.Length - i >= 4 && s.Substring(i, 4) == "null") { i += 4; return null; }
            int start = i;
            while (i < s.Length && "+-0123456789.eE".IndexOf(s[i]) >= 0) i++;
            if (i == start) throw new FormatException("Bad value");
            return double.Parse(s.Substring(start, i - start), CultureInfo.InvariantCulture);
        }
    }
}
'@,
@'
using System.Collections.Generic;

namespace ScreenCycle
{
    internal static class L
    {
        public static string Lang = "en";

        private static readonly Dictionary<string, string[]> texts = new Dictionary<string, string[]>
        {
            { "tabScreens", new[] { "Screens", "Écrans" } },
            { "tabBehavior", new[] { "Behavior", "Comportement" } },
            { "tabShortcuts", new[] { "Shortcuts", "Raccourcis" } },
            { "tabSettings", new[] { "Settings", "Paramètres" } },
            { "tabAbout", new[] { "About", "À propos" } },

            { "screensTitle", new[] { "Your screens", "Tes écrans" } },
            { "addScreen", new[] { "Add a screen", "Ajouter un écran" } },
            { "addFirst", new[] { "Add a screen", "Ajouter un écran" } },
            { "emptyTitle", new[] { "Nothing here yet", "Rien ici pour l'instant" } },
            { "emptyText", new[] { "Add the websites, apps and windows you want to show. ScreenCycle shows them full screen, one after the other.", "Ajoute les sites, applis et fenêtres à afficher. ScreenCycle les montre en plein écran, l'un après l'autre." } },
            { "sumOne", new[] { "1 screen", "1 écran" } },
            { "sumMany", new[] { "{0} screens", "{0} écrans" } },
            { "sumOn", new[] { "{0} in the rotation", "{0} dans la rotation" } },
            { "sumNoneOn", new[] { "none in the rotation", "aucun dans la rotation" } },
            { "sumRound", new[] { "one round takes {0}", "un tour dure {0}" } },
            { "startRotation", new[] { "Start rotation", "Lancer la rotation" } },
            { "keepStopped", new[] { "Keep stopped", "Laisser arrêtée" } },
            { "footPaused", new[] { "The rotation is paused while this window is open. It starts again when you close it.", "La rotation est en pause tant que cette fenêtre est ouverte. Elle reprend quand tu la fermes." } },
            { "footStopped", new[] { "Changes are saved as you go.", "Tes changements sont enregistrés au fur et à mesure." } },
            { "rMore", new[] { "More", "Plus" } },
            { "rEdit", new[] { "Edit", "Modifier" } },
            { "rDuplicate", new[] { "Duplicate", "Dupliquer" } },
            { "rStartHere", new[] { "Start from here", "Démarrer d'ici" } },
            { "rUp", new[] { "Move up", "Monter" } },
            { "rDown", new[] { "Move down", "Descendre" } },
            { "rRemove", new[] { "Remove", "Supprimer" } },
            { "copyOf", new[] { "{0} (copy)", "{0} (copie)" } },
            { "removeTitle", new[] { "Remove this screen?", "Supprimer cet écran ?" } },
            { "removeAsk", new[] { "\"{0}\" will be taken out of the rotation.", "\"{0}\" sera retiré de la rotation." } },
            { "remove", new[] { "Remove", "Supprimer" } },

            { "kindWebsite", new[] { "Website", "Site web" } },
            { "kindApp", new[] { "App or file", "Appli ou fichier" } },
            { "kindWindow", new[] { "Open window", "Fenêtre ouverte" } },
            { "targetTitle", new[] { "title has \"{0}\"", "titre avec \"{0}\"" } },
            { "targetProcess", new[] { "process {0}", "processus {0}" } },
            { "modeFull", new[] { "Full screen", "Plein écran" } },
            { "modeMax", new[] { "Maximized", "Agrandie" } },
            { "modeAsIs", new[] { "As it is", "Telle quelle" } },

            { "edAdd", new[] { "Add a screen", "Ajouter un écran" } },
            { "edEdit", new[] { "Edit screen", "Modifier l'écran" } },
            { "fName", new[] { "Name", "Nom" } },
            { "fNameHint", new[] { "optional", "facultatif" } },
            { "fUrl", new[] { "Web address", "Adresse web" } },
            { "fBrowser", new[] { "Browser", "Navigateur" } },
            { "fProfile", new[] { "Profile", "Profil" } },
            { "fPath", new[] { "Program or file", "Programme ou fichier" } },
            { "fFromApp", new[] { "From an open app", "Depuis une appli ouverte" } },
            { "browse", new[] { "Browse", "Parcourir" } },
            { "fArgs", new[] { "Arguments", "Arguments" } },
            { "fTitleHas", new[] { "Window title contains", "Le titre de la fenêtre contient" } },
            { "fProcess", new[] { "Process name", "Nom du processus" } },
            { "fPick", new[] { "Pick an open window", "Choisir une fenêtre ouverte" } },
            { "fAppHint", new[] { "Programs, shortcuts and documents (PDF, slides, pictures) all work. The title filter is optional: use it when the app opens several windows.", "Programmes, raccourcis et documents (PDF, présentations, images) marchent tous. Le filtre de titre est facultatif : utilise-le quand l'appli ouvre plusieurs fenêtres." } },
            { "fShowFor", new[] { "Show for", "Afficher pendant" } },
            { "fDisplay", new[] { "Display", "Affichage" } },
            { "fTitleBar", new[] { "App title bar", "Barre de titre de l'appli" } },
            { "cropAuto", new[] { "Hide it", "La masquer" } },
            { "cropKeep", new[] { "Keep it", "La garder" } },
            { "cropCut", new[] { "Cut the top", "Couper le haut" } },
            { "fRefresh", new[] { "Refresh (F5) each time", "Actualiser (F5) à chaque fois" } },
            { "fInclude", new[] { "In the rotation", "Dans la rotation" } },
            { "unitSeconds", new[] { "s", "s" } },
            { "save", new[] { "Save", "Enregistrer" } },
            { "cancel", new[] { "Cancel", "Annuler" } },
            { "profSeparate", new[] { "Separate profile for this screen", "Profil séparé pour cet écran" } },
            { "profMine", new[] { "My profile: {0}", "Mon profil : {0}" } },
            { "profMissing", new[] { "Saved profile, not on this PC: {0}", "Profil enregistré, absent de ce PC : {0}" } },
            { "brHintProfile", new[] { "Opens a new window of your own {0} profile, so you are already signed in. It works even while {0} is open.", "Ouvre une nouvelle fenêtre de ton profil {0}, tu es donc déjà connecté. Ça marche même si {0} est ouvert." } },
            { "brHintDefault", new[] { "Opens in your usual browser. A browser from the list gives a cleaner full screen view.", "S'ouvre dans ton navigateur habituel. Un navigateur de la liste donne un plein écran plus propre." } },
            { "brHintMissing", new[] { "This browser is not installed on this PC, another one will be used.", "Ce navigateur n'est pas installé sur ce PC, un autre sera utilisé." } },
            { "brHintKiosk", new[] { "Opens in its own private window with no tabs or address bar. Sign ins made in it are kept for this screen.", "S'ouvre dans sa propre fenêtre privée, sans onglets ni barre d'adresse. Les connexions faites dedans sont gardées pour cet écran." } },
            { "brNone", new[] { "Automatic (no browser found)", "Automatique (aucun navigateur trouvé)" } },
            { "brAuto", new[] { "Automatic ({0})", "Automatique ({0})" } },
            { "brDefault", new[] { "Default browser", "Navigateur par défaut" } },
            { "brMissing", new[] { "(not installed)", "(non installé)" } },
            { "matchEmpty", new[] { "Type part of the title or the process name, like chrome or EXCEL.", "Tape une partie du titre ou le nom du processus, comme chrome ou EXCEL." } },
            { "matchNone", new[] { "No open window matches yet. It will be used once it opens.", "Aucune fenêtre ouverte ne correspond. Elle sera utilisée dès son ouverture." } },
            { "matchOne", new[] { "Matches \"{0}\"", "Correspond à \"{0}\"" } },
            { "matchMany", new[] { "Matches \"{0}\" and {1} more", "Correspond à \"{0}\" et {1} autre(s)" } },
            { "browseTitle", new[] { "Choose a program or file", "Choisis un programme ou un fichier" } },
            { "browseFilter", new[] { "Programs and shortcuts", "Programmes et raccourcis" } },
            { "allFiles", new[] { "All files", "Tous les fichiers" } },
            { "needUrl", new[] { "Enter a web address.", "Entre une adresse web." } },
            { "needPath", new[] { "Choose a program or file.", "Choisis un programme ou un fichier." } },
            { "needWindow", new[] { "Enter part of the window title or the process name.", "Entre une partie du titre de la fenêtre ou le nom du processus." } },
            { "missingInfo", new[] { "Something is missing", "Il manque quelque chose" } },
            { "missingTitle", new[] { "File not found", "Fichier introuvable" } },
            { "missingText", new[] { "This file does not exist: {0}", "Ce fichier n'existe pas : {0}" } },
            { "keepIt", new[] { "Keep it anyway", "Le garder quand même" } },
            { "pickTitle", new[] { "Pick an open window", "Choisir une fenêtre ouverte" } },
            { "pickHint", new[] { "Click the window to add. Open the app first if it is not listed.", "Clique sur la fenêtre à ajouter. Ouvre l'appli d'abord si elle n'est pas dans la liste." } },
            { "pickNone", new[] { "No open window found.", "Aucune fenêtre ouverte trouvée." } },
            { "refresh", new[] { "Refresh", "Actualiser" } },

            { "secDisplay", new[] { "Display", "Affichage" } },
            { "secStart", new[] { "Start", "Démarrage" } },
            { "secRunning", new[] { "While it runs", "Pendant la rotation" } },
            { "secOnScreen", new[] { "On screen", "À l'écran" } },
            { "secQuit", new[] { "When you quit", "Quand tu quittes" } },
            { "bScreen", new[] { "Screen", "Écran" } },
            { "bScreenHint", new[] { "Where the rotation is shown.", "Où la rotation s'affiche." } },
            { "monMain", new[] { "Main screen", "Écran principal" } },
            { "monItem", new[] { "Screen {0} ({1} x {2})", "Écran {0} ({1} x {2})" } },
            { "monPrimary", new[] { "main", "principal" } },
            { "monMissing", new[] { "Not connected: {0}", "Non branché : {0}" } },
            { "bTransition", new[] { "Transition", "Transition" } },
            { "trFade", new[] { "Crossfade", "Fondu enchaîné" } },
            { "trBlack", new[] { "Fade through black", "Fondu au noir" } },
            { "trNone", new[] { "None", "Aucune" } },
            { "bTransitionMs", new[] { "Transition length", "Durée de la transition" } },
            { "bDefault", new[] { "Time for new screens", "Durée des nouveaux écrans" } },
            { "bDefaultHint", new[] { "Each screen can have its own time.", "Chaque écran peut avoir sa propre durée." } },
            { "bOnLaunch", new[] { "Start rotating when ScreenCycle opens", "Lancer la rotation à l'ouverture" } },
            { "bOnLaunchHint", new[] { "Otherwise it waits in the tray.", "Sinon il attend dans la zone de notification." } },
            { "bDelay", new[] { "Wait after Windows starts", "Attendre après le démarrage de Windows" } },
            { "bDelayHint", new[] { "Gives other apps time to open.", "Laisse le temps aux autres applis de s'ouvrir." } },
            { "bAwake", new[] { "Keep the screen on", "Garder l'écran allumé" } },
            { "bAwakeHint", new[] { "No sleep or screen saver.", "Pas de veille ni d'économiseur." } },
            { "bPause", new[] { "Pause when someone uses the PC", "Pause quand quelqu'un utilise le PC" } },
            { "bPauseHint", new[] { "Mouse or keyboard use pauses the rotation.", "La souris ou le clavier met la rotation en pause." } },
            { "bResume", new[] { "Resume after", "Reprendre après" } },
            { "bReopen", new[] { "Reopen closed screens", "Rouvrir les écrans fermés" } },
            { "bReopenHint", new[] { "If an app or page is closed, it opens again.", "Si une appli ou une page est fermée, elle se rouvre." } },
            { "bProgress", new[] { "Progress line", "Ligne de progression" } },
            { "bProgressHint", new[] { "A thin line shows the time left.", "Une fine ligne montre le temps restant." } },
            { "bMouse", new[] { "Move the pointer away", "Écarter le pointeur" } },
            { "bMouseHint", new[] { "Puts it in a corner of the screen.", "Le place dans un coin de l'écran." } },
            { "bTaskbar", new[] { "Hide the taskbar", "Masquer la barre des tâches" } },
            { "bTaskbarHint", new[] { "It comes back when ScreenCycle stops.", "Elle revient quand ScreenCycle s'arrête." } },
            { "bMessages", new[] { "Short messages", "Petits messages" } },
            { "bMessagesHint", new[] { "Shown when you pause, skip or stop.", "Affichés quand tu mets en pause, passes ou arrêtes." } },
            { "bClose", new[] { "Close the apps ScreenCycle opened", "Fermer les applis ouvertes par ScreenCycle" } },
            { "bCloseHint", new[] { "Windows that were already open stay open.", "Les fenêtres déjà ouvertes restent ouvertes." } },

            { "keysHint", new[] { "These shortcuts work everywhere, even while a screen is shown full screen. Click a box, then press the keys. Backspace clears it.", "Ces raccourcis marchent partout, même quand un écran est en plein écran. Clique sur une case, puis tape les touches. Retour arrière l'efface." } },
            { "hkPause", new[] { "Pause or resume", "Pause ou reprise" } },
            { "hkNext", new[] { "Next screen", "Écran suivant" } },
            { "hkPrev", new[] { "Previous screen", "Écran précédent" } },
            { "hkStartStop", new[] { "Start or stop", "Lancer ou arrêter" } },
            { "hkOpen", new[] { "Open ScreenCycle", "Ouvrir ScreenCycle" } },
            { "hkQuit", new[] { "Quit ScreenCycle", "Quitter ScreenCycle" } },
            { "keysReset", new[] { "Restore defaults", "Rétablir par défaut" } },
            { "keysDup", new[] { "{0} is already used for {1}.", "{0} est déjà utilisé pour {1}." } },
            { "keysBusy", new[] { "Used by another program: {0}", "Pris par un autre programme : {0}" } },
            { "hkBusyTitle", new[] { "Some shortcuts are not available", "Certains raccourcis ne sont pas disponibles" } },
            { "hkBusyText", new[] { "Used by another program: {0}. You can change them in ScreenCycle.", "Pris par un autre programme : {0}. Tu peux les changer dans ScreenCycle." } },
            { "recording", new[] { "Press keys", "Tape les touches" } },
            { "addModifier", new[] { "Add Ctrl, Alt or Shift", "Ajoute Ctrl, Alt ou Maj" } },
            { "none", new[] { "None", "Aucun" } },
            { "keyShift", new[] { "Shift", "Maj" } },
            { "keySpace", new[] { "Space", "Espace" } },
            { "keyEnter", new[] { "Enter", "Entrée" } },
            { "keyLeft", new[] { "Left", "Gauche" } },
            { "keyRight", new[] { "Right", "Droite" } },
            { "keyUp", new[] { "Up", "Haut" } },
            { "keyDown", new[] { "Down", "Bas" } },
            { "keyPageUp", new[] { "Page Up", "Page préc." } },
            { "keyPageDown", new[] { "Page Down", "Page suiv." } },

            { "secGeneral", new[] { "General", "Général" } },
            { "secShortcuts", new[] { "Shortcuts", "Raccourcis" } },
            { "secFiles", new[] { "Files", "Fichiers" } },
            { "language", new[] { "Language", "Langue" } },
            { "theme", new[] { "Theme", "Thème" } },
            { "light", new[] { "Light", "Clair" } },
            { "system", new[] { "System", "Système" } },
            { "dark", new[] { "Dark", "Sombre" } },
            { "startup", new[] { "Start with Windows", "Démarrer avec Windows" } },
            { "startupHint", new[] { "Opens in the tray when you sign in.", "S'ouvre dans la zone de notification à la connexion." } },
            { "settingsFile", new[] { "Settings file", "Fichier de paramètres" } },
            { "settingsFileHint", new[] { "Copy your screens to another PC.", "Copie tes écrans sur un autre PC." } },
            { "export", new[] { "Export", "Exporter" } },
            { "import", new[] { "Import", "Importer" } },
            { "exportTitle", new[] { "Export settings", "Exporter les paramètres" } },
            { "importTitle", new[] { "Import settings", "Importer les paramètres" } },
            { "importAsk", new[] { "This replaces your screens and settings with the ones in the file ({0} screens).", "Ça remplace tes écrans et paramètres par ceux du fichier ({0} écrans)." } },
            { "jsonFiles", new[] { "Settings file", "Fichier de paramètres" } },
            { "settingsFiles", new[] { "Settings files", "Fichiers de paramètres" } },
            { "fileError", new[] { "The file could not be used: {0}", "Le fichier n'a pas pu être utilisé : {0}" } },
            { "logs", new[] { "Logs folder", "Dossier des logs" } },
            { "logsHint", new[] { "One file per day, kept 14 days.", "Un fichier par jour, gardé 14 jours." } },
            { "open", new[] { "Open", "Ouvrir" } },
            { "install", new[] { "Install", "Installer" } },
            { "installTitle", new[] { "Install ScreenCycle", "Installer ScreenCycle" } },
            { "installHint", new[] { "Copies it to your apps with a shortcut.", "Le copie dans tes applis avec un raccourci." } },
            { "uninstall", new[] { "Uninstall", "Désinstaller" } },
            { "uninstallTitle", new[] { "Uninstall ScreenCycle", "Désinstaller ScreenCycle" } },
            { "uninstallHint", new[] { "Removes the app, its shortcuts and its files.", "Supprime l'appli, ses raccourcis et ses fichiers." } },
            { "uninstallAsk", new[] { "ScreenCycle, its shortcuts and its settings will be removed from this PC.", "ScreenCycle, ses raccourcis et ses paramètres seront supprimés de ce PC." } },
            { "uninstallDone", new[] { "ScreenCycle has been removed. Thanks for using it.", "ScreenCycle a été supprimé. Merci de l'avoir utilisé." } },
            { "saveErrorTitle", new[] { "Settings not saved", "Paramètres non enregistrés" } },
            { "saveError", new[] { "The settings could not be saved: {0}", "Les paramètres n'ont pas pu être enregistrés : {0}" } },

            { "versionLabel", new[] { "Version {0}", "Version {0}" } },
            { "about", new[] { "ScreenCycle turns any screen into a display board. It shows your websites, apps and windows full screen, one after the other.", "ScreenCycle transforme n'importe quel écran en panneau d'affichage. Il montre tes sites, applis et fenêtres en plein écran, l'un après l'autre." } },
            { "novaSub", new[] { "More apps and games on novafox.fr", "Plus d'applis et de jeux sur novafox.fr" } },

            { "wTitle", new[] { "Welcome to ScreenCycle", "Bienvenue dans ScreenCycle" } },
            { "wSub", new[] { "Choose how to set it up.", "Choisis comment l'installer." } },
            { "wInstall", new[] { "Install on this PC", "Installer sur ce PC" } },
            { "wInstallText", new[] { "Copies ScreenCycle to your apps, with shortcuts.", "Copie ScreenCycle dans tes applis, avec des raccourcis." } },
            { "wHere", new[] { "Run from this folder", "Lancer depuis ce dossier" } },
            { "wHereText", new[] { "Nothing is copied. Good for a USB stick.", "Rien n'est copié. Pratique pour une clé USB." } },
            { "change", new[] { "Change", "Changer" } },
            { "wDesktop", new[] { "Desktop shortcut", "Raccourci sur le bureau" } },
            { "wStartMenu", new[] { "Start menu shortcut", "Raccourci dans le menu Démarrer" } },
            { "wContinue", new[] { "Install and start", "Installer et démarrer" } },
            { "wStart", new[] { "Start ScreenCycle", "Démarrer ScreenCycle" } },
            { "wError", new[] { "ScreenCycle could not be installed. The logs folder has the details.", "ScreenCycle n'a pas pu être installé. Le dossier des logs a les détails." } },
            { "pickInstall", new[] { "Where should ScreenCycle be installed?", "Où installer ScreenCycle ?" } },

            { "mPause", new[] { "Pause", "Pause" } },
            { "mResume", new[] { "Resume", "Reprendre" } },
            { "mStart", new[] { "Start rotation", "Lancer la rotation" } },
            { "mStop", new[] { "Stop rotation", "Arrêter la rotation" } },
            { "mNext", new[] { "Next screen", "Écran suivant" } },
            { "mPrev", new[] { "Previous screen", "Écran précédent" } },
            { "mShow", new[] { "Show now", "Afficher maintenant" } },
            { "mOpen", new[] { "Open ScreenCycle", "Ouvrir ScreenCycle" } },
            { "mQuit", new[] { "Quit", "Quitter" } },
            { "startingIn", new[] { "ScreenCycle: starts in {0} s", "ScreenCycle : démarre dans {0} s" } },

            { "stPreparing", new[] { "Getting ready", "Préparation" } },
            { "stPaused", new[] { "Paused on {0}", "En pause sur {0}" } },
            { "stInUse", new[] { "Paused while in use, {0}", "En pause pendant l'utilisation, {0}" } },
            { "stShowing", new[] { "Showing {0}", "Affiche {0}" } },
            { "stStopped", new[] { "Stopped", "Arrêtée" } },
            { "nNothing", new[] { "Nothing to show yet. Add screens in ScreenCycle.", "Rien à afficher. Ajoute des écrans dans ScreenCycle." } },
            { "nResumed", new[] { "Rotation resumed", "Rotation reprise" } },
            { "nPaused", new[] { "Rotation paused", "Rotation en pause" } },
            { "nStopped", new[] { "Rotation stopped", "Rotation arrêtée" } },
            { "nNone", new[] { "No screen could be opened: {0}", "Aucun écran n'a pu s'ouvrir : {0}" } },
            { "nInUse", new[] { "Paused while you use the screen", "En pause pendant que tu utilises l'écran" } },
            { "spPreparing", new[] { "Getting your screens ready", "Préparation de tes écrans" } },
            { "spOpening", new[] { "Opening {0} ({1} of {2})", "Ouverture de {0} ({1} sur {2})" } },
            { "spCheck", new[] { "Check your screens in ScreenCycle.", "Vérifie tes écrans dans ScreenCycle." } },
            { "spNone", new[] { "Nothing could be opened", "Rien n'a pu s'ouvrir" } },
            { "badgeOpening", new[] { "Opening {0}", "Ouverture de {0}" } },
            { "eNoMatch", new[] { "No open window matches {0}", "Aucune fenêtre ouverte ne correspond à {0}" } },
            { "eNoUrl", new[] { "No web address set", "Aucune adresse web" } },
            { "eNoProgram", new[] { "No program set", "Aucun programme choisi" } },
            { "eNoWindow", new[] { "No window appeared within {0} s", "Aucune fenêtre n'est apparue en {0} s" } },
        };

        public static string T(string key)
        {
            string[] v;
            if (!texts.TryGetValue(key, out v)) return key;
            return Lang == "fr" ? v[1] : v[0];
        }

        public static string F(string key, params object[] args)
        {
            return string.Format(T(key), args);
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal sealed class MainForm : Form
    {
        private const int W = 880, H = 640, HeaderH = 64;
        private readonly TrayApp app;
        private float sc;
        private int tab;
        private Pane header, content;
        private Bitmap logo;
        private Panel list;
        private Panel dropLine;
        private Label summary, footHint, keyWarn;
        private readonly List<ScreenRow> rows = new List<ScreenRow>();
        private int dragFrom = -1, dropAt = -1;
        private readonly Dictionary<int, int> scrollMemory = new Dictionary<int, int>();
        private Panel scroller;

        public MainForm(TrayApp app, int tab)
        {
            this.app = app;
            this.tab = tab;
            Point cursor = Cursor.Position;
            sc = Native.ScaleAt(cursor);
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.Manual;
            AutoScaleMode = AutoScaleMode.None;
            DoubleBuffered = true;
            KeyPreview = true;
            ShowInTaskbar = true;
            Text = "ScreenCycle";
            Icon = Icons.MakeIcon(Math.Max(32, D(32)), IconState.Running);
            Size = new Size(D(W), D(H));
            Rectangle work = Screen.FromPoint(cursor).WorkingArea;
            Location = new Point(work.Left + (work.Width - Width) / 2, work.Top + Math.Max(0, (work.Height - Height) / 2));
            Build();
        }

        private int D(float v) { return (int)Math.Round(v * sc); }

        private AppConfig Cfg { get { return app.Cfg; } }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ClassStyle |= 0x20000;
                cp.Style |= 0x20000 | 0x80000;
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            Frame.Apply(Handle);
        }

        protected override void OnShown(EventArgs e)
        {
            base.OnShown(e);
            ActiveControl = null;
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == Native.WM_DPICHANGED)
            {
                sc = (m.WParam.ToInt32() & 0xFFFF) / 96f;
                Native.RECT r = (Native.RECT)Marshal.PtrToStructure(m.LParam, typeof(Native.RECT));
                Bounds = new Rectangle(r.Left, r.Top, D(W), D(H));
                Build();
                m.Result = IntPtr.Zero;
                return;
            }
            base.WndProc(ref m);
        }

        protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
        {
            if (keyData == Keys.Escape) { Close(); return true; }
            return base.ProcessCmdKey(ref msg, keyData);
        }

        public void ShowTab(int i)
        {
            if (i == tab) return;
            tab = i;
            Rebuild();
        }

        public void Rebuild()
        {
            if (IsDisposed) return;
            if (IsHandleCreated) BeginInvoke((Action)Build); else Build();
        }

        private void Build()
        {
            if (IsDisposed) return;
            if (scroller != null && !scroller.IsDisposed) scrollMemory[tab] = -scroller.AutoScrollPosition.Y;
            SuspendLayout();
            if (Size != new Size(D(W), D(H))) Size = new Size(D(W), D(H));
            Control[] old = new Control[Controls.Count];
            Controls.CopyTo(old, 0);
            Controls.Clear();
            foreach (Control c in old) c.Dispose();
            list = null;
            dropLine = null;
            summary = footHint = keyWarn = null;
            scroller = null;
            rows.Clear();

            Palette p = Theme.P;
            BackColor = p.Bg;
            if (logo != null) logo.Dispose();
            logo = Icons.App(D(30), IconState.Running);

            header = new Pane();
            header.Bounds = new Rectangle(0, 0, ClientSize.Width, D(HeaderH));
            header.BackColor = p.Bg;
            header.Paint += PaintHeader;
            header.MouseDown += Drag;

            Font hf = Fonts.Head(18f * sc);
            int x = D(60) + TextRenderer.MeasureText("ScreenCycle", hf, Size.Empty, TextFormatFlags.NoPadding).Width + D(16);
            string[] names = { L.T("tabScreens"), L.T("tabBehavior"), L.T("tabShortcuts"), L.T("tabSettings"), L.T("tabAbout") };
            for (int i = 0; i < names.Length; i++)
            {
                int index = i;
                TabPill t = new TabPill(sc, names[i], i == tab);
                t.Location = new Point(x, (header.Height - t.Height) / 2);
                t.Click += delegate { ShowTab(index); };
                header.Controls.Add(t);
                x = t.Right + D(2);
            }
            WinButton close = new WinButton(sc, false);
            close.Location = new Point(header.Width - D(15) - close.Width, (header.Height - close.Height) / 2);
            close.Click += delegate { Close(); };
            header.Controls.Add(close);
            WinButton min = new WinButton(sc, true);
            min.Location = new Point(close.Left - D(4) - min.Width, close.Top);
            min.Click += delegate { WindowState = FormWindowState.Minimized; };
            header.Controls.Add(min);

            content = new Pane();
            content.Bounds = new Rectangle(0, header.Bottom, ClientSize.Width, ClientSize.Height - header.Bottom);
            content.BackColor = p.Bg;
            content.MouseDown += Drag;

            switch (tab)
            {
                case 0: BuildScreens(); break;
                case 1: BuildBehavior(); break;
                case 2: BuildShortcuts(); break;
                case 3: BuildSettings(); break;
                default: BuildAbout(); break;
            }

            Controls.Add(content);
            Controls.Add(header);
            ResumeLayout();
            if (IsHandleCreated) Frame.Apply(Handle);
            int saved;
            if (scroller != null && scrollMemory.TryGetValue(tab, out saved)) scroller.AutoScrollPosition = new Point(0, saved);
            ActiveControl = null;
        }

        private void PaintHeader(object sender, PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            Palette p = Theme.P;
            Icons.Smooth(g);
            g.DrawImage(logo, D(20), (header.Height - logo.Height) / 2);
            TextRenderer.DrawText(g, "ScreenCycle", Fonts.Head(18f * sc), new Rectangle(D(60), 0, D(200), header.Height), p.Text,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);
            using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(sc))))
                g.DrawLine(pen, 0, header.Height - 1, header.Width, header.Height - 1);
        }

        private void Drag(object sender, MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left) Native.Drag(Handle);
        }

        private void Save(AppConfig work)
        {
            work.Normalize();
            app.Apply(work);
        }

        private AppConfig Work() { return Cfg.Clone(); }

        private Label AddRow(Card card, int top, int height, string title, string hint, Control control)
        {
            Palette p = Theme.P;
            control.Location = new Point(card.Width - D(20) - control.Width, top + (height - control.Height) / 2);
            Label t = Ui.Text(title, Fonts.Strong(14.5f * sc), p.Text, p.Surface);
            card.Controls.Add(t);
            card.Controls.Add(control);
            if (hint == null)
            {
                t.Location = new Point(D(20), top + (height - t.PreferredHeight) / 2);
                return null;
            }
            Label h = Ui.Text(hint, Fonts.Body(13f * sc), p.Muted, p.Surface);
            h.MaximumSize = new Size(control.Left - D(40), 0);
            int block = t.PreferredHeight + D(4) + h.PreferredHeight;
            t.Location = new Point(D(20), top + (height - block) / 2);
            h.Location = new Point(D(20), t.Top + t.PreferredHeight + D(4));
            card.Controls.Add(h);
            return h;
        }

        private sealed class RowSpec
        {
            public string Title, Hint;
            public Control Control;
            public RowSpec(string title, string hint, Control control) { Title = title; Hint = hint; Control = control; }
        }

        private int Section(Control parent, int y, int width, string heading, params RowSpec[] specs)
        {
            Palette p = Theme.P;
            int pad = D(24);
            if (heading != null)
            {
                Label h = Ui.Text(heading, Fonts.Head(15f * sc), p.Text, p.Bg);
                h.Location = new Point(pad + D(2), y);
                parent.Controls.Add(h);
                y = h.Bottom + D(10);
            }
            Card card = new Card(sc);
            card.Bounds = new Rectangle(pad, y, width, 10);
            parent.Controls.Add(card);
            int top = 0;
            for (int i = 0; i < specs.Length; i++)
            {
                RowSpec s = specs[i];
                int height = s.Hint == null ? D(56) : D(70);
                if (s.Hint != null)
                {
                    Label probe = Ui.Text(s.Hint, Fonts.Body(13f * sc), p.Muted, p.Surface);
                    probe.MaximumSize = new Size(width - s.Control.Width - D(80), 0);
                    int need = Ui.Text(s.Title, Fonts.Strong(14.5f * sc), p.Text, p.Surface).PreferredHeight + D(4) + probe.PreferredHeight + D(28);
                    probe.Dispose();
                    height = Math.Max(height, need);
                }
                if (i > 0) card.Dividers.Add(top);
                AddRow(card, top, height, s.Title, s.Hint, s.Control);
                top += height;
            }
            card.Height = top;
            return card.Bottom + D(26);
        }

        private Panel MakeScroller()
        {
            scroller = Ui.Scroller(new Rectangle(0, 0, content.Width, content.Height));
            scroller.MouseDown += Drag;
            content.Controls.Add(scroller);
            return scroller;
        }

        private int ScrollWidth { get { return content.Width - D(24) - Math.Max(D(24), SystemInformation.VerticalScrollBarWidth + D(10)); } }

        private void EndScroll(Panel s, int y)
        {
            Panel spacer = new Panel();
            spacer.Bounds = new Rectangle(0, y, 1, 1);
            spacer.BackColor = Theme.P.Bg;
            s.Controls.Add(spacer);
        }

        private void BuildScreens()
        {
            Palette p = Theme.P;
            int pad = D(24), cw = content.Width - 2 * pad;
            if (Cfg.Items.Count == 0)
            {
                BuildEmpty();
                return;
            }

            Label title = Ui.Text(L.T("screensTitle"), Fonts.Head(19f * sc), p.Text, p.Bg);
            title.Location = new Point(pad + D(2), D(20));
            content.Controls.Add(title);
            summary = Ui.Text(Summary(), Fonts.Body(13.5f * sc), p.Muted, p.Bg);
            summary.Location = new Point(pad + D(2), title.Bottom + D(2));
            content.Controls.Add(summary);
            PillButton add = new PillButton(sc, L.T("addScreen"), false, null, 40, Glyphs.Plus);
            add.Click += delegate { ShowAddMenu(add); };
            add.Location = new Point(pad + cw - add.Width, D(24));
            content.Controls.Add(add);

            int footH = D(84);
            Card card = new Card(sc);
            int top = summary.Bottom + D(16);
            int fit = Math.Max(1, (content.Height - top - footH - D(12)) / D(70));
            card.Bounds = new Rectangle(pad, top, cw, fit * D(70) + D(12));
            list = Ui.Scroller(new Rectangle(D(6), D(6), cw - D(12), card.Height - D(12)));
            list.BackColor = p.Surface;
            card.Controls.Add(list);
            content.Controls.Add(card);
            scroller = list;
            FillRows();

            PillButton start = new PillButton(sc, L.T("startRotation"), true, delegate { StartRotation(null); }, 44, Glyphs.Play);
            start.Location = new Point(pad + cw - start.Width, card.Bottom + (content.Height - card.Bottom - start.Height) / 2);
            content.Controls.Add(start);
            int left = pad + D(2);
            int right = start.Left - D(12);
            if (app.WasRunning)
            {
                PillButton keep = new PillButton(sc, L.T("keepStopped"), false, delegate { app.StopRequested = true; Close(); }, 44);
                keep.Location = new Point(start.Left - D(10) - keep.Width, start.Top);
                content.Controls.Add(keep);
                right = keep.Left - D(12);
            }
            footHint = Ui.Wrap(L.T(app.WasRunning ? "footPaused" : "footStopped"), Fonts.Body(13f * sc), p.Muted, p.Bg, right - left);
            footHint.Location = new Point(left, start.Top + (start.Height - footHint.PreferredHeight) / 2);
            content.Controls.Add(footHint);
            start.Enabled = Cfg.Items.Exists(delegate(RotationItem i) { return i.Enabled; });
        }

        private void BuildEmpty()
        {
            Palette p = Theme.P;
            int width = content.Width;
            Image nova = Program.LoadNova();
            int y = D(70);
            if (nova != null)
            {
                Bitmap b = new Bitmap(D(96), D(96));
                using (Graphics g = Graphics.FromImage(b))
                {
                    g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
                    g.DrawImage(nova, 0, 0, b.Width, b.Height);
                }
                nova.Dispose();
                ImageBox img = new ImageBox(sc, b);
                img.Location = new Point((width - img.Width) / 2, y);
                content.Controls.Add(img);
                y = img.Bottom + D(20);
            }
            Label t = Ui.Centered(L.T("emptyTitle"), Fonts.Head(22f * sc), p.Text, p.Bg, width, y);
            content.Controls.Add(t);
            int inner = D(460);
            Label s = Ui.Centered(L.T("emptyText"), Fonts.Body(14.5f * sc), p.Muted, p.Bg, inner, t.Bottom + D(8));
            s.Left = (width - inner) / 2;
            content.Controls.Add(s);
            PillButton add = new PillButton(sc, L.T("addFirst"), true, null, 44, Glyphs.Plus);
            add.Click += delegate { ShowAddMenu(add); };
            add.Location = new Point((width - add.Width) / 2, s.Bottom + D(26));
            content.Controls.Add(add);
        }

        private string Summary()
        {
            int on = 0, total = 0;
            foreach (RotationItem i in Cfg.Items) if (i.Enabled) { on++; total += i.DurationSeconds; }
            string count = Cfg.Items.Count == 1 ? L.T("sumOne") : L.F("sumMany", Cfg.Items.Count);
            if (on == 0) return count + ", " + L.T("sumNoneOn");
            return count + ", " + L.F("sumOn", on) + ", " + L.F("sumRound", Duration(total));
        }

        internal static string Duration(int s)
        {
            if (s < 60) return s + " s";
            if (s < 3600) return s % 60 == 0 ? (s / 60) + " min" : (s / 60) + " min " + (s % 60) + " s";
            int m = (s % 3600) / 60;
            return m == 0 ? (s / 3600) + " h" : (s / 3600) + " h " + m + " min";
        }

        private void FillRows()
        {
            int rowH = D(70);
            int width = list.Width - SystemInformation.VerticalScrollBarWidth - D(2);
            if (Cfg.Items.Count * rowH <= list.Height) width = list.Width;
            for (int i = 0; i < Cfg.Items.Count; i++)
            {
                int index = i;
                RotationItem it = Cfg.Items[i];
                ScreenRow r = new ScreenRow(sc, it, i < Cfg.Items.Count - 1);
                r.Bounds = new Rectangle(0, i * rowH, width, rowH);
                r.Toggled += delegate(bool on) { SetEnabled(index, on); };
                r.MoreClicked += delegate(Control from) { ShowRowMenu(index, from); };
                r.DoubleClick += delegate { Edit(index); };
                r.DragMove += delegate(Point screen) { DragRow(index, screen); };
                r.DragEnd += delegate(bool drop) { DragDone(drop); };
                rows.Add(r);
                list.Controls.Add(r);
            }
            dropLine = new Panel();
            dropLine.BackColor = Theme.P.Orange;
            dropLine.Visible = false;
            list.Controls.Add(dropLine);
            dropLine.BringToFront();
        }

        private void DragRow(int from, Point screen)
        {
            if (list == null) return;
            dragFrom = from;
            Point pt = list.PointToClient(screen);
            int rowH = D(70);
            int y = pt.Y - list.AutoScrollPosition.Y;
            int at = Math.Max(0, Math.Min(Cfg.Items.Count, (y + rowH / 2) / rowH));
            if (pt.Y < D(20) && list.VerticalScroll.Visible) list.AutoScrollPosition = new Point(0, Math.Max(0, -list.AutoScrollPosition.Y - D(12)));
            else if (pt.Y > list.Height - D(20) && list.VerticalScroll.Visible) list.AutoScrollPosition = new Point(0, -list.AutoScrollPosition.Y + D(12));
            dropAt = at;
            bool same = at == from || at == from + 1;
            dropLine.Visible = !same;
            if (!same)
            {
                int w = rows.Count > 0 ? rows[0].Width : list.Width;
                dropLine.Bounds = new Rectangle(D(10), at * rowH + list.AutoScrollPosition.Y - D(1), w - D(20), Math.Max(2, D(3)));
                dropLine.BringToFront();
            }
        }

        private void DragDone(bool drop)
        {
            if (dropLine != null) dropLine.Visible = false;
            int from = dragFrom, at = dropAt;
            dragFrom = dropAt = -1;
            if (!drop || from < 0 || at < 0 || at == from || at == from + 1) return;
            AppConfig work = Work();
            RotationItem it = work.Items[from];
            work.Items.RemoveAt(from);
            if (at > from) at--;
            work.Items.Insert(at, it);
            Save(work);
            Rebuild();
        }

        private void SetEnabled(int index, bool on)
        {
            AppConfig work = Work();
            if (index >= work.Items.Count) return;
            work.Items[index].Enabled = on;
            Save(work);
            if (summary != null) summary.Text = Summary();
            Rebuild();
        }

        private void ShowAddMenu(Control from)
        {
            ContextMenuStrip m = Ui.Menu(sc);
            Ui.Item(m, sc, L.T("kindWebsite"), true, delegate { Add(ItemKind.Website); });
            Ui.Item(m, sc, L.T("kindApp"), true, delegate { Add(ItemKind.Application); });
            Ui.Item(m, sc, L.T("kindWindow"), true, delegate { Add(ItemKind.Window); });
            m.Show(from, new Point(0, from.Height + D(4)));
        }

        private void ShowRowMenu(int index, Control from)
        {
            int count = Cfg.Items.Count;
            ContextMenuStrip m = Ui.Menu(sc);
            Ui.Item(m, sc, L.T("rEdit"), true, delegate { Edit(index); });
            Ui.Item(m, sc, L.T("rDuplicate"), true, delegate { Duplicate(index); });
            Ui.Item(m, sc, L.T("rStartHere"), Cfg.Items[index].Enabled, delegate { StartRotation(Cfg.Items[index].Id); });
            m.Items.Add(new ToolStripSeparator());
            Ui.Item(m, sc, L.T("rUp"), index > 0, delegate { MoveItem(index, index - 1); });
            Ui.Item(m, sc, L.T("rDown"), index < count - 1, delegate { MoveItem(index, index + 1); });
            m.Items.Add(new ToolStripSeparator());
            Ui.Item(m, sc, L.T("rRemove"), true, delegate { Remove(index); });
            m.Show(from, new Point(from.Width - m.PreferredSize.Width, from.Height + D(2)));
        }

        private void Add(ItemKind kind)
        {
            RotationItem it = new RotationItem();
            it.Kind = kind;
            it.DurationSeconds = Cfg.DefaultDurationSeconds;
            using (ItemEditorForm f = new ItemEditorForm(it, true))
            {
                if (f.ShowDialog(this) != DialogResult.OK) return;
                AppConfig work = Work();
                work.Items.Add(f.Result);
                Save(work);
            }
            scrollMemory[0] = int.MaxValue / 4;
            Rebuild();
        }

        private void Edit(int index)
        {
            if (index >= Cfg.Items.Count) return;
            using (ItemEditorForm f = new ItemEditorForm(Cfg.Items[index], false))
            {
                if (f.ShowDialog(this) != DialogResult.OK) return;
                AppConfig work = Work();
                work.Items[index] = f.Result;
                Save(work);
            }
            Rebuild();
        }

        private void Duplicate(int index)
        {
            AppConfig work = Work();
            RotationItem copy = work.Items[index].Clone();
            copy.Id = Guid.NewGuid().ToString("N");
            if (copy.Name.Length > 0) copy.Name = L.F("copyOf", copy.Name);
            work.Items.Insert(index + 1, copy);
            Save(work);
            Rebuild();
        }

        private void MoveItem(int from, int to)
        {
            AppConfig work = Work();
            RotationItem it = work.Items[from];
            work.Items.RemoveAt(from);
            work.Items.Insert(to, it);
            Save(work);
            Rebuild();
        }

        private void Remove(int index)
        {
            RotationItem it = Cfg.Items[index];
            if (!Dialogs.Confirm(this, L.T("removeTitle"), L.F("removeAsk", it.DisplayName), L.T("remove"), true)) return;
            AppConfig work = Work();
            work.Items.RemoveAt(index);
            Save(work);
            Rebuild();
        }

        private void StartRotation(string at)
        {
            app.StartRequested = true;
            app.StartAtItemId = at;
            Close();
        }

        public void ScrollTo(int y)
        {
            if (scroller != null) scroller.AutoScrollPosition = new Point(0, y);
        }

        public void RefreshStatus()
        {
            if (IsDisposed || footHint == null) return;
            footHint.Text = L.T(app.WasRunning ? "footPaused" : "footStopped");
        }

        private void BuildBehavior()
        {
            Panel s = MakeScroller();
            int width = ScrollWidth;
            int y = D(22);

            List<string> screenNames = new List<string>();
            List<string> devices = new List<string>();
            screenNames.Add(L.T("monMain"));
            devices.Add("");
            Screen[] all = Screen.AllScreens;
            for (int i = 0; i < all.Length; i++)
            {
                Screen sc2 = all[i];
                screenNames.Add(L.F("monItem", i + 1, sc2.Bounds.Width, sc2.Bounds.Height) + (sc2.Primary ? " " + L.T("monPrimary") : ""));
                devices.Add(sc2.DeviceName);
            }
            int mi = devices.FindIndex(delegate(string d) { return string.Equals(d, Cfg.MonitorDevice, StringComparison.OrdinalIgnoreCase); });
            if (mi < 0 && Cfg.MonitorDevice.Length > 0)
            {
                screenNames.Add(L.F("monMissing", Cfg.MonitorDevice));
                devices.Add(Cfg.MonitorDevice);
                mi = devices.Count - 1;
            }
            Choice monitor = new Choice(sc, screenNames.ToArray(), Math.Max(0, mi), D(280));
            monitor.Changed += delegate { AppConfig w = Work(); w.MonitorDevice = devices[monitor.SelectedIndex]; Save(w); };
            Choice transition = new Choice(sc, new[] { L.T("trFade"), L.T("trBlack"), L.T("trNone") }, (int)Cfg.Transition, D(220));
            NumberField trMs = new NumberField(sc, 0, 5000, Cfg.TransitionMs, "ms", D(130));
            trMs.Enabled = Cfg.Transition != TransitionKind.None;
            transition.Changed += delegate
            {
                AppConfig w = Work();
                w.Transition = (TransitionKind)transition.SelectedIndex;
                Save(w);
                trMs.Enabled = w.Transition != TransitionKind.None;
            };
            trMs.ValueChanged += delegate { AppConfig w = Work(); w.TransitionMs = trMs.Number; Save(w); };
            NumberField defSec = new NumberField(sc, 1, 86400, Cfg.DefaultDurationSeconds, L.T("unitSeconds"), D(130));
            defSec.ValueChanged += delegate { AppConfig w = Work(); w.DefaultDurationSeconds = defSec.Number; Save(w); };
            y = Section(s, y, width, L.T("secDisplay"),
                new RowSpec(L.T("bScreen"), L.T("bScreenHint"), monitor),
                new RowSpec(L.T("bTransition"), null, transition),
                new RowSpec(L.T("bTransitionMs"), null, trMs),
                new RowSpec(L.T("bDefault"), L.T("bDefaultHint"), defSec));

            Toggle onLaunch = BoolToggle(Cfg.StartRotationOnLaunch, delegate(AppConfig w, bool v) { w.StartRotationOnLaunch = v; });
            NumberField delay = new NumberField(sc, 0, 3600, Cfg.StartupDelaySeconds, L.T("unitSeconds"), D(130));
            delay.ValueChanged += delegate { AppConfig w = Work(); w.StartupDelaySeconds = delay.Number; Save(w); };
            y = Section(s, y, width, L.T("secStart"),
                new RowSpec(L.T("bOnLaunch"), L.T("bOnLaunchHint"), onLaunch),
                new RowSpec(L.T("bDelay"), L.T("bDelayHint"), delay));

            NumberField resume = new NumberField(sc, 1, 3600, Cfg.ResumeAfterIdleSeconds, L.T("unitSeconds"), D(130));
            resume.Enabled = Cfg.PauseOnUserActivity;
            resume.ValueChanged += delegate { AppConfig w = Work(); w.ResumeAfterIdleSeconds = resume.Number; Save(w); };
            Toggle pause = BoolToggle(Cfg.PauseOnUserActivity, delegate(AppConfig w, bool v) { w.PauseOnUserActivity = v; resume.Enabled = v; });
            y = Section(s, y, width, L.T("secRunning"),
                new RowSpec(L.T("bAwake"), L.T("bAwakeHint"), BoolToggle(Cfg.KeepScreenAwake, delegate(AppConfig w, bool v) { w.KeepScreenAwake = v; })),
                new RowSpec(L.T("bPause"), L.T("bPauseHint"), pause),
                new RowSpec(L.T("bResume"), null, resume),
                new RowSpec(L.T("bReopen"), L.T("bReopenHint"), BoolToggle(Cfg.RelaunchClosedItems, delegate(AppConfig w, bool v) { w.RelaunchClosedItems = v; })));

            y = Section(s, y, width, L.T("secOnScreen"),
                new RowSpec(L.T("bProgress"), L.T("bProgressHint"), BoolToggle(Cfg.ShowProgressBar, delegate(AppConfig w, bool v) { w.ShowProgressBar = v; })),
                new RowSpec(L.T("bMouse"), L.T("bMouseHint"), BoolToggle(Cfg.ParkMouseCursor, delegate(AppConfig w, bool v) { w.ParkMouseCursor = v; })),
                new RowSpec(L.T("bTaskbar"), L.T("bTaskbarHint"), BoolToggle(Cfg.AutoHideTaskbar, delegate(AppConfig w, bool v) { w.AutoHideTaskbar = v; })),
                new RowSpec(L.T("bMessages"), L.T("bMessagesHint"), BoolToggle(Cfg.ShowNotifications, delegate(AppConfig w, bool v) { w.ShowNotifications = v; })));

            y = Section(s, y, width, L.T("secQuit"),
                new RowSpec(L.T("bClose"), L.T("bCloseHint"), BoolToggle(Cfg.CloseLaunchedAppsOnExit, delegate(AppConfig w, bool v) { w.CloseLaunchedAppsOnExit = v; })));
            EndScroll(s, y - D(2));
        }

        private Toggle BoolToggle(bool value, Action<AppConfig, bool> set)
        {
            Toggle t = new Toggle(sc, value);
            t.Changed += delegate { AppConfig w = Work(); set(w, t.Checked); Save(w); };
            return t;
        }

        private void BuildShortcuts()
        {
            Palette p = Theme.P;
            int pad = D(24), cw = content.Width - 2 * pad;
            Label hint = Ui.Wrap(L.T("keysHint"), Fonts.Body(14f * sc), p.Muted, p.Bg, cw);
            hint.Location = new Point(pad + D(2), D(22));
            content.Controls.Add(hint);

            string[] names = { L.T("hkPause"), L.T("hkNext"), L.T("hkPrev"), L.T("hkStartStop"), L.T("hkOpen"), L.T("hkQuit") };
            HotkeySpec[] specs = Cfg.Hotkeys.All;
            int row = D(58);
            Card card = new Card(sc);
            card.Bounds = new Rectangle(pad, hint.Top + hint.PreferredHeight + D(18), cw, row * names.Length);
            for (int i = 0; i < names.Length; i++)
            {
                int index = i;
                if (i > 0) card.Dividers.Add(row * i);
                KeyBox box = new KeyBox(sc, specs[i]);
                box.Recording += app.SuspendHotkeys;
                box.Changed += delegate { SetKey(index, box); };
                AddRow(card, row * i, row, names[i], null, box);
            }
            content.Controls.Add(card);

            PillButton reset = new PillButton(sc, L.T("keysReset"), false, delegate
            {
                AppConfig w = Work();
                w.Hotkeys = new HotkeySet();
                Save(w);
                Rebuild();
            });
            reset.Location = new Point(pad + cw - reset.Width, card.Bottom + D(18));
            content.Controls.Add(reset);
            keyWarn = Ui.Wrap("", Fonts.Body(13.5f * sc), p.Danger, p.Bg, cw - reset.Width - D(20));
            keyWarn.Location = new Point(pad + D(2), reset.Top + D(10));
            content.Controls.Add(keyWarn);
            ShowKeyWarning(null);
        }

        private void SetKey(int index, KeyBox box)
        {
            HotkeySpec v = box.Value;
            HotkeySpec[] all = Cfg.Hotkeys.All;
            string[] names = { L.T("hkPause"), L.T("hkNext"), L.T("hkPrev"), L.T("hkStartStop"), L.T("hkOpen"), L.T("hkQuit") };
            if (!v.IsEmpty)
            {
                for (int i = 0; i < all.Length; i++)
                {
                    if (i != index && all[i].Serialize() == v.Serialize())
                    {
                        box.Value = all[index];
                        ShowKeyWarning(L.F("keysDup", v.Display(), names[i]));
                        return;
                    }
                }
            }
            AppConfig w = Work();
            switch (index)
            {
                case 0: w.Hotkeys.PauseResume = v; break;
                case 1: w.Hotkeys.Next = v; break;
                case 2: w.Hotkeys.Previous = v; break;
                case 3: w.Hotkeys.StartStop = v; break;
                case 4: w.Hotkeys.Settings = v; break;
                default: w.Hotkeys.Exit = v; break;
            }
            Save(w);
            ShowKeyWarning(null);
        }

        private void ShowKeyWarning(string text)
        {
            if (keyWarn == null) return;
            if (text == null && app.HotkeyFailures.Count > 0) text = L.F("keysBusy", string.Join(", ", app.HotkeyFailures.ToArray()));
            keyWarn.Text = text ?? "";
        }

        private void BuildSettings()
        {
            Panel s = MakeScroller();
            int width = ScrollWidth;
            int y = D(22);

            Segmented lang = new Segmented(sc, new[] { "English", "Français" }, Cfg.Language == "fr" ? 1 : 0);
            lang.Changed += delegate
            {
                string v = lang.SelectedIndex == 1 ? "fr" : "en";
                BeginInvoke((Action)delegate { AppConfig w = Work(); w.Language = v; Save(w); L.Lang = v; Build(); });
            };
            string[] modes = { "light", "system", "dark" };
            Segmented theme = new Segmented(sc, new[] { L.T("light"), L.T("system"), L.T("dark") }, Array.IndexOf(modes, Cfg.Theme));
            theme.Changed += delegate
            {
                string v = modes[theme.SelectedIndex];
                BeginInvoke((Action)delegate { AppConfig w = Work(); w.Theme = v; Save(w); Theme.Apply(v); Build(); });
            };
            Toggle startup = BoolToggle(Cfg.StartWithWindows, delegate(AppConfig w, bool v) { w.StartWithWindows = v; });
            y = Section(s, y, width, L.T("secGeneral"),
                new RowSpec(L.T("language"), null, lang),
                new RowSpec(L.T("theme"), null, theme),
                new RowSpec(L.T("startup"), L.T("startupHint"), startup));

            Toggle desk = new Toggle(sc, File.Exists(Install.DesktopPath));
            desk.Changed += delegate { Install.SetShortcut(true, desk.Checked); };
            Toggle menu = new Toggle(sc, File.Exists(Install.StartMenuPath));
            menu.Changed += delegate { Install.SetShortcut(false, menu.Checked); };
            if (Program.Packaged) y = Section(s, y, width, L.T("secShortcuts"), new RowSpec(L.T("wDesktop"), null, desk));
            else y = Section(s, y, width, L.T("secShortcuts"),
                new RowSpec(L.T("wDesktop"), null, desk),
                new RowSpec(L.T("wStartMenu"), null, menu));

            Pane files = new Pane();
            PillButton export = new PillButton(sc, L.T("export"), false, delegate { Export(); }, 34);
            PillButton import = new PillButton(sc, L.T("import"), false, delegate { Import(); }, 34);
            files.Size = new Size(export.Width + D(8) + import.Width, export.Height);
            files.BackColor = Theme.P.Surface;
            import.Location = new Point(0, 0);
            export.Location = new Point(import.Right + D(8), 0);
            files.Controls.Add(import);
            files.Controls.Add(export);
            PillButton logs = new PillButton(sc, L.T("open"), false, delegate { OpenLogs(); }, 34, Glyphs.Folder);
            Control installButton;
            string installTitle, installHint;
            if (Install.IsInstalledCopy)
            {
                installButton = new PillButton(sc, L.T("uninstall"), false, delegate { Uninstall(); }, 34);
                installTitle = L.T("uninstallTitle");
                installHint = L.T("uninstallHint");
            }
            else
            {
                installButton = new PillButton(sc, L.T("install"), false, delegate { InstallNow(); }, 34);
                installTitle = L.T("installTitle");
                installHint = L.T("installHint");
            }
            if (Program.Packaged) y = Section(s, y, width, L.T("secFiles"),
                new RowSpec(L.T("settingsFile"), L.T("settingsFileHint"), files),
                new RowSpec(L.T("logs"), L.T("logsHint"), logs));
            else y = Section(s, y, width, L.T("secFiles"),
                new RowSpec(L.T("settingsFile"), L.T("settingsFileHint"), files),
                new RowSpec(L.T("logs"), L.T("logsHint"), logs),
                new RowSpec(installTitle, installHint, installButton));
            EndScroll(s, y - D(2));
        }

        private void Export()
        {
            using (SaveFileDialog d = new SaveFileDialog())
            {
                d.Title = L.T("exportTitle");
                d.Filter = L.T("jsonFiles") + "|*.json";
                d.FileName = "ScreenCycle-settings.json";
                if (d.ShowDialog(this) != DialogResult.OK) return;
                try
                {
                    Cfg.SaveTo(d.FileName);
                    Log.Info("Settings exported to " + d.FileName);
                }
                catch (Exception ex)
                {
                    Log.Error("Export: " + ex.Message);
                    Dialogs.Info(this, L.T("exportTitle"), L.F("fileError", ex.Message));
                }
            }
        }

        private void Import()
        {
            using (OpenFileDialog d = new OpenFileDialog())
            {
                d.Title = L.T("importTitle");
                d.Filter = L.T("settingsFiles") + "|*.json;*.xml|" + L.T("allFiles") + "|*.*";
                if (d.ShowDialog(this) != DialogResult.OK) return;
                AppConfig c;
                try { c = AppConfig.LoadFrom(d.FileName); }
                catch (Exception ex)
                {
                    Log.Error("Import: " + ex.Message);
                    Dialogs.Info(this, L.T("importTitle"), L.F("fileError", ex.Message));
                    return;
                }
                if (!Dialogs.Confirm(this, L.T("importTitle"), L.F("importAsk", c.Items.Count), L.T("import"), false)) return;
                Save(c);
                L.Lang = c.Language;
                Theme.Apply(c.Theme);
                Log.Info("Settings imported from " + d.FileName);
                Rebuild();
            }
        }

        private void Uninstall()
        {
            if (!Dialogs.Confirm(this, L.T("uninstallTitle"), L.T("uninstallAsk"), L.T("uninstall"), true)) return;
            Install.Uninstall();
            Dialogs.Info(this, L.T("uninstallTitle"), L.T("uninstallDone"));
            app.ExitApp();
        }

        private void InstallNow()
        {
            string installed;
            DialogResult r;
            using (WelcomeForm w = new WelcomeForm(Cfg))
            {
                w.StartPosition = FormStartPosition.CenterParent;
                r = w.ShowDialog(this);
                installed = w.InstalledScript;
            }
            if (r != DialogResult.OK) return;
            if (installed != null)
            {
                Install.Launch(installed);
                app.ExitApp();
            }
            else Rebuild();
        }

        private void BuildAbout()
        {
            Palette p = Theme.P;
            int width = content.Width;
            ImageBox icon = new ImageBox(sc, Icons.App(D(88), IconState.Running));
            icon.Location = new Point((width - icon.Width) / 2, D(48));
            content.Controls.Add(icon);
            Label name = Ui.Centered("ScreenCycle", Fonts.Head(26f * sc), p.Text, p.Bg, width, icon.Bottom + D(16));
            content.Controls.Add(name);
            Label version = Ui.Centered(L.F("versionLabel", Program.Version), Fonts.Body(13.5f * sc), p.Muted, p.Bg, width, name.Bottom + D(2));
            content.Controls.Add(version);
            int inner = D(520);
            Label about = Ui.Centered(L.T("about"), Fonts.Body(15f * sc), p.Text, p.Bg, inner, version.Bottom + D(20));
            about.Left = (width - inner) / 2;
            content.Controls.Add(about);
            NovaLink nova = new NovaLink(sc, "NovaFox", L.T("novaSub"));
            nova.Location = new Point((width - nova.Width) / 2, content.Height - D(36) - nova.Height);
            content.Controls.Add(nova);
        }

        private static void OpenLogs()
        {
            try
            {
                Directory.CreateDirectory(Program.LogsDir);
                Process.Start("explorer.exe", "\"" + Program.LogsDir + "\"");
            }
            catch (Exception ex) { Log.Error("Could not open logs folder: " + ex.Message); }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing && logo != null) logo.Dispose();
            base.Dispose(disposing);
        }
    }

    internal sealed class ScreenRow : HoverRow
    {
        private readonly RotationItem item;
        private readonly bool divider;
        private readonly Toggle toggle;
        private readonly IconButton more;
        private bool dragging;
        private Point downAt;
        public event Action<bool> Toggled;
        public event Action<Control> MoreClicked;
        public event Action<Point> DragMove;
        public event Action<bool> DragEnd;

        public ScreenRow(float sc, RotationItem item, bool divider) : base(sc)
        {
            this.item = item;
            this.divider = divider;
            toggle = new Toggle(sc, item.Enabled);
            toggle.Changed += delegate { Action<bool> h = Toggled; if (h != null) BeginInvoke(h, toggle.Checked); };
            more = new IconButton(sc, Glyphs.More, L.T("rMore"), null);
            more.Click += delegate { Action<Control> h = MoreClicked; if (h != null) h(more); };
            Controls.Add(toggle);
            Controls.Add(more);
        }

        private Rectangle Grip { get { return new Rectangle(0, 0, D(38), Height); } }

        protected override void OnResize(EventArgs e)
        {
            base.OnResize(e);
            toggle.Location = new Point(D(38), (Height - toggle.Height) / 2);
            more.Location = new Point(Width - D(10) - more.Width, (Height - more.Height) / 2);
        }

        protected override void OnMouseMove(MouseEventArgs e)
        {
            base.OnMouseMove(e);
            Cursor = dragging || Grip.Contains(e.Location) ? Cursors.SizeAll : Cursors.Default;
            if (e.Button == MouseButtons.Left && downAt != Point.Empty)
            {
                if (!dragging && Math.Abs(e.Y - downAt.Y) > D(4)) dragging = true;
                if (dragging)
                {
                    Action<Point> h = DragMove;
                    if (h != null) h(PointToScreen(e.Location));
                }
            }
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button == MouseButtons.Left && Grip.Contains(e.Location)) downAt = e.Location;
            else downAt = Point.Empty;
        }

        protected override void OnMouseUp(MouseEventArgs e)
        {
            base.OnMouseUp(e);
            bool was = dragging;
            dragging = false;
            downAt = Point.Empty;
            if (was)
            {
                Action<bool> h = DragEnd;
                if (h != null) BeginInvoke(h, true);
            }
        }

        protected override void OnMouseCaptureChanged(EventArgs e)
        {
            base.OnMouseCaptureChanged(e);
            if (dragging && !Capture)
            {
                dragging = false;
                downAt = Point.Empty;
                Action<bool> h = DragEnd;
                if (h != null) h(false);
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            PaintBase(g);
            Palette p = Theme.P;
            bool on = item.Enabled;
            if (divider && !Hot)
                using (Pen pen = new Pen(p.Border, Math.Max(1f, (float)Math.Floor(Sc))))
                    g.DrawLine(pen, D(14), Height - 1, Width - D(14), Height - 1);
            Icons.Draw(g, Glyphs.Drag, new RectangleF(D(10), (Height - D(20)) / 2f, D(20), D(20)), Hot ? p.Muted : p.Faint, 1.6f * Sc);

            float cs = D(40);
            RectangleF circle = new RectangleF(D(104), (Height - cs) / 2f, cs, cs);
            using (System.Drawing.Drawing2D.GraphicsPath path = Icons.Rounded(circle, D(10)))
            using (SolidBrush br = new SolidBrush(on ? p.OrangeSoft : p.Surface2))
                g.FillPath(br, path);
            float gs = D(22);
            Icons.Draw(g, Icons.KindGlyph(item.Kind), new RectangleF(circle.X + (cs - gs) / 2, circle.Y + (cs - gs) / 2, gs, gs), on ? p.Orange : p.Faint, 1.7f * Sc);

            string right = MainForm.Duration(item.DurationSeconds) + "  ·  " + ModeName(item.Mode);
            Font rf = Fonts.Body(13f * Sc);
            int rw = TextRenderer.MeasureText(right, rf, Size.Empty, TextFormatFlags.NoPadding).Width;
            int rx = Width - D(56) - rw;
            TextRenderer.DrawText(g, right, rf, new Rectangle(rx, 0, rw + D(4), Height), on ? p.Muted : p.Faint,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding | TextFormatFlags.SingleLine);

            int tx = (int)circle.Right + D(14);
            int tw = rx - tx - D(20);
            string target = item.TargetDescription;
            if (string.IsNullOrEmpty(target) || target == item.DisplayName) target = KindName(item.Kind);
            TextRenderer.DrawText(g, item.DisplayName, Fonts.Strong(14.5f * Sc), new Rectangle(tx, D(13), tw, D(24)), on ? p.Text : p.Muted,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.EndEllipsis | TextFormatFlags.VerticalCenter);
            TextRenderer.DrawText(g, target, Fonts.Body(12.5f * Sc), new Rectangle(tx, D(37), tw, D(20)), on ? p.Muted : p.Faint,
                TextFormatFlags.NoPadding | TextFormatFlags.SingleLine | TextFormatFlags.PathEllipsis | TextFormatFlags.VerticalCenter);
        }

        private static string ModeName(WindowMode m)
        {
            return L.T(m == WindowMode.Fullscreen ? "modeFull" : m == WindowMode.Maximized ? "modeMax" : "modeAsIs");
        }

        private static string KindName(ItemKind k)
        {
            return L.T(k == ItemKind.Website ? "kindWebsite" : k == ItemKind.Application ? "kindApp" : "kindWindow");
        }
    }
}
'@,
@'
using System;
using System.Runtime.InteropServices;
using System.Text;

namespace ScreenCycle
{
    internal static class Native
    {
        public const int GWL_STYLE = -16;
        public const int GWL_EXSTYLE = -20;

        public const long WS_CAPTION = 0x00C00000L;
        public const long WS_THICKFRAME = 0x00040000L;
        public const long WS_MINIMIZEBOX = 0x00020000L;
        public const long WS_MAXIMIZEBOX = 0x00010000L;
        public const long WS_SYSMENU = 0x00080000L;
        public const long WS_POPUP = 0x80000000L;
        public const long WS_VISIBLE = 0x10000000L;

        public const long WS_EX_DLGMODALFRAME = 0x00000001L;
        public const long WS_EX_TOPMOST = 0x00000008L;
        public const long WS_EX_TRANSPARENT = 0x00000020L;
        public const long WS_EX_TOOLWINDOW = 0x00000080L;
        public const long WS_EX_WINDOWEDGE = 0x00000100L;
        public const long WS_EX_CLIENTEDGE = 0x00000200L;
        public const long WS_EX_APPWINDOW = 0x00040000L;
        public const long WS_EX_STATICEDGE = 0x00020000L;
        public const long WS_EX_LAYERED = 0x00080000L;
        public const long WS_EX_NOACTIVATE = 0x08000000L;

        public const int SW_HIDE = 0;
        public const int SW_SHOWNORMAL = 1;
        public const int SW_SHOWMAXIMIZED = 3;
        public const int SW_SHOW = 5;
        public const int SW_MINIMIZE = 6;
        public const int SW_SHOWNOACTIVATE = 4;
        public const int SW_RESTORE = 9;

        public const uint SWP_NOSIZE = 0x0001;
        public const uint SWP_NOMOVE = 0x0002;
        public const uint SWP_NOZORDER = 0x0004;
        public const uint SWP_NOACTIVATE = 0x0010;
        public const uint SWP_FRAMECHANGED = 0x0020;
        public const uint SWP_SHOWWINDOW = 0x0040;
        public const uint SWP_NOOWNERZORDER = 0x0200;
        public const uint SWP_ASYNCWINDOWPOS = 0x4000;

        public static readonly IntPtr HWND_TOP = IntPtr.Zero;
        public static readonly IntPtr HWND_TOPMOST = new IntPtr(-1);
        public static readonly IntPtr HWND_NOTOPMOST = new IntPtr(-2);

        public const uint GW_OWNER = 4;
        public const int WM_CLOSE = 0x0010;
        public const int WM_HOTKEY = 0x0312;

        public const uint MOD_ALT = 0x0001;
        public const uint MOD_CONTROL = 0x0002;
        public const uint MOD_SHIFT = 0x0004;
        public const uint MOD_WIN = 0x0008;
        public const uint MOD_NOREPEAT = 0x4000;

        public const uint ES_CONTINUOUS = 0x80000000;
        public const uint ES_SYSTEM_REQUIRED = 0x00000001;
        public const uint ES_DISPLAY_REQUIRED = 0x00000002;

        public const int DWMWA_CLOAKED = 14;

        public const uint PROCESS_QUERY_LIMITED_INFORMATION = 0x1000;
        public const uint TH32CS_SNAPPROCESS = 0x00000002;

        public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

        [StructLayout(LayoutKind.Sequential)]
        public struct RECT
        {
            public int Left, Top, Right, Bottom;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct POINT
        {
            public int X, Y;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct WINDOWPLACEMENT
        {
            public int length;
            public int flags;
            public int showCmd;
            public POINT ptMinPosition;
            public POINT ptMaxPosition;
            public RECT rcNormalPosition;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct LASTINPUTINFO
        {
            public uint cbSize;
            public uint dwTime;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct INPUT
        {
            public uint type;
            public INPUTUNION u;
        }

        [StructLayout(LayoutKind.Explicit)]
        public struct INPUTUNION
        {
            [FieldOffset(0)] public MOUSEINPUT mi;
            [FieldOffset(0)] public KEYBDINPUT ki;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct MOUSEINPUT
        {
            public int dx, dy;
            public uint mouseData, dwFlags, time;
            public IntPtr dwExtraInfo;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct KEYBDINPUT
        {
            public ushort wVk, wScan;
            public uint dwFlags, time;
            public IntPtr dwExtraInfo;
        }

        public const uint INPUT_MOUSE = 0;
        public const uint INPUT_KEYBOARD = 1;
        public const uint MOUSEEVENTF_MOVE = 0x0001;
        public const uint KEYEVENTF_KEYUP = 0x0002;

        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        public struct PROCESSENTRY32
        {
            public uint dwSize;
            public uint cntUsage;
            public uint th32ProcessID;
            public IntPtr th32DefaultHeapID;
            public uint th32ModuleID;
            public uint cntThreads;
            public uint th32ParentProcessID;
            public int pcPriClassBase;
            public uint dwFlags;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)]
            public string szExeFile;
        }

        [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc cb, IntPtr lParam);
        [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hWnd, uint cmd);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
        [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr hWnd);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
        [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
        [DllImport("user32.dll")] public static extern void SwitchToThisWindow(IntPtr hWnd, bool altTab);
        [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
        [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
        [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
        [DllImport("user32.dll")] public static extern bool GetWindowPlacement(IntPtr hWnd, ref WINDOWPLACEMENT wp);
        [DllImport("user32.dll")] public static extern bool SetWindowPlacement(IntPtr hWnd, ref WINDOWPLACEMENT wp);
        [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool attach);
        [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
        [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, int msg, IntPtr wp, IntPtr lp);
        [DllImport("user32.dll")] public static extern bool RegisterHotKey(IntPtr hWnd, int id, uint mods, uint vk);
        [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr hWnd, int id);
        [DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LASTINPUTINFO lii);
        [DllImport("user32.dll")] public static extern uint SendInput(uint n, INPUT[] inputs, int size);
        [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
        [DllImport("user32.dll")] public static extern bool AllowSetForegroundWindow(int pid);
        [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr value);
        [DllImport("user32.dll")] public static extern bool LockSetForegroundWindow(uint code);

        [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")] private static extern IntPtr GetWindowLongPtr64(IntPtr h, int idx);
        [DllImport("user32.dll", EntryPoint = "GetWindowLongW")] private static extern int GetWindowLong32(IntPtr h, int idx);
        [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW")] private static extern IntPtr SetWindowLongPtr64(IntPtr h, int idx, IntPtr v);
        [DllImport("user32.dll", EntryPoint = "SetWindowLongW")] private static extern int SetWindowLong32(IntPtr h, int idx, int v);

        public static long GetWindowLong(IntPtr h, int idx)
        {
            if (IntPtr.Size == 8) return GetWindowLongPtr64(h, idx).ToInt64();
            return (uint)GetWindowLong32(h, idx);
        }

        public static void SetWindowLong(IntPtr h, int idx, long value)
        {
            if (IntPtr.Size == 8) SetWindowLongPtr64(h, idx, new IntPtr(value));
            else SetWindowLong32(h, idx, unchecked((int)(uint)value));
        }

        [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hWnd, int attr, out int value, int size);

        [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint flags);
        [DllImport("kernel32.dll", SetLastError = true)] public static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
        [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern bool QueryFullProcessImageName(IntPtr h, int flags, StringBuilder sb, ref int size);
        [DllImport("kernel32.dll", SetLastError = true)] public static extern IntPtr CreateToolhelp32Snapshot(uint flags, uint pid);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern bool Process32First(IntPtr snap, ref PROCESSENTRY32 pe);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] public static extern bool Process32Next(IntPtr snap, ref PROCESSENTRY32 pe);

        [DllImport("user32.dll")] public static extern bool DestroyIcon(IntPtr h);
        [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)] public static extern int SetWindowTheme(IntPtr hWnd, string app, string idList);
        [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hWnd, int attr, ref int value, int size);
        [DllImport("user32.dll")] public static extern short GetKeyState(int key);
        [DllImport("dwmapi.dll")] public static extern int DwmFlush();
        [DllImport("user32.dll")] public static extern bool ReleaseCapture();
        [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr w, IntPtr l);
        [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
        [DllImport("user32.dll")] public static extern IntPtr MonitorFromPoint(POINT p, uint flags);
        [DllImport("shcore.dll")] public static extern int GetDpiForMonitor(IntPtr monitor, int type, out uint dpiX, out uint dpiY);

        public const int WM_NCLBUTTONDOWN = 0xA1, HTCAPTION = 2, WM_DPICHANGED = 0x2E0;

        public static float ScaleAt(System.Drawing.Point pt)
        {
            try
            {
                POINT p = new POINT();
                p.X = pt.X;
                p.Y = pt.Y;
                IntPtr m = MonitorFromPoint(p, 2);
                uint dx, dy;
                if (GetDpiForMonitor(m, 0, out dx, out dy) == 0 && dx > 0) return dx / 96f;
            }
            catch { }
            return 1f;
        }

        public static float ScaleAtCursor()
        {
            return ScaleAt(System.Windows.Forms.Cursor.Position);
        }

        public static void Drag(IntPtr hwnd)
        {
            ReleaseCapture();
            SendMessage(hwnd, WM_NCLBUTTONDOWN, new IntPtr(HTCAPTION), IntPtr.Zero);
        }

        public static uint IdleMilliseconds()
        {
            LASTINPUTINFO lii = new LASTINPUTINFO();
            lii.cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO));
            if (!GetLastInputInfo(ref lii)) return 0;
            return unchecked((uint)Environment.TickCount - lii.dwTime);
        }
    }
}
'@,
@'
using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal class GhostForm : Form
    {
        [DllImport("user32.dll")] private static extern bool SetLayeredWindowAttributes(IntPtr h, uint key, byte alpha, uint flags);
        private const uint LWA_ALPHA = 0x2;
        private byte alpha = 255;

        public GhostForm()
        {
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.Manual;
            TopMost = true;
            AutoScaleMode = AutoScaleMode.None;
            BackColor = Color.Black;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint, true);
        }

        protected override bool ShowWithoutActivation { get { return true; } }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= (int)(Native.WS_EX_TOOLWINDOW | Native.WS_EX_NOACTIVATE | Native.WS_EX_TOPMOST | Native.WS_EX_LAYERED | Native.WS_EX_TRANSPARENT);
                return cp;
            }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            SetLayeredWindowAttributes(Handle, 0, alpha, LWA_ALPHA);
        }

        public byte Alpha
        {
            get { return alpha; }
            set
            {
                alpha = value;
                if (IsHandleCreated) SetLayeredWindowAttributes(Handle, 0, alpha, LWA_ALPHA);
            }
        }

        public void ShowReady(byte alpha)
        {
            Alpha = 0;
            ShowNoActivate();
            Invalidate();
            Update();
            try { Native.DwmFlush(); } catch { }
            Alpha = alpha;
        }

        public void ShowNoActivate()
        {
            if (!Visible)
            {
                Show();
            }
            Native.SetWindowPos(Handle, Native.HWND_TOPMOST, 0, 0, 0, 0, Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE | Native.SWP_SHOWWINDOW);
        }

        protected const int WM_MOUSEACTIVATE = 0x21;
        protected const int MA_NOACTIVATE = 3;
        protected override void WndProc(ref Message m)
        {
            if (m.Msg == WM_MOUSEACTIVATE) { m.Result = (IntPtr)MA_NOACTIVATE; return; }
            base.WndProc(ref m);
        }

        public static double Ease(double t)
        {
            if (t <= 0) return 0;
            if (t >= 1) return 1;
            return t < 0.5 ? 4 * t * t * t : 1 - Math.Pow(-2 * t + 2, 3) / 2;
        }

        public async Task AnimateAlpha(byte from, byte to, int ms)
        {
            if (ms <= 0) { Alpha = to; return; }
            Stopwatch sw = Stopwatch.StartNew();
            while (true)
            {
                double t = sw.ElapsedMilliseconds / (double)ms;
                double e = Ease(t);
                Alpha = (byte)Math.Round(from + (to - from) * e);
                if (t >= 1) break;
                await Task.Delay(10);
            }
            Alpha = to;
        }
    }

    internal sealed class ScreenOverlay : GhostForm
    {
        private Bitmap image;
        private string title = "", subtitle = "";
        private bool splash;
        private float spinnerAngle;
        private readonly Timer spinTimer;

        public ScreenOverlay()
        {
            spinTimer = new Timer();
            spinTimer.Interval = 30;
            spinTimer.Tick += delegate { spinnerAngle = (spinnerAngle + 9) % 360; Invalidate(); };
        }

        public void Place(Rectangle bounds)
        {
            Bounds = bounds;
            if (IsHandleCreated)
                Native.SetWindowPos(Handle, Native.HWND_TOPMOST, bounds.X, bounds.Y, bounds.Width, bounds.Height, Native.SWP_NOACTIVATE);
        }

        public bool CaptureScreen(Rectangle bounds)
        {
            try
            {
                Bitmap bmp = new Bitmap(bounds.Width, bounds.Height, System.Drawing.Imaging.PixelFormat.Format32bppRgb);
                using (Graphics g = Graphics.FromImage(bmp))
                    g.CopyFromScreen(bounds.Location, Point.Empty, bounds.Size, CopyPixelOperation.SourceCopy);
                SetImage(bmp);
                return true;
            }
            catch (Exception ex)
            {
                Log.Warn("Screen capture failed: " + ex.Message);
                SetImage(null);
                return false;
            }
        }

        public void SetImage(Bitmap bmp)
        {
            if (image != null && image != bmp) image.Dispose();
            image = bmp;
            splash = false;
            spinTimer.Stop();
            Invalidate();
        }

        public void SetBlack()
        {
            SetImage(null);
        }

        public void SetSplash(string t, string sub)
        {
            if (image != null) { image.Dispose(); image = null; }
            title = t ?? "";
            subtitle = sub ?? "";
            splash = true;
            if (!spinTimer.Enabled) spinTimer.Start();
            Invalidate();
        }

        public void SetLoadingBadge(string text)
        {
            subtitle = text ?? "";
            if (!spinTimer.Enabled) spinTimer.Start();
            Invalidate();
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            if (image != null)
            {
                g.InterpolationMode = InterpolationMode.NearestNeighbor;
                g.DrawImageUnscaled(image, 0, 0);
                if (spinTimer.Enabled && subtitle.Length > 0) DrawBadge(g);
                return;
            }
            g.Clear(splash ? Theme.Charcoal : Color.Black);
            if (!splash) return;

            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            float scale = Height / 1080f;
            if (scale < 0.5f) scale = 0.5f;
            int cx = Width / 2, cy = Height / 2;

            using (Bitmap logo = Icons.App((int)(120 * scale), IconState.Running))
                g.DrawImage(logo, cx - logo.Width / 2, cy - logo.Height - (int)(40 * scale));

            DrawSpinner(g, new PointF(cx, cy + 10 * scale), 18 * scale, 3.5f * scale);

            Font f = Fonts.Head(26 * scale);
            Font f2 = Fonts.Body(18 * scale);
            using (StringFormat sf = new StringFormat { Alignment = StringAlignment.Center })
            {
                using (SolidBrush tb = new SolidBrush(Theme.OffWhite)) g.DrawString(title, f, tb, new RectangleF(0, cy + 50 * scale, Width, 40 * scale), sf);
                using (SolidBrush b = new SolidBrush(Color.FromArgb(170, Theme.OffWhite)))
                    g.DrawString(subtitle, f2, b, new RectangleF(0, cy + 92 * scale, Width, 30 * scale), sf);
            }
        }

        private void DrawSpinner(Graphics g, PointF c, float r, float w)
        {
            using (Pen bg = new Pen(Color.FromArgb(50, Theme.OffWhite), w))
                g.DrawEllipse(bg, c.X - r, c.Y - r, r * 2, r * 2);
            using (Pen p = new Pen(Theme.Orange, w))
            {
                p.StartCap = LineCap.Round; p.EndCap = LineCap.Round;
                g.DrawArc(p, c.X - r, c.Y - r, r * 2, r * 2, spinnerAngle, 90);
            }
        }

        private void DrawBadge(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            float scale = Math.Max(0.6f, Height / 1080f);
            Font f = Fonts.Body(16 * scale);
            {
                SizeF ts = g.MeasureString(subtitle, f);
                float h = 44 * scale, w = ts.Width + 70 * scale;
                RectangleF box = new RectangleF((Width - w) / 2, Height - h - 40 * scale, w, h);
                using (GraphicsPath gp = Icons.Rounded(box, h / 2))
                using (SolidBrush b = new SolidBrush(Color.FromArgb(225, Theme.Charcoal)))
                    g.FillPath(b, gp);
                DrawSpinner(g, new PointF(box.X + 24 * scale, box.Y + h / 2), 8 * scale, 2.5f * scale);
                using (SolidBrush sb = new SolidBrush(Theme.OffWhite)) g.DrawString(subtitle, f, sb, box.X + 44 * scale, box.Y + (h - ts.Height) / 2);
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                spinTimer.Dispose();
                if (image != null) { image.Dispose(); image = null; }
            }
            base.Dispose(disposing);
        }
    }

    internal sealed class OsdForm : GhostForm
    {
        private string text = "";
        private string icon = "";
        private int hideGeneration;

        public OsdForm()
        {
            BackColor = Theme.Charcoal;
        }

        public async void Flash(Rectangle monitor, string glyph, string message)
        {
            text = message ?? "";
            icon = glyph ?? "";
            float scale = Math.Max(0.75f, monitor.Height / 1080f);
            Font f = MainFont(scale);
            using (Graphics g = CreateGraphics())
            {
                SizeF s = g.MeasureString(text, f);
                int w = (int)(s.Width + (icon.Length > 0 ? 90 : 56) * scale);
                int h = (int)(64 * scale);
                Bounds = new Rectangle(monitor.X + (monitor.Width - w) / 2, monitor.Bottom - h - (int)(80 * scale), w, h);
            }
            Region = new Region(Icons.Rounded(new RectangleF(0, 0, Width, Height), Height / 2f));
            Invalidate();
            int gen = ++hideGeneration;
            Alpha = 0;
            ShowNoActivate();
            await AnimateAlpha(0, 235, 120);
            await Task.Delay(1300);
            if (gen != hideGeneration) return;
            await AnimateAlpha(235, 0, 350);
            if (gen != hideGeneration) return;
            Hide();
        }

        private static Font MainFont(float scale)
        {
            return Fonts.Strong(20 * scale);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            Graphics g = e.Graphics;
            g.Clear(BackColor);
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            float scale = Height / 64f;
            Font f = MainFont(scale);
            {
                SizeF s = g.MeasureString(text, f);
                float x = 28 * scale;
                if (icon.Length > 0)
                {
                    using (Font fi = new Font("Segoe MDL2 Assets", 18 * scale, GraphicsUnit.Pixel))
                    using (SolidBrush b = new SolidBrush(Theme.Orange))
                    {
                        SizeF si = g.MeasureString(icon, fi);
                        g.DrawString(icon, fi, b, x, (Height - si.Height) / 2 + 1 * scale);
                    }
                    x += 34 * scale;
                }
                using (SolidBrush tb = new SolidBrush(Theme.OffWhite)) g.DrawString(text, f, tb, x, (Height - s.Height) / 2);
            }
        }
    }

    internal sealed class ProgressStrip : GhostForm
    {
        private double progress;

        public ProgressStrip()
        {
            BackColor = Color.Black;
        }

        public void Place(Rectangle monitor)
        {
            int h = Math.Max(3, monitor.Height / 270);
            Rectangle b = new Rectangle(monitor.X, monitor.Bottom - h, monitor.Width, h);
            if (Bounds != b) Bounds = b;
        }

        public double Progress
        {
            get { return progress; }
            set
            {
                value = Math.Max(0, Math.Min(1, value));
                if (Math.Abs(value - progress) * Width < 0.5 && value != 0) return;
                progress = value;
                Invalidate();
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            e.Graphics.Clear(Color.FromArgb(20, 20, 20));
            int w = (int)Math.Round(Width * progress);
            if (w > 0)
                using (SolidBrush b = new SolidBrush(Theme.Orange))
                    e.Graphics.FillRectangle(b, 0, 0, w, Height);
        }
    }
}
'@,
@'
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
[assembly: AssemblyVersion("1.2.0.0")]
[assembly: AssemblyFileVersion("1.2.0.0")]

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
'@,
@'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace ScreenCycle
{
    internal enum RotatorState { Stopped, Preparing, Running }

    internal sealed class Rotator : IDisposable
    {
        private AppConfig cfg;
        private readonly Dictionary<string, ItemRuntime> byId = new Dictionary<string, ItemRuntime>();
        private readonly Dictionary<string, string> signatures = new Dictionary<string, string>();
        private List<ItemRuntime> order = new List<ItemRuntime>();

        private readonly ScreenOverlay overlay = new ScreenOverlay();
        private readonly OsdForm osd = new OsdForm();
        private readonly ProgressStrip strip = new ProgressStrip();
        private readonly Timer timer = new Timer();
        private readonly Stopwatch clock = Stopwatch.StartNew();

        private long lastTickMs;
        private long lastWatchdogMs;
        private int current = -1;
        private double elapsedMs;
        private bool busy;
        private int generation;
        private bool awake;
        private bool overlayUp;
        private IntPtr topmostHwnd;
        private long lastFocusRetryMs;
        private IntPtr loggedLostTopmost;
        private IntPtr lastIntruder;
        private static readonly bool testNoFocus = Environment.GetEnvironmentVariable("SCREENCYCLE_TEST_NOFOCUS") == "1";

        public RotatorState State { get; private set; }
        public bool UserPaused { get; private set; }
        public bool ActivityPaused { get; private set; }
        public bool IsPaused { get { return UserPaused || ActivityPaused; } }
        public event EventHandler StateChanged;

        public Rotator(AppConfig config)
        {
            cfg = config;
            State = RotatorState.Stopped;
            strip.Alpha = 220;
            timer.Interval = 40;
            timer.Tick += OnTick;
            timer.Start();
            Rebuild();
        }

        public List<RotationItem> ActiveItems
        {
            get
            {
                List<RotationItem> l = new List<RotationItem>();
                foreach (ItemRuntime r in order) l.Add(r.Item);
                return l;
            }
        }

        public RotationItem CurrentItem
        {
            get { return current >= 0 && current < order.Count ? order[current].Item : null; }
        }

        public double SecondsLeft
        {
            get
            {
                RotationItem i = CurrentItem;
                if (i == null) return 0;
                return Math.Max(0, i.DurationSeconds - elapsedMs / 1000.0);
            }
        }

        public string StatusText
        {
            get
            {
                switch (State)
                {
                    case RotatorState.Preparing: return L.T("stPreparing");
                    case RotatorState.Running:
                        RotationItem c = CurrentItem;
                        string name = c != null ? c.DisplayName : "";
                        if (UserPaused) return L.F("stPaused", name);
                        if (ActivityPaused) return L.F("stInUse", name);
                        return L.F("stShowing", name);
                    default: return L.T("stStopped");
                }
            }
        }

        private Rectangle Bounds
        {
            get { return WindowTools.ResolveScreen(cfg.MonitorDevice).Bounds; }
        }

        private void Raise()
        {
            EventHandler h = StateChanged;
            if (h != null) h(this, EventArgs.Empty);
        }

        public void Notify(string glyph, string text)
        {
            if (!cfg.ShowNotifications) return;
            try { osd.Flash(Bounds, glyph, text); } catch (Exception ex) { Log.Warn("OSD: " + ex.Message); }
        }

        public void ApplyConfig(AppConfig config)
        {
            cfg = config;
            Rebuild();
            Raise();
        }

        private void Rebuild()
        {
            HashSet<string> keep = new HashSet<string>();
            List<ItemRuntime> newOrder = new List<ItemRuntime>();
            foreach (RotationItem item in cfg.Items)
            {
                keep.Add(item.Id);
                string sig = ItemRuntime.Signature(item);
                ItemRuntime rt;
                string oldSig;
                if (byId.TryGetValue(item.Id, out rt) && signatures.TryGetValue(item.Id, out oldSig) && oldSig == sig)
                {
                    rt.Item = item;
                }
                else
                {
                    if (rt != null) rt.Release(true);
                    rt = new ItemRuntime(item);
                    byId[item.Id] = rt;
                    signatures[item.Id] = sig;
                }
                if (item.Enabled) newOrder.Add(rt);
                else if (rt.IsAlive) rt.RestoreIfAdopted();
            }
            foreach (string id in new List<string>(byId.Keys))
            {
                if (keep.Contains(id)) continue;
                byId[id].Release(true);
                byId.Remove(id);
                signatures.Remove(id);
            }

            RotationItem cur = CurrentItem;
            order = newOrder;
            current = -1;
            if (cur != null)
                for (int i = 0; i < order.Count; i++) if (order[i].Item.Id == cur.Id) current = i;
        }

        private HashSet<IntPtr> ClaimedExcept(ItemRuntime except)
        {
            HashSet<IntPtr> set = new HashSet<IntPtr>();
            foreach (ItemRuntime r in byId.Values)
                if (r != except && r.IsAlive) set.Add(r.Hwnd);
            return set;
        }

        public void Start(string startItemId)
        {
            if (State != RotatorState.Stopped) return;
            if (order.Count == 0)
            {
                Notify("", L.T("nNothing"));
                return;
            }
            int start = 0;
            if (startItemId != null)
            {
                for (int i = 0; i < order.Count; i++) if (order[i].Item.Id == startItemId) start = i;
            }
            else if (current >= 0) start = current;

            generation++;
            UserPaused = false;
            ActivityPaused = false;
            State = RotatorState.Preparing;
            SetAwake(cfg.KeepScreenAwake);
            if (cfg.AutoHideTaskbar) Taskbar.BeginAutoHide();
            Log.Info("Rotation starting (" + order.Count + " items)");
            Raise();
            PrepareAndRun(generation, start);
        }

        public void Stop()
        {
            if (State == RotatorState.Stopped) return;
            generation++;
            State = RotatorState.Stopped;
            UserPaused = false;
            ActivityPaused = false;
            HideOverlay();
            strip.Hide();
            SetAwake(false);
            ClearTopmost();
            Taskbar.EndAutoHide();
            foreach (ItemRuntime r in byId.Values)
            {
                if (r.IsAlive) Taskbar.MarkFullscreen(r.Hwnd, false);
                r.RestoreIfAdopted();
            }
            Log.Info("Rotation stopped");
            Raise();
        }

        public void TogglePause()
        {
            if (State == RotatorState.Stopped) { Start(null); return; }
            if (State != RotatorState.Running) return;
            if (IsPaused)
            {
                UserPaused = false;
                ActivityPaused = false;
                Notify("", L.T("nResumed"));
                ReassertCurrent();
            }
            else
            {
                UserPaused = true;
                Notify("", L.T("nPaused"));
            }
            Raise();
        }

        public void Next() { Step(+1); }
        public void Previous() { Step(-1); }

        private void Step(int dir)
        {
            if (State == RotatorState.Stopped) { Start(null); return; }
            if (State != RotatorState.Running || busy || order.Count == 0) return;
            if (ActivityPaused) ActivityPaused = false;
            int idx = FindReady(current, dir, true);
            ShowAsync(idx < 0 ? Wrap(current + dir) : idx, false);
        }

        public void JumpTo(string itemId)
        {
            int idx = -1;
            for (int i = 0; i < order.Count; i++) if (order[i].Item.Id == itemId) idx = i;
            if (idx < 0) return;
            if (State == RotatorState.Stopped) { Start(itemId); return; }
            if (State != RotatorState.Running || busy) return;
            ActivityPaused = false;
            ShowAsync(idx, false);
        }

        public void Shutdown()
        {
            Stop();
            timer.Stop();
            foreach (ItemRuntime r in byId.Values) r.Release(cfg.CloseLaunchedAppsOnExit);
        }

        private int Wrap(int i)
        {
            int n = order.Count;
            if (n == 0) return -1;
            return ((i % n) + n) % n;
        }

        private int FindReady(int from, int dir, bool allowRelaunch)
        {
            int n = order.Count;
            for (int k = 1; k <= n; k++)
            {
                int i = Wrap(from + dir * k);
                ItemRuntime r = order[i];
                if (r.IsAlive || r.TryRefind(ClaimedExcept(r))) return i;
                if (allowRelaunch && cfg.RelaunchClosedItems && r.Item.Kind != ItemKind.Window && r.Failures < 3) return i;
            }
            return -1;
        }

        private async void PrepareAndRun(int gen, int start)
        {
            try
            {
                Rectangle b = Bounds;
                bool allAlive = true;
                foreach (ItemRuntime r in order)
                    if (!r.IsAlive && !r.TryRefind(ClaimedExcept(r))) allAlive = false;

                if (!allAlive)
                {
                    overlay.SetSplash(L.T("spPreparing"), "");
                    overlay.Place(b);
                    overlay.ShowReady(0);
                    overlayUp = true;
                    await overlay.AnimateAlpha(0, 255, 350);
                }

                for (int i = 0; i < order.Count; i++)
                {
                    if (gen != generation) return;
                    ItemRuntime r = order[i];
                    if (!r.IsAlive)
                    {
                        r.Failures = 0;
                        overlay.SetSplash(L.T("spPreparing"), L.F("spOpening", r.Item.DisplayName, i + 1, order.Count));
                        int g = gen;
                        await r.EnsureAsync(ClaimedExcept(r), b, 30000, delegate { return g != generation; });
                        if (gen != generation) return;
                        if (overlayUp) overlay.ShowNoActivate();
                    }
                    if (r.IsAlive)
                    {
                        r.ApplyMode(b);
                        if (overlayUp) Native.SetWindowPos(r.Hwnd, Native.HWND_TOP, 0, 0, 0, 0, Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE);
                    }
                }
                if (gen != generation) return;

                int first = order[Wrap(start)].IsAlive ? Wrap(start) : FindReady(start, +1, false);
                if (first < 0)
                {
                    string why = order.Count > 0 && order[0].LastError.Length > 0 ? order[0].LastError : L.T("spCheck");
                    if (overlayUp)
                    {
                        overlay.SetSplash(L.T("spNone"), why);
                        await Task.Delay(4000);
                    }
                    if (gen != generation) return;
                    Log.Warn("No item could be shown, stopping");
                    Stop();
                    Notify("", L.F("nNone", why));
                    return;
                }
                State = RotatorState.Running;
                Raise();
                await ShowCore(first, gen);
            }
            catch (Exception ex)
            {
                Log.Error("Prepare failed: " + ex);
                if (gen == generation) Stop();
            }
        }

        private async void ShowAsync(int idx, bool unused)
        {
            if (busy || idx < 0) return;
            try { await ShowCore(idx, generation); }
            catch (Exception ex) { Log.Error("Show failed: " + ex); busy = false; HideOverlay(); }
        }

        private async Task BeginTransition(Rectangle b, bool forceFreeze)
        {
            if (overlayUp) return;
            int ms = cfg.TransitionMs;
            TransitionKind kind = cfg.Transition;
            if (kind == TransitionKind.None && !forceFreeze) return;
            overlay.Place(b);
            if (kind == TransitionKind.FadeThroughBlack && !forceFreeze)
            {
                overlay.SetBlack();
                overlay.ShowReady(0);
                overlayUp = true;
                await overlay.AnimateAlpha(0, 255, ms / 2);
            }
            else
            {
                overlay.CaptureScreen(b);
                overlay.ShowReady(255);
                overlayUp = true;
            }
        }

        private async Task EndTransition()
        {
            if (!overlayUp) return;
            int ms = cfg.TransitionMs;
            switch (cfg.Transition)
            {
                case TransitionKind.FadeThroughBlack: ms = ms / 2; break;
                case TransitionKind.None: ms = 150; break;
            }
            await overlay.AnimateAlpha(overlay.Alpha, 0, Math.Max(ms, 120));
            HideOverlay();
        }

        private void HideOverlay()
        {
            overlayUp = false;
            overlay.Hide();
            overlay.SetBlack();
        }

        private async Task ShowCore(int idx, int gen)
        {
            if (busy) return;
            busy = true;
            try
            {
                Rectangle b = Bounds;
                ItemRuntime r = order[idx];
                bool needsLaunch = !r.IsAlive && !r.TryRefind(ClaimedExcept(r));

                await BeginTransition(b, needsLaunch);
                if (gen != generation) return;

                if (needsLaunch)
                {
                    bool ok = false;
                    if (cfg.RelaunchClosedItems || r.Item.Kind == ItemKind.Window)
                    {
                        overlay.SetLoadingBadge(L.F("badgeOpening", r.Item.DisplayName));
                        int g = gen;
                        ok = await r.EnsureAsync(ClaimedExcept(r), b, 20000, delegate { return g != generation; });
                        if (gen != generation) return;
                        overlay.SetLoadingBadge("");
                        overlay.ShowNoActivate();
                    }
                    if (!ok)
                    {
                        Log.Warn("Skipping '" + r.Item.DisplayName + "': " + r.LastError);
                        int alt = -1;
                        for (int k = 1; k < order.Count; k++)
                        {
                            int j = Wrap(idx + k);
                            if (order[j].IsAlive || order[j].TryRefind(ClaimedExcept(order[j]))) { alt = j; break; }
                        }
                        if (alt < 0)
                        {
                            elapsedMs = 0;
                            await EndTransition();
                            return;
                        }
                        idx = alt;
                        r = order[idx];
                    }
                }

                if (topmostHwnd != r.Hwnd) ClearTopmost();
                r.ApplyMode(b);
                bool fg = Focus(r);
                Log.Info("Showing '" + r.Item.DisplayName + "'" + (fg ? "" : " (could not take focus, kept above the taskbar)"));
                if (fg && r.WantsFullscreenKey(b))
                {
                    WindowTools.SendKey(Keys.F11);
                    await Task.Delay(900);
                    if (gen != generation) return;
                    r.CheckFullscreenKey(b);
                    if (r.F11Failed) r.ApplyMode(b);
                    if (!r.CoversScreen(b)) Focus(r);
                }
                if (overlayUp) overlay.ShowNoActivate();
                current = idx;
                elapsedMs = 0;
                Raise();

                int settle = overlayUp ? 160 : 0;
                if (r.Item.RefreshOnShow)
                {
                    await Task.Delay(80);
                    if (Native.GetForegroundWindow() == r.Hwnd) WindowTools.SendKey(Keys.F5);
                    settle = overlayUp ? 700 : 0;
                }
                if (cfg.ParkMouseCursor)
                {
                    SyntheticInput.Mark();
                    Point park = MouseParkingSpot(b);
                    Native.SetCursorPos(park.X, park.Y);
                }
                if (settle > 0) await Task.Delay(settle);
                if (gen != generation) return;
                await EndTransition();
                if (gen != generation) return;
                if (r.IsAlive && Native.GetForegroundWindow() != r.Hwnd) Focus(r);
                KeepTopmost();
                elapsedMs = 0;
                lastWatchdogMs = clock.ElapsedMilliseconds;
            }
            finally
            {
                busy = false;
                if (gen != generation && State == RotatorState.Stopped) HideOverlay();
            }
        }

        private bool Focus(ItemRuntime r)
        {
            if (!r.IsAlive) return false;
            bool fullscreen = r.Item.Mode == WindowMode.Fullscreen;
            if (fullscreen) Taskbar.MarkFullscreen(r.Hwnd, true);
            bool fg = !testNoFocus && WindowTools.Activate(r.Hwnd);
            if (fg)
            {
                if (topmostHwnd == r.Hwnd) ClearTopmost();
            }
            else if (fullscreen && topmostHwnd != r.Hwnd)
            {
                ClearTopmost();
                MakeTopmost(r.Hwnd);
                topmostHwnd = r.Hwnd;
                if (strip.Visible) strip.ShowNoActivate();
            }
            lastFocusRetryMs = clock.ElapsedMilliseconds;
            return fg;
        }

        private void KeepTopmost()
        {
            if (topmostHwnd == IntPtr.Zero || !Native.IsWindow(topmostHwnd)) return;
            if (IsTopmost(topmostHwnd)) return;
            MakeTopmost(topmostHwnd);
            if (strip.Visible) strip.ShowNoActivate();
            if (loggedLostTopmost != topmostHwnd) { loggedLostTopmost = topmostHwnd; Log.Info("Window lost its always-on-top state, put back"); }
        }

        private static bool IsTopmost(IntPtr h)
        {
            return (Native.GetWindowLong(h, Native.GWL_EXSTYLE) & Native.WS_EX_TOPMOST) != 0;
        }

        private static void MakeTopmost(IntPtr h)
        {
            const uint flags = Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE;
            Native.SetWindowPos(h, Native.HWND_TOPMOST, 0, 0, 0, 0, flags);
            if (IsTopmost(h)) return;

            Native.SetWindowPos(h, Native.HWND_NOTOPMOST, 0, 0, 0, 0, flags);
            Native.SetWindowPos(h, Native.HWND_TOPMOST, 0, 0, 0, 0, flags);
        }

        private void ClearTopmost()
        {
            if (topmostHwnd == IntPtr.Zero) return;
            IntPtr h = topmostHwnd;
            topmostHwnd = IntPtr.Zero;
            if (Native.IsWindow(h))
                Native.SetWindowPos(h, Native.HWND_NOTOPMOST, 0, 0, 0, 0, Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE);
        }

        private static Point MouseParkingSpot(Rectangle b)
        {
            if (Taskbar.Edge() == Taskbar.EdgeRight) return new Point(b.Left + b.Width / 2, b.Bottom - 1);
            return new Point(b.Right - 1, b.Top + b.Height / 2);
        }

        private void ReassertCurrent()
        {
            if (State != RotatorState.Running || busy) return;
            ItemRuntime r = current >= 0 && current < order.Count ? order[current] : null;
            if (r == null || !r.IsAlive) { Step(+1); return; }
            Rectangle b = Bounds;
            r.ApplyMode(b);
            if (Native.GetForegroundWindow() != r.Hwnd) Focus(r);
            elapsedMs = 0;
        }

        private void OnTick(object sender, EventArgs e)
        {
            long now = clock.ElapsedMilliseconds;
            long dt = now - lastTickMs;
            lastTickMs = now;
            if (dt < 0 || dt > 5000) dt = 0;

            try
            {
                if (State != RotatorState.Running || busy)
                {
                    UpdateStrip();
                    return;
                }

                if (cfg.PauseOnUserActivity && !UserPaused)
                {
                    uint idle = Native.IdleMilliseconds();
                    bool fresh = idle < 500 && SyntheticInput.MsSinceLast > 1000;
                    if (!ActivityPaused && fresh)
                    {
                        ActivityPaused = true;
                        ClearTopmost();
                        Log.Info("User activity detected, pausing");
                        Notify("", L.T("nInUse"));
                        Raise();
                    }
                    else if (ActivityPaused && idle >= (uint)cfg.ResumeAfterIdleSeconds * 1000u)
                    {
                        ActivityPaused = false;
                        Log.Info("Idle again, resuming");
                        Raise();
                        int nxt = FindReady(current, +1, true);
                        if (nxt >= 0 && nxt != current) ShowAsync(nxt, false); else ReassertCurrent();
                        return;
                    }
                }
                else if (ActivityPaused && !cfg.PauseOnUserActivity)
                {
                    ActivityPaused = false;
                    Raise();
                }

                RotationItem cur = CurrentItem;
                if (!IsPaused && cur != null)
                {
                    elapsedMs += dt;
                    if (elapsedMs >= cur.DurationSeconds * 1000.0)
                    {
                        if (order.Count > 1)
                        {
                            int nxt = FindReady(current, +1, true);
                            if (nxt >= 0 && nxt != current) { ShowAsync(nxt, false); UpdateStrip(); return; }
                        }
                        elapsedMs = 0;
                        ReassertCurrent();
                        if (cur.RefreshOnShow && Native.GetForegroundWindow() == order[current].Hwnd) WindowTools.SendKey(Keys.F5);
                    }
                }

                KeepTopmost();

                if (now - lastWatchdogMs > 2500)
                {
                    lastWatchdogMs = now;
                    Watchdog();
                }
                UpdateStrip();
            }
            catch (Exception ex)
            {
                Log.Error("Tick: " + ex);
            }
        }

        private void Watchdog()
        {
            if (current < 0 || current >= order.Count) { Step(+1); return; }
            ItemRuntime r = order[current];
            if (!r.IsAlive)
            {
                if (!r.TryRefind(ClaimedExcept(r)))
                {
                    Log.Info("'" + r.Item.DisplayName + "' window disappeared");
                    Step(+1);
                }
                return;
            }
            if (IsPaused) return;
            IntPtr fg = Native.GetForegroundWindow();
            if (fg == r.Hwnd) return;
            uint fgPid = fg == IntPtr.Zero ? 0 : WindowTools.GetPid(fg);
            if (fgPid != 0 && fgPid == (uint)Process.GetCurrentProcess().Id) return;
            if (fgPid != 0 && fgPid == WindowTools.GetPid(r.Hwnd)) return;
            if (fg == IntPtr.Zero || !WindowTools.IsAppWindow(fg))
            {
                bool someoneActive = Native.IdleMilliseconds() < 8000 && SyntheticInput.MsSinceLast > 1000;
                if (!someoneActive && clock.ElapsedMilliseconds - lastFocusRetryMs > 7000) Focus(r);
                return;
            }
            if (fg != lastIntruder) { lastIntruder = fg; Log.Info("Another window took the screen (" + WindowTools.GetTitle(fg) + "), bringing '" + r.Item.DisplayName + "' back"); }
            r.ApplyMode(Bounds);
            Focus(r);
        }

        private void UpdateStrip()
        {
            bool show = cfg.ShowProgressBar && State == RotatorState.Running && CurrentItem != null;
            if (!show) { if (strip.Visible) strip.Hide(); return; }
            strip.Place(Bounds);
            if (!strip.Visible) strip.ShowNoActivate();
            RotationItem cur = CurrentItem;
            strip.Progress = elapsedMs / (cur.DurationSeconds * 1000.0);
        }

        private void SetAwake(bool on)
        {
            if (on == awake) return;
            awake = on;
            if (on) Native.SetThreadExecutionState(Native.ES_CONTINUOUS | Native.ES_DISPLAY_REQUIRED | Native.ES_SYSTEM_REQUIRED);
            else Native.SetThreadExecutionState(Native.ES_CONTINUOUS);
        }

        public void Dispose()
        {
            timer.Dispose();
            overlay.Dispose();
            osd.Dispose();
            strip.Dispose();
        }
    }
}
'@,
@'
using System;
using System.IO;
using System.Runtime.InteropServices;

namespace ScreenCycle
{
    internal static class Taskbar
    {
        [ComImport, Guid("602D4995-B13A-429b-A66E-1935E44F4317"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
        private interface ITaskbarList2
        {
            void HrInit();
            void AddTab(IntPtr hwnd);
            void DeleteTab(IntPtr hwnd);
            void ActivateTab(IntPtr hwnd);
            void SetActiveAlt(IntPtr hwnd);
            void MarkFullscreenWindow(IntPtr hwnd, [MarshalAs(UnmanagedType.Bool)] bool fullscreen);
        }

        private static ITaskbarList2 list;
        private static bool listFailed;

        public static void MarkFullscreen(IntPtr hwnd, bool fullscreen)
        {
            if (hwnd == IntPtr.Zero || listFailed) return;
            try
            {
                if (list == null)
                {
                    Type t = Type.GetTypeFromCLSID(new Guid("56FDF344-FD6D-11d0-958A-006097C9A090"));
                    list = (ITaskbarList2)Activator.CreateInstance(t);
                    list.HrInit();
                }
                list.MarkFullscreenWindow(hwnd, fullscreen);
            }
            catch (Exception ex)
            {
                listFailed = true;
                Log.Warn("Taskbar fullscreen hint unavailable: " + ex.Message);
            }
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct APPBARDATA
        {
            public int cbSize;
            public IntPtr hWnd;
            public uint uCallbackMessage;
            public uint uEdge;
            public Native.RECT rc;
            public IntPtr lParam;
        }

        [DllImport("shell32.dll")] private static extern UIntPtr SHAppBarMessage(uint msg, ref APPBARDATA data);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)] private static extern IntPtr FindWindow(string cls, string title);

        private const uint ABM_GETSTATE = 4;
        private const uint ABM_SETSTATE = 10;
        private const int ABS_AUTOHIDE = 1;

        private static bool weTurnedItOn;

        private const uint ABM_GETTASKBARPOS = 5;
        public const uint EdgeLeft = 0, EdgeTop = 1, EdgeRight = 2, EdgeBottom = 3;

        public static uint Edge()
        {
            try
            {
                APPBARDATA d = Data();
                if (SHAppBarMessage(ABM_GETTASKBARPOS, ref d) != UIntPtr.Zero) return d.uEdge;
            }
            catch { }
            return EdgeBottom;
        }

        private static string MarkerPath
        {
            get { return Path.Combine(Program.LocalDir, "taskbar-autohide.flag"); }
        }

        private static APPBARDATA Data()
        {
            APPBARDATA d = new APPBARDATA();
            d.cbSize = Marshal.SizeOf(typeof(APPBARDATA));
            d.hWnd = FindWindow("Shell_TrayWnd", null);
            return d;
        }

        private static bool IsAutoHide()
        {
            APPBARDATA d = Data();
            return ((int)SHAppBarMessage(ABM_GETSTATE, ref d).ToUInt32() & ABS_AUTOHIDE) != 0;
        }

        private static void SetAutoHide(bool on)
        {
            APPBARDATA d = Data();
            int state = (int)SHAppBarMessage(ABM_GETSTATE, ref d).ToUInt32();
            d.lParam = new IntPtr(on ? (state | ABS_AUTOHIDE) : (state & ~ABS_AUTOHIDE));
            SHAppBarMessage(ABM_SETSTATE, ref d);
        }

        public static void BeginAutoHide()
        {
            if (weTurnedItOn) return;
            try
            {
                if (IsAutoHide()) return;
                SetAutoHide(true);
                weTurnedItOn = true;
                try { Directory.CreateDirectory(Program.LocalDir); File.WriteAllText(MarkerPath, "1"); } catch { }
                Log.Info("Taskbar set to auto-hide while rotating");
            }
            catch (Exception ex) { Log.Warn("Taskbar auto-hide: " + ex.Message); }
        }

        public static void EndAutoHide()
        {
            if (!weTurnedItOn) return;
            weTurnedItOn = false;
            try
            {
                SetAutoHide(false);
                Log.Info("Taskbar auto-hide restored");
            }
            catch (Exception ex) { Log.Warn("Taskbar restore: " + ex.Message); }
            try { File.Delete(MarkerPath); } catch { }
        }

        public static void RepairAfterCrash()
        {
            try
            {
                if (!File.Exists(MarkerPath)) return;
                SetAutoHide(false);
                File.Delete(MarkerPath);
                Log.Info("Taskbar auto-hide left over from last time was undone");
            }
            catch (Exception ex) { Log.Warn("Taskbar repair: " + ex.Message); }
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Text;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal sealed class Palette
    {
        public bool Dark;
        public Color Bg, Surface, Surface2, Border, Track, HoverFill, Text, Muted, Faint;
        public Color Orange, OrangeHover, OrangeSoft, OnOrange, Danger;
    }

    internal static class Theme
    {
        public static Palette P = Make(false);

        private static Color C(int rgb) { return Color.FromArgb(255, (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255); }

        public static readonly Color Charcoal = C(0x20252B);
        public static readonly Color Orange = C(0xF28C28);
        public static readonly Color OffWhite = C(0xF5F3EF);
        public static readonly Color Grey = C(0x9AA0A6);

        public static Palette Make(bool dark)
        {
            Palette p = new Palette();
            p.Dark = dark;
            p.Orange = Orange;
            p.OnOrange = Charcoal;
            if (!dark)
            {
                p.Bg = C(0xF5F3EF); p.Surface = C(0xFFFFFF); p.Surface2 = C(0xFAF9F7); p.Border = C(0xE5E7EB);
                p.Track = C(0xD3D6DB); p.HoverFill = C(0xEAE7E1);
                p.Text = C(0x20252B); p.Muted = C(0x5E656D); p.Faint = C(0x9AA0A6);
                p.OrangeHover = C(0xE07B18); p.OrangeSoft = C(0xFDEEDD); p.Danger = C(0xD64545);
            }
            else
            {
                p.Bg = C(0x16191D); p.Surface = C(0x20252B); p.Surface2 = C(0x2A3038); p.Border = C(0x343B44);
                p.Track = C(0x434B55); p.HoverFill = C(0x2A3038);
                p.Text = C(0xF5F3EF); p.Muted = C(0xA3AAB1); p.Faint = C(0x6F767E);
                p.OrangeHover = C(0xF59D47); p.OrangeSoft = C(0x3A2F26); p.Danger = C(0xE36A6A);
            }
            return p;
        }

        public static void Apply(string mode)
        {
            bool dark = mode == "dark" || (mode == "system" && SystemIsDark());
            P = Make(dark);
        }

        public static bool SystemIsDark()
        {
            try
            {
                using (RegistryKey k = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"))
                {
                    object v = k == null ? null : k.GetValue("AppsUseLightTheme");
                    return v is int && (int)v == 0;
                }
            }
            catch { return false; }
        }
    }

    internal static class Fonts
    {
        private static readonly Dictionary<string, Font> cache = new Dictionary<string, Font>();
        private static readonly PrivateFontCollection pfc = new PrivateFontCollection();
        private static readonly Dictionary<string, FontFamily> families = new Dictionary<string, FontFamily>(StringComparer.OrdinalIgnoreCase);
        private static string head = "Segoe UI Semibold", body = "Segoe UI", strong = "Segoe UI Semibold";
        private static bool loaded;

        [System.Runtime.InteropServices.DllImport("gdi32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
        private static extern int AddFontResourceEx(string file, uint flags, IntPtr reserved);

        public static void Load(string dir)
        {
            if (loaded) return;
            loaded = true;
            foreach (string f in new[] { "Poppins-SemiBold.ttf", "Inter-Regular.ttf", "Inter-SemiBold.ttf" })
            {
                string path = System.IO.Path.Combine(dir, f);
                if (!System.IO.File.Exists(path)) continue;
                try
                {
                    AddFontResourceEx(path, 0x10, IntPtr.Zero);
                    pfc.AddFontFile(path);
                }
                catch { }
            }
            foreach (FontFamily fam in pfc.Families) families[fam.Name] = fam;
            if (families.ContainsKey("SD Poppins SemiBold")) head = "SD Poppins SemiBold";
            if (families.ContainsKey("SD Inter")) body = "SD Inter";
            if (families.ContainsKey("SD Inter SemiBold")) strong = "SD Inter SemiBold";
        }

        public static Font Head(float px) { return Get(head, px); }
        public static Font Body(float px) { return Get(body, px); }
        public static Font Strong(float px) { return Get(strong, px); }

        private static Font Get(string family, float px)
        {
            if (!loaded && Program.AssetsDir != null) Load(System.IO.Path.Combine(Program.AssetsDir, "fonts"));
            px = (float)Math.Round(px, 1);
            string key = family + "|" + px;
            Font f;
            lock (cache)
            {
                if (!cache.TryGetValue(key, out f))
                {
                    FontFamily fam;
                    f = families.TryGetValue(family, out fam) ? new Font(fam, px, FontStyle.Regular, GraphicsUnit.Pixel) : new Font(family, px, FontStyle.Regular, GraphicsUnit.Pixel);
                    cache[key] = f;
                }
            }
            return f;
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

namespace ScreenCycle
{
    internal sealed class TrayApp : ApplicationContext
    {
        private AppConfig cfg;
        private readonly bool preview;
        private readonly Rotator rotator;
        private readonly HotkeyManager hotkeys;
        private readonly NotifyIcon tray;
        private readonly Control invoker;
        private MainForm window;
        private List<string> hotkeyFailures = new List<string>();
        private IconState iconState = (IconState)(-1);
        private readonly Dictionary<IconState, Icon> icons = new Dictionary<IconState, Icon>();
        private bool exiting;
        private bool resumeAfterWindow;
        private string resumeAt;

        public bool StartRequested;
        public bool StopRequested;
        public string StartAtItemId;

        public TrayApp(AppConfig config, bool autostart, bool openWindow, bool noStart, bool preview)
        {
            cfg = config;
            this.preview = preview;
            invoker = new Control();
            invoker.CreateControl();
            if (preview) return;

            rotator = new Rotator(cfg);
            rotator.StateChanged += delegate { UpdateUi(); };

            hotkeys = new HotkeyManager();
            hotkeys.Pressed += OnHotkey;
            hotkeyFailures = hotkeys.Apply(cfg.Hotkeys);

            tray = new NotifyIcon();
            tray.Text = "ScreenCycle";
            tray.MouseClick += delegate(object s, MouseEventArgs e)
            {
                if (e.Button == MouseButtons.Left) OpenWindow();
            };
            tray.ContextMenuStrip = new ContextMenuStrip();
            tray.ContextMenuStrip.Opening += delegate(object s, System.ComponentModel.CancelEventArgs e)
            {
                e.Cancel = true;
                ShowMenu();
            };
            UpdateUi();
            tray.Visible = true;

            SystemEvents.DisplaySettingsChanged += OnDisplayChanged;
            SystemEvents.SessionEnding += delegate { ExitApp(); };

            if (cfg.StartWithWindows != Startup.IsSet()) Startup.Set(cfg.StartWithWindows);

            if (cfg.Items.Count == 0 || openWindow || (!autostart && (!cfg.StartRotationOnLaunch || noStart)))
            {
                invoker.BeginInvoke((Action)delegate { OpenWindow(); });
            }
            else if (cfg.StartRotationOnLaunch && !noStart)
            {
                int delay = autostart ? cfg.StartupDelaySeconds * 1000 : 300;
                DelayedStart(delay);
            }
            if (hotkeyFailures.Count > 0)
                tray.ShowBalloonTip(6000, L.T("hkBusyTitle"), L.F("hkBusyText", string.Join(", ", hotkeyFailures.ToArray())), ToolTipIcon.Warning);
        }

        public AppConfig Cfg { get { return cfg; } }
        public List<string> HotkeyFailures { get { return hotkeyFailures; } }
        public bool WasRunning { get { return resumeAfterWindow; } }
        public bool Preview { get { return preview; } }

        private async void DelayedStart(int ms)
        {
            if (ms > 0)
            {
                tray.Text = L.F("startingIn", ms / 1000);
                await Task.Delay(ms);
            }
            if (exiting || window != null) return;
            rotator.Start(null);
        }

        private static string Hint(HotkeySpec h)
        {
            return h == null || h.IsEmpty ? null : h.Display();
        }

        private void ShowMenu()
        {
            if (exiting) return;
            float sc = Native.ScaleAtCursor();
            ContextMenuStrip m = Ui.Menu(sc);
            RotatorState st = rotator.State;
            bool running = st != RotatorState.Stopped;
            bool free = window == null;

            ToolStripMenuItem status = Ui.Item(m, sc, rotator.StatusText, false, null);
            status.Font = Fonts.Strong(14f * sc);
            m.Items.Add(new ToolStripSeparator());
            ToolStripMenuItem pause = Ui.Item(m, sc, L.T(rotator.IsPaused ? "mResume" : "mPause"), free && st == RotatorState.Running, delegate { rotator.TogglePause(); });
            pause.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.PauseResume);
            ToolStripMenuItem startStop = Ui.Item(m, sc, L.T(running ? "mStop" : "mStart"), free, delegate
            {
                if (rotator.State == RotatorState.Stopped) rotator.Start(null); else rotator.Stop();
            });
            startStop.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.StartStop);
            ToolStripMenuItem next = Ui.Item(m, sc, L.T("mNext"), free && st == RotatorState.Running, delegate { rotator.Next(); });
            next.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Next);
            ToolStripMenuItem prev = Ui.Item(m, sc, L.T("mPrev"), free && st == RotatorState.Running, delegate { rotator.Previous(); });
            prev.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Previous);

            ToolStripMenuItem show = Ui.Item(m, sc, L.T("mShow"), false, null);
            RotationItem cur = rotator.CurrentItem;
            foreach (RotationItem item in rotator.ActiveItems)
            {
                string id = item.Id;
                ToolStripMenuItem mi = new ToolStripMenuItem(item.DisplayName, null, delegate { rotator.JumpTo(id); });
                int px = (int)Math.Round(6 * sc), py = (int)Math.Round(5 * sc);
                mi.Padding = new Padding(px, py, px, py);
                mi.Checked = cur != null && cur.Id == id && st == RotatorState.Running;
                show.DropDownItems.Add(mi);
            }
            if (show.DropDownItems.Count > 0)
            {
                show.Enabled = free;
                ToolStripDropDownMenu dd = (ToolStripDropDownMenu)show.DropDown;
                dd.Renderer = new MenuRenderer();
                dd.BackColor = Theme.P.Surface;
                dd.Font = Fonts.Body(14f * sc);
                dd.ShowImageMargin = false;
                dd.ShowCheckMargin = true;
            }
            m.Items.Add(new ToolStripSeparator());
            ToolStripMenuItem open = Ui.Item(m, sc, L.T("mOpen"), true, delegate { OpenWindow(); });
            open.Font = Fonts.Strong(14f * sc);
            open.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Settings);
            ToolStripMenuItem quit = Ui.Item(m, sc, L.T("mQuit"), true, delegate { ExitApp(); });
            quit.ShortcutKeyDisplayString = Hint(cfg.Hotkeys.Exit);
            m.ShowCheckMargin = false;
            Native.SetForegroundWindow(m.Handle);
            m.Show(Cursor.Position);
        }

        private void UpdateUi()
        {
            if (exiting || preview) return;
            bool running = rotator.State != RotatorState.Stopped;
            IconState want = !running ? IconState.Stopped : (rotator.IsPaused ? IconState.Paused : IconState.Running);
            if (want != iconState)
            {
                iconState = want;
                Icon ic;
                if (!icons.TryGetValue(want, out ic))
                {
                    int size = SystemInformation.SmallIconSize.Width;
                    ic = Icons.MakeIcon(Math.Max(16, size), want);
                    icons[want] = ic;
                }
                tray.Icon = ic;
            }
            string tip = "ScreenCycle: " + rotator.StatusText;
            tray.Text = tip.Length > 63 ? tip.Substring(0, 60) + "..." : tip;
            if (window != null) window.RefreshStatus();
        }

        private void OnHotkey(HotkeyAction a)
        {
            if (window != null && a != HotkeyAction.Settings && a != HotkeyAction.Exit)
            {
                OpenWindow();
                return;
            }
            switch (a)
            {
                case HotkeyAction.PauseResume: rotator.TogglePause(); break;
                case HotkeyAction.Next: rotator.Next(); break;
                case HotkeyAction.Previous: rotator.Previous(); break;
                case HotkeyAction.StartStop:
                    if (rotator.State == RotatorState.Stopped) rotator.Start(null);
                    else { rotator.Stop(); rotator.Notify("", L.T("nStopped")); }
                    break;
                case HotkeyAction.Settings: OpenWindow(); break;
                case HotkeyAction.Exit: ExitApp(); break;
            }
        }

        private void OnDisplayChanged(object sender, EventArgs e)
        {
            Log.Info("Display settings changed");
        }

        public void OpenWindow()
        {
            OpenWindow(-1);
        }

        public void OpenWindow(int tab)
        {
            if (exiting) return;
            if (window != null)
            {
                if (tab >= 0) window.ShowTab(tab);
                if (window.WindowState == FormWindowState.Minimized) window.WindowState = FormWindowState.Normal;
                window.Activate();
                WindowTools.Activate(window.Handle);
                return;
            }
            resumeAfterWindow = rotator.State != RotatorState.Stopped;
            resumeAt = rotator.CurrentItem != null ? rotator.CurrentItem.Id : null;
            if (resumeAfterWindow) rotator.Stop();
            StartRequested = StopRequested = false;
            StartAtItemId = null;

            window = new MainForm(this, tab < 0 ? 0 : tab);
            window.FormClosed += delegate
            {
                bool startNow = StartRequested || (resumeAfterWindow && !StopRequested);
                string startAt = StartAtItemId ?? resumeAt;
                window = null;
                if (exiting) return;
                if (startNow && cfg.Items.Exists(delegate(RotationItem i) { return i.Enabled; }))
                    rotator.Start(startAt);
                UpdateUi();
            };
            window.Show();
            WindowTools.Activate(window.Handle);
            UpdateUi();
        }

        public bool Apply(AppConfig newCfg)
        {
            bool startupChanged = newCfg.StartWithWindows != cfg.StartWithWindows;
            bool keysChanged = !SameKeys(newCfg.Hotkeys, cfg.Hotkeys);
            cfg = newCfg;
            try { cfg.Save(); }
            catch (Exception ex)
            {
                Log.Error("Save settings: " + ex.Message);
                Dialogs.Info(window, L.T("saveErrorTitle"), L.F("saveError", ex.Message));
                return false;
            }
            if (preview) return true;
            if (startupChanged) Startup.Set(cfg.StartWithWindows);
            if (keysChanged) hotkeyFailures = hotkeys.Apply(cfg.Hotkeys);
            rotator.ApplyConfig(cfg);
            UpdateUi();
            return true;
        }

        private static bool SameKeys(HotkeySet a, HotkeySet b)
        {
            HotkeySpec[] x = a.All, y = b.All;
            for (int i = 0; i < x.Length; i++) if (x[i].Serialize() != y[i].Serialize()) return false;
            return true;
        }

        public void SuspendHotkeys(bool on)
        {
            if (preview) return;
            if (on) hotkeys.Suspend();
            else hotkeyFailures = hotkeys.Apply(cfg.Hotkeys);
        }

        public void ExitApp()
        {
            if (exiting) return;
            exiting = true;
            Log.Info("Exiting");
            try { if (window != null) window.Close(); } catch { }
            if (!preview)
            {
                try { rotator.Shutdown(); } catch (Exception ex) { Log.Error("Shutdown: " + ex); }
                try { hotkeys.Dispose(); } catch { }
                SystemEvents.DisplaySettingsChanged -= OnDisplayChanged;
                tray.Visible = false;
                tray.Dispose();
                rotator.Dispose();
            }
            ExitThread();
        }

        public void InvokeOnUi(Action a)
        {
            if (invoker.IsHandleCreated) invoker.BeginInvoke(a);
        }
    }
}
'@,
@'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

namespace ScreenCycle
{
    public class WindowInfo
    {
        public IntPtr Handle;
        public string Title;
        public string ClassName;
        public uint Pid;
        public string ProcessName;
        public string ProcessPath;

        public override string ToString()
        {
            return Title + "  ·  " + ProcessName;
        }
    }

    internal static class WindowTools
    {
        private static readonly uint OwnPid = (uint)Process.GetCurrentProcess().Id;

        public static List<WindowInfo> ListAppWindows(bool withProcessInfo)
        {
            List<WindowInfo> list = new List<WindowInfo>();
            Dictionary<uint, string[]> procCache = new Dictionary<uint, string[]>();
            Native.EnumWindows(delegate(IntPtr h, IntPtr l)
            {
                if (!IsAppWindow(h)) return true;
                uint pid;
                Native.GetWindowThreadProcessId(h, out pid);
                if (pid == OwnPid) return true;
                WindowInfo wi = new WindowInfo();
                wi.Handle = h;
                wi.Title = GetTitle(h);
                wi.ClassName = GetClass(h);
                wi.Pid = pid;
                if (withProcessInfo)
                {
                    string[] info;
                    if (!procCache.TryGetValue(pid, out info))
                    {
                        string path = GetProcessPath(pid);
                        info = new string[] { path, string.IsNullOrEmpty(path) ? "" : Path.GetFileNameWithoutExtension(path) };
                        procCache[pid] = info;
                    }
                    wi.ProcessPath = info[0];
                    wi.ProcessName = info[1];
                }
                list.Add(wi);
                return true;
            }, IntPtr.Zero);
            return list;
        }

        public static bool IsAppWindow(IntPtr h)
        {
            if (!Native.IsWindowVisible(h)) return false;
            long ex = Native.GetWindowLong(h, Native.GWL_EXSTYLE);
            if ((ex & Native.WS_EX_TOOLWINDOW) != 0 && (ex & Native.WS_EX_APPWINDOW) == 0) return false;
            IntPtr owner = Native.GetWindow(h, Native.GW_OWNER);
            if (owner != IntPtr.Zero && (ex & Native.WS_EX_APPWINDOW) == 0) return false;
            if (IsCloaked(h)) return false;
            if (Native.GetWindowTextLength(h) == 0) return false;
            string cls = GetClass(h);
            if (cls == "Progman" || cls == "WorkerW" || cls == "Shell_TrayWnd" || cls == "Shell_SecondaryTrayWnd") return false;
            return true;
        }

        public static bool IsAlive(IntPtr h)
        {
            return h != IntPtr.Zero && Native.IsWindow(h) && (Native.IsWindowVisible(h) || Native.IsIconic(h));
        }

        public static bool IsCloaked(IntPtr h)
        {
            int cloaked;
            try
            {
                if (Native.DwmGetWindowAttribute(h, Native.DWMWA_CLOAKED, out cloaked, 4) == 0) return cloaked != 0;
            }
            catch { }
            return false;
        }

        public static string GetTitle(IntPtr h)
        {
            int len = Native.GetWindowTextLength(h);
            if (len <= 0) return "";
            StringBuilder sb = new StringBuilder(len + 2);
            Native.GetWindowText(h, sb, sb.Capacity);
            return sb.ToString();
        }

        public static string GetClass(IntPtr h)
        {
            StringBuilder sb = new StringBuilder(256);
            Native.GetClassName(h, sb, sb.Capacity);
            return sb.ToString();
        }

        public static uint GetPid(IntPtr h)
        {
            uint pid;
            Native.GetWindowThreadProcessId(h, out pid);
            return pid;
        }

        public static string GetProcessPath(uint pid)
        {
            IntPtr hp = Native.OpenProcess(Native.PROCESS_QUERY_LIMITED_INFORMATION, false, pid);
            if (hp == IntPtr.Zero) return "";
            try
            {
                StringBuilder sb = new StringBuilder(1024);
                int size = sb.Capacity;
                if (Native.QueryFullProcessImageName(hp, 0, sb, ref size)) return sb.ToString();
                return "";
            }
            finally { Native.CloseHandle(hp); }
        }

        public static string GetProcessName(uint pid)
        {
            string p = GetProcessPath(pid);
            return string.IsNullOrEmpty(p) ? "" : Path.GetFileNameWithoutExtension(p);
        }

        public static Dictionary<uint, uint> ParentMap()
        {
            Dictionary<uint, uint> map = new Dictionary<uint, uint>();
            IntPtr snap = Native.CreateToolhelp32Snapshot(Native.TH32CS_SNAPPROCESS, 0);
            if (snap == IntPtr.Zero || snap == new IntPtr(-1)) return map;
            try
            {
                Native.PROCESSENTRY32 pe = new Native.PROCESSENTRY32();
                pe.dwSize = (uint)Marshal.SizeOf(typeof(Native.PROCESSENTRY32));
                if (Native.Process32First(snap, ref pe))
                {
                    do { map[pe.th32ProcessID] = pe.th32ParentProcessID; }
                    while (Native.Process32Next(snap, ref pe));
                }
            }
            finally { Native.CloseHandle(snap); }
            return map;
        }

        public static bool IsInTree(uint pid, uint root, Dictionary<uint, uint> parents)
        {
            if (root == 0) return false;
            uint cur = pid;
            for (int i = 0; i < 32 && cur != 0; i++)
            {
                if (cur == root) return true;
                uint parent;
                if (!parents.TryGetValue(cur, out parent) || parent == cur) return false;
                cur = parent;
            }
            return false;
        }

        private static void NudgeInput()
        {
            Native.INPUT[] inp = new Native.INPUT[3];
            inp[0].type = Native.INPUT_MOUSE;
            inp[0].u.mi.dwFlags = Native.MOUSEEVENTF_MOVE;
            inp[1].type = Native.INPUT_KEYBOARD;
            inp[1].u.ki.wVk = 0xE8;
            inp[2].type = Native.INPUT_KEYBOARD;
            inp[2].u.ki.wVk = 0xE8;
            inp[2].u.ki.dwFlags = Native.KEYEVENTF_KEYUP;
            SyntheticInput.Mark();
            Native.SendInput(3, inp, Marshal.SizeOf(typeof(Native.INPUT)));
        }

        public static bool Activate(IntPtr h)
        {
            if (!Native.IsWindow(h)) return false;
            if (Native.IsIconic(h)) Native.ShowWindow(h, Native.SW_RESTORE);

            if (Native.GetForegroundWindow() == h)
            {
                Native.BringWindowToTop(h);
                return true;
            }

            IntPtr fg = Native.GetForegroundWindow();
            uint dummy;
            uint fgThread = fg != IntPtr.Zero ? Native.GetWindowThreadProcessId(fg, out dummy) : 0;
            uint myThread = Native.GetCurrentThreadId();
            uint targetThread = Native.GetWindowThreadProcessId(h, out dummy);

            NudgeInput();
            bool attachedFg = false, attachedTarget = false;
            try
            {
                if (fgThread != 0 && fgThread != myThread) attachedFg = Native.AttachThreadInput(myThread, fgThread, true);
                if (targetThread != 0 && targetThread != myThread && targetThread != fgThread) attachedTarget = Native.AttachThreadInput(myThread, targetThread, true);

                Native.SetWindowPos(h, Native.HWND_TOP, 0, 0, 0, 0, Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_SHOWWINDOW);
                Native.BringWindowToTop(h);
                Native.SetForegroundWindow(h);
            }
            finally
            {
                if (attachedFg) Native.AttachThreadInput(myThread, fgThread, false);
                if (attachedTarget) Native.AttachThreadInput(myThread, targetThread, false);
            }

            if (Native.GetForegroundWindow() != h)
            {
                NudgeInput();
                Native.SetForegroundWindow(h);
            }
            if (Native.GetForegroundWindow() != h)
            {
                Native.SwitchToThisWindow(h, true);
            }
            return Native.GetForegroundWindow() == h;
        }

        public static void SendKey(Keys key)
        {
            Native.INPUT[] inp = new Native.INPUT[2];
            inp[0].type = Native.INPUT_KEYBOARD;
            inp[0].u.ki.wVk = (ushort)key;
            inp[1].type = Native.INPUT_KEYBOARD;
            inp[1].u.ki.wVk = (ushort)key;
            inp[1].u.ki.dwFlags = Native.KEYEVENTF_KEYUP;
            SyntheticInput.Mark();
            Native.SendInput(2, inp, Marshal.SizeOf(typeof(Native.INPUT)));
        }

        public static Rectangle GetRect(IntPtr h)
        {
            Native.RECT r;
            if (!Native.GetWindowRect(h, out r)) return Rectangle.Empty;
            return Rectangle.FromLTRB(r.Left, r.Top, r.Right, r.Bottom);
        }

        public static bool IsBorderlessOn(IntPtr h, Rectangle bounds)
        {
            long style = Native.GetWindowLong(h, Native.GWL_STYLE);
            return (style & (Native.WS_CAPTION | Native.WS_THICKFRAME)) == 0 && GetRect(h) == bounds && !Native.IsZoomed(h);
        }

        [DllImport("user32.dll")] private static extern bool GetClientRect(IntPtr h, out Native.RECT r);
        [DllImport("user32.dll")] private static extern bool ClientToScreen(IntPtr h, ref Native.POINT p);
        [DllImport("dwmapi.dll")] private static extern int DwmGetWindowAttribute(IntPtr h, int attr, out Native.RECT r, int size);
        private const int DWMWA_CAPTION_BUTTON_BOUNDS = 5;
        private const int DWMWA_EXTENDED_FRAME_BOUNDS = 9;

        public static bool HasCustomFrame(IntPtr h)
        {
            long style = Native.GetWindowLong(h, Native.GWL_STYLE);
            if ((style & Native.WS_CAPTION) != Native.WS_CAPTION) return false;
            Rectangle win = GetRect(h);
            Native.POINT p = new Native.POINT();
            if (!ClientToScreen(h, ref p)) return false;
            return p.Y - win.Top < 8;
        }

        public static int CustomCaptionHeight(IntPtr h)
        {
            Native.RECT r;
            try
            {
                if (DwmGetWindowAttribute(h, DWMWA_CAPTION_BUTTON_BOUNDS, out r, Marshal.SizeOf(typeof(Native.RECT))) == 0 && r.Bottom > 0 && r.Bottom < 200)
                    return r.Bottom;
            }
            catch { }
            return 0;
        }

        public static void FitFullscreen(IntPtr h, Rectangle bounds, int cropTop, ref int cachedCaption)
        {
            if (Native.IsIconic(h) || Native.IsZoomed(h)) Native.ShowWindow(h, Native.SW_RESTORE);
            if (!HasCustomFrame(h))
            {
                MakeBorderless(h, bounds);
                return;
            }
            Rectangle win = GetRect(h);
            Native.RECT fr;
            Rectangle frame = win;
            if (DwmGetWindowAttribute(h, DWMWA_EXTENDED_FRAME_BOUNDS, out fr, Marshal.SizeOf(typeof(Native.RECT))) == 0)
                frame = Rectangle.FromLTRB(fr.Left, fr.Top, fr.Right, fr.Bottom);
            int padL = Math.Max(0, frame.Left - win.Left), padR = Math.Max(0, win.Right - frame.Right);
            int padT = Math.Max(0, frame.Top - win.Top), padB = Math.Max(0, win.Bottom - frame.Bottom);

            int crop = cropTop;
            if (crop < 0) crop = 0;
            else if (crop == 0)
            {
                int cap = CustomCaptionHeight(h);
                if (cap > 0) cachedCaption = cap;
                crop = cachedCaption;
            }
            Rectangle target = Rectangle.FromLTRB(bounds.Left - padL, bounds.Top - padT - crop, bounds.Right + padR, bounds.Bottom + padB);
            if (win != target)
                Native.SetWindowPos(h, Native.HWND_TOP, target.X, target.Y, target.Width, target.Height,
                    Native.SWP_NOOWNERZORDER | Native.SWP_SHOWWINDOW | Native.SWP_FRAMECHANGED);
        }

        public static void MakeBorderless(IntPtr h, Rectangle bounds)
        {
            if (Native.IsIconic(h) || Native.IsZoomed(h)) Native.ShowWindow(h, Native.SW_RESTORE);
            long style = Native.GetWindowLong(h, Native.GWL_STYLE);
            long ex = Native.GetWindowLong(h, Native.GWL_EXSTYLE);
            long newStyle = style & ~(Native.WS_CAPTION | Native.WS_THICKFRAME);
            long newEx = ex & ~(Native.WS_EX_DLGMODALFRAME | Native.WS_EX_WINDOWEDGE | Native.WS_EX_CLIENTEDGE | Native.WS_EX_STATICEDGE);
            if (newStyle != style) Native.SetWindowLong(h, Native.GWL_STYLE, newStyle);
            if (newEx != ex) Native.SetWindowLong(h, Native.GWL_EXSTYLE, newEx);
            if (newStyle != style || newEx != ex || GetRect(h) != bounds)
            {
                Native.SetWindowPos(h, Native.HWND_TOP, bounds.X, bounds.Y, bounds.Width, bounds.Height,
                    Native.SWP_FRAMECHANGED | Native.SWP_NOOWNERZORDER | Native.SWP_SHOWWINDOW);
            }
        }

        public static void MoveOnto(IntPtr h, Rectangle bounds)
        {
            Rectangle r = GetRect(h);
            Point center = new Point(r.X + r.Width / 2, r.Y + r.Height / 2);
            if (bounds.Contains(center)) return;
            if (Native.IsZoomed(h)) Native.ShowWindow(h, Native.SW_RESTORE);
            int w = Math.Min(r.Width, bounds.Width - 80), hgt = Math.Min(r.Height, bounds.Height - 80);
            Native.SetWindowPos(h, IntPtr.Zero, bounds.X + 40, bounds.Y + 40, w, hgt, Native.SWP_NOZORDER | Native.SWP_NOACTIVATE);
        }

        public static void MaximizeOn(IntPtr h, Rectangle bounds)
        {
            Rectangle cur = GetRect(h);
            Point center = new Point(cur.X + cur.Width / 2, cur.Y + cur.Height / 2);
            bool onMonitor = bounds.Contains(center);
            if (Native.IsZoomed(h) && onMonitor) return;
            if (!onMonitor)
            {
                if (Native.IsZoomed(h) || Native.IsIconic(h)) Native.ShowWindow(h, Native.SW_RESTORE);
                int w = Math.Min(cur.Width, bounds.Width), hh = Math.Min(cur.Height, bounds.Height);
                Native.SetWindowPos(h, Native.HWND_TOP, bounds.X + (bounds.Width - w) / 2, bounds.Y + (bounds.Height - hh) / 2, w, hh,
                    Native.SWP_NOOWNERZORDER | Native.SWP_NOACTIVATE);
            }
            Native.ShowWindow(h, Native.SW_SHOWMAXIMIZED);
        }

        public static void EnsureCoversMonitor(IntPtr h, Rectangle bounds)
        {
            Rectangle cur = GetRect(h);
            if (cur == bounds) return;
            Point center = new Point(cur.X + cur.Width / 2, cur.Y + cur.Height / 2);
            if (bounds.Contains(center) && cur.Contains(bounds)) return;
            Native.SetWindowPos(h, Native.HWND_TOP, bounds.X, bounds.Y, bounds.Width, bounds.Height,
                Native.SWP_NOOWNERZORDER | Native.SWP_NOACTIVATE);
        }

        public static void RestoreStyles(IntPtr h, long style, long ex, Rectangle rect)
        {
            if (!Native.IsWindow(h)) return;
            Native.SetWindowLong(h, Native.GWL_STYLE, style);
            Native.SetWindowLong(h, Native.GWL_EXSTYLE, ex);
            if (rect.Width > 0 && rect.Height > 0)
                Native.SetWindowPos(h, IntPtr.Zero, rect.X, rect.Y, rect.Width, rect.Height, Native.SWP_FRAMECHANGED | Native.SWP_NOZORDER | Native.SWP_NOACTIVATE);
            else
                Native.SetWindowPos(h, IntPtr.Zero, 0, 0, 0, 0, Native.SWP_FRAMECHANGED | Native.SWP_NOZORDER | Native.SWP_NOMOVE | Native.SWP_NOSIZE | Native.SWP_NOACTIVATE);
        }

        public static Screen ResolveScreen(string device)
        {
            if (!string.IsNullOrEmpty(device))
            {
                foreach (Screen s in Screen.AllScreens)
                    if (string.Equals(s.DeviceName, device, StringComparison.OrdinalIgnoreCase)) return s;
            }
            return Screen.PrimaryScreen;
        }
    }

    internal static class SyntheticInput
    {
        private static int lastTick;
        public static void Mark() { lastTick = Environment.TickCount; }
        public static int MsSinceLast { get { return unchecked(Environment.TickCount - lastTick); } }
    }
}
'@
)

try {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    if (-not $quiet) { try { $splash = Show-Splash } catch { $splash = $null } }
    $joined = [string]::Join("`n", [string[]]$sources)
    $sha = [Security.Cryptography.SHA256]::Create()
    $hash = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($joined))).Replace('-', '').Substring(0, 24)
    $cacheDir = Join-Path $env:LOCALAPPDATA 'ScreenCycle\cache'
    $cacheFile = Join-Path $cacheDir ($hash + '.bin')
    $assembly = $null
    if (Test-Path $cacheFile) {
        try { $assembly = [Reflection.Assembly]::Load([IO.File]::ReadAllBytes($cacheFile)) } catch { $assembly = $null }
    }
    if ($null -eq $assembly) {
        $provider = New-Object Microsoft.CSharp.CSharpCodeProvider
        $cp = New-Object System.CodeDom.Compiler.CompilerParameters
        $out = Join-Path ([IO.Path]::GetTempPath()) ('ScreenCycle-' + [Guid]::NewGuid().ToString('N') + '.dll')
        $cp.GenerateInMemory = $false
        $cp.GenerateExecutable = $false
        $cp.OutputAssembly = $out
        $cp.CompilerOptions = '/optimize+'
        foreach ($r in 'System.dll','System.Core.dll','System.Drawing.dll','System.Windows.Forms.dll','System.Management.dll','System.Xml.dll','System.Web.Extensions.dll') {
            [void]$cp.ReferencedAssemblies.Add($r)
        }
        if ($splash) { [System.Windows.Forms.Application]::DoEvents() }
        $result = $provider.CompileAssemblyFromSource($cp, [string[]]$sources)
        if ($result.Errors.HasErrors) {
            $msg = ($result.Errors | Where-Object { -not $_.IsWarning } | Select-Object -First 5 | ForEach-Object { $_.ToString() }) -join "`n"
            throw "ScreenCycle could not start:`n$msg"
        }
        $bytes = [IO.File]::ReadAllBytes($out)
        Remove-Item $out -ErrorAction SilentlyContinue
        Remove-Item ([IO.Path]::ChangeExtension($out, '.pdb')) -ErrorAction SilentlyContinue
        try {
            New-Item -ItemType Directory -Force $cacheDir | Out-Null
            Get-ChildItem $cacheDir -Filter *.bin -ErrorAction SilentlyContinue | Remove-Item -ErrorAction SilentlyContinue
            [IO.File]::WriteAllBytes($cacheFile, $bytes)
        } catch { }
        $assembly = [Reflection.Assembly]::Load($bytes)
    }
    if ($splash) { [System.Windows.Forms.Application]::DoEvents() }
    $program = $assembly.GetType('ScreenCycle.Program')
    $method = $program.GetMethod('RunFromScript', [Type[]]@([string], [string[]], [object]))
    $splashObj = $null
    if ($splash) { $splashObj = $splash.psobject.BaseObject }
    $code = $method.Invoke($null, [object[]]@($scriptPath, [string[]]$args, $splashObj))
    exit $code
}
catch {
    $err = $_.Exception
    while ($err.InnerException) { $err = $err.InnerException }
    if ($splash) { try { $splash.Close() } catch { } }
    try {
        $logDir = Join-Path (Split-Path -Parent (Split-Path -Parent $scriptPath)) 'logs'
        New-Item -ItemType Directory -Force $logDir | Out-Null
        Add-Content -Path (Join-Path $logDir ('ScreenCycle-' + (Get-Date -Format 'yyyy-MM-dd') + '.log')) -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff') + ' ERROR launcher: ' + $err.ToString())
    } catch { }
    if (-not $quiet) { [System.Windows.Forms.MessageBox]::Show($err.Message, 'ScreenCycle', 'OK', 'Error') | Out-Null }
    else { Write-Host $err.ToString() }
    exit 1
}
