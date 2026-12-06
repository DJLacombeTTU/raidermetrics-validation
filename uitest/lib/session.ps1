# lib/session.ps1
#
# The UI suite's session helper, started by lib/session.mjs for the length of
# a run. It holds a display-required and system-required request
# (SetThreadExecutionState with ES_CONTINUOUS), so the display does not turn
# off and the session does not lock while the suite drives jamovi; no power
# setting is changed. Windows drops the request when this process ends: at
# the end of the run, on any exit of the runner, or, after a hard kill of the
# runner, within a second, when this helper sees its parent gone.
#
# On stdout, one JSON line each:
#   {"kind":"awake","ok":true}                once, after the request is set
#   {"kind":"lock","locked":false,"desktop":"Default","logonui":false,
#    "sid":1,"state":0,"proto":0,"station":"Console",
#    "foreground":"jamovi","t":1794371088201} every second; t is this
#                                             helper's own clock (Unix ms), so
#                                             the runner can tell a gap in the
#                                             helper from a delay in reading it
#   {"kind":"cpu","total":12.3,"jamovi":1.2}  every 5 s, as % of the whole machine
# The session counts as locked when the input desktop is not the user's
# Default desktop (it cannot be opened, or it is Winlogon's) or the lock
# screen (LogonUI) runs in this session: then the clipboard is unavailable
# to jamovi. Only this session's LogonUI counts: when an RDP connection takes
# the session over, the console shows its lock screen in another session.
# The session itself, from WTSQuerySessionInformation: sid, this process's
# session ID; state, its connect state (0 Active, 4 Disconnected, ...);
# proto, its client protocol (0 console, 2 RDP); station, its WinStation
# name ("Console", "RDP-Tcp#0", a new number on each RDP connection). The
# runner stops on any change of these (lib/session.mjs). foreground: the
# process that owns the foreground window (GetForegroundWindow), "" when
# there is none; the runner names it when it has to bring jamovi back to the
# front.

param([int]$ParentPid)

Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text;
public static class UiSession {
  [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);
  [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
  [DllImport("user32.dll")] static extern IntPtr OpenInputDesktop(uint flags, bool inherit, uint access);
  [DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool GetUserObjectInformation(IntPtr h, int index, StringBuilder info, int length, out int needed);
  public static string InputDesktop() {
    IntPtr h = OpenInputDesktop(0, false, 0x0001);
    if (h == IntPtr.Zero) return "";
    var sb = new StringBuilder(256); int n;
    string name = GetUserObjectInformation(h, 2, sb, 512, out n) ? sb.ToString() : "";
    CloseDesktop(h);
    return name;
  }
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public static int ForegroundPid() {
    IntPtr h = GetForegroundWindow();
    if (h == IntPtr.Zero) return 0;
    uint p; GetWindowThreadProcessId(h, out p);
    return (int)p;
  }
  public static long[] Times() { long i, k, u; GetSystemTimes(out i, out k, out u); return new long[] { i, k, u }; }
  [DllImport("wtsapi32.dll", EntryPoint = "WTSQuerySessionInformationW", CharSet = CharSet.Unicode, SetLastError = true)]
  static extern bool WTSQuerySessionInformation(IntPtr server, int sessionId, int infoClass, out IntPtr buffer, out int bytes);
  [DllImport("wtsapi32.dll")] static extern void WTSFreeMemory(IntPtr p);
  // WTSConnectState (8): an Int32; WTSClientProtocolType (16): a UInt16;
  // WTSWinStationName (6): a string. -1 or "" when the query fails
  public static int Number(int sid, int infoClass, int size) {
    IntPtr b; int n;
    if (!WTSQuerySessionInformation(IntPtr.Zero, sid, infoClass, out b, out n)) return -1;
    int v = size == 2 ? Marshal.ReadInt16(b) : Marshal.ReadInt32(b);
    WTSFreeMemory(b);
    return v;
  }
  public static string Station(int sid) {
    IntPtr b; int n;
    if (!WTSQuerySessionInformation(IntPtr.Zero, sid, 6, out b, out n)) return "";
    string v = Marshal.PtrToStringUni(b);
    WTSFreeMemory(b);
    return v;
  }
}
"@

# ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED, 0x80000003, written
# in decimal: PowerShell 5.1 reads the hexadecimal literal as a negative Int32
$ok = [UiSession]::SetThreadExecutionState([uint32]2147483651) -ne 0
[Console]::Out.WriteLine('{"kind":"awake","ok":' + $ok.ToString().ToLower() + '}'); [Console]::Out.Flush()

$cores = [Environment]::ProcessorCount
$sid = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
$prevTimes = [UiSession]::Times(); $prevCpu = @{}; $prevAt = Get-Date
for ($tick = 0; ; $tick++) {
  try { [void][System.Diagnostics.Process]::GetProcessById($ParentPid) } catch { exit 0 }
  $desk = [UiSession]::InputDesktop()
  $logonui = [bool](Get-Process LogonUI -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $sid })
  $locked = ($desk -ne 'Default') -or $logonui
  $fgPid = [UiSession]::ForegroundPid()
  $fg = ''; if ($fgPid -gt 0) { $fg = (Get-Process -Id $fgPid -ErrorAction SilentlyContinue).ProcessName }
  $line = @{ kind = 'lock'; locked = $locked; desktop = $desk; logonui = $logonui; sid = $sid
             state = [UiSession]::Number($sid, 8, 4); proto = [UiSession]::Number($sid, 16, 2); station = [UiSession]::Station($sid)
             foreground = [string]$fg; t = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }
  [Console]::Out.WriteLine(($line | ConvertTo-Json -Compress)); [Console]::Out.Flush()
  if ($tick % 5 -eq 0) {
    $t = [UiSession]::Times(); $now = Get-Date
    $idle = $t[0] - $prevTimes[0]; $busy = ($t[1] - $prevTimes[1]) + ($t[2] - $prevTimes[2])   # kernel time includes idle
    $total = if ($busy -gt 0) { [math]::Round((1 - $idle / $busy) * 100, 1) } else { $null }
    $dt = ($now - $prevAt).TotalSeconds; $cur = @{}; $jam = 0.0
    foreach ($p in Get-Process) {
      $path = $null; try { $path = $p.Path } catch {}
      if (-not (($path -like '*\jamovi *') -or ($p.ProcessName -like 'jamovi*'))) { continue }
      $c = $p.CPU; if ($null -eq $c) { continue }
      $cur[$p.Id] = $c
      if ($prevCpu.ContainsKey($p.Id) -and $dt -gt 0) { $jam += ($c - $prevCpu[$p.Id]) / ($dt * $cores) * 100 }
    }
    $prevTimes = $t; $prevCpu = $cur; $prevAt = $now
    [Console]::Out.WriteLine((@{ kind = 'cpu'; total = $total; jamovi = [math]::Round($jam, 1) } | ConvertTo-Json -Compress)); [Console]::Out.Flush()
  }
  Start-Sleep -Seconds 1
}
