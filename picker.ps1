Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices;
public class P {
  [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr h);
  [DllImport("gdi32.dll")]  public static extern uint GetPixel(IntPtr dc, int x, int y);
  [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
'@
[P]::SetProcessDPIAware() | Out-Null
$dc = [P]::GetDC([IntPtr]::Zero)
$ui = 'Segoe UI'

$f = New-Object Windows.Forms.Form -Property @{
  Text='Color Picker'; ClientSize='280,228'; TopMost=$true
  FormBorderStyle='FixedSingle'; MaximizeBox=$false; BackColor='White'; Font=New-Object Drawing.Font($ui,9)
}
$sw   = New-Object Windows.Forms.Panel -Property @{ Location='10,10'; Size='260,90' }
$hexL = New-Object Windows.Forms.Label -Property @{ Dock='Fill'; TextAlign='MiddleCenter'; Font=New-Object Drawing.Font($ui,20,[Drawing.FontStyle]::Bold) }
$rgbL = New-Object Windows.Forms.Label -Property @{ Location='10,106'; Size='260,22'; TextAlign='MiddleCenter'; Font=New-Object Drawing.Font('Consolas',10) }
$hist = New-Object Windows.Forms.FlowLayoutPanel -Property @{ Location='10,136'; Size='260,56' }
$hint = New-Object Windows.Forms.Label -Property @{ Location='10,200'; Size='260,20'; TextAlign='MiddleCenter'; ForeColor='Gray'; Text='Press C to pick' }
$sw.Controls.Add($hexL)
$f.Controls.AddRange(@($sw, $rgbL, $hist, $hint))

function Copy-Color($h) { [Windows.Forms.Clipboard]::SetText($h); $hint.Text = "Copied $h" }

$script:last = ''; $script:was = $false
$t = New-Object Windows.Forms.Timer -Property @{ Interval=40 }
$t.Add_Tick({
  $p = [Windows.Forms.Cursor]::Position
  $c = [P]::GetPixel($dc, $p.X, $p.Y)
  $r = $c -band 255; $g = ($c -shr 8) -band 255; $b = ($c -shr 16) -band 255
  $hex = '#{0:X2}{1:X2}{2:X2}' -f $r, $g, $b
  if ($hex -ne $script:last) {
    $script:last = $hex
    $sw.BackColor = [Drawing.Color]::FromArgb($r, $g, $b)
    $hexL.Text = $hex
    $hexL.ForeColor = if (0.299*$r + 0.587*$g + 0.114*$b -gt 140) { 'Black' } else { 'White' }
    $rgbL.Text = "rgb($r, $g, $b)"
  }
  $down = [bool]([P]::GetAsyncKeyState(0x43) -band 0x8000)   # C key
  if ($down -and -not $script:was) {
    Copy-Color $hex
    $chip = New-Object Windows.Forms.Panel -Property @{ Size='28,28'; Margin='3,3,3,3'; Cursor='Hand'; Tag=$hex; BackColor=$sw.BackColor }
    $chip.Add_Click({ Copy-Color $this.Tag })
    $hist.Controls.Add($chip); $hist.Controls.SetChildIndex($chip, 0)
    if ($hist.Controls.Count -gt 16) { $hist.Controls.RemoveAt(16) }
  }
  $script:was = $down
})
$t.Start()
$f.ShowDialog() | Out-Null
