# setup-fas4-complete.ps1
# Komplett installation av RFP-extractor (Fas 4)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Fas 4: Bygg RFP-extractor (AI som läser förfrågningar)" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Steg 0: Kontrollera att vi är i rätt mapp
Write-Host "[0/6] Kontrollerar projektmapp..." -ForegroundColor Yellow

if (-not (Test-Path "package.json")) {
    Write-Host "❌ Ingen package.json hittades!" -ForegroundColor Red
    Write-Host ""
    Write-Host "📁 Gå till rätt mapp och kör igen:" -ForegroundColor Yellow
    Write-Host "   cd D:\ai-proposal-system\proposales-ai" -ForegroundColor White
    exit 1
}

Write-Host "✅ Rätt mapp: $(Get-Location)" -ForegroundColor Green
Write-Host ""

# Steg 1: Förklara vad som ska hända
Write-Host "[1/6] VAD HÄNDER I FAS 4?" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "📌 Vi bygger en AI som kan läsa en förfrågan (RFP) och extrahera:"
Write-Host ""
Write-Host "   Exempel på RFP:"
Write-Host "   'We need a meeting room for 12 people on May 15th. Budget 2000 EUR.'"
Write-Host ""
Write-Host "   AI:n extraherar:"
Write-Host "   📅 Datum: May 15th"
Write-Host "   👥 Antal gäster: 12"
Write-Host "   💰 Budget: 2000 EUR"
Write-Host "   🏷️ Eventtyp: meeting"
Write-Host ""
Write-Host "✅ Detta gör att vi automatiskt kan förstå vad kunden vill ha!"
Write-Host ""

Read-Host "Tryck ENTER för att fortsätta"

# Steg 2: Kontrollera GROQ_API_KEY
Write-Host ""
Write-Host "[2/6] Kontrollerar GROQ_API_KEY..." -ForegroundColor Yellow

$envFile = ".env.local"
$groqKey = ""
if (Test-Path $envFile) {
    $envContent = Get-Content $envFile -Raw
    if ($envContent -match 'GROQ_API_KEY=(.+)') {
        $groqKey = $matches[1].Trim()
        Write-Host "✅ GROQ_API_KEY finns i .env.local" -ForegroundColor Green
    }
}

if (-not $groqKey) {
    Write-Host ""
    Write-Host "❌ GROQ_API_KEY saknas!" -ForegroundColor Red
    Write-Host ""
    Write-Host "📌 Så här får du en GRATIS API-nyckel:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "   1. Öppna webbläsaren och gå till: https://console.groq.com" -ForegroundColor White
    Write-Host "   2. Klicka på 'Sign up' (registrera dig gratis)" -ForegroundColor White
    Write-Host "   3. Välj 'Continue with Google' eller använd e-post" -ForegroundColor White
    Write-Host "   4. Efter inloggning, klicka på 'API Keys' i menyn" -ForegroundColor White
    Write-Host "   5. Klicka på 'Create API Key'" -ForegroundColor White
    Write-Host "   6. Ge nyckeln ett namn (t.ex. 'proposales-ai')" -ForegroundColor White
    Write-Host "   7. Kopiera nyckeln (börjar med 'gsk_')" -ForegroundColor White
    Write-Host ""
    Write-Host "📝 Klistra in din GROQ_API_KEY nedan:" -ForegroundColor Cyan
    $groqKey = Read-Host "GROQ_API_KEY"
    
    # Spara till .env.local
    if (Test-Path $envFile) {
        Add-Content -Path $envFile -Value "`nGROQ_API_KEY=$groqKey" -Encoding utf8
    } else {
        "GROQ_API_KEY=$groqKey" | Out-File -FilePath $envFile -Encoding utf8
    }
    Write-Host "✅ GROQ_API_KEY sparad i .env.local" -ForegroundColor Green
}

# Steg 3: Installera Groq SDK
Write-Host ""
Write-Host "[3/6] Installerar Groq SDK..." -ForegroundColor Yellow
npm install groq-sdk
Write-Host "✅ Groq SDK installerat!" -ForegroundColor Green

# Steg 4: Skapa API route för extract
Write-Host ""
Write-Host "[4/6] Skapar API route för RFP-extraction..." -ForegroundColor Yellow

New-Item -ItemType Directory -Force -Path "app/api/extract" | Out-Null

$extractContent = @'
import { NextRequest, NextResponse } from 'next/server';
import Groq from 'groq-sdk';

const groq = new Groq({
  apiKey: process.env.GROQ_API_KEY || '',
});

export async function POST(request: NextRequest) {
  try {
    const { rfpText } = await request.json();

    if (!rfpText) {
      return NextResponse.json({ error: "RFP text is required" }, { status: 400 });
    }

    const prompt = `
Du är en assistent som extraherar information från förfrågningar (RFP) för event.

Extrahera följande från texten:
1. dates: datum för eventet (skriv som "start - slut" eller "ett datum")
2. guestCount: antal gäster (siffra)
3. eventType: typ av event (meeting, conference, wedding, etc.)
4. budgetRange: min och max budget (om angivet)
5. specialRequests: lista med specialkrav (t.ex. lunch, projektor, WiFi)

Returnera ENDAST JSON i detta format:
{
  "dates": "sträng eller null",
  "guestCount": siffra eller null,
  "eventType": "sträng",
  "budgetRange": { "min": siffra, "max": siffra } eller null,
  "specialRequests": ["sträng1", "sträng2"]
}

RFP Text:
${rfpText}
`;

    const completion = await groq.chat.completions.create({
      messages: [{ role: "user", content: prompt }],
      model: "llama-3.3-70b-versatile",
      temperature: 0.1,
    });

    const responseText = completion.choices[0]?.message?.content || "{}";
    let cleanJson = responseText.replace(/```json\n?/g, '').replace(/```\n?/g, '');
    let result;
    try {
      result = JSON.parse(cleanJson);
    } catch {
      const jsonMatch = cleanJson.match(/\{[\s\S]*\}/);
      if (jsonMatch) {
        result = JSON.parse(jsonMatch[0]);
      } else {
        throw new Error("Kunde inte tolka JSON");
      }
    }

    return NextResponse.json(result);
  } catch (error) {
    console.error("Extract error:", error);
    return NextResponse.json({ error: "Extraction failed" }, { status: 500 });
  }
}
'@

$extractContent | Out-File -FilePath "app/api/extract/route.ts" -Encoding utf8
Write-Host "  ✅ app/api/extract/route.ts skapad" -ForegroundColor Green

# Steg 5: Förklara hur man testar
Write-Host ""
Write-Host "[5/6] TESTNING - Så här testar du RFP-extractorn" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "📋 Steg för att testa:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1️⃣  Starta om servern (i Terminal 2):" -ForegroundColor White
Write-Host "    npm run dev" -ForegroundColor Gray
Write-Host ""
Write-Host "2️⃣  I Terminal 1, kör detta kommando:" -ForegroundColor White
Write-Host '    $body = @{ rfpText = "We need a meeting room for 12 people on May 15th. Budget 2000 EUR." } | ConvertTo-Json' -ForegroundColor Gray
Write-Host '    Invoke-RestMethod -Uri "http://localhost:3000/api/extract" -Method POST -Body $body -ContentType "application/json"' -ForegroundColor Gray
Write-Host ""
Write-Host "3️⃣  Förväntat svar:" -ForegroundColor White
Write-Host '    { "dates": "May 15th", "guestCount": 12, "eventType": "meeting", "budgetRange": { "min": 2000, "max": 2000 }, "specialRequests": [] }' -ForegroundColor Green
Write-Host ""

Read-Host "Tryck ENTER när du har läst instruktionerna"

# Steg 6: Starta om servern automatiskt (om möjligt)
Write-Host ""
Write-Host "[6/6] Startar om servern..." -ForegroundColor Yellow

# Försök stoppa befintlig server
Get-Process node -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "✅ Fas 4 är KLAR!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "📋 Starta servern manuellt i en NY terminal:" -ForegroundColor Yellow
Write-Host "   cd D:\ai-proposal-system\proposales-ai" -ForegroundColor White
Write-Host "   npm run dev" -ForegroundColor White
Write-Host ""
Write-Host "📋 I DEN HÄR terminalen, testa RFP-extractorn:" -ForegroundColor Yellow
Write-Host '   $body = @{ rfpText = "We need a meeting room for 12 people on May 15th. Budget 2000 EUR." } | ConvertTo-Json' -ForegroundColor White
Write-Host '   Invoke-RestMethod -Uri "http://localhost:3000/api/extract" -Method POST -Body $body -ContentType "application/json"' -ForegroundColor White
Write-Host ""
Write-Host "📋 Förväntat svar:" -ForegroundColor Green
Write-Host '   { "dates": "May 15th", "guestCount": 12, "eventType": "meeting", "budgetRange": { "min": 2000, "max": 2000 }, "specialRequests": [] }' -ForegroundColor White
Write-Host ""
Write-Host "Nästa steg: Fas 5 - Bygg Planeringsagenten" -ForegroundColor Cyan