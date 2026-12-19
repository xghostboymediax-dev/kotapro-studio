#define MyAppName "KotaPro Studio"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "KotaPro"
#define MyAppExeName "KotaProStudio.exe"
#define MyAppURL "https://origin.cursor.com"

[Setup]
AppId={{8F3C2A71-6B14-4E9A-9C21-7A1E4B90D2F1}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
DefaultDirName={autopf}\KotaPro Studio
DefaultGroupName=KotaPro Studio
DisableDirPage=no
DisableProgramGroupPage=no
DisableWelcomePage=no
LicenseFile=..\assets\legal\eula.txt
AllowNoIcons=yes
OutputDir=..\dist
OutputBaseFilename=KotaPro-Studio-Setup-x64
Compression=lzma
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
WizardImageFile=windows-wizard\wizard.bmp
WizardSmallImageFile=windows-wizard\wizard-small.bmp
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName=KotaPro Studio
VersionInfoProductName=KotaPro Studio
VersionInfoCompany=KotaPro
MinVersion=10.0
UsePreviousAppDir=yes
UsePreviousGroup=yes
CloseApplications=force
RestartApplications=no
RestartIfNeededByRun=no
ChangesAssociations=yes
DirExistsWarning=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Messages]
WelcomeLabel1=Welcome to KotaPro Studio Setup
WelcomeLabel2=This wizard will install KotaPro Studio on your computer.%n%nYou will review the license agreement, choose the Program Files folder, and add shortcuts if you want them.%n%nDo not duplicate or share this installer.%n%nClick Next to continue.
LicenseLabel=License Agreement
LicenseLabel3=Please read the KotaPro license agreement. You must accept it to install KotaPro Studio.
LicenseAccepted=I accept the agreement
LicenseNotAccepted=I do not accept the agreement
FinishedHeadingLabel=KotaPro Studio is ready
FinishedLabel=Setup has installed KotaPro Studio. Click Finish to close this wizard.

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"
Name: "startmenu"; Description: "Create a Start menu shortcut"; GroupDescription: "Additional shortcuts:"
Name: "assoc_kdp"; Description: "Associate .kdp KotaPro documents"; GroupDescription: "File associations:"
Name: "assoc_psd"; Description: "Add KotaPro Studio to Open with for .psd files"; GroupDescription: "File associations:"

[InstallDelete]
; Wipe previous program binaries/assets in the install folder only.
; User documents, .kdp/.psd projects, and the Documents folder are never touched.
Type: filesandordirs; Name: "{app}\*"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\assets\legal\eula.txt"; DestDir: "{app}"; DestName: "EULA.txt"; Flags: ignoreversion

[Icons]
Name: "{group}\KotaPro Studio"; Filename: "{app}\{#MyAppExeName}"; Tasks: startmenu
Name: "{group}\Uninstall KotaPro Studio"; Filename: "{uninstallexe}"; Tasks: startmenu
Name: "{autodesktop}\KotaPro Studio"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Registry]
Root: HKA; Subkey: "Software\Classes\.kdp"; ValueType: string; ValueName: ""; ValueData: "KotaPro.Document"; Flags: uninsdeletevalue; Tasks: assoc_kdp
Root: HKA; Subkey: "Software\Classes\.kdp"; ValueType: string; ValueName: "Content Type"; ValueData: "image/x-kotapro-document"; Flags: uninsdeletevalue; Tasks: assoc_kdp
Root: HKA; Subkey: "Software\Classes\KotaPro.Document"; ValueType: string; ValueName: ""; ValueData: "KotaPro Document"; Flags: uninsdeletekey; Tasks: assoc_kdp
Root: HKA; Subkey: "Software\Classes\KotaPro.Document\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\{#MyAppExeName},0"; Tasks: assoc_kdp
Root: HKA; Subkey: "Software\Classes\KotaPro.Document\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#MyAppExeName}"" ""%1"""; Tasks: assoc_kdp
Root: HKA; Subkey: "Software\Classes\.psd\OpenWithProgids"; ValueType: string; ValueName: "KotaPro.Psd"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc_psd
Root: HKA; Subkey: "Software\Classes\KotaPro.Psd"; ValueType: string; ValueName: ""; ValueData: "Photoshop Document"; Flags: uninsdeletekey; Tasks: assoc_psd
Root: HKA; Subkey: "Software\Classes\KotaPro.Psd\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\{#MyAppExeName},0"; Tasks: assoc_psd
Root: HKA; Subkey: "Software\Classes\KotaPro.Psd\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#MyAppExeName}"" ""%1"""; Tasks: assoc_psd
Root: HKA; Subkey: "Software\Classes\Applications\{#MyAppExeName}\SupportedTypes"; ValueType: string; ValueName: ".kdp"; ValueData: ""; Tasks: assoc_kdp
Root: HKA; Subkey: "Software\Classes\Applications\{#MyAppExeName}\SupportedTypes"; ValueType: string; ValueName: ".psd"; ValueData: ""; Tasks: assoc_psd

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Open KotaPro Studio"; Flags: nowait postinstall skipifsilent

[Code]
procedure WipeLegacyInstallDir(const Dir: String);
begin
  if (Dir <> '') and DirExists(Dir) and (CompareText(Dir, ExpandConstant('{app}')) <> 0) then
  begin
    DelTree(Dir, True, True, True);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
  begin
    // Wipe old program files in the install folder only. User documents are never touched.
    WipeLegacyInstallDir(ExpandConstant('{localappdata}\Programs\KotaPro Studio'));
    WipeLegacyInstallDir(ExpandConstant('{localappdata}\KotaPro Studio'));
    if DirExists(ExpandConstant('{app}')) then
    begin
      DelTree(ExpandConstant('{app}\*'), True, True, True);
    end;
    DeleteFile(ExpandConstant('{autodesktop}\KotaPro Studio.lnk'));
    DeleteFile(ExpandConstant('{group}\KotaPro Studio.lnk'));
    DeleteFile(ExpandConstant('{group}\Uninstall KotaPro Studio.lnk'));
  end;
end;
