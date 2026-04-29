# setup-planner-fas5.ps1
# Bygger planeringsagenten

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Fas 5: Bygg Planeringsagenten" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Kontrollera att vi är i rätt mapp
if (-not (Test-Path "package.json")) {
    Write-Host "❌ Kör skriptet i mappen där package.json finns!" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Rätt mapp: $(Get-Location)" -ForegroundColor Green
Write-Host ""

# Steg 1: Förklara vad som händer
Write-Host "[1/4] VAD HÄNDER I FAS 5?" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "📌 Vi kombinerar RFP-extractor + sökmotor + AI för att skapa en plan:"
Write-Host ""
Write-Host "   1. RFP-extractor förstår vad kunden vill ha"
Write-Host "   2. Sökmotorn hittar relevanta produkter"
Write-Host "   3. AI:n väljer produkter och bestämmer ordning"
Write-Host ""
Write-Host "✅ Resultatet är en färdig plan för offerten!"
Write-Host ""

Read-Host "Tryck ENTER för att fortsätta"

# Steg 2: Skapa API route för planering
Write-Host ""
Write-Host "[2/4] Skapar API route för planering..." -ForegroundColor Yellow

New-Item -ItemType Directory -Force -Path "app/api/plan" | Out-Null

$planRouteContent = @'
import { NextRequest, NextResponse } from 'next/server';
import Groq from 'groq-sdk';

const groq = new Groq({
  apiKey: process.env.GROQ_API_KEY || '',
});

async function extractRFP(rfpText: string) {
  const response = await fetch("http://localhost:3000/api/extract", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ rfpText })
  });
  const data = await response.json();
  return data;
}

async function searchProducts(query: string) {
  const response = await fetch("http://localhost:3000/api/search", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ query, topK: 8 })
  });
  const data = await response.json();
  return data.results || [];
}

export async function POST(request: NextRequest) {
  try {
    const { rfpText } = await request.json();

    if (!rfpText) {
      return NextResponse.json({ error: "RFP text is required" }, { status: 400 });
    }

    console.log("📋 Extraherar RFP-information...");
    const extracted = await extractRFP(rfpText);
    
    console.log("🔍 Söker efter produkter...");
    const products = await searchProducts(rfpText);
    
    const prompt = `
Du är en planeringsassistent för event-proposals.

Extraherad information från RFP:
${JSON.stringify(extracted, null, 2)}

Tillgängliga produkter (med relevanspoäng):
${JSON.stringify(products, null, 2)}

Uppgift: Skapa en plan för proposal. Välj de mest relevanta produkterna och bestäm ordningen.

Returnera ENDAST JSON i detta format:
{
  "selectedProducts": [
    { "title": "Produktnamn", "reason": "Varför den passar", "order": 1 }
  ],
  "summary": "Kort sammanfattning av planen",
  "totalEstimatedPrice": siffra
}
`;

    const completion = await groq.chat.completions.create({
      messages: [{ role: "user", content: prompt }],
      model: "llama-3.3-70b-versatile",
      temperature: 0.3,
    });

    const responseText = completion.choices[0]?.message?.content || "{}";
    let cleanJson = responseText.replace(/```json\n?/g, '').replace(/```\n?/g, '');
    const jsonMatch = cleanJson.match(/\{[\s\S]*\}/);
    const plan = jsonMatch ? JSON.parse(jsonMatch[0]) : JSON.parse(cleanJson);

    return NextResponse.json({
      extracted,
      matchedProducts: products,
      plan
    });
  } catch (error) {
    console.error("Plan error:", error);
    return NextResponse.json({ error: "Planning failed" }, { status: 500 });
  }
}
'@

$planRouteContent | Out-File -FilePath "app/api/plan/route.ts" -Encoding utf8
Write-Host "  ✅ app/api/plan/route.ts skapad" -ForegroundColor Green

# Steg 3: Testinstruktioner
Write-Host ""
Write-Host "[3/4] TESTNING - Så här testar du planeringsagenten" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "📋 Steg för att testa:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1️⃣  Starta om servern (i Terminal 2):" -ForegroundColor White
Write-Host "    npm run dev" -ForegroundColor Gray
Write-Host ""
Write-Host "2️⃣  I Terminal 1, kör detta kommando:" -ForegroundColor White
Write-Host '    $body = @{ rfpText = "Meeting room for 12 people. Budget 2000 EUR." } | ConvertTo-Json' -ForegroundColor Gray
Write-Host '    Invoke-RestMethod -Uri "http://localhost:3000/api/plan" -Method POST -Body $body -ContentType "application/json"' -ForegroundColor Gray
Write-Host ""
Write-Host "3️⃣  Förväntat svar:" -ForegroundColor White
Write-Host '    { "extracted": {...}, "matchedProducts": [...], "plan": { "selectedProducts": [...], "summary": "...", "totalEstimatedPrice": 1850 } }' -ForegroundColor Green
Write-Host ""

Read-Host "Tryck ENTER när du har läst instruktionerna"

# Steg 4: Starta om servern
Write-Host ""
Write-Host "[4/4] Startar om servern..." -ForegroundColor Yellow
Get-Process node -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "✅ Fas 5 är KLAR!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "📋 Starta servern i en NY terminal:" -ForegroundColor Yellow
Write-Host "   cd D:\ai-proposal-system\proposales-ai" -ForegroundColor White
Write-Host "   npm run dev" -ForegroundColor White
Write-Host ""
Write-Host "📋 I DEN HÄR terminalen, testa planeringsagenten:" -ForegroundColor Yellow
Write-Host '   $body = @{ rfpText = "Meeting room for 12 people. Budget 2000 EUR." } | ConvertTo-Json' -ForegroundColor White
Write-Host '   Invoke-RestMethod -Uri "http://localhost:3000/api/plan" -Method POST -Body $body -ContentType "application/json"' -ForegroundColor White
Write-Host ""
Write-Host "Nästa steg: Fas 6 - Bygg Proposal-generator" -ForegroundColor Cyan