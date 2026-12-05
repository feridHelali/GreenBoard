; Installateur GreenBoard (Inno Setup 6)
; Construit par installer\build-installer.ps1, qui publie d'abord l'application dans installer\publish\.
; Installation par utilisateur, sans droits administrateur (l'utilisateur peut choisir « pour tous »).

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#define AppName "GreenBoard"
#define AppExe "GreenBoard.exe"
#define ProgId "GreenBoard.Tableau"

[Setup]
; Identifiant fixe : NE PAS CHANGER (sert aux mises à jour et à la désinstallation)
AppId={{8C3D6E2A-5B1F-4C7A-9E0D-3F2A1B6C4D57}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Alfa Computers Apps
AppPublisherURL=https://github.com/feridHelali/GreenBoard
AppSupportURL=https://github.com/feridHelali/GreenBoard/issues
AppUpdatesURL=https://github.com/feridHelali/GreenBoard/releases
AppContact=Ferid HELALI
AppCopyright=© 2026 Ferid HELALI — Alfa Computers Apps
AppComments=Tableau blanc infini pour l'enseignement — par Ferid HELALI + Claude Code
VersionInfoVersion={#AppVersion}
VersionInfoCompany=Alfa Computers Apps
VersionInfoDescription=Installateur de GreenBoard
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
SetupIconFile=..\src\InfiniteCanvas.App\Assets\GreenBoard.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
WizardStyle=modern
ChangesAssociations=yes
; Ferme GreenBoard s'il est ouvert pendant une mise à jour (et le relance ensuite)
CloseApplications=yes
RestartApplications=yes
Compression=lzma2/ultra64
SolidCompression=yes
OutputDir=..\dist
OutputBaseFilename=GreenBoard-Setup-{#AppVersion}

[Languages]
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
fr.CompMain=GreenBoard (application)
en.CompMain=GreenBoard (application)
fr.CompMcp=Serveur MCP pour assistants IA (Claude…) — avancé
en.CompMcp=MCP server for AI assistants (Claude…) — advanced
fr.TaskAssoc=Ouvrir les fichiers .gboard avec GreenBoard
en.TaskAssoc=Open .gboard files with GreenBoard
fr.FileTypeName=Tableau GreenBoard
en.FileTypeName=GreenBoard board
fr.McpReadme=Configuration du serveur MCP
en.McpReadme=MCP server setup
fr.LicencePage=Numéro de série GreenBoard
en.LicencePage=GreenBoard serial number
fr.LicencePageDesc=Entrez votre numéro de série pour activer GreenBoard. Sans numéro, une version d'essai de 30 jours est activée.
en.LicencePageDesc=Enter your serial number to activate GreenBoard. Without one, a 30-day trial is enabled.
fr.LicenceLabel=Numéro de série :
en.LicenceLabel=Serial number:
fr.LicenceHint=Format : GB-XXXXX-XXXXX-XXXXX-XXXXX (tirets facultatifs)
en.LicenceHint=Format: GB-XXXXX-XXXXX-XXXXX-XXXXX (dashes optional)
fr.LicenceInvalid=Numéro de série non reconnu. Vérifiez la saisie, ou laissez le champ vide pour l'essai de 30 jours.
en.LicenceInvalid=Serial number not recognised. Check it, or leave the field empty for the 30-day trial.
fr.LicenceSkip=Passer (mode démo 30 jours)
en.LicenceSkip=Skip (30-day trial mode)

[Types]
Name: "standard"; Description: "Standard"
Name: "full"; Description: "Complète (avec le serveur MCP)"
Name: "custom"; Description: "Personnalisée"; Flags: iscustom

[Components]
Name: "main"; Description: "{cm:CompMain}"; Types: standard full custom; Flags: fixed
Name: "mcp"; Description: "{cm:CompMcp}"; Types: full

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "assoc"; Description: "{cm:TaskAssoc}"; GroupDescription: "{cm:AssocFileExtension,{#AppName},.gboard}"

[Files]
Source: "publish\app\*"; DestDir: "{app}"; Components: main; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "publish\mcp\*"; DestDir: "{app}\mcp"; Components: mcp; Flags: ignoreversion recursesubdirs createallsubdirs
; Empreintes des numéros de série, lues par la page de licence (jamais installées)
Source: "..\src\InfiniteCanvas.App\Licensing\serials.sha256"; Flags: dontcopy

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon
Name: "{autoprograms}\{#AppName} - {cm:McpReadme}"; Filename: "{app}\mcp\LISEZ-MOI-MCP.txt"; Components: mcp

[Registry]
; Association .gboard (HKA = utilisateur courant ou machine selon le mode d'installation)
Root: HKA; Subkey: "Software\Classes\.gboard"; ValueType: string; ValueName: ""; ValueData: "{#ProgId}"; Flags: uninsdeletevalue; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\.gboard\OpenWithProgids"; ValueType: string; ValueName: "{#ProgId}"; ValueData: ""; Flags: uninsdeletevalue; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\{#ProgId}"; ValueType: string; ValueName: ""; ValueData: "{cm:FileTypeName}"; Flags: uninsdeletekey; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\{#ProgId}\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\{#AppExe},0"; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\{#ProgId}\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#AppExe}"" ""%1"""; Tasks: assoc
Root: HKA; Subkey: "Software\Classes\Applications\{#AppExe}\SupportedTypes"; ValueType: string; ValueName: ".gboard"; ValueData: ""; Flags: uninsdeletekey

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[Code]
// Numéros de série : mêmes règles que SerialKey (LicenseManager.cs) et tools\generate-serials.ps1.
// Seules les empreintes SHA-256 sont embarquées (serials.sha256) : rien ici ne permet de fabriquer un numéro.
const
  SerialAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  SerialHashPrefix = 'GreenBoard.serial.v1:';
  LicenceAppData = 'GreenBoard';
  LicenceFileName = 'licence.json';

var
  LicWizardPage: TWizardPage;
  LicenceEdit: TEdit;
  LicenceSkipButton: TButton;
  SerialHashes: TArrayOfString;
  ValidSerial: String;

// Renvoie les 20 caractères normalisés (sans tirets ni « GB », I/L → 1, O → 0) ou '' si ce n'est pas un numéro.
function NormalizeSerial(const Input: String): String;
var
  S, R: String;
  i: Integer;
  C: Char;
begin
  Result := '';
  S := Uppercase(Input);
  StringChangeEx(S, '-', '', True);
  StringChangeEx(S, ' ', '', True);
  if (Length(S) = 22) and (Copy(S, 1, 2) = 'GB') then S := Copy(S, 3, 20);
  if Length(S) <> 20 then Exit;
  R := '';
  for i := 1 to 20 do
  begin
    C := S[i];
    if (C = 'I') or (C = 'L') then C := '1';
    if C = 'O' then C := '0';
    if Pos(C, SerialAlphabet) = 0 then Exit;
    R := R + C;
  end;
  Result := R;
end;

function FormatSerial(const N: String): String;
begin
  Result := 'GB-' + Copy(N, 1, 5) + '-' + Copy(N, 6, 5) + '-' + Copy(N, 11, 5) + '-' + Copy(N, 16, 5);
end;

function IsKnownSerial(const N: String): Boolean;
var
  H: String;
  i: Integer;
begin
  Result := False;
  if N = '' then Exit;
  H := Lowercase(GetSHA256OfString(SerialHashPrefix + N));
  for i := 0 to GetArrayLength(SerialHashes) - 1 do
    if Trim(SerialHashes[i]) = H then
    begin
      Result := True;
      Exit;
    end;
end;

function LicenceDir: String;
begin
  Result := AddBackslash(ExpandConstant('{userappdata}')) + LicenceAppData;
end;

// Même forme que LicenseManager.LicenceData : l'application la relit telle quelle.
procedure SaveLicenceKey(const Formatted: String);
var
  Json: String;
begin
  ForceDirectories(LicenceDir);
  Json := '{' + #13#10 +
          '  "Key": "' + Formatted + '",' + #13#10 +
          '  "ActivatedAt": null,' + #13#10 +
          '  "FirstRun": null' + #13#10 +
          '}';
  SaveStringToFile(AddBackslash(LicenceDir) + LicenceFileName, Json, False);
end;

procedure LicenceSkipClick(Sender: TObject);
begin
  LicenceEdit.Text := '';
  WizardForm.NextButton.OnClick(WizardForm.NextButton);
end;

procedure InitializeWizard();
begin
  ExtractTemporaryFile('serials.sha256');
  LoadStringsFromFile(ExpandConstant('{tmp}\serials.sha256'), SerialHashes);

  LicWizardPage := CreateCustomPage(wpWelcome, CustomMessage('LicencePage'), CustomMessage('LicencePageDesc'));

  with TLabel.Create(WizardForm) do
  begin
    Parent := LicWizardPage.Surface;
    Left := ScaleX(0);
    Top := ScaleY(40);
    Caption := CustomMessage('LicenceLabel');
  end;

  LicenceEdit := TEdit.Create(WizardForm);
  LicenceEdit.Parent := LicWizardPage.Surface;
  LicenceEdit.Left := ScaleX(0);
  LicenceEdit.Top := ScaleY(60);
  LicenceEdit.Width := ScaleX(300);
  LicenceEdit.MaxLength := 32;
  LicenceEdit.CharCase := ecUpperCase;

  with TLabel.Create(WizardForm) do
  begin
    Parent := LicWizardPage.Surface;
    Left := ScaleX(0);
    Top := ScaleY(90);
    Caption := CustomMessage('LicenceHint');
    Font.Color := clGrayText;
  end;

  LicenceSkipButton := TButton.Create(WizardForm);
  LicenceSkipButton.Parent := LicWizardPage.Surface;
  LicenceSkipButton.Left := ScaleX(0);
  LicenceSkipButton.Top := ScaleY(130);
  LicenceSkipButton.Width := ScaleX(220);
  LicenceSkipButton.Height := ScaleY(26);
  LicenceSkipButton.Caption := CustomMessage('LicenceSkip');
  LicenceSkipButton.OnClick := @LicenceSkipClick;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  N: String;
begin
  Result := True;
  if CurPageID = LicWizardPage.ID then
  begin
    ValidSerial := '';
    if Trim(LicenceEdit.Text) = '' then Exit; // pas de numéro → essai de 30 jours
    N := NormalizeSerial(LicenceEdit.Text);
    if not IsKnownSerial(N) then
    begin
      MsgBox(CustomMessage('LicenceInvalid'), mbError, MB_OK);
      Result := False;
      Exit;
    end;
    ValidSerial := FormatSerial(N);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Exe, Json, Text: String;
begin
  if (CurStep = ssPostInstall) then
  begin
    // Numéro vérifié sur la page de licence : l'enregistrer pour l'application
    if ValidSerial <> '' then
      SaveLicenceKey(ValidSerial);

    if WizardIsComponentSelected('mcp') then
    begin
      Exe := ExpandConstant('{app}\mcp\InfiniteCanvas.Mcp.exe');
      StringChangeEx(Exe, '\', '\\', True);
      Json := '{' + #13#10 +
              '  "mcpServers": {' + #13#10 +
              '    "greenboard": { "command": "' + Exe + '" }' + #13#10 +
              '  }' + #13#10 +
              '}';
      Text :=
        'Serveur MCP GreenBoard' + #13#10 +
        '======================' + #13#10 + #13#10 +
        'Permet à un assistant IA (Claude Desktop, Claude Code…) de dessiner des illustrations' + #13#10 +
        'pédagogiques directement sur le tableau GreenBoard ouvert.' + #13#10 + #13#10 +
        'Claude Desktop : Paramètres > Développeur > Modifier la configuration, puis ajoutez :' + #13#10 + #13#10 +
        Json + #13#10 + #13#10 +
        'Claude Code : claude mcp add greenboard -- "' + ExpandConstant('{app}\mcp\InfiniteCanvas.Mcp.exe') + '"' + #13#10 + #13#10 +
        'OpenCode (gratuit) : opencode mcp add greenboard --global -- "' + ExpandConstant('{app}\mcp\InfiniteCanvas.Mcp.exe') + '"' + #13#10 +
        '  ou, dans %USERPROFILE%\.config\opencode\opencode.json (format OpenCode 2.x) :' + #13#10 +
        '  "mcp": { "servers": { "greenboard": { "type": "local", "command": ["' + Exe + '"], "enabled": true } } }' + #13#10 + #13#10 +
        'Autres assistants MCP (Codex, Antigravity, Cursor, VS Code, Continue…) : serveur stdio, commande ci-dessus, sans argument.' + #13#10 +
        'Mode d''emploi détaillé et 10 demandes types : GreenBoard > Aide (F1) > Assistant IA.' + #13#10 + #13#10 +
        'Gardez GreenBoard ouvert pendant que vous demandez une illustration.' + #13#10;
      SaveStringToFile(ExpandConstant('{app}\mcp\LISEZ-MOI-MCP.txt'), Text, False);
    end;
  end;
end;

[UninstallDelete]
; Supprimer le dossier MCP complet (fichiers et sous-dossiers)
Type: filesandordirs; Name: "{app}\mcp"
; Note : licence.json est conservé dans %APPDATA%\GreenBoard\ pour que la clé
; soit retrouvée automatiquement lors d'une réinstallation.

