@echo off
rem Tao lich chay giu-dang-nhap.ps1 moi 10 phut (chay khi nguoi dung dang dang nhap Windows)
set SCRIPT=%~dp0giu-dang-nhap.ps1
schtasks /Create /F /TN "GiuDangNhapQLVB" /SC MINUTE /MO 10 /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"%SCRIPT%\"" /IT
if %errorlevel%==0 (echo Da tao lich "GiuDangNhapQLVB" chay moi 10 phut.) else (echo Tao lich that bai.)
pause
