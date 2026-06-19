' Lanza Pos Bridge sin ventana de consola (usado por la tarea programada).
Option Explicit

Dim fso, shell, installDir, nodePathFile, nodePath, nodeExe, serverJs, cmd

Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("Wscript.Shell")

installDir = fso.GetParentFolderName(WScript.ScriptFullName)
nodePathFile = installDir & "\node-path.txt"

If Not fso.FileExists(nodePathFile) Then
  WScript.Echo "No se encontró node-path.txt en " & installDir
  WScript.Quit 1
End If

Set nodePathFile = fso.OpenTextFile(nodePathFile, 1)
nodePath = Trim(nodePathFile.ReadAll())
nodePathFile.Close

If nodePath = "" Then
  WScript.Echo "node-path.txt está vacío."
  WScript.Quit 1
End If

nodeExe = nodePath
serverJs = installDir & "\dist\server.js"

If Not fso.FileExists(serverJs) Then
  WScript.Echo "No se encontró dist\server.js. Reinstalá Pos Bridge."
  WScript.Quit 1
End If

cmd = """" & nodeExe & """ """ & serverJs & """"
shell.CurrentDirectory = installDir
shell.Run cmd, 0, False
