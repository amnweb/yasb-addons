Option Explicit
Dim args, cmd, i, shell, rc
Set args = WScript.Arguments
If args.Count = 0 Then WScript.Quit 1
cmd = ""
For i = 0 To args.Count - 1
    If i > 0 Then cmd = cmd & " "
    cmd = cmd & """" & Replace(args(i), """", """""") & """"
Next
Set shell = CreateObject("WScript.Shell")
rc = shell.Run(cmd, 0, True)
WScript.Quit rc
