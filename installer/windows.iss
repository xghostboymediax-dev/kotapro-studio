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
CloseApplications=yes
RestartIfNeededByRun=no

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
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: checked
Name: "startmenu"; Description: "Create a Start menu shortcut"; GroupDescription: "Additional shortcuts:"; Flags: checked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\assets\legal\eula.txt"; DestDir: "{app}"; DestName: "EULA.txt"; Flags: ignoreversion

[Icons]
Name: "{group}\KotaPro Studio"; Filename: "{app}\{#MyAppExeName}"; Tasks: startmenu
Name: "{group}\Uninstall KotaPro Studio"; Filename: "{uninstallexe}"; Tasks: startmenu
Name: "{autodesktop}\KotaPro Studio"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Open KotaPro Studio"; Flags: nowait postinstall skipifsilent
