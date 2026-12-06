# lib/hold_awake.ps1
#
# Holds a display-required and system-required request
# (SetThreadExecutionState with ES_CONTINUOUS) for the length of a whole
# task, between and across UI-suite runs, builds, installs and restores,
# which lib/session.ps1 holds only during a run. No power setting is
# changed; Windows drops the request when this process ends. Every 5 s it
# logs the session to -Log as CSV (time, session ID, connect state 0 Active,
# protocol 0 console or 2 RDP, WinStation name, input desktop, whether this
# session's LogonUI runs), so one unbroken, unlocked session can be
# confirmed afterwards. It ends when -StopFile exists (CLAUDE.md, "Common
# commands": how to start and stop it).

param([Parameter(Mandatory = $true)][string]$Log, [Parameter(Mandatory = $true)][string]$StopFile)

Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text;
public static class Hold {
  [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);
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
  [DllImport("wtsapi32.dll", EntryPoint = "WTSQuerySessionInformationW", CharSet = CharSet.Unicode)]
  static extern bool WTSQuerySessionInformation(IntPtr server, int sessionId, int infoClass, out IntPtr buffer, out int bytes);
  [DllImport("wtsapi32.dll")] static extern void WTSFreeMemory(IntPtr p);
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

# ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED, 0x80000003, in
# decimal: PowerShell 5.1 reads the hexadecimal literal as a negative Int32
$ok = [Hold]::SetThreadExecutionState([uint32]2147483651) -ne 0
$sid = (Get-Process -Id $PID).SessionId
"time,sid,state,proto,station,desktop,logonui" | Out-File $Log -Encoding utf8
"# request set: $ok" | Out-File $Log -Append -Encoding utf8
while (-not (Test-Path $StopFile)) {
  $lu = @(Get-Process LogonUI -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $sid }).Count -gt 0
  "{0},{1},{2},{3},{4},{5},{6}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $sid, [Hold]::Number($sid, 8, 4), [Hold]::Number($sid, 16, 2), [Hold]::Station($sid), [Hold]::InputDesktop(), $lu | Out-File $Log -Append -Encoding utf8
  Start-Sleep -Seconds 5
}
"# stopped $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Out-File $Log -Append -Encoding utf8
