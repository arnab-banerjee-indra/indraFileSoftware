[Setup]
AppName=Indra Image and PDF Studio
AppVersion=1.0.0
AppPublisher=Arnab Banerjee (Indra)
AppCopyright=(c) 2027 Arnab Banerjee (Indra)
DefaultDirName={autopf}\IndraStudio
OutputDir=out
OutputBaseFilename=IndraStudio-Setup
[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs
[Icons]
Name: "{autoprograms}\Indra Studio"; Filename: "{app}\indra_converter.exe"
Name: "{autodesktop}\Indra Studio"; Filename: "{app}\indra_converter.exe"
