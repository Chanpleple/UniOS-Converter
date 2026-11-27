Unicode true
Name "UniOS Converter"
OutFile "UniOS-Setup.exe"
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\UniOS Converter"
ShowInstDetails show

!include "MUI2.nsh"
!include "LogicLib.nsh"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Var Options

Section "Install converter scripts" Base
    SectionIn RO
    SetOutPath "$INSTDIR"
    File "Install-UniOS.ps1"
    File "Convert-UniOS.ps1"
    File "unios-fastfetch.jsonc"
    File "README.md"
    StrCpy $Options ""
SectionEnd

Section /o "Clear old user temporary files" Temp
    StrCpy $Options "$Options -CleanTemp"
SectionEnd

Section /o "Uninstall optional bundled apps" Extras
    StrCpy $Options "$Options -RemoveExtras"
SectionEnd

Section /o "Turn off advertising ID and tailored experiences" Privacy
    StrCpy $Options "$Options -Privacy"
SectionEnd

Section /o "Install MSYS2 Bash and GNU tools" LinuxTools
    StrCpy $Options "$Options -LinuxTools"
SectionEnd

Section /o "Install Fastfetch" Fastfetch
    StrCpy $Options "$Options -Fastfetch"
SectionEnd

Section "-Apply selected options"
    ${If} $Options != ""
        ClearErrors
        ExecWait '"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy RemoteSigned -File "$INSTDIR\Convert-UniOS.ps1" -Apply $Options' $0
        ${If} ${Errors}
        ${OrIf} $0 != 0
            MessageBox MB_ICONEXCLAMATION "Some selected actions failed. Run Convert-UniOS.ps1 in Windows PowerShell to see the details."
            SetErrorLevel 1
            Abort
        ${EndIf}
    ${EndIf}
SectionEnd
