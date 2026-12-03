#ifndef MyAppVersion
  #define MyAppVersion "1.0.0-rc.1"
#endif
#define RootDir AddBackslash(SourcePath) + "..\\.."

[Setup]
AppId={{7D3D1111-4C2B-4ED7-9A20-9D0A00000000}
AppName=Droply
AppVersion={#MyAppVersion}
AppVerName=Droply {#MyAppVersion}
AppPublisher=Droply
DefaultDirName={localappdata}\\Programs\\Droply
DefaultGroupName=Droply
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
Uninstallable=yes
UninstallDisplayName=Droply
UninstallDisplayIcon={app}\\app_icon.ico
SetupIconFile={#RootDir}\\apps\\client\\windows\\runner\\resources\\app_icon.ico
OutputDir={#RootDir}\\artifacts\\release\\windows
OutputBaseFilename=Droply-Setup-{#MyAppVersion}-Windows-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Files]
Source: "{#RootDir}\\apps\\client\\build\\windows\\x64\\runner\\Release\\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#RootDir}\\apps\\client\\windows\\runner\\resources\\app_icon.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RootDir}\\assets\\branding\\droply-logo.png"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RootDir}\\LICENSE-MIT"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RootDir}\\LICENSE-APACHE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RootDir}\\README.md"; DestDir: "{app}"; DestName: "README-DROPLY.md"; Flags: ignoreversion

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na área de trabalho"; GroupDescription: "Atalhos"; Flags: unchecked

[Icons]
Name: "{userprograms}\\Droply"; Filename: "{app}\\droply_app.exe"; IconFilename: "{app}\\app_icon.ico"
Name: "{userdesktop}\\Droply"; Filename: "{app}\\droply_app.exe"; IconFilename: "{app}\\app_icon.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\\droply_app.exe"; Description: "Abrir Droply"; Flags: postinstall nowait skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}"
