$env:PATH = "$env:PATH;D:\flutter\bin;D:\tools\git\cmd"
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   KHOI CHAY NASSOMUSIC WEB SERVER        " -ForegroundColor Yellow
Write-Host "   Dia chi: http://localhost:5000          " -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Start-Process "http://localhost:5000"
flutter run -d web-server --web-port=5000
