extends Node3D

const SIZES := [0.55, 0.75, 1.0]   # small, medium, large (1.0 = original size)
const SIZE_NAMES := ["Small", "Medium", "Large"]
const REMIND_CHOICES := [0, 15, 30, 45, 60]   # minutes between "drink water / stretch" reminders (0 = off)
const SETTINGS_FILE := "user://pet.cfg"
const THROW_SPEED := 1500.0  # higher = you must throw harder to make it angry
const NAP_AFTER := 90.0      # seconds without mouse movement before it goes to bed
const ASK_AWAY := 45.0       # seconds before it asks if you are still there
const BORED_AFTER := 20.0    # seconds of nothing before it gets bored
const SHAKE_NEEDED := 5.0    # quick back-and-forth shakes while held before it gets dizzy (lower = easier)
const FLEE_SPEED := 1800.0    # mouse speed (pixels per second) that scares him
const FLEE_CHANCE := 0.7     # chance he runs when you rush at him
const FLEE_COOLDOWN := 10.0  # seconds before he can run away again
const DIZZY_TIME := 3.5      # seconds of dizzy eyes + recovering, then the angry animation plays
const POMO_WORK := 25.0 * 60.0
const POMO_BREAK := 5.0 * 60.0
const PIVOT := Vector3(0, 0.2, 0)  # body wobbles and squashes around this point (near the feet)
const NEGLECT_ANGRY := 900.0   # 15 minutes without any attention and he gets angry
const FALL_BELOW := 25.0       # hungry / sleepy below this and he lets go when hung at the top
const LOW_STAT := 35.0         # below this a stat counts as "low" when he tells you how he is
const SLEEPY_SAY := 15.0       # energy below this: he says he is sleepy and his eyes droop
const DRAG_HOLD_TIME := 0.18   # seconds you must hold left-click before he attaches to your cursor
const DROWSY_AT := 10.0        # energy below this: no active play, only yawns and sleepy expressions
const SLEEP_AT := 5.0          # energy below this: he goes to sleep on his own
const BAD_STAT := 15.0         # below this it is "so hungry", "so sleepy"...
const RARE_EVENT_COOLDOWN := 300.0   # 5 minutes between rare autonomous events (butterfly, ball, bubbles, weather, peek, pounce)
# what he says to a refused pet / cookie while angry (add more lines here any time)
const STAND_PET := ["no no no!", "nope!", "not now!", "hmph! no!", "don't touch me!", "i'm still mad!", "no no no no!"]
const STAND_COOKIE := ["no! i don't want it!", "keep your cookie!", "a cookie won't fix this!", "hmph! not hungry!", "you can't buy me with a cookie!"]
const CORNER_PET := ["Go away, I don't wanna play.", "leave me alone!", "i'm not talking to you.", "hmph! not now.", "i said go away!", "i'm busy being mad.", "go away..."]
const CORNER_COOKIE := ["Go away! I don't want it.", "keep your cookie!", "i don't want anything from you!", "hmph! no cookies!", "not even a cookie will help!"]
const STAND_FOOD := ["no! i don't want it!", "keep your snack!", "food won't fix this!", "hmph! not hungry!", "you can't buy me with snacks!", "no thank you!"]
const CORNER_FOOD := ["Go away! I don't want it.", "keep your snack!", "i don't want anything from you!", "hmph! no snacks!", "not even a milkshake will help!"]
# ---- food: right-click -> Feed him
const M_FEEDS := 700   # + position in FEED_ITEMS
const FEED_ITEMS := [["Cookie", "cookie"], ["Fruit (surprise!)", "fruit"], ["Cold drink", "cola"], ["Milkshake", "milkshake"]]
# milkshake colours (a random one each time)
const SHAKE_COLOURS := {
	"green": Color(0.38, 0.86, 0.48), "blue": Color(0.38, 0.66, 0.96), "red": Color(0.95, 0.3, 0.36),
	"yellow": Color(0.99, 0.86, 0.36), "pink": Color(1.0, 0.62, 0.8), "purple": Color(0.7, 0.52, 0.95),
}
# each milkshake colour gets its own topping (so they don't all have a cherry)
const SHAKE_TOPPINGS := {"green": "mint", "blue": "sprinkles", "red": "strawberry", "yellow": "foam", "pink": "cherry", "purple": "choc"}
# what he says for each food: animation, starting mood/fx, and timed cues [delay, mood, text, fx]. stats = [food, joy, energy] gained
const FOODS := {
	"watermelon": {
		"anim": "eat", "mood": "star", "fx": "jump", "intro": "wow, watermelon!", "len": 6.2,
		"cues": [[1.2, "laugh", "nom nom nom", "munch"], [1.6, "happy", "so sweet!", "dance"], [1.6, "star", "so juicy!", "clap"]],
		"stats": [25.0, 5.0, 0.0],
	},
	"apple": {
		"anim": "eat", "mood": "happy", "fx": "pop", "intro": "ooh, an apple!", "len": 5.8,
		"cues": [[1.2, "happy", "crunch crunch", "munch"], [1.6, "squeeze", "*CRUNCH!*", "nod"], [1.4, "star", "so crispy!", "pop"]],
		"stats": [20.0, 4.0, 3.0],
	},
	"orange": {
		"anim": "eat", "mood": "happy", "fx": "", "intro": "yay, an orange!", "len": 6.0,
		"cues": [[1.2, "happy", "nom nom nom", "munch"], [1.6, "squeeze", "oooh, tangy!", "shiver"], [1.5, "wink", "so zesty!", "wink"]],
		"stats": [20.0, 4.0, 3.0],
	},
	"cola": {
		"anim": "drink", "mood": "surprised", "fx": "pop", "intro": "ooh, a cold drink!", "len": 6.4,
		"cues": [[1.0, "happy", "slurp slurp...", "sip"], [1.8, "surprised", "glug... *hic!* fizz!", "hiccup"], [1.8, "star", "ahh, so fizzy!", "jump"]],
		"stats": [8.0, 8.0, 6.0],
	},
	"milkshake": {
		"anim": "drink", "mood": "love", "fx": "clap", "intro": "yay, a %s milkshake!", "len": 6.4,
		"cues": [[1.1, "happy", "slurp slurp...", "sip"], [1.8, "cold", "brr... brain freeze!", "shiver"], [1.8, "happy", "worth it! so yummy!", "dance"]],
		"stats": [20.0, 12.0, 3.0],
	},
}
# ---- watching videos together (Windows only: a small hidden PowerShell helper looks for a video window with sound)
const M_WATCH := 8
const M_VIDEO_INFO := 9
const WATCH_START_AFTER := 2.0   # seconds of video + sound before he joins you
const WATCH_END_AFTER := 8.0     # seconds of silence (or no video window) before he stops watching
const WATCH_COOLDOWN := 20.0     # seconds before he can sit down to watch again after being interrupted
const WATCH_SWITCH_MIN := 600.0  # 10 minutes minimum before switching between standing and sitting while watching
const WATCH_SWITCH_MAX := 900.0  # 15 minutes maximum before switching between standing and sitting while watching
const WATCH_TURN := 0.95         # most he turns his face left / right towards the video (radians, about 55 degrees)
const WATCH_LOOK_UP := 0.5       # most he tips his face up / down towards the video (radians). Flip the sign if he looks the wrong way
const VIDEO_PEAK_MIN := 0.004    # how loud the sound must be (0..1) to count as "a video is playing"
const VIDEO_HOLD := 3.0          # seconds a "video + sound" reading stays valid (quiet scenes, a half-written file)
const WATCH_BACK_MIN := 0.5      # rear 3/4 view while watching: how far round from straight-behind he is (radians) when the video is straight above him
const WATCH_BACK_MAX := 1.1      # ...and when the video is far off to one side
const WATCH_INTRO := ["movie time! popcorn!", "ooh, a video! popcorn time!", "popcorn! let's watch!", "yay, movie time!"]
const WATCH_CHEW := ["crunch crunch", "nom nom nom", "mmm, popcorn!", "so buttery!", "*munch munch*", "crunchy!"]
const WATCH_PAUSE := ["paused?", "didnt like it?", "hey i was having fun", "the video looks good so far"]
const WATCH_PAUSE_DELAY := 2.0   # seconds of silence before asking if the video paused (avoids reel-reload flicker)
const WATCH_END := ["that was fun!", "the end! that was good!", "what a show!", "great movie!"]
# window titles (in a browser) and programs that count as "a video"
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
    $pk = -1.0
    for ($i = 0; $i -lt 8; $i++) {
        $p = [VW]::Peak()
        if ($p -gt $pk) { $pk = $p }
        Start-Sleep -Milliseconds 110
    }
    try { [IO.File]::WriteAllText($OutFile + '.dev', [VW]::Devs) } catch { }
    if ($pk -lt 0) { try { [IO.File]::WriteAllText($OutFile + '.peakerr', [VW]::Err) } catch { } }
    $line = [VW]::Scan($titleRe, $browserRe, $procRe, $skipRe)
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $text = $now.ToString() + '|' + $pk.ToString('0.0000', [Globalization.CultureInfo]::InvariantCulture) + '|' + $line
    try { [IO.File]::WriteAllText($OutFile, $text) } catch { }
}
"""
const SHOW_TEST_MENU := true   # TESTING: shows "Testing" in the right-click menu. Set to false (or delete) for production
const AIR_STATES := ["hop", "walk", "pounce", "chase", "peek", "ball"]  # states where the window may be off the floor

# things it does by itself when left alone: [name, how often]
const RARE_EVENTS := ["chase", "ball", "bubbles", "rain", "snow", "peek", "pounce"]
const IDLE_ACTIONS := [
	["glance", 5], ["curious", 3], ["think", 2], ["wave", 2], ["wink", 2],
	["hop", 2], ["walk", 2], ["eat", 1], ["ask", 1], ["dance", 1],
	["sneeze", 1], ["hiccup", 1], ["yawn", 1], ["glitch", 1], ["shiver", 1],
	["chase", 2], ["ball", 2], ["bubbles", 2], ["pounce", 2], ["peek", 1], ["rain", 1], ["snow", 1],
]

# right-click menu: items shown under "Play" -> [label, action]
const PLAY_ITEMS := [
	["Dance", "dance"], ["Wink", "wink"], ["Wave", "wave"], ["Butterfly", "chase"],
	["Tickle", "tickle"], ["Sneeze", "sneeze"], ["Ball", "ball"], ["Bubbles", "bubbles"],
	["Rain", "rain"], ["Snow", "snow"], ["Walk around", "walk"], ["Popcorn movie", "watch_demo"],
]
# ---- TESTING menu entries (remove together with SHOW_TEST_MENU for production)
const TEST_ACTIONS := [
	["Hop", "hop"], ["Snack", "eat"], ["Ask for pets", "ask"], ["Look around", "glance"], ["Curious", "curious"],
	["Yawn", "yawn"], ["Hiccup", "hiccup"], ["Think", "think"], ["Glitch", "glitch"], ["Shiver", "shiver"],
	["Peek-a-boo", "peek"], ["Pounce", "pounce"], ["Run away", "run"], ["Bow", "bow"], ["Nod", "nod"],
	["Shake no", "no"], ["Stretch", "stretch"], ["Shy", "shy"], ["Faint (hungry)", "faint"],
	["Watch video (video on right)", "watch_right"], ["Watch video (video on left)", "watch_left"], ["Faint (sleepy)", "faint_tired"], ["Bored", "bored"], ["Dollar eyes", "dollar"], ["Suspicious", "suspicious"],
	["Says he is hungry", "hungry"], ["Says he is lonely", "lonely"], ["Dizzy", "dizzy"], ["Wake up", "wake"],
]
# [label, food, joy, energy]
const TEST_STATS := [
	["All full (100%)", 100, 100, 100], ["Okay (50%)", 50, 50, 50],
	["Hungry only", 20, 90, 90], ["Sleepy only", 90, 90, 20], ["Lonely only", 90, 20, 90],
	["Hungry + sleepy", 20, 90, 20], ["Hungry + lonely", 20, 20, 90], ["Sleepy + lonely", 90, 20, 20],
	["All low", 20, 20, 20], ["Really hungry (8%)", 8, 90, 90], ["Really lonely (8%)", 90, 8, 90],
	["Starving (3%, he faints)", 3, 90, 90],
]
const TEST_ANGER := [
	"Angry: standing, turned away", "Angry: sulk in the corner", "Tantrum over (can be forgiven now)",
	"Calm him down", "Ignored timer: jump to 15 min", "10-click sulk now",
	"Hang at top", "Hang at left edge", "Hang at right edge", "Hungry + hang at top (he falls)",
	"Sleepy + hang at top (he falls)",
]
const M_PET := 1
const M_STATUS := 2
const M_SLEEP := 3
const M_QUIET := 4
const M_POMO := 5
const M_QUIT := 6
const M_FEED := 7
const M_TEST_ACT := 400    # + position in TEST_ACTIONS
const M_TEST_STAT := 500   # + position in TEST_STATS
const M_TEST_ANGER := 600  # + position in TEST_ANGER
const M_PLAY := 100     # + position in PLAY_ITEMS
const M_SIZE := 200     # + size number
const M_REMIND := 300   # + position in REMIND_CHOICES

var face
var anim: AnimationPlayer
var bubble: Label
var bubble_holder: CenterContainer
var props: Props
const PackerScript := preload("res://file_packer.gd")
var packer
var pack_files := PackedStringArray()
var pack_phase := ""   # eat, choose, pull, type, putaway
var pack_t := 0.0
var pack_ext := "zip"
var pack_result := {}
var menu: PopupMenu
var play_menu: PopupMenu
var size_menu: PopupMenu
var remind_menu: PopupMenu
var feed_menu: PopupMenu
var test_act_menu: PopupMenu
var test_stat_menu: PopupMenu
var test_anger_menu: PopupMenu

var pet_size := 0.75
var size_idx := 1
var quiet_mode := false
var remind_min := 0
var remind_in := 0.0
var remind_water := true
var pomo_phase := "off"   # off, work or break
var pomo_left := 0.0

# how he feels, 0..100 (they slowly drop, and he asks for help when they get low)
var hunger := 100.0   # 100 = full
var happy := 80.0
var energy := 100.0
var save_timer := 60.0

# what the pet is doing: free, busy, drag, fall, hop, hang, asleep, chase, dizzy, walk, pounce, peek, ball, bubbles or weather
var state := "free"
var state_time := 0.0
var busy_time := 0.0
var asking := false
var cues: Array = []     # timed changes: [seconds to wait, mood, text]
var cue_time := 0.0
var cue_force := false   # show the cue text even in quiet mode
var follow := ""         # an action to do right after the current one
var sleep_after := false
var tired_nap := false
var wake_lock := 0.0   # seconds left of the wake-up animation: petting and clicks are ignored
var forced_sleep := false
var auto_wake_at_90 := false

var angry := false
var grab := Vector2i.ZERO
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var press_mouse := Vector2i.ZERO
var press_hang := ""
var press_state := ""
var pressing := false
var press_time := 0.0
var hang_side := ""

var last_mouse := Vector2i.ZERO
var quiet := 0.0        # how long the mouse has been still
var think := 4.0        # countdown to the next random action
var blink := 3.0
var glance := Vector2.ZERO
var glance_time := 0.0
var hops := 0
var hop_time := 0.0
var hop_dir := 1
var stroke := 0.0       # how much you have been stroking it
var pet_rest := 0.0
var pet_streak := 0      # pets in a row, he says thank you after a few
var pet_streak_time := 0.0
var asked_away := false
var bored_done := false
var hover_done := false
var flee_cd := 3.0
var last_dist := 0.0
var faint_cd := 0.0
var rare_event_cd := RARE_EVENT_COOLDOWN
var butterfly
var bpos := Vector2.ZERO  # butterfly position, in the unscaled 400x400 window
var chase_side := 1
var chase_step := 0
var caught := false

# clicking
var pokes := 0
var poke_decay := 0.0
var sulk := 0.0
var neglect := 0.0         # seconds without attention (pets, clicks, cookies)
var fall_reason := ""      # "hungry" / "tired": why he let go of the edge
var mad_mode := ""         # "" (not angry), "stand" or "corner"
var mad_phase := "sit"     # "go" (walking to the corner) or "sit"
var mad_time := 0.0        # tantrum seconds left: nothing works until it is over
var mad_side := 1
var mad_left := true
var mad_pets := 0
var mad_softened := false
var mad_reacting := false
var mad_react := 0.0
var mad_cd := 0.0
var last_mad_line := ""
var sentence_lock := 0.0   # while > 0 he is finishing a sentence: clicks on him are ignored

# clock
var last_hour := -1
var pending_hour := -1
var clock_check := 5.0

# walking, peeking, pouncing, ball, bubbles, weather
var walk_dir := 1
var walk_speed := 110.0
var walk_time := 4.0
var walk_run := false
var peek_edge := "right"   # left, right, top or bottom: the screen edge he peeks from
var last_peek_edge := ""
var peek_along := 0.0      # where along that edge
var peek_step := 0
var peek_from := Vector2.ZERO
var peek_target := Vector2.ZERO
var pounce_step := 0
var pounce_t := 0.0
var ball_side := 1
var ball_step := 0
var bubble_next := 0.0
var bubble_popped := 0
var last_bubble_react := ""
var weather_kind := "rain"
var weather_time := 9.0

# held-and-shaken detection
var shake_energy := 0.0
var shake_last := Vector2.ZERO
var shaken := false

# procedural body motion layered on top of the baked animations
var watch_enabled := true   # right-click -> "Watch videos with me"
var video_ok := false       # the helper started
var video_pid := -1
var video_on := false       # a video window with sound was seen in the last few seconds
var video_hold := 0.0       # seconds left on the last "video + sound" reading
var video_rect := Rect2()
var video_centre := Vector2.ZERO   # where the video is on screen (he looks there)
var video_poll_t := 1.0
var video_playing_t := 0.0
var video_silent_t := 0.0
var video_sound_now := false
var video_raw_silent_t := 0.0
var watch_pause_asked := false
var watch_side := 1         # 1 = video is on his right, -1 = on his left
var watch_phase := "watch"  # "watch" (looking) or "eat" (taking popcorn)
var watch_t := 0.0
var watch_wait := 2.0       # seconds until the next handful of popcorn
var watch_eat_len := 2.0
var watch_manual := false   # started from the menu (demo) instead of by a real video
var watch_cd := 0.0
var watch_sit := false      # randomly standing or sitting while eating popcorn, switches every 10-15 min
var watch_switch_t := 0.0
var resume_watch := false   # moved while watching: resume popcorn in the new spot after landing

var pivot: Node3D
var cam: Camera3D
var skeleton: Skeleton3D
var snack_bone := -1      # the bone that carries the cookie: food is drawn on it too
var hand_r_bone := -1     # used to carry the laptop cleanly around his side without clipping
var cookie_node: Node3D   # the cookie in his hands during the eating animation (hidden while he eats popcorn)
var fx_mode := ""
var fx_time := 0.0
var fx_delay := 0.0
var fx_rot := 0.0
var fx_x := 0.0
var fx_y := 0.0
var fx_pitch := 0.0
var fx_yaw := 0.0
var fx_sx := 1.0
var fx_sy := 1.0

func _ready() -> void:
	load_settings()
	# the right-click menu is its own little window, so it can be bigger than the pet
	get_viewport().gui_embed_subwindows = false
	get_window().size = Vector2i(Vector2(400, 400) * pet_size)
	get_window().files_dropped.connect(on_files_dropped)

	# everything is created here, so there is nothing to set up by hand
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.2
	camera.position = Vector3(0, 1.45, 5)
	add_child(camera)
	cam = camera

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, -30, 0)
	add_child(light)

	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	surroundings.environment.ambient_light_energy = 0.4
	add_child(surroundings)

	var screen := SubViewport.new()
	screen.size = Vector2i(512, 384)
	screen.msaa_2d = SubViewport.MSAA_4X
	screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(screen)
	face = load("res://face.gd").new()
	screen.add_child(face)

	# the robot sits inside a pivot node so we can tilt and squash it without
	# fighting the baked animations
	pivot = Node3D.new()
	pivot.position = PIVOT
	add_child(pivot)
	var robot: Node3D = load("res://pet_robot.glb").instantiate()
	robot.position -= PIVOT
	pivot.add_child(robot)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = screen.get_texture()
	cookie_node = robot.find_child("Cookie", true, false)
	skeleton = robot.find_child("Skeleton3D", true, false)
	if skeleton:
		snack_bone = skeleton.find_bone("snack")
		hand_r_bone = skeleton.find_bone("hand_R")
	var screen_mesh: MeshInstance3D = robot.find_child("Screen", true, false)
	screen_mesh.material_override = mat

	anim = robot.find_child("AnimationPlayer", true, false)
	# stop with a clear message if the model file is an old one
	for base in ["idle", "dangle", "sleep", "ask_pet", "hang_left", "hang_right", "hang_top",
			"land_soft", "land_hard", "wave", "wake_up", "eat", "petted"]:
		if not anim.has_animation(clip(base)):
			push_error("pet_robot.glb has no '%s'. It only has: %s" % [base, anim.get_animation_list()])
			set_process(false)
			set_process_input(false)
			return
	for base in ["idle", "dangle", "sleep", "ask_pet", "hang_left", "hang_right", "hang_top"]:
		anim.get_animation(clip(base)).loop_mode = Animation.LOOP_LINEAR
	make_watch_eat_anims()
	make_laptop_anims()

	make_bubble()
	butterfly = load("res://butterfly.gd").new()
	butterfly.scale = Vector2(pet_size, pet_size)
	butterfly.visible = false
	add_child(butterfly)
	props = Props.new()
	props.scale = Vector2(pet_size, pet_size)
	props.visible = false
	add_child(props)
	packer = PackerScript.new()
	add_child(packer)
	packer.setup(robot, self, pet_size)
	packer.format_chosen.connect(_on_pack_format_chosen)
	packer.pack_cancelled.connect(_on_pack_cancelled)
	make_menu()

	# boot: start in bed, just above the taskbar on the right
	var area := screen_area()
	pos = Vector2(area.end - get_window().size) - Vector2(40, 0)
	get_window().position = Vector2i(pos)
	last_mouse = DisplayServer.mouse_get_position()
	last_hour = Time.get_datetime_dict_from_system()["hour"]
	remind_in = remind_min * 60.0
	wake(true)
	start_video_watcher()

func make_bubble() -> void:
	bubble_holder = CenterContainer.new()
	bubble_holder.position = Vector2(0, 14) * pet_size
	bubble_holder.scale = Vector2(pet_size, pet_size)
	bubble_holder.size = Vector2(400, 44)
	bubble_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bubble_holder)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1.0, 0.97, 0.9)
	box.set_corner_radius_all(16)
	box.set_content_margin_all(9)
	bubble = Label.new()
	bubble.add_theme_stylebox_override("normal", box)
	bubble.add_theme_color_override("font_color", Color(0.15, 0.12, 0.12))
	bubble.add_theme_font_size_override("font_size", 18)
	bubble.visible = false
	bubble_holder.add_child(bubble)

func say(text: String, force := false) -> void:
	if quiet_mode and not force:
		text = ""
	bubble.text = text
	bubble.visible = text != ""

# ------------------------------------------------------------ settings
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_FILE) == OK:
		size_idx = clampi(int(cfg.get_value("pet", "size", 1)), 0, SIZES.size() - 1)
		quiet_mode = bool(cfg.get_value("pet", "quiet", false))
		remind_min = int(cfg.get_value("pet", "remind", 0))
		hunger = float(cfg.get_value("pet", "hunger", 100.0))
		happy = float(cfg.get_value("pet", "happy", 80.0))
		energy = float(cfg.get_value("pet", "energy", 100.0))
		watch_enabled = bool(cfg.get_value("pet", "watch", true))
	pet_size = SIZES[size_idx]

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("pet", "size", size_idx)
	cfg.set_value("pet", "quiet", quiet_mode)
	cfg.set_value("pet", "remind", remind_min)
	cfg.set_value("pet", "hunger", hunger)
	cfg.set_value("pet", "happy", happy)
	cfg.set_value("pet", "energy", energy)
	cfg.set_value("pet", "watch", watch_enabled)
	cfg.save(SETTINGS_FILE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_settings()
		stop_video_watcher()
		if packer:
			packer.wait_cleanup()

func _exit_tree() -> void:
	if packer:
		packer.wait_cleanup()

# change the pet size while it is running, keeping its feet and middle where they were
func apply_size() -> void:
	pet_size = SIZES[size_idx]
	var old_size := get_window().size
	var new_size := Vector2i(Vector2(400, 400) * pet_size)
	get_window().size = new_size
	bubble_holder.position = Vector2(0, 14) * pet_size
	bubble_holder.scale = Vector2(pet_size, pet_size)
	butterfly.scale = Vector2(pet_size, pet_size)
	props.scale = Vector2(pet_size, pet_size)
	if packer:
		packer.apply_scale(pet_size)
	pos += Vector2(old_size - new_size) * Vector2(0.5, 1.0)
	if state in ["free", "busy", "asleep", "watch", "pack"]:
		settle()
	save_settings()

# ------------------------------------------------------------ helpers
# Godot may drop the "-loop" ending when it imports, so accept both names
func clip(base: String) -> String:
	return base if anim.has_animation(base) else base + "-loop"

func play(base: String, speed := 1.0) -> void:
	var animation := clip(base)
	anim.clear_queue()
	if anim.current_animation == animation:
		anim.stop()
	anim.play(animation, 0.12, speed)

func screen_area() -> Rect2i:
	return DisplayServer.screen_get_usable_rect(get_window().current_screen)

# put the pet back on the floor, inside the screen
func settle() -> void:
	var area := screen_area()
	var high := Vector2(area.end - get_window().size)
	pos = Vector2(clampf(pos.x, float(area.position.x), high.x), high.y)
	get_window().position = Vector2i(pos)

func set_state(new_state: String) -> void:
	if state == "watch" and new_state != "watch" and new_state != "drag":
		watch_cd = WATCH_COOLDOWN   # interrupted or finished: not straight back to the popcorn
	if not (new_state in ["drag", "fall"]):
		resume_watch = false
	if new_state != "fall":
		fall_reason = ""
	if state == "pack" and new_state != "pack":
		pack_phase = ""
		if packer:
			packer.show_choices(false)
			packer.follow_hand = false
			packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
	if state in AIR_STATES:
		settle()
	state = new_state
	if new_state != "mad":
		mad_mode = ""
	if new_state in ["chase", "ball", "bubbles", "weather", "peek", "pounce"]:
		rare_event_cd = RARE_EVENT_COOLDOWN
	state_time = 0.0
	pressing = false
	asking = false
	cues = []
	cue_time = 0.0
	cue_force = false
	follow = ""
	sleep_after = false
	fx_mode = ""
	fx_time = 0.0
	fx_delay = 0.0
	if new_state != "asleep":
		forced_sleep = false
		auto_wake_at_90 = false
	say("")
	if butterfly:
		butterfly.visible = false
	if props:
		props.stop()

# change how he feels (all values 0..100)
func bump(food := 0.0, joy := 0.0, rest := 0.0) -> void:
	hunger = clampf(hunger + food, 0.0, 100.0)
	happy = clampf(happy + joy, 0.0, 100.0)
	energy = clampf(energy + rest, 0.0, 100.0)

func idle_mood() -> String:
	if energy < DROWSY_AT:
		return "exhausted"   # eyes almost closed
	if minf(hunger, happy) < BAD_STAT:
		return "sad"
	if energy < SLEEPY_SAY:
		return "tired"       # half-closed, drooping eyes
	return "neutral"

func greeting() -> Array:
	var h: int = Time.get_datetime_dict_from_system()["hour"]
	if h >= 5 and h < 12:
		return ["happy", "good morning!"]
	if h >= 12 and h < 17:
		return ["happy", "good afternoon!"]
	if h >= 17 and h < 22:
		return ["happy", "good evening!"]
	return ["happy", "hi hi!"]

# ------------------------------------------------------------ actions
func go_free() -> void:
	var wants_sleep := sleep_after and (quiet > 4.0 or tired_nap)
	var next := follow
	set_state("free")
	play("idle")
	face.set_mood(idle_mood())
	think = randf_range(7.0, 13.0)
	if wants_sleep:
		fall_asleep()
		forced_sleep = tired_nap
		auto_wake_at_90 = tired_nap
		tired_nap = false
		return
	if next != "":
		run_action(next)

# play an animation, then return to normal
func perform(base: String, mood: String, text := "", seconds := 0.0) -> void:
	set_state("busy")
	busy_time = seconds if seconds > 0.0 else anim.get_animation(clip(base)).length
	play(base)
	anim.queue(clip("idle"))
	face.set_mood(mood)
	say(text)

# do something by name (used by the random behaviour, the menu and the test keys)
func run_action(action: String) -> void:
	match action:
		"hop": start_hop()
		"wave": perform("wave", "happy", "hi hi!")
		"glance":
			glance = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
			glance_time = 2.0
		"eat": eat()
		"feed": eat(true)
		"ask": ask_for_pet()
		"chase": start_chase()
		"dance": dance()
		"wink": wink()
		"sneeze": sneeze()
		"curious": curious()
		"walk": start_walk()
		"run": start_walk(true, 1 if randf() < 0.5 else -1)
		"hiccup": hiccup()
		"yawn": yawn()
		"think": think_about()
		"glitch": glitch()
		"shiver": shiver()
		"peek": start_peek()
		"pounce": start_pounce()
		"ball": start_ball()
		"bubbles": start_bubbles()
		"watch_left": start_watch(-1, true)
		"watch_right": start_watch(1, true)
		"watch_demo": start_watch(1 if randf() < 0.5 else -1, true)
		"rain": start_weather("rain")
		"snow": start_weather("snow")
		"tickle": tickle()
		"bow": bow()
		"nod": nod()
		"no": shake_no("neutral", "no!")
		"stretch": stretch()
		"shy": shy()
		"faint": faint("x_x")
		"faint_tired": faint("so sleepy...", true)
		"dizzy": start_dizzy()
		"bored": bored()
		"dollar": dollar_eyes()
		"suspicious": suspicious()
		"hungry": hungry()
		"lonely": lonely()
		"status": status()
		"wake": wake()
		"pet":
			pet_rest = 0.0
			pet()

func wake(boot := false) -> void:
	perform("wake_up", "sleepy")
	var hello := ["happy", "let's play!"]
	if boot:
		hello = greeting()
	cues = [[2.2, "neutral", ""], [0.7, "sleepy", "*stretch*"], [1.5, hello[0], hello[1]]]
	busy_time += 1.0
	wake_lock = busy_time
	fx("stretch", 2.4)

func eat(thanks := false) -> void:
	neglect = 0.0
	perform("eat", "neutral", "snack time!")
	cues = [[1.0, "happy", "nom nom"]]
	bump(30.0, 4.0, 0.0)
	if thanks:  # you fed him: he says thank you when he is done
		follow = "bow"

# right-click -> Feed him. Any food can win him over when he is angry.
func feed(kind: String) -> void:
	if try_appease("cookie" if kind == "cookie" else "food"):
		return
	neglect = 0.0
	if kind == "cookie":
		perform("eat", "love", "yay, a cookie!", 4.8)
		cues = [[0.9, "happy", "cronch cronch!", "munch"], [1.3, "love", "mmm, chocolate chip!", "love"], [1.2, "star", "best snack ever!", "pop"]]
		bump(30.0, 4.0, 0.0)
		follow = "bow"
		return
	var item := kind
	if kind == "fruit":
		item = ["watermelon", "apple", "orange"][randi() % 3]
	var d: Dictionary = FOODS[item]
	var intro: String = d["intro"]
	var colour := Color.WHITE
	var topping := ""
	if item == "milkshake":
		var names: Array = SHAKE_COLOURS.keys()
		var colour_name: String = names[randi() % names.size()]
		colour = SHAKE_COLOURS[colour_name]
		topping = SHAKE_TOPPINGS[colour_name]
		intro = intro % colour_name   # "yay, a green milkshake!"
	perform(d["anim"], d["mood"], intro, d["len"])
	cues = d["cues"].duplicate(true)
	if d["fx"] != "":
		fx(d["fx"])
	follow = "bow"   # says thank you at the end
	props.start_food(item, colour, topping)
	var gain: Array = d["stats"]
	bump(gain[0], gain[1], gain[2])

func ask_for_pet() -> void:
	perform("ask_pet", "plead", "pet me?", 8.0)
	asking = true

func pet(no_shy := false) -> void:
	if pet_rest > 0.0 or wake_lock > 0.0:   # still waking up: no reaction
		return
	pet_rest = 2.5
	neglect = 0.0
	bump(0.0, 10.0, 0.0)
	pet_streak += 1
	pet_streak_time = 30.0
	var grateful := pet_streak >= 3   # petted a lot in a short time
	var thanks := asking
	if randf() < 0.18 and not thanks and not grateful and not no_shy:
		perform("petted", "shy", "oh... stop it, you...")
		cues = [[1.6, "happy", "hehe"]]
		fx("shy")
		return
	perform("petted", "love", "yay, thank you!" if thanks else "hehe!")
	cues = [[2.0, "happy", ""]]
	fx("love")
	if grateful:
		pet_streak = 0
		follow = "bow"

# start a body motion (see body_fx); delay = seconds to wait before it starts
func fx(mode: String, delay := 0.0) -> void:
	fx_mode = mode
	fx_time = 0.0
	fx_delay = delay

# you shook it while holding it: it lands, spins, recovers, then gets angry
func start_dizzy() -> void:
	set_state("dizzy")
	play("land_soft")
	anim.queue(clip("idle"))
	face.set_mood("dizzy")
	say("x_x")
	cues = [[1.2, "dizzy", "so dizzy..."], [1.0, "sleepy", "...huh?"], [0.45, "neutral", ""],
			[0.4, "sleepy", ""], [0.35, "neutral", "?!"]]
	fx("dizzy")

func dance() -> void:
	perform("idle", "happy", "la la la~", 4.0)
	cues = [[1.5, "star", "yay!"], [1.5, "happy", "la la la~"]]
	fx("dance")
	bump(0.0, 5.0, -0.3)

func wink() -> void:
	perform("wave", "wink", "hi hi!")
	cues = [[1.2, "happy", ""]]
	fx("wink")
	bump(0.0, 3.0, 0.0)

func sneeze() -> void:
	perform("idle", "neutral", "", 3.8)
	cues = [[0.3, "squeeze", "ah..."], [0.9, "squeeze", "ahh..."], [0.7, "squeeze", "ACHOO!"], [1.0, "neutral", "*sniff*"]]
	fx("sneeze")

func curious() -> void:
	perform("idle", "neutral", "hm?", 3.6)
	cues = [[1.7, "neutral", "oh?"], [1.5, "happy", ""]]
	fx("curious")

# ---- new little reactions
func yawn(then_sleep := false) -> void:
	perform("idle", "yawn", "*yaaawn*", 3.0)
	cues = [[2.2, "sleepy", ""]]
	fx("yawn")
	sleep_after = then_sleep

func hiccup() -> void:
	perform("idle", "surprised", "hic!", 3.6)
	cues = [[0.35, "neutral", ""], [0.65, "surprised", "hic!"], [0.35, "neutral", ""],
			[0.65, "surprised", "hic!"], [0.35, "neutral", ""], [0.65, "neutral", "...excuse me"]]
	fx("hiccup")

func shiver() -> void:
	perform("idle", "cold", "brrr!", 3.5)
	cues = [[2.5, "neutral", "*sniff*"]]
	fx("shiver")

func nod() -> void:
	perform("idle", "happy", "yes!", 2.0)
	fx("nod")

func shake_no(mood: String, text: String) -> void:
	perform("idle", mood, text, 2.0)
	fx("shakeno")

func bow() -> void:
	perform("idle", "happy", "thank you!", 2.5)
	fx("bow")

func stretch() -> void:
	perform("idle", "happy", "*stretch*", 3.0)
	fx("stretch", 0.4)

func shy() -> void:
	perform("idle", "shy", "oh... stop...", 3.2)
	cues = [[1.8, "shy", "hehe..."], [1.0, "happy", ""]]
	fx("shy")

func tickle(line1 := "hehehe!", line2 := "stop it, haha!") -> void:
	perform("idle", "laugh", line1, 3.0)
	cues = [[1.5, "laugh", line2], [1.2, "happy", ""]] if line2 != "" else [[2.7, "happy", ""]]
	fx("laugh")
	bump(0.0, 6.0, -0.2)

func think_about() -> void:
	perform("idle", "thinking", "hmm...", 3.5)
	cues = [[2.2, "star", "aha!"], [1.0, "happy", ""]]
	fx("think")

func glitch() -> void:
	perform("idle", "glitch", "b-b-bzzt!", 2.5)
	cues = [[1.6, "neutral", "...rebooting"], [0.9, "neutral", ""]]
	fx("glitch")

func bored() -> void:
	perform("idle", "bored", "...", 3.2)
	cues = [[1.8, "bored", "*sigh*"], [1.0, "neutral", ""]]
	fx("eyeroll")

func suspicious() -> void:
	perform("idle", "suspicious", "...what?", 3.0)
	cues = [[1.6, "suspicious", "...are you okay?"], [1.2, "neutral", ""]]
	fx("lean")

func dollar_eyes() -> void:
	perform("idle", "dollar", "$$$", 2.5)
	fx("wink")

func faint(reason: String, tired := false) -> void:
	faint_cd = 120.0
	perform("land_hard", "faint", "x_x", 3.8)
	cues = [[1.0, "faint", reason], [1.8, "sleepy", "...huh?"], [0.8, "neutral", ""]]
	fx("faint")
	sleep_after = tired
	tired_nap = tired

func hungry() -> void:
	perform("idle", "plead", "i'm hungry...", 4.5)
	cues = [[2.2, "sad", "can i have a snack?"]]
	fx("rumble")

func lonely() -> void:
	perform("idle", "sad", "i'm lonely...", 4.5)
	cues = [[2.2, "plead", "play with me?"]]
	fx("slump")

# show how he feels. He only complains about what is really low, so it always matches his stats.
func status() -> void:
	var low_h := hunger < LOW_STAT
	var low_e := energy < SLEEPY_SAY
	var low_j := happy < LOW_STAT
	var count := int(low_h) + int(low_e) + int(low_j)
	var mood := "happy"
	var lines: Array = []
	if count == 0:
		if minf(hunger, minf(happy, energy)) > 60.0:
			lines = ["i feel great!"]
		else:
			lines = ["i'm okay"]
			mood = "neutral"
	elif count == 3:
		lines = ["i feel terrible...", "i need food, rest and a friend."]
		mood = "sad"
	else:
		var names := PackedStringArray()
		if low_h:
			names.append("so hungry" if hunger < BAD_STAT else "hungry")
		if low_e:
			names.append("so sleepy" if energy < SLEEP_AT else "sleepy")
		if low_j:
			names.append("so lonely" if happy < BAD_STAT else "lonely")
		lines = ["i'm " + " and ".join(names) + "..."]
		if count == 1:
			if low_h:
				lines.append("but i'm not tired or sad.")
			elif low_e:
				lines.append("but my tummy's full.")
			else:
				lines.append("but i'm fed and rested.")
		mood = "sad"
	if low_e:   # low energy shows in his eyes
		mood = "exhausted" if energy < SLEEP_AT else "tired"
	lines.append("food %d%%" % int(hunger))
	lines.append("joy %d%%" % int(happy))
	lines.append("energy %d%%" % int(energy))
	if pomo_phase != "off":
		lines.append("%s: %d min left" % ["focus" if pomo_phase == "work" else "break", int(ceil(pomo_left / 60.0))])
	if state == "asleep":   # woken up: gets up sleepy from bed, stretches, then slowly answers
		var gap := 2.4
		perform("wake_up", "sleepy", "", 5.6 + lines.size() * gap)
		wake_lock = busy_time
		fx("stretch", 2.4)
		cue_force = true
		cues = [[2.2, "sleepy", "mmm...?"], [1.6, "sleepy", "*yawn*"], [1.8, mood, lines[0]]]
		for i in range(1, lines.size()):
			cues.append([gap, mood, lines[i]])
		return
	perform("wave", mood, "", lines.size() * 2.0 + 0.5)
	cue_force = true
	say(lines[0], true)
	cues = []
	for i in range(1, lines.size()):
		cues.append([2.0, mood, lines[i]])

func start_hop() -> void:
	hops = randi_range(2, 5)
	hop_time = 0.0
	hop_dir = 1 if randf() < 0.5 else -1
	set_state("hop")

func start_chase() -> void:
	set_state("chase")
	play("idle")
	face.set_mood("neutral")
	say("ooh, a butterfly!")
	chase_side = 1 if randf() < 0.5 else -1
	chase_step = 0
	caught = randf() < 0.35
	bpos = Vector2(200 + 230 * chase_side, 120)
	butterfly.position = bpos * pet_size
	butterfly.visible = true

# watch it flutter, crouch, jump for it, then catch it or miss
func chase(delta: float, floor_y: float) -> void:
	var t := state_time
	var target: Vector2
	if t < 4.5:
		var path := Vector2(200 + sin(t * 2.1) * 135 * chase_side, 110 + sin(t * 3.7) * 45)
		target = Vector2(200 + 230 * chase_side, 120).lerp(path, minf(t, 1.0))
	elif t < 5.6:
		target = Vector2(200, 80)  # hovers just above the head
		if t > 5.0 and chase_step == 0:
			chase_step = 1
			say("")
			play("land_soft")  # crouch
	elif t < 6.3:
		if chase_step < 2:
			chase_step = 2
			play("hang_top")  # both hands up
		pos.y = floor_y - sin((t - 5.6) / 0.7 * PI) * 90.0 * pet_size
		get_window().position = Vector2i(pos)
		target = Vector2(212, 104) if caught else Vector2(200 - 70 * chase_side, 50)
	else:
		if chase_step < 3:
			chase_step = 3
			pos.y = floor_y
			get_window().position = Vector2i(pos)
			play("land_soft")
			anim.queue(clip("idle"))
			face.set_mood("star" if caught else "sad")
			say("you're my friend!" if caught else "aw, missed!")
			fx("dance" if caught else "slump")
			bump(0.0, 5.0 if caught else 1.0, -0.2)
		if caught and t < 8.6:
			target = Vector2(212, 104)  # sits on the sprout
		else:
			target = Vector2(200 - 300 * chase_side, -40)  # flies away
		if t > 10.0:
			go_free()
			return
	bpos = bpos.lerp(target, 1.0 - exp(-7.0 * delta))
	butterfly.position = (bpos + Vector2(0, sin(t * 11.0) * 3.0)) * pet_size
	# fade in/out near the window edge so it never looks cut off
	var edge := minf(minf(bpos.x, 400.0 - bpos.x), bpos.y) - 14.0
	butterfly.modulate.a = clampf(edge / 45.0, 0.0, 1.0)

func fall_asleep() -> void:
	asked_away = false
	set_state("asleep")
	forced_sleep = false
	play("sleep")
	face.set_mood("sleepy")
	say("z z z")

func hang(side: String) -> void:
	var area := screen_area()
	var low := Vector2(area.position)
	var high := Vector2(area.end - get_window().size)
	if side == "left":
		pos = Vector2(area.position.x - 150 * pet_size, clampf(pos.y, low.y, high.y))
	elif side == "right":
		pos = Vector2(area.end.x - 250 * pet_size, clampf(pos.y, low.y, high.y))
	else:
		pos = Vector2(clampf(pos.x, low.x, high.x), area.position.y - 112 * pet_size)
	get_window().position = Vector2i(pos)
	hang_side = side
	set_state("hang")
	play("hang_" + side)
	face.set_mood("happy")
	cues = [[1.5, "neutral", ""]]

# hanging from any screen edge (top, left or right): if he is too hungry or tired he lets go and falls
func hang_tick() -> void:
	if state_time < 3.0:
		return
	var starving := hunger < FALL_BELOW
	var tired := energy < SLEEPY_SAY
	if not starving and not tired:
		return
	fall_reason = "hungry" if (starving and (not tired or hunger <= energy)) else "tired"
	var peel := 120.0 * pet_size if hang_side == "left" else (-120.0 * pet_size if hang_side == "right" else 0.0)
	vel = Vector2(peel, 0.0)
	set_state("fall")

# ------------------------------------------------------------ anger (ignored for 15 minutes)
func start_mad(mode := "") -> void:
	if mode == "":
		mode = "stand" if randf() < 0.5 else "corner"
	var area := screen_area()
	var low_x := float(area.position.x)
	var high_x := float(area.end.x - get_window().size.x)
	set_state("mad")
	mad_mode = mode
	mad_time = randf_range(15.0, 20.0)   # how long the tantrum lasts
	mad_pets = 0
	mad_softened = false
	mad_reacting = false
	mad_react = 0.0
	mad_cd = 0.0
	mad_side = 1 if randf() < 0.5 else -1
	face.set_mood("angry")
	if mode == "corner":
		mad_phase = "go"
		mad_left = pos.x < (low_x + high_x) / 2.0
		walk_dir = -1 if mad_left else 1
		walk_speed = 170.0
		say("hmph! i'm going away.")
		cues = [[2.2, "angry", ""]]
		play("idle")
		fx("walk")
	else:
		mad_phase = "sit"
		say("hmph!")
		cues = [[2.0, "angry", ""]]
		play("idle")
		mad_pose()

func mad_pose() -> void:
	face.set_mood("sad" if mad_softened else "angry")
	if mad_mode == "corner":
		fx("madback")
		if anim.current_animation != "mad_sit":
			anim.clear_queue()
			anim.play("mad_sit", 0.25)
	else:
		fx("madside")

func mad_tick(delta: float, low: Vector2, high: Vector2) -> void:
	mad_cd -= delta
	if mad_phase == "go":   # walking to the corner
		var target := low.x if mad_left else high.x
		pos.x = move_toward(pos.x, target, 170.0 * pet_size * delta)
		pos.y = high.y
		get_window().position = Vector2i(pos)
		if absf(pos.x - target) < 1.0:
			mad_phase = "sit"
			mad_pose()
		return
	mad_time = maxf(mad_time - delta, 0.0)
	if mad_reacting:
		mad_react -= delta
		if mad_react <= 0.0:
			mad_reacting = false
			mad_cd = 2.0
			say("")
			mad_pose()
		return
	if mad_time <= 0.0 and not mad_softened:   # tantrum over: he is ready to be convinced
		mad_softened = true
		say("...hmph.")
		cues = [[2.2, "sad", ""]]
		face.set_mood("sad")
	# walking up to him while he is still angry
	if mad_time > 0.0 and mad_cd <= 0.0 and quiet == 0.0:
		var centre := Vector2(get_window().position) + Vector2(200, 240) * pet_size
		if Vector2(DisplayServer.mouse_get_position()).distance_to(centre) < 120.0 * pet_size:
			mad_refuse()

# "no no no" (standing) or "go away" (corner)
func mad_refuse(kind := "pet") -> void:
	if mad_reacting:
		return
	mad_reacting = true
	mad_react = 2.0
	face.set_mood("angry")
	if mad_mode == "corner":
		say(pick_line(CORNER_PET if kind == "pet" else (CORNER_FOOD if kind == "food" else CORNER_COOKIE)))
	else:
		say(pick_line(STAND_PET if kind == "pet" else (STAND_FOOD if kind == "food" else STAND_COOKIE)))
		fx("shakeno")   # shakes his head left and right

# a random line from the list, never the same one twice in a row
func pick_line(lines: Array) -> String:
	var choices := lines.duplicate()
	choices.erase(last_mad_line)
	last_mad_line = choices[randi() % choices.size()]
	return last_mad_line

# you tried to pet or feed him while he is angry. Returns true if he handled it.
func try_appease(kind: String) -> bool:
	if mad_mode == "":
		return false
	if mad_phase == "go" or mad_time > 0.0:
		mad_refuse(kind)
	elif kind == "cookie" or kind == "food":
		forgive("cookie")
	else:
		mad_pets += 1
		if mad_pets >= 2:
			forgive("pet")
		else:
			say("...hmph. again?")
			cues = [[1.8, "sad", ""]]
			face.set_mood("sad")
	return true

func forgive(kind: String) -> void:
	mad_mode = ""
	mad_pets = 0
	neglect = 0.0
	if kind == "cookie":
		perform("eat", "neutral", "food?! for me?!")
		cues = [[1.0, "happy", "nom nom... ok, i forgive you!"]]
		bump(30.0, 15.0, 0.0)
		follow = "bow"
	elif kind == "pet":
		perform("petted", "love", "ok... i forgive you!")
		cues = [[1.6, "happy", "don't ignore me again!"]]
		fx("love")
		bump(0.0, 15.0, 0.0)
	else:
		perform("wave", "happy", "i calmed down!", 2.5)

# which screen edge was the pet pushed into?
func edge_at(area: Rect2i) -> String:
	var middle := pos + Vector2(200, 250) * pet_size  # centre of the robot in the window
	if middle.y < area.position.y + 120 * pet_size:
		return "top"
	if middle.x < area.position.x + 110 * pet_size:
		return "left"
	if middle.x > area.end.x - 110 * pet_size:
		return "right"
	return ""

# ------------------------------------------------------------ walking, running away, pouncing, peeking
func start_walk(run := false, dir := 0) -> void:
	set_state("walk")
	play("idle")
	walk_run = run
	walk_dir = dir if dir != 0 else (1 if randf() < 0.5 else -1)
	walk_speed = 330.0 if run else 110.0
	walk_time = randf_range(1.0, 1.5) if run else randf_range(3.0, 6.0)
	face.set_mood("scared" if run else "happy")
	fx("walk")
	bump(0.0, 1.0, -0.3 if run else -0.1)

func start_flee(from_mouse: Vector2i) -> void:
	var centre_x := float(get_window().position.x) + 200.0 * pet_size
	start_walk(true, -1 if float(from_mouse.x) > centre_x else 1)
	say("eek!")

func walk_step(delta: float, low: Vector2, high: Vector2) -> void:
	pos.x += walk_dir * walk_speed * pet_size * delta
	if pos.x <= low.x:
		pos.x = low.x
		walk_dir = 1
	elif pos.x >= high.x:
		pos.x = high.x
		walk_dir = -1
	pos.y = high.y
	get_window().position = Vector2i(pos)
	if state_time >= walk_time:
		if walk_run:  # stops far away and peeks back
			perform("idle", "suspicious", "...", 3.4)
			cues = [[1.4, "suspicious", "is it gone?"], [1.4, "happy", "hehe!"]]
			fx("lean")
		else:
			go_free()

func start_pounce() -> void:
	var centre_x := float(get_window().position.x) + 200.0 * pet_size
	if absf(float(DisplayServer.mouse_get_position().x) - centre_x) < 180.0 * pet_size:
		curious()  # the cursor is too close to sneak up on
		return
	set_state("pounce")
	play("idle")
	face.set_mood("happy")
	say("is that a cursor?")
	pounce_step = 0
	pounce_t = 0.0

# sneak up on the cursor, crouch, jump, and catch it
func pounce(delta: float, low: Vector2, high: Vector2) -> void:
	var t := state_time
	var centre_x := pos.x + 200.0 * pet_size
	var dx := float(DisplayServer.mouse_get_position().x) - centre_x
	match pounce_step:
		0:
			if absf(dx) > 70.0 * pet_size and t < 7.0:
				pos.x = clampf(pos.x + signf(dx) * 230.0 * pet_size * delta, low.x, high.x)
				pos.y = high.y - absf(sin(t * 9.0)) * 4.0
				if t > 1.5:
					say("")
			else:
				pos.y = high.y
				pounce_t = t
				if t < 7.0:
					pounce_step = 1
					play("land_soft")  # crouch
					face.set_mood("neutral")
				else:
					pounce_step = 4
					say("aw, it got away")
					face.set_mood("sad")
					fx("slump")
		1:
			if t - pounce_t > 0.5:
				pounce_step = 2
				pounce_t = t
				play("hang_top")
		2:
			var k := (t - pounce_t) / 0.6
			pos.y = high.y - sin(minf(k, 1.0) * PI) * 100.0 * pet_size
			pos.x = clampf(pos.x + signf(dx) * 120.0 * pet_size * delta, low.x, high.x)
			if k >= 1.0:
				pounce_step = 3
				pounce_t = t
				pos.y = high.y
				play("land_soft")
				anim.queue(clip("idle"))
				face.set_mood("star")
				say("got your cursor!")
				fx("dance")
				bump(0.0, 6.0, -0.2)
		_:
			if t - pounce_t > 2.2:
				go_free()
				return
	get_window().position = Vector2i(pos)

# where the window sits while hiding (amount 0) or peeking in (amount 1) from a screen edge
func peek_pos(amount: float) -> Vector2:
	var area := screen_area()
	var s := pet_size
	var hidden: Vector2
	var shown: Vector2
	match peek_edge:
		"left":
			hidden = Vector2(area.position.x - 400.0 * s, peek_along)
			shown = Vector2(area.position.x - 150.0 * s, peek_along)
		"right":
			hidden = Vector2(area.end.x, peek_along)
			shown = Vector2(area.end.x - 250.0 * s, peek_along)
		"top":
			hidden = Vector2(peek_along, area.position.y - 400.0 * s)
			shown = Vector2(peek_along, area.position.y - 112.0 * s)
		_:
			hidden = Vector2(peek_along, area.end.y)
			shown = Vector2(peek_along, area.end.y - 270.0 * s)
	return hidden.lerp(shown, amount)

func start_peek() -> void:
	set_state("peek")
	face.set_mood("neutral")
	# a random edge (never the same one twice in a row) and a random spot along it
	var edges := ["left", "right", "top", "bottom"]
	edges.erase(last_peek_edge)
	peek_edge = edges[randi() % edges.size()]
	last_peek_edge = peek_edge
	peek_step = 0
	var area := screen_area()
	var lo := Vector2(area.position)
	var hi := Vector2(area.end - get_window().size)
	if peek_edge == "left" or peek_edge == "right":
		peek_along = randf_range(lerpf(lo.y, hi.y, 0.12), lerpf(lo.y, hi.y, 0.88))
	else:
		peek_along = randf_range(lerpf(lo.x, hi.x, 0.12), lerpf(lo.x, hi.x, 0.88))
	play("idle" if peek_edge == "bottom" else "hang_" + peek_edge)
	pos = peek_pos(0.0)
	get_window().position = Vector2i(pos)
	place_bubble()

# keep the speech bubble inside the part of the window that is actually on screen
func place_bubble() -> void:
	var s := pet_size
	var x0 := 0.0
	var x1 := 400.0
	var y := 14.0
	if state == "peek":
		var area := screen_area()
		var wp := Vector2(get_window().position)
		x0 = clampf((float(area.position.x) - wp.x) / s, 0.0, 400.0)
		x1 = clampf((float(area.end.x) - wp.x) / s, 0.0, 400.0)
		if x1 - x0 < 120.0:   # nearly hidden: no point in a bubble yet
			x0 = 0.0
			x1 = 400.0
		if peek_edge == "top" and peek_step < 3:
			y = 340.0   # hanging from the top: the bubble goes below him, where it is on screen
	bubble_holder.size = Vector2(x1 - x0, 44.0)
	bubble_holder.position = Vector2(x0, y) * s

# hide, slide in from a screen edge, look around, then jump out: BOO!
func peek(low: Vector2, high: Vector2) -> void:
	var t := state_time
	if t < 0.7:
		pos = peek_pos(0.0)
	elif t < 1.5:
		pos = peek_pos(smoothstep(0.0, 1.0, (t - 0.7) / 0.8))
	elif t < 3.2:
		pos = peek_pos(1.0)
		if peek_step == 0:
			peek_step = 1
			face.set_mood("suspicious")
			say("...")
		if t > 2.3 and peek_step == 1:
			peek_step = 2
			face.set_mood("happy")
			say("peek-a-boo?")
	elif t < 3.8:
		if peek_step < 3:
			peek_step = 3
			peek_from = pos
			var span := high.x - low.x
			peek_target = Vector2(randf_range(low.x + span * 0.2, high.x - span * 0.2), high.y)
			face.set_mood("star")
			say("BOO!")
			play("hang_top")
		var k := (t - 3.2) / 0.6
		pos = peek_from.lerp(peek_target, smoothstep(0.0, 1.0, k))
		pos.y -= sin(k * PI) * 80.0 * pet_size
	else:
		if peek_step < 4:
			peek_step = 4
			pos = peek_target
			play("land_soft")
			anim.queue(clip("idle"))
			face.set_mood("happy")
			say("hehe, got you!")
			fx("dance")
			bump(0.0, 5.0, -0.1)
		if t > 5.5:
			go_free()
			return
	get_window().position = Vector2i(pos)
	place_bubble()

# ------------------------------------------------------------ ball, bubbles, weather
func start_ball() -> void:
	set_state("ball")
	play("idle")
	face.set_mood("surprised")
	say("ooh, a ball!")
	ball_side = 1 if randf() < 0.5 else -1
	ball_step = 0
	props.start("ball")
	props.ball_pos = Vector2(200 + 230 * ball_side, 220)
	props.ball_vel = Vector2(-ball_side * randf_range(220.0, 300.0), -250.0)

# watch the ball bounce, crouch, jump and kick it away
func ball(floor_y: float) -> void:
	var t := state_time
	if t > 1.0 and ball_step == 0:
		ball_step = 1
		face.set_mood("happy")
		say("")
	if t >= 3.5 and ball_step < 2:
		ball_step = 2
		props.steering = true
		props.steer_to = Vector2(200 + 75 * ball_side, 363)
	if t >= 4.6 and ball_step < 3:
		ball_step = 3
		play("land_soft")  # crouch
	if t >= 5.1 and t < 5.8:
		if ball_step < 4:
			ball_step = 4
			play("hang_top")
		var k := (t - 5.1) / 0.7
		pos.y = floor_y - sin(k * PI) * 80.0 * pet_size
		get_window().position = Vector2i(pos)
		if k >= 0.45 and ball_step < 5:
			ball_step = 5
			props.steering = false
			props.ball_vel = Vector2(-ball_side * randf_range(250.0, 380.0), -560.0)
			face.set_mood("star")
			say("goal!")
			fx("dance")
			bump(0.0, 5.0, -0.2)
	if t >= 5.8 and ball_step < 6:
		ball_step = 6
		pos.y = floor_y
		get_window().position = Vector2i(pos)
		play("land_soft")
		anim.queue(clip("idle"))
	if t >= 9.5:
		perform("idle", "happy", "that was fun!", 1.8)

func start_bubbles() -> void:
	set_state("bubbles")
	play("idle")
	face.set_mood("happy")
	say("ooh, bubbles!")
	cues = [[1.5, "happy", "pop them!"], [3.0, "happy", ""]]
	props.start("bubbles")
	bubble_next = 0.0
	bubble_popped = 0

# bubbles float up from below, click them to pop them
func bubbles(delta: float) -> void:
	var t := state_time
	if t < 6.0:
		bubble_next -= delta
		if bubble_next <= 0.0:
			bubble_next = 0.55
			props.add_bubble()
	if fx_mode != "" and fx_time > 2.6:   # a pop reaction is over
		fx_mode = ""
	if (t > 6.5 and props.alive_count() == 0) or t > 14.0:
		var popped := bubble_popped
		perform("idle", "happy" if popped >= 5 else "neutral", "got them all!" if popped >= 8 else ("that was fun!" if popped > 0 else "they floated away..."), 2.5)

# popping a bubble: dance, laugh, jump (wheee!) or clap (sometimes with a thank you). Never a shocked face.
func on_bubble_popped() -> void:
	bubble_popped += 1
	neglect = 0.0
	bump(0.0, 1.0, 0.0)
	var options := ["dance", "laugh", "jump", "clap"]
	options.erase(last_bubble_react)   # never the same reaction twice in a row
	var pick: String = options[randi() % options.size()]
	last_bubble_react = pick
	cue_time = 0.0
	match pick:
		"dance":
			face.set_mood("happy")
			say("la la la~")
			cues = [[1.3, "star", "yay!"], [1.3, "happy", ""]]
			fx("dance")
		"laugh":
			face.set_mood("laugh")
			say("hehe!")
			cues = [[1.2, "laugh", "haha!"], [1.2, "happy", ""]]
			fx("laugh")
		"jump":
			face.set_mood("star")
			say("wheee!")
			cues = [[1.0, "happy", ""]]
			fx("jump")
		"clap":
			face.set_mood("happy")
			say("*clap clap*")
			if randf() < 0.2:   # "thank you" only about once in 5 claps
				cues = [[1.1, "happy", "thank you!", "bow"], [1.8, "happy", ""]]
			else:
				cues = [[1.4, "happy", ""]]
			fx("clap")

func start_weather(kind: String) -> void:
	set_state("weather")
	play("idle")
	weather_kind = kind
	weather_time = randf_range(8.0, 11.0)
	props.start(kind)
	if kind == "rain":
		face.set_mood("sad")
		say("oh no, rain!")
		cues = [[1.8, "happy", "umbrella time!"], [3.0, "happy", "splish splash"]]
	else:
		face.set_mood("happy")
		say("ooh, snow!")
		cues = [[2.0, "cold", "brrr..."], [3.0, "happy", "...so pretty"]]
		fx("shiver")

func weather() -> void:
	props.umbrella_target = 1.0 if (weather_kind == "rain" and state_time > 2.0) else 0.0
	if state_time > weather_time:
		perform("wave", "happy", "it stopped!" if weather_kind == "rain" else "bye bye, snow!", 2.5)

# ------------------------------------------------------------ clicks, files, right-click menu
# clicking on him: stroke... tickle... "stop it!"... and after too many he sulks
func poke() -> void:
	if wake_lock > 0.0:   # still waking up: clicks do nothing
		return
	pokes += 1
	poke_decay = 5.0
	if sulk > 0.0:
		pokes = 0   # clicks while he sulks must not stack up into a second sulk
		sentence_lock = 1.0
		perform("idle", "angry", "hmph.", 1.5)
		fx("slump")
	elif pokes >= 10:
		pokes = 0
		sulk = 5.0   # how many seconds he sulks
		sentence_lock = 3.4   # he gets to finish his sentence, nobody can interrupt it
		perform("idle", "angry", "hmph!", 5.0)
		cues = [[1.2, "angry", "I won't talk to you now."], [2.2, "sad", "..."]]
		fx("slump")
		bump(0.0, -8.0, 0.0)
	elif pokes == 6:
		tickle("Hey! enough!", "")
	elif pokes == 8:
		tickle("NOOO! Not anymore", "")
	elif pokes == 9:
		shake_no("angry", "AAAA!")
	elif pokes >= 5:
		shake_no("angry", "stop it!")
	elif pokes >= 3:
		tickle()
	else:
		pet_rest = 0.0
		pet(true)

# every click goes through the click pipeline above (no separate double-click reaction any more)
func on_click() -> void:
	poke()

# drop file(s) on him: he eats them, offers zip/rar/tar, pulls out his laptop, sits & types, and exports!
func on_files_dropped(files: PackedStringArray) -> void:
	if files.is_empty() or wake_lock > 0.0 or state in ["drag", "fall", "dizzy", "mad", "asleep"]:
		return
	if try_appease("cookie"):   # angry: a "snack" can win him over
		return
	pack_files = files.duplicate()
	set_state("pack")
	pack_phase = "eat"
	pack_t = 0.0
	neglect = 0.0
	play("eat", 2.8)
	anim.queue(clip("idle"))
	face.set_mood("dollar")
	var label := files[0].get_file() if files.size() == 1 else ("%d files" % files.size())
	if label.length() > 16:
		label = label.substr(0, 14) + ".."
	say("ooh, " + label + "!")
	cues = [[0.45, "happy", "nom nom!"], [0.85, "star", "pick a format!"]]
	props.start_file_snack()
	bump(15.0, 6.0, 0.0)

func all_menus() -> Array:
	return [menu, play_menu, size_menu, remind_menu, feed_menu, test_act_menu, test_stat_menu, test_anger_menu]

func make_menu() -> void:
	menu = PopupMenu.new()
	play_menu = PopupMenu.new()
	size_menu = PopupMenu.new()
	remind_menu = PopupMenu.new()
	feed_menu = PopupMenu.new()
	test_act_menu = PopupMenu.new()
	test_stat_menu = PopupMenu.new()
	test_anger_menu = PopupMenu.new()
	play_menu.name = "PlayMenu"
	size_menu.name = "SizeMenu"
	remind_menu.name = "RemindMenu"
	feed_menu.name = "FeedMenu"
	test_act_menu.name = "TestActMenu"
	test_stat_menu.name = "TestStatMenu"
	test_anger_menu.name = "TestAngerMenu"
	menu.add_child(play_menu)
	menu.add_child(size_menu)
	menu.add_child(remind_menu)
	menu.add_child(feed_menu)
	menu.add_child(test_act_menu)
	menu.add_child(test_stat_menu)
	menu.add_child(test_anger_menu)
	add_child(menu)
	for m in all_menus():
		m.add_theme_font_size_override("font_size", 16)
		m.id_pressed.connect(on_menu)

func open_menu() -> void:
	for m in all_menus():
		m.clear()
	for i in PLAY_ITEMS.size():
		play_menu.add_item(PLAY_ITEMS[i][0], M_PLAY + i)
	for i in SIZES.size():
		size_menu.add_radio_check_item(SIZE_NAMES[i], M_SIZE + i)
		size_menu.set_item_checked(i, i == size_idx)
	for i in REMIND_CHOICES.size():
		var label := "Off" if REMIND_CHOICES[i] == 0 else "Every %d min" % REMIND_CHOICES[i]
		remind_menu.add_radio_check_item(label, M_REMIND + i)
		remind_menu.set_item_checked(i, REMIND_CHOICES[i] == remind_min)
	if SHOW_TEST_MENU:
		for i in TEST_ACTIONS.size():
			test_act_menu.add_item(TEST_ACTIONS[i][0], M_TEST_ACT + i)
		for i in TEST_STATS.size():
			test_stat_menu.add_item("Stats: " + TEST_STATS[i][0], M_TEST_STAT + i)
		test_stat_menu.add_separator()
		test_stat_menu.add_item("Show stats now (How are you?)", M_STATUS)
		for i in TEST_ANGER.size():
			test_anger_menu.add_item(TEST_ANGER[i], M_TEST_ANGER + i)
	if state == "asleep":   # while he sleeps there are only two choices
		menu.add_item("Wake up", M_SLEEP)
		menu.add_item("How are you?", M_STATUS)
		if SHOW_TEST_MENU:
			menu.add_separator()
			menu.add_submenu_node_item("Test: anger / hang / clicks", test_anger_menu)
			menu.add_submenu_node_item("Test: stats", test_stat_menu)
			menu.add_submenu_node_item("Test: other actions", test_act_menu)
		menu.popup(Rect2i(DisplayServer.mouse_get_position(), Vector2i.ZERO))
		return
	for i in FEED_ITEMS.size():
		feed_menu.add_item(FEED_ITEMS[i][0], M_FEEDS + i)
	menu.add_submenu_node_item("Feed him", feed_menu)
	menu.add_item("Pet me", M_PET)
	menu.add_submenu_node_item("Play", play_menu)
	menu.add_item("How are you?", M_STATUS)
	menu.add_item("Wake up" if state == "asleep" else "Go to sleep", M_SLEEP)
	menu.add_separator()
	menu.add_submenu_node_item("Size", size_menu)
	menu.add_check_item("Quiet mode", M_QUIET)
	menu.set_item_checked(menu.get_item_index(M_QUIET), quiet_mode)
	if OS.get_name() == "Windows":
		menu.add_check_item("Watch videos with me", M_WATCH)
		menu.set_item_checked(menu.get_item_index(M_WATCH), watch_enabled)
		menu.add_item("What do you see? (video check)", M_VIDEO_INFO)
	menu.add_submenu_node_item("Reminders", remind_menu)
	if pomo_phase == "off":
		menu.add_item("Start pomodoro (25 min)", M_POMO)
	else:
		menu.add_item("Stop pomodoro (%d min left)" % int(ceil(pomo_left / 60.0)), M_POMO)
	if SHOW_TEST_MENU:
		menu.add_separator()
		menu.add_submenu_node_item("Test: anger / hang / clicks", test_anger_menu)
		menu.add_submenu_node_item("Test: stats", test_stat_menu)
		menu.add_submenu_node_item("Test: other actions", test_act_menu)
	menu.add_separator()
	menu.add_item("Quit", M_QUIT)
	menu.popup(Rect2i(DisplayServer.mouse_get_position(), Vector2i.ZERO))

# TESTING: trigger anger, hanging, stats and every other action by hand
func on_test_anger(i: int) -> void:
	match i:
		0: start_mad("stand")
		1: start_mad("corner")
		2: mad_time = 0.0
		3:
			if mad_mode != "":
				forgive("test")
		4: neglect = NEGLECT_ANGRY - 2.0   # he gets angry in a couple of seconds
		5:
			pokes = 9
			poke()
		6: hang("top")
		7: hang("left")
		8: hang("right")
		9:
			hunger = 15.0
			hang("top")
		10:
			energy = 15.0
			hang("top")

func on_menu(id: int) -> void:
	if state in ["drag", "fall", "dizzy"]:
		return
	if wake_lock > 0.0 and (id in [M_FEED, M_PET, M_STATUS, M_SLEEP] or (id >= M_PLAY and id < M_PLAY + PLAY_ITEMS.size()) or (id >= M_FEEDS and id < M_FEEDS + FEED_ITEMS.size())):
		return
	if id >= M_TEST_ACT and id < M_TEST_ACT + TEST_ACTIONS.size():
		run_action(TEST_ACTIONS[id - M_TEST_ACT][1])
	elif id >= M_TEST_STAT and id < M_TEST_STAT + TEST_STATS.size():
		var row: Array = TEST_STATS[id - M_TEST_STAT]
		hunger = float(row[1])
		happy = float(row[2])
		energy = float(row[3])
	elif id >= M_TEST_ANGER and id < M_TEST_ANGER + TEST_ANGER.size():
		on_test_anger(id - M_TEST_ANGER)
	elif id >= M_FEEDS and id < M_FEEDS + FEED_ITEMS.size():
		feed(FEED_ITEMS[id - M_FEEDS][1])
	elif mad_mode != "" and id == M_PET:   # angry: pets only work after the tantrum
		try_appease("pet")
	elif mad_mode != "" and (id == M_STATUS or id == M_SLEEP or (id >= M_PLAY and id < M_PLAY + PLAY_ITEMS.size())):
		mad_refuse()
	elif id >= M_PLAY and id < M_PLAY + PLAY_ITEMS.size():
		run_action(PLAY_ITEMS[id - M_PLAY][1])
	elif id >= M_SIZE and id < M_SIZE + SIZES.size():
		size_idx = id - M_SIZE
		apply_size()
	elif id >= M_REMIND and id < M_REMIND + REMIND_CHOICES.size():
		remind_min = REMIND_CHOICES[id - M_REMIND]
		remind_in = remind_min * 60.0
		save_settings()
	else:
		match id:
			M_FEED: eat(true)
			M_PET: run_action("pet")
			M_STATUS: status()
			M_SLEEP:
				if state == "asleep":
					wake()
				else:
					fall_asleep()
					forced_sleep = true
					auto_wake_at_90 = false
			M_VIDEO_INFO:
				perform("idle", "thinking", video_report(), 7.0)
			M_WATCH:
				watch_enabled = not watch_enabled
				save_settings()
				if not watch_enabled and state == "watch":
					go_free()
			M_QUIET:
				quiet_mode = not quiet_mode
				save_settings()
				if quiet_mode:
					say("")
				else:
					perform("wave", "happy", "i can talk again!", 2.5)
			M_POMO:
				if pomo_phase == "off":
					pomo_phase = "work"
					pomo_left = POMO_WORK
					perform("wave", "happy", "focus time! 25 min", 3.0)
				else:
					pomo_phase = "off"
					perform("wave", "neutral", "pomodoro stopped", 2.5)
			M_QUIT:
				save_settings()
				stop_video_watcher()
				get_tree().quit()

# reminders and the pomodoro timer
func remind() -> void:
	if quiet_mode:
		return
	if remind_water:
		perform("wave", "happy", "time to drink water!", 6.0)
		cues = [[3.0, "star", "stay hydrated!"]]
		fx("wink")
	else:
		perform("idle", "happy", "stretch break!", 6.0)
		cues = [[2.0, "happy", "stand up and stretch!"]]
		fx("stretch", 0.6)
	remind_water = not remind_water

func pomo_next() -> void:
	if pomo_phase == "work":
		pomo_phase = "break"
		pomo_left = POMO_BREAK
		perform("idle", "star", "break time! great job!", 5.0)
		cues = [[2.5, "happy", "5 min break~"]]
		fx("dance")
	else:
		pomo_phase = "work"
		pomo_left = POMO_WORK
		perform("wave", "happy", "back to work! you got this", 3.5)

# something special for the time of day
func hour_event(h: int) -> void:
	match h:
		8:
			perform("wave", "happy", "good morning!", 3.0)
		13:
			perform("eat", "happy", "lunch time!")
			cues = [[1.0, "happy", "nom nom"]]
			bump(25.0, 3.0, 0.0)
		20:
			perform("eat", "happy", "dinner time!")
			cues = [[1.0, "happy", "nom nom"]]
			bump(25.0, 3.0, 0.0)
		_:
			perform("idle", "yawn", "it's so late... sleep soon?", 4.0)
			cues = [[2.2, "sleepy", ""]]
			fx("yawn")

# ------------------------------------------------------------ mouse and keys
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):  # Esc closes the pet
		save_settings()
		get_tree().quit()

	# test keys: click the pet once, then press a key
	# 1 wake  2 eat  3 ask  4 butterfly  5 dizzy  6 dance  7 wink  8 sneeze  9 curious  0 love
	# Q yawn  W hiccup  E shiver  R nod  T shake no  Y bow  U stretch  I shy  O tickle  P think
	# A glitch  S faint  D bored  F dollar eyes  G suspicious  H walk  J run away  K pounce
	# L peek-a-boo  Z ball  X bubbles  C rain  V snow  B hungry  N lonely  M how are you
	if event is InputEventKey and event.pressed and not event.echo and wake_lock <= 0.0 and state in ["free", "busy", "asleep"]:
		test_key(event.keycode)

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		open_menu()
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if state == "pack" and packer and packer.ui_holder.visible and packer.ui_holder.get_global_rect().has_point(event.position):
				return
			# a click on a bubble pops it instead of grabbing the pet
			if state == "bubbles" and props.pop_at(event.position / pet_size):
				on_bubble_popped()
				return
			if state == "mad":   # angry: he does not want to be touched
				if mad_phase == "sit":
					if not try_appease("pet"):
						mad_refuse()
				else:
					mad_refuse()
				return
			if sentence_lock > 0.0:   # let him finish what he is saying
				return
			if wake_lock > 0.0:   # still waking up: don't interrupt bed animation
				return
			neglect = 0.0
			fall_reason = ""
			pressing = true
			press_time = 0.0
			press_mouse = DisplayServer.mouse_get_position()
			press_hang = hang_side if state == "hang" else ""
			press_state = state
		else:
			if pressing:
				pressing = false
				_finish_click()
			elif state == "drag":
				release()

	# immediate drag as soon as cursor moves >= 4px while left button is held (no 0.18s lag)
	if event is InputEventMouseMotion and pressing:
		var m := DisplayServer.mouse_get_position()
		if Vector2(m - press_mouse).length() >= 4.0:
			_start_drag()
			pos = Vector2(m - grab)
			get_window().position = Vector2i(pos)
			return

	# stroking: move the mouse back and forth over the robot without clicking
	if event is InputEventMouseMotion and event.button_mask == 0:
		if (state == "free" or asking) and (event.position / pet_size).distance_to(Vector2(200, 240)) < 110:
			stroke += event.relative.length()
			if stroke > 600.0:
				stroke = 0.0
				pet()

func test_key(code: int) -> void:
	match code:
		KEY_1: wake()
		KEY_2: eat()
		KEY_3: ask_for_pet()
		KEY_4: start_chase()
		KEY_5: start_dizzy()
		KEY_6: dance()
		KEY_7: wink()
		KEY_8: sneeze()
		KEY_9: curious()
		KEY_0: run_action("pet")
		KEY_Q: yawn()
		KEY_W: hiccup()
		KEY_E: shiver()
		KEY_R: nod()
		KEY_T: shake_no("neutral", "no!")
		KEY_Y: bow()
		KEY_U: stretch()
		KEY_I: shy()
		KEY_O: tickle()
		KEY_P: think_about()
		KEY_A: glitch()
		KEY_S: faint("x_x")
		KEY_D: bored()
		KEY_F: dollar_eyes()
		KEY_G: suspicious()
		KEY_H: start_walk()
		KEY_J: start_walk(true, 1 if randf() < 0.5 else -1)
		KEY_K: start_pounce()
		KEY_L: start_peek()
		KEY_Z: start_ball()
		KEY_X: start_bubbles()
		KEY_C: start_weather("rain")
		KEY_V: start_weather("snow")
		KEY_B: hungry()
		KEY_N: lonely()
		KEY_M: status()

func _start_drag() -> void:
	var was_watching := press_state == "watch"
	pressing = false
	set_state("drag")
	resume_watch = was_watching
	grab = press_mouse - get_window().position
	pos = Vector2(get_window().position)
	vel = Vector2.ZERO
	shake_energy = 0.0
	shake_last = Vector2.ZERO
	shaken = false
	face.set_mood("neutral")
	play("dangle")

func _finish_click() -> void:
	var area := screen_area()
	if press_state == "asleep":
		wake()
	elif press_state == "pack":
		return
	elif press_hang != "":
		hang(press_hang)
	elif pos.y >= area.end.y - get_window().size.y - 2:
		on_click()
	else:
		set_state("fall")

func release() -> void:
	var area := screen_area()
	var clicked := Vector2(DisplayServer.mouse_get_position() - press_mouse).length() < 6.0
	if clicked:
		_finish_click()
		return
	angry = vel.length() > THROW_SPEED
	var side := edge_at(area)
	if not angry and not shaken and side != "":
		hang(side)
	else:
		set_state("fall")

# ------------------------------------------------------------ every frame
func _process(delta: float) -> void:
	var mouse := DisplayServer.mouse_get_position()
	var mouse_speed := Vector2(mouse - last_mouse).length() / maxf(delta, 0.001)
	quiet = 0.0 if mouse != last_mouse else quiet + delta
	last_mouse = mouse
	state_time += delta
	fx_time += delta
	pet_rest -= delta
	wake_lock = maxf(wake_lock - delta, 0.0)
	sentence_lock -= delta
	pet_streak_time -= delta
	if pet_streak_time <= 0.0:
		pet_streak = 0
	if mad_mode == "" and state != "asleep":
		neglect += delta
	flee_cd -= delta
	faint_cd -= delta
	rare_event_cd = maxf(rare_event_cd - delta, 0.0)
	sulk = maxf(sulk - delta, 0.0)
	poke_decay -= delta
	if poke_decay <= 0.0:
		pokes = 0
	if quiet == 0.0:
		bored_done = false
	stroke = maxf(stroke - 250.0 * delta, 0.0)

	tick_stats(delta)
	tick_timers(delta)
	video_tick(delta)
	watch_mouse(mouse, mouse_speed)

	if asked_away and quiet == 0.0 and state in ["free", "busy"]:
		asked_away = false
		perform("wave", "happy", "welcome back!", 2.5)

	update_face(delta, mouse)

	if pressing:
		if DisplayServer.get_name() != "headless" and not get_window().has_focus() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			pressing = false
			_finish_click()
		else:
			press_time += delta
			if Vector2(mouse - press_mouse).length() >= 4.0 or press_time >= DRAG_HOLD_TIME:
				_start_drag()

	var area := screen_area()
	var low := Vector2(area.position)
	var high := Vector2(area.end - get_window().size)

	match state:
		"drag":
			if DisplayServer.get_name() != "headless" and not get_window().has_focus() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				release()
				return
			var target := Vector2(mouse - grab)
			var raw := (target - pos) / maxf(delta, 0.001)
			track_shake(raw, delta)
			vel = vel.lerp(raw, 0.35)
			pos = target
			get_window().position = Vector2i(pos)
		"fall":
			vel.y += 2500.0 * delta
			pos += vel * delta
			if pos.x < low.x or pos.x > high.x:
				vel.x *= -0.5
			if pos.y < low.y:
				vel.y = maxf(vel.y, 0.0)
			pos = pos.clamp(low, high)
			get_window().position = Vector2i(pos)
			if pos.y >= high.y:
				if shaken:
					if resume_watch:
						watch_cd = WATCH_COOLDOWN
					start_dizzy()  # dizzy first, the angry animation comes at the end
				elif angry:
					if resume_watch:
						watch_cd = WATCH_COOLDOWN
					perform("land_hard", "angry", "hey!", 3.0)
				elif fall_reason != "":   # he was too hungry / tired to keep hanging
					var weak := fall_reason == "hungry"
					fall_reason = ""
					var weak_mood := "sad" if weak else "sleepy"
					perform("land_hard", weak_mood, "oof!", 4.2)
					cues = [[0.9, weak_mood, "i'm too hungry to hang here..." if weak else "i'm too tired to hang here..."], [2.4, weak_mood, ""]]
				elif resume_watch and (watch_manual or (watch_enabled and video_ok and (video_on or video_silent_t <= WATCH_END_AFTER))):
					resume_watch = false
					if video_on and not watch_manual:
						video_centre = video_rect.get_center()
					var new_side := 1 if video_centre.x >= (pos.x + get_window().size.x / 2.0) else -1
					_resume_watch(new_side)
				else:
					perform("land_soft", "happy", "", 2.0)
				angry = false
				shaken = false
		"hop":
			hop_time += delta / 0.45
			pos.x += hop_dir * 180.0 * delta
			if pos.x <= low.x or pos.x >= high.x:
				hop_dir = -hop_dir
			pos.x = clampf(pos.x, low.x, high.x)
			pos.y = high.y - sin(minf(hop_time, 1.0) * PI) * 70.0 * pet_size
			get_window().position = Vector2i(pos)
			if hop_time >= 1.0:
				hops -= 1
				hop_time = 0.0
				play("land_soft")
				if hops <= 0:
					perform("land_soft", "neutral")
		"chase":
			chase(delta, high.y)
		"hang":
			hang_tick()
		"mad":
			mad_tick(delta, low, high)
		"walk":
			walk_step(delta, low, high)
		"pounce":
			pounce(delta, low, high)
		"peek":
			peek(low, high)
		"ball":
			ball(high.y)
		"bubbles":
			bubbles(delta)
		"weather":
			weather()
		"watch":
			watch_tick(delta)
		"pack":
			pack_tick(delta)
		"busy":
			if state_time >= busy_time:
				go_free()
		"dizzy":
			if state_time >= DIZZY_TIME:
				perform("land_hard", "angry", "hey!", 3.0)
		"asleep":
			if forced_sleep:
				if auto_wake_at_90 and energy >= 90.0:  # slept long enough
					wake()
			elif quiet == 0.0:  # you came back
				wake()
		"free":
			think_about_it(delta)

	place_bubble()
	update_food_spot()
	if cookie_node:
		cookie_node.visible = state != "watch" and not (props.kind in ["food", "file_snack"])

	body_fx(delta)

# the food rides on the same bone as the cookie, so it is held in both hands and goes up to his mouth
func update_food_spot() -> void:
	if props == null or not (props.kind in ["food", "file_snack"]) or snack_bone < 0:
		return
	var bone := skeleton.get_bone_global_pose(snack_bone)
	var world := skeleton.global_transform * bone.origin
	props.food_spot = cam.unproject_position(world) / pet_size
	var at: float = props.t
	if anim.current_animation in [clip("eat"), "drink"]:
		at = anim.current_animation_position
	props.food_time = at
	var bs := bone.basis.get_scale().x   # 0 -> 1 as it appears, smaller with every bite, 0 when finished
	if props.food_item in ["cola", "milkshake"]:
		# a cup stays whole while he drinks (the level drops instead), and goes after the last sip
		if at < 0.45:
			props.food_scale = bs
		elif at < 2.7:
			props.food_scale = 1.0
		else:
			props.food_scale = clampf(bs / 0.42, 0.0, 1.0)
	else:
		props.food_scale = bs   # fruit gets bitten smaller

# his feelings drop slowly, and sleeping gives energy back
func tick_stats(delta: float) -> void:
	hunger = maxf(hunger - delta * 100.0 / 10800.0, 0.0)   # empty after 3 hours
	happy = maxf(happy - delta * 100.0 / 7200.0, 0.0)      # after 2 hours
	# he cannot stay joyful while hungry or tired: joy slowly sinks to a ceiling set by those two
	var joy_ceiling := minf(30.0 + hunger * 0.7, 40.0 + energy * 0.6)
	if happy > joy_ceiling:
		happy = maxf(happy - delta * 1.0, joy_ceiling)
	if state == "asleep":
		energy = minf(energy + delta * 100.0 / 600.0, 100.0)  # full after 10 minutes of sleep
	else:
		energy = maxf(energy - delta * 100.0 / 14400.0, 0.0)  # after 4 hours awake
	save_timer -= delta
	if save_timer <= 0.0:
		save_timer = 60.0
		save_settings()

func tick_timers(delta: float) -> void:
	clock_check -= delta
	if clock_check <= 0.0:
		clock_check = 5.0
		var h: int = Time.get_datetime_dict_from_system()["hour"]
		if h != last_hour:
			last_hour = h
			if h in [8, 13, 20, 23, 0, 1, 2, 3]:
				pending_hour = h
	if remind_min > 0:
		remind_in -= delta
		if remind_in <= 0.0:
			if state == "free":
				remind_in = remind_min * 60.0
				remind()
			else:
				remind_in = 15.0  # busy right now, try again soon
	if pomo_phase != "off":
		pomo_left -= delta
		if pomo_left <= 0.0:
			if state in ["free", "busy"]:
				pomo_next()
			else:
				pomo_left = 5.0

# suspicious when the cursor sits on him, runs away when you rush at him
func watch_mouse(mouse: Vector2i, mouse_speed: float) -> void:
	var centre := Vector2(get_window().position) + Vector2(200, 240) * pet_size
	var dist := Vector2(mouse).distance_to(centre)
	last_dist = dist
	if dist > 130.0 * pet_size:
		hover_done = false
	elif state == "free" and energy >= DROWSY_AT and quiet > 3.0 and not hover_done and not quiet_mode:
		hover_done = true
		suspicious()
		return

# counts quick direction changes of the held pet; enough of them = shaken
func track_shake(raw: Vector2, delta: float) -> void:
	shake_energy = maxf(shake_energy - delta, 0.0)
	if raw.length() > 500.0:
		if shake_last != Vector2.ZERO and raw.dot(shake_last) < 0.0:
			shake_energy += 1.0
		shake_last = raw
	if shaken:
		return
	if shake_energy >= SHAKE_NEEDED:
		shaken = true
		face.set_mood("scared")
		say("whoa-whoa-whoa!")
	elif shake_energy > 2.0 and face.mood != "scared":
		face.set_mood("scared")
	elif shake_energy < 1.0 and face.mood == "scared":
		face.set_mood("neutral")

# tilt, sway and squash of the whole robot, smoothed so it never snaps
func body_fx(delta: float) -> void:
	var t := maxf(fx_time - fx_delay, 0.0)
	var rot := 0.0     # lean left / right
	var off := 0.0     # slide left / right
	var lift := 0.0    # hop up
	var pitch := 0.0   # lean towards you
	var yaw := 0.0     # turn left / right
	var sx := 1.0
	var sy := 1.0
	match fx_mode:
		"dizzy":
			var fade := clampf(1.0 - (t - 1.6), 0.0, 1.0)  # sways hard, then calms down
			rot = sin(t * 6.0) * 0.1 * fade
			off = sin(t * 6.0 + 1.6) * 0.06 * fade
			sy = 1.0 + sin(t * 12.0) * 0.012 * fade
			if t > 2.2 and t < 3.4:  # shakes the head to snap out of it
				rot = sin((t - 2.2) * 24.0) * 0.045 * (1.0 - (t - 2.2) / 1.2)
		"dance":
			var bounce := cos(t * 14.0)
			rot = sin(t * 7.0) * 0.14
			sy = 1.0 + bounce * 0.05
			sx = 1.0 - bounce * 0.03
		"wink":
			sy = 1.0 - sin(clampf(t / 0.6, 0.0, 1.0) * PI) * 0.06
		"love":
			rot = sin(t * 9.0) * 0.05
			sx = 1.0 + sin(t * 12.0) * 0.02
		"sneeze":
			if t < 1.9:  # rears back...
				var k := t / 1.9
				rot = -0.08 * k
				sy = 1.0 + 0.05 * k
			else:  # ...and ACHOO
				var k := clampf((t - 1.9) / 0.7, 0.0, 1.0)
				rot = lerpf(0.1, 0.0, k)
				sy = lerpf(0.86, 1.0, k)
				sx = lerpf(1.06, 1.0, k)
		"curious":
			if t > 0.4 and t < 1.7:
				rot = 0.14
			elif t >= 1.7 and t < 3.2:
				rot = -0.14
		"slump":
			sy = 0.95
		"stretch":  # reaches up tall and thin
			var up := sin(clampf(t / 1.4, 0.0, 1.0) * PI)
			sy = 1.0 + 0.09 * up
			sx = 1.0 - 0.04 * up
			rot = -0.04 * up
		"yawn":
			var up := clampf(t / 1.4, 0.0, 1.0) * (1.0 - clampf((t - 2.2) / 0.6, 0.0, 1.0))
			sy = 1.0 + 0.07 * up
			sx = 1.0 - 0.03 * up
			rot = -0.07 * up
		"hiccup":  # a little jump on every hic
			var k := fmod(t, 1.0)
			if k < 0.25:
				var j := sin(k / 0.25 * PI)
				lift = 0.12 * j
				sy = 1.0 + 0.05 * j
		"shiver":
			rot = sin(t * 55.0) * 0.05
			off = sin(t * 47.0) * 0.02
			sy = 0.97
		"nod":
			var fade := 1.0 - clampf((t - 1.2) / 0.4, 0.0, 1.0)
			pitch = sin(t * 9.0) * 0.22 * fade
			sy = 1.0 - absf(sin(t * 9.0)) * 0.03 * fade
		"watch", "watcheat":   # turns his face to the video (left / right / up / down); only looks back at you when paused
			# rear 3/4 view: his back (right or left side) is towards you and his whole head-screen faces the video
			var aim := watch_aim()
			var settle_in := clampf(state_time / 0.9, 0.0, 1.0)
			var talking := watch_pause_asked and bubble != null and bubble.visible
			yaw = (float(watch_side) * 0.32 if talking else aim.x) * settle_in
			pitch = (-0.05 if talking else aim.y) * settle_in
			sy = 1.0 - 0.02 * settle_in
			if fx_mode == "watcheat":
				# reaches down to the bucket (leans towards it), then chews: head bobs and body bounces
				var reach := sin(clampf(t / 0.7, 0.0, 1.0) * PI)
				var chew := clampf((t - 0.6) / 0.3, 0.0, 1.0)
				rot = (-float(watch_side) * 0.09 if talking else watch_side * 0.07 * reach) + sin(t * 9.0) * 0.02 * chew
				pitch += 0.12 * reach + sin(t * 18.0) * 0.03 * chew
				lift = absf(sin(t * 9.0)) * 0.03 * chew
				sy += sin(t * 18.0) * 0.022 * chew
			else:
				if talking:
					rot = -float(watch_side) * 0.11
				else:
					rot = -watch_side * 0.07 if watch_pause_asked else sin(state_time * 1.4) * 0.008
		"shakeno":
			var fade := 1.0 - clampf((t - 1.3) / 0.5, 0.0, 1.0)
			yaw = sin(t * 11.0) * 0.6 * fade
		"bow":
			var down := clampf(t / 0.5, 0.0, 1.0) * (1.0 - clampf((t - 1.3) / 0.5, 0.0, 1.0))
			pitch = 0.55 * down
			sy = 1.0 - 0.06 * down
		"shy":  # turns away and curls up a little
			var k := clampf(t / 0.5, 0.0, 1.0) * (1.0 - clampf((t - 2.6) / 0.5, 0.0, 1.0))
			yaw = 0.7 * k
			rot = 0.09 * k
			sy = 1.0 - 0.04 * k
		"laugh":
			rot = sin(t * 20.0) * 0.04
			lift = absf(sin(t * 10.0)) * 0.05
			sy = 1.0 + cos(t * 20.0) * 0.02
		"faint":  # topples over, lies there, gets back up
			var down := clampf(t / 0.5, 0.0, 1.0)
			var up := clampf((t - 2.6) / 0.7, 0.0, 1.0)
			rot = -0.95 * down * down * (1.0 - up)
		"walk":
			var fast := walk_speed > 200.0
			var rate := 14.0 if fast else 9.0
			rot = sin(t * rate) * (0.07 if fast else 0.05) - walk_dir * (0.1 if fast else 0.03)
			lift = absf(sin(t * rate)) * (0.1 if fast else 0.05)
			sy = 1.0 + cos(t * rate * 2.0) * 0.015
		"lean":
			rot = -0.07 * clampf(t / 0.4, 0.0, 1.0)
		"rumble":  # tummy rumbles
			sy = 1.0 + sin(t * 28.0) * 0.012
			off = sin(t * 3.0) * 0.01
		"glitch":
			rot = sin(t * 30.0) * 0.05
			sx = 1.0 + sin(t * 41.0) * 0.03
		"think":
			rot = -0.08 * clampf(t / 0.6, 0.0, 1.0)
			pitch = sin(t * 2.0) * 0.05
		"pop":
			sy = 1.0 - sin(clampf(t / 0.3, 0.0, 1.0) * PI) * 0.08
		"munch":   # chewing
			sy = 1.0 + sin(t * 14.0) * 0.025
			rot = sin(t * 7.0) * 0.02
			lift = absf(sin(t * 7.0)) * 0.015
		"sip":   # leans in and slurps
			pitch = 0.18 * clampf(t / 0.4, 0.0, 1.0) + sin(t * 6.0) * 0.03
			sy = 1.0 - sin(t * 6.0) * 0.01
		"madside":   # arms folded, turned away to one side
			yaw = mad_side * 1.0
			rot = mad_side * 0.03
			sy = 0.97
		"madback":   # back turned to you, sulking in the corner
			yaw = PI
			sy = 0.96
		"jump":   # one happy hop on the spot
			var k := clampf(t / 0.7, 0.0, 1.0)
			lift = sin(k * PI) * 0.2
			sy = 1.0 + sin(k * PI) * 0.07
			sx = 1.0 - sin(k * PI) * 0.03
		"clap":   # quick little bounces in time with the claps
			lift = absf(sin(t * 11.0)) * 0.04
			sx = 1.0 - sin(t * 22.0) * 0.02
			sy = 1.0 + sin(t * 22.0) * 0.02
	if fx_mode == "" and state in ["free", "busy"] and bubble != null and bubble.visible:
		pitch = -0.06
		rot = 0.07
	if state == "drag":  # trembles while you shake it
		var s := 1.0 if shaken else clampf(shake_energy / SHAKE_NEEDED, 0.0, 1.0)
		rot = sin(state_time * 48.0) * 0.05 * s
	var blend := 1.0 - exp(-16.0 * delta)
	fx_rot = lerpf(fx_rot, rot, blend)
	fx_x = lerpf(fx_x, off, blend)
	fx_y = lerpf(fx_y, lift, blend)
	fx_pitch = lerpf(fx_pitch, pitch, blend)
	fx_yaw = lerp_angle(fx_yaw, yaw, blend)   # takes the short way round, so a side swap goes behind him, not through his front
	fx_sx = lerpf(fx_sx, sx, blend)
	fx_sy = lerpf(fx_sy, sy, blend)
	pivot.position = PIVOT + Vector3(fx_x, fx_y, 0.0)
	pivot.rotation = Vector3(fx_pitch, fx_yaw, fx_rot)
	pivot.scale = Vector3(fx_sx, fx_sy, fx_sx)

func update_face(delta: float, mouse: Vector2i) -> void:
	var centre := get_window().position + get_window().size / 2
	if state == "asleep":
		face.look = Vector2.ZERO
	elif state == "chase":
		face.look = ((bpos - Vector2(200, 230)) / 130.0).limit_length(1.0)
	elif state == "ball":
		face.look = face.look.lerp(((props.ball_pos - Vector2(200, 230)) / 130.0).limit_length(1.0), 0.3)
	elif state == "bubbles":
		var spot: Vector2 = props.nearest_alive(Vector2(200, 230))
		face.look = face.look.lerp(((spot - Vector2(200, 230)) / 130.0).limit_length(1.0), 0.2)
	elif state == "walk":
		face.look = face.look.lerp(Vector2(walk_dir * 0.8, 0.1), 0.2)
	elif state == "peek":
		var into := Vector2.ZERO   # looks towards the middle of the screen
		if peek_step < 3:
			into = {"left": Vector2(0.9, 0.0), "right": Vector2(-0.9, 0.0), "top": Vector2(0.0, 0.9), "bottom": Vector2(0.0, -0.7)}[peek_edge]
		face.look = face.look.lerp(into, 0.2)
	elif state == "watch":   # eyes only look at you when paused, otherwise keep watching the video
		var target_look := Vector2.ZERO if (watch_pause_asked and bubble != null and bubble.visible) else watch_look()
		face.look = face.look.lerp(target_look, 0.12)
	elif state == "pack" and pack_phase in ["pull", "type"]:
		face.look = face.look.lerp(Vector2(0.0, 0.55), 0.15)
	elif state == "dizzy":  # eyes roll around
		var ring := 0.55 if state_time < 2.4 else 0.0
		face.look = face.look.lerp(Vector2(cos(state_time * 5.0), sin(state_time * 5.0)) * ring, 0.3)
	elif fx_mode == "eyeroll":  # rolls his eyes all the way round
		var a := -PI / 2.0 + fx_time * 4.0
		var ring := 0.85 if fx_time < 2.5 else 0.0
		face.look = face.look.lerp(Vector2(cos(a), sin(a)) * ring, 0.3)
	elif fx_mode == "curious":  # looks to one side, then the other
		face.look = face.look.lerp(Vector2(0.9 if fx_time < 1.7 else -0.9, -0.35), 0.15)
	elif glance_time > 0.0:
		glance_time -= delta
		face.look = face.look.lerp(glance, 0.15)
	else:
		face.look = (Vector2(mouse - centre) / 400.0).limit_length(1.0)

	# trembling eyes while held and shaken, while dizzy, and when cold
	var tremble := 0.0
	if state == "drag":
		tremble = 1.0 if shaken else clampf(shake_energy / SHAKE_NEEDED, 0.0, 1.0)
	elif state == "dizzy":
		tremble = 0.6 * clampf(1.0 - state_time / 3.0, 0.0, 1.0)
	elif fx_mode == "shiver":
		tremble = 0.45
	face.shake = lerpf(face.shake, tremble, 0.25)

	if not cues.is_empty():
		cue_time += delta
		if cue_time >= cues[0][0]:
			face.set_mood(cues[0][1])
			say(cues[0][2], cue_force)
			if cues[0].size() > 3:
				fx(cues[0][3])
			cues.pop_front()
			cue_time = 0.0

	if state == "free" and face.mood in ["neutral", "tired", "exhausted", "sad"]:
		var want := idle_mood()   # his eyes follow his energy and mood
		if want != face.mood:
			face.set_mood(want)

	blink -= delta
	if blink <= 0.0:
		blink = randf_range(2.0, 5.0)
		if face.mood in ["neutral", "tired", "exhausted"]:
			var base: float = face.MOODS[face.mood]["open"]
			var t := create_tween()
			t.tween_property(face, "open", 0.08, 0.07)
			t.tween_property(face, "open", base, 0.1)

# random things it does when left alone
func think_about_it(delta: float) -> void:
	if neglect >= NEGLECT_ANGRY and mad_mode == "":
		start_mad()
		return
	if quiet > NAP_AFTER and pomo_phase != "work":
		yawn(true)  # yawns first, then goes to sleep
		return
	if not quiet_mode:
		if pending_hour >= 0:
			var h := pending_hour
			pending_hour = -1
			hour_event(h)
			return
		if quiet > BORED_AFTER and not bored_done and energy >= DROWSY_AT:
			bored_done = true
			bored()
			return
		if quiet > ASK_AWAY and not asked_away:
			asked_away = true
			if energy < DROWSY_AT:
				yawn(false)
			else:
				perform("wave", "plead", "are you there?", 4.0)
			return
	else:
		pending_hour = -1
	think -= delta
	if think > 0.0:
		return
	think = randf_range(7.0, 13.0)
	if quiet_mode or (pomo_phase == "work" and randf() < 0.8):
		if randf() < 0.4:
			run_action("glance")  # only looks around
		return
	# when he feels bad he says so
	if hunger < 5.0 and faint_cd <= 0.0:
		faint("so hungry...")
		return
	if energy < SLEEP_AT:   # too tired: goes to sleep on his own
		tired_nap = true
		yawn(true)
		return
	if energy < DROWSY_AT:  # under 10%: only yawns and sleepy resting, never dances/chases/plays
		var r := randf()
		if r < 0.45:
			yawn(false)
		elif r < 0.8:
			perform("idle", "sleepy", "i'm sleepy...", 3.5)
			cues = [[1.7, "exhausted", "i need a nap..."], [1.6, "exhausted", ""]]
			fx("slump")
		else:
			perform("idle", "sleepy", "", 2.8)
			fx("slump")
		return
	if energy < SLEEPY_SAY and randf() < 0.4:   # only says it, does not sleep yet
		perform("idle", "tired", "i'm sleepy...", 3.0)
		cues = [[1.5, "tired", "i need a nap..."], [1.5, "tired", ""]]
		return
	if hunger < 25.0 and randf() < 0.4:
		hungry()
		return
	if happy < 25.0 and randf() < 0.4:
		lonely()
		return
	run_action(pick_action())

func pick_action() -> String:
	var pool: Array = []
	var total := 0
	for a in IDLE_ACTIONS:
		if rare_event_cd > 0.0 and a[0] in RARE_EVENTS:
			continue
		pool.append(a)
		total += a[1]
	var roll := randi() % total
	for a in pool:
		roll -= a[1]
		if roll < 0:
			return a[0]
	return "glance"

# ------------------------------------------------------------ watching videos together
func start_video_watcher() -> void:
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
	video_pid = OS.create_process("powershell.exe", args, false)
	video_ok = video_pid > 0

func stop_video_watcher() -> void:
	if video_pid > 0:
		OS.kill(video_pid)
		video_pid = -1
	video_ok = false

# reads what the helper saw: a video window with sound playing?
# A bad or half-written read never cancels a good one: "video + sound" stays valid for VIDEO_HOLD seconds,
# so quiet scenes and the helper writing its file at the same moment no longer reset the timer.
var video_status := ""
var video_peak := 0.0
var video_win := false

# a short sentence for the speech bubble: what he hears and sees right now
func video_report() -> String:
	if OS.get_name() != "Windows":
		return "video watching is Windows only"
	if not watch_enabled:
		return "i'm not allowed to watch videos (menu)"
	if not video_ok:
		return "my video helper didn't start"
	var sound := "no sound" if video_peak < VIDEO_PEAK_MIN else "sound ok"
	if video_peak < 0.0:
		sound = "audio error"
	var win := "window ok" if video_win else "no window"
	var verdict := "video!" if video_on else "no video"
	var extra := "" if state == "free" else " [" + state + "]"
	return "%s, %s, %s%s" % [sound, win, verdict, extra]
var video_restart_cd := 0.0
func video_read() -> void:
	if not FileAccess.file_exists("user://video_watch.txt"):
		video_status = "no output from the helper yet (see video_watch.txt.err in the user data folder if this stays)"
		return
	var parts := FileAccess.get_file_as_string("user://video_watch.txt").strip_edges().split("|")
	if parts.size() < 3:
		return   # half-written: keep the last reading
	if absf(Time.get_unix_time_from_system() - float(parts[0])) > 6.0:   # helper stopped
		video_status = "helper stopped"
		if video_restart_cd <= 0.0:
			video_restart_cd = 30.0
			stop_video_watcher()
			start_video_watcher()
		return
	var peak := float(parts[1])
	video_peak = peak
	var devs := ""
	if FileAccess.file_exists("user://video_watch.txt.dev"):
		devs = FileAccess.get_file_as_string("user://video_watch.txt.dev").strip_edges()
	var box := parts[2].split(",", true, 4)
	video_win = box.size() >= 4
	video_status = "sound %.4f%s, window: %s" % [peak, " (AUDIO METER FAILED, see video_watch.txt.peakerr)" if peak < 0.0 else "", parts[2] if box.size() >= 4 else "none"]
	video_status += " | outputs: " + devs
	if peak < VIDEO_PEAK_MIN or box.size() < 4:   # no sound, or no video window
		video_sound_now = false
		return
	video_sound_now = true
	video_rect = Rect2(float(box[0]), float(box[1]), float(box[2]) - float(box[0]), float(box[3]) - float(box[1]))
	video_hold = VIDEO_HOLD

func on_floor() -> bool:
	return pos.y >= screen_area().end.y - get_window().size.y - 8

func video_tick(delta: float) -> void:
	watch_cd -= delta
	video_restart_cd -= delta
	if not video_ok or not watch_enabled:
		video_on = false
		video_sound_now = false
		video_raw_silent_t = 0.0
		return
	if state == "drag":
		return
	video_poll_t -= delta
	if video_poll_t <= 0.0:
		video_poll_t = 1.0
		video_read()
		var dbg := FileAccess.open("user://video_debug.txt", FileAccess.WRITE)
		if dbg:
			dbg.store_string("watching: %s | video seen: %s | state: %s | %s\n" % [watch_enabled, video_hold > 0.0, state, video_status])
			dbg.close()
	video_raw_silent_t = 0.0 if video_sound_now else video_raw_silent_t + delta
	video_hold = maxf(video_hold - delta, 0.0)
	video_on = video_hold > 0.0
	if video_on:
		video_playing_t += delta
		video_silent_t = 0.0
	else:
		video_silent_t += delta
		video_playing_t = 0.0
	if state == "watch":
		if video_on and not watch_manual:
			watch_follow(video_rect.get_center())
	elif state in ["free", "hang"] and mad_mode == "" and watch_cd <= 0.0 and video_on and video_playing_t >= WATCH_START_AFTER and (on_floor() or state == "hang"):
		var pet_centre := Vector2(get_window().position + get_window().size / 2)
		video_centre = video_rect.get_center()
		if state == "hang":
			settle()   # drops down from the screen edge onto the taskbar first
		start_watch(1 if video_centre.x >= pet_centre.x else -1, false)

# builds single-hand eating variants (standing + seated) and seated watch idle for watching videos with popcorn
func make_watch_eat_anims() -> void:
	var lib := anim.get_animation_library("")
	var src: Animation = anim.get_animation(clip("eat"))
	var base_idle: Animation = anim.get_animation(clip("idle"))
	var sit_root := Vector3(0.0, -0.2, 0.0)
	var sit_fl := Vector3(0.48, 0.34, 0.54)
	var sit_fr := Vector3(-0.48, 0.34, 0.54)
	var sit_rl := Quaternion.from_euler(Vector3(-0.30, -0.20, 0.0))
	var sit_rr := Quaternion.from_euler(Vector3(-0.30, 0.20, 0.0))
	var sit_hl := Vector3(0.76, 0.45, 0.28)
	var sit_hr := Vector3(-0.76, 0.45, 0.28)

	var wsit: Animation = base_idle.duplicate(true)
	wsit.loop_mode = Animation.LOOP_LINEAR
	var wn := base_idle.length
	wsit.length = wn
	_set_bone_keys(wsit, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [wn, sit_root]])
	_set_bone_keys(wsit, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.05)], [wn * 0.5, _lean(0.07)], [wn, _lean(0.05)],
	])
	_set_bone_keys(wsit, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, sit_hl], [wn * 0.5, sit_hl + Vector3(0.0, 0.025, 0.0)], [wn, sit_hl],
	])
	_set_bone_keys(wsit, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, sit_hr], [wn * 0.5, sit_hr + Vector3(0.0, 0.025, 0.0)], [wn, sit_hr],
	])
	_set_bone_keys(wsit, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [wn, sit_fl]])
	_set_bone_keys(wsit, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [wn, sit_fr]])
	_set_bone_keys(wsit, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [wn, sit_rl]])
	_set_bone_keys(wsit, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [wn, sit_rr]])
	lib.add_animation("watch_sit", wsit)

	# drinking animation: lifts the cup gently to straw height and takes two slow sips instead of biting
	var drink: Animation = src.duplicate(true)
	var dl := drink.length
	_set_bone_keys(drink, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(0.91, 0.57, 0.08)], [0.45, Vector3(0.28, 0.44, 0.90)], [1.15, Vector3(0.28, 0.50, 0.90)],
		[1.75, Vector3(0.28, 0.44, 0.90)], [2.35, Vector3(0.28, 0.50, 0.90)], [2.85, Vector3(0.28, 0.44, 0.90)], [dl, Vector3(0.91, 0.57, 0.08)],
	])
	_set_bone_keys(drink, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3(-0.91, 0.57, 0.08)], [0.45, Vector3(-0.28, 0.44, 0.90)], [1.15, Vector3(-0.28, 0.50, 0.90)],
		[1.75, Vector3(-0.28, 0.44, 0.90)], [2.35, Vector3(-0.28, 0.50, 0.90)], [2.85, Vector3(-0.28, 0.44, 0.90)], [dl, Vector3(-0.91, 0.57, 0.08)],
	])
	_set_bone_keys(drink, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.0)], [0.45, _lean(0.06)], [1.15, _lean(0.14)],
		[1.75, _lean(0.06)], [2.35, _lean(0.14)], [2.85, _lean(0.06)], [dl, _lean(0.0)],
	])
	lib.add_animation("drink", drink)

	for pair in [["eat_one_R", "hand_R", "hand_L", 0.91, -0.06, sit_hr, sit_hl], ["eat_one_L", "hand_L", "hand_R", -0.91, 0.06, sit_hl, sit_hr]]:
		var anim_name: String = pair[0]
		var active_hand: String = pair[1]
		var rest_hand: String = pair[2]
		var rest_x: float = pair[3]
		var mouth_x: float = pair[4]
		var sit_active_rest: Vector3 = pair[5]
		var sit_other_rest: Vector3 = pair[6]
		var a: Animation = src.duplicate(true)
		var a_sit: Animation = src.duplicate(true)
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			var p := str(a.track_get_path(t))
			if rest_hand in p:
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, Vector3(rest_x, 0.58, 0.08))
					a_sit.track_set_key_value(t, k, sit_other_rest)
			elif active_hand in p:
				for k in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, k)
					var blend := clampf((absf(v.x) - 0.26) / 0.65, 0.0, 1.0)
					v.x = lerpf(mouth_x, v.x, blend)
					a.track_set_key_value(t, k, v)
					var v_sit := v + (sit_active_rest - Vector3(-rest_x, 0.57, 0.08)) * blend
					a_sit.track_set_key_value(t, k, v_sit)
		lib.add_animation(anim_name, a)
		var sl := a_sit.length
		_set_bone_keys(a_sit, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [sl, sit_root]])
		_set_bone_keys(a_sit, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [sl, sit_fl]])
		_set_bone_keys(a_sit, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [sl, sit_fr]])
		_set_bone_keys(a_sit, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [sl, sit_rl]])
		_set_bone_keys(a_sit, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [sl, sit_rr]])
		lib.add_animation(anim_name + "_sit", a_sit)

func watch_idle_clip() -> String:
	return "watch_sit" if watch_sit else "idle"

# watches the video with popcorn on the taskbar: randomly stands or sits, switching every 10-15 min
func start_watch(side: int, manual := false) -> void:
	set_state("watch")
	watch_side = side
	watch_manual = manual
	watch_phase = "watch"
	watch_t = 0.0
	watch_wait = 2.6   # first handful of popcorn after a moment
	watch_pause_asked = false
	watch_sit = randf() < 0.5
	watch_switch_t = randf_range(WATCH_SWITCH_MIN, WATCH_SWITCH_MAX)
	neglect = 0.0
	if manual:   # demo from the menu: pretend the video is up and to one side
		video_centre = Vector2(get_window().position + get_window().size / 2) + Vector2(side * 600.0, -300.0)
	play(watch_idle_clip())
	face.set_mood("star")
	say(WATCH_INTRO[randi() % WATCH_INTRO.size()])
	cues = [[2.2, "neutral", ""]]
	fx("watch")
	props.start_popcorn(side, watch_sit)

# continues watching with popcorn in a new spot after being gently moved (keeps standing/sitting stance)
func _resume_watch(side: int) -> void:
	watch_cd = 0.0
	set_state("watch")
	watch_side = side
	watch_phase = "watch"
	watch_t = 0.0
	watch_wait = 1.5
	watch_pause_asked = false
	neglect = 0.0
	play(watch_idle_clip())
	face.set_mood("neutral")
	fx("watch")
	props.start_popcorn(side, watch_sit)

# the video moved: keep looking at it, and swap sides if it went to the other side of him
func watch_follow(centre: Vector2) -> void:
	video_centre = centre
	var dx := centre.x - (get_window().position.x + get_window().size.x / 2.0)
	var new_side := 1 if dx > 0.0 else -1
	if absf(dx) > 150.0 and new_side != watch_side:
		watch_side = new_side
		props.pop_side = new_side

# how he is turned: x = yaw (rear 3/4 view, back towards you, facing the side the video is on), y = pitch (tips up for a video above him)
func watch_aim() -> Vector2:
	var v := video_centre - Vector2(get_window().position + get_window().size / 2)
	var far := clampf(absf(v.x) / 450.0, 0.0, 1.0)
	var back := lerpf(WATCH_BACK_MIN, WATCH_BACK_MAX, far)   # how far round from straight-behind
	var turn := float(watch_side) * (PI - back)
	var tip := clampf(v.y / 400.0, -1.0, 0.4) * WATCH_LOOK_UP * 0.5   # a video above him (negative y) tips him back a little
	return Vector2(turn, tip)

# where his eyes point: towards the video (the turned head does most of the work)
func watch_look() -> Vector2:
	var v := video_centre - Vector2(get_window().position + get_window().size / 2)
	return Vector2(clampf(v.x / 350.0, -1.0, 1.0) * 0.7, clampf(v.y / 350.0, -0.7, 0.3) * 0.8)

func watch_tick(delta: float) -> void:
	neglect = 0.0
	watch_t += delta
	watch_switch_t -= delta
	if watch_manual:
		if state_time > 40.0:
			end_watch()
			return
	elif not watch_enabled or not video_ok or video_silent_t > WATCH_END_AFTER:
		end_watch()
		return
	else:
		if not watch_pause_asked and video_raw_silent_t >= WATCH_PAUSE_DELAY:
			watch_pause_asked = true
			var line: String = WATCH_PAUSE[randi() % WATCH_PAUSE.size()]
			var pause_mood := "plead"
			if line == "paused?":
				pause_mood = "surprised"
			elif line == "the video looks good so far":
				pause_mood = "happy"
			face.set_mood(pause_mood)
			say(line)
			cues = [[5.0, "neutral", ""]]
		elif watch_pause_asked and video_sound_now:
			watch_pause_asked = false
			face.set_mood("star")
			say("yay, it's back!")
			cues = [[1.8, "neutral", ""]]
			watch_wait = 2.0
	if watch_phase == "watch":
		if watch_switch_t <= 0.0:
			watch_sit = not watch_sit
			props.pop_sit = watch_sit
			watch_switch_t = randf_range(WATCH_SWITCH_MIN, WATCH_SWITCH_MAX)
			anim.clear_queue()
			anim.play(clip(watch_idle_clip()), 0.35)
		if not watch_pause_asked and watch_t >= watch_wait:
			watch_bite()
	elif watch_t >= watch_eat_len:   # done chewing: watches for a few seconds, then another handful
		watch_phase = "watch"
		watch_t = 0.0
		watch_wait = randf_range(3.0, 5.0)
		anim.clear_queue()
		anim.play(clip(watch_idle_clip()), 0.25)
		fx("watch")

# takes a handful of popcorn and eats it with one hand
func watch_bite() -> void:
	watch_phase = "eat"
	watch_t = 0.0
	var eat_clip := ("eat_one_R" if watch_side == 1 else "eat_one_L") + ("_sit" if watch_sit else "")
	watch_eat_len = minf(anim.get_animation(eat_clip).length, 3.0)
	play(eat_clip)
	anim.queue(clip(watch_idle_clip()))
	fx("watcheat")
	props.bite()
	bump(0.4, 0.6, 0.0)
	if randi() % 3 == 0:
		say(WATCH_CHEW[randi() % WATCH_CHEW.size()])
		cues = [[1.8, "neutral", ""]]

func end_watch() -> void:
	quiet = 0.0
	perform("wave", "happy", WATCH_END[randi() % WATCH_END.size()], 2.5)

# ------------------------------------------------------------ file eating + laptop compression
func _set_bone_keys(a: Animation, bone: String, track_type: int, keys: Array) -> void:
	var target_path := "PetRig/Skeleton3D:" + bone
	var idx := -1
	for t in a.get_track_count():
		if str(a.track_get_path(t)) == target_path and a.track_get_type(t) == track_type:
			idx = t
			break
	if idx < 0:
		idx = a.add_track(track_type)
		a.track_set_path(idx, target_path)
	else:
		while a.track_get_key_count(idx) > 0:
			a.track_remove_key(idx, 0)
	for pair in keys:
		a.track_insert_key(idx, float(pair[0]), pair[1])

# quaternion for a body lean (pitch) and twist (yaw)
func _lean(pitch: float, yaw := 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(pitch, yaw, 0.0))

# keys for one hand that taps the keyboard: lifts, presses down, lifts again
func _tap_keys(home: Vector3, taps: Array, length: float, sway: float) -> Array:
	var keys: Array = [[0.0, home]]
	for t in taps:
		keys.append([t - 0.05, home + Vector3(0.0, 0.05, 0.0)])
		keys.append([t, home + Vector3(sway, -0.035, 0.0)])
		keys.append([t + 0.07, home + Vector3(0.0, 0.05, 0.0)])
	keys.append([length, home])
	return keys

# the laptop animations: reach behind his back and pull it out, sit down, tap tap tap, put it away
func make_laptop_anims() -> void:
	var lib := anim.get_animation_library("")
	var base_idle: Animation = anim.get_animation(clip("idle"))
	var rest_hl := Vector3(0.91, 0.57, 0.08)
	var rest_hr := Vector3(-0.91, 0.57, 0.08)
	var rest_fl := Vector3(0.32, 0.14, 0.08)
	var rest_fr := Vector3(-0.32, 0.14, 0.08)
	var sit_root := Vector3(0.0, -0.2, 0.0)             # he sits on the floor
	var sit_fl := Vector3(0.62, 0.34, 0.55)             # legs forward, feet either side of the laptop
	var sit_fr := Vector3(-0.62, 0.34, 0.55)
	var sit_rl := Quaternion.from_euler(Vector3(-0.30, -0.25, 0.0))   # toes up and a bit out
	var sit_rr := Quaternion.from_euler(Vector3(-0.30, 0.25, 0.0))
	var home_l := Vector3(0.24, 0.332, 0.917)           # hands resting just above the keys
	var home_r := Vector3(-0.24, 0.332, 0.917)
	var lean := 0.12

	# 1. snappy reach behind back, hops into his seat while whipping laptop forward, pops lid open
	var pull: Animation = base_idle.duplicate(true)
	pull.loop_mode = Animation.LOOP_NONE
	pull.length = 1.12
	_set_bone_keys(pull, "root", Animation.TYPE_POSITION_3D, [
		[0.0, Vector3.ZERO], [0.28, Vector3.ZERO], [0.50, Vector3(0.0, 0.26, 0.0)],
		[0.72, Vector3(0.0, -0.24, 0.0)], [0.88, sit_root], [1.12, sit_root],
	])
	_set_bone_keys(pull, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.0)], [0.16, _lean(0.05, -0.45)], [0.34, _lean(0.06, -0.45)],
		[0.56, _lean(-0.04, -0.15)], [0.76, _lean(0.14, 0.0)], [0.95, _lean(lean)], [1.12, _lean(lean)],
	])
	_set_bone_keys(pull, "body", Animation.TYPE_SCALE_3D, [
		[0.0, Vector3.ONE], [0.26, Vector3(1.04, 0.94, 1.04)], [0.48, Vector3(0.95, 1.08, 0.95)],
		[0.72, Vector3(1.06, 0.90, 1.06)], [0.90, Vector3.ONE], [1.12, Vector3.ONE],
	])
	_set_bone_keys(pull, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hr], [0.14, Vector3(-1.02, 0.56, -0.22)], [0.26, Vector3(-0.74, 0.58, -0.78)],
		[0.44, Vector3(-1.05, 0.54, -0.10)], [0.62, Vector3(-0.82, 0.40, 0.62)],
		[0.78, Vector3(-0.34, 0.16, 0.90)], [0.95, Vector3(-0.34, 0.28, 0.90)], [1.12, home_r],
	])
	_set_bone_keys(pull, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, rest_hl], [0.28, Vector3(0.88, 0.58, 0.12)], [0.58, Vector3(0.68, 0.38, 0.70)],
		[0.78, Vector3(0.34, 0.16, 0.90)], [0.95, Vector3(0.34, 0.28, 0.90)], [1.12, home_l],
	])
	_set_bone_keys(pull, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, rest_fl], [0.30, rest_fl], [0.68, sit_fl], [1.12, sit_fl]])
	_set_bone_keys(pull, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, rest_fr], [0.30, rest_fr], [0.68, sit_fr], [1.12, sit_fr]])
	_set_bone_keys(pull, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, Quaternion.IDENTITY], [0.30, Quaternion.IDENTITY], [0.68, sit_rl], [1.12, sit_rl]])
	_set_bone_keys(pull, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, Quaternion.IDENTITY], [0.30, Quaternion.IDENTITY], [0.68, sit_rr], [1.12, sit_rr]])
	lib.add_animation("laptop_pull", pull)

	# 2. sitting and typing: "tap tap tap" ... pause ... "tap tap tap tap tap", the two hands taking turns
	var typing: Animation = base_idle.duplicate(true)
	typing.loop_mode = Animation.LOOP_LINEAR
	var n := base_idle.length
	typing.length = n
	var taps_l := [0.10, 0.42, 1.11, 1.43]
	var taps_r := [0.26, 0.95, 1.27, 1.59]
	_set_bone_keys(typing, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [n, sit_root]])
	_set_bone_keys(typing, "body", Animation.TYPE_SCALE_3D, [[0.0, Vector3.ONE], [n, Vector3.ONE]])
	var bob: Array = [[0.0, _lean(lean)]]
	var all_taps := taps_l + taps_r
	all_taps.sort()
	for t in all_taps:   # he nods a little with every key
		bob.append([t - 0.04, _lean(lean)])
		bob.append([t + 0.02, _lean(lean + 0.03, 0.02 if taps_l.has(t) else -0.02)])
		bob.append([t + 0.10, _lean(lean)])
	bob.append([n, _lean(lean)])
	_set_bone_keys(typing, "body", Animation.TYPE_ROTATION_3D, bob)
	_set_bone_keys(typing, "hand_L", Animation.TYPE_POSITION_3D, _tap_keys(home_l, taps_l, n, 0.03))
	_set_bone_keys(typing, "hand_R", Animation.TYPE_POSITION_3D, _tap_keys(home_r, taps_r, n, -0.03))
	_set_bone_keys(typing, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [n, sit_fl]])
	_set_bone_keys(typing, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [n, sit_fr]])
	_set_bone_keys(typing, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [n * 0.5, Quaternion.from_euler(Vector3(-0.24, -0.25, 0.0))], [n, sit_rl]])
	_set_bone_keys(typing, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [n * 0.5, Quaternion.from_euler(Vector3(-0.36, 0.25, 0.0))], [n, sit_rr]])
	lib.add_animation("laptop_type", typing)

	# 3. snappy close, hop up to standing, tuck laptop cleanly behind back
	var putaway: Animation = base_idle.duplicate(true)
	putaway.loop_mode = Animation.LOOP_NONE
	putaway.length = 0.90
	_set_bone_keys(putaway, "root", Animation.TYPE_POSITION_3D, [
		[0.0, sit_root], [0.16, sit_root], [0.34, Vector3(0.0, 0.16, 0.0)], [0.50, Vector3.ZERO], [0.90, Vector3.ZERO],
	])
	_set_bone_keys(putaway, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(lean)], [0.32, _lean(0.05, 0.0)], [0.55, _lean(0.05, -0.38)], [0.72, _lean(0.06, -0.45)], [0.90, _lean(0.0)],
	])
	_set_bone_keys(putaway, "body", Animation.TYPE_SCALE_3D, [
		[0.0, Vector3.ONE], [0.16, Vector3(1.04, 0.94, 1.04)], [0.34, Vector3(0.96, 1.06, 0.96)], [0.52, Vector3.ONE], [0.90, Vector3.ONE],
	])
	_set_bone_keys(putaway, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, home_r], [0.18, Vector3(-0.34, 0.16, 0.90)], [0.40, Vector3(-0.88, 0.44, 0.56)],
		[0.56, Vector3(-1.05, 0.52, -0.12)], [0.72, Vector3(-0.74, 0.58, -0.78)], [0.82, Vector3(-1.00, 0.56, -0.22)], [0.90, rest_hr],
	])
	_set_bone_keys(putaway, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, home_l], [0.18, Vector3(0.34, 0.16, 0.90)], [0.45, Vector3(0.84, 0.50, 0.40)], [0.75, rest_hl], [0.90, rest_hl],
	])
	_set_bone_keys(putaway, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sit_fl], [0.45, rest_fl], [0.90, rest_fl]])
	_set_bone_keys(putaway, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sit_fr], [0.45, rest_fr], [0.90, rest_fr]])
	_set_bone_keys(putaway, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sit_rl], [0.45, Quaternion.IDENTITY], [0.90, Quaternion.IDENTITY]])
	_set_bone_keys(putaway, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sit_rr], [0.45, Quaternion.IDENTITY], [0.90, Quaternion.IDENTITY]])
	lib.add_animation("laptop_putaway", putaway)
	for smooth_anim in [pull, putaway]:   # soft, flowing movement between the keys
		for i in smooth_anim.get_track_count():
			smooth_anim.track_set_interpolation_type(i, Animation.INTERPOLATION_CUBIC)

	# 4. sulking seated pose in the corner (same seated height/legs as laptop without the laptop)
	var mad_sit: Animation = base_idle.duplicate(true)
	mad_sit.loop_mode = Animation.LOOP_LINEAR
	mad_sit.length = n
	var sulk_fl := Vector3(0.42, 0.34, 0.54)
	var sulk_fr := Vector3(-0.42, 0.34, 0.54)
	var sulk_rl := Quaternion.from_euler(Vector3(-0.30, -0.18, 0.0))
	var sulk_rr := Quaternion.from_euler(Vector3(-0.30, 0.18, 0.0))
	var sulk_hl := Vector3(0.48, 0.42, 0.50)
	var sulk_hr := Vector3(-0.48, 0.42, 0.50)
	_set_bone_keys(mad_sit, "root", Animation.TYPE_POSITION_3D, [[0.0, sit_root], [n, sit_root]])
	_set_bone_keys(mad_sit, "body", Animation.TYPE_ROTATION_3D, [
		[0.0, _lean(0.13)], [n * 0.5, _lean(0.17)], [n, _lean(0.13)],
	])
	_set_bone_keys(mad_sit, "body", Animation.TYPE_SCALE_3D, [
		[0.0, Vector3.ONE], [n * 0.5, Vector3(1.01, 0.99, 1.01)], [n, Vector3.ONE],
	])
	_set_bone_keys(mad_sit, "hand_L", Animation.TYPE_POSITION_3D, [
		[0.0, sulk_hl], [n * 0.5, sulk_hl + Vector3(0.0, -0.02, 0.01)], [n, sulk_hl],
	])
	_set_bone_keys(mad_sit, "hand_R", Animation.TYPE_POSITION_3D, [
		[0.0, sulk_hr], [n * 0.5, sulk_hr + Vector3(0.0, -0.02, 0.01)], [n, sulk_hr],
	])
	_set_bone_keys(mad_sit, "foot_L", Animation.TYPE_POSITION_3D, [[0.0, sulk_fl], [n, sulk_fl]])
	_set_bone_keys(mad_sit, "foot_R", Animation.TYPE_POSITION_3D, [[0.0, sulk_fr], [n, sulk_fr]])
	_set_bone_keys(mad_sit, "foot_L", Animation.TYPE_ROTATION_3D, [[0.0, sulk_rl], [n, sulk_rl]])
	_set_bone_keys(mad_sit, "foot_R", Animation.TYPE_ROTATION_3D, [[0.0, sulk_rr], [n, sulk_rr]])
	lib.add_animation("mad_sit", mad_sit)

func _on_pack_format_chosen(fmt: String) -> void:
	if state != "pack" or pack_phase != "choose":
		return
	packer.show_choices(false)
	pack_ext = fmt
	pack_phase = "pull"
	pack_t = 0.0
	pack_result = {}
	cues = []
	play("laptop_pull")
	face.set_mood("neutral")
	say("getting my laptop...")

func _on_pack_cancelled() -> void:
	if state != "pack":
		return
	packer.show_choices(false)
	perform("wave", "happy", "maybe later!", 1.8)

func pack_tick(delta: float) -> void:
	neglect = 0.0
	pack_t += delta
	match pack_phase:
		"eat":
			if anim.current_animation == clip("eat") and anim.current_animation_position >= 2.30:
				anim.speed_scale = 1.0
			if pack_t >= 1.35:
				anim.speed_scale = 1.0
				pack_phase = "choose"
				pack_t = 0.0
				props.stop()
				face.set_mood("thinking")
				say("zip, rar, or tar?")
				packer.show_choices(true)
		"choose":
			if pack_t >= 45.0:
				_on_pack_cancelled()
		"pull":
			packer.follow_hand = false
			if pack_t < 0.25:   # quick snatch behind his back
				packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
			elif pack_t < 0.72:   # swings forward while he jumps into his seat
				packer.from_pos = Vector3.ZERO
				packer.from_rot = Vector3.ZERO
				packer.follow_mix = 1.0
				packer.follow_arc = 0.0
				packer.follow_open = 0.0
				packer.follow_k = smoothstep(0.0, 1.0, (pack_t - 0.25) / 0.47)
				packer.follow_scale = lerpf(0.5, 1.0, clampf((pack_t - 0.25) / 0.14, 0.0, 1.0))
				packer.follow_hand = true
			elif pack_t < 0.86:   # drops cleanly onto the floor as he lands
				var k := smoothstep(0.0, 1.0, (pack_t - 0.72) / 0.14)
				var p: Vector3 = packer.last_pos.lerp(packer.floor_spot(), k)
				packer.set_laptop_pose(true, p, packer.last_rot.lerp(Vector3.ZERO, k), 1.0, 0.0)
			else:   # pops the lid open
				var open_k := smoothstep(0.0, 1.0, (pack_t - 0.86) / 0.24)
				packer.set_laptop_pose(true, packer.floor_spot(), Vector3.ZERO, 1.0, open_k)
			if pack_t >= 1.12:
				pack_phase = "type"
				pack_t = 0.0
				play("laptop_type")
				face.set_mood("thinking")
				say("tap tap tap... ." + pack_ext)
				packer.start_pack(pack_files, pack_ext)
		"type":
			packer.follow_hand = false
			packer.set_laptop_pose(true, packer.floor_spot(), Vector3.ZERO, 1.0, 1.0)
			packer.pulse_screen(pack_t)
			if not pack_result.get("done", false):
				var res: Dictionary = packer.poll_pack()
				if res.get("done", false):
					pack_result = res
			if pack_result.get("done", false) and pack_t >= 2.2:
				pack_phase = "putaway"
				pack_t = 0.0
				play("laptop_putaway")
				if pack_result.get("ok", false):
					face.set_mood("star")
					say("done! " + String(pack_result["out_path"]).get_file())
				else:
					face.set_mood("sad")
					say("oops: " + String(pack_result.get("error", "failed")))
		"putaway":
			var spot: Vector3 = packer.floor_spot()
			packer.follow_hand = false
			if pack_t < 0.18:   # snaps lid shut
				packer.set_laptop_pose(true, spot, Vector3.ZERO, 1.0, 1.0 - pack_t / 0.18)
			elif pack_t < 0.42:   # grabs it as he hops up
				packer.from_pos = spot
				packer.from_rot = Vector3.ZERO
				packer.follow_k = 1.0
				packer.follow_mix = smoothstep(0.0, 1.0, (pack_t - 0.18) / 0.24)
				packer.follow_arc = 0.0
				packer.follow_scale = 1.0
				packer.follow_open = 0.0
				packer.follow_hand = true
			elif pack_t < 0.74:   # zips it behind his back
				packer.from_pos = Vector3.ZERO
				packer.from_rot = Vector3.ZERO
				packer.follow_mix = 1.0
				packer.follow_arc = 0.0
				packer.follow_open = 0.0
				packer.follow_k = 1.0 - smoothstep(0.0, 1.0, (pack_t - 0.42) / 0.32)
				packer.follow_scale = lerpf(1.0, 0.45, clampf((pack_t - 0.58) / 0.16, 0.0, 1.0))
				packer.follow_hand = true
			else:
				packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
			if pack_t >= 0.90:
				packer.follow_hand = false
				packer.set_laptop_pose(false, Vector3.ZERO, Vector3.ZERO, 0.0, 0.0)
				if pack_result.get("ok", false):
					perform("wave", "happy", "exported " + String(pack_result["out_path"]).get_file() + "!", 2.8)
				else:
					go_free()

# ------------------------------------------------------------ things drawn on top of the pet
# ball, bubbles, rain and snow. Positions are in the unscaled 400x400 window.
class Props extends Node2D:
	const GROUND := 381.0   # the floor, where the robot's feet are
	var kind := ""
	var t := 0.0
	var ball_pos := Vector2.ZERO
	var ball_vel := Vector2.ZERO
	var ball_angle := 0.0
	var steering := false    # the ball rolls gently towards steer_to
	var steer_to := Vector2.ZERO
	var bubbles: Array = []
	var specks: Array = []   # rain drops or snow flakes: [x, y, speed, seed]
	var umbrella := 0.0
	var umbrella_target := 0.0
	var food_item := ""
	var food_colour := Color.WHITE
	var food_topping := ""
	const FOOD_EAT_START := 1.0   # seconds into the eat animation before the first bite / sip
	const FOOD_EAT_LEN := 1.8     # seconds it takes to eat
	# how big each food is drawn when he holds it, and which point of the drawing sits in his hands
	const FOOD_FIT := {"watermelon": 0.7, "apple": 0.85, "orange": 0.9, "cola": 0.75, "milkshake": 0.75}
	const FOOD_CENTRE := {"watermelon": Vector2(0, 0), "apple": Vector2(0, 0), "orange": Vector2(0, 0), "cola": Vector2(0, 8), "milkshake": Vector2(0, 12)}
	var food_spot := Vector2(200.0, 280.0)   # set every frame from the snack bone
	var food_scale := 0.0
	var food_time := 0.0

	func start(new_kind: String) -> void:
		stop()
		kind = new_kind
		t = 0.0
		visible = true
		if kind == "rain" or kind == "snow":
			var count := 70 if kind == "rain" else 45
			for i in count:
				var speed := randf_range(520.0, 700.0) if kind == "rain" else randf_range(35.0, 70.0)
				specks.append([randf_range(0.0, 400.0), randf_range(-100.0, GROUND), speed, randf_range(0.0, TAU)])

	func stop() -> void:
		kind = ""
		visible = false
		bubbles.clear()
		specks.clear()
		umbrella = 0.0
		umbrella_target = 0.0
		steering = false
		modulate = Color.WHITE
		queue_redraw()

	func _process(delta: float) -> void:
		if kind == "":
			return
		t += delta
		umbrella = move_toward(umbrella, umbrella_target, delta * 2.5)
		match kind:
			"ball":
				step_ball(delta)
			"bubbles":
				step_bubbles(delta)
			"rain", "snow":
				step_specks(delta)
			"popcorn":
				step_popcorn(delta)
			"food", "file_snack":
				pass   # position and size come from the snack bone (see update_food_spot)
		queue_redraw()

	# ---- popcorn bucket (watching a video together)
	var pop_side := 1       # side the video is on; the bucket sits on the other side of him
	var pop_sit := false    # lowered mouth height when he is sitting instead of standing
	var bite_t := -1.0      # seconds since the last handful was taken (-1 = none)
	const HEAP := [Vector3(-14, -6, 8), Vector3(0, -10, 9), Vector3(14, -6, 8), Vector3(-7, -17, 8), Vector3(8, -17, 7.5),
			Vector3(0, -25, 7), Vector3(-19, -1, 6), Vector3(19, -1, 6), Vector3(-1, -3, 8)]

	func start_popcorn(side: int, sit := false) -> void:
		stop()
		kind = "popcorn"
		pop_side = side
		pop_sit = sit
		t = 0.0
		bite_t = -1.0
		visible = true

	func bite() -> void:
		bite_t = 0.0

	func step_popcorn(delta: float) -> void:
		if bite_t >= 0.0:
			bite_t += delta
			if bite_t > 2.0:
				bite_t = -1.0

	func puff(p: Vector2, r: float) -> void:
		draw_circle(p, r, Color(1.0, 0.96, 0.84))
		draw_circle(p + Vector2(-r * 0.35, -r * 0.3), r * 0.55, Color(1.0, 1.0, 0.95))
		draw_circle(p + Vector2(r * 0.4, r * 0.35), r * 0.4, Color(1.0, 0.85, 0.48))

	func draw_popcorn() -> void:
		var pop := clampf(t / 0.35, 0.0, 1.0)
		var s := maxf((1.0 + 0.15 * sin(pop * PI)) * pop, 0.01)
		var base := Vector2(200.0 + pop_side * 108.0, 350.0)   # on the floor in front of him, on the video side, clear of his back
		var wobble := sin(bite_t * 30.0) * 0.06 if (bite_t >= 0.0 and bite_t < 0.5) else 0.0
		draw_set_transform(base, wobble, Vector2(s, s))
		for h in HEAP:
			puff(Vector2(h.x, h.y), h.z)
		# red and white striped bucket
		for i in 5:
			var x0 := lerpf(-22.0, 22.0, i / 5.0)
			var x1 := lerpf(-22.0, 22.0, (i + 1) / 5.0)
			var b0 := lerpf(-17.0, 17.0, i / 5.0)
			var b1 := lerpf(-17.0, 17.0, (i + 1) / 5.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(b1, 26), Vector2(b0, 26)]),
					Color(0.88, 0.12, 0.18) if i % 2 == 0 else Color(1.0, 0.97, 0.95))
		draw_rect(Rect2(-24, -3, 48, 5), Color(0.8, 0.08, 0.14))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var mouth_y := 236.0 if pop_sit else 210.0
		if bite_t >= 0.0 and bite_t < 0.7:   # a piece flies up to his mouth
			var k := bite_t / 0.7
			var start_pt := base + Vector2(0.0, -20.0)
			# flies to his far side (his mouth is turned away from you) and shrinks out of sight
			puff(start_pt.lerp(Vector2(200.0 + pop_side * 52.0, mouth_y), k) + Vector2(0.0, -45.0 * sin(k * PI)), 7.0 * (1.0 - 0.9 * k * k))
		if bite_t >= 0.6 and bite_t < 1.6:   # a few crumbs fall
			var fall := bite_t - 0.6
			for i in 3:
				draw_circle(Vector2(200.0 + pop_side * (60.0 + i * 8.0), mouth_y + 16.0 + fall * 70.0 + fall * fall * 20.0 * (i + 1)), 2.0, Color(1.0, 0.9, 0.5, 1.0 - fall))

	func start_file_snack() -> void:
		stop()
		kind = "file_snack"
		food_item = "file_snack"
		t = 0.0
		food_scale = 0.0
		visible = true

	func draw_file_snack() -> void:
		if food_scale < 0.02:
			return
		var s := food_scale * 0.9
		draw_set_transform(food_spot, 0.0, Vector2(s, s))
		draw_colored_polygon(PackedVector2Array([
			Vector2(-18, -22), Vector2(8, -22), Vector2(18, -12), Vector2(18, 22), Vector2(-18, 22),
		]), Color(0.95, 0.97, 1.0))
		draw_colored_polygon(PackedVector2Array([
			Vector2(8, -22), Vector2(18, -12), Vector2(8, -12),
		]), Color(0.72, 0.82, 0.96))
		draw_polyline(PackedVector2Array([
			Vector2(-18, -22), Vector2(8, -22), Vector2(18, -12), Vector2(18, 22), Vector2(-18, 22), Vector2(-18, -22),
		]), Color(0.28, 0.45, 0.72), 2.0, true)
		for y in [-6, 2, 10]:
			draw_line(Vector2(-11, y), Vector2(11 if y < 10 else 4, y), Color(0.27, 0.71, 1.0), 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ---- food: fruit, cold drink, milkshake
	func start_food(item: String, colour: Color, topping := "") -> void:
		stop()
		kind = "food"
		food_item = item
		food_colour = colour
		food_topping = topping
		t = 0.0
		visible = true

	func half_disc(r: float, offset := Vector2.ZERO, top := false) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 25:
			var a := PI * i / 24.0 + (PI if top else 0.0)
			pts.append(offset + Vector2(cos(a), sin(a)) * r)
		return pts

	func draw_food() -> void:
		if food_scale < 0.02:
			return
		var eaten := clampf((food_time - FOOD_EAT_START) / FOOD_EAT_LEN, 0.0, 1.0)
		var left := 1.0 - eaten
		var fit: float = FOOD_FIT[food_item] * food_scale
		var centre: Vector2 = FOOD_CENTRE[food_item]
		draw_set_transform(food_spot - centre * fit, 0.0, Vector2(fit, fit))
		match food_item:
			"watermelon":
				draw_watermelon()
			"apple":
				draw_apple()
			"orange":
				draw_orange()
			"cola":
				draw_cola(left)
			"milkshake":
				draw_milkshake(left)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func draw_watermelon() -> void:
		var o := Vector2(0, -12)
		draw_colored_polygon(half_disc(36.0, o), Color(0.12, 0.45, 0.2))      # green rind
		draw_colored_polygon(half_disc(32.0, o), Color(0.88, 0.95, 0.75))     # pale band
		draw_colored_polygon(half_disc(28.0, o), Color(0.96, 0.27, 0.32))     # red flesh
		draw_line(o + Vector2(-28, 1), o + Vector2(28, 1), Color(1.0, 0.55, 0.6), 2.0)
		for sp in [Vector2(-14, 8), Vector2(0, 14), Vector2(14, 8), Vector2(-7, 1), Vector2(7, 1), Vector2(0, 5)]:
			draw_circle(o + sp + Vector2(0, 3), 2.6, Color(0.1, 0.07, 0.07))

	func draw_apple() -> void:
		draw_circle(Vector2(-7, 2), 19.0, Color(0.86, 0.12, 0.16))
		draw_circle(Vector2(7, 2), 19.0, Color(0.86, 0.12, 0.16))
		draw_circle(Vector2(0, 7), 17.0, Color(0.78, 0.09, 0.14))
		draw_circle(Vector2(-10, -5), 5.0, Color(1, 1, 1, 0.35))
		draw_line(Vector2(0, -13), Vector2(3, -27), Color(0.4, 0.25, 0.1), 3.5)
		draw_colored_polygon(PackedVector2Array([Vector2(4, -22), Vector2(19, -30), Vector2(14, -16)]), Color(0.3, 0.7, 0.25))

	func draw_orange() -> void:
		draw_circle(Vector2.ZERO, 25.0, Color(1.0, 0.56, 0.05))
		for i in 14:
			var a := i * 2.4
			var r := 6.0 + (i % 4) * 4.5
			draw_circle(Vector2(cos(a), sin(a)) * r, 1.4, Color(0.88, 0.4, 0.0))
		draw_circle(Vector2(-10, -9), 5.0, Color(1, 1, 1, 0.35))
		draw_circle(Vector2(0, -24), 3.5, Color(0.3, 0.6, 0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(2, -25), Vector2(16, -33), Vector2(12, -20)]), Color(0.3, 0.7, 0.25))

	# a clear sealed cup of dark cola: see-through glass, brown fizzy liquid, ice, flat lid, straw popping out
	func draw_cola(left: float) -> void:
		var top_y := lerpf(36.0, -12.0, left)   # the level sinks as he drinks
		var glass := PackedVector2Array([Vector2(-23, -20), Vector2(23, -20), Vector2(17, 38), Vector2(-17, 38)])
		# the straw goes down into the drink (drawn first so the glass and liquid show over it)
		var base := Vector2(0, 30)
		var tip := Vector2(19, -66)
		for i in 8:
			draw_line(base.lerp(tip, i / 8.0), base.lerp(tip, (i + 1) / 8.0), Color(0.9, 0.12, 0.15) if i % 2 == 0 else Color.WHITE, 4.5)
		draw_colored_polygon(glass, Color(0.85, 0.95, 1.0, 0.16))
		var hw := lerpf(23.0, 17.0, (top_y + 20.0) / 58.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-hw, top_y), Vector2(hw, top_y), Vector2(17, 38), Vector2(-17, 38)]), Color(0.22, 0.1, 0.04, 0.9))
		draw_rect(Rect2(-hw, top_y, hw * 2.0, 3.0), Color(0.78, 0.55, 0.35, 0.9))   # light brown foam on top
		for cube in [[Vector2(-8, -2), 0.3], [Vector2(9, 12), -0.4], [Vector2(-4, 25), 0.5]]:
			if cube[0].y > top_y + 5.0:
				ice_cube(cube[0], cube[1])
		for fizz in [Vector2(-13, 8), Vector2(12, 0), Vector2(-14, 28), Vector2(4, 33), Vector2(14, 22)]:
			if fizz.y > top_y + 4.0:
				draw_circle(fizz, 1.8, Color(1.0, 0.85, 0.7, 0.55))
		draw_polyline(PackedVector2Array([glass[0], glass[3], glass[2], glass[1]]), Color(1, 1, 1, 0.85), 2.5)
		draw_line(Vector2(-18, -12), Vector2(-13, 32), Color(1, 1, 1, 0.45), 3.0)
		draw_rect(Rect2(-18, 38, 36, 4), Color(0.8, 0.9, 1.0, 0.8))
		# the sealed lid
		draw_colored_polygon(PackedVector2Array([Vector2(-19, -27), Vector2(-14, -34), Vector2(14, -34), Vector2(19, -27)]), Color(0.93, 0.94, 0.97))
		draw_rect(Rect2(-26, -28, 52, 9), Color(0.85, 0.87, 0.92))
		draw_rect(Rect2(-26, -28, 52, 3), Color(1, 1, 1, 0.6))

	func glass_half_width(y: float) -> float:
		return lerpf(22.0, 15.0, (y + 14.0) / 56.0)

	func ice_cube(centre: Vector2, rot: float) -> void:
		var pts := PackedVector2Array()
		for corner in [Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6), Vector2(-6, 6)]:
			pts.append(centre + corner.rotated(rot))
		draw_colored_polygon(pts, Color(0.9, 0.97, 1.0, 0.55))
		pts.append(pts[0])
		draw_polyline(pts, Color(1, 1, 1, 0.85), 1.5)

	func draw_cream() -> void:
		var cream := Color(1.0, 0.98, 0.95)
		draw_circle(Vector2(-10, -17), 9.0, cream)
		draw_circle(Vector2(10, -17), 9.0, cream)
		draw_circle(Vector2(0, -23), 10.0, cream)
		draw_circle(Vector2(0, -31), 6.0, cream)

	# a different topping for every colour
	func draw_topping(col: Color) -> void:
		match food_topping:
			"foam":   # plain frothy top, no cream
				draw_colored_polygon(half_disc(21.0, Vector2(0, -12), true), col.lightened(0.5))
				for b in [Vector2(-9, -22), Vector2(3, -27), Vector2(11, -20), Vector2(-3, -17)]:
					draw_circle(b, 3.0, col.lightened(0.7))
			"mint":
				draw_cream()
				draw_colored_polygon(PackedVector2Array([Vector2(0, -36), Vector2(-14, -48), Vector2(-4, -31)]), Color(0.2, 0.62, 0.3))
				draw_colored_polygon(PackedVector2Array([Vector2(0, -36), Vector2(12, -49), Vector2(4, -31)]), Color(0.3, 0.75, 0.38))
			"sprinkles":
				draw_cream()
				var sprinkle_cols := [Color(1.0, 0.3, 0.4), Color(1.0, 0.85, 0.2), Color(0.3, 0.8, 0.4), Color(0.4, 0.5, 1.0)]
				var spots := [Vector2(-12, -22), Vector2(-4, -31), Vector2(6, -28), Vector2(12, -20), Vector2(0, -22), Vector2(-9, -14), Vector2(8, -13)]
				for i in spots.size():
					draw_line(spots[i], spots[i] + Vector2(3, -2) if i % 2 == 0 else spots[i] + Vector2(2, 3), sprinkle_cols[i % 4], 2.2)
			"strawberry":
				draw_cream()
				draw_colored_polygon(PackedVector2Array([Vector2(-8, -40), Vector2(8, -40), Vector2(0, -26)]), Color(0.9, 0.15, 0.25))
				draw_circle(Vector2(0, -38), 8.0, Color(0.9, 0.15, 0.25))
				draw_colored_polygon(PackedVector2Array([Vector2(-7, -45), Vector2(0, -41), Vector2(7, -45), Vector2(0, -50)]), Color(0.3, 0.65, 0.3))
				for sd in [Vector2(-3, -36), Vector2(3, -37), Vector2(0, -31)]:
					draw_circle(sd, 1.0, Color(1.0, 0.9, 0.6))
			"choc":   # chocolate drizzle
				draw_cream()
				draw_polyline(PackedVector2Array([Vector2(-14, -20), Vector2(-5, -27), Vector2(3, -19), Vector2(10, -28), Vector2(15, -18)]), Color(0.32, 0.17, 0.1), 2.5)
				draw_polyline(PackedVector2Array([Vector2(-6, -33), Vector2(0, -35), Vector2(5, -32)]), Color(0.32, 0.17, 0.1), 2.0)
			_:   # cherry
				draw_cream()
				draw_circle(Vector2(-2, -38), 5.5, Color(0.85, 0.08, 0.15))
				draw_line(Vector2(-2, -43), Vector2(3, -51), Color(0.35, 0.55, 0.2), 2.0)

	# a tall glass of milkshake with ice, a straw, whipped cream and a cherry
	func draw_milkshake(left: float) -> void:
		var col := food_colour
		var top_y := lerpf(40.0, -8.0, left)   # the level sinks as he drinks
		var glass := PackedVector2Array([Vector2(-22, -14), Vector2(22, -14), Vector2(15, 42), Vector2(-15, 42)])
		draw_colored_polygon(glass, Color(0.85, 0.95, 1.0, 0.25))
		var hw := glass_half_width(top_y)
		draw_colored_polygon(PackedVector2Array([Vector2(-hw, top_y), Vector2(hw, top_y), Vector2(15, 42), Vector2(-15, 42)]), col)
		draw_colored_polygon(PackedVector2Array([Vector2(-hw, top_y), Vector2(hw, top_y), Vector2(hw - 1.0, top_y + 7.0), Vector2(-hw + 1.0, top_y + 7.0)]), col.lightened(0.35))
		for cube in [[Vector2(-9, -2), 0.3], [Vector2(9, 5), -0.4], [Vector2(-4, 19), 0.6], [Vector2(8, 27), -0.2]]:
			if cube[0].y > top_y + 4.0:
				ice_cube(cube[0], cube[1])
		var base := Vector2(6, 14)
		var tip := Vector2(20, -62)
		for i in 7:
			draw_line(base.lerp(tip, i / 7.0), base.lerp(tip, (i + 1) / 7.0), col.darkened(0.15) if i % 2 == 0 else Color.WHITE, 4.5)
		if left > 0.25:
			draw_topping(col)
		draw_polyline(PackedVector2Array([glass[0], glass[3], glass[2], glass[1]]), Color(1, 1, 1, 0.85), 2.5)
		draw_line(Vector2(-17, -8), Vector2(-12, 36), Color(1, 1, 1, 0.5), 3.0)
		draw_rect(Rect2(-18, 42, 36, 5), Color(0.8, 0.9, 1.0, 0.8))

	# ---- ball
	func step_ball(delta: float) -> void:
		if steering:
			ball_pos = ball_pos.lerp(steer_to, 1.0 - exp(-4.0 * delta))
			ball_vel = Vector2.ZERO
			return
		ball_vel.y += 900.0 * delta
		ball_pos += ball_vel * delta
		ball_angle += ball_vel.x * delta / 16.0
		var rest_y := GROUND - 16.0
		if ball_pos.y > rest_y:
			ball_pos.y = rest_y
			ball_vel.y *= -0.72
			ball_vel.x *= 0.92
			if absf(ball_vel.y) < 60.0:
				ball_vel.y = 0.0
		if ball_pos.x < 18.0:
			ball_pos.x = 18.0
			ball_vel.x = absf(ball_vel.x) * 0.9
		elif ball_pos.x > 382.0:
			ball_pos.x = 382.0
			ball_vel.x = -absf(ball_vel.x) * 0.9

	func draw_ball() -> void:
		draw_set_transform(Vector2(ball_pos.x, GROUND - 4.0), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 14.0, Color(0, 0, 0, 0.25))  # shadow
		draw_set_transform(ball_pos, ball_angle)
		draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.45, 0.4))
		draw_line(Vector2(-16, 0), Vector2(16, 0), Color.WHITE, 5.0)
		draw_circle(Vector2.ZERO, 5.0, Color.WHITE)
		draw_set_transform(Vector2.ZERO)

	# ---- bubbles
	func add_bubble() -> void:
		bubbles.append({
			"p": Vector2(randf_range(90.0, 310.0), randf_range(300.0, 340.0)),
			"r": randf_range(16.0, 30.0),
			"age": 0.0,
			"seed": randf_range(0.0, TAU),
			"pop": -1.0,   # -1 = floating, otherwise seconds since it popped
			"fade": 1.0,   # 1 = fully visible, lower when close to the window edge
		})

	func step_bubbles(delta: float) -> void:
		var keep: Array = []
		for b in bubbles:
			var p: Vector2 = b["p"]
			var r: float = b["r"]
			var pop: float = b["pop"]
			if pop >= 0.0:
				b["pop"] = pop + delta
				if pop + delta < 0.3:
					keep.append(b)
			else:
				var age: float = b["age"] + delta
				b["age"] = age
				p.y -= (45.0 + r) * delta
				p.x += sin(age * 2.0 + float(b["seed"])) * 18.0 * delta
				b["p"] = p
				# gap between the bubble and the window edge: it fades over ~0.5 s, then bursts
				var gap := minf(minf(p.x, 400.0 - p.x), p.y) - r
				b["fade"] = clampf((gap - 12.0) / 36.0, 0.0, 1.0)
				if gap <= 12.0:
					b["pop"] = 0.0
				keep.append(b)
		bubbles = keep

	func pop_at(point: Vector2) -> bool:
		for b in bubbles:
			var p: Vector2 = b["p"]
			var r: float = b["r"]
			if float(b["pop"]) < 0.0 and p.distance_to(point) < r + 10.0:
				b["pop"] = 0.0
				return true
		return false

	func alive_count() -> int:
		var n := 0
		for b in bubbles:
			if float(b["pop"]) < 0.0:
				n += 1
		return n

	# the bubble closest to a point (or the point itself when there are none)
	func nearest_alive(from: Vector2) -> Vector2:
		var best := from
		var best_dist := 100000.0
		for b in bubbles:
			var p: Vector2 = b["p"]
			if float(b["pop"]) < 0.0 and p.distance_to(from) < best_dist:
				best_dist = p.distance_to(from)
				best = p
		return best

	func draw_bubbles() -> void:
		for b in bubbles:
			var p: Vector2 = b["p"]
			var r: float = b["r"]
			var pop: float = b["pop"]
			var f := lerpf(0.3, 1.0, float(b["fade"]))
			if pop < 0.0:
				draw_circle(p, r, Color(0.7, 0.9, 1.0, 0.14 * f))
				draw_arc(p, r, 0.0, TAU, 32, Color(0.75, 0.93, 1.0, 0.9 * f), 2.5, true)
				draw_arc(p, r * 0.68, PI * 1.1, PI * 1.5, 10, Color(1, 1, 1, 0.9 * f), 3.0, true)
			else:
				var k := pop / 0.3
				f = maxf(f, 0.6)   # the burst stays visible even right at the edge
				draw_arc(p, r * (1.0 + k * 0.8), 0.0, TAU, 32, Color(0.75, 0.93, 1.0, (1.0 - k) * f), 2.0, true)
				for i in 6:
					var a := i * TAU / 6.0
					draw_circle(p + Vector2(cos(a), sin(a)) * r * (0.8 + k * 1.4), 2.5, Color(1, 1, 1, (1.0 - k) * f))

	# ---- rain and snow
	func step_specks(delta: float) -> void:
		var rain := kind == "rain"
		for s in specks:
			s[1] = float(s[1]) + float(s[2]) * delta
			if not rain:
				s[0] = float(s[0]) + sin(t * 1.3 + float(s[3])) * 14.0 * delta
			var x := float(s[0])
			var y := float(s[1])
			# the umbrella keeps the robot dry (canopy spans ~112..342)
			var dx := (x - 226.0) / 114.0
			var dome_y := 86.0 - 52.0 * sqrt(maxf(1.0 - dx * dx, 0.0))
			var shielded := rain and umbrella >= 0.6 and absf(dx) < 1.0 and y >= dome_y
			if y > GROUND or shielded:
				s[0] = randf_range(0.0, 400.0)
				s[1] = randf_range(-60.0, -5.0)

	func draw_specks() -> void:
		for s in specks:
			var x := float(s[0])
			var y := float(s[1])
			if kind == "rain":
				draw_line(Vector2(x, y), Vector2(x - 3.0, y + 14.0), Color(0.55, 0.75, 1.0, 0.8), 2.0)
			else:
				draw_circle(Vector2(x, y), 2.0 + fmod(float(s[3]), 2.0), Color(1, 1, 1, 0.9))

	func _qbezier(a: Vector2, c: Vector2, b: Vector2, steps: int, rev := false) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(steps + 1):
			var u := float(steps - i if rev else i) / float(steps)
			pts.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
		return pts

	func draw_umbrella() -> void:
		if umbrella <= 0.01:
			return
		var open_k := 1.0 - pow(1.0 - clampf(umbrella, 0.0, 1.0), 3.0)
		var drop := (1.0 - open_k) * -48.0
		var bob := sin(t * 2.6) * 2.0 * open_k
		var pivot_pt := Vector2(234.0, 90.0 + drop + bob)
		var tilt := -0.30   # negative tilt angles bottom handle to the right, keeping his face clear
		var span := 120.0 * lerpf(0.2, 1.0, open_k)
		var height := 56.0 * lerpf(1.15, 1.0, open_k)

		draw_set_transform(pivot_pt, tilt)

		var apex := Vector2(0.0, -height)
		var handle_y := 188.0

		# shaft behind canopy + top ferrule + curved wooden J-hook handle
		draw_line(Vector2(0.0, -height - 12.0), Vector2(0.0, handle_y), Color(0.75, 0.78, 0.84), 4.0, true)
		draw_circle(Vector2(0.0, -height - 12.0), 3.2, Color(0.88, 0.9, 0.96))
		var hook_col := Color(0.55, 0.34, 0.2)
		draw_line(Vector2(0.0, handle_y - 16.0), Vector2(0.0, handle_y), hook_col, 7.0, true)
		draw_arc(Vector2(10.0, handle_y), 10.0, 0.0, PI, 16, hook_col, 7.0, true)
		draw_circle(Vector2(20.0, handle_y), 3.5, hook_col)

		# 5 rib curves from apex down to the front-curved rim
		var tips := [
			Vector2(-span, 0.0),
			Vector2(-span * 0.54, 9.0),
			Vector2(0.0, 12.0),
			Vector2(span * 0.54, 9.0),
			Vector2(span, 0.0),
		]
		var ctrls := [
			Vector2(-span * 0.82, -height * 0.92),
			Vector2(-span * 0.42, -height * 0.86),
			Vector2(0.0, -height * 0.84),
			Vector2(span * 0.42, -height * 0.86),
			Vector2(span * 0.82, -height * 0.92),
		]

		# subtle underside shadow under the canopy rim
		var under := PackedVector2Array([apex])
		under.append_array(_qbezier(apex, ctrls[0], tips[0], 8))
		for p in 4:
			for s_i in range(1, 9):
				var u := float(s_i) / 8.0
				var bp: Vector2 = tips[p].lerp(tips[p + 1], u)
				bp.y -= sin(u * PI) * 6.5 * open_k
				under.append(bp)
		under.append_array(_qbezier(apex, ctrls[4], tips[4], 8, true))
		draw_colored_polygon(under, Color(0.28, 0.06, 0.12, 0.35))

		# 4 alternating solid canopy panels with scalloped bottom edges
		var panel_cols := [Color(0.95, 0.34, 0.42), Color(1.0, 0.9, 0.84), Color(0.95, 0.34, 0.42), Color(1.0, 0.9, 0.84)]
		for p in 4:
			var poly := _qbezier(apex, ctrls[p], tips[p], 9)
			for s_i in range(1, 9):
				var u := float(s_i) / 8.0
				var bp: Vector2 = tips[p].lerp(tips[p + 1], u)
				bp.y -= sin(u * PI) * 6.5 * open_k
				poly.append(bp)
			poly.append_array(_qbezier(apex, ctrls[p + 1], tips[p + 1], 9, true))
			draw_colored_polygon(poly, panel_cols[p])

		# crisp rib lines & outer silhouette
		for i in range(1, 4):
			draw_polyline(_qbezier(apex, ctrls[i], tips[i], 9), Color(0.7, 0.2, 0.28, 0.75), 2.0, true)
		var rim := _qbezier(tips[0], ctrls[0], apex, 9)
		rim.append_array(_qbezier(apex, ctrls[4], tips[4], 9))
		for p in range(3, -1, -1):
			for s_i in range(1, 9):
				var u := float(s_i) / 8.0
				var bp: Vector2 = tips[p + 1].lerp(tips[p], u)
				bp.y -= sin(u * PI) * 6.5 * open_k
				rim.append(bp)
		draw_polyline(rim, Color(0.68, 0.18, 0.26), 2.5, true)

		# tiny metallic rib tips & glossy highlight on left dome
		for tip in tips:
			draw_circle(tip, 3.0, Color(0.88, 0.9, 0.96))
		draw_polyline(_qbezier(Vector2(-span * 0.74, -height * 0.22), Vector2(-span * 0.56, -height * 0.76), Vector2(-span * 0.16, -height * 0.86), 8), Color(1.0, 1.0, 1.0, 0.36), 4.0, true)

		# tiny raindrop splashes bouncing off the top of the dome
		if open_k >= 0.75:
			for sp in 3:
				var ph := fmod(t * 2.2 + float(sp) * 0.37, 1.0)
				var sx := lerpf(-span * 0.65, span * 0.65, fmod(float(sp) * 0.43 + 0.18, 1.0))
				var sy := -height * sqrt(maxf(1.0 - (sx / maxf(span, 1.0)) * (sx / maxf(span, 1.0)), 0.0))
				var splash_p := Vector2(sx + (ph - 0.5) * 14.0 * (-1.0 if sp == 0 else 1.0), sy - sin(ph * PI) * 10.0)
				draw_circle(splash_p, 2.2 * (1.0 - ph * 0.5), Color(0.75, 0.9, 1.0, (1.0 - ph) * 0.85))

		draw_set_transform(Vector2.ZERO)

	func _draw() -> void:
		match kind:
			"popcorn":
				draw_popcorn()
			"food":
				draw_food()
			"file_snack":
				draw_file_snack()
			"ball":
				draw_ball()
			"bubbles":
				draw_bubbles()
			"rain":
				draw_specks()
				draw_umbrella()
			"snow":
				draw_specks()
