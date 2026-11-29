; InstaFind («بحث سريع») installer: Inno Setup 6 (free, https://jrsoftware.org/isinfo.php).
; build.yml's `installer` job compiles it once per CPU from the exes the
; smoke tests ran:
;   ISCC.exe /DAppVersion=1.2.0 /DArch=x64   /DExe=..\..\bahth.exe       packaging\installer\instafind.iss
;   ISCC.exe /DAppVersion=1.2.0 /DArch=x86   /DExe=..\..\bahth-x86.exe   packaging\installer\instafind.iss
;   ISCC.exe /DAppVersion=1.2.0 /DArch=arm64 /DExe=..\..\bahth-arm64.exe packaging\installer\instafind.iss
; giving InstaFind-Setup-<version>-<arch>.exe in packaging\installer\Output.
;
; Per user, no admin prompt: the program goes to
; %LOCALAPPDATA%\Programs\InstaFind\bahth.exe, the same place and name the
; app's own first-run move uses (src/relocate.rs), so the self-updater can
; still swap its exe there and an earlier moved copy is upgraded in place.
; Uninstalling removes the program and its shortcuts only: the index and
; settings (%LOCALAPPDATA%\BahthSari, HKCU\Software\BahthSari) stay.

#ifndef AppVersion
  #error Pass the version: /DAppVersion=X.Y.Z (Cargo.toml)
#endif
#ifndef Arch
  #define Arch "x64"
#endif
#ifndef Exe
  #error Pass the exe to package: /DExe=path\to\bahth.exe
#endif

[Setup]
; Never change the AppId: Windows and every later installer find this
; installation by it (one id for all three CPUs: they replace each other).
AppId={{E6E85EA3-3D1B-46E9-B552-FDB76DFC578E}
AppName=InstaFind
AppVersion={#AppVersion}
AppVerName=InstaFind {#AppVersion}
AppPublisher=FastKiwi
AppPublisherURL=https://fastkiwi.app/arabic-file-search/
AppSupportURL=https://github.com/sarmadiq9090-coder/arabic-file-search/issues
AppUpdatesURL=https://github.com/sarmadiq9090-coder/arabic-file-search/releases/latest
VersionInfoVersion={#AppVersion}
VersionInfoProductName=InstaFind
VersionInfoCompany=FastKiwi
VersionInfoDescription=InstaFind Setup
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\InstaFind
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\bahth.exe
UninstallDisplayName=InstaFind
SetupIconFile=..\..\assets\bahth.ico
OutputBaseFilename=InstaFind-Setup-{#AppVersion}-{#Arch}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ShowLanguageDialog=auto
LanguageDetectionMethod=uilanguage
; The running program holds this mutex (src/update.rs SINGLE_INSTANCE_MUTEX):
; setup and uninstall ask to close it first. CloseApplications closes it
; through the Restart Manager when bahth.exe is in use (the app answers
; WM_QUERYENDSESSION/WM_ENDSESSION by saving and leaving).
AppMutex=Local\BahthSari.SingleInstance
CloseApplications=yes
RestartApplications=no
#if Arch == "x64"
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#elif Arch == "arm64"
ArchitecturesAllowed=arm64
ArchitecturesInstallIn64BitMode=arm64
#endif

[Languages]
Name: "ar"; MessagesFile: "compiler:Languages\Arabic.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
; The shortcut names the app itself uses (src/ui/mod.rs TITLE / TITLE_EN).
ar.ShortcutName=بحث سريع
en.ShortcutName=InstaFind

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[InstallDelete]
; A copy moved by the app may have shortcuts named in its other language:
; replaced by the ones below, so there are never two.
Type: files; Name: "{userprograms}\InstaFind.lnk"
Type: files; Name: "{userprograms}\بحث سريع.lnk"
Type: files; Name: "{userdesktop}\InstaFind.lnk"; Tasks: desktopicon
Type: files; Name: "{userdesktop}\بحث سريع.lnk"; Tasks: desktopicon

[Files]
; Every CPU's exe is installed as bahth.exe (relocate::EXE_NAME); the
; updater picks its release asset by the CPU it was built for, not by name.
Source: "{#Exe}"; DestDir: "{app}"; DestName: "bahth.exe"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\{cm:ShortcutName}"; Filename: "{app}\bahth.exe"
Name: "{userdesktop}\{cm:ShortcutName}"; Filename: "{app}\bahth.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\bahth.exe"; Description: "{cm:LaunchProgram,{cm:ShortcutName}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Left by the self-updater (bahth.exe.old/.new) and its write test, and
; shortcuts the app made itself (either language). Never user data.
Type: files; Name: "{app}\bahth.exe.old"
Type: files; Name: "{app}\bahth.exe.new"
Type: files; Name: "{app}\bahth.write-test.*"
Type: files; Name: "{userprograms}\InstaFind.lnk"
Type: files; Name: "{userprograms}\بحث سريع.lnk"
Type: files; Name: "{userdesktop}\InstaFind.lnk"
Type: files; Name: "{userdesktop}\بحث سريع.lnk"

[Code]
const
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  ApprovedKey = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run';
  RunValue = 'BahthSari';

{ "Start with Windows" (src/ui/autostart.rs) would point at a removed exe:
  remove it, but only when it starts this installation's copy. }
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Cmd: String;
begin
  if CurUninstallStep = usPostUninstall then
    if RegQueryStringValue(HKCU, RunKey, RunValue, Cmd) then
      if Pos(Lowercase(ExpandConstant('{app}\bahth.exe')), Lowercase(Cmd)) > 0 then
      begin
        RegDeleteValue(HKCU, RunKey, RunValue);
        RegDeleteValue(HKCU, ApprovedKey, RunValue);
      end;
end;
