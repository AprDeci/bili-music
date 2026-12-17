#define MyAppName "bilimusic"
#define MyAppExeName "bilimusic.exe"
#define MyAppVersion GetEnv("APP_VERSION")
#define MyAppPublisher "Aprdec"

[Setup]
AppId=bilimusic
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppMutex=bilimusic_app_mutex
DefaultDirName={localappdata}\Programs\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=..\build\artifacts
OutputBaseFilename=bilimusic-{#MyAppVersion}-windows-arm64-setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
UninstallDisplayIcon={app}\{#MyAppExeName}

[Languages]
; Name: "chinesesimp"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\build\windows\arm64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#MyAppName}}"; Flags: nowait postinstall skipifsilent
Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; Flags: nowait skipifnotsilent; Check: IsAppUpdate

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
function IsAppUpdate: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:BILIMUSICUPDATE|0}') = '1');
end;

function InitializeSetup: Boolean;
var
  Attempt: Integer;
begin
  Result := True;
  if not IsAppUpdate then Exit;
  for Attempt := 1 to 300 do
  begin
    if not CheckForMutexes('bilimusic_app_mutex') then Exit;
    Sleep(100);
  end;
  Result := False;
end;
