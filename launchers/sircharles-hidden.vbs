' sircharles-hidden.vbs - start the SIRCHARLES keeper (scripts\serve.mjs) with no console window.
' Registered as HKCU Run value "SirCharlesKeeper" (removable with: reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v SirCharlesKeeper /f).
Dim shell, command
Set shell = CreateObject("WScript.Shell")
command = """C:\nvm4w\nodejs\node.exe"" ""C:\abrasax\SIRCHARLES\scripts\serve.mjs"""
shell.Run command, 0, False
