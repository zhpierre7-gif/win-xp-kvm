[Data]
AutoPartition=1
MsDosInitiated="0"
UnattendedInstall="Yes"

[Unattended]
UnattendMode=FullUnattended
OemSkipEula=Yes
OemPreinstall=No
TargetPath=\WINDOWS
Repartition=Yes
FileSystem=ConvertNTFS
WaitForReboot=No
DriverSigningPolicy=Ignore

[GuiUnattended]
AdminPassword=@ADMIN_PASSWORD@
EncryptedAdminPassword=No
AutoLogon=Yes
AutoLogonCount=3
OEMSkipRegional=1
OemSkipWelcome=1
TimeZone=065

[UserData]
ProductKey=@PRODUCT_KEY@
FullName="@USER_NAME@"
OrgName=""
ComputerName=@COMPUTER_NAME@

[Display]
BitsPerPel=32
XResolution=@XRES@
YResolution=@YRES@
VRefresh=60

[RegionalSettings]
LanguageGroup=1
Language=00000416
SystemLocale=00000416
UserLocale=00000416
InputLocale=0409:00000409

[Identification]
JoinWorkgroup=WORKGROUP

[Networking]
InstallDefaultComponents=Yes

[GuiRunOnce]
Command0="cmd /c for %d in (C D E F G H) do if exist %d:\ff.exe start /wait %d:\ff.exe -ms"
Command1="cmd /c for %d in (C D E F G H) do if exist %d:\spice.exe start /wait %d:\spice.exe /S"
Command2="cmd /c shutdown -r -t 15"
