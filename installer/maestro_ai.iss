; Per-user Windows x64 installer. App and runtime must be staged by CI.
#define AppName "Maestro AI"
#define AppVersion "0.1.0-alpha.12"
[Setup]
AppId={{1A1EA84B-AB2E-48A6-898A-BD5A3931C4E8}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Maestro AI
DefaultDirName={localappdata}\Programs\MaestroAI
DefaultGroupName=Maestro AI
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.19045
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=MaestroAI-Setup
Compression=lzma2/fast
SolidCompression=no
WizardStyle=modern
UninstallDisplayIcon={app}\maestro_ai.exe
CloseApplications=yes
RestartApplications=no
ExtraDiskSpaceRequired=3500000000
[Languages]
Name: "italian"; MessagesFile: "compiler:Languages\Italian.isl"
[Tasks]
Name: "desktopicon"; Description: "Crea un collegamento sul desktop"; Flags: unchecked
[Files]
Source: "..\stage\app\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\stage\ollama\*"; DestDir: "{app}\ollama"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{autoprograms}\Maestro AI"; Filename: "{app}\maestro_ai.exe"
Name: "{autodesktop}\Maestro AI"; Filename: "{app}\maestro_ai.exe"; Tasks: desktopicon
[Run]
Filename: "{app}\maestro_ai.exe"; Description: "Avvia Maestro AI"; Flags: nowait postinstall skipifsilent
[Messages]
italian.WelcomeLabel2=Questo programma installa Maestro AI e il motore Ollama locale. Per attivare l'assistente, al primo accesso occorre scaricare il modello tramite Internet (circa 2,5 GB). I documenti e i modelli restano sul PC.
