extends RefCounted
# Windows-only helper that spawns a hidden PowerShell/C# listener to detect active video windows with audio.

const VIDEO_PEAK_MIN := 0.01
const VIDEO_HOLD := 3.0
const VIDEO_TITLES := "YouTube(?! Music)|Netflix|Prime Video|Hotstar|JioCinema|Disney[+]|Twitch|Vimeo|Crunchyroll|SonyLIV|ZEE5|MX Player|Dailymotion|Hulu|HBO Max|Apple TV|Peacock|Paramount[+]|Bilibili|Rumble|Facebook Watch|Instagram|TikTok|Tubi|Pluto TV"
const VIDEO_BROWSERS := "^(chrome|msedge|firefox|brave|opera|opera_gpu|vivaldi|iexplore|arc)$"
const VIDEO_PROCS := "^(vlc|mpv|PotPlayer.*|wmplayer|Video[.]UI|Microsoft[.]Media[.]Player|mpc-hc.*|mpc-be.*|smplayer|Kodi|Plex.*|stremio|Jellyfin.*|MXPlayer|Netflix|PrimeVideo|Disney.*|Hotstar|AppleTV|Movies.*)$"
# a browser window that is in front while sound plays counts as a video too, unless its title says it is music
const VIDEO_SKIP := "Spotify|SoundCloud|Deezer|Gaana|JioSaavn|Apple Music|YouTube Music|Pandora|Tidal|Amazon Music|Audible|Wynk"
# the helper script (written to user:// and started hidden). Every second it writes: unix time|sound level|left,top,right,bottom,title
const VIDEO_SCRIPT := """param($ParentPid, $OutFile)
$code = @"
using System;
using System.Text;
using System.Globalization;
using System.Diagnostics;
using System.Text.RegularExpressions;
using System.Runtime.InteropServices;

[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
class MMDeviceEnumeratorCom { }

[Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDeviceEnumerator {
    [PreserveSig] int EnumAudioEndpoints(int dataFlow, int stateMask, out IMMDeviceCollection devices);
    [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice device);
}

[Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDeviceCollection {
    [PreserveSig] int GetCount(out int n);
    [PreserveSig] int Item(int i, out IMMDevice dev);
}

[Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDevice {
    [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object meter);
}

[Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IAudioMeterInformation {
    [PreserveSig] int GetPeakValue(out float peak);
}

public class VW {
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc p, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int L; public int T; public int R; public int B; }

    public static string Err = "";
    public static string Devs = "";

    static float DevPeak(IMMDevice dev) {
        Guid iid = typeof(IAudioMeterInformation).GUID;
        object o;
        int hr = dev.Activate(ref iid, 23, IntPtr.Zero, out o);
        if (hr != 0) { Err = "Activate hr=" + hr; return -1f; }
        float p;
        hr = ((IAudioMeterInformation)o).GetPeakValue(out p);
        if (hr != 0) { Err = "GetPeakValue hr=" + hr; return -1f; }
        return p;
    }

    // loudest sound on ANY active speaker / headphone device right now (0..1). Returns -1 and sets Err if nothing can be read.
    public static float Peak() {
        try {
            IMMDeviceEnumerator en = (IMMDeviceEnumerator)(new MMDeviceEnumeratorCom());
            float best = -1f;
            StringBuilder sb = new StringBuilder();
            IMMDeviceCollection col;
            int hr = en.EnumAudioEndpoints(0, 1, out col);
            if (hr == 0) {
                int n;
                col.GetCount(out n);
                for (int i = 0; i < n; i++) {
                    IMMDevice d;
                    if (col.Item(i, out d) != 0) continue;
                    float p = DevPeak(d);
                    sb.Append("device" + i + "=" + p.ToString("0.000", CultureInfo.InvariantCulture) + " ");
                    if (p > best) best = p;
                }
            } else { Err = "EnumAudioEndpoints hr=" + hr; }
            IMMDevice dd;
            if (en.GetDefaultAudioEndpoint(0, 1, out dd) == 0) {
                float q = DevPeak(dd);
                sb.Append("default=" + q.ToString("0.000", CultureInfo.InvariantCulture));
                if (q > best) best = q;
            }
            Devs = sb.ToString();
            return best;
        } catch (Exception ex) { Err = ex.ToString(); return -1f; }
    }

    // topmost visible window that looks like a video: returns left,top,right,bottom,title (or nothing).
    // Falls back to the browser window in front (unless its title says music) when sound is playing.
    public static string Scan(string titleRe, string browserRe, string procRe, string skipRe) {
        Regex tr = new Regex(titleRe, RegexOptions.IgnoreCase);
        Regex br = new Regex(browserRe, RegexOptions.IgnoreCase);
        Regex pr = new Regex(procRe, RegexOptions.IgnoreCase);
        Regex sk = new Regex(skipRe, RegexOptions.IgnoreCase);
        string strict = null;
        string loose = null;
        IntPtr fg = GetForegroundWindow();
        EnumWindows(delegate(IntPtr h, IntPtr l) {
            if (strict != null) return true;
            if (!IsWindowVisible(h) || IsIconic(h)) return true;
            StringBuilder sb = new StringBuilder(300);
            GetWindowText(h, sb, 300);
            string t = sb.ToString();
            if (t.Length == 0) return true;
            string proc = "";
            try {
                uint pid;
                GetWindowThreadProcessId(h, out pid);
                proc = Process.GetProcessById((int)pid).ProcessName;
            } catch (Exception) { }
            bool isBrowser = br.IsMatch(proc);
            bool ok = (tr.IsMatch(t) && isBrowser) || pr.IsMatch(proc);
            if (!ok && !(isBrowser && h == fg && !sk.IsMatch(t))) return true;
            RECT r;
            GetWindowRect(h, out r);
            if (r.R - r.L < 200 || r.B - r.T < 150) return true;
            string line = r.L + "," + r.T + "," + r.R + "," + r.B + "," + t.Replace('|', ' ');
            if (ok) strict = line;
            else if (loose == null) loose = line;
            return true;
        }, IntPtr.Zero);
        if (strict != null) return strict;
        return loose == null ? "" : loose;
    }
}
"@
try { Add-Type -TypeDefinition $code -Language CSharp } catch { try { [IO.File]::WriteAllText($OutFile + '.err', $_.Exception.ToString()) } catch { } ; exit }
[void][VW]::SetProcessDPIAware()
$titleRe = '__TITLES__'
$browserRe = '__BROWSERS__'
$procRe = '__PROCS__'
$skipRe = '__SKIP__'
while ($true) {
    if (-not (Get-Process -Id $ParentPid -ErrorAction SilentlyContinue)) { exit }
    $samples = @()
    for ($i = 0; $i -lt 8; $i++) {
        $samples += [VW]::Peak()
        Start-Sleep -Milliseconds 110
    }
    $sorted = $samples | Sort-Object
    $pk = $sorted[3]  # median ignores short UI/SFX blips; only sustained audio triggers
    try { [IO.File]::WriteAllText($OutFile + '.dev', [VW]::Devs) } catch { }
    if ($pk -lt 0) { try { [IO.File]::WriteAllText($OutFile + '.peakerr', [VW]::Err) } catch { } }
    $line = [VW]::Scan($titleRe, $browserRe, $procRe, $skipRe)
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $text = $now.ToString() + '|' + $pk.ToString('0.0000', [Globalization.CultureInfo]::InvariantCulture) + '|' + $line
    try { [IO.File]::WriteAllText($OutFile, $text) } catch { }
}
"""
const SHOW_TEST_MENU := true   # TESTING: shows "Testing" in the right-click menu. Set to false (or delete) for production

var pid := -1
var ok := false
var peak := 0.0
var has_win := false
var status := ""
var restart_cd := 0.0

func start() -> void:
	if OS.get_name() != "Windows":
		return
	var f := FileAccess.open("user://video_watch.ps1", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(VIDEO_SCRIPT.replace("__TITLES__", VIDEO_TITLES).replace("__BROWSERS__", VIDEO_BROWSERS).replace("__PROCS__", VIDEO_PROCS).replace("__SKIP__", VIDEO_SKIP))
	f.close()
	var out_file := ProjectSettings.globalize_path("user://video_watch.txt")
	if FileAccess.file_exists("user://video_watch.txt"):
		DirAccess.remove_absolute(out_file)
	var args := PackedStringArray(["-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden",
			"-File", ProjectSettings.globalize_path("user://video_watch.ps1"),
			"-ParentPid", str(OS.get_process_id()), "-OutFile", out_file])
	pid = OS.create_process("powershell.exe", args, false)
	ok = pid > 0

func stop() -> void:
	if pid > 0:
		OS.kill(pid)
		pid = -1
	ok = false

# Returns {"valid": bool, "sound": bool, "rect": Rect2} when a complete reading is available.
func read_sample() -> Dictionary:
	if not FileAccess.file_exists("user://video_watch.txt"):
		status = "no output from the helper yet (see video_watch.txt.err in the user data folder if this stays)"
		return {"valid": false}
	var parts := FileAccess.get_file_as_string("user://video_watch.txt").strip_edges().split("|")
	if parts.size() < 3:
		return {"valid": false}
	if absf(Time.get_unix_time_from_system() - float(parts[0])) > 6.0:
		status = "helper stopped"
		if restart_cd <= 0.0:
			restart_cd = 30.0
			stop()
			start()
		return {"valid": false}
	peak = float(parts[1])
	var devs := ""
	if FileAccess.file_exists("user://video_watch.txt.dev"):
		devs = FileAccess.get_file_as_string("user://video_watch.txt.dev").strip_edges()
	var box := parts[2].split(",", true, 4)
	has_win = box.size() >= 4
	status = "sound %.4f%s, window: %s | outputs: %s" % [
		peak,
		" (AUDIO METER FAILED, see video_watch.txt.peakerr)" if peak < 0.0 else "",
		parts[2] if has_win else "none",
		devs,
	]
	var r := Rect2(float(box[0]), float(box[1]), float(box[2]) - float(box[0]), float(box[3]) - float(box[1])) if has_win else Rect2()
	return {"valid": true, "sound": peak >= VIDEO_PEAK_MIN and has_win, "has_win": has_win, "rect": r}

func report(watch_enabled: bool, video_on: bool, state: String) -> String:
	if OS.get_name() != "Windows":
		return "video watching is Windows only"
	if not watch_enabled:
		return "i'm not allowed to watch videos (menu)"
	if not ok:
		return "my video helper didn't start"
	var sound := "no sound" if peak < VIDEO_PEAK_MIN else "sound ok"
	if peak < 0.0:
		sound = "audio error"
	var win := "window ok" if has_win else "no window"
	var verdict := "video!" if video_on else "no video"
	var extra := "" if state == "free" else " [" + state + "]"
	return "%s, %s, %s%s" % [sound, win, verdict, extra]
