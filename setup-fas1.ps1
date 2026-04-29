# setup-fas1.ps1
# Automatisk installation och konfiguration för AI Proposal System - Fas 1

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "🚀 FAS 1: Automatisk installation" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Detta skript kommer att:" -ForegroundColor Yellow
Write-Host "  1. Kontrollera Node.js installation" -ForegroundColor White
Write-Host "  2. Skapa Next.js-projekt" -ForegroundColor White
Write-Host "  3. Installera nödvändiga bibliotek" -ForegroundColor White
Write-Host "  4. Fråga efter API-nycklar" -ForegroundColor White
Write-Host "  5. Skapa .env.local med dina nycklar" -ForegroundColor White
Write-Host "  6. Starta servern" -ForegroundColor White
Write-Host ""

# Steg 1: Kontrollera Node.js
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "[1/6] Kontrollerar Node.js..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

try {
    $nodeVersion = node -v
    Write-Host "✅ Node.js är installerat: $nodeVersion" -ForegroundColor Green
} catch {
    Write-Host "❌ Node.js är INTE installerat!" -ForegroundColor Red
    Write-Host ""
    Write-Host "📥 Ladda ner Node.js från: https://nodejs.org" -ForegroundColor Cyan
    Write-Host "   Välj LTS-versionen (rekommenderas för de flesta användare)" -ForegroundColor White
    Write-Host ""
    Write-Host "Efter installation, starta om PowerShell och kör skriptet igen." -ForegroundColor Yellow
    exit 1
}

# Steg 2: Skapa projekt (om det inte finns)
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "[2/6] Skapar Next.js-projekt..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

$projectName = "proposales-ai"
if (Test-Path $projectName) {
    Write-Host "⚠️ Projektmappen '$projectName' finns redan." -ForegroundColor Yellow
    $choice = Read-Host "Vill du använda befintlig mapp? (J/N)"
    if ($choice -ne "J") {
        Write-Host "Avbryter." -ForegroundColor Red
        exit 0
    }
} else {
    Write-Host "Skapar nytt Next.js-projekt: $projectName..." -ForegroundColor Yellow
    npx create-next-app@latest $projectName --typescript --tailwind --app --no-eslint --no-src-dir
    Write-Host "✅ Projekt skapat!" -ForegroundColor Green
}

# Gå in i projektmappen
Set-Location $projectName
Write-Host "✅ Gick in i mappen: $(Get-Location)" -ForegroundColor Green

# Steg 3: Installera bibliotek
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "[3/6] Installerar nödvändiga bibliotek..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

$packages = @(
    "groq-sdk",
    "@huggingface/transformers",
    "vectra",
    "localforage",
    "dotenv"
)

foreach ($pkg in $packages) {
    Write-Host "📦 Installerar $pkg..." -ForegroundColor Yellow
    npm install $pkg --silent
    Write-Host "   ✅ $pkg installerat" -ForegroundColor Green
}

Write-Host "✅ Alla bibliotek installerade!" -ForegroundColor Green

# Steg 4: Fråga efter API-nycklar
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "[4/6] Ange API-nycklar" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "📌 Groq API-nyckel (gratis LLM)" -ForegroundColor Cyan
Write-Host "   Så här får du en nyckel:" -ForegroundColor White
Write-Host "   1. Gå till https://console.groq.com" -ForegroundColor White
Write-Host "   2. Registrera dig (gratis)" -ForegroundColor White
Write-Host "   3. Gå till 'API Keys' → 'Create API Key'" -ForegroundColor White
Write-Host "   4. Kopiera nyckeln (börjar med 'gsk_')" -ForegroundColor White
Write-Host ""
$groqKey = Read-Host "🔑 Klistra in din Groq API-nyckel"

Write-Host ""
Write-Host "📌 Proposales API-nyckel (för offerter)" -ForegroundColor Cyan
Write-Host "   Så här får du en nyckel (EXTRA - valfritt):" -ForegroundColor White
Write-Host "   1. Gå till https://proposales.com" -ForegroundColor White
Write-Host "   2. Registrera dig (gratis)" -ForegroundColor White
Write-Host "   3. Gå till Settings → Profile → längst ner" -ForegroundColor White
Write-Host "   4. Kopiera API-nyckeln (börjar med 'ps.')" -ForegroundColor White
Write-Host ""
$proposalesKey = Read-Host "🔑 Klistra in din Proposales API-nyckel (eller lämna tom för demo)"

Write-Host ""
Write-Host "📌 Proposales Company ID" -ForegroundColor Cyan
Write-Host "   Så här hittar du det:" -ForegroundColor White
Write-Host "   Kör i terminalen: curl -X GET 'https://api.proposales.com/v3/companies' -H 'Authorization: Bearer DIN_NYCKEL'" -ForegroundColor White
Write-Host "   Svaret innehåller 'id' (siffra)" -ForegroundColor White
Write-Host ""
$companyId = Read-Host "🔑 Ange ditt Company ID (siffra, eller lämna tom)"

# Steg 5: Skapa .env.local
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "[5/6] Skapar .env.local..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

$envContent = @"
# API-nycklar för AI Proposal System
# Detta är en lokal fil – ladda ALDRIG upp den till GitHub!

GROQ_API_KEY=$groqKey
"@

if ($proposalesKey) {
    $envContent += "`nPROPOSALES_API_KEY=$proposalesKey"
}
if ($companyId) {
    $envContent += "`nPROPOSALES_COMPANY_ID=$companyId"
}

$envContent += @"

# För lokal utveckling
NEXT_PUBLIC_APP_URL=http://localhost:3000
"@

$envContent | Out-File -FilePath ".env.local" -Encoding utf8
Write-Host "✅ .env.local skapad!" -ForegroundColor Green
Write-Host "⚠️ OBS: Denna fil är hemlig – ladda ALDRIG upp den till GitHub!" -ForegroundColor Yellow

# Steg 6: Skapa .gitignore
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "[6/6] Skapar .gitignore..." -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan

$gitignoreContent = @'
# Dependencies
node_modules/
.pnp/
.pnp.js

# Next.js
.next/
out/
build/
dist/

# Environment variables (HEMLIGA!)
.env
.env.local
.env.*.local
.env.production
.env.development

# IDE
.vscode/
.idea/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Logs
*.log
npm-debug.log*
yarn-debug.log*
yarn-error.log*

# PowerShell scripts (installation only)
*.ps1

# Vector database (local only)
vectra-index/
lancedb/

# Build caches
.cache/
.parcel-cache/

# Misc
*.pem
*.cert
.vercel
README.md.backup
'@

$gitignoreContent | Out-File -FilePath ".gitignore" -Encoding utf8
Write-Host "✅ .gitignore skapad!" -ForegroundColor Green
Write-Host "   (Skyddar dina hemligheter från att pushas till GitHub)" -ForegroundColor Yellow

# Starta servern
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "🚀 STARTAR SERVERN..." -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Öppna din webbläsare på: http://localhost:3000" -ForegroundColor Yellow
Write-Host ""
Write-Host "Tryck CTRL+C för att stoppa servern när du är klar." -ForegroundColor White
Write-Host ""

npm run dev